local raylib = _G.raylib
local interact = require("llui.interact")

local M = {}

-- Keyboard state tracking
local _keys_pressed = {}
local _keys_down = {}
local _text_input = ""

-- Key codes
M.Key = {
    TAB = raylib.KEY_TAB,
    ENTER = raylib.KEY_ENTER,
    ESCAPE = raylib.KEY_ESCAPE,
    BACKSPACE = raylib.KEY_BACKSPACE,
    DELETE = raylib.KEY_DELETE,
    LEFT = raylib.KEY_LEFT,
    RIGHT = raylib.KEY_RIGHT,
    UP = raylib.KEY_UP,
    DOWN = raylib.KEY_DOWN,
    HOME = raylib.KEY_HOME,
    END = raylib.KEY_END,
    PAGE_UP = raylib.KEY_PAGE_UP,
    PAGE_DOWN = raylib.KEY_PAGE_DOWN,
    SPACE = raylib.KEY_SPACE,
    A = raylib.KEY_A,
    C = raylib.KEY_C,
    V = raylib.KEY_V,
    X = raylib.KEY_Z,
}

-- Update keyboard state (call once per frame)
function M.update()
    _keys_pressed = {}
    _text_input = ""
    
    -- Check for key presses
    for key_name, key_code in pairs(M.Key) do
        if raylib.IsKeyPressed(key_code) then
            _keys_pressed[key_code] = true
        end
    end
    
    -- Handle Tab navigation
    if raylib.IsKeyPressed(M.Key.TAB) then
        -- Shift+Tab goes backward
        if raylib.IsKeyDown(raylib.KEY_LEFT_SHIFT) or raylib.IsKeyDown(raylib.KEY_RIGHT_SHIFT) then
            M.prev_focus()
        else
            M.next_focus()
        end
    end
    
    -- Escape to blur
    if raylib.IsKeyPressed(M.Key.ESCAPE) then
        interact.blur()
    end
end

-- Check if key was pressed this frame
function M.is_key_pressed(key_code)
    return _keys_pressed[key_code] or false
end

-- Check if key is currently held down
function M.is_key_down(key_code)
    return raylib.IsKeyDown(key_code)
end

-- Get text input for the frame (for text fields)
function M.get_text_input()
    return _text_input
end

-- Add character to text input
function M.add_text_input(char)
    _text_input = _text_input .. char
end

-- Focus navigation (placeholder - will be implemented with focus order)
function M.next_focus()
    -- TODO: Implement focus order traversal
    -- For now, just blur
    interact.blur()
end

function M.prev_focus()
    -- TODO: Implement reverse focus order traversal
    -- For now, just blur
    interact.blur()
end

-- Route keyboard event to focused element
function M.route_to_focused(event)
    local focused_id = interact.get_focused()
    if focused_id then
        -- Return the focused element ID and the event
        return focused_id, event
    end
    return nil, nil
end

return M
