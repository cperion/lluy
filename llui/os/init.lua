local window_manager = require("llui.os.window_manager")
local old_wm = require("llui.os.wm")

local M = {}

-- New API
M.window_manager = window_manager

-- Deprecated: Keep old wm for backward compatibility with warning
local warned = false
M.wm = setmetatable({}, {
    __index = function(_, key)
        if not warned then
            warned = true
            print("WARNING: os.wm is deprecated, use os.window_manager instead")
        end
        return old_wm[key]
    end,
    __newindex = function(_, key, value)
        old_wm[key] = value
    end
})

return M

