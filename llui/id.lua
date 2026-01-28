local llay = require("init")

local M = {}

local _counters = {}
local _separator = "##"

function M.begin_frame()
    _counters = {}
end

function M.get(prefix, label, options_id)
    if options_id then
        return llay.ID(options_id)
    end

    if label then
        local p_start, p_end = string.find(label, _separator, 1, true)
        if p_start then
            return llay.ID(label)
        end
        return llay.ID(prefix .. _separator .. label)
    end

    local count = (_counters[prefix] or 0) + 1
    _counters[prefix] = count

    return llay.IDI(prefix, count)
end

return M