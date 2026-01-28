local memory = require("llui.memory")
local llay = require("init")

local M = {}

-- Global window management state
local FRONT_WINDOW_KEY = "__front_window_id"
local WINDOW_CLICKED_KEY_SUFFIX = "_was_clicked"

-- Get the ID of the topmost floating window under the mouse
-- Returns nil if no window is hovered
function M.get_topmost_window_at_mouse()
    local llay_core = llay._core
    if not llay_core or not llay_core.context then
        return nil
    end
    
    local context = llay_core.context
    local pointerOverIds = context.pointerOverIds
    
    -- pointerOverIds is filled back-to-front during hit testing
    -- So we iterate from the END to find the frontmost element
    for i = pointerOverIds.length - 1, 0, -1 do
        local elementId = pointerOverIds.internalArray[i].id
        
        -- Check if this element has a floating config with CAPTURE mode
        local hashMapItem = llay_core.Llay__GetHashMapItem(elementId)
        if hashMapItem then
            local elem = context.layoutElements.internalArray + hashMapItem.layoutElement
            local floatingUnion = llay_core.Llay__FindElementConfigWithType(elem, llay_core.Llay__ElementConfigType.FLOATING)
            if floatingUnion ~= nil then
                local floatingCfg = floatingUnion.floatingElementConfig
                -- This is a floating element - check if it's a window (has CAPTURE mode)
                if floatingCfg.pointerCaptureMode == llay_core.Llay_PointerCaptureMode.CAPTURE then
                    return elementId
                end
            end
        end
    end
    
    return nil
end

-- Check if a window should be brought to front
-- Call this at the start of window() before calculating z-index
-- Only returns true if this window is actually the topmost clicked window
function M.check_bring_to_front(window_id)
    local was_clicked = memory.get_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, false)
    if was_clicked then
        -- CRITICAL: Only bring to front if this window is actually the topmost
        -- This prevents multiple overlapping windows all thinking they're front
        local topmost = M.get_topmost_window_at_mouse()
        if topmost == window_id then
            memory.set_state(FRONT_WINDOW_KEY, window_id)
            memory.set_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, false)
            return true
        else
            -- This window was clicked but isn't topmost - clear its flag
            memory.set_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, false)
            return false
        end
    end
    return false
end

-- Mark a window as clicked to bring to front next frame
-- Call this when window is clicked
function M.mark_clicked(window_id)
    memory.set_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, true)
end

-- Get the current front window ID
function M.get_front_window()
    return memory.get_state(FRONT_WINDOW_KEY, nil)
end

-- Check if window is currently at front
function M.is_front_window(window_id)
    return memory.get_state(FRONT_WINDOW_KEY, nil) == window_id
end

-- Calculate z-index for a window
-- base_z: the window's base z-index from options
-- front_penalty: how much to reduce front window z-index (default 1000)
-- NOTE: In llay, LOWER z-index renders LAST (on top), so front window gets LOWER z-index
function M.calculate_z_index(window_id, base_z, front_penalty)
    base_z = base_z or 50
    front_penalty = front_penalty or 1000
    
    local is_front = M.is_front_window(window_id)
    if is_front then
        -- Front window gets LOWER z-index to render LAST (on top)
        return math.max(0, base_z - front_penalty)
    else
        return base_z
    end
end

-- Clear front window (e.g., when all windows closed)
function M.clear_front()
    memory.set_state(FRONT_WINDOW_KEY, nil)
end

-- Set front window directly (for programmatic control)
function M.set_front(window_id)
    memory.set_state(FRONT_WINDOW_KEY, window_id)
end

return M
