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

M.register("egui", egui_theme)
M.register("modern", modern_theme)
M.register("mono", mono_theme)
M.register("material", material_theme)
M.register("terminal", terminal_theme)

-- Active state
M.active_theme_name = "egui"
M.active_variant = "dark"
M.active = egui_theme.dark

-- 4. PROXIES (Dynamic access to active theme)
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

-- 6. INTERACTION LOGIC

-- New API: Get visuals directly from state string
function M.visuals_for_state(state, selected)
    local w = M.widgets
    local visuals

    if state == "noninteractive" or state == "disabled" then
        visuals = w.noninteractive
    elseif state == "open" then
        visuals = w.open
    elseif state == "active" then
        visuals = w.active
    elseif state == "hovered" or state == "hot" then
        visuals = w.hovered
    else
        visuals = w.inactive
    end

    local final_visuals = {
        bg_fill       = visuals.bg_fill,
        weak_bg_fill  = visuals.weak_bg_fill,
        bg_stroke     = visuals.bg_stroke,
        fg_stroke     = visuals.fg_stroke,
        corner_radius = visuals.corner_radius,
        expansion     = visuals.expansion,
        shadow        = visuals.shadow
    }

    if selected then
        final_visuals.bg_fill = M.selection.bg_fill
        final_visuals.weak_bg_fill = M.selection.bg_fill
        final_visuals.bg_stroke = M.utils.Stroke(0, p.Transparent)
        final_visuals.fg_stroke = M.selection.stroke
    end

    return final_visuals
end

-- Standard API: Get visuals from kernel primitive state
-- input_state: result from kernel.button() or kernel.drag()
--   - .hovered (boolean)
--   - .held or .dragging (boolean) - treated as "active"
-- is_selected: boolean (optional) - for selected/checked state
-- is_enabled: boolean (optional, defaults to true)
function M.interact(input_state, is_selected, is_enabled)
    if is_enabled == false then
        return M.visuals_for_state("noninteractive", is_selected)
    end

    local state = "inactive"
    if input_state.held or input_state.dragging then
        state = "active"
    elseif input_state.hovered then
        state = "hovered"
    end

    return M.visuals_for_state(state, is_selected)
end

return M
