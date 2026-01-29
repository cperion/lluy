local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")

-- Define the Selectable Component
local Selectable = Component.create("sel", pointer_intent)

function Selectable.render_impl(ctx)
    local selected = ctx.options.selected
    local label = ctx.label

    -- Only draw background if selected or hovered/active (like egui)
    local bg_color = (selected or ctx.state == "hot" or ctx.state == "active") 
        and ctx.visuals.weak_bg_fill 
        or theme.visuals.colors.transparent

    llay.Element({
        id = ctx.id,
        backgroundColor = bg_color,
        cornerRadius = ctx.visuals.corner_radius,
        border = ctx.focused and {
            width = 1,
            color = theme.selection.stroke.color
        } or nil,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            padding = { 6, 2, 6, 2 }
        }
    }, function()
        llay.Text(label, {
            color = ctx.visuals.fg_stroke.color,
            fontSize = theme.text_styles.body.size
        })
    end)

    -- Keyboard selection when focused
    if ctx.focused then
        local kernel = require("llui.kernel")
        if kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE) then
            return true
        end
    end

    if ctx.clicked then
        return true
    end

    return selected
end

local M = {}
function M.selectable(label, selected, options)
    options = options or {}
    options.selected = selected
    return Selectable:render(label, options)
end
return M
