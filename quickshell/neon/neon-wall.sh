#!/usr/bin/env bash
# neon-wall.sh — NEON 动态壁纸管理
#   start [file]  启动壁纸（视频 / gif → mpvpaper，静态图片 → swww）
#   stop          停止当前壁纸
#   toggle        有壁纸则停，没有则启
#   status        输出 key=value 状态（mode=video|image|none, file=…）
#   next          在壁纸目录里轮换下一张（gif/png/jpg/webp/mp4/webm…）
# 环境变量：NEON_WALL（默认壁纸路径）、NEON_WALL_OUTPUT（输出名，默认主屏）
set -u

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WALL_DIR="${NEON_WALL_DIR:-$HOME/Pictures/wallpapers}"
DEFAULT_VIDEO="$WALL_DIR/preconvert/the_drive_by_visualdon_WIDE.mp4"
DEFAULT_GIF="$WALL_DIR/the_drive_by_visualdon_WIDE.gif"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/neon-wall"
mkdir -p "$STATE_DIR"

log() { printf '%s\n' "$*" >&2; }

output_name() {
    if [[ -n "${NEON_WALL_OUTPUT:-}" ]]; then
        printf '%s' "$NEON_WALL_OUTPUT"
        return
    fi
    hyprctl monitors -j 2>/dev/null | sed -n 's/.*"name": *"\([A-Za-z0-9._-]*\)".*/\1/p' | head -1
}

# 动图与视频都交给 mpvpaper（mpv 解码），静态图交给 swww
is_anim() { [[ "$1" =~ \.(mp4|webm|mkv|mov|gif|webp|apng)$ ]]; }

swww_running() { pgrep -x swww-daemon >/dev/null 2>&1; }
mpv_running()  { pgrep -f "mpvpaper" >/dev/null 2>&1; }

kill_mpv()  { pkill -f "mpvpaper" 2>/dev/null; rm -f "$STATE_DIR/mpvpaper.pid"; }
kill_swww() { swww_running && pkill -x swww-daemon 2>/dev/null; }

stop_all() { kill_mpv; kill_swww; return 0; }

start_anim() {
    local file="$1" out
    out="$(output_name)"
    [[ -z "$out" ]] && { log "neon-wall: 未找到显示器输出"; return 1; }
    # -s: 有全屏窗口时自动暂停以省资源；-a full 把自动暂停限定在全屏/最大化场景
    mpvpaper -f -s -a full -o "no-audio loop hwdec=auto vo=gpu" "$out" "$file" >/dev/null 2>&1
    sleep 0.3
    pgrep -f "mpvpaper" | head -1 > "$STATE_DIR/mpvpaper.pid"
    printf '%s' "$file" > "$STATE_DIR/current"
}

start_image() {
    local file="$1" out
    out="$(output_name)"
    if ! swww_running; then
        swww-daemon --format xrgb >/dev/null 2>&1 &
        for _ in $(seq 1 30); do
            swww query >/dev/null 2>&1 && break
            sleep 0.1
        done
    fi
    swww img --outputs "${out:-*}" --transition-type grow --transition-fps 60 \
        --transition-duration 1.0 --transition-angle 45 --resize crop "$file" >/dev/null 2>&1
    printf '%s' "$file" > "$STATE_DIR/current"
}

start() {
    local file="${1:-}"
    if [[ -z "$file" ]]; then
        if [[ -n "${NEON_WALL:-}" ]]; then file="$NEON_WALL"
        elif [[ -f "$DEFAULT_VIDEO" ]]; then file="$DEFAULT_VIDEO"
        elif [[ -f "$DEFAULT_GIF" ]]; then file="$DEFAULT_GIF"
        else log "neon-wall: 没有可用壁纸（$WALL_DIR）"; return 1
        fi
    fi
    [[ -f "$file" ]] || { log "neon-wall: 文件不存在: $file"; return 1; }
    if is_anim "$file"; then
        kill_swww
        kill_mpv
        start_anim "$file"
    else
        kill_mpv
        kill_swww
        start_image "$file"
    fi
}

status() {
    local cur=""
    [[ -f "$STATE_DIR/current" ]] && cur="$(cat "$STATE_DIR/current")"
    if mpv_running; then
        printf 'mode=video\nfile=%s\n' "${cur:-?}"
    elif swww_running; then
        printf 'mode=image\nfile=%s\n' "${cur:-?}"
    else
        printf 'mode=none\nfile=%s\n' "${cur:-}"
    fi
}

next() {
    local -a list=()
    while IFS= read -r -d '' f; do list+=("$f"); done < <(
        find "$WALL_DIR" -maxdepth 2 -type f \( -iname '*.gif' -o -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.mp4' -o -iname '*.webm' \) -print0 2>/dev/null | sort -z
    )
    ((${#list[@]} == 0)) && { log "neon-wall: $WALL_DIR 下没有壁纸"; return 1; }
    local cur idx=-1 i
    cur="$(cat "$STATE_DIR/current" 2>/dev/null || true)"
    for i in "${!list[@]}"; do
        [[ "${list[$i]}" == "$cur" ]] && idx=$i
    done
    start "${list[$(((idx + 1) % ${#list[@]}))]}"
}

case "${1:-status}" in
    start)  shift; start "${1:-}" ;;
    stop)   stop_all ;;
    toggle) if mpv_running || swww_running; then stop_all; else start; fi ;;
    status) status ;;
    next)   next ;;
    *) echo "用法: neon-wall.sh {start [文件]|stop|toggle|status|next}" >&2; exit 2 ;;
esac
