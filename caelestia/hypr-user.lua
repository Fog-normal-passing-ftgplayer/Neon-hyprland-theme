-- NEON theme hook (injected into the caelestia Lua config entrypoint)
local home = os.getenv("HOME")
dofile(home .. "/.config/quickshell/neon/neon.lua")

-- Start the NEON Quickshell shell instead of the broken caelestia shell
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p " .. home .. "/.config/quickshell/neon -d -n")
end)
