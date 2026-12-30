#!/usr/bin/env bash
# NEON lock helper — runs hyprlock with the NEON lockscreen theme.
# Prefers a system-installed hyprlock; falls back to the user-space copy in
# ~/.local/opt/hyprlock (extracted from the official Arch package), then to
# swaylock / waylock if those are the only lockers available.
set -u

CONF="$HOME/.config/hypr/hyprlock.conf"

# Never stack two lockers on top of each other.
if pgrep -x hyprlock >/dev/null 2>&1; then
    exit 0
fi

if command -v hyprlock >/dev/null 2>&1; then
    exec hyprlock -c "$CONF"
elif [ -x "$HOME/.local/bin/hyprlock" ]; then
    exec "$HOME/.local/bin/hyprlock" -c "$CONF"
elif [ -x "$HOME/.local/opt/hyprlock/usr/bin/hyprlock" ]; then
    exec "$HOME/.local/opt/hyprlock/usr/bin/hyprlock" -c "$CONF"
elif command -v swaylock >/dev/null 2>&1; then
    exec swaylock -f -c 07070e
elif command -v waylock >/dev/null 2>&1; then
    exec waylock -init-color 0x07070e -input-color 0x131328
else
    notify-send -a "NEON" -u critical "锁屏不可用" "未找到 hyprlock，请安装后重试" 2>/dev/null || true
    exit 1
fi
