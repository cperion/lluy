local widgets = require("llui.widgets")
local layout = require("llui.layout")

local M = {}

M.id = "explorer"
M.title = "Explorer"
M.default_pos = { x = 120, y = 90 }
M.size = { width = 560, height = 420 }

local items = {
    "home/",
    "dev/",
    "Downloads/",
    "Pictures/",
    "music.flac",
    "notes.txt",
    "README.md",
    "build/",
    "assets/",
    "main.lua",
}

function M.render()
    widgets.label("Quick Access", { style = "heading_3" })

    widgets.scroll_area({ width = "GROW", height = "GROW" }, function()
        for _, name in ipairs(items) do
            widgets.selectable(name, false, { id = "expl_item_" .. name })
        end
    end)

    layout.element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)
end

return M

