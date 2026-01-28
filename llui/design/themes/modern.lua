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
        corner_radius = args.corner_radius or defaults.corner_radius or 2,
        expansion     = args.expansion or defaults.expansion or 0,
    }
end

-- 1. FACTORIES

local function create_visuals(is_dark)
    local bg_prim, bg_sec, bg_input, bg_button
    local border, text_prim, text_sec, text_dis
    local accent = p.Blue

    if is_dark then
        bg_prim   = p.Midnight    -- Slate-900
        bg_sec    = p.DeepSlate   -- Slate-800
        bg_input  = {10, 15, 30, 255} -- Darker than Midnight
        bg_button = p.Slate       -- Slate-600 (or close)
        
        border    = p.Slate       -- Slate-600
        text_prim = p.White
        text_sec  = p.Silver      -- Slate-300
        text_dis  = p.Slate       -- Slate-600
    else
        bg_prim   = p.White
        bg_sec    = p.Snow        -- Slate-50
        bg_input  = p.White
        bg_button = p.White -- Ghost buttons mostly
        
        border    = p.Silver      -- Slate-300
        text_prim = p.Midnight    -- Slate-900
        text_sec  = p.Slate       -- Slate-600
        text_dis  = p.CoolSlate   -- Slate-400
    end

    return {
        colors = {
            bg_fill = {
                primary   = bg_prim,
                secondary = bg_sec,
                button    = bg_button,
                card      = bg_sec,
                input     = bg_input,
                header    = bg_sec,
                track     = bg_input,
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
                blue   = p.Blue,
                green  = p.Green,
                red    = p.Red,
                orange = p.Orange,
            },
            midnight = is_dark and p.Blue or p.BrightBlue, -- Selection tint
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 2 }, color = rgba(0, 0, 0, 40) },
            medium = { offset = { x = 0, y = 8 }, color = rgba(0, 0, 0, 60) },
            large  = { offset = { x = 0, y = 16 }, color = rgba(0, 0, 0, 80) },
        },
        corner_radius = {
            none   = 0,
            tiny   = 4,
            small  = 6,
            medium = 8,
            large  = 12,
            xlarge = 16,
            full   = 9999
        },
        strokes = {
            width = {
                none     = 0,
                hairline = 0.5,
                thin     = 1,
                medium   = 1.5,
                thick    = 2,
                heavy    = 3
            }
        }
    }
end

local function create_widgets(is_dark)
    -- MODERN THEME LOGIC
    -- Dark: Ghost/Subtle backgrounds, Bright Blue accents
    -- Light: Clean White/Gray backgrounds, Blue accents, Soft Shadows
    
    local vis = create_visuals(is_dark).colors
    local c = vis -- shorthand
    
    local bg_norm, bg_hov, bg_act
    local fg_norm, fg_hov, fg_act
    local border_norm, border_hov
    
    if is_dark then
        -- Dark Mode States
        bg_norm   = p.DeepSlate   -- Slate-800
        bg_hov    = p.Slate       -- Slate-600
        bg_act    = p.Blue        -- Blue-600
        
        fg_norm   = p.Silver      -- Slate-300
        fg_hov    = p.White
        fg_act    = p.White
        
        border_norm = p.Slate
        border_hov  = p.CoolSlate
    else
        -- Light Mode States
        bg_norm   = p.White
        bg_hov    = p.Ghost       -- Slate-100
        bg_act    = p.FaintBlue   -- Blue-100
        
        fg_norm   = p.Slate       -- Slate-600
        fg_hov    = p.Midnight    -- Slate-900
        fg_act    = p.Blue        -- Blue-600
        
        border_norm = p.Silver    -- Slate-300
        border_hov  = p.CoolSlate -- Slate-400
    end
    
    local corner = 6 -- Rounded modern look

    return {
        noninteractive = WidgetVisuals({
            weak_bg_fill  = c.bg_fill.primary,
            bg_fill       = c.bg_fill.primary,
            bg_stroke     = Stroke(1, c.fg_stroke.border),
            fg_stroke     = Stroke(1, c.fg_stroke.text.disabled),
            corner_radius = corner
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = is_dark and p.Transparent or p.White,
            bg_fill       = bg_norm,
            bg_stroke     = Stroke(1, border_norm),
            fg_stroke     = Stroke(1, fg_norm),
            corner_radius = corner
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = bg_hov,
            bg_fill       = bg_hov,
            bg_stroke     = Stroke(1, border_hov),
            fg_stroke     = Stroke(1, fg_hov),
            corner_radius = corner,
            expansion     = 0 -- No expansion in modern flat UI usually
        }),

        active = WidgetVisuals({
            weak_bg_fill  = bg_act,
            bg_fill       = bg_act,
            bg_stroke     = Stroke(1, is_dark and p.Blue or p.Blue),
            fg_stroke     = Stroke(1, fg_act),
            corner_radius = corner
        }),

        open = WidgetVisuals({
            weak_bg_fill  = bg_hov,
            bg_fill       = c.bg_fill.secondary,
            bg_stroke     = Stroke(1, border_norm),
            fg_stroke     = Stroke(1, fg_hov),
            corner_radius = corner
        })
    }
end

local function create_selection(is_dark)
    return {
        bg_fill = is_dark and p.Blue or p.FaintBlue,
        stroke  = Stroke(1, p.BrightBlue)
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
