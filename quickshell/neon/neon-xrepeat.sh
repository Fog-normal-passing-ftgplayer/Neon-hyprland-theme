#!/usr/bin/env bash
# Enable or disable X11 (Xwayland) keyboard autorepeat.
#
# Why this exists: Hyprland's input:repeat_rate only governs Hyprland's own
# repeat handling; Xwayland learns the rate through wl_keyboard.repeat_info.
# Changing the option at runtime (hyprctl keyword / hl.config) does NOT update
# Xwayland's existing X11 autorepeat state, so Proton/XWayland games keep
# receiving repeated KeyPress events while a key is held. Deadlock treats
# each repeated Tab KeyPress as a fresh tap and flips the scoreboard on/off
# (看起来像连发). input.lua calls this script when a game window gains or
# loses focus.
#
# Usage: neon-xrepeat.sh on|off
set -u

case "${1:-}" in
    on|off) ;;
    *) echo "usage: $0 on|off" >&2; exit 2 ;;
esac

PYTHON="${NEON_PYTHON:-/usr/bin/python3}"
[ -x "$PYTHON" ] || PYTHON="python3"

exec "$PYTHON" - "$1" <<'PY'
import ctypes, os, sys

mode = sys.argv[1]

candidates = []
if os.environ.get("DISPLAY"):
    candidates.append(os.environ["DISPLAY"])
for d in (":0", ":1"):
    if d not in candidates:
        candidates.append(d)

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]

fn = x11.XAutoRepeatOff if mode == "off" else x11.XAutoRepeatOn
fn.argtypes = [ctypes.c_void_p]

display = None
for name in candidates:
    display = x11.XOpenDisplay(name.encode())
    if display:
        break
if not display:
    sys.stderr.write("neon-xrepeat: cannot open X display\n")
    sys.exit(1)

fn(display)
x11.XSync(display, 0)
x11.XCloseDisplay(display)
PY
