-- Look, feel, layout, and misc compositor options
-- Border colors are applied dynamically by conf/theme.lua.

hl.config({
    general = {
        gaps_in          = 4,
        gaps_out         = 16,
        border_size      = 4,
        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 16,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 30,
            render_power = 3,
            color        = 0x80000000,
        },

        blur = {
            enabled           = true,
            size              = 24,
            passes            = 3,
            vibrancy          = 0.8,
            vibrancy_darkness = 0.25,
            noise             = 0.1,
            ignore_opacity    = true,
            xray              = true,
            popups            = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper  = -1,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        focus_on_activate        = true,
    },
})
