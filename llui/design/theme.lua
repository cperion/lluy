local palette = require("llui.design.palette")
local p = palette.Primitives

local function rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

local M = {}

M.Spacing = {
    item_spacing    = 8,
    window_margin   = 10,
    button_padding  = { 10, 6, 10, 6 },
    indent          = 18,
    interact_size   = { x = 40, y = 20 },
    slider_width    = 160,
    scroll_bar      = 12,
    icon_width      = 16,
}

M.Typography = {
    Small     = { size = 10, spacing = 0 },
    Body      = { size = 13, spacing = 0 },
    Button    = { size = 13, spacing = 0 },
    Heading   = { size = 18, spacing = 0 },
    Monospace = { size = 12, spacing = 0 },
}

local function Stroke(width, color)
    return { width = width, color = color }
end

local function WidgetVisuals(args)
    return {
        bg_fill       = args.bg_fill or p.Transparent,
        weak_bg_fill  = args.weak_bg_fill or p.Transparent,
        bg_stroke     = args.bg_stroke or Stroke(0, p.Transparent),
        fg_stroke     = args.fg_stroke or Stroke(1, p.Cloud),
        corner_radius = args.corner_radius or 4,
        expansion     = args.expansion or 0,
    }
end

M.Dark = {
    dark_mode = true,

    window_fill      = p.Charcoal,
    panel_fill       = p.Charcoal,
    faint_bg_color   = rgba(255, 255, 255, 5),
    extreme_bg_color = p.Carbon,

    window_stroke    = Stroke(1, p.Slate),
    window_shadow    = { size = 12, color = rgba(0, 0, 0, 120) },

    selection = {
        bg_fill = p.Blue,
        stroke  = Stroke(1, p.FaintBlue)
    },

    widgets = {
        noninteractive = WidgetVisuals({
            bg_fill       = p.Charcoal,
            weak_bg_fill  = p.Charcoal,
            bg_stroke     = Stroke(1, p.Slate),
            fg_stroke     = Stroke(1, p.Steel),
            corner_radius = 4
        }),

        inactive = WidgetVisuals({
            bg_fill       = p.Slate,
            weak_bg_fill  = p.Transparent,
            bg_stroke     = Stroke(1, p.Slate),
            fg_stroke     = Stroke(1, p.Silver),
            corner_radius = 4
        }),

        hovered = WidgetVisuals({
            bg_fill       = p.LightSlate,
            weak_bg_fill  = p.Slate,
            bg_stroke     = Stroke(1, p.Steel),
            fg_stroke     = Stroke(1, p.White),
            corner_radius = 4,
            expansion     = 1
        }),

        active = WidgetVisuals({
            bg_fill       = p.Graphite,
            weak_bg_fill  = p.Graphite,
            bg_stroke     = Stroke(1, p.White),
            fg_stroke     = Stroke(1, p.White),
            corner_radius = 4,
            expansion     = 1
        }),

        open = WidgetVisuals({
            bg_fill       = p.Slate,
            weak_bg_fill  = p.Slate,
            bg_stroke     = Stroke(1, p.Steel),
            fg_stroke     = Stroke(1, p.White),
            corner_radius = 4
        })
    }
}

M.active_theme = M.Dark

function M.interact(response, selected)
    local w = M.active_theme.widgets
    local visuals

    if not response.enabled then
        visuals = w.noninteractive
    elseif response.active then
        visuals = w.active
    elseif response.hovered then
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
        expansion     = visuals.expansion
    }

    if selected then
        local sel = M.active_theme.selection
        final_visuals.bg_fill = sel.bg_fill
        final_visuals.weak_bg_fill = sel.bg_fill
        final_visuals.bg_stroke = sel.stroke
        final_visuals.fg_stroke = Stroke(final_visuals.fg_stroke.width, p.White)
    end

    return final_visuals
end

function M.set_theme(theme_table)
    M.active_theme = theme_table
end

return M