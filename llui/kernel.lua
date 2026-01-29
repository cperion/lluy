local llay = require("init")

local M = {}

-- The Interaction Kernel
-- Central authority for all input signals
-- Consumes raw input and produces Canonical Signals

M.hot_id = nil
M.active_id = nil
M.focus_id = nil
M.last_item_id = nil

-- Current input state (abstracted from backend)
local _pointer_pos = { x = 0, y = 0 }
local _pointer_delta = { x = 0, y = 0 }
local _prev_down = false
local _curr_down = false
local _wheel = { x = 0, y = 0 }
local _pointer_pressed = false
local _pointer_released = false
local _keys_pressed = {}
local _keys_down = {}
local _chars_pressed = {}

-- Track hovered state per ID
local _hovered_ids = {}
local _prev_hovered_ids = {}

-- Track pressed/released state per ID
local _pressed_ids = {}
local _released_ids = {}
local _press_hovered_ids = {}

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

function M.update(pointer_pos, pointer_delta, is_down, wheel_delta, keys_pressed, keys_down, chars_pressed)
    M.last_item_id = nil

    -- Store current input state
    _pointer_pos = pointer_pos or { x = 0, y = 0 }
    _pointer_delta = pointer_delta or { x = 0, y = 0 }
    _curr_down = is_down or false
    _wheel = wheel_delta or { x = 0, y = 0 }
    _keys_pressed = keys_pressed or {}
    _keys_down = keys_down or {}
    _chars_pressed = chars_pressed or {}

    -- Determine Hovered (Hot)
    local hit_id = llay.hit_test(_pointer_pos.x, _pointer_pos.y)
    M.hot_id = hit_id

    -- Generate pressed/released events
    local pressed_this_frame = _curr_down and not _prev_down
    local released_this_frame = not _curr_down and _prev_down
    _pointer_pressed = pressed_this_frame
    _pointer_released = released_this_frame

    -- Get all hovered element IDs (includes parents of hit element)
    local all_hovered = llay.get_all_hovered_ids()
    _hovered_ids = {}
    for _, hid in ipairs(all_hovered) do
        _hovered_ids[hid] = true
    end

    -- Track pressed/released per ID
    _pressed_ids = {}
    _released_ids = {}
    _press_hovered_ids = {}

    if pressed_this_frame then
        if M.hot_id then
            _pressed_ids[M.hot_id] = true
        end
        for id, v in pairs(_hovered_ids) do
            if v == true then
                _press_hovered_ids[id] = true
            end
        end
    end

    if released_this_frame then
        -- Release applies to active capture if any, otherwise to hovered
        if M.active_id then
            _released_ids[M.active_id] = true
        else
            if M.hot_id then
                _released_ids[M.hot_id] = true
            end
        end
    end

    -- Update hovered tracking
    _prev_hovered_ids = _hovered_ids

    -- Focus handling - outside press detection
    if pressed_this_frame and hit_id ~= M.focus_id then
        M.focus_id = hit_id
    end

    -- Update previous state
    _prev_down = _curr_down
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

function M.wheel()
    return { x = _wheel.x, y = _wheel.y }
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

-- LEGACY API REMOVED - Use new primitives instead:
--   M.is_hot(id)      - Check if pointer is over element
--   M.pressed(id)     - Check if element was pressed this frame
--   M.released(id)    - Check if element was released this frame
--   M.is_active(id)   - Check if element is captured/active
--   M.is_focused(id)  - Check if element has focus

-- Focus management API
function M.set_focus(id)
    M.focus_id = id
end

function M.clear_focus()
    M.focus_id = nil
end

function M.is_focused(id)
    return M.focus_id == id
end

function M.get_focused()
    return M.focus_id
end

-- Capture API (llui-owned; does not affect llay hit-testing)
function M.capture(id)
    M.active_id = id
end

function M.release()
    M.active_id = nil
end

function M.is_captured(id)
    return M.active_id == id
end

function M.has_capture()
    return M.active_id ~= nil
end

function M.get_capture()
    return M.active_id
end

-- Utility: Get pointer delta for drag operations
function M.get_pointer_delta()
	return {
		x = _prev_pointer_pos.x,
		y = _prev_pointer_pos.y
	}
end

-- ==================================================================================
-- PRIMITIVE API
-- Widget-friendly access to interaction state
-- ==================================================================================

-- Get full pointer state in one call
-- Returns: { pos = {x,y}, delta = {x,y}, down = bool, pressed = bool, released = bool }
function M.pointer()
	return {
		pos = { x = _pointer_pos.x, y = _pointer_pos.y },
		delta = { x = _pointer_delta.x, y = _pointer_delta.y },
		down = _curr_down,
		pressed = _pointer_pressed,
		released = _pointer_released
	}
end

-- Get the topmost (frontmost) element ID under the pointer
function M.get_hot_id()
	return M.hot_id
end

-- Get the full hit path (array of IDs from topmost to bottom)
function M.hot_path()
	return llay.get_hit_path(_pointer_pos.x, _pointer_pos.y)
end

-- Check if specific ID is in the hot path (hovered)
function M.is_hot(id)
	if not id then return false end
	return _hovered_ids[id] == true
end

-- Check if specific ID is active (captured)
function M.is_active(id)
	return M.active_id == id
end

-- Check if press occurred on this ID this frame
function M.pressed(id)
    if not id then return false end
    return _pressed_ids[id] == true
end

-- True if the pointer was pressed this frame while inside id's hit path (includes parents).
function M.pressed_within(id)
    if not id then return false end
    return _pointer_pressed and _press_hovered_ids[id] == true
end

-- Check if release occurred on this ID this frame
function M.released(id)
    if not id then return false end
    return _released_ids[id] == true
end

-- Get drag delta for a captured element
function M.drag_delta(id)
	if not id or M.active_id ~= id then
		return { x = 0, y = 0 }
	end
	return { x = _pointer_delta.x, y = _pointer_delta.y }
end

-- Button primitive - combines all button logic in one call
-- Returns: { hovered, held, pressed, released, clicked }
function M.button(id, opts)
	opts = opts or {}
	local enabled = (opts.enabled ~= false)
	local hovered = M.is_hot(id)
	local pressed = M.pressed(id)
	local released = M.released(id)
	local held = M.is_active(id)

	if not enabled then
		-- Ensure disabled widgets never capture; clear if something disabled mid-interaction.
		if held and released then
			M.active_id = nil
			held = false
		end
		return {
			hovered = hovered,
			held = held,
			pressed = false,
			released = false,
			clicked = false
		}
	end
	
	-- Handle capture
	if pressed and hovered then
		M.active_id = id
		held = true
	end
	
	-- Clicked = released while active and still hovered
	local clicked = false
	if released and held and hovered then
		clicked = true
		M.active_id = nil
	elseif released and held and not hovered then
		-- Released outside, cancel
		M.active_id = nil
	end
	
	return {
		hovered = hovered,
		held = held,
		pressed = pressed,
		released = released,
		clicked = clicked
	}
end

-- Drag primitive - handles drag logic
-- Returns: { dragging, delta, start_pos, current_pos, pressed, released }
function M.drag(id, opts)
	opts = opts or {}
	local hovered = M.is_hot(id)
	local pressed = M.pressed(id)
	local released = M.released(id)
	local active = M.is_active(id)
	local dragging = false
	
	-- Start drag on press
	if pressed and hovered then
		M.active_id = id
		active = true
	end
	
	-- Dragging = active and pointer is down
	if active and _curr_down then
		dragging = true
	end
	
	-- Release on mouse up
	local was_active = active
	if released and active then
		M.active_id = nil
		active = false
		dragging = false
	end
	
	return {
		dragging = dragging,
		delta = dragging and { x = _pointer_delta.x, y = _pointer_delta.y } or { x = 0, y = 0 },
		start_pos = { x = _pointer_pos.x, y = _pointer_pos.y },  -- Simplified
		current_pos = { x = _pointer_pos.x, y = _pointer_pos.y },
		pressed = pressed,
		released = released and was_active
	}
end

-- Check if press occurred outside given IDs (for menu/combo close behavior)
-- ids: array of element IDs to check against
function M.outside_pressed(ids)
	if not _pointer_pressed then return false end
	
	local hot_id = M.hot_id
	if not hot_id then return true end
	
	for _, id in ipairs(ids or {}) do
		if id == hot_id then return false end
	end
	return true
end

return M
