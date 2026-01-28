#!/usr/bin/env luajit
-- Comprehensive widget state capture
-- Generates screenshots of all widget states for documentation/debugging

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
raylib.InitWindow(1, 1, "Widget Capture")

local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")
local screenshot = require("tools.screenshot")
local id_sys = require("llui.id")

-- Setup
screenshot.configure({
    width = 500,
    height = 300,
    output_dir = "screenshots/widget_states",
    padding = 8
})

screenshot.init("../fonts/Inter-Variable.ttf")

-- Ensure output directory exists
os.execute("mkdir -p screenshots/widget_states")

print("Generating Widget State Screenshots")
print("====================================\n")

-- =============================================================================
-- Capture Helper
-- =============================================================================

local function capture_state(name, render_fn)
    screenshot.begin_frame()
    render_fn()
    screenshot.end_frame()
    screenshot.capture_full(name)
    print("  " .. name .. ".png")
end

-- =============================================================================
-- Button States
-- =============================================================================

print("Buttons:")
capture_state("button_normal", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.button("Normal Button", { id = "btn" })
    end)
end)

capture_state("button_disabled", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.button("Disabled Button", { id = "btn", enabled = false })
    end)
end)

-- =============================================================================
-- Checkbox States
-- =============================================================================

print("\nCheckboxes:")
capture_state("checkbox_unchecked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.checkbox("Unchecked", false, { id = "chk" })
    end)
end)

capture_state("checkbox_checked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.checkbox("Checked", true, { id = "chk" })
    end)
end)

capture_state("checkbox_disabled_unchecked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.checkbox("Disabled", false, { id = "chk", enabled = false })
    end)
end)

capture_state("checkbox_disabled_checked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.checkbox("Disabled", true, { id = "chk", enabled = false })
    end)
end)

-- =============================================================================
-- Toggle States
-- =============================================================================

print("\nToggles:")
capture_state("toggle_off", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.toggle("Toggle Off", false, { id = "tgl" })
    end)
end)

capture_state("toggle_on", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.toggle("Toggle On", true, { id = "tgl" })
    end)
end)

capture_state("toggle_disabled_off", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.toggle("Disabled", false, { id = "tgl", enabled = false })
    end)
end)

capture_state("toggle_disabled_on", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.toggle("Disabled", true, { id = "tgl", enabled = false })
    end)
end)

-- =============================================================================
-- Radio Button States
-- =============================================================================

print("\nRadio Buttons:")
capture_state("radio_unchecked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.radio_button("Option A", false, { id = "rad" })
    end)
end)

capture_state("radio_checked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.radio_button("Option A", true, { id = "rad" })
    end)
end)

capture_state("radio_disabled_unchecked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.radio_button("Option A", false, { id = "rad", enabled = false })
    end)
end)

capture_state("radio_disabled_checked", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.radio_button("Option A", true, { id = "rad", enabled = false })
    end)
end)

-- =============================================================================
-- Slider States
-- =============================================================================

print("\nSliders:")
capture_state("slider_0", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.slider(0, 0, 100, 250, { id = "sld" })
    end)
end)

capture_state("slider_50", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.slider(50, 0, 100, 250, { id = "sld" })
    end)
end)

capture_state("slider_100", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.slider(100, 0, 100, 250, { id = "sld" })
    end)
end)

capture_state("slider_disabled", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.slider(50, 0, 100, 250, { id = "sld", enabled = false })
    end)
end)

-- =============================================================================
-- Progress Bar States
-- =============================================================================

print("\nProgress Bars:")
capture_state("progress_0", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }, padding = { 50, 0, 50, 0 } } }, function()
        widgets.progress_bar(0, { width = "GROW", height = 8, id = "pb" })
    end)
end)

capture_state("progress_25", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }, padding = { 50, 0, 50, 0 } } }, function()
        widgets.progress_bar(0.25, { width = "GROW", height = 8, id = "pb" })
    end)
end)

capture_state("progress_50", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }, padding = { 50, 0, 50, 0 } } }, function()
        widgets.progress_bar(0.5, { width = "GROW", height = 8, id = "pb" })
    end)
end)

capture_state("progress_75", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }, padding = { 50, 0, 50, 0 } } }, function()
        widgets.progress_bar(0.75, { width = "GROW", height = 8, id = "pb" })
    end)
end)

capture_state("progress_100", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }, padding = { 50, 0, 50, 0 } } }, function()
        widgets.progress_bar(1.0, { width = "GROW", height = 8, id = "pb" })
    end)
end)

-- =============================================================================
-- Selectable States
-- =============================================================================

print("\nSelectables:")
capture_state("selectable_off", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.selectable("Selectable", false, { id = "sel" })
    end)
end)

capture_state("selectable_on", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.selectable("Selectable", true, { id = "sel" })
    end)
end)

capture_state("selectable_disabled", function()
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.selectable("Selectable", false, { id = "sel", enabled = false })
    end)
end)

-- =============================================================================
-- Theme Variants
-- =============================================================================

print("\nThemes (Light/Dark):")

-- Dark theme (default)
capture_state("theme_dark_button", function()
    theme.set_theme("egui", "dark")
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.button("Dark Theme", { id = "btn" })
    end)
end)

-- Light theme
capture_state("theme_light_button", function()
    theme.set_theme("egui", "light")
    llay.Element({ layout = { sizing = { width = "GROW", height = "GROW" }, childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER } } }, function()
        widgets.button("Light Theme", { id = "btn" })
    end)
end)

-- Reset to dark
theme.set_theme("egui", "dark")

-- =============================================================================
-- Layout Examples
-- =============================================================================

print("\nLayouts:")

capture_state("layout_horizontal", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 10,
            padding = { 20, 20, 20, 20 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.button("A", { id = "btn_a" })
        widgets.button("B", { id = "btn_b" })
        widgets.button("C", { id = "btn_c" })
    end)
end)

capture_state("layout_vertical", function()
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 10,
            padding = { 20, 20, 20, 20 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        widgets.button("A", { id = "btn_a" })
        widgets.button("B", { id = "btn_b" })
        widgets.button("C", { id = "btn_c" })
    end)
end)

-- =============================================================================
-- Complete
-- =============================================================================

print("\n====================================")
print("Screenshot generation complete!")
print("Output: screenshots/widget_states/")

screenshot.shutdown()
raylib.CloseWindow()
