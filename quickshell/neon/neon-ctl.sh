#!/usr/bin/env bash
# NEON shell control script
# Usage: neon-ctl.sh [start|stop|restart|reload|status|launcher|media|panel|session]
DIR="$(cd "$(dirname "$0")" && pwd)"

is_running() {
    qs list --all 2>/dev/null | grep -q "Config path: $DIR/shell.qml"
}

start() {
    if is_running; then
        echo "NEON shell already running"
        return 0
    fi
    qs -p "$DIR" -d -n
    sleep 0.5
    echo "NEON shell started"
}

stop() {
    qs kill -p "$DIR" >/dev/null 2>&1 || true
    for _ in $(seq 1 25); do
        is_running || { echo "NEON shell stopped"; return 0; }
        sleep 0.1
    done
    pkill -f "qs -p $DIR" 2>/dev/null || true
    echo "NEON shell stopped (forced)"
}

case "${1:-status}" in
    start)   start ;;
    stop)    stop ;;
    restart) stop; sleep 0.3; start ;;
    reload)
        hyprctl reload
        "$0" restart
        ;;
    launcher) hyprctl dispatch 'hl.dsp.global("neon:launcher")' ;;
    media)   hyprctl dispatch 'hl.dsp.global("neon:media")' ;;
    panel)   hyprctl dispatch 'hl.dsp.global("neon:panel")' ;;
    session) hyprctl dispatch 'hl.dsp.global("neon:session")' ;;
    status)
        if is_running; then
            echo "NEON shell: RUNNING"
        else
            echo "NEON shell: STOPPED"
        fi
        echo "MPRIS players:"
        dbus-send --session --dest=org.freedesktop.DBus --type=method_call --print-reply \
            /org/freedesktop/DBus org.freedesktop.DBus.ListNames 2>/dev/null | grep -i mpris || echo "  (none)"
        ;;
    *)
        echo "Usage: $0 [start|stop|restart|reload|status|launcher|media|panel|session]"
        ;;
esac
