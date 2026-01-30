-- Llui Main Module
-- Coordinates layout, interaction, and rendering

local llay = require("init")
local renderer = require("llui.renderer")
local layout = require("llui.layout")
local state = require("llui.state")
local keyboard = require("llui.keyboard")
local interact = require("llui.interact")
local scroll = require("llui.scroll")

local M = {}

-- Export modules
M.layout = layout
M.interact = interact
M.keyboard = keyboard
M.scroll = scroll
M.state = state

-- Active backend reference
local active_backend = nil

-- Previous mouse position for delta calculation
local _prev_mouse_pos = { x = 0, y = 0 }

-- Set the rendering backend
-- backend_name: "raylib" | "love2d"
function M.set_backend(backend_name)
    renderer.set_backend(backend_name)
    active_backend = renderer.get_backend()
    keyboard.set_backend(backend_name)
    return active_backend
end

-- Get current backend
function M.get_backend()
    return active_backend or renderer.get_backend()
end

function M.init(width, height, capacity, font_path, backend_name)
    -- Set backend if specified, otherwise default to raylib
    if backend_name then
        M.set_backend(backend_name)
    else
        -- Default to raylib for backwards compatibility
        M.set_backend("raylib")
    end

    capacity = capacity or 1024 * 1024 * 4
    llay.init(capacity, {width=width, height=height})

    local font = active_backend.set_font(font_path, 32)
    local base_size = font and 32 or 20

    llay.set_measure_text_function(function(text, config)
        local size = config and config.fontSize or base_size
        -- Backend-specific text measurement
        if active_backend.measure_text then
            return active_backend.measure_text(text, size, font)
        end
        -- Fallback estimation
        return { width = #text * (size * 0.6), height = size }
    end)
end

function M.begin_frame(input_state)
    -- Reset frame-scoped systems
    state.begin_frame()
    keyboard.update()

    -- Input state can be passed directly (Love2D) or collected from backend (Raylib)
    local mp, down, wheel, dt, keys_pressed, keys_down, chars_pressed

    if input_state then
        -- Love2D style: input passed directly
        mp = input_state.mouse_pos or { x = 0, y = 0 }
        down = input_state.mouse_down or false
        wheel = input_state.wheel or { x = 0, y = 0 }
        dt = input_state.dt or 0
        keys_pressed = input_state.keys_pressed or {}
        keys_down = input_state.keys_down or {}
        chars_pressed = input_state.chars_pressed or {}
    else
        -- Raylib style: collect from backend
        local raylib = _G.raylib
        mp = raylib.GetMousePosition()
        down = raylib.IsMouseButtonDown(0)
        wheel = { x = 0, y = raylib.GetMouseWheelMove() }
        dt = raylib.GetFrameTime()

        keys_pressed = {}
        keys_down = {}
        chars_pressed = {}

        -- Check for key presses
        for key_name, key_code in pairs(interact.Key) do
            if raylib.IsKeyPressed(key_code) then
                keys_pressed[key_code] = true
            end
            if raylib.IsKeyDown(key_code) then
                keys_down[key_code] = true
            end
        end

        -- Collect character input
        while true do
            local char = raylib.GetCharPressed()
            if char == 0 then break end
            table.insert(chars_pressed, char)
        end
    end

    -- Calculate mouse delta
    local delta = {
        x = mp.x - _prev_mouse_pos.x,
        y = mp.y - _prev_mouse_pos.y
    }

    -- Update core pointer state
    llay.set_pointer_state(mp.x, mp.y, down)

    -- Update interaction system (includes ID counter reset and hit testing)
    interact.begin_frame({
        mouse = { x = mp.x, y = mp.y, down = down },
        wheel = wheel,
        keys_pressed = keys_pressed,
        keys_down = keys_down,
        chars_pressed = chars_pressed
    })

    -- Update previous mouse position
    _prev_mouse_pos = { x = mp.x, y = mp.y }

    -- Begin layout frame
    layout.begin_frame()

    -- Begin scroll frame
    scroll.begin_frame()

    -- Set dimensions (backend-specific)
    if _G.raylib then
        llay.set_dimensions(_G.raylib.GetScreenWidth(), _G.raylib.GetScreenHeight())
    elseif input_state and input_state.screen_width then
        llay.set_dimensions(input_state.screen_width, input_state.screen_height)
    end

    llay.begin_layout()
end

function M.end_frame()
    local cmds = layout.end_frame()
    renderer.render(cmds)
end

return M
