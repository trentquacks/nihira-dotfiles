-- Keybindings
-- See https://wiki.hypr.land/configuring/core/binds/

local mainMod    = "SUPER"
local terminal   = "kitty"
local resizeUnit = 100

local function resolve_file_manager()
    local wrapper = (os.getenv("HOME") or "") .. "/.local/bin/nautilus"
    local f = io.open(wrapper, "r")
    if f then
        f:close()
        return wrapper
    end
    return "nautilus"
end

local fileManager = resolve_file_manager()

-- Core apps & window actions
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + C", hl.dsp.window.close())

hl.bind(mainMod .. " + V", function()
    local win = hl.get_active_window()
    local entering_float = win and not win.floating
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    if entering_float then
        hl.dispatch(hl.dsp.window.resize({ x = 900, y = 700 }))
        hl.dispatch(hl.dsp.window.center())
    end
end)

-- nihira-shell (launcher, clipboard, theme, wallpaper, glass, lock, power)
hl.bind(mainMod .. " + P",           hl.dsp.global("nihira-shell:launcher"))
hl.bind(mainMod .. " + SHIFT + V",   hl.dsp.global("nihira-shell:clipboard"))
hl.bind(mainMod .. " + SHIFT + T",   hl.dsp.global("nihira-shell:theme"))
hl.bind(mainMod .. " + SHIFT + W",   hl.dsp.global("nihira-shell:wallpaper"))
hl.bind(mainMod .. " + SHIFT + G",   hl.dsp.global("nihira-shell:toggleGlass"))
hl.bind(mainMod .. " + L",           hl.dsp.global("nihira-shell:lock"))
hl.bind("CTRL + ALT + DELETE",       hl.dsp.global("nihira-shell:power"))

-- Focus navigation
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Layout & fullscreen
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + K", hl.dsp.layout("swapsplit"))
hl.bind(mainMod .. " + F", hl.dsp.layout("movetoroot"))
hl.bind(mainMod .. " + G", hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }))
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))

-- Window resize (vim keys)
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.resize({ x =  resizeUnit, y = 0,           relative = true }))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.resize({ x = -resizeUnit, y = 0,           relative = true }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.resize({ x = 0,           y = -resizeUnit, relative = true }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.resize({ x = 0,           y =  resizeUnit, relative = true }))

-- Workspaces 1–10 (10 maps to key 0)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (special workspace)
hl.bind(mainMod .. " + Z",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + Z", hl.dsp.window.move({ workspace = "special:magic" }))

-- Mouse workspace scroll & window drag/resize
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Screenshots (HyprCapture)
hl.bind(mainMod .. " + S", function()
    if hl.plugin and hl.plugin.hyprcapture then
        hl.plugin.hyprcapture.open("region")
    end
end)
hl.bind(mainMod .. " + SHIFT + S", function()
    if hl.plugin and hl.plugin.hyprcapture then
        hl.plugin.hyprcapture.quick("fullscreen")
    end
end)

-- Volume & brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                    { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                    { locked = true, repeating = true })

-- Media controls
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
