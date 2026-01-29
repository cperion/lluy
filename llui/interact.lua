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
local _focused_id = nil

function M.get_last_response()
    return _last_response
end

-- Focus management API (still needed for keyboard)
function M.focus(id)
    _focused_id = id
end

function M.blur()
    _focused_id = nil
end

function M.is_focused(id)
    return _focused_id == id
end

function M.get_focused()
    return _focused_id
end

-- Capture API - delegates to llay core (simple interface, complex implementation)
function M.capture(id)
    llay.capture(id)
end

function M.release()
    llay.release_capture()
end

function M.is_captured(id)
    return llay.is_captured(id)
end

function M.has_capture()
    return llay.get_capture() ~= nil
end

function M.get_capture()
    return llay.get_capture()
end

-- Main interaction response function
-- Uses capture-first input model - widgets don't need to check "am I topmost?"
function M.response(id, options)
    options = options or {}
    local enabled = (options.enabled ~= false)
    
    -- Handle both string and numeric IDs
    local numeric_id = tonumber(id) or id

    -- Use llay.hit_test which respects capture semantics
    local mp = raylib.GetMousePosition()
    local hit_id = llay.hit_test(mp.x, mp.y)
    local hovered = (hit_id == numeric_id)
    
    local down = raylib.IsMouseButtonDown(0)
    local released = raylib.IsMouseButtonReleased(0)
    
    local active = false
    local clicked = false

    if enabled then
        -- Capture is now handled by llay core, we just check it
        local capture = llay.get_capture()
        local is_captured = (capture == numeric_id)
        
        -- Auto-capture on mouse down if hovered and nothing captured
        if capture == nil and hovered and down then
            llay.capture(numeric_id)
            is_captured = true
        end
        
        if is_captured then
            -- We have capture, stay active while mouse is down
            if down then
                active = true
            elseif released then
                clicked = true
                -- Auto-release on mouse up (unless manually captured via llay.capture)
                llay.release_capture()
            end
        end
    end

    local data = llay._core.get_element_data(numeric_id)
    
    -- Click to focus (only if element is focusable)
    if clicked and options.focusable ~= false then
        _focused_id = numeric_id
    end

    local resp = {
        id = numeric_id,
        enabled = enabled,
        hovered = (enabled and hovered and not active),
        active = active,
        clicked = clicked,
        focused = (_focused_id == numeric_id),
        rect = data and data.boundingBox or {x=0,y=0,width=0,height=0}
    }
    
    _last_response = resp
    return resp
end

-- End frame cleanup (optional - llay core handles auto-release)
function M.end_frame()
    -- Capture is now managed by llay core
    -- This function is kept for API compatibility
end

return M
