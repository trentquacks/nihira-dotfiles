-- Dynamic theme borders + allowlisted glass window opacity
-- Re-synced live via `hyprctl eval "NihiraTheme.sync()"` without a full config reload.

local M = {}

local THEME_ENV_PATH = (os.getenv("HOME") or "") .. "/.local/state/nihira-shell/theme.env"
local GLASS_MATCH    = { class = "^(Spotify|vesktop|drracket)$" }

local glass_rule      = nil
local current_opacity = nil

local function read_theme_env()
    local env = {}
    local f = io.open(THEME_ENV_PATH, "r")
    if not f then return env end
    for line in f:lines() do
        local k, v = line:match("^([A-Za-z0-9_]+)=(.*)$")
        if k then env[k] = v end
    end
    f:close()
    return env
end

function M.sync()
    local env      = read_theme_env()
    local is_light = (env.MODE or "dark") == "light"
    local is_glass = (env.FX or "glass") == "glass"
    local opacity  = tonumber(env.GLASS_OPACITY) or 0.85

    local active_border   = env.HYPR_ACTIVE   or (is_light and "rgba(46,125,233,0.90)"  or "rgba(130,170,255,0.90)")
    local inactive_border = env.HYPR_INACTIVE or (is_light and "rgba(198,204,224,0.45)" or "rgba(41,47,74,0.45)")

    hl.config({
        general = {
            col = {
                active_border   = active_border,
                inactive_border = inactive_border,
            },
        },
    })

    if not glass_rule or current_opacity ~= opacity then
        -- Named window rules merge-on-redeclaration in Hyprland 0.57.2
        glass_rule = hl.window_rule({
            name    = "nihira-glass-opacity",
            match   = GLASS_MATCH,
            opacity = opacity,
            enabled = is_glass,
        })
        current_opacity = opacity
    else
        glass_rule:set_enabled(is_glass)
    end

    if hl.exec_scheduled_prop_refresh_immediately then
        hl.exec_scheduled_prop_refresh_immediately()
    end

    return is_glass and "glass" or "solid"
end

return M
