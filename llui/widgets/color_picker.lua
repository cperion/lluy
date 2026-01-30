local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.color_picker(color, options)
    options = options or {}
    local s = theme.spacing
    local id = interact.create_id(nil, options)
    local size = options.size or s.color_picker.size
    local enabled = (options.enabled ~= false)

    -- Unified check() primitive with bubbling
    local resp = interact.check(id, { enabled = enabled })

    -- Visuals
    local style = theme.interact(resp, { enabled = enabled, focused = false })

    -- Render
    layout.custom({
        id = id,
        layout = { sizing = { width = size, height = size } }
    }, function(rect, painter)
        -- Checkerboard background
        painter.rect(rect, {200, 200, 200, 255}, theme.visuals.corner_radius.tiny)

        -- Color
        painter.rect(rect, color, theme.visuals.corner_radius.tiny)

        -- Border
        if style.border_width > 0 then
            painter.border(rect, style.border_width, style.border_color)
        end
    end)

    return color, resp.clicked, id
end

return M
