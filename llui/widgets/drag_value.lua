local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local continuous_drag = require("llui.behaviors.continuous_drag")

local M = {}

function M.drag_value(value, speed, min, max, options)
    options = options or {}
    local id = id_sys.get("drag", nil, options.id)
    local id_num = id_sys.to_number(id)
    speed = speed or 1.0

    -- Get or create drag FSM
    local fsm_key = id_num .. "_drag_fsm"
    local drag_fsm = memory.get_state(fsm_key)
    if not drag_fsm then
        drag_fsm = fsm.create(continuous_drag)
        memory.set_state(fsm_key, drag_fsm)
    end

    -- Determine visual state
    local visual_state = "inactive"
    if drag_fsm.state == "dragging" then
        visual_state = "active"
    end

    local visuals = theme.visuals_for_state(visual_state)
    local focused = kernel.is_focused(id_num)

    -- Focus border color
    local border_color = focused and theme.selection.stroke.color or
                         ((drag_fsm.state == "dragging") and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border)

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

    -- NOW pump signals to FSM (after element exists)
    local signals = kernel.get_signals(id_num)
    for sig, _ in pairs(signals) do
        fsm.step(drag_fsm, sig, { id = id_num })
    end

    -- Handle hover state
    if signals.hover and drag_fsm.state ~= "dragging" then
        visual_state = "hovered"
        visuals = theme.visuals_for_state(visual_state)
    end

    -- Handle drag to update value
    if drag_fsm.state == "dragging" then
        local delta = drag_fsm.data.delta or kernel.pointer_delta()
        value = value + (delta.x * speed * 0.1)
        if min and max then
            value = math.max(min, math.min(max, value))
        end
    end

    -- Keyboard adjustment when focused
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

    kernel.set_last_item(id_num)
    return value
end

return M
