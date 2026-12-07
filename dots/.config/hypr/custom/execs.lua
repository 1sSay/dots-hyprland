hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY && systemctl --user start hyprpolkitagent.service")
end)
