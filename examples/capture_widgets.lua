#!/usr/bin/env luajit
--[[
Simple Widget Capture Example - KISS approach

Usage:
    luajit examples/capture_widgets.lua
--]]

package.path = "deps/llay/demo-raylib/raylib-lua/src/?.lua;deps/llay/src/?.lua;llui/?/init.lua;llui/?.lua;?.lua;./?.lua;" .. package.path

-- Load raylib
require("raylib")
local raylib = rl
_G.raylib = rl

-- Initialize minimal window
raylib.SetTraceLogLevel(raylib.LOG_WARNING)
raylib.SetConfigFlags(raylib.FLAG_WINDOW_HIDDEN)
raylib.InitWindow(1, 1, "Capture")
raylib.SetTargetFPS(60)

-- Load modules
local backend = require("llui.backend.raylib")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")

-- Initialize LLUI
llay.init(1024 * 1024 * 32, { width = 400, height = 300 })
backend.set_font("fonts/Inter-Variable.ttf", 32)

llay.set_measure_text_function(function(text, config)
    local size = config and config.fontSize or 13
    return backend.measure_text(text, size)
end)

-- Capture single widgets
print("Capturing widgets...")

backend.capture_widget(function()
    widgets.button("Normal")
end, "screenshots/button_normal.png")

backend.capture_widget(function()
    widgets.button("Disabled", { enabled = false })
end, "screenshots/button_disabled.png")

backend.capture_widget(function()
    widgets.toggle("Switch", false)
end, "screenshots/toggle_off.png")

backend.capture_widget(function()
    widgets.toggle("Switch", true)
end, "screenshots/toggle_on.png")

backend.capture_widget(function()
    widgets.checkbox("Check", false)
end, "screenshots/checkbox_off.png")

backend.capture_widget(function()
    widgets.checkbox("Check", true)
end, "screenshots/checkbox_on.png")

-- Capture multiple states in one call
backend.capture_states({
    unchecked = function() widgets.radio_button("Option", false) end,
    checked = function() widgets.radio_button("Option", true) end,
    disabled = function() widgets.radio_button("Option", false, { enabled = false }) end
}, "screenshots", "radio")

print("Done! Check screenshots/ directory")
raylib.CloseWindow()
