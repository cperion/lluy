local llay = require("init")
local raylib = _G.raylib

local M = {}

M.States = {
    Noninteractive = "noninteractive",
    Inactive = "inactive",
    Hovered = "hovered",
    Active = "active",
    Open = "open"
}

local _last_response = nil

function M.get_last_response()
    return _last_response
end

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
    
    local resp = {
        id = id,
        enabled = enabled,
        hovered = (enabled and hovered and not down), -- hover is only true if not active/clicked usually? strictly egui says hovered even if active
        active = active,
        clicked = clicked,
        rect = data and data.boundingBox or {x=0,y=0,width=0,height=0}
    }
    
    -- Correction: Egui considers hovered true even if active
    if enabled and hovered then resp.hovered = true end
    
    _last_response = resp
    return resp
end

return M