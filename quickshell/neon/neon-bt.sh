#!/usr/bin/env bash
# NEON bluetooth backend — bluetoothctl wrapper for the system panel.
# Usage:
#   neon-bt.sh status                 available powered discovering alias
#   neon-bt.sh devices                tab-separated: mac name connected paired
#   neon-bt.sh toggle                 power on/off
#   neon-bt.sh scan                   scan for 8 seconds (then caller refreshes)
#   neon-bt.sh connect MAC            connect if disconnected, disconnect if connected
export LC_ALL=C

show_info() {
    # Fast path: no bluetoothd and no active service — avoid a 2s bluetoothctl hang
    if command -v systemctl >/dev/null 2>&1 \
        && ! systemctl is-active --quiet bluetooth 2>/dev/null \
        && ! pgrep -x bluetoothd >/dev/null 2>&1; then
        return 0
    fi
    timeout 2 bluetoothctl show 2>/dev/null || true
}

power_state() {
    local info="$1"
    if [[ -z "$info" ]]; then
        echo 0
        return
    fi
    if grep -qE '^[[:space:]]*Powered:[[:space:]]*yes' <<<"$info"; then echo 1; else echo 0; fi
}

status() {
    local info powered=0 discovering=0 alias="" available=0
    info=$(show_info)
    if [[ -n "$info" ]]; then
        available=1
        powered=$(power_state "$info")
        grep -qE '^[[:space:]]*Discovering:[[:space:]]*yes' <<<"$info" && discovering=1
        alias=$(awk -F': ' '/^[[:space:]]*Alias:/{a=$2} /^[[:space:]]*Name:/{n=$2} END{print (a != "" ? a : n)}' <<<"$info")
    fi
    printf 'available=%s\npowered=%s\ndiscovering=%s\nalias=%s\n' \
        "$available" "$powered" "$discovering" "$alias"
}

devices() {
    local info known connected paired
    info=$(show_info)
    [[ -z "$info" ]] && return 0
    known=$(timeout 2 bluetoothctl devices 2>/dev/null || true)
    connected=$(timeout 2 bluetoothctl devices Connected 2>/dev/null || true)
    paired=$(timeout 2 bluetoothctl devices Paired 2>/dev/null || true)
    [[ -z "$known" ]] && return 0
    local line mac name c=0 p=0
    while IFS= read -r line; do
        [[ "$line" == Device\ * ]] || continue
        mac=$(awk '{print $2}' <<<"$line")
        [[ "$mac" =~ ^[0-9A-Fa-f:]{17}$ ]] || continue
        name=$(awk '{ $1=""; $2=""; sub(/^  */, ""); print }' <<<"$line")
        name=${name//$'\t'/ }
        [[ -z "$name" ]] && name="$mac"
        c=0; p=0
        grep -q "$mac" <<<"$connected" && c=1
        grep -q "$mac" <<<"$paired" && p=1
        printf '%s\t%s\t%s\t%s\n' "$mac" "$name" "$c" "$p"
    done <<< "$known" | sort -t$'\t' -k3,3nr -k2,2
}

toggle_bt() {
    local info cur
    info=$(show_info)
    if [[ -z "$info" ]]; then
        echo "ERR 未检测到蓝牙适配器"
        return 1
    fi
    cur=$(power_state "$info")
    local action="on"
    [[ "$cur" -eq 1 ]] && action="off"
    if timeout 4 bluetoothctl power "$action" >/dev/null 2>&1; then
        [[ "$action" == "on" ]] && echo "OK 蓝牙已开启" || echo "OK 蓝牙已关闭"
    else
        [[ "$action" == "on" ]] && echo "ERR 无法开启蓝牙" || echo "ERR 无法关闭蓝牙"
        return 1
    fi
}

scan_bt() {
    local info
    info=$(show_info)
    if [[ -z "$info" ]]; then
        echo "ERR 未检测到蓝牙适配器"
        return 1
    fi
    if [[ "$(power_state "$info")" -ne 1 ]]; then
        echo "ERR 请先开启蓝牙"
        return 1
    fi
    timeout 10 bluetoothctl --timeout 8 scan on >/dev/null 2>&1 || true
    echo "OK 扫描完成"
}

connect_bt() {
    local mac="${1:-}" info out connected=0
    [[ -z "$mac" ]] && { echo "ERR 缺少设备地址"; return 1; }
    info=$(show_info)
    [[ -z "$info" ]] && { echo "ERR 未检测到蓝牙适配器"; return 1; }
    [[ "$(power_state "$info")" -ne 1 ]] && { echo "ERR 请先开启蓝牙"; return 1; }
    if timeout 2 bluetoothctl devices Connected 2>/dev/null | grep -q "$mac"; then
        connected=1
    fi
    if [[ $connected -eq 1 ]]; then
        if timeout 8 bluetoothctl disconnect "$mac" >/dev/null 2>&1; then
            echo "OK 已断开连接"
            return 0
        fi
        echo "ERR 断开失败"
        return 1
    fi
    out=$(timeout 15 bluetoothctl connect "$mac" 2>&1)
    if grep -q -E "Connection successful|Connected: yes" <<<"$out"; then
        echo "OK 已连接"
        return 0
    fi
    echo "ERR 连接失败（设备未开机、未配对或超出范围）"
    return 1
}

case "${1:-status}" in
    status)  status ;;
    devices) devices ;;
    toggle)  toggle_bt ;;
    scan)    scan_bt ;;
    connect) connect_bt "${2:-}" ;;
    *) echo "usage: $0 status|devices|toggle|scan|connect MAC" >&2; exit 2 ;;
esac
