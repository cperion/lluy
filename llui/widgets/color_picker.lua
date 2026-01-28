local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.color_picker(color, options)
    options = options or {}
    local id = id_sys.get("color_picker", nil, options.id)
    
    local resp = interact.response(id.id, options)
    local size = options.size or 20

    llay.Custom({
        id = id,
        layout = { sizing = { width = size, height = size } }
    }, function(rect, painter)
        -- Checkerboard background (simulated)
        painter.rect(rect, {200, 200, 200, 255}, theme.visuals.corner_radius.tiny)
        
        -- Color
        painter.rect(rect, color, theme.visuals.corner_radius.tiny)
        
        -- Border
        local border_col = resp.hovered and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border
        painter.border(rect, 1, border_col)
    end)
    
    if resp.clicked then
        -- Placeholder for picking logic
        return color, true 
    end
    
    return color, false
end

return M
