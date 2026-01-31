-- Interaction System
-- Unified API for mouse/pointer interaction with opaque ID handles

local llay = require("init")
local layout = require("llui.layout")
local M = {}

-- ID generation state
local _counters = {}
local _separator = "##"

-- Input state
local _pointer = { x=0, y=0, dx=0, dy=0, down=false, pressed=false, released=false }
local _wheel = { x=0, y=0 }
local _keys_pressed = {}
local _keys_down = {}
local _chars_pressed = {}

-- Hit testing state
local _hovered_set = {}
local _pressed_set = {}
local _active_key = nil
local _focus_key = nil

-- Key code constants
M.Key = {
    TAB = 258, ENTER = 257, ESCAPE = 256, BACKSPACE = 259,
    DELETE = 261, LEFT = 263, RIGHT = 262, UP = 265, DOWN = 264,
    HOME = 268, END = 269, PAGE_UP = 266, PAGE_DOWN = 267, SPACE = 32,
    LEFT_SHIFT = 340, RIGHT_SHIFT = 344,
    LEFT_CONTROL = 341, RIGHT_CONTROL = 345,
    LEFT_ALT = 342, RIGHT_ALT = 346,
    F = 70,
}

-- Begin frame - reset counters and process input
function M.begin_frame(input_state)
    -- Reset ID counters
    _counters = {}
    
    -- Update pointer
    _pointer.dx = input_state.mouse.x - _pointer.x
    _pointer.dy = input_state.mouse.y - _pointer.y
    _pointer.x = input_state.mouse.x
    _pointer.y = input_state.mouse.y
    _pointer.pressed = input_state.mouse.down and not _pointer.down
    _pointer.released = not input_state.mouse.down and _pointer.down
    _pointer.down = input_state.mouse.down

    _wheel = input_state.wheel or {x=0, y=0}
    _keys_pressed = input_state.keys_pressed or {}
    _keys_down = input_state.keys_down or {}
    _chars_pressed = input_state.chars_pressed or {}

    -- Hit testing - llay returns numeric IDs directly
    local path = llay.get_hit_path()
    _hovered_set = {}
    for _, numeric_id in ipairs(path) do
        -- llay.get_hit_path returns numeric IDs directly
        local key = tostring(numeric_id)
        _hovered_set[key] = true
    end

    -- Press tracking
    if _pointer.pressed then
        _pressed_set = {}
        for _, numeric_id in ipairs(path) do
            local key = tostring(numeric_id)
            _pressed_set[key] = true
        end
        -- Auto-focus
        if path[1] then
            _focus_key = tostring(path[1])
        end
    end

    -- Release active on mouse up
    if _pointer.released and _active_key then
        _active_key = nil
    end
end

-- ID Handle Operations

-- Check if value is a valid ID handle
local function is_id_handle(v)
    return type(v) == "table" and v._type == "llui_id"
end

-- Get string key from ID handle (for state/lookup)
local function get_key(id_handle)
    if not is_id_handle(id_handle) then
        error("Expected ID handle, got " .. type(id_handle))
    end
    return id_handle._key
end

-- Create ID handle from label (e.g., "Submit")
function M.create_id(label, options)
    options = options or {}
    
    if options.id then
        -- Explicit user-provided ID
        local llay_obj = llay.ID(options.id)
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    elseif label then
        -- Generate from label
        local p_start = string.find(label, _separator, 1, true)
        local llay_obj
        if p_start then
            -- Label contains ## separator - hash it directly
            llay_obj = llay.ID(label)
        else
            -- Combine widget type and label
            llay_obj = llay.ID("widget" .. _separator .. label)
        end
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    else
        -- Anonymous ID with auto-increment counter
        local count = (_counters["widget"] or 0) + 1
        _counters["widget"] = count
        local llay_obj = llay.IDI("widget", count)
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    end
end

-- Create ID handle with explicit prefix (for specialized widgets)
function M.create_id_with_prefix(prefix, label, options)
    options = options or {}
    
    if options.id then
        local llay_obj = llay.ID(options.id)
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    elseif label then
        local llay_obj = llay.ID(prefix .. _separator .. label)
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    else
        local count = (_counters[prefix] or 0) + 1
        _counters[prefix] = count
        local llay_obj = llay.IDI(prefix, count)
        local key = tostring(llay_obj.id)
        return layout._create_handle(key, llay_obj)
    end
end

-- Main interaction check
function M.check(id_handle, opts)
    opts = opts or {}
    local key = get_key(id_handle)
    local enabled = (opts.enabled ~= false)
    local capture = opts.capture

    local is_hovered = _hovered_set[key] == true
    local was_pressed = _pressed_set[key] == true
    local is_active = (_active_key == key)

    -- Active capture blocks other elements
    if _active_key and _active_key ~= key then
        is_hovered = false
    end

    local pressed = is_hovered and _pointer.pressed and enabled

    if pressed and capture ~= false then
        _active_key = key
        is_active = true
    end

    local released = _pointer.released and was_pressed and enabled
    local clicked = released and is_hovered
    local dragging = is_active and _pointer.down and (_pointer.dx ~= 0 or _pointer.dy ~= 0)

    return {
        hovered = is_hovered,
        active = is_active,
        pressed = pressed,
        released = released,
        clicked = clicked,
        down = _pointer.down,
        dragging = dragging,
        delta = { x = _pointer.dx, y = _pointer.dy }
    }
end

function M.pointer()
    return _pointer
end

function M.wheel()
    return _wheel
end

function M.key_pressed(keycode)
    return _keys_pressed[keycode] == true
end

function M.key_down(keycode)
    return _keys_down[keycode] == true
end

function M.chars()
    return _chars_pressed
end

function M.focus(id_handle)
    if id_handle then
        _focus_key = get_key(id_handle)
    else
        _focus_key = nil
    end
end

function M.clear_focus()
    _focus_key = nil
end

function M.is_focused(id_handle)
    return _focus_key == get_key(id_handle)
end

function M.get_focused_key()
    return _focus_key
end

function M.pressed_outside(id_handles)
    if not _pointer.pressed then
        return false
    end

    -- Check if press was on any of the protected IDs
    for _, id_handle in ipairs(id_handles or {}) do
        local key = get_key(id_handle)
        if _pressed_set[key] then
            return false
        end
    end

    return true
end

-- Export ID handle validation for other modules
M._is_id_handle = is_id_handle
M._get_key = get_key

return M
