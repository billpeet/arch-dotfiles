-- Hyprland 0.57+. https://wiki.hypr.land/configuring/
-- Check changes with: Hyprland --verify-config
-- Try them in a window from another desktop with:
--   HYPRLAND_NO_SD_TARGET=1 HYPRLAND_NO_SD_VARS=1 Hyprland
local style = require("style")
local in_window = os.getenv("HYPRLAND_NO_SD_TARGET") ~= nil

-- Screens. The laptop's 1920x1200 panel needs a scale that divides it evenly.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
if not in_window then
    hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.333333 })
end

-- Keep KDE apps looking and behaving as they do in Plasma.
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("XDG_MENU_PREFIX", "plasma-") -- Dolphin's "Open With" list
hl.env("XCURSOR_THEME", style.cursor)
hl.env("XCURSOR_SIZE", "24")

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprpaper")
    -- Everything below belongs to the whole login, so a test window leaves it alone.
    if in_window then return end
    hl.exec_cmd("qs")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("/usr/lib/pam_kwallet_init")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    hl.exec_cmd("wl-paste --type text --watch cliphist -max-items 100 store")
    hl.exec_cmd("wl-paste --type image --watch cliphist -max-items 100 store")
    hl.exec_cmd("systemctl --user start xdg-desktop-autostart.target")
    -- The desktop portal can outlive a Plasma login. Restart it once it can see that this is Hyprland,
    -- or screen sharing and file pickers keep using Plasma's.
    hl.exec_cmd("timeout 10 sh -c 'until systemctl --user show-environment | grep -qx XDG_CURRENT_DESKTOP=Hyprland;"
        .. " do sleep 0.1; done; systemctl --user try-restart xdg-desktop-portal'")
end)

hl.config({
    general = {
        gaps_in          = style.gap / 2,
        gaps_out         = style.gap,
        border_size      = 2,
        col              = { active_border = style.accent, inactive_border = style.inactive },
        resize_on_border = true,
        layout           = "dwindle",
    },
    dwindle = { preserve_split = true },
    decoration = {
        rounding = style.rounding,
        shadow   = { enabled = true, range = 12, render_power = 3, color = style.shadow },
        blur     = { enabled = true, size = 6, passes = 2 },
    },
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        touchpad     = { natural_scroll = true, tap_to_click = true, disable_while_typing = true },
    },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = style.base,
        focus_on_activate        = true,
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
        -- If the lock screen crashes, a new one can take over from a text console.
        allow_session_lock_restore = true,
    },
    xwayland = { force_zero_scaling = true },
    ecosystem = { no_update_news = true },
})

hl.curve("smooth", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.animation({ leaf = "global",     enabled = true, speed = 4, bezier = "smooth" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "smooth", style = "popin 92%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "smooth", style = "slide" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = "fullscreen", mode = "maximize" })
hl.gesture({ fingers = 3, direction = "down", action = "float" })

-- The same four desktops as KDE.
for i, name in ipairs({ "Main", "Work", "Personal", "Community" }) do
    hl.workspace_rule({ workspace = tostring(i), default_name = name, persistent = true })
end

hl.window_rule({ name = "no-app-maximise", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "dialogs", match = { modal = true }, float = true, center = true })
hl.window_rule({
    name  = "small-tools",
    match = { class = "^(org\\.kde\\.polkit-kde-authentication-agent-1|org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde|hyprland-share-picker|org\\.kde\\.kcalc)$" },
    float = true, center = true,
})
hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^Picture.in.[Pp]icture$" },
    float = true, pin = true,
})
-- XWayland drags use invisible windows that must not take focus.
hl.window_rule({
    name  = "xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
hl.layer_rule({ match = { namespace = "^(launcher|notifications|bar|dock|panel)$" }, blur = true, ignore_alpha = 0.3 })

require("binds")
