local palette = require("llui.design.palette")
local p = palette.Primitives
local d = palette.EguiDark
local l = palette.EguiLight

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

-- FACTORIES FOR THEMES

local function create_visuals(pal, is_dark)
    local extreme_bg = is_dark and pal.Gray10 or pal.Gray255
    local window_bg  = is_dark and pal.Gray27 or pal.Gray248
    local button_bg  = is_dark and pal.Gray60 or pal.Gray230
    local text_prim  = is_dark and pal.Gray140 or pal.Gray80
    local border_col = is_dark and pal.Gray60 or pal.Gray190
    
    return {
        colors = {
            bg_fill = {
                primary   = window_bg,
                secondary = window_bg,
                button    = button_bg,
                card      = window_bg,
                input     = extreme_bg,
                header    = window_bg,
                track     = extreme_bg,
            },
            fg_stroke = {
                border  = border_col,
                divider = border_col,
                icon    = text_prim,
                text    = {
                    primary   = text_prim,
                    secondary = text_prim,
                    disabled  = rgba(text_prim[1], text_prim[2], text_prim[3], 128),
                }
            },
            accent = {
                blue   = pal.Hyperlink,
                green  = p.Green,
                red    = pal.Error,
                orange = pal.Warn,
            },
            midnight = pal.SelectionBg,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 2, y = 4 }, color = rgba(0, 0, 0, 60) },
            medium = { offset = { x = 6, y = 10 }, color = rgba(0, 0, 0, 96) },
            large  = { offset = { x = 10, y = 20 }, color = rgba(0, 0, 0, 96) },
        },
        corner_radius = {
            none   = 0,
            tiny   = 2,
            small  = 4,
            medium = 6,
            large  = 8,
            xlarge = 12,
            full   = 9999
        },
        strokes = {
            width = {
                none     = 0,
                hairline = 0.5,
                thin     = 1,
                medium   = 1,
                thick    = 2,
                heavy    = 3
            }
        }
    }
end

local function create_widgets(pal, is_dark)
    local white = {255,255,255,255}
    local black = {0,0,0,255}
    local contrast_text = is_dark and white or black
    
    -- ENHANCED: More vibrant colors with better contrast
    -- Non-interactive (static elements like panels, labels)
    local non_bg = is_dark and pal.Gray27 or pal.Gray248
    local non_stroke = is_dark and pal.Gray60 or pal.Gray190
    local non_fg = is_dark and pal.Gray140 or pal.Gray80
    
        -- Inactive (default button/checkbox state)
        -- Clean look without borders for better rendering
        local in_bg = is_dark and pal.Gray60 or pal.Gray230
        local in_fg = is_dark and pal.Gray180 or pal.Gray60
    
    -- Hovered (mouse over)
    -- ENHANCED: More contrast and warmer tone
    local hov_bg = is_dark and pal.Gray70 or pal.Gray220
    local hov_bg_stroke = is_dark and pal.Gray150 or pal.Gray105
    local hov_fg = is_dark and pal.Gray240 or black
    
    -- Active (clicked/pressed)
    -- ENHANCED: Deeper press effect
    local act_bg = is_dark and pal.Gray55 or pal.Gray165
    local act_stroke = contrast_text
    
    -- Open (expanded menus, dropdowns)
    local open_weak = is_dark and pal.Gray45 or pal.Gray220
    local open_bg = is_dark and pal.Gray27 or pal.Gray220
    local open_bg_stroke = is_dark and pal.Gray60 or pal.Gray160
    local open_fg = is_dark and pal.Gray210 or black

    return {
        noninteractive = WidgetVisuals({
            weak_bg_fill  = non_bg,
            bg_fill       = non_bg,
            bg_stroke     = Stroke(1, non_stroke),
            fg_stroke     = Stroke(1, non_fg),
            corner_radius = 3  -- ENHANCED: Slightly more rounded
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = in_bg,
            bg_fill       = in_bg,
            bg_stroke     = Stroke(0, p.Transparent),  -- Clean: no border
            fg_stroke     = Stroke(1, in_fg),
            corner_radius = 4  -- Modern rounded corners
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = hov_bg,
            bg_fill       = hov_bg,
            bg_stroke     = Stroke(1, hov_bg_stroke),
            fg_stroke     = Stroke(1.5, hov_fg),
            corner_radius = 4,  -- ENHANCED: Consistent with inactive
            expansion     = 1
        }),

        active = WidgetVisuals({
            weak_bg_fill  = act_bg,
            bg_fill       = act_bg,
            bg_stroke     = Stroke(1, act_stroke),
            fg_stroke     = Stroke(2, act_stroke),
            corner_radius = 3  -- ENHANCED: Slightly less rounded when pressed
        }),

        open = WidgetVisuals({
            weak_bg_fill  = open_weak,
            bg_fill       = open_bg,
            bg_stroke     = Stroke(1, open_bg_stroke),
            fg_stroke     = Stroke(1, open_fg),
            corner_radius = 3
        })
    }
end

local function create_selection(pal)
    return {
        bg_fill = pal.SelectionBg,
        stroke  = Stroke(1, pal.SelectionStroke)
    }
end

M.dark = {
    visuals = create_visuals(d, true),
    widgets = create_widgets(d, true),
    selection = create_selection(d)
}

M.light = {
    visuals = create_visuals(l, false),
    widgets = create_widgets(l, false),
    selection = create_selection(l)
}

return M
