local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.toggle(label, checked, options)
    options = options or {}
    local id_obj = id_sys.get("toggle", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local enabled = (options.enabled ~= false)

    -- 1. Logic
    local btn = kernel.button(id_num, { enabled = enabled })
    local focused = kernel.is_focused(id_num)

    if btn.clicked and options.focusable ~= false then
        kernel.set_focus(id_num)
        focused = true
    end

    if btn.clicked then
        checked = not checked
    end

    -- Keyboard toggle when focused
    if focused then
        if kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE) then
            checked = not checked
        end
    end

    -- 2. Visuals (Simplified - uses new flat style API)
    local style = theme.interact(btn, { selected = checked, enabled = enabled, focused = focused })
    local spacing = theme.spacing

    -- 3. Render
    llay.Custom({
        id = id_obj,
        layout = { sizing = { width = 32, height = 16 } }
    }, function(rect, painter)
        -- Track background
        local track_col = checked and style.bg_color or theme.visuals.colors.bg_fill.track
        painter.rect(rect, track_col, rect.height / 2)
        
        -- Border - only draw if theme specifies a border width
        if style.border_width > 0 then
            painter.border(rect, style.border_width, style.border_color, rect.height / 2)
        end

        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)

        -- Knob
        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)
    end)

    kernel.set_last_item(id_num)
    return checked
end

return M
