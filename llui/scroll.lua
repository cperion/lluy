-- Scroll Runtime Module
-- Manages scroll state (offset, momentum) for llui
-- Replaces llay.update_scroll_containers with llui-owned scroll state

local memory = require("llui.memory")
local kernel = require("llui.kernel")
local llay = require("init")

local M = {}

-- Scroll state stored per scroll container ID
-- State keys: id .. "_scroll_" .. field
-- Fields: offset_x, offset_y, momentum_x, momentum_y, 
--         drag_active, drag_origin_x, drag_origin_y, scroll_origin_x, scroll_origin_y

-- Constants
local MOMENTUM_DECAY = 0.9
local MOMENTUM_THRESHOLD = 0.5
local WHEEL_SPEED = 30

-- Reset per-frame temps
function M.begin_frame()
    -- Nothing to reset - state is persistent per ID
end

-- Get scroll offset for an ID
function M.get_offset(scroll_id)
    local x = memory.get_state(scroll_id .. "_scroll_offset_x", 0)
    local y = memory.get_state(scroll_id .. "_scroll_offset_y", 0)
    return { x = x, y = y }
end

-- Set scroll offset (clamped to bounds)
function M.set_offset(scroll_id, x, y, content_size, viewport_size)
    -- Clamp to bounds
    local max_scroll_x = math.max(0, content_size.width - viewport_size.width)
    local max_scroll_y = math.max(0, content_size.height - viewport_size.height)
    
    x = math.max(-max_scroll_x, math.min(0, x))
    y = math.max(-max_scroll_y, math.min(0, y))
    
    memory.set_state(scroll_id .. "_scroll_offset_x", x)
    memory.set_state(scroll_id .. "_scroll_offset_y", y)
    
    -- Clear momentum when manually setting
    memory.set_state(scroll_id .. "_scroll_momentum_x", 0)
    memory.set_state(scroll_id .. "_scroll_momentum_y", 0)
    
    return { x = x, y = y }
end

-- Update scroll container
-- Returns: {offset, changed}
function M.update(scroll_id, rect, content_size, options)
    options = options or {}
    local viewport_size = { width = rect.width, height = rect.height }
    
    -- Get current state
    local offset = M.get_offset(scroll_id)
    local momentum_x = memory.get_state(scroll_id .. "_scroll_momentum_x", 0)
    local momentum_y = memory.get_state(scroll_id .. "_scroll_momentum_y", 0)
    local drag_active = memory.get_state(scroll_id .. "_scroll_drag_active", false)
    
    local changed = false
    
    -- Check if scroll container is hovered
    local is_hovered = kernel.is_hot(scroll_id)
    
    -- Handle wheel scrolling when hovered
    if is_hovered then
        -- Get wheel delta from kernel (need to add this)
        -- For now, we'll need to pass wheel delta in options or use a global
        local wheel_x = options.wheel_x or 0
        local wheel_y = options.wheel_y or 0
        
        if wheel_x ~= 0 or wheel_y ~= 0 then
            offset.x = offset.x - wheel_x * WHEEL_SPEED
            offset.y = offset.y - wheel_y * WHEEL_SPEED
            momentum_x = 0
            momentum_y = 0
            changed = true
        end
    end
    
    -- Handle drag scrolling
    local drag = kernel.drag(scroll_id)
    if drag.pressed and is_hovered then
        -- Start drag
        memory.set_state(scroll_id .. "_scroll_drag_active", true)
        memory.set_state(scroll_id .. "_scroll_drag_origin_x", drag.start_pos.x)
        memory.set_state(scroll_id .. "_scroll_drag_origin_y", drag.start_pos.y)
        memory.set_state(scroll_id .. "_scroll_origin_x", offset.x)
        memory.set_state(scroll_id .. "_scroll_origin_y", offset.y)
        drag_active = true
        momentum_x = 0
        momentum_y = 0
    end
    
    if drag_active and drag.dragging then
        -- Continue drag
        local drag_origin_x = memory.get_state(scroll_id .. "_scroll_drag_origin_x", 0)
        local drag_origin_y = memory.get_state(scroll_id .. "_scroll_drag_origin_y", 0)
        local scroll_origin_x = memory.get_state(scroll_id .. "_scroll_origin_x", 0)
        local scroll_origin_y = memory.get_state(scroll_id .. "_scroll_origin_y", 0)
        
        local curr_pos = kernel.pointer_pos()
        local delta_x = curr_pos.x - drag_origin_x
        local delta_y = curr_pos.y - drag_origin_y
        
        offset.x = scroll_origin_x + delta_x
        offset.y = scroll_origin_y + delta_y
        
        -- Update momentum based on drag velocity
        momentum_x = delta_x * 0.1
        momentum_y = delta_y * 0.1
        
        changed = true
    end
    
    if drag_active and drag.released then
        -- End drag
        memory.set_state(scroll_id .. "_scroll_drag_active", false)
        drag_active = false
    end
    
    -- Apply momentum when not dragging
    if not drag_active and (math.abs(momentum_x) > MOMENTUM_THRESHOLD or math.abs(momentum_y) > MOMENTUM_THRESHOLD) then
        offset.x = offset.x + momentum_x
        offset.y = offset.y + momentum_y
        momentum_x = momentum_x * MOMENTUM_DECAY
        momentum_y = momentum_y * MOMENTUM_DECAY
        changed = true
    else
        momentum_x = 0
        momentum_y = 0
    end
    
    -- Clamp to bounds
    local max_scroll_x = math.max(0, content_size.width - viewport_size.width)
    local max_scroll_y = math.max(0, content_size.height - viewport_size.height)
    
    local old_x, old_y = offset.x, offset.y
    offset.x = math.max(-max_scroll_x, math.min(0, offset.x))
    offset.y = math.max(-max_scroll_y, math.min(0, offset.y))
    
    if offset.x ~= old_x or offset.y ~= old_y then
        changed = true
        -- Stop momentum when hitting bounds
        if offset.x ~= old_x then momentum_x = 0 end
        if offset.y ~= old_y then momentum_y = 0 end
    end
    
    -- Save state
    memory.set_state(scroll_id .. "_scroll_offset_x", offset.x)
    memory.set_state(scroll_id .. "_scroll_offset_y", offset.y)
    memory.set_state(scroll_id .. "_scroll_momentum_x", momentum_x)
    memory.set_state(scroll_id .. "_scroll_momentum_y", momentum_y)
    
    return { offset = offset, changed = changed }
end

-- Get scroll info for scrollbar positioning
-- Returns: { offset, content_size, viewport_size, normalized }
function M.get_info(scroll_id, content_size, viewport_size)
    local offset = M.get_offset(scroll_id)
    
    local max_scroll_x = math.max(0, content_size.width - viewport_size.width)
    local max_scroll_y = math.max(0, content_size.height - viewport_size.height)
    
    local norm_x = 0
    local norm_y = 0
    
    if max_scroll_x > 0 then
        norm_x = -offset.x / max_scroll_x
    end
    if max_scroll_y > 0 then
        norm_y = -offset.y / max_scroll_y
    end
    
    return {
        offset = offset,
        content_size = content_size,
        viewport_size = viewport_size,
        normalized = { x = norm_x, y = norm_y }
    }
end

return M
