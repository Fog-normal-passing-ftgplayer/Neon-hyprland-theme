#!/usr/bin/env bash
# NEON screenshot helper — grim + slurp + wl-copy + flash + shutter + notify
# Usage: neon-shot.sh [full|region|window]
#   full   : whole output                 (Print)
#   region : drag a rectangle with slurp  (SUPER + SHIFT + S)
#   window : focused window               (SUPER + SHIFT + ALT + S)
# Env: NEON_SHOT_DIR  override save folder
#      NEON_SHOT_SILENT=1  skip the shutter sound
set -euo pipefail

MODE="${1:-full}"
SHOT_DIR="${NEON_SHOT_DIR:-$HOME/图片/截图}"
SHUTTER_SOUND="/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"
mkdir -p "$SHOT_DIR"

STAMP="$(date '+%Y-%m-%d %H-%M-%S')"
FILE="$SHOT_DIR/截图 $STAMP.png"
i=1
while [[ -e "$FILE" ]]; do
    FILE="$SHOT_DIR/截图 $STAMP-$i.png"
    ((i++))
done

# NEON overlay flash — triggered after the capture so it never lands inside the PNG
flash() {
    hyprctl dispatch 'hl.dsp.global("neon:flash")' >/dev/null 2>&1 || true
}

# camera shutter feedback — audible even when a fullscreen app is focused
shutter() {
    [[ "${NEON_SHOT_SILENT:-0}" == "1" ]] && return 0
    [[ -r "$SHUTTER_SOUND" ]] || return 0
    if command -v paplay >/dev/null 2>&1; then
        paplay "$SHUTTER_SOUND" >/dev/null 2>&1 &
    elif command -v pw-play >/dev/null 2>&1; then
        pw-play "$SHUTTER_SOUND" >/dev/null 2>&1 &
    fi
}

finish() {
    wl-copy < "$FILE" 2>/dev/null || true
    flash
    shutter
    notify-send -u normal -a "NEON" -i "$FILE" "截图已保存 · 已复制" "$(basename "$FILE")" 2>/dev/null || true
    echo "$FILE"
}

case "$MODE" in
    full)
        grim "$FILE"
        finish
        ;;
    region)
        GEOM="$(slurp)" || exit 0   # ESC / cancelled
        [[ -z "$GEOM" ]] && exit 0
        grim -g "$GEOM" "$FILE"
        finish
        ;;
    window)
        GEOM="$(hyprctl activewindow -j | jq -r 'if .mapped and .visible then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else empty end')"
        if [[ -z "$GEOM" ]]; then
            notify-send -u normal -a "NEON" "截图" "当前没有可见窗口" 2>/dev/null || true
            exit 0
        fi
        grim -g "$GEOM" "$FILE"
        finish
        ;;
    *)
        echo "Usage: $0 [full|region|window]" >&2
        exit 1
        ;;
esac
