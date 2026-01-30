local llay = require("init")
local M = {}

local _counters = {}
local _separator = "##"

function M.begin_frame()
    _counters = {}
end

-- Generate ID from prefix + label (handles ## separator)
function M.from_label(prefix, label)
    if not label then
        return M.anonymous(prefix)
    end

    local p_start = string.find(label, _separator, 1, true)
    if p_start then
        -- Label contains ## separator - hash it directly
        local llay_obj = llay.ID(label)
        return tostring(llay_obj.id)
    else
        -- Combine prefix and label
        local llay_obj = llay.ID(prefix .. _separator .. label)
        return tostring(llay_obj.id)
    end
end

-- Generate anonymous ID with auto-increment counter
function M.anonymous(prefix)
    local count = (_counters[prefix] or 0) + 1
    _counters[prefix] = count
    local llay_obj = llay.IDI(prefix, count)
    return tostring(llay_obj.id)
end

-- Use explicit string ID
function M.explicit(id_string)
    -- Hash the string to get a numeric ID
    local llay_obj = llay.ID(id_string)
    return tostring(llay_obj.id)
end

-- Internal: Convert llui string ID to llay ID object
-- This is the ONLY place that creates llay ID objects
function M.to_llay(id_string)
    local num = tonumber(id_string)
    return llay.HashNumber(num, 0)
end

return M
