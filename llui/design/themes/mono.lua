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
        corner_radius = args.corner_radius or defaults.corner_radius or 0,
        expansion     = args.expansion or defaults.expansion or 0,
    }
end

local function create_visuals(is_dark)
    local black = {0,0,0,255}
    local white = {255,255,255,255}
    local gray  = {128,128,128,255}
    local light_gray = {220,220,220,255}
    local dark_gray  = {40,40,40,255}

    local bg_prim, bg_sec, border, text_prim, text_sec
    
    if is_dark then
        bg_prim   = black
        bg_sec    = dark_gray
        border    = white
        text_prim = white
        text_sec  = light_gray
    else
        bg_prim   = white
        bg_sec    = light_gray
        border    = black
        text_prim = black
        text_sec  = dark_gray
    end

    return {
        colors = {
            bg_fill = {
                primary   = bg_prim,
                secondary = bg_sec,
                button    = is_dark and dark_gray or white,
                card      = bg_sec,
                input     = is_dark and {10,10,10,255} or white,
                header    = bg_sec,
                track     = is_dark and {20,20,20,255} or light_gray,
            },
            fg_stroke = {
                border  = border,
                divider = border,
                icon    = text_prim,
                text    = {
                    primary   = text_prim,
                    secondary = text_sec,
                    disabled  = gray,
                }
            },
            accent = {
                blue   = {0, 120, 215, 255},
                green  = {0, 180, 0, 255},
                red    = {230, 0, 0, 255},
                orange = {255, 140, 0, 255},
            },
            midnight = is_dark and white or black,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 1 }, color = rgba(0, 0, 0, 100) },
            medium = { offset = { x = 0, y = 2 }, color = rgba(0, 0, 0, 150) },
            large  = { offset = { x = 0, y = 4 }, color = rgba(0, 0, 0, 200) },
        },
        corner_radius = {
            none   = 0,
            tiny   = 0,
            small  = 0,
            medium = 0,
            large  = 0,
            xlarge = 0,
            full   = 9999
        },
        strokes = {
            width = {
                none     = 0,
                hairline = 1,
                thin     = 1,
                medium   = 2,
                thick    = 3,
                heavy    = 4
            }
        }
    }
end

local function create_widgets(is_dark)
    local black = {0,0,0,255}
    local white = {255,255,255,255}
    local gray  = {128,128,128,255}
    
    local vis = create_visuals(is_dark).colors
    
    return {
        noninteractive = WidgetVisuals({
            bg_fill       = vis.bg_fill.primary,
            bg_stroke     = Stroke(1, gray),
            fg_stroke     = Stroke(1, gray),
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = vis.bg_fill.primary,
            bg_fill       = is_dark and black or white,
            bg_stroke     = Stroke(1, is_dark and white or black),
            fg_stroke     = Stroke(1, is_dark and white or black),
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = is_dark and {40,40,40,255} or {240,240,240,255},
            bg_fill       = is_dark and {40,40,40,255} or {240,240,240,255},
            bg_stroke     = Stroke(2, is_dark and white or black),
            fg_stroke     = Stroke(1, is_dark and white or black),
        }),

        active = WidgetVisuals({
            weak_bg_fill  = is_dark and white or black,
            bg_fill       = is_dark and white or black,
            bg_stroke     = Stroke(1, is_dark and white or black),
            fg_stroke     = Stroke(1, is_dark and black or white),
        }),

        open = WidgetVisuals({
            weak_bg_fill  = is_dark and {30,30,30,255} or {230,230,230,255},
            bg_fill       = vis.bg_fill.secondary,
            bg_stroke     = Stroke(1, is_dark and white or black),
            fg_stroke     = Stroke(1, is_dark and white or black),
        })
    }
end

local function create_selection(is_dark)
    return {
        bg_fill = is_dark and white or black,
        stroke  = Stroke(1, is_dark and black or white)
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
