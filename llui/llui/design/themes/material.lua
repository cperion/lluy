local palette = require("llui.design.palette")
local z = palette.Zinc
local p = palette.Primitives

local M = {}

local function Stroke(width, color) return { width = width, color = color } end
local function WidgetVisuals(args) return args end

-- Material Design 3 inspired colors
local Primary = {103, 80, 164, 255} -- Purple 80/40
local PrimaryContainer = {234, 221, 255, 255}
local OnPrimaryContainer = {33, 0, 93, 255}

local function create_visuals(is_dark)
    local surface = is_dark and {20, 20, 23, 255} or {255, 255, 255, 255}
    local surface_variant = is_dark and {73, 69, 79, 255} or {231, 224, 236, 255}
    local outline = is_dark and {147, 143, 153, 255} or {121, 116, 126, 255}
    
    return {
        colors = {
            bg_fill = {
                primary   = surface,
                secondary = is_dark and {30, 30, 35, 255} or {248, 245, 250, 255},
                card      = surface,
                input     = surface_variant,
                button    = surface,
                header    = surface_variant,
                track     = surface_variant,
            },
            fg_stroke = {
                border  = outline,
                divider = outline,
                icon    = is_dark and {208, 188, 255, 255} or {103, 80, 164, 255},
                text    = {
                    primary   = is_dark and {230, 225, 229, 255} or {28, 27, 31, 255},
                    secondary = is_dark and {202, 196, 208, 255} or {73, 69, 79, 255},
                    disabled  = outline,
                }
            },
            midnight = Primary,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 1 }, color = {0,0,0,40} },
            medium = { offset = { x = 0, y = 2 }, color = {0,0,0,60} },
            large  = { offset = { x = 0, y = 6 }, color = {0,0,0,80} },
        },
        corner_radius = {
            tiny   = 4,
            small  = 8,
            medium = 12,
            large  = 16,
        }
    }
end

local function create_widgets(is_dark)
    local v = create_visuals(is_dark).colors
    local txt = v.fg_stroke.text.primary
    
    -- Material buttons often use filled backgrounds for emphasis or outline for secondary
    -- We'll implement "Tonal" buttons here (secondary container)
    local btn_bg = is_dark and {50, 47, 55, 255} or {230, 230, 240, 255}
    local btn_hov = is_dark and {70, 67, 75, 255} or {210, 210, 220, 255}

    return {
        noninteractive = WidgetVisuals({
            bg_fill       = v.bg_fill.primary,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, txt),
            corner_radius = 12
        }),

        inactive = WidgetVisuals({
            bg_fill       = btn_bg,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, txt),
            corner_radius = 20, -- Pill shape
            shadow        = { offset = {x=0,y=1}, color={0,0,0,20} }
        }),

        hovered = WidgetVisuals({
            bg_fill       = btn_hov,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, txt),
            corner_radius = 20,
            shadow        = { offset = {x=0,y=2}, color={0,0,0,40} },
            expansion     = 1 -- Material feel: lift up
        }),

        active = WidgetVisuals({
            bg_fill       = Primary, -- Active turns to Primary color
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, {255,255,255,255}),
            corner_radius = 20,
            expansion     = 0
        }),
        
        open = WidgetVisuals({
            bg_fill       = PrimaryContainer,
            bg_stroke     = Stroke(1, Primary),
            fg_stroke     = Stroke(1, OnPrimaryContainer),
            corner_radius = 12
        })
    }
end

local function create_selection(is_dark)
    return {
        bg_fill = is_dark and {79, 55, 139, 255} or {234, 221, 255, 255},
        stroke  = Stroke(1, Primary)
    }
end

M.dark = { visuals = create_visuals(true), widgets = create_widgets(true), selection = create_selection(true) }
M.light = { visuals = create_visuals(false), widgets = create_widgets(false), selection = create_selection(false) }

return M
