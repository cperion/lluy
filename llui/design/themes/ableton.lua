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

-- Ableton Live Color Palette
local LiveDark = {
    bg_deep       = rgba(17, 17, 17),      -- #111111 - Deepest background
    bg_dark       = rgba(34, 34, 34),      -- #222222 - Main background
    bg_panel      = rgba(51, 51, 51),      -- #333333 - Panel/Track background
    bg_light      = rgba(68, 68, 68),      -- #444444 - Control surfaces
    bg_control    = rgba(85, 85, 85),      -- #555555 - Input fields
    bg_hover      = rgba(102, 102, 102),   -- #666666 - Hover state
    
    text_dim      = rgba(140, 140, 140),   -- #8C8C8C - Disabled text
    text_med      = rgba(180, 180, 180),   -- #B4B4B4 - Secondary text
    text_bright   = rgba(220, 220, 220),   -- #DCDCDC - Primary text
    text_white    = rgba(255, 255, 255),   -- #FFFFFF - Labels
    
    border        = rgba(68, 68, 68),      -- #444444 - Subtle borders
    accent        = rgba(255, 85, 0),      -- #FF5500 - Ableton Orange
    accent_dim    = rgba(200, 70, 0),      -- #C84600 - Darker orange
    accent_bright = rgba(255, 120, 40),    -- #FF7828 - Lighter orange
    
    meter_low     = rgba(0, 200, 0),       -- Green meter
    meter_mid     = rgba(255, 200, 0),     -- Yellow meter
    meter_high    = rgba(255, 0, 0),       -- Red meter
}

local LiveLight = {
    bg_deep       = rgba(240, 240, 240),   -- #F0F0F0
    bg_dark       = rgba(230, 230, 230),   -- #E6E6E6
    bg_panel      = rgba(220, 220, 220),   -- #DCDCDC
    bg_light      = rgba(255, 255, 255),   -- #FFFFFF
    bg_control    = rgba(245, 245, 245),   -- #F5F5F5
    bg_hover      = rgba(210, 210, 210),   -- #D2D2D2
    
    text_dim      = rgba(140, 140, 140),   -- #8C8C8C
    text_med      = rgba(100, 100, 100),   -- #646464
    text_bright   = rgba(60, 60, 60),      -- #3C3C3C
    text_white    = rgba(0, 0, 0),         -- #000000
    
    border        = rgba(190, 190, 190),   -- #BEBEBE
    accent        = rgba(255, 85, 0),      -- #FF5500 - Same orange
    accent_dim    = rgba(200, 70, 0),      -- #C84600
    accent_bright = rgba(255, 100, 20),    -- #FF6414
    
    meter_low     = rgba(0, 180, 0),
    meter_mid     = rgba(255, 180, 0),
    meter_high    = rgba(220, 0, 0),
}

-- Factory functions
local function create_visuals(pal, is_dark)
    return {
        colors = {
            bg_fill = {
                primary   = pal.bg_dark,
                secondary = pal.bg_panel,
                button    = pal.bg_light,
                card      = pal.bg_panel,
                input     = pal.bg_control,
                header    = pal.bg_panel,
                track     = pal.bg_deep,
            },
            fg_stroke = {
                border  = pal.border,
                divider = pal.border,
                icon    = pal.text_med,
                text    = {
                    primary   = pal.text_white,
                    secondary = pal.text_med,
                    disabled  = pal.text_dim,
                }
            },
            accent = {
                blue   = pal.accent,       -- Ableton uses orange as "blue"
                green  = pal.meter_low,
                red    = pal.meter_high,
                orange = pal.accent,
            },
            midnight = pal.accent_dim,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = { x = 0, y = 1 }, color = rgba(0, 0, 0, 30) },
            medium = { offset = { x = 0, y = 2 }, color = rgba(0, 0, 0, 40) },
            large  = { offset = { x = 0, y = 4 }, color = rgba(0, 0, 0, 50) },
        },
        corner_radius = {
            none   = 0,
            tiny   = 1,
            small  = 2,
            medium = 3,
            large  = 4,
            xlarge = 6,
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
    local contrast_text = is_dark and pal.text_white or pal.text_white
    
    -- Non-interactive (static elements like panels, labels)
    local non_bg = pal.bg_dark
    local non_stroke = pal.border
    local non_fg = pal.text_med
    
    -- Inactive (default state)
    local in_bg = pal.bg_light
    local in_fg = pal.text_med
    
    -- Hovered (mouse over)
    local hov_bg = pal.bg_hover
    local hov_bg_stroke = pal.border
    local hov_fg = pal.text_bright
    
    -- Active (clicked/pressed)
    local act_bg = pal.accent
    local act_stroke = pal.accent_dim
    local act_fg = pal.text_white
    
    -- Open (expanded menus, dropdowns)
    local open_bg = pal.bg_panel
    local open_bg_stroke = pal.border
    local open_fg = pal.text_white

    return {
        noninteractive = WidgetVisuals({
            weak_bg_fill  = non_bg,
            bg_fill       = non_bg,
            bg_stroke     = Stroke(0, p.Transparent),  -- Clean, no border
            fg_stroke     = Stroke(1, non_fg),
            corner_radius = 2
        }),

        inactive = WidgetVisuals({
            weak_bg_fill  = in_bg,
            bg_fill       = in_bg,
            bg_stroke     = Stroke(0, p.Transparent),  -- Clean look
            fg_stroke     = Stroke(1, in_fg),
            corner_radius = 2
        }),

        hovered = WidgetVisuals({
            weak_bg_fill  = hov_bg,
            bg_fill       = hov_bg,
            bg_stroke     = Stroke(1, hov_bg_stroke),
            fg_stroke     = Stroke(1, hov_fg),
            corner_radius = 2,
            expansion     = 0
        }),

        active = WidgetVisuals({
            weak_bg_fill  = act_bg,
            bg_fill       = act_bg,
            bg_stroke     = Stroke(1, act_stroke),
            fg_stroke     = Stroke(1, act_fg),
            corner_radius = 2
        }),

        open = WidgetVisuals({
            weak_bg_fill  = open_bg,
            bg_fill       = open_bg,
            bg_stroke     = Stroke(1, open_bg_stroke),
            fg_stroke     = Stroke(1, open_fg),
            corner_radius = 2
        })
    }
end

local function create_selection(pal)
    return {
        bg_fill = pal.accent,
        stroke  = Stroke(1, pal.accent_bright)
    }
end

M.dark = {
    visuals = create_visuals(LiveDark, true),
    widgets = create_widgets(LiveDark, true),
    selection = create_selection(LiveDark)
}

M.light = {
    visuals = create_visuals(LiveLight, false),
    widgets = create_widgets(LiveLight, false),
    selection = create_selection(LiveLight)
}

return M
