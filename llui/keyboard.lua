local interact = require("llui.interact")

local M = {}

-- Keyboard state tracking
local _keys_pressed = {}
local _keys_down = {}
local _text_input = ""

-- Key codes (standard across backends)
M.Key = {
    TAB = 258,
    ENTER = 257,
    ESCAPE = 256,
    BACKSPACE = 259,
    DELETE = 261,
    LEFT = 263,
    RIGHT = 262,
    UP = 265,
    DOWN = 264,
    HOME = 268,
    END = 269,
    PAGE_UP = 266,
    PAGE_DOWN = 267,
    SPACE = 32,
    A = 65,
    C = 67,
    V = 86,
    X = 88,
    Z = 90,
    LEFT_SHIFT = 340,
    RIGHT_SHIFT = 344,
}

-- Backend reference (set by init.lua)
local backend = nil
local is_raylib = false

function M.set_backend(backend_name)
    if backend_name == "raylib" then
        backend = _G.raylib
        is_raylib = true
    elseif backend_name == "love2d" then
        backend = "love2d"
        is_raylib = false
    end
end

-- Update keyboard state (call once per frame)
function M.update()
    _keys_pressed = {}
    _text_input = ""

    if not backend then
        return
    end

    if is_raylib then
        -- Check for key presses
        for key_name, key_code in pairs(M.Key) do
            if backend.IsKeyPressed(key_code) then
                _keys_pressed[key_code] = true
            end
        end

        -- Handle Tab navigation
        if backend.IsKeyPressed(M.Key.TAB) then
            -- Shift+Tab goes backward
            if backend.IsKeyDown(M.Key.LEFT_SHIFT) or backend.IsKeyDown(M.Key.RIGHT_SHIFT) then
                M.prev_focus()
            else
                M.next_focus()
            end
        end

        -- Escape to blur
        if backend.IsKeyPressed(M.Key.ESCAPE) then
            interact.focus(nil)
        end
    end
    -- Love2D keyboard handling is done through events in love.keypressed
end

-- Process key event from Love2D
function M.process_key_pressed(key, scancode, isrepeat)
    local key_map = {
        tab = M.Key.TAB,
        ["return"] = M.Key.ENTER,
        escape = M.Key.ESCAPE,
        backspace = M.Key.BACKSPACE,
        delete = M.Key.DELETE,
        left = M.Key.LEFT,
        right = M.Key.RIGHT,
        up = M.Key.UP,
        down = M.Key.DOWN,
        home = M.Key.HOME,
        ["end"] = M.Key.END,
        pageup = M.Key.PAGE_UP,
        pagedown = M.Key.PAGE_DOWN,
        space = M.Key.SPACE,
        a = M.Key.A,
        c = M.Key.C,
        v = M.Key.V,
        x = M.Key.X,
        z = M.Key.Z,
        lshift = M.Key.LEFT_SHIFT,
        rshift = M.Key.RIGHT_SHIFT,
    }
    
    local key_code = key_map[key]
    if key_code then
        _keys_pressed[key_code] = true
        
        -- Handle Tab navigation
        if key_code == M.Key.TAB then
            if love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift") then
                M.prev_focus()
            else
                M.next_focus()
            end
        end
        
        -- Escape to blur
        if key_code == M.Key.ESCAPE then
            interact.focus(nil)
        end
    end
end

-- Process text input from Love2D
function M.process_text_input(text)
    _text_input = _text_input .. text
end

-- Check if key was pressed this frame
function M.is_key_pressed(key_code)
    return _keys_pressed[key_code] or false
end

-- Check if key is currently held down
function M.is_key_down(key_code)
    if not backend then
        return false
    end
    
    if is_raylib then
        return backend.IsKeyDown(key_code)
    elseif backend == "love2d" then
        -- Map key codes back to Love2D keys
        local reverse_map = {}
        for k, v in pairs(M.Key) do
            reverse_map[v] = k:lower()
        end
        local love_key = reverse_map[key_code]
        if love_key then
            return love.keyboard.isDown(love_key)
        end
    end
    return false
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
    interact.focus(nil)
end

function M.prev_focus()
    -- TODO: Implement reverse focus order traversal
    -- For now, just blur
    interact.focus(nil)
end

-- Route keyboard event to focused element
function M.route_to_focused(event)
    local focused_id = interact.is_focused()
    if focused_id then
        -- Return the focused element ID and the event
        return focused_id, event
    end
    return nil, nil
end

return M
