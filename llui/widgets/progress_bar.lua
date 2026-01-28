local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.progress_bar(progress, options)
    options = options or {}
    local id = id_sys.get("progress", nil, options.id)
    local width = options.width or 200
    local height = options.height or 4
    local clamped_progress = math.max(0, math.min(1, progress))

    llay.Custom({
        id = id,
        layout = { sizing = { width = width, height = 16 } }
    }, function(rect, painter)
        atoms.track(rect, painter, clamped_progress, { height = height, radius = height/2 })
    end)
end

return M
