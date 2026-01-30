local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")

local M = {}

local function split_label(text)
    local sep = string.find(text, "##", 1, true)
    return sep and string.sub(text, 1, sep - 1) or text
end

function M.button(label, options)
    options = options or {}
    
    -- 1. Identity
    local id_obj = id_sys.get("btn", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local enabled = (options.enabled ~= false)

    -- 2. Logic
    local btn = kernel.button(id_num, { enabled = enabled })
    local focused = kernel.is_focused(id_num)

    if btn.clicked and options.focusable ~= false then
        kernel.set_focus(id_num)
        focused = true
    end

    -- 3. Visuals (Simplified - focus handled by theme.interact)
    local style = theme.interact(btn, {
        selected = options.selected,
        enabled = enabled,
        focused = focused
    })
    
    local spacing = theme.spacing

    -- 4. Render
    llay.Element({
        id = id_obj,
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        border = { width = style.border_width, color = style.border_color },
        layout = {
            padding = {
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical,
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical
            },
            sizing = { width = options.width or "FIT", height = "FIT" },
            minDimensions = { width = spacing.interact_size.minimum.x, height = spacing.interact_size.minimum.y },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(split_label(label), {
            color = style.text_color,
            fontSize = theme.text_styles.button.size,
            fontWeight = theme.text_styles.button.weight
        })
    end)

    kernel.set_last_item(id_num)
    return btn.clicked
end

return M
