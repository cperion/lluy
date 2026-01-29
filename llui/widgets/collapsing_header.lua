local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")
local memory = require("llui.memory")

-- Define the CollapsingHeader Component
local CollapsingHeader = Component.create("header", pointer_intent)

function CollapsingHeader.render_impl(ctx)
    local default_open = ctx.options.default_open or false
    local is_open = memory.get_state(ctx.id_num, default_open)

    llay.Element({
        id = ctx.id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            padding = { 0, 4, 0, 4 },
            childGap = 4,
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        -- Arrow Icon
        llay.Custom({
            id = llay.ID_LOCAL("arrow"),
            layout = { sizing = { width = 12, height = 12 } }
        }, function(rect, painter)
             local atoms = require("llui.widgets.atoms")
             atoms.arrow(
                {x=rect.x+rect.width/2, y=rect.y+rect.height/2},
                8,
                is_open and "down" or "right",
                theme.visuals.colors.fg_stroke.icon,
                painter
             )
        end)

        llay.Text(ctx.label, { 
            fontSize = theme.text_styles.body.size, 
            fontWeight = "BOLD", 
            color = theme.visuals.colors.fg_stroke.text.primary 
        })
    end)

    -- Toggle on click
    if ctx.clicked then
        is_open = not is_open
        memory.set_state(ctx.id_num, is_open)
    end

    return is_open
end

local M = {}
function M.collapsing_header(label, options, children_fn)
    -- Handle children_fn being passed as second argument (legacy pattern)
    if type(options) == "function" then
        children_fn = options
        options = {}
    end
    options = options or {}

    local is_open = CollapsingHeader:render(label, options)

    if is_open and children_fn then
        llay.Element({
            layout = {
                padding = { 20, 0, 0, 0 },
                sizing = { width = "GROW", height = "FIT" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
            }
        }, children_fn)
    end

    return is_open
end
return M
