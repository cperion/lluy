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
M.spacing = {
    interact_size = {
        minimum     = { x = 40, y = 18 },
        recommended = { x = 40, y = 24 },
        accessible  = { x = 48, y = 48 },
    },
    button_padding = {
        small  = { horizontal = 4, vertical = 1 },
        medium = { horizontal = 6, vertical = 2 },
        large  = { horizontal = 12, vertical = 6 },
    },
    item_spacing = {
        none    = 0,
        tiny    = 2,
        small   = 4,
        medium  = 8,
        large   = 12,
        xlarge  = 16,
        xxlarge = 24,
    },
    scroll = {
        bar_width     = { thin = 6, medium = 10, thick = 12 },
        bar_margin    = 4,
        touch_margin  = 30,
        content_inset = 0,
    },
    icon_width = 14,
    icon_spacing = 4,
    slider_width = 100,
    slider_rail_height = 8,
    combo_width = 100,
    text_edit_width = 280,
    window_margin = 6,
    menu_margin = 6,
    indent = 18,
    item = 8, 
}

M.text_styles = {
    heading_1 = { size = 30, weight = "BOLD" },
    heading_2 = { size = 24, weight = "BOLD" },
    heading_3 = { size = 18, weight = "BOLD" },
    body      = { size = 13, weight = "NORMAL" },
    caption   = { size = 12, weight = "NORMAL" },
    button    = { size = 13, weight = "NORMAL" },
    monospace = { size = 13, weight = "NORMAL" },
    -- Legacy
    Small     = { size = 9, spacing = 0 },
    Body      = { size = 13, spacing = 0 },
    Button    = { size = 13, spacing = 0 },
    Heading   = { size = 18, spacing = 0 },
    Monospace = { size = 13, spacing = 0 },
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
    if focused and result.border_width > 0 then
        local sel = M.active.selection
        result.border_color = sel.stroke.color
    end

    return result
end

return M
