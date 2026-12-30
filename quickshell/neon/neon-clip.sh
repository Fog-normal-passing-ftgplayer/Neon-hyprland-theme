#!/usr/bin/env bash
# NEON clipboard history picker — cliphist + fuzzel (neon theme).
# Usage: neon-clip.sh        pick an entry and copy it back to the clipboard
#        neon-clip.sh -d     pick an entry and delete it from the history
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ "${1:-}" == "-d" ]]; then
    sel=$(cliphist list | fuzzel --config "$DIR/fuzzel-neon.ini" --dmenu --minimal-lines \
        --prompt="  删除剪贴板记录  ›  " --placeholder="选择要删除的记录") || exit 0
    [[ -z "$sel" ]] && exit 0
    cliphist delete <<<"$sel"
    notify-send -a "NEON" -u low "剪贴板" "已删除所选记录" 2>/dev/null || true
    exit 0
fi

sel=$(cliphist list | fuzzel --config "$DIR/fuzzel-neon.ini" --dmenu --minimal-lines \
    --prompt="  剪贴板历史  ›  " --placeholder="搜索历史记录（回车复制）") || exit 0
[[ -z "$sel" ]] && exit 0
printf '%s' "$sel" | cliphist decode | wl-copy
notify-send -a "NEON" -u low "剪贴板" "已复制到剪贴板" 2>/dev/null || true
