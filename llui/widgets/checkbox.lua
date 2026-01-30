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
    local style = theme.interact(btn, { enabled = enabled, focused = focused })
    local spacing = theme.spacing
    local icon_size = spacing.icon_width or 14

    -- Construct pure style for atom
    -- Map the semantic styles from theme to the specific needs of the input box
    local atom_style = {
        active_color   = theme.visuals.colors.midnight,
        inactive_color = theme.visuals.colors.bg_fill.button,
        border_color   = style.border_color,
        border_width   = style.border_width,
        check_color    = {255, 255, 255, 255},
        corner_radius  = theme.visuals.corner_radius.tiny,
        show_border    = style.border_width > 0  -- Only show border if theme has one
    }
    
    -- Refinement: Unchecked uses button background color
    if not checked then
        atom_style.inactive_color = theme.visuals.colors.bg_fill.button
    end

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
            -- Pass pure style to atom
            atoms.input_box(rect, painter, checked, false, atom_style)
            -- Note: Focus is now handled by theme.interact() via border_color
            -- If additional focus indication is needed beyond the border,
            -- it can be added here, but the theme handles the standard case
        end)

        llay.Text(label, {
            color = style.text_color,
            fontSize = theme.text_styles.body.size
        })
    end)

    kernel.set_last_item(id_num)
    return checked
end

return M
