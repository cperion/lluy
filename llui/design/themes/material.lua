local palette = require("llui.design.palette")
local p = palette.Primitives

local M = {}

-- Helper functions
local function rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

local function Stroke(width, color)
    return { width = width, color = color }
end

local function WidgetVisuals(args, defaults)
    defaults = defaults or {}
    return {
        bg_fill       = args.bg_fill or defaults.bg_fill or p.Transparent,
        weak_bg_fill  = args.weak_bg_fill or defaults.weak_bg_fill or p.Transparent,
        bg_stroke     = args.bg_stroke or defaults.bg_stroke or Stroke(0, p.Transparent),
        fg_stroke     = args.fg_stroke or defaults.fg_stroke or Stroke(1, {0,0,0,255}),
        corner_radius = args.corner_radius or defaults.corner_radius or 4,
        expansion     = args.expansion or defaults.expansion or 0,
        shadow        = args.shadow or defaults.shadow,
    }
end

local function create_visuals(is_dark)
    local bg_prim, bg_sec, bg_input, bg_button
    local border, text_prim, text_sec, text_dis
    local accent = {103, 58, 183, 255} -- Deep Purple

    if is_dark then
        bg_prim   = {18, 18, 18, 255}
        bg_sec    = {30, 30, 30, 255}
        bg_input  = {45, 45, 45, 255}
        bg_button = {55, 55, 55, 255}
        
        border    = {60, 60, 60, 255}
        text_prim = {255, 255, 255, 255}
        text_sec  = {170, 170, 170, 255}
        text_dis  = {100, 100, 100, 255}
        accent    = {187, 134, 252, 255} -- Light Purple
    else
        bg_prim   = {250, 250, 250, 255}
        bg_sec    = {255, 255, 255, 255}
        bg_input  = {240, 240, 240, 255}
        bg_button = {230, 230, 230, 255}
        
        border    = {220, 220, 220, 255}
        text_prim = {33, 33, 33, 255}
        text_sec  = {117, 117, 117, 255}
        text_dis  = {189, 189, 189, 255}
        accent    = {103, 58, 183, 255} -- Deep Purple
    end

    return {
        colors = {
            bg_fill = {
                primary   = bg_prim,
                secondary = bg_sec,
                button    = bg_button,
                card      = bg_sec,
                input     = bg_input,
                header    = accent,
                track     = is_dark and {60,60,60,255} or {200,200,200,255},
            },
            fg_stroke = {
                border  = border,
                divider = border,
                icon    = text_sec,
                text    = {
                    primary   = text_prim,
                    secondary = text_sec,
                    disabled  = text_dis,
                }
            },
            accent = {
                blue   = accent,
                green  = {76, 175, 80, 255},
                red    = {244, 67, 54, 255},
                orange = {255, 152, 0, 255},
            },
            midnight = accent,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 1 }, color = rgba(0, 0, 0, 50) },
            medium = { offset = { x = 0, y = 4 }, color = rgba(0, 0, 0, 80) },
            large  = { offset = { x = 0, y = 8 }, color = rgba(0, 0, 0, 100) },
        },
        corner_radius = {
            none   = 0,
            tiny   = 4,
            small  = 8,
            medium = 12,
            large  = 16,
            xlarge = 24,
            full   = 9999
        },
        strokes = {
            width = {
                none     = 0,
                hairline = 1,
                thin     = 1,
                medium   = 1,
                thick    = 2,
                heavy    = 2
            }
        }
    }
end

local function create_widgets(is_dark)
    local vis_full = create_visuals(is_dark)
    local vis = vis_full.colors
    local shadows = vis_full.shadows
    local accent = vis.accent.blue
    
    local in_bg = is_dark and {50, 50, 50, 255} or {245, 245, 245, 255}
    local hov_bg = is_dark and {60, 60, 60, 255} or {235, 235, 235, 255}
    local act_bg = accent
    
    local in_fg = vis.fg_stroke.text.primary
    local act_fg = {255,255,255,255}

    return {
        noninteractive = WidgetVisuals({
            weak_bg_fill  = vis.bg_fill.primary,
            bg_fill       = vis.bg_fill.primary,
            bg_stroke     = Stroke(1, vis.fg_stroke.border),
            fg_stroke     = Stroke(1, vis.fg_stroke.text.disabled),
            corner_radius = 8
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = in_bg,
            bg_fill       = in_bg,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, in_fg),
            corner_radius = 8,
            shadow        = shadows.small
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = hov_bg,
            bg_fill       = hov_bg,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, in_fg),
            corner_radius = 8,
            expansion     = 1,
            shadow        = shadows.medium
        }),

        active = WidgetVisuals({
            weak_bg_fill  = act_bg,
            bg_fill       = act_bg,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, act_fg),
            corner_radius = 8,
            expansion     = 0
        }),

        open = WidgetVisuals({
            weak_bg_fill  = hov_bg,
            bg_fill       = vis.bg_fill.secondary,
            bg_stroke     = Stroke(1, vis.fg_stroke.border),
            fg_stroke     = Stroke(1, in_fg),
            corner_radius = 8,
            shadow        = shadows.large
        })
    }
end

local function create_selection(is_dark)
    local accent = is_dark and {187, 134, 252, 255} or {103, 58, 183, 255}
    return {
        bg_fill = is_dark and {187, 134, 252, 40} or {103, 58, 183, 40},
        stroke  = Stroke(1, accent)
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
