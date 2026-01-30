local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")

local M = {}

function M.label(text, options)
    options = options or {}
    local id = interact.create_id(text, options)
    local style = options.style or "body"
    local text_style = theme.text_styles[style] or theme.text_styles.body
    local color = options.color or theme.visuals.colors.fg_stroke.text.primary

    layout.text(text, {
        id = id,
        color = color,
        fontSize = text_style.size,
        fontWeight = text_style.weight
    })

    return id
end

return M
