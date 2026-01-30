local palette = require("llui.design.palette")
local p = palette.Primitives

local M = {}

-- 1. UTILS (Exported for use by other modules)
M.utils = {}

function M.utils.rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

function M.utils.Stroke(width, color)
    return { width = width, color = color }
end

-- 2. GENERIC TOKENS (Shared across themes for now)
-- 4px BASE GRID SPACING SYSTEM
-- All spacing values are multiples of 4 for consistency
M.spacing = {
    -- Base grid values (multiples of 4)
    _0 = 0,
    _1 = 4,
    _2 = 8,
    _3 = 12,
    _4 = 16,
    _5 = 20,
    _6 = 24,
    _7 = 32,
    _8 = 40,
    _9 = 48,
    _10 = 64,
    
    -- Semantic spacing tokens (egui-inspired: tight horizontal, minimal vertical)
    gap = {
        none = 0,
        xs   = 4,
        sm   = 8,   -- Horizontal gap between widgets
        md   = 12,
        lg   = 16,
        xl   = 24,
        xxl  = 32,
    },
    
    -- Vertical spacing (smaller than horizontal for compact layout)
    v_gap = {
        none = 0,
        xs   = 2,
        sm   = 4,   -- Vertical gap between widgets
        md   = 8,
        lg   = 12,
        xl   = 16,
    },
    
    -- Padding tokens (internal spacing)
    padding = {
        none = 0,
        xs   = 4,
        sm   = 8,
        md   = 12,
        lg   = 16,
        xl   = 20,
        xxl  = 24,
    },
    
    -- Component sizing (following egui model - natural text-based sizing)
    component = {
        xs  = 14,  -- Tiny icons, checkboxes
        sm  = 18,  -- Small buttons, icons
        md  = 24,  -- Standard buttons, inputs (text height based)
        lg  = 32,  -- Large controls
        xl  = 40,  -- Touch targets
    },
    
    -- Interactive element constraints (tight egui-style)
    interact = {
        min_width  = 40,
        min_height = 18,
        touch_size = 40,
    },
    
    -- Widget-specific defaults (egui-style: minimal padding)
    button = {
        padding_x = 4,
        padding_y = 2,
        min_width = 40,
        min_height = 18,
    },
    
    input = {
        padding_x = 4,
        padding_y = 2,
        min_width = 100,
        min_height = 18,
    },
    
    -- Layout spacing (egui: 8x3 ratio -> 8x4 on 4px grid)
    item = 8,
    indent = 18,
    window_margin = 6,
    panel_padding = 12,
    
    -- Scrollbar
    scrollbar = {
        width      = 8,
        thumb_min  = 32,
        margin     = 4,
    },
    
    -- Icon sizing (checkbox/radio = same height as buttons for consistency)
    icon = {
        xs = 12,
        sm = 18,  -- Checkbox/radio outer size = button height
        md = 20,
        lg = 24,
    },
    
    -- Inner icon sizing (checkmark, radio dot - proportional to outer)
    icon_inner = {
        xs = 8,
        sm = 10,  -- ~55% of outer 18px
        md = 12,
        lg = 16,
    },
    
    -- Fixed widget dimensions (all interactive elements = button height)
    slider = {
        width  = 120,
        height = 18,  -- Match button height
        rail_height = 4,
    },
    
    toggle = {
        width  = 36,
        height = 18,  -- Match button height
    },
    
    combo = {
        width = 140,
    },
    
    drag_value = {
        width  = 72,
        height = 18,  -- Match button height
    },
    
    color_picker = {
        size = 120,
    },
    
    progress_bar = {
        height = 8,
    },
    
    separator = {
        height = 1,
        spacing = 16,
    },
    
    text_edit = {
        width = 200,
    },
}

M.text_styles = {
    heading_1 = { size = 28, weight = "BOLD" },
    heading_2 = { size = 22, weight = "BOLD" },
    heading_3 = { size = 18, weight = "BOLD" },
    body      = { size = 13, weight = "NORMAL" },
    caption   = { size = 11, weight = "NORMAL" },
    button    = { size = 13, weight = "NORMAL" },
    monospace = { size = 13, weight = "NORMAL" },
}

-- 3. THEME REGISTRY
M.themes = {}

function M.register(name, theme_module)
    M.themes[name] = theme_module
end

-- Load default themes
local egui_theme = require("llui.design.themes.egui")
local modern_theme = require("llui.design.themes.modern")
local mono_theme = require("llui.design.themes.mono")
local material_theme = require("llui.design.themes.material")
local terminal_theme = require("llui.design.themes.terminal")
local ableton_theme = require("llui.design.themes.ableton")

M.register("egui", egui_theme)
M.register("modern", modern_theme)
M.register("mono", mono_theme)
M.register("material", material_theme)
M.register("terminal", terminal_theme)
M.register("ableton", ableton_theme)

-- Active state
M.active_theme_name = "egui"
M.active_variant = "dark"
M.active = egui_theme.dark

-- 4. PROXIES (Dynamic access to active theme)
-- Keep these for backward compatibility with existing code
M.visuals = setmetatable({}, {
    __index = function(_, k) return M.active.visuals[k] end
})

M.widgets = setmetatable({}, {
    __index = function(_, k) return M.active.widgets[k] end
})

M.selection = setmetatable({}, {
    __index = function(_, k) return M.active.selection[k] end
})

-- 5. API
function M.set_theme(name, variant)
    -- Handle overload: set_theme("light") -> set_theme(current, "light")
    if (name == "light" or name == "dark") and variant == nil then
        variant = name
        name = M.active_theme_name
    end

    variant = variant or "dark"
    local t = M.themes[name]
    
    if t then
        M.active_theme_name = name
        M.active_variant = variant
        M.active = t[variant] or t.dark
    else
        print("Warning: Theme '" .. tostring(name) .. "' not found.")
    end
end

-- 6. INTERACTION LOGIC (REFACTORED)

-- Internal helper to resolve base visuals from state string
local function resolve_base_visuals(state)
    local w = M.active.widgets
    if state == "noninteractive" or state == "disabled" then
        return w.noninteractive
    elseif state == "open" then
        return w.open
    elseif state == "active" then
        return w.active
    elseif state == "hovered" or state == "hot" then
        return w.hovered
    else
        return w.inactive
    end
end

-- Convert internal widget visuals to flat style object
local function flatten_visuals(visuals)
    return {
        bg_color      = visuals.bg_fill,
        border_color  = visuals.bg_stroke.color,
        border_width  = visuals.bg_stroke.width,
        text_color    = visuals.fg_stroke.color,
        corner_radius = visuals.corner_radius,
        shadow        = visuals.shadow,
        expansion     = visuals.expansion or 0
    }
end

-- NEW API: Returns a flat, fully resolved style object
-- input_state: result from kernel.button/drag OR just a string state ("active", "hovered", etc.)
-- options: { selected=bool, enabled=bool, focused=bool }
function M.interact(input_state, options)
    options = options or {}
    local enabled = (options.enabled ~= false)
    local selected = options.selected or false
    local focused = options.focused or false

    -- Determine logical state string
    local state = "inactive"
    if not enabled then
        state = "disabled"
    elseif type(input_state) == "string" then
        state = input_state
    elseif input_state then
        if input_state.held or input_state.dragging then
            state = "active"
        elseif input_state.hovered then
            state = "hovered"
        end
    end

    -- 1. Get Base Visuals from Theme
    local v = resolve_base_visuals(state)
    
    -- 2. Flatten to simple style object
    local result = flatten_visuals(v)
    
    -- 3. Apply Selection Overrides
    if selected then
        local sel = M.active.selection
        result.bg_color = sel.bg_fill
        -- Use selection stroke for border when selected
        result.border_color = sel.stroke.color
        -- Only force border width if theme already uses borders (preserve clean themes)
        if result.border_width > 0 then
            result.border_width = math.max(1, result.border_width)
        end
        -- Keep text visible - could be customized per theme
        if M.active_theme_name == "egui" then
            -- Egui uses white text on selection background
            -- This is a theme-specific override
        end
    end

    -- 4. Apply Focus Overrides
    -- Only show focus border if the theme already uses borders (respect egui's clean look)
    if focused then
        local sel = M.active.selection
        result.border_color = sel.stroke.color
        -- Force a border on focus for accessibility, even if widget is usually borderless
        if result.border_width == 0 then
            result.border_width = 1 
        end
    end

    return result
end

return M
