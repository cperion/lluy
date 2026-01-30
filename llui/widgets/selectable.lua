local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")

local M = {}

function M.selectable(label, selected, options)
    options = options or {}
    local id = interact.create_id(label, options)
    local enabled = (options.enabled ~= false)

    -- Unified check() primitive with bubbling
    local resp = interact.check(id, { enabled = enabled })
    local focused = interact.is_focused(id)

    if resp.clicked and options.focusable ~= false then
        interact.focus(id)
        focused = true
    end

    local clicked = resp.clicked
    if focused and (interact.key_pressed(interact.Key.ENTER) or interact.key_pressed(interact.Key.SPACE)) then
        clicked = true
    end

    -- Visuals
    local style = theme.interact(resp, { selected = selected, enabled = enabled, focused = focused })
    
    -- Only show BG if active/hovered/selected
    local bg_color = (selected or resp.hovered or resp.active) 
        and style.bg_color 
        or theme.visuals.colors.transparent

    local s = theme.spacing

    -- Render
    layout.element({
        id = id,
        backgroundColor = bg_color,
        cornerRadius = style.corner_radius,
        border = style.border_width > 0 and { width = style.border_width, color = style.border_color } or nil,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            padding = { s.padding.sm, s.padding.xs, s.padding.sm, s.padding.xs }
        }
    }, function()
        layout.text(label, {
            color = style.text_color,
            fontSize = theme.text_styles.body.size
        })
    end)

    if clicked then return true, id end
    return selected, id
end

return M
