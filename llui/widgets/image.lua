local llay = require("init")
local id_sys = require("llui.id")

local M = {}

function M.image(texture_id, width, height, options)
    options = options or {}
    local id = id_sys.get("image", nil, options.id)
    local tint = options.tint or {255, 255, 255, 255}
    
    llay.Custom({
        id = id,
        layout = { sizing = { width = width, height = height } }
    }, function(rect, painter)
        if painter.texture then
            painter.texture(texture_id, rect, tint)
        else
            -- Fallback if texture not implemented
            painter.rect(rect, {255, 0, 255, 255}, 0)
        end
    end)
end

return M
