local layout = require("llui.layout")
local interact = require("llui.interact")

local M = {}

function M.image(texture_id, width, height, options)
    options = options or {}
    local id = interact.create_id(nil, options)
    local tint = options.tint or {255, 255, 255, 255}

    layout.custom({
        id = id,
        layout = { sizing = { width = width, height = height } }
    }, function(rect, painter)
        if painter.texture then
            painter.texture(texture_id, rect, tint)
        else
            painter.rect(rect, {255, 0, 255, 255}, 0)
        end
    end)

    return id
end

return M
