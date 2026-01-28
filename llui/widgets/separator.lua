local llay = require("init")
local theme = require("llui.design.theme")

local M = {}

function M.separator(options)
    options = options or {}
    local spacing = options.spacing or theme.spacing.item_spacing.medium
    local color = theme.visuals.colors.fg_stroke.divider
    
    llay.Custom({
        id = llay.ID_LOCAL("sep"),
        layout = { 
            sizing = { width = "GROW", height = 1 },
            margin = { 0, spacing, 0, spacing }
        }
    }, function(rect, painter)
        painter.rect(rect, theme.visuals.colors.fg_stroke.border, 0)
    end)
end

return M
