--            _ __    _
--     ____  🍓 /_   🍓________ _
--    / __ \/ / __ \/ / ___/ __ `/
--   / / / / / / / / / /  / /_/ /
--  /_/ /_/_/_/ /_/_/_/   \__,_/
--

require("conf.env")
require("conf.monitors")
require("conf.autostart")
require("conf.appearance")
require("conf.animations")
require("conf.input")
require("conf.plugins")
require("conf.binds")
require("conf.rules")

-- Dynamic theme borders + glass opacity rule.
-- Exposed globally so nihira-theme-hook can call `hyprctl eval "NihiraTheme.sync()"`
-- without triggering a full Hyprland config reload.
_G.NihiraTheme = require("conf.theme")
_G.NihiraTheme.sync()
