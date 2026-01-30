local layout = require("llui.layout")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local interact = require("llui.interact")

local M = {}

function M.progress_bar(progress, options)
    options = options or {}
    local s = theme.spacing
    local id = interact.create_id(nil, options)
    local width = options.width or 200
    local height = options.height or s.progress_bar.height
    local clamped_progress = math.max(0, math.min(1, progress))

    layout.custom({
        id = id,
        layout = { sizing = { width = width, height = s.component.md } }
    }, function(rect, painter)
        atoms.track(rect, painter, clamped_progress, { height = height, radius = height/2 })
    end)

    return id
end

return M
