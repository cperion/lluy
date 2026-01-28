local M = {}

M.Colors = {
    transparent = {0, 0, 0, 0},
    dark_gray   = {27, 27, 27, 255},
    gray        = {60, 60, 60, 255},
    light_gray  = {140, 140, 140, 255},
    white       = {230, 230, 230, 255},
    blue        = {0, 92, 128, 255},
    light_blue  = {192, 222, 255, 255},
    red         = {255, 100, 100, 255},
}

M.Spacing = {
    item = 8,
    button_padding = {10, 6, 10, 6},
    corner_radius = 4,
    icon_width = 16,
}

local function WidgetVisuals(bg, weak_bg, border, text)
    return {
        bg_fill = bg,
        weak_bg_fill = weak_bg,
        bg_stroke = border,
        fg_stroke = text,
        corner_radius = M.Spacing.corner_radius
    }
end

M.Visuals = {
    window_fill = M.Colors.dark_gray,
    window_border = { width = 1, color = M.Colors.gray },

    widgets = {
        noninteractive = WidgetVisuals(M.Colors.dark_gray, M.Colors.transparent, {width=1, color=M.Colors.gray}, {width=1, color=M.Colors.gray}),
        inactive       = WidgetVisuals(M.Colors.gray, M.Colors.transparent, {width=0, color=M.Colors.transparent}, {width=0, color=M.Colors.light_gray}),
        hovered        = WidgetVisuals({70, 70, 70, 255}, {50, 50, 50, 255}, {width=1, color=M.Colors.light_gray}, {width=1, color=M.Colors.white}),
        active         = WidgetVisuals({55, 55, 55, 255}, {40, 40, 40, 255}, {width=1, color=M.Colors.white}, {width=1, color=M.Colors.white}),
    },

    selection = {
        bg_fill = M.Colors.blue,
        stroke = { width = 1, color = M.Colors.light_blue }
    }
}

function M.interact(state)
    return M.Visuals.widgets[state] or M.Visuals.widgets.inactive
end

return M