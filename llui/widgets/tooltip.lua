-- Tooltip Widget
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local interact = require("llui.interact")

local M = {}

function M.tooltip(text, target_id_handle, options)
    options = options or {}

    -- target_id_handle is now REQUIRED (no implicit "last item")
    if not target_id_handle then
        error("tooltip: target_id_handle is required (pass the ID handle returned by the widget)")
    end

    -- Check if target is hovered
    local state = interact.check(target_id_handle)
    if not state.hovered then
        return
    end

    -- Get element rect using layout module
    local rect = layout.get_rect(target_id_handle)
    if not rect.found then
        return
    end

    -- Get mouse position
    local ptr = interact.pointer()
    local s = theme.spacing
    local radius = theme.visuals.corner_radius.small

    -- Render tooltip via layout
    layout.element({
        layout = {
            sizing = { width = "FIT", height = "FIT" },
            padding = { s.padding.sm, s.padding.xs, s.padding.sm, s.padding.xs }
        },
        floating = {
            zIndex = 200,
            offset = { x = ptr.x + s.padding.md, y = ptr.y + s.padding.md }
        }
    }, function()
        layout.custom({
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            atoms.frame(rect, painter, {
                bg_fill = theme.visuals.colors.bg_fill.primary,
                bg_stroke = { width = 1, color = theme.visuals.colors.fg_stroke.border },
                corner_radius = radius
            }, { shadow = theme.visuals.shadows.medium })
        end)

        layout.text(text, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.caption.size
        })
    end)
end

return M
