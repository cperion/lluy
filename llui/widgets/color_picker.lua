local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.color_picker(color, options)
    options = options or {}
    local id_obj = id_sys.get("color_picker", nil, options.id)
    local id_num = id_sys.to_number(id_obj)
    local size = options.size or 20
    local enabled = (options.enabled ~= false)

    -- 1. Logic
    local btn = kernel.button(id_num, { enabled = enabled })

    -- 2. Visuals (Simplified - uses new flat style API)
    local style = theme.interact(btn, { enabled = enabled, focused = false })
    local hovered = btn.hovered or btn.held

    -- 3. Render
    llay.Custom({
        id = id_obj,
        layout = { sizing = { width = size, height = size } }
    }, function(rect, painter)
        -- Checkerboard background (simulated)
        painter.rect(rect, {200, 200, 200, 255}, theme.visuals.corner_radius.tiny)

        -- Color
        painter.rect(rect, color, theme.visuals.corner_radius.tiny)

        -- Border (only if theme specifies one)
        if style.border_width > 0 then
            painter.border(rect, style.border_width, style.border_color)
        end
    end)

    kernel.set_last_item(id_num)
    return color, btn.clicked
end

return M
