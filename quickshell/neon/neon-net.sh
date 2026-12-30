#!/usr/bin/env bash
# NEON network backend — nmcli wrapper for the system panel.
# Usage:
#   neon-net.sh status                 key=value state (connection + radio + adapter)
#   neon-net.sh list [rescan]          tab-separated wifi list: active ssid signal secured saved
#   neon-net.sh connect SSID [PASS]    join a network (saved profile first when no password)
#   neon-net.sh toggle                 toggle wifi radio
export LC_ALL=C

status() {
    local devs up=0 type=none device="" conn="" has_wifi=0 radio=0 connected_dev="" connected_conn=""
    radio=$(timeout 4 nmcli radio wifi 2>/dev/null || true)
    [[ "$radio" == "enabled" ]] && radio=1 || radio=0
    devs=$(timeout 4 nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null || true)
    while IFS=: read -r d t s c; do
        [[ -z "$d" ]] && continue
        [[ "$t" == "wifi" ]] && has_wifi=1
        if [[ "$s" == "connected" ]]; then
            if [[ "$t" == "ethernet" && $up -eq 0 ]]; then
                up=1; type="$t"; device="$d"; conn="$c"
            elif [[ "$t" == "wifi" && $up -eq 0 ]]; then
                up=1; type="$t"; device="$d"; conn="$c"
            elif [[ $up -eq 0 && "$t" != "loopback" ]]; then
                up=1; type="$t"; device="$d"; conn="$c"
            fi
        fi
    done <<< "$devs"
    if [[ "$has_wifi" -eq 0 ]]; then
        # Fallback: some setups list a wifi device only via `device wifi`/`radio`
        if timeout 4 nmcli -t -f DEVICE,TYPE device 2>/dev/null | grep -q ':wifi$'; then
            has_wifi=1
        fi
    fi
    printf 'up=%s\ntype=%s\ndevice=%s\nconnection=%s\nwifi=%s\nradio=%s\n' \
        "$up" "$type" "$device" "$conn" "$has_wifi" "$radio"
}

list_wifi() {
    local rescan="${1:-}"
    local raw names
    # Mark saved connection names so the UI can skip the password prompt
    names=$'\n'
    while IFS= read -r n; do
        [[ -n "$n" ]] && names+="$n"$'\n'
    done < <(timeout 4 nmcli -t -f NAME connection show 2>/dev/null || true)

    if [[ "$rescan" == "rescan" ]]; then
        raw=$(timeout 12 nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan yes 2>/dev/null || true)
    else
        raw=$(timeout 8 nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null || true)
    fi
    [[ -z "$raw" ]] && return 0

    # nmcli terse escapes ':' and '\' with a backslash; IN-USE is '*' or ' '
    declare -A best_sig best_act best_sec best_saved
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        if [[ "$line" =~ ^([* ]?):(.*):([0-9]+):(.*)$ ]]; then
            local act_raw="${BASH_REMATCH[1]}" ssid="${BASH_REMATCH[2]}" sig="${BASH_REMATCH[3]}" sec="${BASH_REMATCH[4]}"
            ssid="${ssid//\\:/:}"
            ssid="${ssid//\\\\/\\}"
            [[ -z "$ssid" ]] && continue
            local active=0 secured=0 saved=0
            [[ "$act_raw" == "*" ]] && active=1
            [[ -n "$sec" && "$sec" != "--" ]] && secured=1
            if [[ "$names" == *$'\n'"$ssid"$'\n'* ]]; then saved=1; fi
            if [[ -z "${best_sig[$ssid]:-}" ]] || (( sig > best_sig[$ssid] )); then
                best_sig[$ssid]=$sig
                best_sec[$ssid]=$secured
                best_saved[$ssid]=$saved
            fi
            if [[ $active -eq 1 ]]; then best_act[$ssid]=1; fi
        fi
    done <<< "$raw"

    for ssid in "${!best_sig[@]}"; do
        printf '%s\t%s\t%s\t%s\t%s\n' "${best_act[$ssid]:-0}" "$ssid" "${best_sig[$ssid]}" "${best_sec[$ssid]}" "${best_saved[$ssid]}"
    done | awk -F'\t' '{print $1"\t"$2"\t"$3"\t"$4"\t"$5}' | sort -t$'\t' -k1,1nr -k3,3nr
}

connect_wifi() {
    local ssid="${1:-}" pass="${2:-}" out rc=0
    [[ -z "$ssid" ]] && { echo "ERR 缺少网络名称"; return 1; }
    if [[ -n "$pass" ]]; then
        out=$(timeout 20 nmcli --wait 15 device wifi connect "$ssid" password "$pass" 2>&1) || rc=$?
    else
        # Try a saved profile first (matches SSID in the common case)
        if timeout 15 nmcli --wait 12 connection up id "$ssid" >/dev/null 2>&1; then
            echo "OK 已连接到 $ssid"
            return 0
        fi
        out=$(timeout 20 nmcli --wait 15 device wifi connect "$ssid" 2>&1) || rc=$?
        # A saved profile may have a different name; retry with profile list match
        if [[ $rc -ne 0 && "$out" == *"No network with SSID"* ]]; then
            local prof
            prof=$(timeout 4 nmcli -t -f NAME connection show 2>/dev/null | grep -F -- "$ssid" | head -n 1 || true)
            if [[ -n "$prof" ]] && timeout 15 nmcli --wait 12 connection up id "$prof" >/dev/null 2>&1; then
                echo "OK 已连接到 $ssid"
                return 0
            fi
        fi
    fi
    if [[ $rc -eq 0 ]]; then
        echo "OK 已连接到 $ssid"
        notify-send -a "NEON" -u low "网络" "已连接到 $ssid" 2>/dev/null || true
        return 0
    fi
    local msg
    msg=$(printf '%s' "$out" | tr '\n' ' ' | sed -E 's/^Error: //; s/  +/ /g' | cut -c1-90)
    [[ -z "$msg" ]] && msg="连接失败（密码错误或信号过弱）"
    echo "ERR $msg"
    return 1
}

toggle_wifi() {
    local cur
    cur=$(timeout 4 nmcli radio wifi 2>/dev/null || true)
    if [[ "$cur" == "enabled" ]]; then
        timeout 6 nmcli radio wifi off >/dev/null 2>&1 && echo "OK Wi-Fi 已关闭" || echo "ERR 无法关闭 Wi-Fi"
    else
        timeout 6 nmcli radio wifi on >/dev/null 2>&1 && echo "OK Wi-Fi 已开启" || echo "ERR 无法开启 Wi-Fi"
    fi
}

case "${1:-status}" in
    status)  status ;;
    list)    list_wifi "${2:-}" ;;
    connect) connect_wifi "${2:-}" "${3:-}" ;;
    toggle)  toggle_wifi ;;
    *) echo "usage: $0 status|list|connect|toggle" >&2; exit 2 ;;
esac
