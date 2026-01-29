local llay = require("init")

local M = {}

-- The Interaction Kernel
-- Central authority for all input signals
-- Consumes raw input and produces Canonical Signals

M.hot_id = nil
M.active_id = nil
M.focus_id = nil
M.last_item_id = nil
M.signals = {} -- Map of ID -> {signal_name = true}

-- Current input state (abstracted from backend)
local _pointer_pos = { x = 0, y = 0 }
local _pointer_delta = { x = 0, y = 0 }
local _prev_down = false
local _keys_pressed = {}
local _keys_down = {}
local _chars_pressed = {}

-- Track all hovered IDs from previous frame for proper leave signal generation
local _prev_hovered_ids = {}

-- Key code constants (backend-agnostic)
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
}

-- Signal generation helpers
local function add_sig(id, sig)
    if not id then return end
    M.signals[id] = M.signals[id] or {}
    M.signals[id][sig] = true
end

function M.update(pointer_pos, pointer_delta, is_down, keys_pressed, keys_down, chars_pressed)
    M.signals = {}
    M.last_item_id = nil

    -- Store current input state
    _pointer_pos = pointer_pos or { x = 0, y = 0 }
    _pointer_delta = pointer_delta or { x = 0, y = 0 }
    _keys_pressed = keys_pressed or {}
    _keys_down = keys_down or {}
    _chars_pressed = chars_pressed or {}

    -- Determine Hovered (Hot)
    local hit_id = llay.hit_test(_pointer_pos.x, _pointer_pos.y)
    local prev_hot = M.hot_id
    M.hot_id = hit_id

    -- Generate Pointer Signals
    local pressed = is_down and not _prev_down
    local released = not is_down and _prev_down

    -- Calculate drag delta
    local dx = _pointer_delta.x
    local dy = _pointer_delta.y
    local dragging = is_down and (dx ~= 0 or dy ~= 0)

    -- Get all hovered element IDs (includes parents of hit element)
    local all_hovered = llay.get_all_hovered_ids()

    -- Route signals to ALL hovered IDs (not just the topmost)
    -- This ensures parent widgets receive signals when children are clicked
    for _, hid in ipairs(all_hovered) do
        add_sig(hid, "hover")
        if pressed then add_sig(hid, "press") end
    end

    -- Send leave signals to all IDs that were hovered last frame but aren't this frame
    for _, prev_hid in ipairs(_prev_hovered_ids) do
        local still_hovered = false
        for _, curr_hid in ipairs(all_hovered) do
            if curr_hid == prev_hid then
                still_hovered = true
                break
            end
        end
        if not still_hovered then
            add_sig(prev_hid, "leave")
        end
    end

    -- Store current hovered IDs for next frame
    _prev_hovered_ids = all_hovered

    -- Active ID (Capture) Handling
    local active = llay.get_capture()
    M.active_id = active

    if active then
        add_sig(active, "hold")
        if dragging then add_sig(active, "drag") end
        if released then
            if llay.pointer_over(active) then
                add_sig(active, "release_inside")
            else
                add_sig(active, "release_outside")
            end
        end
    end

    -- Focus handling - outside press detection
    if pressed and hit_id ~= M.focus_id then
        if M.focus_id then
            add_sig(M.focus_id, "blur")
        end
        if hit_id then
            add_sig(hit_id, "focus")
            M.focus_id = hit_id
        else
            M.focus_id = nil
        end
    end

    -- Update previous state
    _prev_down = is_down
end

function M.set_last_item(id)
    M.last_item_id = id
end

function M.get_last_item()
    return M.last_item_id
end

-- Input state accessors (backend-agnostic API)
function M.pointer_pos()
    return { x = _pointer_pos.x, y = _pointer_pos.y }
end

function M.pointer_delta()
    return { x = _pointer_delta.x, y = _pointer_delta.y }
end

function M.is_key_pressed(key_code)
    return _keys_pressed[key_code] or false
end

function M.is_key_down(key_code)
    return _keys_down[key_code] or false
end

function M.get_chars_pressed()
    -- Return a copy of the chars table
    local chars = {}
    for i, char in ipairs(_chars_pressed) do
        chars[i] = char
    end
    return chars
end

-- Get all signals for a specific ID
function M.get_signals(id)
    return M.signals[id] or {}
end

-- Check if a specific signal is present for an ID
function M.has_signal(id, signal)
    local sigs = M.signals[id]
    return sigs and sigs[signal] == true
end

-- Focus management API
function M.set_focus(id)
    if M.focus_id and M.focus_id ~= id then
        add_sig(M.focus_id, "blur")
    end
    M.focus_id = id
    if id then
        add_sig(id, "focus")
    end
end

function M.clear_focus()
    if M.focus_id then
        add_sig(M.focus_id, "blur")
        M.focus_id = nil
    end
end

function M.is_focused(id)
    return M.focus_id == id
end

function M.get_focused()
    return M.focus_id
end

-- Capture API (delegates to llay core)
function M.capture(id)
    llay.capture(id)
    M.active_id = id
end

function M.release()
    llay.release_capture()
    M.active_id = nil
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

-- Utility: Get pointer delta for drag operations
function M.get_pointer_delta()
    return {
        x = _prev_pointer_pos.x,
        y = _prev_pointer_pos.y
    }
end

return M
