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
        fg_stroke     = args.fg_stroke or defaults.fg_stroke or Stroke(1, {0,255,0,255}),
        corner_radius = args.corner_radius or defaults.corner_radius or 0,
        expansion     = args.expansion or defaults.expansion or 0,
    }
end

local function create_visuals(is_dark)
    local green = {0, 255, 65, 255}
    local amber = {255, 176, 0, 255}
    local white = {255, 255, 255, 255}
    local black = {0, 0, 0, 255}
    
    local accent = is_dark and green or black
    local bg = is_dark and black or white
    local text = is_dark and green or black
    local border = is_dark and green or black

    return {
        colors = {
            bg_fill = {
                primary   = bg,
                secondary = bg,
                button    = p.Transparent,
                card      = bg,
                input     = bg,
                header    = bg,
                track     = is_dark and {0,100,0,255} or {200,200,200,255},
            },
            fg_stroke = {
                border  = border,
                divider = border,
                icon    = text,
                text    = {
                    primary   = text,
                    secondary = text,
                    disabled  = is_dark and {0,100,0,255} or {150,150,150,255},
                }
            },
            accent = {
                blue   = {0, 0, 255, 255},
                green  = green,
                red    = {255, 0, 0, 255},
                orange = amber,
            },
            midnight = is_dark and green or black,
            transparent = p.Transparent,
        },
        shadows = {
            small  = nil,
            medium = nil,
            large  = nil,
        },
        corner_radius = {
            none   = 0,
            tiny   = 0,
            small  = 0,
            medium = 0,
            large  = 0,
            xlarge = 0,
            full   = 0
        },
        strokes = {
            width = {
                none     = 0,
                hairline = 1,
                thin     = 1,
                medium   = 2,
                thick    = 2,
                heavy    = 3
            }
        }
    }
end

local function create_widgets(is_dark)
    local vis = create_visuals(is_dark).colors
    local accent = vis.fg_stroke.border
    local bg = vis.bg_fill.primary
    local text = vis.fg_stroke.text.primary

    return {
        noninteractive = WidgetVisuals({
            bg_fill       = bg,
            bg_stroke     = Stroke(1, vis.fg_stroke.text.disabled),
            fg_stroke     = Stroke(1, vis.fg_stroke.text.disabled),
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = p.Transparent,
            bg_fill       = p.Transparent,
            bg_stroke     = Stroke(1, accent),
            fg_stroke     = Stroke(1, text),
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = is_dark and {0,40,0,255} or {240,240,240,255},
            bg_fill       = is_dark and {0,40,0,255} or {240,240,240,255},
            bg_stroke     = Stroke(2, accent),
            fg_stroke     = Stroke(1, text),
        }),

        active = WidgetVisuals({
            weak_bg_fill  = accent,
            bg_fill       = accent,
            bg_stroke     = Stroke(1, accent),
            fg_stroke     = Stroke(1, bg),
        }),

        open = WidgetVisuals({
            weak_bg_fill  = p.Transparent,
            bg_fill       = bg,
            bg_stroke     = Stroke(2, accent),
            fg_stroke     = Stroke(1, text),
        })
    }
end

local function create_selection(is_dark)
    local green = {0, 255, 65, 255}
    local black = {0, 0, 0, 255}
    return {
        bg_fill = is_dark and green or black,
        stroke  = Stroke(1, is_dark and black or {255,255,255,255})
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
