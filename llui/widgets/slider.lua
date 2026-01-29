local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local Draggable = require("llui.behaviors.draggable")

local M = {}

function M.slider(value, min, max, width, options)
    options = options or {}
    local id = id_sys.get("slider", nil, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)
    local s = theme.spacing

    width = width or s.slider_width

    local render_val = math.max(min, math.min(max, value))
    local normalized = (render_val - min) / (max - min)
    
    -- Track rect for drag calculations
    local track_rect = nil

    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = 16 },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("track"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            track_rect = rect
            
            atoms.track(rect, painter, normalized, { height = 4, radius = 2 })
            
            local handle_x = rect.x + (rect.width * normalized)
            local center_y = rect.y + rect.height / 2
            local handle_radius = 8 + (visuals.expansion or 0)
            
            atoms.thumb({ x = handle_x, y = center_y }, handle_radius, painter)
            
            -- Focus ring around handle
            if resp.focused then
                painter.circle({ x = handle_x, y = center_y }, handle_radius + 3, {0,0,0,0})
                painter.circle_border({ x = handle_x, y = center_y }, handle_radius + 3, 1, theme.selection.stroke.color)
            end
        end)
    end)

    -- Use Draggable behavior for slider interaction
    -- This provides consistent capture semantics with other widgets
    local drag = Draggable.update(id.id, { hovered = resp.hovered })
    
    if drag.dragging and track_rect and track_rect.width > 0 then
        local mp = _G.raylib.GetMousePosition()
        local local_x = mp.x - track_rect.x
        local new_norm = local_x / track_rect.width
        if new_norm < 0 then new_norm = 0 end
        if new_norm > 1 then new_norm = 1 end
        return min + new_norm * (max - min)
    end

    -- Keyboard interaction (when focused)
    if resp.focused then
        local step = (max - min) / 100 -- 1% step
        if options.step then
            step = options.step
        end
        if _G.raylib.IsKeyPressed(_G.raylib.KEY_LEFT) or _G.raylib.IsKeyPressed(_G.raylib.KEY_DOWN) then
            value = math.max(min, value - step)
        elseif _G.raylib.IsKeyPressed(_G.raylib.KEY_RIGHT) or _G.raylib.IsKeyPressed(_G.raylib.KEY_UP) then
            value = math.min(max, value + step)
        end
    end

    return value
end

return M
