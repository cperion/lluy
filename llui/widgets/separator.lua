local llay = require("init")
local layout = require("llui.layout")
local theme = require("llui.design.theme")

local M = {}

function M.separator(options)
    options = options or {}
    local s = theme.spacing
    local spacing = options.spacing or s.separator.spacing
    local color = theme.visuals.colors.fg_stroke.divider
    
    layout.custom({
        id = llay.ID_LOCAL("sep"),
        layout = { 
            sizing = { width = "GROW", height = s.separator.height },
            margin = { 0, spacing, 0, spacing }
        }
    }, function(rect, painter)
        painter.rect(rect, theme.visuals.colors.fg_stroke.border, 0)
    end)
end

return M
