#!/usr/bin/env bash
# NEON weather — cached wttr.in lookup, emits key=value lines for the status bar.
# Usage: neon-weather.sh [--force]
# Cache: ~/.cache/neon/weather (first line: fetch timestamp, rest: key=value)
export LC_ALL=C
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/neon/weather"
TTL=${NEON_WEATHER_TTL:-1800}
FORCE=0
[[ "${1:-}" == "--force" ]] && FORCE=1
mkdir -p "$(dirname "$CACHE")" 2>/dev/null || true

if [[ $FORCE -eq 0 && -s "$CACHE" ]]; then
    ts=$(head -n 1 "$CACHE" 2>/dev/null | awk '{print $1}')
    now=$(date +%s)
    if [[ "$ts" =~ ^[0-9]+$ ]] && (( now - ts < TTL )); then
        tail -n +2 "$CACHE"
        exit 0
    fi
fi

json=$(timeout 9 curl -fsS --max-time 8 'https://wttr.in/?format=j1' 2>/dev/null || true)
out=""
if [[ -n "$json" ]]; then
    out=$(printf '%s' "$json" | jq -r '
        .current_condition[0] as $c |
        "code=\($c.weatherCode // 0)\n" +
        "temp=\($c.temp_C // "?")\n" +
        "feels=\($c.FeelsLikeC // "?")\n" +
        "desc=\($c.weatherDesc[0].value // "")\n" +
        "humidity=\($c.humidity // "?")\n" +
        "city=\((.nearest_area[0].areaName[0].value // "?") + ", " + (.nearest_area[0].country[0].value // ""))"
    ' 2>/dev/null || true)
fi

if [[ -n "$out" ]]; then
    {
        echo "$(date +%s)"
        printf '%s\n' "$out"
    } > "$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
    printf '%s\n' "$out"
    exit 0
fi

# Fetch failed: fall back to stale cache if available
if [[ -s "$CACHE" ]]; then
    tail -n +2 "$CACHE"
    exit 0
fi
printf 'code=0\ntemp=--\nfeels=--\ndesc=\nhumidity=--\ncity=\n'
