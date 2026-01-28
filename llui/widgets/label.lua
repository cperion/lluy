local llay = require("init")
local theme = require("llui.design.theme")

local M = {}

function M.label(text, options)
    options = options or {}
    local style = options.style or "body"
    local text_style = theme.text_styles[style] or theme.text_styles.body
    local color = options.color or theme.visuals.colors.fg_stroke.text.primary

    llay.Text(text, {
        color = color,
        fontSize = text_style.size,
        fontWeight = text_style.weight
    })
end

return M
