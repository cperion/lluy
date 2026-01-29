local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")

-- Helper to clean label
local function split_label(text)
    local sep = string.find(text, "##", 1, true)
    return sep and string.sub(text, 1, sep - 1) or text
end

-- Define the Button Component
local Button = Component.create("btn", pointer_intent)

function Button.render_impl(ctx)
    local spacing = ctx.spacing

    -- Llay render
    llay.Element({
        id = ctx.id, -- Llay accepts the struct here
        backgroundColor = ctx.visuals.bg_fill,
        cornerRadius = ctx.visuals.corner_radius,
        border = {
            width = ctx.visuals.bg_stroke.width,
            color = ctx.border_color
        },
        layout = {
            padding = {
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical,
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical
            },
            sizing = { width = ctx.options.width or "FIT", height = "FIT" },
            minDimensions = {
                width = spacing.interact_size.minimum.x,
                height = spacing.interact_size.minimum.y
            },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(split_label(ctx.label), {
            color = ctx.visuals.fg_stroke.color,
            fontSize = theme.text_styles.button.size,
            fontWeight = theme.text_styles.button.weight
        })
    end)

    return ctx.clicked
end

-- Export the render function directly
local M = {}
function M.button(text, options)
    return Button:render(text, options)
end
return M
