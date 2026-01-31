local state = require("llui.state")

local M = {}

function M.load(editor_id, defaults)
    local s = state.scope("graph_editor_" .. tostring(editor_id))
    local v = s.persistent("view", nil)
    if v then
        return v, s
    end

    defaults = defaults or {}
    v = {
        pan = defaults.pan or { x = 0, y = 0 },
        zoom = defaults.zoom or 1.0,
        zoom_target = defaults.zoom or 1.0,
        zoom_anchor = nil,
        active = { kind = nil },
        selection = { set = {}, order = {} },
        drag = { start_world = nil, items = nil },
        pan_drag = { start_screen = nil, start_pan = nil },
        box = { active = false, start_world = nil, end_world = nil },
        connect = { active = false, from = nil, to_hover = nil, mouse_world = nil },
        minimap = { rect = nil, dragging = false },
        frame = { rect = nil, mouse_screen = nil, mouse_world = nil },
    }

    s.set_persistent("view", v)
    return v, s
end

function M.persist(scope, view)
    scope.set_persistent("view", view)
end

return M

