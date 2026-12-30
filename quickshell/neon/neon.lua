-- ============================================================
-- NEON Hyprland theme — 0.57 Lua config overlay
-- Loaded from ~/.config/caelestia/hypr-user.lua (user hook)
-- ============================================================

hl.config({
    general = {
        border_size = 2,
        gaps_in     = 8,
        gaps_out    = 14,
        col = {
            active_border   = { colors = { "#00f0ff", "#a855f7", "#ff2bd6" }, angle = 45 },
            inactive_border = "#241b45",
        },
    },

    decoration = {
        rounding = 14,
        rounding_power = 2.6,

        -- 0.57 native inner glow: the neon core
        glow = {
            enabled      = true,
            range        = 28,
            render_power = 2,
            color        = "#00f0ff55",
            color_inactive = "#a855f722",
        },

        -- neon-tinted outer shadow
        shadow = {
            enabled        = true,
            range          = 26,
            render_power   = 2,
            color          = "#00f0ff33",
            color_inactive = "#ff2bd618",
        },

        -- Compiz-style springy window deformation (0.57 signature feature)
        wobble = {
            enabled   = true,
            intensity = 1.1,
            stiffness = 260,
            damping   = 18,
            mass      = 1,
        },

        blur = {
            enabled = true,
            size    = 10,
            passes  = 3,
        },
    },
})

-- NEON Now Playing panel. The drag/resize binds live in keybinds.lua;
-- the old caelestia:media global is gone, Quickshell registers "neon:media".
-- (The music special workspace moved to SUPER + ALT + M in variables.lua.)
hl.bind("SUPER + M", hl.dsp.global("neon:media"))
