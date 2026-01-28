#!/usr/bin/env luajit
-- Theme inspection tool - generates focused widget screenshots for visual review

package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

-- Get the directory of this script
local script_dir = debug.getinfo(1, 'S').source:match("^@(.-)/[^/]+$") or "."
local repo_root = script_dir:match("^(.-)/tools$") or script_dir:match("^(.-)/[^/]+$") or "."

package.path = repo_root .. "/deps/llay/src/?.lua;" .. repo_root .. "/llui/?/init.lua;" .. repo_root .. "/llui/?.lua;" .. repo_root .. "/?.lua;" .. script_dir .. "/?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local raylib = rl

-- Initialize raylib
raylib.SetTraceLogLevel(raylib.LOG_WARNING)
raylib.SetConfigFlags(raylib.FLAG_WINDOW_HIDDEN)
raylib.InitWindow(1, 1, "Theme Inspector")

local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")
local screenshot = require("tools.screenshot")

-- Setup
screenshot.configure({
    width = 600,
    height = 400,
    output_dir = "screenshots/theme_inspection",
    padding = 10
})

screenshot.init("../fonts/Inter-Variable.ttf")

-- Ensure output directory exists
os.execute("mkdir -p screenshots/theme_inspection")

print("Theme Inspection - Generating Widget Screenshots")
print("=" .. string.rep("=", 50))

-- Helper to capture a widget set
local function capture_widget_set(name, render_fn)
    screenshot.begin_frame()
    render_fn()
    screenshot.end_frame()
    local filepath = screenshot.capture_full(name)
    print("  " .. filepath)
end

-- =============================================================================
-- EGUI Dark Theme
-- =============================================================================

print("\nEGUI Dark Theme:")
theme.set_theme("egui", "dark")

capture_widget_set("egui_dark_buttons", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 20,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.button("Primary Button", { id = "btn1" })
        widgets.button("Disabled Button", { id = "btn2", enabled = false })
        llay.Element({ layout = { sizing = { width = 1, height = 20 } } })
        widgets.label("Button States", { style = "heading_3" })
    end)
end)

capture_widget_set("egui_dark_inputs", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 15,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.checkbox("Unchecked", false, { id = "chk1" })
        widgets.checkbox("Checked", true, { id = "chk2" })
        widgets.checkbox("Disabled", true, { id = "chk3", enabled = false })
        llay.Element({ layout = { sizing = { width = 1, height = 20 } } })
        widgets.toggle("Toggle Off", false, { id = "tgl1" })
        widgets.toggle("Toggle On", true, { id = "tgl2" })
    end)
end)

capture_widget_set("egui_dark_sliders", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 25,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.label("Slider at 0%", { style = "body" })
        widgets.slider(0, 0, 100, 300, { id = "sld1" })
        
        widgets.label("Slider at 50%", { style = "body" })
        widgets.slider(50, 0, 100, 300, { id = "sld2" })
        
        widgets.label("Slider at 100%", { style = "body" })
        widgets.slider(100, 0, 100, 300, { id = "sld3" })
    end)
end)

capture_widget_set("egui_dark_progress", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 20,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.label("Progress Bars", { style = "heading_3" })
        widgets.progress_bar(0.25, { width = 400, height = 8, id = "pb1" })
        widgets.progress_bar(0.50, { width = 400, height = 8, id = "pb2" })
        widgets.progress_bar(0.75, { width = 400, height = 8, id = "pb3" })
        widgets.progress_bar(1.00, { width = 400, height = 8, id = "pb4" })
    end)
end)

capture_widget_set("egui_dark_radios", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 15,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.label("Radio Buttons", { style = "heading_3" })
        widgets.radio_button("Option 1", true, { id = "rad1" })
        widgets.radio_button("Option 2", false, { id = "rad2" })
        widgets.radio_button("Option 3", false, { id = "rad3" })
        widgets.radio_button("Disabled", true, { id = "rad4", enabled = false })
    end)
end)

capture_widget_set("egui_dark_typography", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 10,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.TOP }
        }
    }, function()
        widgets.label("Typography", { style = "heading_1" })
        widgets.label("Heading 2 - Secondary", { style = "heading_2" })
        widgets.label("Body text - The quick brown fox jumps over the lazy dog.", { style = "body" })
        widgets.label("Caption - Small details and fine print here.", { style = "caption" })
        widgets.label("Monospace - return 0;", { style = "monospace" })
    end)
end)

capture_widget_set("egui_dark_panel", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 15,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.panel({ width = 400, backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
            widgets.label("Panel Title", { style = "heading_2" })
            widgets.label("This is a panel with secondary background color.", { style = "body" })
            llay.Element({ layout = { sizing = { width = 1, height = 10 } } })
            widgets.button("Panel Button", { id = "panel_btn" })
        end)
    end)
end)

-- =============================================================================
-- EGUI Light Theme
-- =============================================================================

print("\nEGUI Light Theme:")
theme.set_theme("egui", "light")

capture_widget_set("egui_light_buttons", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 20,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.button("Primary Button", { id = "btn1" })
        widgets.button("Disabled Button", { id = "btn2", enabled = false })
        llay.Element({ layout = { sizing = { width = 1, height = 20 } } })
        widgets.label("Button States", { style = "heading_3" })
    end)
end)

capture_widget_set("egui_light_inputs", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 15,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.checkbox("Unchecked", false, { id = "chk1" })
        widgets.checkbox("Checked", true, { id = "chk2" })
        widgets.checkbox("Disabled", true, { id = "chk3", enabled = false })
        llay.Element({ layout = { sizing = { width = 1, height = 20 } } })
        widgets.toggle("Toggle Off", false, { id = "tgl1" })
        widgets.toggle("Toggle On", true, { id = "tgl2" })
    end)
end)

capture_widget_set("egui_light_sliders", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            padding = { 30, 30, 30, 30 },
            childGap = 25,
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.label("Slider at 0%", { style = "body" })
        widgets.slider(0, 0, 100, 300, { id = "sld1" })
        
        widgets.label("Slider at 50%", { style = "body" })
        widgets.slider(50, 0, 100, 300, { id = "sld2" })
        
        widgets.label("Slider at 100%", { style = "body" })
        widgets.slider(100, 0, 100, 300, { id = "sld3" })
    end)
end)

print("\n" .. string.rep("=", 52))
print("Theme inspection complete!")
print("View images in: screenshots/theme_inspection/")
print(string.rep("=", 52))

screenshot.shutdown()
raylib.CloseWindow()
