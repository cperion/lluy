local llay = require("init")
local renderer = require("llui.renderer")
local backend = require("llui.backend.raylib")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local keyboard = require("llui.keyboard")
local kernel = require("llui.kernel")
local raylib = _G.raylib

local M = {}

-- Export modules
M.keyboard = keyboard
M.kernel = kernel

-- Previous mouse position for delta calculation
local _prev_mouse_pos = { x = 0, y = 0 }

function M.init(width, height, capacity, font_path)
    capacity = capacity or 1024 * 1024 * 4
    llay.init(capacity, {width=width, height=height})

    local font = backend.set_font(font_path, 32)
    local base_size = font and 32 or 20

    llay.set_measure_text_function(function(text, config)
        local size = config and config.fontSize or base_size
        if font and font.texture.id > 0 then
            local m = raylib.MeasureTextEx(font, text, size, 0)
            return { width = m.x, height = m.y }
        end
        return { width = #text * (size * 0.6), height = size }
    end)
end

function M.begin_frame()
    id_sys.begin_frame()
    memory.begin_frame()
    keyboard.update()

    -- Collect all input from backend (Raylib)
    local mp = raylib.GetMousePosition()
    local down = raylib.IsMouseButtonDown(0)
    local wheel = raylib.GetMouseWheelMove()
    local dt = raylib.GetFrameTime()

    -- Calculate mouse delta
    local delta = {
        x = mp.x - _prev_mouse_pos.x,
        y = mp.y - _prev_mouse_pos.y
    }

    -- Collect keyboard input
    local keys_pressed = {}
    local keys_down = {}
    local chars_pressed = {}

    -- Check for key presses (only the keys widgets care about)
    for key_name, key_code in pairs(kernel.Key) do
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

    -- Update core pointer state first so kernel hit-testing sees current pointerOverIds
    -- (still based on previous frame geometry, which is correct for immediate-mode UIs)
    llay.set_pointer_state(mp.x, mp.y, down)

    -- Update Interaction Kernel with all input state
    kernel.update(
        { x = mp.x, y = mp.y },
        delta,
        down,
        keys_pressed,
        keys_down,
        chars_pressed
    )

    -- Update previous mouse position
    _prev_mouse_pos = { x = mp.x, y = mp.y }

    -- Update scroll containers - uses internal capture state from llay core
    -- Only the captured or topmost scroll container receives wheel events
    local wheel_delta = llay.get_capture() and 0 or (wheel * 20)
    llay.update_scroll_containers(true, 0, wheel_delta, dt)

    llay.set_dimensions(raylib.GetScreenWidth(), raylib.GetScreenHeight())

    llay.begin_layout()
end

function M.end_frame()
    local cmds = llay.end_layout()
    renderer.render(cmds)
end

return M
