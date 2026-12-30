#!/usr/bin/env bash
# NEON updates — cached `checkupdates` counter.
# Usage: neon-updates.sh [--refresh]
# Prints `count=N`; cache keeps the full package list for future UI use.
export LC_ALL=C
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/neon/updates"
TTL=${NEON_UPDATES_TTL:-21600}
FORCE=0
[[ "${1:-}" == "--refresh" ]] && FORCE=1
mkdir -p "$(dirname "$CACHE")" 2>/dev/null || true

refresh_cache() {
    command -v checkupdates >/dev/null 2>&1 || return 1
    local tmp rc lines
    tmp=$(mktemp) || return 1
    timeout 60 checkupdates > "$tmp" 2>/dev/null
    rc=$?
    # checkupdates: 0 = updates found, 2 = up to date, 1/other = error
    if [[ $rc -eq 0 || $rc -eq 2 ]]; then
        lines=$(wc -l < "$tmp" | tr -d ' ')
        {
            echo "$(date +%s)"
            echo "$lines"
            cat "$tmp"
        } > "$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
        rm -f "$tmp"
        return 0
    fi
    rm -f "$tmp"
    return 1
}

need_refresh=1
if [[ $FORCE -eq 0 && -s "$CACHE" ]]; then
    ts=$(head -n 1 "$CACHE" 2>/dev/null | awk '{print $1}')
    now=$(date +%s)
    if [[ "$ts" =~ ^[0-9]+$ ]] && (( now - ts < TTL )); then
        need_refresh=0
    fi
fi

[[ $need_refresh -eq 1 ]] && refresh_cache || true

if [[ -s "$CACHE" ]]; then
    count=$(sed -n '2p' "$CACHE" | tr -cd '0-9')
    printf 'count=%s\n' "${count:-0}"
else
    printf 'count=0\n'
fi
