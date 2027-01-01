-- The same four desktops as KDE. Hyprland gives each screen its own, so with several
-- screens they are numbered 1-4 on the first, 11-14 on the second and so on, and every
-- screen follows when one of them changes desktop.
local screens = require("screens")
local linked = #screens > 1

for n = 1, linked and #screens or 1 do
    for i, name in ipairs({ "Main", "Work", "Personal", "Community" }) do
        hl.workspace_rule({
            workspace    = tostring((n - 1) * 10 + i),
            monitor      = linked and screens[n].output or nil,
            default      = linked and i == 1 or nil,
            default_name = n == 1 and name or name .. " " .. n, -- Quickshell needs them to differ
            persistent   = true,
        })
    end
end

local following = false
local function follow(desktop)
    if following or not desktop or desktop.special or not desktop.id or desktop.id < 1 then return end
    local monitors = {}
    for n, screen in ipairs(screens) do
        monitors[n] = hl.get_monitor(screen.output)
        -- While a screen is unplugged, its desktops are on another one. Leave them alone.
        if not monitors[n] then return end
    end
    following = true
    for n, monitor in ipairs(monitors) do
        local wanted = (n - 1) * 10 + desktop.id % 10
        local now = monitor.active_workspace
        if now and now.id ~= wanted and hl.get_workspace(wanted) then monitor:set_workspace(wanted) end
    end
    following = false
    -- Hyprland only reports a change on the screen in use, so tell Quickshell about the rest.
    hl.dispatch(hl.dsp.event("desktops"))
end
if linked then
    hl.on("workspace.active", follow)
    -- A screen that was unplugged comes back on the desktop it left. Wait for its desktops to return first.
    hl.on("monitor.added", function()
        hl.timer(function() follow(hl.get_active_workspace()) end, { timeout = 500, type = "oneshot" })
    end)
end

return {
    -- The number of a desktop on the screen in use.
    here = function(i)
        local current = hl.get_active_workspace()
        return i + (current and current.id and current.id > 0 and current.id // 10 * 10 or 0)
    end,
}
