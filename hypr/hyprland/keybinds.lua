local vars = require("variables")
local fn   = require("utils.functions")
local home = os.getenv("HOME")
local shot = home .. "/.config/quickshell/neon/neon-shot.sh"
local neon = home .. "/.config/quickshell/neon"


-- Flags
local locked           = { locked = true }
local mouse            = { mouse = true }
local release          = { release = true }
local repeating        = { repeating = true }
local locked_repeating = { locked = true, repeating = true }
-- Hyprland 0.57.2 drops the next keypress after a modifier release
-- (Caps Lock / Shift / Ctrl / Super) while a no-modifier bind is considered
-- held (e.g. media/brightness keys reported stuck by flaky 2.4G receivers).
-- auto_consuming on no-modifier binds works around that bug.
local locked_consuming           = { locked = true, auto_consuming = true }
local locked_repeating_consuming = { locked = true, repeating = true, auto_consuming = true }

local function normalise_keybind(key)
    return key:gsub("%s+", ""):lower()
end

local function valid_keybind(key)
    return type(key) == "string" and key:match("%S") ~= nil
end

local function repeating_unless_mouse(key)
    return not normalise_keybind(key):find("mouse", 1, true) and repeating or nil
end

local function flatten_keybinds(keybinds, keys)
    keys = keys or {}

    if type(keybinds) == "table" then
        for _, keybind in pairs(keybinds) do
            flatten_keybinds(keybind, keys)
        end
    elseif valid_keybind(keybinds) then
        keys[#keys + 1] = keybinds
    end

    return keys
end

local function create_bind(keybinds, action, flags)
    local get_flags = type(flags) == "function" and flags or function()
        return flags
    end

    for _, key in ipairs(flatten_keybinds(keybinds)) do
        hl.bind(key, action, get_flags(key))
    end
end

local function extend_keybind(base, suffix)
    return valid_keybind(base) and base .. " + " .. suffix or nil
end

-- Launcher (tap Super)
-- Hyprland 0.57.2 has a regression where modifier-only release binds
-- (`SUPER + SUPER_L`, release = true) never fire (hyprwm/Hyprland#16878, #17199).
-- Detect a clean Super tap from the raw keyboard event instead: fire the launcher
-- only when Super is pressed and released without any other key involved.
local super_held = false
local super_used = false
local super_other_keys = {}

hl.on("input.keyboard.key", function(keycode, _, state)
    -- xkb keycodes: Super_L = 133, Super_R = 134
    local is_super = keycode == 133 or keycode == 134

    if not is_super then
        if state == 1 then
            super_other_keys[keycode] = true
            if super_held then super_used = true end
        elseif state == 0 then
            super_other_keys[keycode] = nil
        end
        return
    end

    if state == 1 then
        if not super_held then
            super_held = true
            super_used = next(super_other_keys) ~= nil
        end
    elseif state == 0 and super_held then
        super_held = false
        if not super_used then
            hl.exec_cmd(neon .. "/neon-ctl.sh launcher")
        end
    end
end)

-- Misc
create_bind(vars.kbSession, hl.dsp.global("neon:session"))
create_bind(vars.kbShowSidebar, hl.dsp.global("neon:panel"))
create_bind(vars.kbClearNotifs, hl.dsp.global("neon:clearNotifs"), locked)
create_bind(vars.kbShowPanels, hl.dsp.global("neon:panel"))
create_bind(vars.kbLock, hl.dsp.exec_cmd(neon .. "/neon-lock.sh"))

-- Restore lock
create_bind(vars.kbRestoreLock, function()
    hl.dispatch(hl.dsp.exec_cmd(neon .. "/neon-ctl.sh start"))
    hl.dispatch(hl.dsp.exec_cmd(neon .. "/neon-lock.sh"))
end, locked)

-- Kill/restart the NEON shell
create_bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd(neon .. "/neon-ctl.sh stop"), release)
create_bind("CTRL + SUPER + ALT + R", hl.dsp.exec_cmd(neon .. "/neon-ctl.sh restart"), release)

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    create_bind(extend_keybind(vars.kbGoToWs, key), fn.wsaction("focus", "", i))
    create_bind(extend_keybind(vars.kbMoveWinToWs, key), fn.wsaction("move", "", i))
    create_bind(extend_keybind(vars.kbGoToWsGroup, key), fn.wsaction("focus", "group", i))
    create_bind(extend_keybind(vars.kbMoveWinToWsGroup, key), fn.wsaction("move", "group", i))
    create_bind(extend_keybind(vars.kbMoveWinToWsSilent, key), fn.wsaction("move_silent", "", i))
end

-- Go to workspace -1/+1
create_bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), repeating_unless_mouse)
create_bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), repeating_unless_mouse)

-- Go to workspace group -1/+1
create_bind(vars.kbPrevWsGroup, hl.dsp.focus({ workspace = "-10" }), repeating_unless_mouse)
create_bind(vars.kbNextWsGroup, hl.dsp.focus({ workspace = "+10" }), repeating_unless_mouse)

-- Move window to workspace -1/+1
create_bind(vars.kbMoveWinToWsNext, hl.dsp.window.move({ workspace = "+1" }), repeating_unless_mouse)
create_bind(vars.kbMoveWinToWsPrev, hl.dsp.window.move({ workspace = "-1" }), repeating_unless_mouse)

-- Move window to/from special workspace
create_bind(vars.kbMoveWinToWsSpecial, hl.dsp.window.move({ workspace = "special:special" }))
create_bind(vars.kbMoveWinFromWsSpecial, hl.dsp.window.move({ workspace = "e+0" }))

-- Window groups
create_bind(vars.kbWindowCycleNext, hl.dsp.window.cycle_next(), repeating)
create_bind(vars.kbWindowCyclePrev, hl.dsp.window.cycle_next({ next = false }), repeating)
create_bind(vars.kbWindowGroupCycleNext, hl.dsp.group.next(), repeating)
create_bind(vars.kbWindowGroupCyclePrev, hl.dsp.group.prev(), repeating)
create_bind(vars.kbToggleGroup, hl.dsp.group.toggle())
create_bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
create_bind(vars.kbGroupLockActive, hl.dsp.group.lock())

-- Window actions
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    create_bind("SUPER + " .. dir, hl.dsp.focus({ direction = dir }))
    create_bind("SUPER + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end

create_bind(vars.kbWindowDecreaseWidth, fn.resize_active_window(-10, 0), repeating)
create_bind(vars.kbWindowIncreaseWidth, fn.resize_active_window(10, 0), repeating)
create_bind(vars.kbWindowDecreaseHeight, fn.resize_active_window(0, -10), repeating)
create_bind(vars.kbWindowIncreaseHeight, fn.resize_active_window(0, 10), repeating)

create_bind({ vars.kbMoveWindow, "SUPER + mouse:272" }, hl.dsp.window.drag(), mouse)
create_bind({ vars.kbResizeWindow, "SUPER + mouse:273" }, hl.dsp.window.resize(), mouse)
create_bind(vars.kbCenterWindow, hl.dsp.window.center())
create_bind(vars.kbNormalizeWindow, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
    hl.dispatch(hl.dsp.window.center())
end)
create_bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end)
create_bind(vars.kbPinWindow, hl.dsp.window.pin())
create_bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
create_bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }))
create_bind(vars.kbToggleWindowFloating, hl.dsp.window.float())
create_bind(vars.kbCloseWindow, hl.dsp.window.close())

-- Special workspace toggles
create_bind(vars.kbSpecialWs, fn.toggle("specialws"))
create_bind(vars.kbSystemMonitorWs, fn.toggle("sysmon"))
create_bind(vars.kbMusicWs, fn.toggle("music"))
create_bind(vars.kbCommunicationWs, fn.toggle("communication"))
create_bind(vars.kbTodoWs, fn.toggle("todo"))

-- Apps
create_bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
create_bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
create_bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor))
create_bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
create_bind(vars.kbAudioSettings, hl.dsp.exec_cmd(vars.audioSettings))

-- Utilities — screenshots (grim + slurp, saved to ~/图片/截图 and copied to clipboard)
create_bind(vars.kbScreenshot, hl.dsp.exec_cmd(shot .. " full"), locked)
create_bind(vars.kbScreenshotFreeze, hl.dsp.exec_cmd(shot .. " region"), locked)
create_bind(vars.kbScreenshotRegion, hl.dsp.exec_cmd(shot .. " window"), locked)
create_bind(vars.kbRecord, hl.dsp.exec_cmd(neon .. "/neon-rec.sh"))
create_bind(vars.kbRecordSound, hl.dsp.exec_cmd(neon .. "/neon-rec.sh --sound"))
create_bind(vars.kbRecordRegion, hl.dsp.exec_cmd(neon .. "/neon-rec.sh --region"))
create_bind(vars.kbColorPicker, hl.dsp.exec_cmd("hyprpicker -a"))
create_bind(vars.kbWallpaperNext, hl.dsp.exec_cmd(neon .. "/neon-wall.sh next"))

-- Brightness: this machine has no backlight device (brightnessctl only exposes
-- the LAN LED), so the former caelestia:brightness* globals are intentionally unbound.

-- Media (handled by the NEON shell over MPRIS)
create_bind({ vars.kbMediaToggle, "XF86AudioPlay", "XF86AudioPause" }, hl.dsp.global("neon:mediaToggle"), locked_consuming)
create_bind({ vars.kbMediaNext, "XF86AudioNext" }, hl.dsp.global("neon:mediaNext"), locked_consuming)
create_bind({ vars.kbMediaPrev, "XF86AudioPrev" }, hl.dsp.global("neon:mediaPrev"), locked_consuming)
create_bind({ vars.kbMediaStop, "XF86AudioStop" }, hl.dsp.global("neon:mediaStop"), locked_consuming)

-- Volume (with NEON OSD)
create_bind({ vars.kbVolumeMute, "XF86AudioMute" }, hl.dsp.global("neon:volMute"), locked_consuming)
create_bind("XF86AudioMicMute", hl.dsp.global("neon:micMute"), locked_consuming)
create_bind("XF86AudioRaiseVolume", hl.dsp.global("neon:volUp"), locked_repeating_consuming)
create_bind("XF86AudioLowerVolume", hl.dsp.global("neon:volDown"), locked_repeating_consuming)

-- Sleep
create_bind(vars.kbSleep, hl.dsp.exec_cmd(vars.sleepGestureCmd), locked)

-- Clipboard and emoji picker
create_bind(vars.kbClipboard, hl.dsp.exec_cmd(neon .. "/neon-clip.sh"))
create_bind(vars.kbClipboardDel, hl.dsp.exec_cmd(neon .. "/neon-clip.sh -d"))
create_bind(vars.kbEmoji, hl.dsp.exec_cmd(neon .. "/neon-emoji.sh"))
create_bind(
    vars.kbClipboardPasteLatest,
    hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"'),
    locked
)

-- Testing
create_bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    )
)
