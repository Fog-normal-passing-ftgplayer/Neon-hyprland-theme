#!/usr/bin/env bash
# NEON display watcher — restores layer-shell clients after the compositor
# tears down and recreates an output.
#
# Why this exists: layer surfaces are bound to a wl_output. When Hyprland
# destroys an output (DPMS screen-off followed by an HPD drop, monitor
# hotplug, suspend/resume), every layer surface is destroyed with it. The
# NEON bar (Quickshell) can then get stuck on Qt's placeholder screen and
# never re-map its windows, and linux-wallpaperengine never re-attaches its
# wallpaper layer, so the bar and wallpaper "vanish" after unlocking.
#
# This watcher polls the layer list while a display is awake and unlocked and
# restarts the affected client after the layer has been missing for a few
# seconds. Started from hypr/hyprland/execs.lua. Logs to /tmp/neon-display-watch.log.
set -u

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INTERVAL="${NEON_DISPLAY_WATCH_INTERVAL:-2}"
QS_DEBOUNCE="${NEON_DISPLAY_WATCH_QS_DEBOUNCE:-4}"
QS_COOLDOWN="${NEON_DISPLAY_WATCH_QS_COOLDOWN:-20}"
WALL_DEBOUNCE="${NEON_DISPLAY_WATCH_WALL_DEBOUNCE:-10}"
WALL_COOLDOWN="${NEON_DISPLAY_WATCH_WALL_COOLDOWN:-60}"
LOG="${NEON_DISPLAY_WATCH_LOG:-/tmp/neon-display-watch.log}"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG" 2>/dev/null; }

if ! command -v jq >/dev/null 2>&1; then
    log "jq not found; watcher exiting"
    exit 0
fi

PIDFILE=/tmp/neon-display-watch.pid
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE" 2>/dev/null)" 2>/dev/null; then
    exit 0
fi
echo $$ >"$PIDFILE"

# Give the compositor/session a moment to settle before the first check.
sleep 8

qs_missing_since=0
qs_last=0
wall_missing_since=0
wall_last=0

while :; do
    sleep "$INTERVAL"
    now=$(date +%s)

    monitors=$(hyprctl -j monitors 2>/dev/null) || {
        qs_missing_since=0
        wall_missing_since=0
        continue
    }
    active=$(printf '%s' "$monitors" | jq -r '[.[] | select(.dpmsStatus == true and (.disabled // false) == false)] | length' 2>/dev/null)
    if [ "${active:-0}" -le 0 ] 2>/dev/null; then
        qs_missing_since=0
        wall_missing_since=0
        continue
    fi

    # Do not touch clients while the session is locked (lock screen hides them).
    if [ "$(hyprctl locked 2>/dev/null)" = "true" ]; then
        qs_missing_since=0
        wall_missing_since=0
        continue
    fi

    names=$(hyprctl -j layers 2>/dev/null | jq -r 'to_entries[].value.levels | to_entries[].value[] | .namespace' 2>/dev/null)

    # ---- NEON bar (Quickshell) ----
    if printf '%s\n' "$names" | grep -qx 'quickshell'; then
        qs_missing_since=0
    else
        [ "$qs_missing_since" -eq 0 ] && qs_missing_since=$now
        if [ $((now - qs_missing_since)) -ge "$QS_DEBOUNCE" ] && [ $((now - qs_last)) -ge "$QS_COOLDOWN" ]; then
            if qs list --all 2>/dev/null | grep -q "Config path: $DIR/shell.qml"; then
                log "quickshell layers missing -> restarting NEON shell"
                "$DIR/neon-ctl.sh" restart >/dev/null 2>&1
                qs_last=$now
            fi
            qs_missing_since=0
        fi
    fi

    # ---- Wallpaper: only manage MotionPaper; leave neon-wall's mpvpaper/swww alone ----
    if printf '%s\n' "$names" | grep -qE '^(linux-wallpaperengine|mpvpaper|swww|swaybg|hyprpaper)$'; then
        wall_missing_since=0
    else
        expected=0
        if [ -x "$HOME/.local/bin/motionpaper-daemon" ] \
            && [ -f "$HOME/.config/motionpaper/config.json" ] \
            && [ -n "$(jq -r '.wpid // empty' "$HOME/.config/motionpaper/config.json" 2>/dev/null)" ] \
            && command -v linux-wallpaperengine >/dev/null 2>&1; then
            expected=1
        fi
        if [ "$expected" -eq 1 ]; then
            [ "$wall_missing_since" -eq 0 ] && wall_missing_since=$now
            if [ $((now - wall_missing_since)) -ge "$WALL_DEBOUNCE" ] && [ $((now - wall_last)) -ge "$WALL_COOLDOWN" ]; then
                log "wallpaper layer missing -> restarting MotionPaper daemon"
                pidf=/tmp/motionpaper-daemon.pid
                if [ -f "$pidf" ]; then
                    old=$(cat "$pidf" 2>/dev/null)
                    if [ -n "${old:-}" ] && kill -0 "$old" 2>/dev/null; then
                        kill "$old" 2>/dev/null
                        for _ in $(seq 1 40); do
                            kill -0 "$old" 2>/dev/null || break
                            sleep 0.2
                        done
                        kill -9 "$old" 2>/dev/null
                    fi
                fi
                setsid "$HOME/.local/bin/motionpaper-daemon" >>/tmp/motionpaper-daemon.log 2>&1 &
                wall_last=$now
                wall_missing_since=0
            fi
        else
            wall_missing_since=0
        fi
    fi
done
