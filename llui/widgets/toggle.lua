local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.toggle(label, checked, options)
    options = options or {}
    local id = id_sys.get("toggle", label, options.id)
    local resp = interact.response(id.id, options)
    
    llay.Custom({
        id = id,
        layout = { sizing = { width = 32, height = 16 } }
    }, function(rect, painter)
        atoms.track(rect, painter, checked and 1 or 0, { height = rect.height, radius = rect.height / 2 })
        
        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)
        
        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)
        
        -- Focus ring
        if resp.focused then
            painter.border(rect, 1, theme.selection.stroke.color, rect.height / 2)
        end
    end)

    -- Click or keyboard toggle
    if resp.clicked then 
        checked = not checked 
    elseif resp.focused and (_G.raylib.IsKeyPressed(_G.raylib.KEY_ENTER) or _G.raylib.IsKeyPressed(_G.raylib.KEY_SPACE)) then
        checked = not checked
    end
    return checked
end

return M
