-- Screenshot capture for UI layout debugging
package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local palette = require("llui.design.palette")
local llay = require("init")
local state = require("llui.state")

-- Initialize window
raylib.SetConfigFlags(raylib.FLAG_VSYNC_HINT)
raylib.InitWindow(1600, 900, "UI Layout Screenshot")
raylib.SetTargetFPS(1) -- Just 1 frame

llui.init(1600, 900, 1024 * 1024 * 32, "fonts/Inter-Variable.ttf")

-- Simple state
local checked = true
local slider_val = 50
local selected = "red"

-- Render ONE frame
llui.begin_frame()

-- Two floating windows
widgets.window("Window 1", {
    floating = true,
    default_pos = {x = 100, y = 100},
    size = {width = 300, height = 250},
    z_index = 100
}, function()
    widgets.label("This is window 1")
    if widgets.button("Click me") then end
    checked = widgets.checkbox("Toggle", checked)
    slider_val = widgets.slider(slider_val, 0, 100, 250)
    widgets.progress_bar(slider_val / 100)
end)

widgets.window("Window 2", {
    floating = true,
    default_pos = {x = 500, y = 100},
    size = {width = 300, height = 200},
    z_index = 101
}, function()
    widgets.label("This is window 2")
    selected = widgets.combo_box("Color", selected, {"red", "green", "blue"})
    widgets.separator()
    widgets.label("Select:")
    for _, opt in ipairs({"A", "B", "C"}) do
        if widgets.selectable("Option " .. opt, selected == opt) then
            selected = opt
        end
    end
end)

local cmds = llui.end_frame()

-- Render to screen and capture
raylib.BeginDrawing()
local bg = theme.visuals.colors.bg_fill.primary
raylib.ClearBackground({r = bg[1], g = bg[2], b = bg[3], a = 255})
llui.end_frame()
raylib.EndDrawing()

-- Capture screenshot
print("Saving screenshot...")
raylib.TakeScreenshot("/tmp/ui_layout_current.png")
print("Screenshot saved to /tmp/ui_layout_current.png")

raylib.CloseWindow()
