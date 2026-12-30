#!/usr/bin/env bash
# NEON emoji picker — fuzzel dmenu over emoji.txt, copies the glyph.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

sel=$(fuzzel --config "$DIR/fuzzel-neon.ini" --dmenu --minimal-lines \
    --prompt="  表情符号  ›  " --placeholder="搜索表情（回车复制）" \
    < "$DIR/emoji.txt") || exit 0
[[ -z "$sel" ]] && exit 0
glyph="${sel%%$'\t'*}"
printf '%s' "$glyph" | wl-copy
notify-send -a "NEON" -u low "表情" "已复制 $glyph" 2>/dev/null || true
