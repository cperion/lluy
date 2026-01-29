local llay = require("init")
local theme = require("llui.design.theme")
local Component = require("llui.component")
local pointer_intent = require("llui.behaviors.pointer_intent")
local atoms = require("llui.widgets.atoms")

-- Define the Toggle Component
local Toggle = Component.create("toggle", pointer_intent)

function Toggle.render_impl(ctx)
    local checked = ctx.options.checked
    local spacing = ctx.spacing

    llay.Custom({
        id = ctx.id,
        layout = { sizing = { width = 32, height = 16 } }
    }, function(rect, painter)
        atoms.track(rect, painter, checked and 1 or 0, { height = rect.height, radius = rect.height / 2 })

        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)

        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)

        -- Focus ring
        if ctx.focused then
            painter.border(rect, 1, theme.selection.stroke.color, rect.height / 2)
        end
    end)

    if ctx.clicked then
        checked = not checked
    end

    -- Keyboard toggle when focused
    if ctx.focused then
        local kernel = require("llui.kernel")
        if kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE) then
            checked = not checked
        end
    end

    return checked
end

local M = {}
function M.toggle(label, checked, options)
    options = options or {}
    options.checked = checked
    return Toggle:render(label, options)
end
return M
