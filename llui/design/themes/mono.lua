local palette = require("llui.design.palette")
local M = {}

local Black = {0, 0, 0, 255}
local White = {255, 255, 255, 255}

local function Stroke(width, color) return { width = width, color = color } end
local function WidgetVisuals(args) return args end

local function create_visuals(is_dark)
    local bg = is_dark and Black or White
    local fg = is_dark and White or Black
    
    return {
        colors = {
            bg_fill = {
                primary   = bg,
                secondary = bg,
                card      = bg,
                input     = bg,
                button    = bg,
                header    = bg,
                track     = bg,
            },
            fg_stroke = {
                border  = fg,
                divider = fg,
                icon    = fg,
                text    = {
                    primary   = fg,
                    secondary = fg,
                    disabled  = is_dark and {100,100,100,255} or {150,150,150,255},
                }
            },
            midnight = fg,
            transparent = bg, -- No transparency in Mono
        },
        shadows = {
            -- Hard shadows for Mono
            small  = { offset = {x=2, y=2}, color=fg },
            medium = { offset = {x=4, y=4}, color=fg },
        },
        corner_radius = {
            tiny = 0, small = 0, medium = 0, large = 0
        }
    }
end

local function create_widgets(is_dark)
    local bg = is_dark and Black or White
    local fg = is_dark and White or Black

    return {
        noninteractive = WidgetVisuals({
            bg_fill   = bg,
            bg_stroke = Stroke(1, fg),
            fg_stroke = Stroke(1, fg),
        }),
        inactive = WidgetVisuals({
            bg_fill   = bg,
            bg_stroke = Stroke(1, fg), -- Always visible border
            fg_stroke = Stroke(1, fg),
        }),
        hovered = WidgetVisuals({
            bg_fill   = bg,
            bg_stroke = Stroke(3, fg), -- Thicker border on hover
            fg_stroke = Stroke(1, fg),
        }),
        active = WidgetVisuals({
            bg_fill   = fg, -- Invert colors
            bg_stroke = Stroke(1, bg),
            fg_stroke = Stroke(1, bg),
        }),
        open = WidgetVisuals({
            bg_fill   = bg,
            bg_stroke = Stroke(1, fg),
            fg_stroke = Stroke(1, fg),
            shadow    = { offset = {x=4, y=4}, color=fg }
        })
    }
end

local function create_selection(is_dark)
    return {
        bg_fill = is_dark and White or Black,
        stroke  = Stroke(2, is_dark and Black or White)
    }
end

M.dark = { visuals = create_visuals(true), widgets = create_widgets(true), selection = create_selection(true) }
M.light = { visuals = create_visuals(false), widgets = create_widgets(false), selection = create_selection(false) }

return M
