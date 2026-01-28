local llay = require("init")
local renderer = require("llui.renderer")
local backend = require("llui.backend.raylib")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local keyboard = require("llui.keyboard")
local raylib = _G.raylib

local M = {}

-- Export keyboard module
M.keyboard = keyboard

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

    local mp = raylib.GetMousePosition()
    local down = raylib.IsMouseButtonDown(0)
    local wheel = raylib.GetMouseWheelMove()
    local dt = raylib.GetFrameTime()

    llay.set_pointer_state(mp.x, mp.y, down)
    
    -- Update scroll with capture awareness
    local interact = require("llui.interact")
    local captured_id = interact.get_capture() or 0
    local wheel_delta = interact.has_capture() and 0 or (wheel * 20)
    llay.update_scroll_containers(true, 0, wheel_delta, dt, captured_id)
    
    -- Safety: if mouse released, ensure capture is cleared for next frame
    if not down then
        interact.release()
    end
    
    llay.set_dimensions(raylib.GetScreenWidth(), raylib.GetScreenHeight())

    llay.begin_layout()
end

function M.end_frame()
    local cmds = llay.end_layout()
    renderer.render(cmds)
end

return M