local llay = require("init")
local raylib = _G.raylib

local M = {}

M.States = {
    Noninteractive = "noninteractive",
    Inactive = "inactive",
    Hovered = "hovered",
    Active = "active"
}

function M.response(id, options)
    options = options or {}
    local enabled = (options.enabled ~= false)

    local hovered = llay.pointer_over(id)
    local down = raylib.IsMouseButtonDown(0)
    local released = raylib.IsMouseButtonReleased(0)

    local active = false
    local clicked = false

    if enabled and hovered then
        if down then
            active = true
        elseif released then
            clicked = true
        end
    end

    return {
        id = id,
        enabled = enabled,
        hovered = (enabled and hovered and not down),
        active = active,
        clicked = clicked,
        rect = llay.get_element_data(id).boundingBox
    }
end

return M