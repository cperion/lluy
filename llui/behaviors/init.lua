-- Behaviors module
-- Provides FSM-based interaction behaviors for widgets

local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")

local M = {}

-- FSM configurations
M.pointer_intent = require("llui.behaviors.pointer_intent")
M.continuous_drag = require("llui.behaviors.continuous_drag")
M.text_edit = require("llui.behaviors.text_edit")
M.menu_structure = require("llui.behaviors.menu_structure")
M.window_manager = require("llui.behaviors.window_manager")

-- Helper: Get or create FSM instance for a widget
function M.get_fsm(id, behavior_config)
    local fsm_key = id .. "_fsm_" .. behavior_config.name
    local instance = memory.get_state(fsm_key)

    if not instance then
        instance = fsm.create(behavior_config)
        memory.set_state(fsm_key, instance)
    end

    return instance
end

-- Helper: Step FSM with kernel signals
function M.step_fsm(instance, id)
    local signals = kernel.get_signals(id)
    for sig, _ in pairs(signals) do
        fsm.step(instance, sig, { id = id })
    end
    return signals
end

-- Helper: Full FSM update cycle (get + step)
function M.update(id, behavior_config)
    local instance = M.get_fsm(id, behavior_config)
    local signals = M.step_fsm(instance, id)
    return instance, signals
end

-- Helper: Map FSM state to visual state for theme.interact()
function M.to_visual_state(fsm_state)
    if fsm_state == "hot" or fsm_state == "open" then
        return "hovered"
    elseif fsm_state == "active" or fsm_state == "dragging" then
        return "active"
    elseif fsm_state == "disabled" then
        return "noninteractive"
    else
        return "inactive"
    end
end

-- Helper: Check if FSM has triggered a "commit" action
function M.is_clicked(instance)
    local clicked = instance.data.clicked == true
    if clicked then
        instance.data.clicked = false
    end
    return clicked
end

return M
