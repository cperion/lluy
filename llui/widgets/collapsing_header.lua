local layout = require("llui.layout")
local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local state = require("llui.state")

local M = {}

function M.collapsing_header(label, options, children_fn)
    -- Handle children_fn being passed as second argument
    if type(options) == "function" then
        children_fn = options
        options = {}
    end
    options = options or {}

    -- Identity
    local id = interact.create_id(label, options)
    local default_open = options.default_open or false

    -- State
    local is_open = state.persistent(id, default_open)

    -- Logic - unified area() primitive with bubbling
    local resp = interact.check(id)

    if resp.clicked then
        is_open = not is_open
        state.set_persistent(id, is_open)
    end

    -- Visuals
    local style = theme.interact(resp, { enabled = true, focused = false })
    local s = theme.spacing

    -- Render header
    layout.element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT,
            padding = { 0, s.padding.xs, 0, s.padding.xs },
            childGap = s.gap.xs,
            childAlignment = { y = layout.AlignY.CENTER }
        }
    }, function()
        -- Arrow Icon
        layout.custom({
            id = llay.ID_LOCAL("arrow"),
            layout = { sizing = { width = s.icon.sm, height = s.icon.sm } }
        }, function(rect, painter)
             local atoms = require("llui.widgets.atoms")
             atoms.arrow(
                {x=rect.x+rect.width/2, y=rect.y+rect.height/2},
                s.icon.xs,
                is_open and "down" or "right",
                theme.visuals.colors.fg_stroke.icon,
                painter
             )
        end)

        layout.text(label, {
            fontSize = theme.text_styles.body.size,
            fontWeight = "BOLD",
            color = style.text_color
        })
    end)

    -- Render children if open
    if is_open and children_fn then
        layout.element({
            layout = {
                padding = { s.indent, 0, 0, 0 },
                sizing = { width = "GROW", height = "FIT" },
                layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM
            }
        }, children_fn)
    end

    return is_open, id
end

return M
