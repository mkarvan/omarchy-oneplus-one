hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 3 })
hl.config({
    general = { gaps_in = 4, gaps_out = 8, border_size = 2, layout = "dwindle",
        col = { active_border = "rgba(7aa2f7ff)", inactive_border = "rgba(414868ff)" } },
    -- Keep rounding at 0: with rounded corners Hyprland locks up the Adreno 330
    -- ("hangcheck detected gpu lockup") within about 20 seconds.
    decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
    animations = { enabled = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
})
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c test > ~/logs/quickshell.log 2>&1")
    hl.exec_cmd("phone-keyboard")
    hl.exec_cmd("foot phone-report")
end)
