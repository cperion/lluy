local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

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
            atoms.track(rect, painter, normalized, { height = 4, radius = 2 })
            
            local handle_x = rect.x + (rect.width * normalized)
            local center_y = rect.y + rect.height / 2
            local handle_radius = 8 + (visuals.expansion or 0)
            
            atoms.thumb({ x = handle_x, y = center_y }, handle_radius, painter)
        end)
    end)

    if resp.active then
        local mp = _G.raylib.GetMousePosition()
        local rect = resp.rect
        if rect.width > 0 then
            local local_x = mp.x - rect.x
            local new_norm = local_x / rect.width
            if new_norm < 0 then new_norm = 0 end
            if new_norm > 1 then new_norm = 1 end
            return min + new_norm * (max - min)
        end
    end

    return value
end

return M
