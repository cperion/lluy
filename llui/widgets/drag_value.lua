local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")

local M = {}

function M.drag_value(value, speed, min, max, options)
    options = options or {}
    local id = interact.create_id(nil, options)
    speed = speed or 1.0

    local resp = interact.check(id)
    local focused = interact.is_focused(id)

    if resp.pressed then
        interact.focus(id)
        focused = true
    end

    local visual = "inactive"
    if resp.dragging or resp.active then visual = "active"
    elseif resp.hovered then visual = "hovered" end

    local style = theme.interact(visual, { enabled = true, focused = focused })
    local s = theme.spacing

    layout.element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.small,
        border = style.border_width > 0 and {
            width = style.border_width,
            color = resp.active and theme.visuals.colors.midnight or style.border_color
        } or nil,
        layout = {
            sizing = { width = s.drag_value.width, height = s.drag_value.height },
            padding = { s.padding.xs, 0, s.padding.xs, 0 },
            childAlignment = { x = layout.AlignX.CENTER, y = layout.AlignY.CENTER }
        }
    }, function()
        layout.text(string.format("%.2f", value), {
            fontSize = theme.text_styles.monospace.size,
            color = theme.visuals.colors.fg_stroke.text.primary
        })
    end)

    if resp.dragging then
        value = value + (resp.delta.x * speed * 0.1)
        if min and max then value = math.max(min, math.min(max, value)) end
    end

    if focused then
        local step = speed or 1.0
        if interact.key_pressed(interact.Key.LEFT) or interact.key_pressed(interact.Key.DOWN) then
            value = value - step
        elseif interact.key_pressed(interact.Key.RIGHT) or interact.key_pressed(interact.Key.UP) then
            value = value + step
        end
        if min and max then value = math.max(min, math.min(max, value)) end
    end

    return value, id
end

return M
