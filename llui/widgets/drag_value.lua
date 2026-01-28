local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.drag_value(value, speed, min, max, options)
    options = options or {}
    local id = id_sys.get("drag", nil, options.id)
    speed = speed or 1.0
    
    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)
    
    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.small,
        border = {
            width = 1,
            color = (resp.active or resp.hovered) and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border
        },
        layout = {
            sizing = { width = 60, height = 20 },
            padding = { 4, 0, 4, 0 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(string.format("%.2f", value), { 
            fontSize = theme.text_styles.monospace.size, 
            color = theme.visuals.colors.fg_stroke.text.primary
        })
    end)
    
    if resp.active then
        local delta = _G.raylib.GetMouseDelta()
        value = value + (delta.x * speed * 0.1)
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end
    
    return value
end

return M
