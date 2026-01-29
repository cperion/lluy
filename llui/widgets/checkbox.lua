local llay = require("init")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")

local Checkbox = Component.create("chk", pointer_intent)

function Checkbox.render_impl(ctx)
    -- Checkbox specific args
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
            id = llay.IDI_LOCAL("box", 0),
            layout = { sizing = { width = icon_size, height = icon_size } }
        }, function(rect, painter)
            atoms.input_box(rect, painter, checked, false)
            if ctx.focused then
                painter.border(rect, 1, theme.selection.stroke.color, 2)
            end
        end)

        llay.Text(label, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.body.size
        })
    end)

    if ctx.clicked then
        return not checked
    end
    return checked
end

local M = {}
function M.checkbox(label, checked, options)
    -- Pass checked via options to keep render signature generic
    options = options or {}
    options.checked = checked
    return Checkbox:render(label, options)
end
return M
