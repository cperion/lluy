-- Behaviors module (Deprecated - Use kernel primitives instead)
-- 
-- This module is kept for backwards compatibility but the FSM-based approach
-- has been replaced with direct kernel primitives.
--
-- New approach:
--   - Use kernel.button(id) for click interactions
--   - Use kernel.drag(id) for drag interactions  
--   - Use kernel.is_hot(id) for hover detection
--   - Use kernel.pressed(id) / kernel.released(id) for precise event detection
--   - Use memory module directly for persistent widget state

local memory = require("llui.memory")
local kernel = require("llui.kernel")

local M = {}

-- DEPRECATED: FSM configurations are no longer used
-- These are kept for reference but should not be used in new code
M.pointer_intent = require("llui.behaviors.pointer_intent")
M.continuous_drag = require("llui.behaviors.continuous_drag")
M.text_edit = require("llui.behaviors.text_edit")
M.menu_structure = require("llui.behaviors.menu_structure")
M.window_manager = require("llui.behaviors.window_manager")

-- DEPRECATED: Use kernel primitives instead
-- Helper: Get or create FSM instance for a widget
function M.get_fsm(id, behavior_config)
    error("FSM-based behaviors are deprecated. Use kernel.button() or kernel.drag() instead.")
end

-- DEPRECATED: Use kernel primitives instead
-- Helper: Step FSM with kernel signals
function M.step_fsm(instance, id)
    error("FSM-based behaviors are deprecated. Use kernel primitives instead.")
end

-- DEPRECATED: Use kernel primitives instead
-- Helper: Full FSM update cycle (get + step)
function M.update(id, behavior_config)
    error("FSM-based behaviors are deprecated. Use kernel.button() or kernel.drag() instead.")
end

-- HELPER: Map interaction state to visual state for theme
-- This function is still useful
function M.to_visual_state(state)
    if state == "hot" or state == "open" or state == "hovered" then
        return "hovered"
    elseif state == "active" or state == "dragging" or state == "held" then
        return "active"
    elseif state == "disabled" or state == "noninteractive" then
        return "noninteractive"
    else
        return "inactive"
    end
end

-- DEPRECATED: Use kernel.button(id).clicked instead
function M.is_clicked(instance)
    error("FSM-based is_clicked is deprecated. Use kernel.button(id).clicked instead.")
end

return M
