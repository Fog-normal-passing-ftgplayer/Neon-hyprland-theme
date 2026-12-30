#!/usr/bin/env bash
# Stream fcitx5 state for the NEON bar (one line per poll):
#   <state>\t<im-name>
# state: 0 = fcitx5 not running, 1 = inactive (English), 2 = active (input method on)
export LC_ALL=C

while :; do
    state=$(fcitx5-remote 2>/dev/null)
    case "$state" in
        0|1|2) ;;
        *) state=0 ;;
    esac
    im=""
    if [ "$state" != "0" ]; then
        im=$(fcitx5-remote -n 2>/dev/null)
    fi
    printf '%s\t%s\n' "$state" "$im"
    sleep 0.6
done
