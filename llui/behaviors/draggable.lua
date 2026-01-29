local llay = require("init")
local memory = require("llui.memory")

local M = {}

-- Draggable behavior for UI elements (windows, sliders, etc.)
-- Provides isolated drag logic that uses capture semantics

-- State storage keys
local DRAG_STATE_KEY = "_drag_state"
local DRAG_START_POS_KEY = "_drag_start_pos"
local DRAG_START_MOUSE_KEY = "_drag_start_mouse"

function M.update(element_id, opts)
    opts = opts or {}
    local raylib = _G.raylib
    
    local is_down = raylib.IsMouseButtonDown(0)
    local is_pressed = raylib.IsMouseButtonPressed(0)
    local is_released = raylib.IsMouseButtonReleased(0)
    local mp = raylib.GetMousePosition()
    local delta = raylib.GetMouseDelta()
    
    local capture = llay.get_capture()
    local hit = llay.hit_test(mp.x, mp.y)
    
    local state_key = element_id .. DRAG_STATE_KEY
    local start_pos_key = element_id .. DRAG_START_POS_KEY
    local start_mouse_key = element_id .. DRAG_START_MOUSE_KEY
    
    local is_dragging = memory.get_state(state_key, false)
    
    -- Start drag: hovered, mouse pressed, no capture yet
    if opts.hovered and is_pressed and capture == nil then
        llay.capture(element_id)
        memory.set_state(state_key, true)
        memory.set_state(start_mouse_key, { x = mp.x, y = mp.y })
        if opts.start_pos then
            memory.set_state(start_pos_key, { x = opts.start_pos.x, y = opts.start_pos.y })
        end
        return { 
            dragging = true, 
            delta = { x = 0, y = 0 },
            started = true
        }
    end
    
    -- Continue drag: we have capture and mouse is down
    if is_dragging and capture == element_id and is_down then
        return { 
            dragging = true, 
            delta = { x = delta.x, y = delta.y },
            started = false
        }
    end
    
    -- End drag: mouse released or lost capture
    if is_dragging and (is_released or capture ~= element_id) then
        llay.release_capture()
        memory.set_state(state_key, false)
        return { 
            dragging = false, 
            delta = { x = 0, y = 0 },
            started = false,
            ended = true
        }
    end
    
    -- Not dragging
    return { 
        dragging = false, 
        delta = { x = 0, y = 0 },
        started = false,
        ended = false
    }
end

-- Check if element is currently being dragged
function M.is_dragging(element_id)
    local state_key = element_id .. DRAG_STATE_KEY
    return memory.get_state(state_key, false)
end

-- Get drag start position (if dragging)
function M.get_start_position(element_id)
    local start_pos_key = element_id .. DRAG_START_POS_KEY
    return memory.get_state(start_pos_key, nil)
end

-- Get drag start mouse position (if dragging)
function M.get_start_mouse(element_id)
    local start_mouse_key = element_id .. DRAG_START_MOUSE_KEY
    return memory.get_state(start_mouse_key, nil)
end

-- Force end drag (for programmatic control)
function M.end_drag(element_id)
    local state_key = element_id .. DRAG_STATE_KEY
    if memory.get_state(state_key, false) then
        llay.release_capture()
        memory.set_state(state_key, false)
    end
end

return M
