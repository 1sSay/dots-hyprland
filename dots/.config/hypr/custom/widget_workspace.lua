local widget_workspace = 11
local last_desktop = {}

hl.workspace_rule({
    workspace = tostring(widget_workspace),
    animation = "fade",
})

hl.layer_rule({ match = { namespace = "^desktopconfig:widgets$" }, no_anim = true })

local function remember_desktop(workspace)
    if workspace and workspace.monitor and not workspace.special and workspace.id ~= widget_workspace then
        last_desktop[workspace.monitor.name] = workspace.addressable_name
    end
end

remember_desktop(hl.get_active_workspace())
hl.on("workspace.active", remember_desktop)

-- The numbered end-4 bindings use this helper for both focus and window moves.
-- Match the bar's numbering, which omits workspace 11 from the visible slots.
function workspace_in_group(index)
    local current = hl.get_active_workspace()
    local id = current and current.id or 1
    if id == widget_workspace then
        id = tonumber(current.monitor and last_desktop[current.monitor.name]) or 1
    end
    local slot = id > widget_workspace and id - 1 or id
    local target = math.floor((slot - 1) / workspaceGroupSize) * workspaceGroupSize + index
    return target >= widget_workspace and target + 1 or target
end

local function keep_widgets_only(window)
    local workspace = window.workspace
    if workspace and workspace.id == widget_workspace and workspace.monitor then
        local desktop = last_desktop[workspace.monitor.name] or "1"
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = desktop, follow = false }))
    end
end

hl.on("window.open", keep_widgets_only)
hl.on("window.move_to_workspace", keep_widgets_only)

local function toggle_widgets()
    local current = hl.get_active_workspace()
    if current and current.id == widget_workspace then
        hl.dispatch(hl.dsp.focus({ workspace = "previous_per_monitor" }))
    else
        remember_desktop(current)
        hl.dispatch(hl.dsp.focus({ workspace = tostring(widget_workspace) }))
    end
end

for _, key in ipairs({ "Tab", "N", "M", "G" }) do
    hl.unbind("SUPER + " .. key)
    hl.bind("SUPER + " .. key, toggle_widgets, { description = "Widgets: Toggle control centre" })
end
hl.bind("SUPER + SHIFT + Tab", hl.dsp.global("quickshell:overviewWorkspacesToggle"),
    { description = "Shell: Toggle overview" })
