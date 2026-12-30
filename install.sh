#!/usr/bin/env bash
# NEON Hyprland Theme installer
# Backs up existing configs under ~/.config to neon-theme-backup-<timestamp>,
# then symlinks the repo contents into ~/.config.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$CONFIG/neon-theme-backup-$STAMP"

log() { printf '  %s\n' "$*"; }

backup_path() {
    local dst="$1"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        local rel="${dst#"$CONFIG"/}"
        mkdir -p "$BACKUP/$(dirname "$rel")"
        mv "$dst" "$BACKUP/$rel"
        log "backup  $dst -> $BACKUP/$rel"
    fi
}

link_path() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    backup_path "$dst"
    ln -s "$src" "$dst"
    log "link    $dst -> $src"
}

echo "NEON theme install -> $CONFIG"

link_path "$REPO/hypr"                          "$CONFIG/hypr"
link_path "$REPO/quickshell/neon"               "$CONFIG/quickshell/neon"
link_path "$REPO/caelestia/hypr-user.lua"       "$CONFIG/caelestia/hypr-user.lua"
link_path "$REPO/foot/foot.ini"                 "$CONFIG/foot/foot.ini"
link_path "$REPO/fastfetch/config.jsonc"        "$CONFIG/fastfetch/config.jsonc"
link_path "$REPO/fastfetch/neon-logo.txt"       "$CONFIG/fastfetch/neon-logo.txt"
link_path "$REPO/quickshell/neon/fuzzel-neon.ini" "$CONFIG/fuzzel/fuzzel.ini"

chmod +x "$REPO/quickshell/neon/"*.sh 2>/dev/null || true

if [ -d "$BACKUP" ]; then
    echo
    echo "Backup stored at: $BACKUP"
fi
echo
echo "Done. Reload Hyprland or re-login, then start the shell with:"
echo "  $CONFIG/quickshell/neon/neon-ctl.sh start"
