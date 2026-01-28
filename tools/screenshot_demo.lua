#!/usr/bin/env luajit
-- Simple screenshot generation demo
-- Usage: luajit tools/screenshot_demo.lua

-- Get the directory of this script
local script_dir = debug.getinfo(1, 'S').source:match("^@(.-)/[^/]+$") or "."
local repo_root = script_dir:match("^(.-)/tools$") or script_dir:match("^(.-)/[^/]+$") or "."

package.path = repo_root .. "/deps/llay/src/?.lua;" .. repo_root .. "/llui/?/init.lua;" .. repo_root .. "/llui/?.lua;" .. repo_root .. "/?.lua;" .. script_dir .. "/?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local raylib = rl

-- Initialize raylib (need window for OpenGL context, but hidden)
raylib.SetTraceLogLevel(raylib.LOG_WARNING)
raylib.SetConfigFlags(raylib.FLAG_WINDOW_HIDDEN)
raylib.InitWindow(1, 1, "Screenshot Demo")

local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")
local screenshot = require("tools.screenshot")
local id_sys = require("llui.id")

-- Initialize screenshot system
screenshot.configure({
    width = 600,
    height = 400,
    output_dir = "screenshots",
    padding = 6
})

screenshot.init("../fonts/Inter-Variable.ttf")

print("Llui Screenshot Generator Demo")
print("==============================\n")

-- =============================================================================
-- Example 1: Capture a single button state
-- =============================================================================

print("1. Capturing single button...")

screenshot.begin_frame()

-- Render a button
widgets.button("Click Me", { id = "my_button" })

-- End frame and get render commands
local cmds = screenshot.end_frame()

-- Capture the full frame first
screenshot.capture_full("button_example_full")
print("   Full frame saved: screenshots/button_example_full.png")

-- Capture just the button by ID
local btn_id = id_sys.get("btn", "Click Me", "my_button").id
local filepath = screenshot.capture_element(btn_id, "button_example_cropped")
print("   Cropped button saved: " .. filepath)

-- =============================================================================
-- Example 2: Capture multiple widget states
-- =============================================================================

print("\n2. Capturing multiple widget states...")

-- Helper function to capture a widget scenario
local function capture_widget_state(name, render_fn)
    screenshot.begin_frame()
    render_fn()
    screenshot.end_frame()
    screenshot.capture_full(name)
    print("   Saved: screenshots/" .. name .. ".png")
end

-- Button states
capture_widget_state("button_normal", function()
    widgets.button("Normal Button", { id = "btn1" })
end)

capture_widget_state("button_disabled", function()
    widgets.button("Disabled Button", { id = "btn1", enabled = false })
end)

-- Checkbox states
capture_widget_state("checkbox_unchecked", function()
    widgets.checkbox("Unchecked", false, { id = "chk1" })
end)

capture_widget_state("checkbox_checked", function()
    widgets.checkbox("Checked", true, { id = "chk1" })
end)

-- =============================================================================
-- Example 3: Batch capture multiple elements from one render
-- =============================================================================

print("\n3. Batch capturing elements...")

screenshot.begin_frame()

-- Render a panel with multiple widgets
llay.Element({
    layout = {
        sizing = { width = "GROW", height = "GROW" },
        layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
        padding = { 20, 20, 20, 20 },
        childGap = 15
    }
}, function()
    widgets.button("Button A", { id = "btn_a" })
    widgets.button("Button B", { id = "btn_b" })
    widgets.checkbox("Check 1", true, { id = "chk_1" })
    widgets.checkbox("Check 2", false, { id = "chk_2" })
end)

-- End frame and capture all elements at once
local cmds = screenshot.end_frame()
local elements = screenshot.find_all_elements(cmds)

print(string.format("   Found %d elements", table.maxn(elements)))

-- Capture each element (filter out very small ones)
local count = 0
for element_id, bounds in pairs(elements) do
    -- Only capture elements with meaningful size (> 10x10)
    if bounds.width > 10 and bounds.height > 10 then
        local filename = string.format("batch_element_%d", element_id)
        screenshot.capture_bounds(bounds, filename)
        count = count + 1
        print(string.format("   Element %d: %dx%d at (%.0f, %.0f)",
            element_id, bounds.width, bounds.height, bounds.x, bounds.y))
    end
end

-- Also save the full composition
screenshot.capture_full("batch_full")

-- =============================================================================
-- Example 4: Using the scenario API
-- =============================================================================

print("\n4. Using scenario API...")

-- Define a scenario for slider states
local slider_scenario = screenshot.scenario("slider_demo", {
    state = {
        values = { 0, 25, 50, 75, 100 }
    },
    render = function(state)
        llay.Element({
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = { 20, 20, 20, 20 },
                childGap = 20
            }
        }, function()
            for i, value in ipairs(state.values) do
                widgets.label(string.format("Slider at %d%%", value), { style = "body" })
                widgets.slider(value, 0, 100, 300, { id = "slider_" .. i })
            end
        end)
    end
})

-- Capture the full scenario
screenshot.begin_frame()
slider_scenario.render(slider_scenario.state)
screenshot.end_frame()
screenshot.capture_full("slider_scenario_full")
print("   Full scenario saved: screenshots/slider_scenario_full.png")

-- Capture individual elements from the scenario
-- We need to render once, collect all element IDs, then capture
screenshot.begin_frame()
slider_scenario.render(slider_scenario.state)
local cmds = screenshot.end_frame()
local elements = screenshot.find_all_elements(cmds)

-- Collect slider element IDs (they have reasonable sizes)
local slider_elements = {}
for element_id, bounds in pairs(elements) do
    if bounds.width > 50 and bounds.height > 10 and bounds.width < 400 then
        table.insert(slider_elements, { id = element_id, bounds = bounds })
    end
end

-- Sort by Y position to get them in order
table.sort(slider_elements, function(a, b) return a.bounds.y < b.bounds.y end)

-- Capture each slider
for i, elem in ipairs(slider_elements) do
    if i <= 5 then
        local filepath = screenshot.capture_bounds(elem.bounds, "slider_" .. i)
        print(string.format("   Slider %d saved: %s", i, filepath))
    end
end

-- =============================================================================
-- Cleanup
-- =============================================================================

print("\n==============================")
print("Screenshot generation complete!")
print("Output directory: screenshots/")

screenshot.shutdown()
raylib.CloseWindow()
