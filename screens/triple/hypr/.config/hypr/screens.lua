-- The screens, from left to right. Any other screen is placed automatically.
-- `hyprctl monitors` shows the descriptions.
return {
    main = 2, -- Where the session starts.
    { output = "desc:Samsung Electric Company S24D300", mode = "1920x1080@60", position = "0x564", scale = 1 },
    -- Plasma uses 1.7, but Hyprland needs a scale that divides 3840x2160 evenly. This gives 2304x1296.
    { output = "desc:AOC U2790B", mode = "3840x2160@60", position = "1920x348", scale = 1.666667 },
    -- On its side.
    { output = "desc:AOC 24B2W1", mode = "1920x1080@60", position = "4224x0", scale = 1, transform = 3 },
}
