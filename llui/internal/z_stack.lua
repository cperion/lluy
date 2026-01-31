local M = {}

local _base = 1000
local _max = 28000
local _current = _base

function M.init(base_z, max_z)
    _base = base_z or 1000
    _max = max_z or 28000
    _current = _base
end

function M.allocate()
    if _current >= _max then
        error("Z-index overflow: too many bring-to-front operations")
    end
    _current = _current + 1
    return _current
end

function M.bring_to_front(current_z)
    -- Simple implementation: just allocate new top z
    -- Could be enhanced to compact/reuse later
    return M.allocate()
end

function M.reset()
    _current = _base
end

return M
