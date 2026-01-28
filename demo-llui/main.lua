package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")

raylib.SetConfigFlags(raylib.FLAG_VSYNC_HINT)
raylib.SetConfigFlags(raylib.FLAG_MSAA_4X_HINT)
raylib.InitWindow(1280, 800, "Llui Widget Gallery")
raylib.SetTargetFPS(60)

llui.init(1280, 800, 1024 * 1024 * 32, "fonts/Inter-Variable.ttf")

-- Load a test texture
local image_data = raylib.GenImageChecked(256, 256, 32, 32, {200,200,200,255}, {100,100,100,255})
local texture = raylib.LoadTextureFromImage(image_data)
raylib.UnloadImage(image_data)

local state = {
    toggle1 = false,
    toggle2 = true,
    checkbox1 = false,
    checkbox2 = true,
    radio_choice = 1,
    slider_float = 0.5,
    slider_int = 50,
    progress = 0.3,
    volume = 75,
    name = "",
    color = {255, 0, 0, 255},
    text_input = "Editable Text",
    
    combo_value = "Option A",
    drag_val = 42.0,
    sel1 = false,
    sel2 = true,
    
    theme_mode = "dark"
}

local combo_opts = { "Option A", "Option B", "Option C", "Option D" }

while not raylib.WindowShouldClose() do
    -- Animation
    state.progress = (math.sin(raylib.GetTime()) + 1) * 0.5

    llui.begin_frame()

    -- MENU BAR
    widgets.menu_bar(function()
        widgets.menu_button("File", function()
            if widgets.selectable("New", false) then print("New") end
            if widgets.selectable("Open", false) then print("Open") end
            widgets.separator()
            if widgets.selectable("Quit", false) then raylib.CloseWindow() end
        end)
        
        widgets.menu_button("Edit", function()
            widgets.selectable("Cut", false)
            widgets.selectable("Copy", false)
            widgets.selectable("Paste", false)
        end)
        
        widgets.menu_button("View", function()
            widgets.selectable("Zoom In", false)
            widgets.selectable("Zoom Out", false)
        end)

        widgets.menu_button("Theme", function()
            -- Variant Switcher
            widgets.label("Variant", { style = "caption" })
            if widgets.radio_button("Dark", state.theme_mode == "dark") then
                state.theme_mode = "dark"
                theme.set_theme(state.theme_mode)
            end
            if widgets.radio_button("Light", state.theme_mode == "light") then
                state.theme_mode = "light"
                theme.set_theme(state.theme_mode)
            end
            
            widgets.separator()
            
            -- Theme Switcher
            widgets.label("Style", { style = "caption" })
            local themes_list = { "egui", "modern", "mono", "material", "terminal" }
            for _, tname in ipairs(themes_list) do
                if widgets.selectable(tname:sub(1,1):upper() .. tname:sub(2), theme.active_theme_name == tname) then
                    theme.set_theme(tname, state.theme_mode)
                end
            end
        end)
    end)

    -- Root Window
    widgets.window("Llui Widget Gallery", { 
        size = { width = "GROW", height = "GROW" },
        id = "root_window"
    }, function()
        
        widgets.scroll_area({ width = "GROW", height = "GROW", id = "main_scroll" }, function()
            
            -- HEADER
            widgets.label("Llui Widget Gallery", { style = "heading_1" })
            widgets.label("A complete showcase of all available widgets and styles.", { style = "body", color = theme.visuals.colors.fg_stroke.text.secondary })
            widgets.separator({ spacing = 20 })

            -- 1. TYPOGRAPHY
            widgets.collapsing_header("1. Typography", { default_open = true }, function()
                widgets.panel({ width = "GROW" }, function()
                    widgets.label("Heading 1 - The quick brown fox", { style = "heading_1" })
                    widgets.label("Heading 2 - The quick brown fox", { style = "heading_2" })
                    widgets.label("Body - The quick brown fox jumps over the lazy dog.", { style = "body" })
                    widgets.label("Caption - Small details and fine print.", { style = "caption" })
                    widgets.label("Monospace - return 0;", { style = "monospace" })
                    
                    -- Colored text
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width="FIT", height="FIT" } } }, function()
                        widgets.label("Primary", { style = "body", color = theme.visuals.colors.fg_stroke.text.primary })
                        widgets.label("Secondary", { style = "body", color = theme.visuals.colors.fg_stroke.text.secondary })
                        widgets.label("Disabled", { style = "body", color = theme.visuals.colors.fg_stroke.text.disabled })
                        widgets.label("Accent (Blue)", { style = "body", color = theme.visuals.colors.accent.blue })
                        widgets.label("Error (Red)", { style = "body", color = theme.visuals.colors.accent.red })
                    end)
                end)
            end)
            widgets.separator()

            -- 2. INPUTS
            widgets.collapsing_header("2. Inputs", { default_open = true }, function()
                
                -- Buttons
                widgets.label("Buttons", { style = "heading_3" })
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width="FIT", height="FIT" } } }, function()
                    if widgets.button("Regular Button", { id = "btn1" }) then print("Clicked 1") end
                    widgets.tooltip("This is a standard button")
                    
                    if widgets.button("Another Button", { id = "btn2" }) then print("Clicked 2") end
                    widgets.tooltip("This button prints to console")
                    
                    widgets.button("Disabled", { id = "btn3", enabled = false })
                end)

                -- Checkboxes & Toggles
                widgets.label("Booleans", { style = "heading_3" })
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 40, sizing = { width="FIT", height="FIT" } } }, function()
                    -- Checkboxes
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM, childGap = 5, sizing = { width="FIT", height="FIT" } } }, function()
                        state.checkbox1 = widgets.checkbox("Checkbox (Off)", state.checkbox1, { id = "chk1" })
                        state.checkbox2 = widgets.checkbox("Checkbox (On)", state.checkbox2, { id = "chk2" })
                        widgets.checkbox("Disabled Checkbox", true, { id = "chk3", enabled = false })
                    end)

                    -- Toggles
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM, childGap = 5, sizing = { width="FIT", height="FIT" } } }, function()
                        state.toggle1 = widgets.toggle("Toggle 1", state.toggle1, { id = "tgl1" })
                        state.toggle2 = widgets.toggle("Toggle 2", state.toggle2, { id = "tgl2" })
                    end)
                end)

                -- Radio Buttons
                widgets.label("Radio Buttons", { style = "heading_3" })
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 20, sizing = { width="FIT", height="FIT" } } }, function()
                    if widgets.radio_button("Option One", state.radio_choice == 1, { id = "rad1" }) then state.radio_choice = 1 end
                    if widgets.radio_button("Option Two", state.radio_choice == 2, { id = "rad2" }) then state.radio_choice = 2 end
                    if widgets.radio_button("Option Three", state.radio_choice == 3, { id = "rad3" }) then state.radio_choice = 3 end
                end)

                -- Selectables
                widgets.label("Selectables", { style = "heading_3" })
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 5, sizing = { width="FIT", height="FIT" } } }, function()
                    if widgets.selectable("Item 1 (Off)", state.sel1, { id = "sel1" }) then state.sel1 = not state.sel1 end
                    if widgets.selectable("Item 2 (On)", state.sel2, { id = "sel2" }) then state.sel2 = not state.sel2 end
                end)
                
                -- Combo Box
                widgets.label("Combo Box", { style = "heading_3" })
                state.combo_value = widgets.combo_box("Pick an option:", state.combo_value, combo_opts, { id = "combo1" })

            end)
            
            widgets.separator()

            -- 3. NUMERIC & PROGRESS
            widgets.collapsing_header("3. Values & Progress", { default_open = true }, function()
                
                -- Sliders
                widgets.panel({ width = "GROW" }, function()
                    widgets.label("Float Slider (0.0 - 1.0)", { style = "body" })
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width="FIT", height="FIT" }, childAlignment = {y = llay.AlignY.CENTER} } }, function()
                        state.slider_float = widgets.slider(state.slider_float, 0, 1, 300, { id = "sl_float" })
                        widgets.label(string.format("%.3f", state.slider_float), { style = "monospace" })
                    end)

                    widgets.label("Integer Slider (0 - 100)", { style = "body" })
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width="FIT", height="FIT" }, childAlignment = {y = llay.AlignY.CENTER} } }, function()
                        state.slider_int = widgets.slider(state.slider_int, 0, 100, 300, { id = "sl_int" })
                        widgets.label(string.format("%d", math.floor(state.slider_int)), { style = "monospace" })
                    end)
                    
                    widgets.label("Drag Value (Click & Drag)", { style = "body" })
                    state.drag_val = widgets.drag_value(state.drag_val, 0.5, 0, 100, { id = "drag1" })
                end)

                -- Progress Bars
                widgets.label("Progress Bars", { style = "heading_3" })
                widgets.progress_bar(state.progress, { width = "GROW", height = 8, id = "pb1" })
                widgets.progress_bar(0.75, { width = "GROW", height = 16, id = "pb2" })
            end)
            
            widgets.separator()

            -- 4. VISUALS & MEDIA
            widgets.collapsing_header("4. Visuals & Media", { default_open = true }, function()
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 20, sizing = { width="FIT", height="FIT" } } }, function()
                    -- Colors
                    widgets.panel({ width = 150 }, function()
                        widgets.label("Color Picker", { style = "body" })
                        widgets.color_picker(state.color, { id = "cp1", size = 64 })
                    end)

                    -- Images
                    widgets.panel({ width = "FIT" }, function()
                        widgets.label("Texture / Image", { style = "body" })
                        widgets.image(texture, 128, 128, { id = "img1" })
                    end)
                end)
            end)

            widgets.separator()

            -- 5. TEXT INPUT
            widgets.collapsing_header("5. Text Input", { default_open = true }, function()
                state.text_input = widgets.text_edit(state.text_input, { width = 400, hint = "Type something here...", id = "txt1" })
            end)

            widgets.separator()

            -- 6. LAYOUTS
            widgets.collapsing_header("6. Layout Nesting", { default_open = false }, function()
                widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
                    widgets.label("Outer Panel", { style = "heading_3" })
                    
                    llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width="GROW", height="FIT" } } }, function()
                        widgets.panel({ width = 150, backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                            widgets.label("Column 1", { style = "body" })
                            widgets.button("Action A", { id = "col1_btn" })
                        end)
                        widgets.panel({ width = 150, backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                            widgets.label("Column 2", { style = "body" })
                            widgets.button("Action B", { id = "col2_btn" })
                        end)
                        widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                            widgets.label("Flexible Column", { style = "body" })
                            widgets.label("This column grows to fill space.", { style = "caption" })
                        end)
                    end)
                end)
            end)
            
            -- Padding at bottom
            llay.Element({ layout = { sizing = { width = 1, height = 50 } } })

        end) -- End Scroll Area
    end) -- End Window

    -- Floating Window Example
    widgets.window("Floating Window", {
        size = { width = 300, height = "FIT" },
        id = "float_win",
        floating = true
    }, function()
        widgets.label("I am a floating window!", { style = "body" })
        widgets.label("Drag my title bar to move me.", { style = "caption" })
        if widgets.button("Click Me") then print("Floating button clicked") end
    end)

    raylib.BeginDrawing()
    local bg = theme.visuals.colors.bg_fill.primary
    raylib.ClearBackground({ r = bg[1], g = bg[2], b = bg[3], a = 255 })

    llui.end_frame()

    raylib.EndDrawing()
end

raylib.UnloadTexture(texture)
raylib.CloseWindow()
