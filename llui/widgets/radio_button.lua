local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")
local atoms = require("llui.widgets.atoms")

-- Define the RadioButton Component
local RadioButton = Component.create("radio", pointer_intent)

function RadioButton.render_impl(ctx)
    local checked = ctx.options.checked
    local label = ctx.label
    local spacing = ctx.spacing
    local icon_size = spacing.icon_width or 14

    llay.Element({
        id = ctx.id,
        layout = {
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = spacing.item_spacing.small,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Custom({
            id = llay.IDI_LOCAL("circle", 0),
            layout = { sizing = { width = icon_size, height = icon_size } }
        }, function(rect, painter)
            atoms.input_box(rect, painter, checked, true)
            -- Focus ring
            if ctx.focused then
                painter.border(rect, 1, theme.selection.stroke.color, rect.width / 2)
            end
        end)

        llay.Text(label, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.body.size
        })
    end)

    if ctx.clicked then
        return true
    end

    return checked
end

local M = {}
function M.radio_button(label, checked, options)
    options = options or {}
    options.checked = checked
    return RadioButton:render(label, options)
end
return M
