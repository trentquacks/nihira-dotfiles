-- Window rules and layer rules
-- Dynamic glass opacity rule lives in conf/theme.lua.

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name            = "float-size",
    match           = { float = true },
    min_size        = { 640, 360 },
    persistent_size = false,
})

hl.window_rule({
    name   = "nihira-shell-tui-float",
    match  = { class = "^(nihira-shell-tui)$" },
    float  = true,
    size   = { 960, 640 },
    center = true,
})

-- Borderless when only one tiled window is visible
hl.window_rule({
    name        = "no-border-wtv1",
    match       = { float = false, workspace = "w[tv1]" },
    border_size = 0,
})

hl.window_rule({
    name        = "no-border-f1",
    match       = { float = false, workspace = "f[1]" },
    border_size = 0,
})

-- nihira-shell Dynamic Island frosted blur
hl.layer_rule({
    name         = "nihira-shell-island-blur",
    match        = { namespace = "^(nihira-shell-island)$" },
    blur         = true,
    blur_popups  = true,
    xray         = true,
    ignore_alpha = 0.75,
})
