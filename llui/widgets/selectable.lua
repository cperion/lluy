local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")

local M = {}

function M.selectable(label, selected, options)
    options = options or {}
    local id_obj = id_sys.get("sel", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local enabled = (options.enabled ~= false)

    -- 1. Logic
    local btn = kernel.button(id_num, { enabled = enabled })
    local focused = kernel.is_focused(id_num)

    if btn.clicked and options.focusable ~= false then
        kernel.set_focus(id_num)
        focused = true
    end

    local clicked = btn.clicked
    if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
        clicked = true
    end

    -- 2. Visuals
    local visuals = theme.interact(btn, selected, enabled)
    
    -- Specific override for selectable: only show BG if active/hovered/selected
    local bg_color = (selected or btn.hovered or btn.held) 
        and visuals.weak_bg_fill 
        or theme.visuals.colors.transparent

    -- 3. Render
    llay.Element({
        id = id_obj,
        backgroundColor = bg_color,
        cornerRadius = visuals.corner_radius,
        border = focused and { width = 1, color = theme.selection.stroke.color } or nil,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            padding = { 6, 2, 6, 2 }
        }
    }, function()
        llay.Text(label, {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.body.size
        })
    end)

    kernel.set_last_item(id_num)
    if clicked then return true end
    return selected
end

return M
