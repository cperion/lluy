local M = {}

-- Stores state keyed by widget ID
-- frame_storage: clears every frame (for immediate interaction data)
-- persistent_storage: stays across frames (for open/close state, scroll pos, etc)

local persistent_storage = {}
local frame_storage = {}

function M.begin_frame()
    frame_storage = {}
end

-- Get persistent state, or default if nil
function M.get_state(id, default)
    if persistent_storage[id] == nil then
        return default
    end
    return persistent_storage[id]
end

-- Set persistent state
function M.set_state(id, value)
    persistent_storage[id] = value
end

-- Toggle boolean state (helper)
function M.toggle_state(id, default)
    local val = M.get_state(id, default)
    M.set_state(id, not val)
    return not val
end

return M
