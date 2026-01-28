local ffi = require("ffi")

local M = {}

local _rect_cache = ffi.new("struct { float x, y, width, height; }")

local function iroundf_single(x)
    return tonumber(ffi.cast("int", x + 0.5))
end

function M.iround(x, y, width, height)
    _rect_cache.x = iroundf_single(x or 0)
    _rect_cache.y = iroundf_single(y or 0)
    _rect_cache.width = iroundf_single(width or 0)
    _rect_cache.height = iroundf_single(height or 0)
    return _rect_cache
end

function M.iroundn(n)
    return iroundf_single(n)
end

function M.ifloor(n)
    return tonumber(ffi.cast("int", math.floor(n)))
end

return M
