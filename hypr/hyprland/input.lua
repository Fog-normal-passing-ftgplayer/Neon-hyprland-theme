local vars = require("variables")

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

-- Game focus: disable compositor key auto-repeat.
-- Games like Deadlock treat Wayland/XWayland repeat events as fresh key taps:
-- holding Tab (scoreboard) after repeat_delay flickers the UI on/off rapidly
-- (连发). With repeat_rate = 0 a held key sends exactly one press + one release,
-- so the game behaves as expected. Repeat is restored when leaving the game.
local function is_game_window(win)
    if not win then return false end
    local class = tostring(win.class or ""):lower()
    return class:match("^steam_app_%d+$") ~= nil
        or class == "deadlock"
        or class == "cs2"
        or class == "dota2"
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
end

hl.on("window.active", apply_repeat_for)
apply_repeat_for(hl.get_active_window())
