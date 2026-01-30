local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.toggle(label, checked, options)
    options = options or {}
    local id = interact.create_id(label, options)
    local enabled = (options.enabled ~= false)

    -- Unified area() primitive with bubbling
    local state = interact.check(id, { enabled = enabled })
    local focused = interact.is_focused(id)

    if state.clicked and options.focusable ~= false then
        interact.focus(id)
        focused = true
    end

    if state.clicked then
        checked = not checked
    end

    -- Keyboard toggle when focused
    if focused then
        if interact.key_pressed(interact.Key.ENTER) or interact.key_pressed(interact.Key.SPACE) then
            checked = not checked
        end
    end

    -- Visuals
    local style = theme.interact(state, { selected = checked, enabled = enabled, focused = focused })
    local s = theme.spacing

    -- Render
    layout.custom({
        id = id,
        layout = { sizing = { width = s.toggle.width, height = s.toggle.height } }
    }, function(rect, painter)
        -- Track background
        local track_col = checked and style.bg_color or theme.visuals.colors.bg_fill.track
        painter.rect(rect, track_col, rect.height / 2)
        
        -- Border
        if style.border_width > 0 then
            painter.border(rect, style.border_width, style.border_color, rect.height / 2)
        end

        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)

        -- Knob
        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)
    end)

    return checked, id
end

return M
