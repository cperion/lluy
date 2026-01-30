local layout = require("llui.layout")
local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.checkbox(label, checked, options)
    options = options or {}
    local id = interact.create_id(label, options)
    local enabled = (options.enabled ~= false)

    -- Unified area() primitive with bubbling
    local state = interact.check(id, { enabled = enabled })
    local focused = interact.is_focused(id)

    if state.clicked and options.focusable ~= false then
        interact.focus(id)
        focused = true
    end

    -- Toggle on click or key press
    if state.clicked then
        checked = not checked
    end
    if focused and (interact.key_pressed(interact.Key.ENTER) or interact.key_pressed(interact.Key.SPACE)) then
        checked = not checked
    end

    -- Visuals
    local style = theme.interact(state, { enabled = enabled, focused = focused })
    local s = theme.spacing
    local icon_size = s.component.sm

    -- Atom style
    local atom_style = {
        active_color   = theme.visuals.colors.midnight,
        inactive_color = checked and theme.visuals.colors.midnight or theme.visuals.colors.bg_fill.button,
        border_color   = style.border_color,
        border_width   = style.border_width,
        check_color    = {255, 255, 255, 255},
        corner_radius  = theme.visuals.corner_radius.tiny,
        show_border    = style.border_width > 0
    }

    -- Render
    layout.element({
        id = id,
        layout = {
            layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT,
            childGap = s.gap.xs,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = layout.AlignY.CENTER }
        }
    }, function()
        layout.custom({
            id = llay.ID_LOCAL("box"),
            layout = { sizing = { width = icon_size, height = icon_size } }
        }, function(rect, painter)
            atoms.input_box(rect, painter, checked, false, atom_style)
        end)

        layout.text(label, {
            color = style.text_color,
            fontSize = theme.text_styles.body.size
        })
    end)

    return checked, id
end

return M
