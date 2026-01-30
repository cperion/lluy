local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local kernel = require("llui.kernel")

local M = {}

function M.drag_value(value, speed, min, max, options)
    options = options or {}
    local id = id_sys.get("drag", nil, options.id)
    local id_num = id_sys.to_number(id)
    speed = speed or 1.0

    -- Use kernel drag primitive
    local drag = kernel.drag(id_num)
    local hovered = kernel.is_hot(id_num)
    local focused = kernel.is_focused(id_num)

    -- Determine visual state
    local visual_state = "inactive"
    if drag.dragging then
        visual_state = "active"
    elseif hovered then
        visual_state = "hovered"
    end

    -- Use new flat style API with focus support
    local style = theme.interact(visual_state, { enabled = true, focused = focused })

    -- Override border color for dragging state
    local border_color = drag.dragging and theme.visuals.colors.midnight or style.border_color

    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.small,
        border = style.border_width > 0 and {
            width = style.border_width,
            color = border_color
        } or nil,
        layout = {
            sizing = { width = 60, height = 20 },
            padding = { 4, 0, 4, 0 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(string.format("%.2f", value), {
            fontSize = theme.text_styles.monospace.size,
            color = theme.visuals.colors.fg_stroke.text.primary
        })
    end)

    -- Handle drag to update value
    if drag.dragging then
        local delta = drag.delta
        value = value + (delta.x * speed * 0.1)
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end

    -- Keyboard adjustment when focused
    if focused then
        local step = speed or 1.0
        if kernel.is_key_pressed(kernel.Key.LEFT) or kernel.is_key_pressed(kernel.Key.DOWN) then
            value = value - step
        elseif kernel.is_key_pressed(kernel.Key.RIGHT) or kernel.is_key_pressed(kernel.Key.UP) then
            value = value + step
        end
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end

    kernel.set_last_item(id_num)
    return value
end

return M
