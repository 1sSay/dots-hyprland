local workspaces = require("custom.workspaces")
local widget_workspace = 11
local last_desktop = {}

hl.workspace_rule({
    workspace = tostring(widget_workspace),
    animation = "fade",
})

hl.layer_rule({ match = { namespace = "^desktopconfig:widgets$" }, no_anim = true })

local function remember_desktop(workspace)
    if workspace and workspaces.is_desktop(workspace.id) and workspace.monitor then
        last_desktop[workspace.monitor.name] = workspace.id
    end
end

local function remember_current_desktops()
    for _, monitor in ipairs(hl.get_monitors()) do
        remember_desktop(monitor.active_workspace)
    end
end

hl.on("hyprland.start", remember_current_desktops)
hl.on("config.reloaded", remember_current_desktops)
hl.on("workspace.active", remember_desktop)

local function desktop_for(monitor)
    local previous = last_desktop[monitor.name] or (hl.get_last_workspace(monitor) or {}).id
    local first_on_monitor
    for _, workspace in ipairs(hl.get_workspaces()) do
        if workspaces.is_desktop(workspace.id) and workspace.monitor and workspace.monitor.name == monitor.name then
            if workspace.id == previous then return previous end
            if not first_on_monitor or workspace.id < first_on_monitor then
                first_on_monitor = workspace.id
            end
        end
    end
    return first_on_monitor or workspaces.first_desktop
end

local function keep_widgets_only(window)
    local workspace = window.workspace
    if workspace and workspace.id == widget_workspace and workspace.monitor then
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = desktop_for(workspace.monitor), follow = false }))
    end
end

hl.on("window.open", keep_widgets_only)
hl.on("window.move_to_workspace", keep_widgets_only)

local function target_monitor(monitor_name)
    if monitor_name and monitor_name ~= "" then return hl.get_monitor(monitor_name) end
    return hl.get_active_monitor()
end

local function close_widgets(monitor_name)
    local monitor = target_monitor(monitor_name)
    local current = monitor and monitor.active_workspace
    if current and current.id == widget_workspace then
        hl.dispatch(hl.dsp.focus({ workspace = desktop_for(monitor) }))
    end
end

local function toggle_widgets(monitor_name)
    local monitor = target_monitor(monitor_name)
    if not monitor or not monitor.enabled or monitor.is_mirror then return end
    local current = monitor.active_workspace
    if current and current.id == widget_workspace then
        close_widgets(monitor.name)
        return
    end

    remember_desktop(current)

    local widgets = hl.get_workspace(widget_workspace)
    local old_monitor = widgets and widgets.monitor
    if old_monitor and old_monitor.name ~= monitor.name then
        close_widgets(old_monitor.name)
        if hl.get_workspace(widget_workspace) then
            hl.dispatch(hl.dsp.workspace.move({ workspace = widget_workspace, monitor = monitor }))
        end
    end

    hl.dispatch(hl.dsp.focus({ monitor = monitor }))
    hl.dispatch(hl.dsp.focus({ workspace = widget_workspace }))
end

for _, key in ipairs({ "Tab", "N", "M", "G" }) do
    hl.unbind("SUPER + " .. key)
    hl.bind("SUPER + " .. key, function() toggle_widgets() end, { description = "Widgets: Toggle control centre" })
end
hl.bind("SUPER + SHIFT + Tab", hl.dsp.global("quickshell:overviewWorkspacesToggle"),
    { description = "Shell: Toggle overview" })

return { close = close_widgets, toggle = toggle_widgets, desktop_for = desktop_for }
