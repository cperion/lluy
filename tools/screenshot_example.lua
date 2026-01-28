#!/usr/bin/env luajit
-- Screenshot generation example
-- This demonstrates how to capture widgets in different states

package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

-- IMPORTANT: For screenshot generation, we need to initialize raylib WITHOUT a window
-- We use the offscreen/context mode
local raylib = rl

-- Initialize raylib in headless mode (no window needed for offscreen rendering)
raylib.SetTraceLogLevel(raylib.LOG_WARNING)

-- Create a minimal window (required by raylib for OpenGL context, but we won't show it)
raylib.SetConfigFlags(raylib.FLAG_WINDOW_HIDDEN)
raylib.InitWindow(1, 1, "Screenshot Generator")
raylib.SetTargetFPS(60)

local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")
local screenshot = require("tools.screenshot_generator")
local id_sys = require("llui.id")

-- Initialize the screenshot generator
screenshot.init("../fonts/Inter-Variable.ttf")
screenshot.set_size(800, 600)
screenshot.set_output_dir("screenshots/widgets")

-- =============================================================================
-- Define Scenarios
-- =============================================================================

-- Button in different states
screenshot.define_scenario("button_states", {
    description = "Button widget in all its states",
    target_ids = {}, -- Will be populated with element IDs
    padding = 8,
    filename_prefix = "button",
    state = {},
    render_fn = function(state)
        llay.Element({
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = { 20, 20, 20, 20 },
                childGap = 20
            }
        }, function()
            -- Normal button
            widgets.button("Normal Button", { id = "btn_normal" })

            -- Disabled button
            widgets.button("Disabled Button", { id = "btn_disabled", enabled = false })

            -- Primary/Accent button (using different styling via options)
            widgets.button("Primary Button", { id = "btn_primary" })
        end)
    end
})

-- Checkbox states
screenshot.define_scenario("checkbox_states", {
    description = "Checkbox widget in all its states",
    target_ids = {},
    padding = 6,
    filename_prefix = "checkbox",
    state = {
        checked = true,
        unchecked = false
    },
    render_fn = function(state)
        llay.Element({
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = { 20, 20, 20, 20 },
                childGap = 10
            }
        }, function()
            -- Unchecked
            widgets.checkbox("Unchecked", state.unchecked, { id = "chk_unchecked" })

            -- Checked
            widgets.checkbox("Checked", state.checked, { id = "chk_checked" })

            -- Disabled unchecked
            widgets.checkbox("Disabled Unchecked", state.unchecked, { id = "chk_disabled_off", enabled = false })

            -- Disabled checked
            widgets.checkbox("Disabled Checked", state.checked, { id = "chk_disabled_on", enabled = false })
        end)
    end
})

-- Slider states
screenshot.define_scenario("slider_states", {
    description = "Slider widget showing different values",
    target_ids = {},
    padding = 6,
    filename_prefix = "slider",
    state = {
        value_0 = 0,
        value_50 = 50,
        value_100 = 100
    },
    render_fn = function(state)
        llay.Element({
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = { 20, 20, 20, 20 },
                childGap = 20
            }
        }, function()
            widgets.label("Slider at 0%:", { style = "body" })
            widgets.slider(state.value_0, 0, 100, 300, { id = "slider_0" })

            widgets.label("Slider at 50%:", { style = "body" })
            widgets.slider(state.value_50, 0, 100, 300, { id = "slider_50" })

            widgets.label("Slider at 100%:", { style = "body" })
            widgets.slider(state.value_100, 0, 100, 300, { id = "slider_100" })

            widgets.label("Disabled Slider:", { style = "body" })
            widgets.slider(50, 0, 100, 300, { id = "slider_disabled", enabled = false })
        end)
    end
})

-- Toggle states
screenshot.define_scenario("toggle_states", {
    description = "Toggle switch widget in different states",
    target_ids = {},
    padding = 6,
    filename_prefix = "toggle",
    state = {
        off = false,
        on = true
    },
    render_fn = function(state)
        llay.Element({
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = { 20, 20, 20, 20 },
                childGap = 15
            }
        }, function()
            widgets.toggle("Toggle Off", state.off, { id = "toggle_off" })
            widgets.toggle("Toggle On", state.on, { id = "toggle_on" })
            widgets.toggle("Disabled Off", state.off, { id = "toggle_dis_off", enabled = false })
            widgets.toggle("Disabled On", state.on, { id = "toggle_dis_on", enabled = false })
        end)
    end
})

-- Full widget gallery (for documentation)
screenshot.define_scenario("widget_gallery", {
    description = "Complete widget gallery overview",
    target_ids = {}, -- Capture full frame
    padding = 0,
    filename_prefix = "gallery",
    state = {},
    render_fn = function(state)
        widgets.window("Widget Gallery", {
            size = { width = "GROW", height = "GROW" }
        }, function()
            llay.Element({
                layout = {
                    layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                    childGap = 20,
                    sizing = { width = "GROW", height = "FIT" }
                }
            }, function()
                -- Column 1: Buttons and toggles
                llay.Element({
                    layout = {
                        layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                        childGap = 10,
                        sizing = { width = "FIT", height = "FIT" }
                    }
                }, function()
                    widgets.button("Button", { id = "gallery_btn" })
                    widgets.checkbox("Checkbox", true, { id = "gallery_chk" })
                    widgets.toggle("Toggle", true, { id = "gallery_tgl" })
                end)

                -- Column 2: Inputs
                llay.Element({
                    layout = {
                        layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                        childGap = 10,
                        sizing = { width = "FIT", height = "FIT" }
                    }
                }, function()
                    widgets.radio_button("Radio", true, { id = "gallery_radio" })
                    widgets.slider(50, 0, 100, 150, { id = "gallery_slider" })
                    widgets.progress_bar(0.6, { width = 150, id = "gallery_progress" })
                end)
            end)
        end)
    end
})

-- =============================================================================
-- Element ID Resolution Helper
-- =============================================================================

-- After a frame is rendered, we need to resolve the actual element IDs
-- This helper runs a capture and extracts the IDs for targeted elements
local function resolve_element_ids()
    print("\nResolving element IDs for targeting...")

    -- First pass: Render and collect IDs
    screenshot.begin_capture()

    -- Run all render functions to collect IDs
    for name, scenario in pairs(screenshot.list_scenarios()) do
        local sc = screenshot.get_scenario(scenario)
        if sc and sc.render_fn then
            -- Just render to get IDs - we'll re-render for capture
            sc.render_fn(sc.state)
            llay.Element({ layout = { sizing = { width = 1, height = 50 } } }) -- Spacer
        end
    end

    local cmds = screenshot.end_capture()

    -- Extract all element IDs and their bounds from the commands
    local element_map = {}
    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)
        local b = cmd.boundingBox

        if id and id > 0 and b.width > 0 and b.height > 0 then
            element_map[id] = {
                x = b.x,
                y = b.y,
                width = b.width,
                height = b.height
            }
        end
    end

    print(string.format("Found %d elements", table.maxn(element_map)))

    return element_map
end

-- =============================================================================
-- Capture with Smart Targeting
-- =============================================================================

-- This function captures scenarios and automatically finds element IDs
function M.capture_with_auto_targets(scenario_name, id_patterns)
    local scenario = screenshot.get_scenario(scenario_name)
    if not scenario then
        error("Scenario not found: " .. tostring(scenario_name))
    end

    -- First, render the scenario once to collect all element IDs
    screenshot.begin_capture()
    scenario.render_fn(scenario.state)
    local cmds = screenshot.end_capture()

    -- Collect all valid element IDs
    local all_ids = {}
    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)
        if id and id > 0 then
            table.insert(all_ids, id)
        end
    end

    -- If id_patterns provided, filter by pattern (e.g., "btn_" prefix)
    local target_ids = {}
    if id_patterns and #id_patterns > 0 then
        for _, id in ipairs(all_ids) do
            for _, pattern in ipairs(id_patterns) do
                -- Check if ID string representation matches pattern
                if tostring(id):match(pattern) or pattern == "all" then
                    table.insert(target_ids, id)
                    break
                end
            end
        end
    else
        target_ids = all_ids
    end

    -- Update scenario with found IDs and capture
    scenario.target_ids = target_ids
    return screenshot.capture_scenario(scenario_name)
end

-- =============================================================================
-- Run Screenshots
-- =============================================================================

print("=" .. string.rep("=", 60))
print("Llui Screenshot Generator")
print("=" .. string.rep("=", 60))

-- Resolve IDs first
local element_map = resolve_element_ids()
print(string.format("Mapped %d elements\n", table.maxn(element_map)))

-- Now capture each scenario
local scenarios_to_run = screenshot.list_scenarios()

for _, name in ipairs(scenarios_to_run) do
    print("\nCapturing: " .. name)
    local results = M.capture_with_auto_targets(name, {"all"})

    for _, result in ipairs(results) do
        print(string.format("  %s: %s (%dx%d)",
            result.id,
            result.filepath,
            result.bounds.width,
            result.bounds.height
        ))
    end
end

print("\n" .. string.rep("=", 62))
print("Screenshot generation complete!")
print("Output directory: " .. screenshot.set_output_dir())
print(string.rep("=", 62))

-- Cleanup
screenshot.shutdown()
raylib.CloseWindow()

return M
