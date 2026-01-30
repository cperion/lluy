local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.checkbox(label, checked, options)
    options = options or {}
    local id_obj = id_sys.get("chk", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local enabled = (options.enabled ~= false)

    -- 1. Logic
    local btn = kernel.button(id_num, { enabled = enabled })
    local focused = kernel.is_focused(id_num)

    if btn.clicked and options.focusable ~= false then
        kernel.set_focus(id_num)
        focused = true
    end

    -- Toggle on click or key press
    if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
        checked = not checked
    end
    if btn.clicked then
        checked = not checked
    end

    -- 2. Visuals
    local visuals = theme.interact(btn, checked, enabled)
    local spacing = theme.spacing
    local icon_size = spacing.icon_width or 14

    -- 3. Render
    llay.Element({
        id = id_obj,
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
            if focused then
                painter.border(rect, 1, theme.selection.stroke.color, 2)
            end
        end)

        llay.Text(label, {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.body.size
        })
    end)

    kernel.set_last_item(id_num)
    return checked
end

return M
