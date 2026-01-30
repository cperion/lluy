-- Scroll Runtime Module
-- Manages scroll state (offset, momentum) for llui

local state = require("llui.state")
local interact = require("llui.interact")
local llay = require("init")

local M = {}

-- Backwards compatibility: no-op begin_frame (state is persistent)
function M.begin_frame()
end

-- Constants
local MOMENTUM_DECAY = 0.9
local MOMENTUM_THRESHOLD = 0.5
local WHEEL_SPEED = 30

-- Helper to get stable string ID from llui ID handles, llay IDs, or strings
local function get_id_string(scroll_id)
    if interact._is_id_handle and interact._is_id_handle(scroll_id) then
        return interact._get_key(scroll_id)
    end
    if type(scroll_id) == "table" and scroll_id.id then
        return tostring(scroll_id.id)
    end
    return tostring(scroll_id)
end

-- Get scroll offset for an ID
function M.get_offset(scroll_id)
    local sid = get_id_string(scroll_id)
    local x = state.persistent(sid .. "_scroll_offset_x", 0)
    local y = state.persistent(sid .. "_scroll_offset_y", 0)
    return { x = x, y = y }
end

-- Set scroll offset (clamped to bounds)
function M.set_offset(scroll_id, x, y, content_size, viewport_size)
    local sid = get_id_string(scroll_id)
    local max_scroll_x = math.max(0, content_size.width - viewport_size.width)
    local max_scroll_y = math.max(0, content_size.height - viewport_size.height)
    
    x = math.max(-max_scroll_x, math.min(0, x))
    y = math.max(-max_scroll_y, math.min(0, y))
    
    state.set_persistent(sid .. "_scroll_offset_x", x)
    state.set_persistent(sid .. "_scroll_offset_y", y)
    state.set_persistent(sid .. "_scroll_momentum_x", 0)
    state.set_persistent(sid .. "_scroll_momentum_y", 0)
    
    return { x = x, y = y }
end

-- Update scroll container
function M.update(scroll_id, rect, content_size, options)
    options = options or {}
    local sid = get_id_string(scroll_id)
    local viewport_size = { width = rect.width, height = rect.height }
    
    local offset = M.get_offset(scroll_id)
    local momentum_x = state.persistent(sid .. "_scroll_momentum_x", 0)
    local momentum_y = state.persistent(sid .. "_scroll_momentum_y", 0)
    local drag_active = state.persistent(sid .. "_scroll_drag_active", false)
    
    local changed = false
    
    -- Check if scroll container is hovered
    local resp = interact.check(scroll_id)
    local is_hovered = resp.hovered
    
    -- Handle wheel scrolling
    if is_hovered then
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
    if resp.pressed and is_hovered then
        state.set_persistent(sid .. "_scroll_drag_active", true)
        local ptr = interact.pointer()
        state.set_persistent(sid .. "_scroll_drag_origin_x", ptr.x)
        state.set_persistent(sid .. "_scroll_drag_origin_y", ptr.y)
        state.set_persistent(sid .. "_scroll_origin_x", offset.x)
        state.set_persistent(sid .. "_scroll_origin_y", offset.y)
        drag_active = true
        momentum_x = 0
        momentum_y = 0
    end
    
    if drag_active and resp.dragging then
        local drag_origin_x = state.persistent(sid .. "_scroll_drag_origin_x", 0)
        local drag_origin_y = state.persistent(sid .. "_scroll_drag_origin_y", 0)
        local scroll_origin_x = state.persistent(sid .. "_scroll_origin_x", 0)
        local scroll_origin_y = state.persistent(sid .. "_scroll_origin_y", 0)
        
        local ptr = interact.pointer()
        local delta_x = ptr.x - drag_origin_x
        local delta_y = ptr.y - drag_origin_y
        
        offset.x = scroll_origin_x + delta_x
        offset.y = scroll_origin_y + delta_y
        
        momentum_x = delta_x * 0.1
        momentum_y = delta_y * 0.1
        changed = true
    end
    
    if drag_active and not resp.active then
        state.set_persistent(sid .. "_scroll_drag_active", false)
        drag_active = false
    end
    
    -- Apply momentum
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
        if offset.x ~= old_x then momentum_x = 0 end
        if offset.y ~= old_y then momentum_y = 0 end
    end
    
    -- Save state
    state.set_persistent(sid .. "_scroll_offset_x", offset.x)
    state.set_persistent(sid .. "_scroll_offset_y", offset.y)
    state.set_persistent(sid .. "_scroll_momentum_x", momentum_x)
    state.set_persistent(sid .. "_scroll_momentum_y", momentum_y)
    
    return { offset = offset, changed = changed }
end

-- Get scroll info for scrollbar positioning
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
