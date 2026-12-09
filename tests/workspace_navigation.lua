-- Run from the fork root: lua tests/workspace_navigation.lua
package.path = "dots/.config/hypr/?.lua;" .. package.path

local laptop = { name = "eDP-1", enabled = true }
local external = { name = "HDMI-A-1", enabled = true }
local monitors = { laptop, external }
local workspaces = {}
local active_monitor = laptop
local binds, events, calls = {}, {}, {}
local swipe

local function add_workspace(id, monitor, windows)
    local workspace = { id = id, monitor = monitor, windows = windows or 0 }
    workspaces[id] = workspace
    return workspace
end

for id = 1, 10 do
    add_workspace(id, id >= 4 and id <= 6 and external or laptop)
end
workspaces[7].windows = 1
laptop.active_workspace = workspaces[3]
external.active_workspace = workspaces[4]
add_workspace(50, laptop, 1)
add_workspace(2147483644, laptop)
add_workspace(-1, laptop, 1).special = true

local function emit(event, ...)
    for _, callback in ipairs(events[event] or {}) do callback(...) end
end

local function dispatcher(kind)
    return function(args)
        return { kind = kind, args = args }
    end
end

hl = {
    get_monitors = function() return monitors end,
    get_monitor = function(name)
        for _, monitor in ipairs(monitors) do
            if monitor.name == name then return monitor end
        end
    end,
    get_active_monitor = function() return active_monitor end,
    get_last_workspace = function(monitor) return monitor.previous_workspace end,
    get_workspace = function(id) return workspaces[id] end,
    get_workspaces = function()
        local list = {}
        for _, workspace in pairs(workspaces) do list[#list + 1] = workspace end
        return list
    end,
    get_config = function(option)
        return ({
            ["gestures.workspace_swipe_cancel_ratio"] = 0.2,
            ["gestures.workspace_swipe_distance"] = 700,
            ["gestures.workspace_swipe_invert"] = true,
        })[option]
    end,
    on = function(event, callback)
        events[event] = events[event] or {}
        table.insert(events[event], callback)
    end,
    gesture = function(spec)
        assert(spec.fingers == 4 and spec.direction == "horizontal")
        assert(swipe == nil)
        if spec.action ~= "unset" then swipe = spec.action end
    end,
    timer = function() end,
    workspace_rule = function() end,
    layer_rule = function() end,
    bind = function(key, callback) binds[key] = callback end,
    unbind = function(key) binds[key] = nil end,
    dsp = {
        focus = dispatcher("focus"),
        workspace = { move = dispatcher("move workspace") },
        window = { move = dispatcher("move window") },
        global = dispatcher("global"),
    },
    dispatch = function(call)
        calls[#calls + 1] = call
        local args = call.args
        if call.kind == "focus" then
            if args.monitor then
                active_monitor = args.monitor
            else
                local workspace = workspaces[args.workspace] or add_workspace(args.workspace, active_monitor)
                active_monitor = workspace.monitor
                active_monitor.previous_workspace = active_monitor.active_workspace
                active_monitor.active_workspace = workspace
                emit("workspace.active", workspace)
            end
        elseif call.kind == "move workspace" then
            workspaces[args.workspace].monitor = args.monitor
        end
    end,
}

local navigation = require("custom.workspace_navigation")
local widgets = require("custom.widget_workspace")
emit("config.reloaded")

local function check_workspace(expected_kind, expected_id)
    local call = assert(table.remove(calls), "expected a workspace operation")
    assert(call.kind == expected_kind, call.kind)
    assert(call.args.workspace == expected_id, tostring(call.args.workspace))
end

binds["CTRL + SUPER + Right"]()
check_workspace("focus", 7) -- Monitor cycles skip desks assigned to the other screen.
binds["CTRL + SUPER + ALT + Right"]()
assert(#calls == 0) -- Only desk 7 on this monitor has a window.
binds["SUPER + SHIFT + Page_Up"]()
check_workspace("move window", 3)
binds["SUPER + mouse_down"]()
check_workspace("focus", 6) -- The plain wheel also visits the second monitor.
navigation.step_on_monitor(-1, laptop.name)
check_workspace("focus", 3) -- The bar scroll follows the clicked bar's monitor.

laptop.active_workspace = workspaces[10]
binds["SUPER + mouse_up"]()
binds["CTRL + SUPER + Down"]()
assert(#calls == 0)

for _, id in ipairs({ 50, 2147483644 }) do
    laptop.active_workspace = workspaces[id]
    emit("workspace.active", workspaces[id])
    for key = 1, 10 do assert(workspace_in_group(key) == key) end
    binds["SUPER + Page_Down"]()
    check_workspace("focus", 3)
end

-- Swipes commit only after crossing the configured distance and obey inversion.
swipe.start({ delta = { x = -10 } })
swipe.finish({ cancelled = false })
assert(#calls == 0)
swipe.start({ delta = { x = -10 } })
swipe.update({ delta = { x = -150 } })
swipe.finish({ cancelled = true })
assert(#calls == 0)
swipe.start({ delta = { x = -10 } })
swipe.update({ delta = { x = -150 } })
swipe.finish({ cancelled = false })
check_workspace("focus", 7)

-- Widgets have their own desktop and retain the correct return destination per monitor.
widgets.toggle(laptop.name)
check_workspace("focus", 11)
assert(table.remove(calls).args.monitor == laptop)
local window = { workspace = workspaces[11] }
emit("window.open", window)
assert(calls[#calls].args.follow == false and calls[#calls].args.window == window)
check_workspace("move window", 7)

widgets.toggle(external.name)
check_workspace("focus", 11)
assert(table.remove(calls).args.monitor == external)
assert(table.remove(calls).kind == "move workspace")
check_workspace("focus", 7)
assert(laptop.active_workspace.id == 7 and external.active_workspace.id == 11)

-- Reloading Lua while Widgets is open can use the compositor's per-monitor history.
package.loaded["custom.widget_workspace"] = nil
widgets = require("custom.widget_workspace")
emit("config.reloaded")
widgets.close(external.name)
check_workspace("focus", 6)
widgets.close(external.name)
assert(#calls == 0)
widgets.toggle("unplugged")
assert(#calls == 0)

print("Workspace navigation tests passed")
