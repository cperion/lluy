local llay = require("init")
local renderer = require("llui.renderer")
local raylib = _G.raylib

local M = {}

function M.init(width, height, capacity)
    capacity = capacity or 1024 * 1024 * 4
    llay.init(capacity, {width=width, height=height})

    llay.set_measure_text_function(function(text, config)
        return { width = #text * 10, height = 20 }
    end)
end

function M.begin_frame()
    local mp = raylib.GetMousePosition()
    local down = raylib.IsMouseButtonDown(0)
    local wheel = raylib.GetMouseWheelMove()
    local dt = raylib.GetFrameTime()

    llay.set_pointer_state(mp.x, mp.y, down)
    llay.update_scroll_containers(true, 0, wheel * 20, dt)
    llay.set_dimensions(raylib.GetScreenWidth(), raylib.GetScreenHeight())

    llay.begin_layout()
end

function M.end_frame()
    local cmds = llay.end_layout()
    renderer.render(cmds)
end

return M