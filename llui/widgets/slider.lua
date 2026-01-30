local layout = require("llui.layout")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local interact = require("llui.interact")

local M = {}

function M.slider(value, min, max, width, options)
    options = options or {}
    local id = interact.create_id(nil, options)
    local enabled = (options.enabled ~= false)

    -- Use a dedicated, stable ID for the interactive track
    local track_id = interact.create_id_with_prefix("slider_track", nil, {id = interact._get_key(id) .. "_track"})

    local s = theme.spacing
    width = width or s.slider.width

    local render_val = math.max(min, math.min(max, value))
    local normalized = (render_val - min) / (max - min)

    -- Unified area() primitive with capture for dragging
    local state = interact.check(track_id, { enabled = enabled })
    local focused = interact.is_focused(track_id)

    -- Focus on press
    if state.pressed then
        interact.focus(track_id)
        focused = true
    end

    local style = theme.interact(state, { enabled = enabled, focused = focused })

    layout.element({
        id = id,
        layout = {
            sizing = { width = width, height = s.slider.height },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        layout.custom({
            id = track_id,
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            atoms.track(rect, painter, normalized, { 
                height = 4, 
                radius = 2,
                track_color = theme.visuals.colors.bg_fill.track,
                fill_color = theme.selection.bg_fill
            })

            local handle_x = rect.x + (rect.width * normalized)
            local center_y = rect.y + rect.height / 2
            local handle_radius = 8 + (style.expansion or 0)

            atoms.thumb({ x = handle_x, y = center_y }, handle_radius, painter, theme.visuals.colors.fg_stroke.icon)

            -- Focus ring
            if focused then
                painter.circle({ x = handle_x, y = center_y }, handle_radius + 3, {0,0,0,0})
                painter.circle_border({ x = handle_x, y = center_y }, handle_radius + 3, 1, theme.selection.stroke.color)
            end
        end)
    end)

    -- Get track rect for value calculation
    local track_rect = layout.get_rect(track_id)

    -- Update value on drag
    if state.dragging and track_rect.found and track_rect.width > 0 then
        local ptr = interact.pointer()
        local local_x = ptr.x - track_rect.x
        local new_norm = math.max(0, math.min(1, local_x / track_rect.width))
        return min + new_norm * (max - min), id
    end

    -- Update value on press (jump to position)
    if state.pressed and track_rect.found and track_rect.width > 0 then
        local ptr = interact.pointer()
        local local_x = ptr.x - track_rect.x
        local new_norm = math.max(0, math.min(1, local_x / track_rect.width))
        return min + new_norm * (max - min), id
    end

    -- Keyboard interaction
    if focused then
        local step = options.step or (max - min) / 100
        if interact.key_pressed(interact.Key.LEFT) or interact.key_pressed(interact.Key.DOWN) then
            value = math.max(min, value - step)
        elseif interact.key_pressed(interact.Key.RIGHT) or interact.key_pressed(interact.Key.UP) then
            value = math.min(max, value + step)
        end
    end

    return value, id
end

return M
