local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local continuous_drag = require("llui.behaviors.continuous_drag")

local M = {}

function M.drag_value(value, speed, min, max, options)
    options = options or {}
    local id = id_sys.get("drag", nil, options.id)
    speed = speed or 1.0

    -- Get or create drag FSM
    local fsm_key = id.id .. "_drag_fsm"
    local drag_fsm = memory.get_state(fsm_key)
    if not drag_fsm then
        drag_fsm = fsm.create(continuous_drag)
        memory.set_state(fsm_key, drag_fsm)
    end

    -- Feed signals to drag FSM
    local signals = kernel.get_signals(id.id)
    for sig, _ in pairs(signals) do
        fsm.step(drag_fsm, sig, { id = id.id })
    end

    -- Determine visual state
    local visual_state = "inactive"
    if drag_fsm.state == "dragging" then
        visual_state = "active"
    elseif signals.hover then
        visual_state = "hovered"
    end

    local visuals = theme.visuals_for_state(visual_state)
    local focused = kernel.is_focused(id.id)

    -- Focus border color
    local border_color = focused and theme.selection.stroke.color or
                         ((drag_fsm.state == "dragging" or signals.hover) and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border)

    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.small,
        border = {
            width = 1,
            color = border_color
        },
        layout = {
            sizing = { width = 60, height = 20 },
            padding = { 4, 0, 4, 0 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(string.format("%.2f", value), {
            fontSize = theme.text_styles.monospace.size,
            color = theme.visuals.colors.fg_stroke.text.primary
        })
    end)

    -- Handle drag to update value (use kernel for delta)
    if drag_fsm.state == "dragging" then
        local delta = drag_fsm.data.delta or kernel.pointer_delta()
        value = value + (delta.x * speed * 0.1)
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end

    -- Keyboard adjustment when focused (use kernel)
    if focused then
        local step = speed or 1.0
        if kernel.is_key_pressed(kernel.Key.LEFT) or kernel.is_key_pressed(kernel.Key.DOWN) then
            value = value - step
        elseif kernel.is_key_pressed(kernel.Key.RIGHT) or kernel.is_key_pressed(kernel.Key.UP) then
            value = value + step
        end
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end

    return value
end

return M
