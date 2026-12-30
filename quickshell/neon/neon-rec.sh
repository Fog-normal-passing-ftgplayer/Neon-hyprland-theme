#!/usr/bin/env bash
# NEON screen recorder toggle — gpu-screen-recorder.
# Usage: neon-rec.sh [--sound] [--region]
#   running already -> stops and saves; otherwise starts recording.
set -uo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${NEON_REC_DIR:-$HOME/视频/录制}"
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/neon-rec.pid"
mkdir -p "$OUT_DIR"

notify() { notify-send -a "NEON" -i media-record "$1" "$2" 2>/dev/null || true; }

# ---- stop if running ----
if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    pid="$(cat "$PIDFILE")"
    kill -INT "$pid" 2>/dev/null
    for _ in $(seq 1 25); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    rm -f "$PIDFILE"
    notify "录制完成" "文件已保存到 $(basename "$OUT_DIR")"
    exit 0
fi
rm -f "$PIDFILE"

if ! command -v gpu-screen-recorder >/dev/null 2>&1; then
    notify "录制失败" "未安装 gpu-screen-recorder"
    exit 1
fi

SOUND=0; REGION=0
for arg in "$@"; do
    case "$arg" in
        --sound)  SOUND=1 ;;
        --region) REGION=1 ;;
    esac
done

STAMP="$(date '+%Y-%m-%d %H-%M-%S')"
FILE="$OUT_DIR/录制 $STAMP.mp4"
ARGS=(-c mp4 -f 60 -q very_high -cursor yes -o "$FILE")

if [[ "$REGION" -eq 1 ]]; then
    GEOM="$(slurp)" || exit 0
    [[ -z "$GEOM" ]] && exit 0
    ARGS+=(-w region -region "$GEOM")
else
    ARGS+=(-w screen)
fi
[[ "$SOUND" -eq 1 ]] && ARGS+=(-a default_output)

setsid gpu-screen-recorder "${ARGS[@]}" >/tmp/neon-rec.log 2>&1 &
pid=$!
echo "$pid" > "$PIDFILE"
sleep 1.2
if ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$PIDFILE"
    notify "录制失败" "$(tail -1 /tmp/neon-rec.log 2>/dev/null | cut -c1-120)"
    exit 1
fi
notify "正在录制" "$( [[ "$SOUND" -eq 1 ]] && echo '含声音' || echo '无声' ) · 再次按下快捷键停止"
