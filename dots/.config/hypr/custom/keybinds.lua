hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Invert the placement of all managed workspaces between the two monitors.
hl.bind("SUPER + SHIFT + F10", function()
    require("custom.workspaces").toggle()
end, { description = "Workspaces: Invert monitor assignments" })

-- Match the direction used on the laptop for mouse-wheel workspace navigation.
hl.unbind("SUPER + mouse_up")
hl.unbind("SUPER + mouse_down")
hl.unbind("CTRL + SUPER + mouse_up")
hl.unbind("CTRL + SUPER + mouse_down")
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }))
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }))
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "r-1" }))

for _, modifiers in ipairs({ "SUPER + SHIFT", "SUPER + ALT" }) do
    local up = modifiers .. " + mouse_up"
    local down = modifiers .. " + mouse_down"
    hl.unbind(up)
    hl.unbind(down)
    hl.bind(up, hl.dsp.window.move({ workspace = "r+1" }))
    hl.bind(down, hl.dsp.window.move({ workspace = "r-1" }))
end

hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("gtk-launch firefox-work.desktop"),
    { description = "App: Firefox (work)" })
hl.bind("SUPER + ALT + T",
    hl.dsp.exec_cmd("gtk-launch com.t3tools.T3Code.desktop || gtk-launch t3code.desktop"),
    { description = "App: T3 Code" })

require("custom.widget_workspace")
