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

    local hovered = llay._core.pointer_over(tonumber(id))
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

    local data = llay._core.get_element_data(id)
    return {
        id = id,
        enabled = enabled,
        hovered = (enabled and hovered and not down),
        active = active,
        clicked = clicked,
        rect = data and data.boundingBox or {x=0,y=0,width=0,height=0}
    }
end

return M