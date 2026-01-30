local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.toggle(label, checked, options)
    options = options or {}
    local id_obj = id_sys.get("toggle", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local enabled = (options.enabled ~= false)

    -- 1. Logic
    local btn = kernel.button(id_num, { enabled = enabled })
    local focused = kernel.is_focused(id_num)

    if btn.clicked and options.focusable ~= false then
        kernel.set_focus(id_num)
        focused = true
    end

    if btn.clicked then
        checked = not checked
    end

    -- Keyboard toggle when focused
    if focused then
        if kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE) then
            checked = not checked
        end
    end

    -- 2. Visuals
    local visuals = theme.interact(btn, checked, enabled)
    local border_col = checked and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border
    if btn.hovered and not checked then
        border_col = visuals.bg_stroke.color
    end
    local track_col = checked and theme.selection.bg_fill or theme.visuals.colors.bg_fill.track
    if btn.hovered and not checked then
        track_col = visuals.bg_fill
    end

    -- 3. Render
    llay.Custom({
        id = id_obj,
        layout = { sizing = { width = 32, height = 16 } }
    }, function(rect, painter)
        painter.rect(rect, track_col, rect.height / 2)
        painter.border(rect, 1, border_col, rect.height / 2)

        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)

        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)

        -- Focus ring
        if focused then
            painter.border(rect, 1, theme.selection.stroke.color, rect.height / 2)
        end
    end)

    kernel.set_last_item(id_num)
    return checked
end

return M
