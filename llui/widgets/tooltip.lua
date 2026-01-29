local llay = require("init")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local kernel = require("llui.kernel")

local M = {}

function M.tooltip(text, options)
    options = options or {}

    -- Get the hot (hovered) element from kernel
    local hot_id = kernel.hot_id
    if not hot_id then return end

    -- Get element data to check if it has a tooltip
    local data = llay._core.get_element_data(hot_id)
    if not data or not data.found then return end

    -- Use kernel for mouse position (backend-agnostic)
    local mp = kernel.pointer_pos()
    local radius = theme.visuals.corner_radius.small

    llay.Element({
        id = llay.ID("tooltip_" .. hot_id),
        layout = {
            sizing = { width = "FIT", height = "FIT" },
            padding = { 6, 4, 6, 4 }
        },
        floating = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            zIndex = 200,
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
