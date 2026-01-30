local palette = require("llui.design.palette")
local z = palette.Zinc
local n = palette.Neutral
local a = palette.Accents

local M = {}

-- Factory Helpers
local function rgba(r, g, b, a) return { r, g, b, a or 255 } end
local function Stroke(width, color) return { width = width, color = color } end

local function WidgetVisuals(args, defaults)
    defaults = defaults or {}
    return {
        bg_fill       = args.bg_fill or defaults.bg_fill or palette.Primitives.Transparent,
        bg_stroke     = args.bg_stroke or defaults.bg_stroke or Stroke(0, palette.Primitives.Transparent),
        fg_stroke     = args.fg_stroke or defaults.fg_stroke or Stroke(1, n.Black),
        corner_radius = args.corner_radius or defaults.corner_radius or 6,
        expansion     = args.expansion or 0,
    }
end

local function create_visuals(is_dark)
    -- Surface Hierarchy
    local app_bg   = is_dark and z[950] or n.White
    local panel_bg = is_dark and z[900] or z[50] 
    local card_bg  = is_dark and z[800] or n.White
    local input_bg = is_dark and z[950] or n.White
    
    -- Interaction Colors
    local border_col = is_dark and z[700] or z[200]
    local hover_bg   = is_dark and z[700] or z[100]
    
    -- Text Hierarchy (High Contrast for readability)
    local text_prim = is_dark and z[50] or z[900]
    local text_sec  = is_dark and z[400] or z[500]
    local text_dis  = is_dark and z[600] or z[300]

    return {
        colors = {
            bg_fill = {
                primary   = app_bg,
                secondary = panel_bg,
                card      = card_bg,
                input     = input_bg,
                header    = panel_bg,
                button    = is_dark and z[800] or n.White,
                track     = is_dark and z[900] or z[200],
            },
            fg_stroke = {
                border  = border_col,
                divider = border_col,
                icon    = text_sec,
                text    = {
                    primary   = text_prim,
                    secondary = text_sec,
                    disabled  = text_dis,
                }
            },
            midnight = is_dark and a.Blue.Base or a.Blue.Base, -- Focus ring color
            transparent = palette.Primitives.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 1 }, color = rgba(0, 0, 0, 12) },
            medium = { offset = { x = 0, y = 4 }, color = rgba(0, 0, 0, 24) },
            large  = { offset = { x = 0, y = 10 }, color = rgba(0, 0, 0, 48) },
        },
        corner_radius = {
            tiny   = 4,
            small  = 6,
            medium = 8,
            large  = 12,
        }
    }
end

local function create_widgets(is_dark)
    local v = create_visuals(is_dark).colors
    local border_norm = v.fg_stroke.border
    local border_active = is_dark and z[500] or z[400]
    
    -- Button Logic:
    -- Dark: Dark Gray surface -> Lighter on hover
    -- Light: White surface with border -> Gray on hover (Ghost style)
    local btn_bg      = is_dark and z[800] or n.White
    local btn_bg_hov  = is_dark and z[700] or z[50]
    local btn_bg_act  = is_dark and z[600] or z[100]
    local btn_fg      = v.fg_stroke.text.primary

    return {
        -- Static elements (Panels, Labels)
        noninteractive = WidgetVisuals({
            bg_fill       = v.bg_fill.secondary,
            bg_stroke     = Stroke(1, v.fg_stroke.border),
            fg_stroke     = Stroke(1, v.fg_stroke.text.secondary),
            corner_radius = 6
        }),

        -- Idle Interactive (Buttons, Inputs)
        inactive = WidgetVisuals({
            bg_fill       = btn_bg,
            bg_stroke     = Stroke(1, border_norm),
            fg_stroke     = Stroke(1, btn_fg),
            corner_radius = 6
        }),

        -- Hover State: Subtle brightness shift, no shape change
        hovered = WidgetVisuals({
            bg_fill       = btn_bg_hov,
            bg_stroke     = Stroke(1, is_dark and z[600] or z[300]),
            fg_stroke     = Stroke(1, btn_fg),
            corner_radius = 6,
            expansion     = 0
        }),

        -- Active/Pressed: "Pushed in" feel via darker fill
        active = WidgetVisuals({
            bg_fill       = btn_bg_act,
            bg_stroke     = Stroke(1, border_active),
            fg_stroke     = Stroke(1, btn_fg),
            corner_radius = 6
        }),

        -- Open/Active Menu
        open = WidgetVisuals({
            bg_fill       = btn_bg_hov,
            bg_stroke     = Stroke(1, border_active),
            fg_stroke     = Stroke(1, btn_fg),
            corner_radius = 6
        })
    }
end

local function create_selection(is_dark)
    -- Professional Blue Selection
    return {
        bg_fill = is_dark and a.Blue.Deep or a.Blue.Pale,
        stroke  = Stroke(1, a.Blue.Base)
    }
end

M.dark = {
    visuals = create_visuals(true),
    widgets = create_widgets(true),
    selection = create_selection(true)
}

M.light = {
    visuals = create_visuals(false),
    widgets = create_widgets(false),
    selection = create_selection(false)
}

return M
