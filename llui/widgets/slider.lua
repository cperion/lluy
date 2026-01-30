local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local kernel = require("llui.kernel")

local M = {}

function M.slider(value, min, max, width, options)
    options = options or {}
    local id = id_sys.get("slider", nil, options.id)
    local id_num = id_sys.to_number(id)
    local enabled = (options.enabled ~= false)

    -- Use a dedicated, stable ID for the interactive track so hit-testing targets the slider (not a local child).
    local track_id = llay.ID(id_num .. "_track")
    local track_id_num = track_id.id

    local s = theme.spacing
    width = width or s.slider_width

    local render_val = math.max(min, math.min(max, value))
    local normalized = (render_val - min) / (max - min)

    -- Use kernel drag primitive
    local drag = kernel.drag(track_id_num)

    -- Determine visual state via new interact helper with focus support
    local focused = kernel.is_focused(track_id_num)
    local style = theme.interact(drag, { enabled = enabled, focused = focused })

    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = 16 },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        llay.Custom({
            id = track_id,
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            -- Pure atoms usage with explicit colors
            atoms.track(rect, painter, normalized, { 
                height = 4, 
                radius = 2,
                track_color = theme.visuals.colors.bg_fill.track,
                fill_color = theme.selection.bg_fill
            })

            local handle_x = rect.x + (rect.width * normalized)
            local center_y = rect.y + rect.height / 2
            local handle_radius = 8 + (style.expansion or 0)

            -- Pure thumb with explicit color
            atoms.thumb({ x = handle_x, y = center_y }, handle_radius, painter, theme.visuals.colors.fg_stroke.icon)

            -- Handle-specific focus ring (sliders need this because the handle moves)
            if focused then
                painter.circle({ x = handle_x, y = center_y }, handle_radius + 3, {0,0,0,0})
                painter.circle_border({ x = handle_x, y = center_y }, handle_radius + 3, 1, theme.selection.stroke.color)
            end
        end)
    end)

    -- Bounding box comes from previous frame layout (correct for immediate-mode interactions)
    local track_rect = nil
    local rect = llay.get_rect(track_id_num)
    if rect.found and rect.width > 0 then
        track_rect = rect
    end

    -- Handle drag to update value
    if drag.dragging and track_rect and track_rect.width > 0 then
        local mp = kernel.pointer_pos()
        local local_x = mp.x - track_rect.x
        local new_norm = local_x / track_rect.width
        if new_norm < 0 then new_norm = 0 end
        if new_norm > 1 then new_norm = 1 end
        kernel.set_last_item(track_id_num)
        return min + new_norm * (max - min)
    end

    -- Handle press to jump to position
    if drag.pressed and track_rect and track_rect.width > 0 then
        local mp = kernel.pointer_pos()
        local local_x = mp.x - track_rect.x
        local new_norm = local_x / track_rect.width
        if new_norm < 0 then new_norm = 0 end
        if new_norm > 1 then new_norm = 1 end
        kernel.set_last_item(track_id_num)
        return min + new_norm * (max - min)
    end

    -- Keyboard interaction (when focused)
    if focused then
        local step = (max - min) / 100 -- 1% step
        if options.step then
            step = options.step
        end
        if kernel.is_key_pressed(kernel.Key.LEFT) or kernel.is_key_pressed(kernel.Key.DOWN) then
            value = math.max(min, value - step)
        elseif kernel.is_key_pressed(kernel.Key.RIGHT) or kernel.is_key_pressed(kernel.Key.UP) then
            value = math.min(max, value + step)
        end
    end

    kernel.set_last_item(track_id_num)
    return value
end

return M
