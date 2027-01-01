-- Shortcuts, matching the KDE ones where there is an equivalent.
-- Super+/ lists them, using the descriptions here.
local desktops = require("desktops")
local scripts = "~/.config/hypr/scripts/"

local function bind(keys, what, description, flags)
    flags = flags or {}
    flags.description = description
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        hl.bind(key, type(what) == "string" and hl.dsp.exec_cmd(what) or what, flags)
    end
end

-- Apps
bind({ "SUPER + Return", "CTRL + ALT + T" }, "ghostty --gtk-single-instance=true", "Terminal")
bind("SUPER + E", "dolphin", "Files")
bind({ "SUPER + Space", "ALT + Space", "ALT + F2" }, "pkill -x fuzzel || fuzzel", "Launcher")
bind("SUPER + V", scripts .. "clipboard", "Clipboard history")
bind("SUPER + G", "qs ipc call panel toggle desktops", "Desktops")
bind("SUPER + A", "qs ipc call panel toggle settings", "Quick settings")
bind("SUPER + N", "qs ipc call panel toggle calendar", "Calendar and notifications")
bind("SUPER + slash", scripts .. "shortcuts", "Show these shortcuts")
-- Hold to talk, or tap to start and again to stop. Watching the key works even if Ctrl or Alt is let go first.
local function dictate(how)
    return function()
        hl.exec_cmd(scripts .. "dictate press" .. how)
        local checks, watch = 0, nil
        watch = hl.timer(function()
            checks = checks + 1
            if hl.is_key_down("space") then return end
            watch:set_enabled(false)
            if checks * 30 >= 300 then hl.exec_cmd(scripts .. "dictate release" .. how) end
        end, { timeout = 30, type = "repeat" })
    end
end
bind("CTRL + ALT + Space", dictate(""), "Dictate: hold, or tap to start and stop")
bind("CTRL + ALT + SHIFT + Space", dictate(" post-process"), "Dictate with clean-up")

-- Session
bind("SUPER + L", "loginctl lock-session", "Lock")
bind("CTRL + ALT + Delete", scripts .. "power-menu", "Lock, sleep, log out or shut down")
bind("SUPER + B", scripts .. "power-profile", "Next power profile")

-- Screenshots: copied, and saved in Pictures/Screenshots
bind({ "Print", "SUPER + SHIFT + S" }, scripts .. "screenshot area", "Screenshot of an area")
bind("SHIFT + Print", scripts .. "screenshot screen", "Screenshot of the screen")
bind("SUPER + Print", scripts .. "screenshot window", "Screenshot of the window")

-- Windows
bind({ "ALT + F4", "SUPER + Q" }, hl.dsp.window.close(), "Close window")
bind("SUPER + CTRL + Escape", "hyprctl kill", "Click a window to force it to quit")
bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }), "Float or tile window")
bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Full screen")
bind({ "SUPER + Prior", "SUPER + M" }, hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximise window")
bind("SUPER + J", hl.dsp.layout("togglesplit"), "Switch between side by side and stacked")
bind("SUPER + Next", hl.dsp.window.move({ workspace = "special:hidden", follow = false }), "Hide window")
bind("SUPER + S", hl.dsp.workspace.toggle_special("hidden"), "Show hidden windows")
bind({ "ALT + Tab", "SUPER + Tab" }, function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, "Next window")
bind({ "ALT + SHIFT + Tab", "SUPER + SHIFT + Tab" }, function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, "Previous window")
for _, d in ipairs({ "Left", "Right", "Up", "Down" }) do
    local direction = d:lower()
    bind({ "SUPER + " .. d, "SUPER + ALT + " .. d }, hl.dsp.focus({ direction = direction }), "Focus " .. direction)
    bind("SUPER + SHIFT + " .. d, hl.dsp.window.move({ direction = direction }), "Move window " .. direction)
end
bind("SUPER + mouse:272", hl.dsp.window.drag(), "Drag window", { mouse = true })
bind("SUPER + mouse:273", hl.dsp.window.resize(), "Resize window", { mouse = true })

-- Desktops
for i = 1, 4 do
    bind({ "SUPER + " .. i, "SUPER + F" .. i, "CTRL + F" .. i }, function()
        hl.dispatch(hl.dsp.focus({ workspace = desktops.here(i) }))
    end, "Desktop " .. i)
    bind({ "SUPER + SHIFT + " .. i, "SUPER + SHIFT + F" .. i }, function()
        hl.dispatch(hl.dsp.window.move({ workspace = desktops.here(i), follow = false }))
    end, "Send window to desktop " .. i)
end
bind({ "SUPER + CTRL + Left", "SUPER + mouse_up" }, hl.dsp.focus({ workspace = "m-1" }), "Previous desktop")
bind({ "SUPER + CTRL + Right", "SUPER + mouse_down" }, hl.dsp.focus({ workspace = "m+1" }), "Next desktop")
bind("SUPER + CTRL + SHIFT + Left", hl.dsp.window.move({ workspace = "m-1" }), "Take window to previous desktop")
bind("SUPER + CTRL + SHIFT + Right", hl.dsp.window.move({ workspace = "m+1" }), "Take window to next desktop")

-- Sound, brightness and media. These also work on the lock screen.
local held, once = { locked = true, repeating = true }, { locked = true }
local function flags(t) return { locked = t.locked, repeating = t.repeating } end
local volume = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ "
bind("XF86AudioRaiseVolume", volume .. "5%+", "Volume up", flags(held))
bind("XF86AudioLowerVolume", volume .. "5%-", "Volume down", flags(held))
bind("SHIFT + XF86AudioRaiseVolume", volume .. "1%+", "Volume up a little", flags(held))
bind("SHIFT + XF86AudioLowerVolume", volume .. "1%-", "Volume down a little", flags(held))
bind("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "Mute", flags(once))
bind({ "XF86AudioMicMute", "SUPER + XF86AudioMute" }, "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "Mute microphone", flags(once))
bind("XF86MonBrightnessUp", "brightnessctl -c backlight -e4 -n2 set 5%+", "Brighter", flags(held))
bind("XF86MonBrightnessDown", "brightnessctl -c backlight -e4 -n2 set 5%-", "Dimmer", flags(held))
bind({ "XF86AudioPlay", "XF86AudioPause" }, "playerctl play-pause", "Play or pause", flags(once))
bind("XF86AudioNext", "playerctl next", "Next track", flags(once))
bind("XF86AudioPrev", "playerctl previous", "Previous track", flags(once))
