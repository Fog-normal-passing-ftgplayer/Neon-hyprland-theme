#!/usr/bin/env bash
# NEON volume / microphone control used by the OSD and Control Center.
# Prints a single status line consumed by shell.qml:
#   vol <percent> <muted 0|1>
#   mic <muted 0|1>
export LC_ALL=C

STEP="${NEON_VOL_STEP:-5}"
SINK="@DEFAULT_AUDIO_SINK@"
SRC="@DEFAULT_AUDIO_SOURCE@"

sink_status() {
    local line val=0 muted=0
    line=$(wpctl get-volume "$SINK" 2>/dev/null)
    val=$(awk '{printf "%d", $2 * 100}' <<<"$line" 2>/dev/null || echo 0)
    [[ "$line" == *MUTED* ]] && muted=1
    echo "vol $val $muted"
}

case "${1:-}" in
    vol)
        case "${2:-}" in
            up)
                wpctl set-mute "$SINK" 0 >/dev/null 2>&1
                wpctl set-volume -l 1.0 "$SINK" "${STEP}%+" >/dev/null 2>&1
                ;;
            down)
                wpctl set-mute "$SINK" 0 >/dev/null 2>&1
                wpctl set-volume "$SINK" "${STEP}%-" >/dev/null 2>&1
                ;;
            mute)
                wpctl set-mute "$SINK" toggle >/dev/null 2>&1
                ;;
            set)
                wpctl set-mute "$SINK" 0 >/dev/null 2>&1
                wpctl set-volume -l 1.0 "$SINK" "${3:-0}%" >/dev/null 2>&1
                ;;
        esac
        sink_status
        ;;
    mic)
        wpctl set-mute "$SRC" toggle >/dev/null 2>&1
        line=$(wpctl get-volume "$SRC" 2>/dev/null)
        muted=0
        [[ "$line" == *MUTED* ]] && muted=1
        echo "mic $muted"
        ;;
    status)
        sink_status
        ;;
    *)
        echo "Usage: $0 vol {up|down|mute|set <percent>} | mic | status" >&2
        exit 1
        ;;
esac
