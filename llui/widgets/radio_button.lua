local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.radio_button(label, checked, options)
    options = options or {}
    local id = id_sys.get("radio", label, options.id)

    local resp = interact.response(id.id, options)
    local spacing = theme.spacing
    local icon_size = spacing.icon_width or 14

    -- Focus ring color
    local focus_color = resp.focused and theme.selection.stroke.color or nil

    llay.Element({
        id = id,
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
            if resp.focused then
                painter.border(rect, 1, theme.selection.stroke.color, rect.width / 2)
            end
        end)

        llay.Text(label, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.body.size
        })
    end)

    if resp.clicked then return true end
    return checked
end

return M
