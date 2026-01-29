local llay = require("init")
local memory = require("llui.memory")

local M = {}

-- Scrollable behavior for UI elements
-- Provides isolated scrolling logic that respects capture semantics

function M.update(element_id, wheel_delta, dt, opts)
    opts = opts or {}
    local content_height = opts.content_height or 0
    local viewport_height = opts.viewport_height or 0
    
    -- Get current scroll position from memory
    local scroll_key = element_id .. "_scroll_y"
    local current_y = memory.get_state(scroll_key, 0)
    
    -- Calculate max scroll
    local max_scroll = math.max(0, content_height - viewport_height)
    if max_scroll <= 0 then 
        return { y = 0, consumed = false } 
    end
    
    -- Check input authority using capture-first model
    local capture = llay.get_capture()
    local hit = llay.hit_test(_G.raylib.GetMousePosition().x, _G.raylib.GetMousePosition().y)
    
    -- We have input authority if:
    -- 1. We have capture, OR
    -- 2. No capture and we're the topmost element under pointer
    local has_input = (capture == element_id) or (capture == nil and hit == element_id)
    
    if not has_input then
        return { y = current_y, consumed = false }
    end
    
    -- Process wheel scroll
    local new_y = current_y
    if wheel_delta and wheel_delta ~= 0 then
        new_y = math.max(-max_scroll, math.min(0, current_y + wheel_delta))
    end
    
    -- Store new position if changed
    if new_y ~= current_y then
        memory.set_state(scroll_key, new_y)
    end
    
    return { 
        y = new_y, 
        consumed = (new_y ~= current_y),
        has_input = has_input
    }
end

-- Get scroll offset for rendering (clipped to valid range)
function M.get_offset(element_id, content_height, viewport_height)
    local scroll_key = element_id .. "_scroll_y"
    local current_y = memory.get_state(scroll_key, 0)
    
    local max_scroll = math.max(0, content_height - viewport_height)
    return math.max(-max_scroll, math.min(0, current_y))
end

-- Set scroll position directly (clamped to valid range)
function M.set_offset(element_id, offset_y, content_height, viewport_height)
    local max_scroll = math.max(0, content_height - viewport_height)
    local clamped = math.max(-max_scroll, math.min(0, offset_y))
    
    local scroll_key = element_id .. "_scroll_y"
    memory.set_state(scroll_key, clamped)
    
    return clamped
end

return M
