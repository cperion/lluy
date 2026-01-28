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
local _captured_id = nil
local _capture_is_manual = false

function M.get_last_response()
    return _last_response
end

-- Manual capture API
function M.capture(id)
    _captured_id = id
    _capture_is_manual = true
end

function M.release()
    _captured_id = nil
    _capture_is_manual = false
end

function M.is_captured(id)
    return _captured_id == id
end

function M.has_capture()
    return _captured_id ~= nil
end

function M.get_capture()
    return _captured_id
end

function M.response(id, options)
    options = options or {}
    local enabled = (options.enabled ~= false)
    
    -- Handle both string and numeric IDs
    local numeric_id = tonumber(id) or id

    local hovered = llay._core.pointer_over(numeric_id)
    local down = raylib.IsMouseButtonDown(0)
    local released = raylib.IsMouseButtonReleased(0)

    local active = false
    local clicked = false

    if enabled then
        -- CAPTURE LOGIC
        if _captured_id == nil and hovered and down then
            -- Nothing captured yet, we can capture if hovered and mouse down
            _captured_id = numeric_id
            _capture_is_manual = false
        end
        
        -- Check if we're the captured element
        local is_captured = (_captured_id == numeric_id)
        
        if is_captured then
            -- We have capture, stay active while mouse is down
            if down then
                active = true
            elseif released then
                clicked = true
                -- Auto-release on mouse up (unless manually captured)
                if not _capture_is_manual then
                    _captured_id = nil
                end
            end
        end
    end

    local data = llay._core.get_element_data(numeric_id)
    
    local resp = {
        id = numeric_id,
        enabled = enabled,
        hovered = (enabled and hovered),
        active = active,
        clicked = clicked,
        rect = data and data.boundingBox or {x=0,y=0,width=0,height=0}
    }
    
    _last_response = resp
    return resp
end

-- Reset capture at end of frame if needed (optional cleanup)
function M.end_frame()
    -- If mouse is released and we have auto-capture, ensure it's released
    if not raylib.IsMouseButtonDown(0) and not _capture_is_manual then
        _captured_id = nil
    end
end

return M
