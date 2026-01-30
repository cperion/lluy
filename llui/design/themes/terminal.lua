local palette = require("llui.design.palette")
local M = {}

local Black = {0, 0, 0, 255}
local NeonGreen = {0, 255, 65, 255}
local DimGreen = {0, 60, 15, 255}

local function Stroke(width, color) return { width = width, color = color } end
local function WidgetVisuals(args) return args end

local function create_visuals()
    return {
        colors = {
            bg_fill = {
                primary   = Black,
                secondary = Black,
                card      = Black,
                input     = Black,
                button    = Black,
                header    = Black,
                track     = DimGreen,
            },
            fg_stroke = {
                border  = NeonGreen,
                divider = NeonGreen,
                icon    = NeonGreen,
                text    = {
                    primary   = NeonGreen,
                    secondary = NeonGreen,
                    disabled  = DimGreen,
                }
            },
            midnight = NeonGreen,
            transparent = Black,
        },
        shadows = {}, -- No shadows, it's a screen
        corner_radius = {
            tiny = 0, small = 0, medium = 0, large = 0
        }
    }
end

local function create_widgets()
    return {
        noninteractive = WidgetVisuals({
            bg_fill   = Black,
            bg_stroke = Stroke(1, DimGreen),
            fg_stroke = Stroke(1, NeonGreen),
        }),
        inactive = WidgetVisuals({
            bg_fill   = Black,
            bg_stroke = Stroke(1, NeonGreen),
            fg_stroke = Stroke(1, NeonGreen),
        }),
        hovered = WidgetVisuals({
            bg_fill   = DimGreen, -- Light up background block
            bg_stroke = Stroke(1, NeonGreen),
            fg_stroke = Stroke(1, NeonGreen),
        }),
        active = WidgetVisuals({
            bg_fill   = NeonGreen, -- Solid block
            bg_stroke = Stroke(1, NeonGreen),
            fg_stroke = Stroke(1, Black), -- Text becomes black
        }),
        open = WidgetVisuals({
            bg_fill   = Black,
            bg_stroke = Stroke(2, NeonGreen),
            fg_stroke = Stroke(1, NeonGreen),
        })
    }
end

local function create_selection()
    return {
        bg_fill = NeonGreen,
        stroke  = Stroke(0, Black)
    }
end

-- Terminal only really has one mode: Dark
M.dark = { visuals = create_visuals(), widgets = create_widgets(), selection = create_selection() }
M.light = M.dark

return M
