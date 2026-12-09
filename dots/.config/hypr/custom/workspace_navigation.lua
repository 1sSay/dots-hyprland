local workspaces = require("custom.workspaces")
local widgets = require("custom.widget_workspace")

-- end-4 resolves this global when running the existing number row and keypad bindings.
function workspace_in_group(index)
    return workspaces.is_desktop(index) and index or workspaces.first_desktop
end

local function target_desktop(monitor, offset, scope)
    local current = monitor and monitor.active_workspace
    if not current then return end
    if not workspaces.is_desktop(current.id) then return widgets.desktop_for(monitor) end

    if scope == "all" then
        return math.max(workspaces.first_desktop, math.min(current.id + offset, workspaces.last_desktop))
    end

    local desktops = {}
    for _, workspace in ipairs(hl.get_workspaces()) do
        if workspaces.is_desktop(workspace.id) and workspace.monitor and workspace.monitor.name == monitor.name
            and (scope ~= "occupied" or workspace.id == current.id or workspace.windows > 0) then
            desktops[#desktops + 1] = workspace.id
        end
    end
    table.sort(desktops)
    for index, id in ipairs(desktops) do
        if id == current.id then
            local next_index = index + offset
            if scope == "occupied" then
                return desktops[(next_index - 1) % #desktops + 1]
            end
            return desktops[math.max(1, math.min(next_index, #desktops))]
        end
    end
end

local function step(offset, scope, move_window, monitor_name)
    local monitor
    if monitor_name then
        monitor = hl.get_monitor(monitor_name)
    else
        monitor = hl.get_active_monitor()
    end
    local target = target_desktop(monitor, offset, scope)
    if not target or target == monitor.active_workspace.id then return end
    if move_window then
        hl.dispatch(hl.dsp.window.move({ workspace = target, follow = true }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
end

local function bind_step(key, offset, scope, move_window, description)
    hl.unbind(key)
    hl.bind(key, function() step(offset, scope, move_window) end, { description = description })
end

-- Keep the directions of the existing relative shortcuts.
for _, direction in ipairs({
    { offset = -1, arrow = "Left", page = "Page_Up", wheel = "mouse_down", bracket = "BracketLeft", jump = "Up" },
    { offset = 1, arrow = "Right", page = "Page_Down", wheel = "mouse_up", bracket = "BracketRight", jump = "Down" },
}) do
    local offset = direction.offset
    local side = direction.arrow:lower()
    bind_step("CTRL + SUPER + " .. direction.arrow, offset, "monitor", false, "Workspace: Focus " .. side)
    bind_step("CTRL + SUPER + ALT + " .. direction.arrow, offset, "occupied")
    bind_step("SUPER + " .. direction.page, offset, "monitor")
    bind_step("CTRL + SUPER + " .. direction.page, offset, "monitor")
    bind_step("SUPER + " .. direction.wheel, offset, "all")
    bind_step("CTRL + SUPER + " .. direction.wheel, offset, "monitor")
    bind_step("CTRL + SUPER + " .. direction.bracket, offset, "all")
    bind_step("CTRL + SUPER + " .. direction.jump, offset * 5, "monitor")

    for _, modifier in ipairs({ "SHIFT", "ALT" }) do
        bind_step("SUPER + " .. modifier .. " + " .. direction.wheel, offset, "monitor", true)
    end
    bind_step("SUPER + SHIFT + " .. direction.page, offset, "monitor", true, "Window: Send to workspace " .. side)
    bind_step("SUPER + ALT + " .. direction.page, offset, "monitor", true)
    bind_step("CTRL + SUPER + SHIFT + " .. direction.arrow, offset, "monitor", true)
end

-- Replace the native swipe because its workspace selectors include out-of-range IDs.
hl.gesture({ fingers = 4, direction = "horizontal", action = "unset" })
local swipe_distance
hl.gesture({
    fingers = 4,
    direction = "horizontal",
    action = {
        start = function() swipe_distance = 0 end,
        update = function(event) swipe_distance = swipe_distance + event.delta.x end,
        finish = function(event)
            local distance = hl.get_config("gestures.workspace_swipe_distance")
            local ratio = hl.get_config("gestures.workspace_swipe_cancel_ratio")
            if not event.cancelled and swipe_distance ~= 0 and math.abs(swipe_distance) >= distance * ratio then
                local direction = swipe_distance < 0 and -1 or 1
                if hl.get_config("gestures.workspace_swipe_invert") then direction = -direction end
                step(direction, "monitor")
            end
        end,
    },
})

return {
    step_on_monitor = function(offset, monitor_name)
        if offset == -1 or offset == 1 then step(offset, "monitor", false, monitor_name) end
    end,
}
