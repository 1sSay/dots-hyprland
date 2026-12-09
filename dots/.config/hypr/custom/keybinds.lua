hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Invert the placement of all managed workspaces between the two monitors.
hl.bind("SUPER + SHIFT + F10", function()
    require("custom.workspaces").toggle()
end, { description = "Workspaces: Invert monitor assignments" })

hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("gtk-launch firefox-work.desktop"),
    { description = "App: Firefox (work)" })
hl.bind("SUPER + ALT + T",
    hl.dsp.exec_cmd("gtk-launch com.t3tools.T3Code.desktop || gtk-launch t3code.desktop"),
    { description = "App: T3 Code" })

require("custom.workspace_navigation")
