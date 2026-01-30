package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local palette = require("llui.design.palette")
local layout = require("llui.layout")
local llay = require("init")  -- Keep for ID_LOCAL only
local state = require("llui.state")

raylib.SetConfigFlags(raylib.FLAG_VSYNC_HINT)
raylib.SetConfigFlags(raylib.FLAG_MSAA_4X_HINT)
raylib.InitWindow(1600, 900, "Llui Multiwindow Widget Gallery")
raylib.SetTargetFPS(60)

-- Enable smooth line rendering for sharper 1px borders
if rl.rlEnableSmoothLines then
    rl.rlEnableSmoothLines()
end

llui.init(1600, 900, 1024 * 1024 * 32, "fonts/Inter-Variable.ttf")

-- Load a test texture
local image_data = raylib.GenImageChecked(256, 256, 32, 32, {200,200,200,255}, {100,100,100,255})
local texture = raylib.LoadTextureFromImage(image_data)
raylib.UnloadImage(image_data)

-- Window Manager State
local WINDOW_IDS = {
    "widget_gallery",
    "typography",
    "controls",
    "sliders",
    "visuals",
    "layout",
    "about"
}

local WINDOW_NAMES = {
    ["widget_gallery"] = "Widget Gallery",
    ["typography"] = "Typography",
    ["controls"] = "Controls",
    ["sliders"] = "Sliders & Values",
    ["visuals"] = "Visuals & Media",
    ["layout"] = "Layout Demo",
    ["about"] = "About Llui"
}

-- Demo State
local demo_state = {
    -- Widget Gallery State
    enabled = true,
    visible = true,
    boolean = false,
    radio_choice = 1,
    scalar = 42.0,
    string = "",
    color = {128, 180, 255, 255},
    animate_progress = false,
    combo_value = "Option A",
    
    -- Controls State
    toggle1 = false,
    toggle2 = true,
    checkbox1 = false,
    checkbox2 = true,
    sel1 = false,
    sel2 = true,
    
    -- Sliders State
    slider_float = 0.5,
    slider_int = 50,
    volume = 75,
    drag_val = 42.0,
    progress = 0.3,
    
    -- Visuals State
    text_input = "Editable Text",
    
    -- Theme
    theme_mode = "dark",
    active_theme = "egui"
}

local combo_opts = { "Option A", "Option B", "Option C", "Option D" }

-- Window Management Functions
local function set_window_open(id, is_open)
    state.set_persistent(id .. "_open", is_open)
end

local function get_window_open(id)
    return state.persistent(id .. "_open", true)
end

local function toggle_window(id)
    local is_open = get_window_open(id)
    set_window_open(id, not is_open)
    return not is_open
end

local function open_all_windows()
    for _, id in ipairs(WINDOW_IDS) do
        set_window_open(id, true)
    end
end

local function close_all_windows()
    for _, id in ipairs(WINDOW_IDS) do
        set_window_open(id, false)
    end
end

local function reset_window_positions()
    state.set_persistent("widget_gallery_pos", { x = 320, y = 60 })
    state.set_persistent("typography_pos", { x = 650, y = 60 })
    state.set_persistent("controls_pos", { x = 980, y = 60 })
    state.set_persistent("sliders_pos", { x = 320, y = 400 })
    state.set_persistent("visuals_pos", { x = 650, y = 400 })
    state.set_persistent("layout_pos", { x = 980, y = 400 })
    state.set_persistent("about_pos", { x = 550, y = 250 })
end

-- Initialize window positions
reset_window_positions()

-- Demo Window Contents
local function widget_gallery_content()
    widgets.panel({ width = "GROW" }, function()
        -- Enabled/Visible/Opacity Controls
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 15, sizing = { width = "FIT", height = "FIT" } } }, function()
            demo_state.visible = widgets.checkbox("Visible", demo_state.visible, { id = "wg_visible" })
            if demo_state.visible then
                demo_state.enabled = widgets.checkbox("Enabled", demo_state.enabled, { id = "wg_enabled" })
            end
        end)
        
        widgets.separator({ spacing = 10 })
        
        -- Label
        widgets.label("Label", { style = "heading_3" })
        widgets.label("Welcome to the widget gallery!", { style = "body" })
        
        -- TextEdit
        widgets.label("TextEdit", { style = "heading_3" })
        demo_state.string = widgets.text_edit(demo_state.string, { width = 250, hint = "Write something here...", id = "wg_text" })
        
        -- Button
        widgets.label("Button", { style = "heading_3" })
        if widgets.button("Click me!", { id = "wg_btn" }) then
            demo_state.boolean = not demo_state.boolean
        end
        
        -- Checkbox
        widgets.label("Checkbox", { style = "heading_3" })
        demo_state.boolean = widgets.checkbox("Checkbox", demo_state.boolean, { id = "wg_checkbox" })
        
        -- Radio Buttons
        widgets.label("Radio Buttons", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width = "FIT", height = "FIT" } } }, function()
            if widgets.radio_button("First", demo_state.radio_choice == 1, { id = "wg_rad1" }) then demo_state.radio_choice = 1 end
            if widgets.radio_button("Second", demo_state.radio_choice == 2, { id = "wg_rad2" }) then demo_state.radio_choice = 2 end
            if widgets.radio_button("Third", demo_state.radio_choice == 3, { id = "wg_rad3" }) then demo_state.radio_choice = 3 end
        end)
        
        -- Selectables
        widgets.label("Selectables", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 5, sizing = { width = "FIT", height = "FIT" } } }, function()
            if widgets.selectable("Item 1", demo_state.sel1, { id = "wg_sel1" }) then demo_state.sel1 = not demo_state.sel1 end
            if widgets.selectable("Item 2", demo_state.sel2, { id = "wg_sel2" }) then demo_state.sel2 = not demo_state.sel2 end
        end)
        
        -- Combo Box
        widgets.label("Combo Box", { style = "heading_3" })
        demo_state.combo_value = widgets.combo_box("Take your pick:", demo_state.combo_value, combo_opts, { id = "wg_combo" })
        
        -- Slider
        widgets.label("Slider", { style = "heading_3" })
        demo_state.scalar = widgets.slider(demo_state.scalar, 0, 100, 200, { id = "wg_slider" })
        
        -- Drag Value
        widgets.label("DragValue", { style = "heading_3" })
        demo_state.scalar = widgets.drag_value(demo_state.scalar, 0.5, 0, 100, { id = "wg_drag" })
        
        -- Progress Bar
        widgets.label("ProgressBar", { style = "heading_3" })
        local progress = demo_state.scalar / 100
        widgets.progress_bar(progress, { width = "GROW", height = 8, id = "wg_progress" })
        
        -- Color Picker
        widgets.label("Color Picker", { style = "heading_3" })
        demo_state.color = widgets.color_picker(demo_state.color, { id = "wg_color", size = 64 })
        
        -- Collapsing Header
        widgets.separator({ spacing = 10 })
        widgets.collapsing_header("Click to expand!", { default_open = false }, function()
            widgets.label("This content is hidden by default.", { style = "caption" })
            widgets.label("It reveals when you click the header.", { style = "caption" })
        end)
    end)
end

local function typography_content()
    widgets.scroll_area({ width = "GROW", height = 300 }, function()
        widgets.label("Heading 1 - The quick brown fox", { style = "heading_1" })
        widgets.label("Heading 2 - The quick brown fox", { style = "heading_2" })
        widgets.label("Heading 3 - The quick brown fox", { style = "heading_3" })
        widgets.label("Body - The quick brown fox jumps over the lazy dog. This is the standard body text used throughout the interface.", { style = "body" })
        widgets.label("Caption - Small details and fine print appear in this style.", { style = "caption" })
        widgets.label("Monospace - local x = 42; return x * 2;", { style = "monospace" })
        
        widgets.separator({ spacing = 15 })
        
        widgets.label("Color Variations:", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM, childGap = 5, sizing = { width = "FIT", height = "FIT" } } }, function()
            widgets.label("Primary text color (default)", { style = "body", color = theme.visuals.colors.fg_stroke.text.primary })
            widgets.label("Secondary text color (muted)", { style = "body", color = theme.visuals.colors.fg_stroke.text.secondary })
            widgets.label("Disabled text color", { style = "body", color = theme.visuals.colors.fg_stroke.text.disabled })
            widgets.label("Accent Blue", { style = "body", color = palette.Accents.Blue.Base })
            widgets.label("Accent Green", { style = "body", color = palette.Accents.Green.Base })
            widgets.label("Accent Red", { style = "body", color = palette.Accents.Red.Base })
            widgets.label("Accent Orange", { style = "body", color = palette.Accents.Orange.Base })
        end)
    end)
end

local function controls_content()
    widgets.panel({ width = "GROW" }, function()
        -- Buttons Section
        widgets.label("Buttons", { style = "heading_2" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width = "FIT", height = "FIT" } } }, function()
            local clicked, btn_id = widgets.button("Regular", { id = "ctrl_btn1" })
            if clicked then print("Regular clicked") end
            widgets.tooltip("This is a standard button", btn_id)

            local _, btn2_id = widgets.button("Disabled", { id = "ctrl_btn2", enabled = false })

            local clicked3, btn3_id = widgets.button("With Action", { id = "ctrl_btn3" })
            if clicked3 then
                demo_state.boolean = not demo_state.boolean
            end
        end)
        
        widgets.separator({ spacing = 15 })
        
        -- Toggles Section
        widgets.label("Toggles", { style = "heading_2" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM, childGap = 8, sizing = { width = "FIT", height = "FIT" } } }, function()
            demo_state.toggle1 = widgets.toggle("Toggle 1", demo_state.toggle1, { id = "ctrl_tgl1" })
            demo_state.toggle2 = widgets.toggle("Toggle 2", demo_state.toggle2, { id = "ctrl_tgl2" })
        end)
        
        widgets.separator({ spacing = 15 })
        
        -- Checkboxes Section
        widgets.label("Checkboxes", { style = "heading_2" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM, childGap = 8, sizing = { width = "FIT", height = "FIT" } } }, function()
            demo_state.checkbox1 = widgets.checkbox("Unchecked checkbox", demo_state.checkbox1, { id = "ctrl_chk1" })
            demo_state.checkbox2 = widgets.checkbox("Checked checkbox", demo_state.checkbox2, { id = "ctrl_chk2" })
            widgets.checkbox("Disabled checked", true, { id = "ctrl_chk3", enabled = false })
            widgets.checkbox("Disabled unchecked", false, { id = "ctrl_chk4", enabled = false })
        end)
        
        widgets.separator({ spacing = 15 })
        
        -- Radio Section
        widgets.label("Radio Buttons", { style = "heading_2" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM, childGap = 5, sizing = { width = "FIT", height = "FIT" } } }, function()
            if widgets.radio_button("Option One", demo_state.radio_choice == 1, { id = "ctrl_rad1" }) then demo_state.radio_choice = 1 end
            if widgets.radio_button("Option Two", demo_state.radio_choice == 2, { id = "ctrl_rad2" }) then demo_state.radio_choice = 2 end
            if widgets.radio_button("Option Three", demo_state.radio_choice == 3, { id = "ctrl_rad3" }) then demo_state.radio_choice = 3 end
        end)
    end)
end

local function sliders_content()
    widgets.panel({ width = "GROW" }, function()
        -- Float Slider
        widgets.label("Float Slider (0.0 - 1.0)", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width = "FIT", height = "FIT" }, childAlignment = { y = layout.AlignY.CENTER } } }, function()
            demo_state.slider_float = widgets.slider(demo_state.slider_float, 0, 1, 200, { id = "sl_float" })
            widgets.label(string.format("%.3f", demo_state.slider_float), { style = "monospace" })
        end)
        
        -- Integer Slider
        widgets.label("Integer Slider (0 - 100)", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width = "FIT", height = "FIT" }, childAlignment = { y = layout.AlignY.CENTER } } }, function()
            demo_state.slider_int = widgets.slider(demo_state.slider_int, 0, 100, 200, { id = "sl_int" })
            widgets.label(string.format("%d", math.floor(demo_state.slider_int)), { style = "monospace" })
        end)
        
        -- Drag Value
        widgets.label("Drag Value (Click & Drag)", { style = "heading_3" })
        demo_state.drag_val = widgets.drag_value(demo_state.drag_val, 0.5, 0, 100, { id = "sl_drag" })
        
        widgets.separator({ spacing = 15 })
        
        -- Progress Bars
        widgets.label("Progress Bars", { style = "heading_2" })
        widgets.progress_bar(demo_state.slider_float, { width = "GROW", height = 8, id = "sl_pb1" })
        widgets.progress_bar(demo_state.slider_int / 100, { width = "GROW", height = 12, id = "sl_pb2" })
        widgets.progress_bar(0.75, { width = "GROW", height = 16, id = "sl_pb3" })
    end)
end

local function visuals_content()
    widgets.panel({ width = "GROW" }, function()
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 20, sizing = { width = "FIT", height = "FIT" } } }, function()
            -- Color Picker
            widgets.panel({ width = 150 }, function()
                widgets.label("Color Picker", { style = "heading_3" })
                demo_state.color = widgets.color_picker(demo_state.color, { id = "vis_color", size = 80 })
                
                widgets.separator({ spacing = 10 })
                
                -- Show current color as text
                widgets.label(string.format("R: %d", demo_state.color[1]), { style = "monospace", color = {255, 100, 100, 255} })
                widgets.label(string.format("G: %d", demo_state.color[2]), { style = "monospace", color = {100, 255, 100, 255} })
                widgets.label(string.format("B: %d", demo_state.color[3]), { style = "monospace", color = {100, 100, 255, 255} })
            end)
            
            -- Image
            widgets.panel({ width = "FIT" }, function()
                widgets.label("Image / Texture", { style = "heading_3" })
                widgets.image(texture, 128, 128, { id = "vis_img" })
            end)
        end)
        
        widgets.separator({ spacing = 15 })
        
        -- Text Input
        widgets.label("Text Input", { style = "heading_2" })
        demo_state.text_input = widgets.text_edit(demo_state.text_input, { width = "GROW", hint = "Type something here...", id = "vis_txt" })
    end)
end

local function layout_content()
    widgets.panel({ width = "GROW" }, function()
        widgets.label("Layout Nesting Demo", { style = "heading_2" })
        
        -- Main container with secondary background
        widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
            widgets.label("Outer Container", { style = "heading_3" })
            
            -- Horizontal layout with 3 columns
            layout.element({
                layout = {
                    layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT,
                    childGap = 10,
                    sizing = { width = "GROW", height = "FIT" }
                }
            }, function()
                -- Column 1 - Fixed width
                widgets.panel({ width = 120, backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                    widgets.label("Fixed (120px)", { style = "body" })
                    widgets.label("This column has a fixed width.", { style = "caption" })
                    if widgets.button("Btn A", { id = "lay_btn1" }) then end
                end)
                
                -- Column 2 - Fixed width
                widgets.panel({ width = 120, backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                    widgets.label("Fixed (120px)", { style = "body" })
                    widgets.label("Another fixed column.", { style = "caption" })
                    if widgets.button("Btn B", { id = "lay_btn2" }) then end
                end)
                
                -- Column 3 - Grows to fill
                widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.primary }, function()
                    widgets.label("Flexible (GROW)", { style = "body" })
                    widgets.label("This column grows to fill remaining space.", { style = "caption" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 5, sizing = { width = "FIT", height = "FIT" } } }, function()
                        if widgets.button("C", { id = "lay_btn3" }) then end
                        if widgets.button("D", { id = "lay_btn4" }) then end
                    end)
                end)
            end)
        end)
        
        widgets.separator({ spacing = 15 })
        
        -- Vertical layout example
        widgets.label("Vertical Stack", { style = "heading_3" })
        layout.element({
            layout = {
                layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM,
                childGap = 5,
                sizing = { width = "GROW", height = "FIT" }
            }
        }, function()
            widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
                widgets.label("Item 1", { style = "body" })
            end)
            widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
                widgets.label("Item 2", { style = "body" })
            end)
            widgets.panel({ width = "GROW", backgroundColor = theme.visuals.colors.bg_fill.secondary }, function()
                widgets.label("Item 3", { style = "body" })
            end)
        end)
    end)
end

local function about_content()
    widgets.panel({ width = "GROW" }, function()
        widgets.label("Llui", { style = "heading_1" })
        widgets.label("Lua Layout UI Framework", { style = "heading_2", color = palette.Accents.Blue.Base })
        
        widgets.separator({ spacing = 15 })
        
        widgets.label("About", { style = "heading_3" })
        widgets.label("Llui is a high-level UI framework built on the Llay layout engine for LuaJIT. It provides ergonomic, immediate-mode UI widgets following the 'Lua-as-C' discipline for performance while maintaining declarative APIs for ergonomics.", { style = "body" })
        
        widgets.separator({ spacing = 10 })
        
        widgets.label("Features", { style = "heading_3" })
        layout.element({ layout = { layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM, childGap = 3, sizing = { width = "FIT", height = "FIT" } } }, function()
            widgets.label("• Immediate mode UI widgets", { style = "body" })
            widgets.label("• Multiple themes (egui, modern, mono, material, terminal)", { style = "body" })
            widgets.label("• Data-oriented layout engine", { style = "body" })
            widgets.label("• Raylib rendering backend", { style = "body" })
            widgets.label("• Drag and drop floating windows", { style = "body" })
        end)
        
        widgets.separator({ spacing = 10 })
        
        widgets.label("This Demo", { style = "heading_3" })
        widgets.label("Use the sidebar on the left to toggle windows. Each window can be dragged by its title bar, collapsed with the ▴/▾ button, and closed with the X button. Try organizing the windows however you like!", { style = "body" })
    end)
end

-- Main Loop
while not raylib.WindowShouldClose() do
    -- Animate progress bar
    if demo_state.animate_progress then
        demo_state.progress = (math.sin(raylib.GetTime() * 2) + 1) * 0.5
    end

    llui.begin_frame()

    -- Root container that fills the screen
    layout.element({
        id = llay.ID("root"),
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 0
        }
    }, function()
        -- SIDEBAR PANEL
        layout.element({
            id = llay.ID("sidebar"),
            backgroundColor = theme.visuals.colors.bg_fill.secondary,
            layout = {
                sizing = { width = 280, height = "GROW" },
                padding = { 15, 15, 15, 15 },
                childGap = 12,
                layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM
            }
        }, function()
            -- Header
            widgets.label("✦ Llui Gallery", { style = "heading_1" })
            widgets.label("Multiwindow Widget Demo", { style = "caption", color = theme.visuals.colors.fg_stroke.text.secondary })
            
            widgets.separator({ spacing = 10 })
            
            -- Theme Selector
            widgets.label("Theme", { style = "heading_3" })
            
            -- Light/Dark toggle
            layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 5, sizing = { width = "FIT", height = "FIT" } } }, function()
                if widgets.radio_button("Dark", demo_state.theme_mode == "dark", { id = "sb_dark" }) then
                    demo_state.theme_mode = "dark"
                    theme.set_theme(demo_state.active_theme, demo_state.theme_mode)
                end
                if widgets.radio_button("Light", demo_state.theme_mode == "light", { id = "sb_light" }) then
                    demo_state.theme_mode = "light"
                    theme.set_theme(demo_state.active_theme, demo_state.theme_mode)
                end
            end)
            
            widgets.separator({ spacing = 8 })
            
            -- Theme style selector
            local themes_list = { "egui", "modern", "mono", "material", "terminal", "ableton" }
            for _, tname in ipairs(themes_list) do
                local display_name = tname:sub(1,1):upper() .. tname:sub(2)
                if widgets.selectable(display_name, demo_state.active_theme == tname, { id = "sb_theme_" .. tname }) then
                    demo_state.active_theme = tname
                    theme.set_theme(tname, demo_state.theme_mode)
                end
            end
            
            widgets.separator({ spacing = 10 })
            
            -- Window Toggles
            widgets.label("Windows", { style = "heading_3" })
            
            for _, id in ipairs(WINDOW_IDS) do
                local is_open = get_window_open(id)
                local new_open = widgets.checkbox(WINDOW_NAMES[id], is_open, { id = "sb_" .. id })
                if new_open ~= is_open then
                    set_window_open(id, new_open)
                end
            end
            
            widgets.separator({ spacing = 15 })
            
            -- Window Management Buttons
            widgets.label("Window Management", { style = "heading_3" })
            
            if widgets.button("Open All", { id = "sb_openall" }) then
                open_all_windows()
            end
            
            if widgets.button("Close All", { id = "sb_closeall" }) then
                close_all_windows()
            end
            
            if widgets.button("Reset Positions", { id = "sb_reset" }) then
                reset_window_positions()
            end
            
            -- Spacer to push content up
            layout.element({ layout = { sizing = { width = 1, height = "GROW" } } }, function() end)
            
            -- Footer
            widgets.separator({ spacing = 10 })
            widgets.label("Llui Framework v0.1", { style = "caption", color = theme.visuals.colors.fg_stroke.text.disabled })
            widgets.label("Built with Llay + Raylib", { style = "caption", color = theme.visuals.colors.fg_stroke.text.disabled })
        end)
        
        -- MAIN CONTENT AREA (for floating windows)
        layout.element({
            id = llay.ID("main_area"),
            layout = {
                sizing = { width = "GROW", height = "GROW" }
            }
        }, function()
            -- Floating Windows (all draggable and closable)
            if get_window_open("widget_gallery") then
                widgets.window(WINDOW_NAMES["widget_gallery"], {
                    id = "widget_gallery",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 320, height = "FIT" },
                    default_pos = { x = 320, y = 60 },
                    z_index = 100
                }, widget_gallery_content)
            end
            
            if get_window_open("typography") then
                widgets.window(WINDOW_NAMES["typography"], {
                    id = "typography",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 300, height = "FIT" },
                    default_pos = { x = 660, y = 60 },
                    z_index = 101
                }, typography_content)
            end
            
            if get_window_open("controls") then
                widgets.window(WINDOW_NAMES["controls"], {
                    id = "controls",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 300, height = "FIT" },
                    default_pos = { x = 980, y = 60 },
                    z_index = 102
                }, controls_content)
            end
            
            if get_window_open("sliders") then
                widgets.window(WINDOW_NAMES["sliders"], {
                    id = "sliders",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 300, height = "FIT" },
                    default_pos = { x = 320, y = 420 },
                    z_index = 103
                }, sliders_content)
            end
            
            if get_window_open("visuals") then
                widgets.window(WINDOW_NAMES["visuals"], {
                    id = "visuals",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 320, height = "FIT" },
                    default_pos = { x = 640, y = 420 },
                    z_index = 104
                }, visuals_content)
            end
            
            if get_window_open("layout") then
                widgets.window(WINDOW_NAMES["layout"], {
                    id = "layout",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 350, height = "FIT" },
                    default_pos = { x = 980, y = 420 },
                    z_index = 105
                }, layout_content)
            end
            
            if get_window_open("about") then
                widgets.window(WINDOW_NAMES["about"], {
                    id = "about",
                    floating = true,
                    closable = true,
                    collapsible = true,
                    size = { width = 350, height = "FIT" },
                    default_pos = { x = 600, y = 300 },
                    z_index = 200
                }, about_content)
            end
        end)
    end)

    raylib.BeginDrawing()
    local bg = theme.visuals.colors.bg_fill.primary
    raylib.ClearBackground({ r = bg[1], g = bg[2], b = bg[3], a = 255 })

    llui.end_frame()

    raylib.EndDrawing()
end

raylib.UnloadTexture(texture)
raylib.CloseWindow()
