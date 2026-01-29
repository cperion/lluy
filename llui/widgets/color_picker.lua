local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")
local atoms = require("llui.widgets.atoms")

-- Define the ColorPicker Component
local ColorPicker = Component.create("color_picker", pointer_intent)

function ColorPicker.render_impl(ctx)
    local color = ctx.options.color
    local size = ctx.options.size or 20
    local hovered = (ctx.state == "hot" or ctx.state == "active")

    llay.Custom({
        id = ctx.id,
        layout = { sizing = { width = size, height = size } }
    }, function(rect, painter)
        -- Checkerboard background (simulated)
        painter.rect(rect, {200, 200, 200, 255}, theme.visuals.corner_radius.tiny)

        -- Color
        painter.rect(rect, color, theme.visuals.corner_radius.tiny)

        -- Border
        local border_col = hovered and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border
        painter.border(rect, 1, border_col)
    end)

    if ctx.clicked then
        return color, true
    end

    return color, false
end

local M = {}
function M.color_picker(color, options)
    options = options or {}
    options.color = color
    return ColorPicker:render(nil, options)
end
return M
