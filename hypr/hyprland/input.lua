local vars = require("variables")
local home = os.getenv("HOME")
local neon = home .. "/.config/quickshell/neon"

-- Normal desktop key repeat (hold arrows/backspace in editors & terminals).
local REPEAT_DELAY = 250
local REPEAT_RATE = 35

hl.config({
    input = {
        kb_layout          = "us",
        numlock_by_default = false,
        repeat_delay       = REPEAT_DELAY,
        repeat_rate        = REPEAT_RATE,
        focus_on_close     = 1,

        touchpad           = {
            natural_scroll       = true,
            disable_while_typing = vars.touchpadDisableTyping,
            scroll_factor        = vars.touchpadScrollFactor,
        },
    },

    binds = {
        scroll_event_delay = 0,
    },

    cursor = {
        hotspot_padding = 1,
    },
})

-- Game focus: disable key auto-repeat.
-- Games like Deadlock treat repeated key events as fresh key taps: holding
-- Tab (scoreboard) after repeat_delay flickers the UI on/off rapidly (连发).
--
-- Two layers are needed because Proton/Deadlock runs through Xwayland:
--   1. Hyprland's own repeat_rate = 0 (covers Hyprland-side repeats and any
--      client that picks up the new wl_keyboard repeat_info).
--   2. Xwayland's X11 autorepeat must be toggled explicitly via
--      neon-xrepeat.sh: Xwayland generates X11 KeyPress repeats itself and
--      does not update its autorepeat state when input:repeat_rate changes
--      at runtime, so layer 1 alone leaves the game repeating keys.
-- Repeat is restored when leaving the game.
local function is_game_window(win)
    if not win then return false end
    local class = tostring(win.class or ""):lower()
    return class:match("^steam_app_%d+$") ~= nil
        or class == "deadlock"
        or class == "cs2"
        or class == "dota2"
        or class == "gamescope"
end

local game_focused = nil

local function apply_repeat_for(win)
    local game = is_game_window(win)
    if game_focused == game then return end
    game_focused = game
    hl.config({
        input = {
            repeat_delay = REPEAT_DELAY,
            repeat_rate  = game and 0 or REPEAT_RATE,
        },
    })
    hl.exec_cmd(neon .. "/neon-xrepeat.sh " .. (game and "off" or "on") .. " 2>/dev/null")
end

hl.on("window.active", apply_repeat_for)
apply_repeat_for(hl.get_active_window())
