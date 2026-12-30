#!/usr/bin/env bash
# NEON power profiles backend — power-profiles-daemon via busctl (no python needed).
# Usage:
#   neon-power.sh status              available active profile...
#   neon-power.sh set PROFILE         switch profile (performance|balanced|power-saver)
export LC_ALL=C
BUS=net.hadess.PowerProfiles
OBJ=/net/hadess/PowerProfiles

active_profile() {
    timeout 3 busctl --system get-property "$BUS" "$OBJ" "$BUS" ActiveProfile 2>/dev/null \
        | awk '{gsub(/"/, "", $2); print $2; exit}'
}

profile_list() {
    timeout 3 busctl --system get-property "$BUS" "$OBJ" "$BUS" Profiles 2>/dev/null \
        | grep -oE '"Profile" s "[a-z-]+"' 2>/dev/null \
        | sed -E 's/.*"([a-z-]+)"$/\1/' | awk '!seen[$0]++'
}

status() {
    local active profiles
    active=$(active_profile)
    if [[ -z "$active" ]]; then
        active=$(timeout 2 powerprofilesctl get 2>/dev/null | head -n 1 || true)
    fi
    if [[ -z "$active" ]]; then
        printf 'available=0\nactive=balanced\n'
        return 0
    fi
    profiles=$(profile_list)
    printf 'available=1\nactive=%s\n' "$active"
    if [[ -n "$profiles" ]]; then
        while IFS= read -r p; do
            [[ -n "$p" ]] && printf 'profile=%s\n' "$p"
        done <<< "$profiles"
    else
        printf 'profile=performance\nprofile=balanced\nprofile=power-saver\n'
    fi
}

set_profile() {
    local p="${1:-}"
    case "$p" in
        performance|balanced|power-saver) ;;
        *) echo "ERR 未知电源模式"; return 1 ;;
    esac
    if timeout 5 busctl --system set-property "$BUS" "$OBJ" "$BUS" ActiveProfile s "$p" >/dev/null 2>&1; then
        echo "OK 已切换到 $p"
        return 0
    fi
    if timeout 3 powerprofilesctl set "$p" >/dev/null 2>&1; then
        echo "OK 已切换到 $p"
        return 0
    fi
    echo "ERR 切换失败（可能需要 polkit 授权或服务未运行）"
    return 1
}

case "${1:-status}" in
    status) status ;;
    set)    set_profile "${2:-}" ;;
    *) echo "usage: $0 status|set PROFILE" >&2; exit 2 ;;
esac
