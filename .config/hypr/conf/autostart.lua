-- Startup services and session bootstrap
-- See https://wiki.hypr.land/configuring/core/autostart/

hl.on("hyprland.start", function()
    hl.exec_cmd("nihira-shell run")
    hl.exec_cmd("fcitx5 -d")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd("dbus-update-activation-environment --systemd GDK_WAYLAND_DISABLE")
    hl.exec_cmd("nihira-shell theme sync --trigger startup")
    hl.exec_cmd("hyprpm reload")
end)
