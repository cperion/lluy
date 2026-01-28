local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.tooltip(text, options)
    options = options or {}
    local last = interact.get_last_response()
    if not last or not last.hovered then return end
    
    local mp = _G.raylib.GetMousePosition()
    local radius = theme.visuals.corner_radius.small

    llay.Element({
        id = llay.ID("tooltip_" .. (last.id or "unknown")),
        layout = {
            sizing = { width = "FIT", height = "FIT" },
            padding = { 6, 4, 6, 4 }
        },
        floating = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            zIndex = 200, -- Above most things
            offset = { x = mp.x + 12, y = mp.y + 12 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("bg"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            atoms.frame(rect, painter, {
                bg_fill = theme.visuals.colors.bg_fill.primary,
                bg_stroke = { width = 1, color = theme.visuals.colors.fg_stroke.border },
                corner_radius = radius
            }, { shadow = theme.visuals.shadows.medium })
        end)

        llay.Text(text, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.caption.size
        })
    end)
end

return M

