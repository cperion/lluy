local llay = require("init")

local M = {}

local _counters = {}
local _separator = "##"

function M.begin_frame()
    _counters = {}
end

-- Generate or retrieve an ID
-- Returns an ID object (C struct) that can be used directly with llay.Element
-- The .id field contains the numeric hash for use with kernel/memory
function M.get(prefix, label, override_id)
    -- If user passed an explicit ID (number, string, or struct), normalize it
    if override_id then
        local t = type(override_id)
        if t == "cdata" then
            -- Already an ID struct, return as-is
            return override_id
        elseif t == "number" then
            -- Convert number to ID struct
            return llay._core.Llay__HashNumber(override_id, 0)
        elseif t == "string" then
            -- Convert string to ID struct
            return llay.ID(override_id)
        end
    end

    -- Generate ID from prefix and label
    local full_id
    if label then
        local p_start = string.find(label, _separator, 1, true)
        if p_start then
            -- Label contains ## separator - use it directly
            full_id = llay.ID(label)
        else
            -- Combine prefix and label
            full_id = llay.ID(prefix .. _separator .. label)
        end
    else
        -- Auto-increment counter for anonymous IDs
        local count = (_counters[prefix] or 0) + 1
        _counters[prefix] = count
        full_id = llay.IDI(prefix, count)
    end

    return full_id
end

-- Helper to extract the numeric ID from an ID struct
-- This is what should be used for kernel/memory operations
function M.to_number(id_obj)
    if type(id_obj) == "cdata" then
        return id_obj.id
    elseif type(id_obj) == "number" then
        return id_obj
    elseif type(id_obj) == "table" and id_obj.id then
        return id_obj.id
    end
    return id_obj
end

return M
