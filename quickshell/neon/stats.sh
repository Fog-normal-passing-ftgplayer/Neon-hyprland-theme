#!/usr/bin/env bash
# NEON telemetry — locale independent, emits one key=value per line.
# Parsed by shell.qml; keep values single-line and free of leading/trailing spaces.
export LC_ALL=C

# ---- CPU usage (sampled over 150ms) ----
if read -r _ u1 n1 s1 i1 _ < /proc/stat; then
    sleep 0.15
    read -r _ u2 n2 s2 i2 _ < /proc/stat
    du=$((u2 - u1)); dn=$((n2 - n1)); ds=$((s2 - s1)); di=$((i2 - i1))
    total=$((du + dn + ds + di))
    cpu=$(( total > 0 ? (du + dn + ds) * 100 / total : 0 ))
else
    cpu=0
fi

# ---- Memory usage (no dependency on localized `free` output) ----
mem=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{ printf "%d", (t > 0) ? (t - a) * 100 / t : 0 }' /proc/meminfo 2>/dev/null)
[ -z "$mem" ] && mem=0

# ---- Default sink volume ----
vol=0; muted=0
if line=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); then
    vol=$(awk '{printf "%d", $2 * 100}' <<<"$line")
    [[ "$line" == *MUTED* ]] && muted=1
fi

# ---- Default source (microphone) mute ----
mic_muted=0
if line=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null); then
    [[ "$line" == *MUTED* ]] && mic_muted=1
fi

# ---- Network: first physical connection in state "connected" ----
net=0; nettype=none; netname=""
devs=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null || true)
while IFS=: read -r dev type state conn; do
    [[ "$state" == "connected" ]] || continue
    case "$type" in
        ethernet) net=1; nettype=ethernet; netname="$conn"; break ;;
        wifi)     net=1; nettype=wifi;     netname="$conn"; break ;;
    esac
done <<< "$devs"

if [[ "$net" -eq 0 ]]; then
    # fall back to any other connected device (tun / bridge / externally managed)
    while IFS=: read -r dev type state conn; do
        [[ "$state" == "connected"* && "$type" != "loopback" ]] || continue
        net=1; nettype="$type"; netname="$conn"; break
    done <<< "$devs"
fi
if [[ "$net" -eq 1 && "$nettype" == "wifi" && -z "$netname" ]]; then
    netname=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
fi

printf 'cpu=%s\nmem=%s\nvol=%s\nmuted=%s\nmic_muted=%s\nnet=%s\nnettype=%s\nnetname=%s\n' \
    "$cpu" "$mem" "$vol" "$muted" "$mic_muted" "$net" "$nettype" "$netname"
