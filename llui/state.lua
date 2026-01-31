local interact = require("llui.interact")

local M = {}

local _persistent = {}
local _frame_local = {}

function M.begin_frame()
    _frame_local = {}
end

-- Helper to get string key from ID handle or string
local function to_key(id_or_handle)
    if interact._is_id_handle(id_or_handle) then
        return interact._get_key(id_or_handle)
    end
    return tostring(id_or_handle)
end

-- Persistent state (survives across frames)
function M.persistent(id, default)
    local key = to_key(id)
    local val = _persistent[key]
    if val == nil then
        return default
    end
    return val
end

function M.set_persistent(id, value)
    local key = to_key(id)
    _persistent[key] = value
end

function M.delete(id)
    local key = to_key(id)
    _persistent[key] = nil
end

function M.delete_scope(prefix)
    local prefix_key = to_key(prefix)
    local to_delete = {}
    for k, v in pairs(_persistent) do
        if string.sub(k, 1, #prefix_key) == prefix_key then
            to_delete[#to_delete + 1] = k
        end
    end
    for _, k in ipairs(to_delete) do
        _persistent[k] = nil
    end
end

-- Frame-local state (for widget coordination within a frame)
function M.local_key(key, default)
    local val = _frame_local[key]
    if val == nil then
        return default
    end
    return val
end

function M.set_local(key, value)
    _frame_local[key] = value
end

-- Scoped API to prevent key collisions
function M.scope(prefix)
    local prefix_key = to_key(prefix)
    return {
        persistent = function(id, default)
            return M.persistent(prefix_key .. "_" .. to_key(id), default)
        end,
        set_persistent = function(id, value)
            M.set_persistent(prefix_key .. "_" .. to_key(id), value)
        end,
        local_key = function(key, default)
            return M.local_key(prefix_key .. "_" .. key, default)
        end,
        set_local = function(key, value)
            M.set_local(prefix_key .. "_" .. key, value)
        end,
    }
end

return M
