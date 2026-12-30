#!/usr/bin/env bash
# Control fcitx5 from the NEON bar.
# Usage: neon-ime.sh [toggle|on|off|config|status]
export LC_ALL=C

running() {
    fcitx5-remote --check >/dev/null 2>&1
}

case "${1:-status}" in
    toggle)
        if running; then
            fcitx5-remote -t >/dev/null 2>&1
        elif command -v fcitx5 >/dev/null 2>&1; then
            setsid fcitx5 -d >/dev/null 2>&1 &
        fi
        ;;
    on)
        if running; then fcitx5-remote -o >/dev/null 2>&1; fi
        ;;
    off)
        if running; then fcitx5-remote -c >/dev/null 2>&1; fi
        ;;
    config)
        for tool in fcitx5-configtool fcitx5-config-qt; do
            if command -v "$tool" >/dev/null 2>&1; then
                setsid "$tool" >/dev/null 2>&1 &
                exit 0
            fi
        done
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -a NEON "fcitx5" "未找到 fcitx5-configtool，无法打开输入法配置"
        fi
        ;;
    status)
        state=$(fcitx5-remote 2>/dev/null)
        im=$(fcitx5-remote -n 2>/dev/null)
        printf '%s\t%s\n' "${state:-0}" "$im"
        ;;
    *)
        echo "Usage: $0 [toggle|on|off|config|status]" >&2
        exit 1
        ;;
esac
