local memory = require("llui.memory")

local M = {}

-- Global window management state
local FRONT_WINDOW_KEY = "__front_window_id"
local WINDOW_CLICKED_KEY_SUFFIX = "_was_clicked"

-- Check if a window should be brought to front
-- Call this at the start of window() before calculating z-index
function M.check_bring_to_front(window_id)
    local was_clicked = memory.get_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, false)
    if was_clicked then
        memory.set_state(FRONT_WINDOW_KEY, window_id)
        memory.set_state(window_id .. WINDOW_CLICKED_KEY_SUFFIX, false)
        return true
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
-- front_boost: how much to boost front window (default 1000)
function M.calculate_z_index(window_id, base_z, front_boost)
    base_z = base_z or 50
    front_boost = front_boost or 1000
    
    local is_front = M.is_front_window(window_id)
    if is_front then
        return front_boost + base_z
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
