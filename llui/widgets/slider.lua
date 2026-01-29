local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local continuous_drag = require("llui.behaviors.continuous_drag")

local M = {}

function M.slider(value, min, max, width, options)
    options = options or {}
    local id = id_sys.get("slider", nil, options.id)
    local enabled = (options.enabled ~= false)

    local s = theme.spacing
    width = width or s.slider_width

    local render_val = math.max(min, math.min(max, value))
    local normalized = (render_val - min) / (max - min)

    -- Track rect for drag calculations
    local track_rect = nil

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

    -- Determine visual state from drag FSM
    local visual_state = "inactive"
    if drag_fsm.state == "dragging" then
        visual_state = "active"
    elseif enabled and signals.hover then
        visual_state = "hovered"
    elseif not enabled then
        visual_state = "noninteractive"
    end

    local visuals = theme.visuals_for_state(visual_state)
    local focused = kernel.is_focused(id.id)

    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = 16 },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("track"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            track_rect = rect

            atoms.track(rect, painter, normalized, { height = 4, radius = 2 })

            local handle_x = rect.x + (rect.width * normalized)
            local center_y = rect.y + rect.height / 2
            local handle_radius = 8 + (visuals.expansion or 0)

            atoms.thumb({ x = handle_x, y = center_y }, handle_radius, painter)

            -- Focus ring around handle
            if focused then
                painter.circle({ x = handle_x, y = center_y }, handle_radius + 3, {0,0,0,0})
                painter.circle_border({ x = handle_x, y = center_y }, handle_radius + 3, 1, theme.selection.stroke.color)
            end
        end)
    end)

    -- Handle drag to update value (use kernel for mouse position)
    if drag_fsm.state == "dragging" and track_rect and track_rect.width > 0 then
        local mp = kernel.pointer_pos()
        local local_x = mp.x - track_rect.x
        local new_norm = local_x / track_rect.width
        if new_norm < 0 then new_norm = 0 end
        if new_norm > 1 then new_norm = 1 end
        return min + new_norm * (max - min)
    end

    -- Handle press to jump to position (use kernel for mouse position)
    if signals.press and track_rect and track_rect.width > 0 then
        local mp = kernel.pointer_pos()
        local local_x = mp.x - track_rect.x
        local new_norm = local_x / track_rect.width
        if new_norm < 0 then new_norm = 0 end
        if new_norm > 1 then new_norm = 1 end
        return min + new_norm * (max - min)
    end

    -- Keyboard interaction (when focused)
    if focused then
        local step = (max - min) / 100 -- 1% step
        if options.step then
            step = options.step
        end
        if kernel.is_key_pressed(kernel.Key.LEFT) or kernel.is_key_pressed(kernel.Key.DOWN) then
            value = math.max(min, value - step)
        elseif kernel.is_key_pressed(kernel.Key.RIGHT) or kernel.is_key_pressed(kernel.Key.UP) then
            value = math.min(max, value + step)
        end
    end

    return value
end

return M
