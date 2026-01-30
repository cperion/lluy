local palette = require("llui.design.palette")
local p = palette.Primitives

local M = {}

-- Egui is utilitarian. We define specific hex-like approximates here for that specific "Rust Tool" look.
local Colors = {
    Dark = {
        Bg       = {27, 27, 27, 255},
        Panel    = {32, 32, 32, 255},
        Widget   = {60, 60, 60, 255},
        WidgetHov= {80, 80, 80, 255},
        WidgetAct= {100, 100, 100, 255},
        Text     = {220, 220, 220, 255},
        Accent   = {90, 170, 255, 255}, -- Azure
        Border   = {0,0,0,0}, -- Egui often relies on contrast rather than borders
    },
    Light = {
        Bg       = {248, 248, 248, 255},
        Panel    = {255, 255, 255, 255},
        Widget   = {220, 220, 220, 255},
        WidgetHov= {230, 230, 230, 255},
        WidgetAct= {190, 190, 190, 255},
        Text     = {20, 20, 20, 255},
        Accent   = {0, 120, 215, 255},
        Border   = {180, 180, 180, 255},
    }
}

local function Stroke(width, color) return { width = width, color = color } end
local function WidgetVisuals(args) return args end

local function create_theme(mode)
    local c = (mode == "dark") and Colors.Dark or Colors.Light
    
    local visual_config = {
        colors = {
            bg_fill = {
                primary   = c.Bg,
                secondary = c.Panel,
                card      = c.Panel,
                input     = (mode == "dark") and {15,15,15,255} or {255,255,255,255},
                button    = c.Widget,
                header    = c.Panel,
                track     = (mode == "dark") and {10,10,10,255} or {200,200,200,255},
            },
            fg_stroke = {
                border  = c.Border,
                divider = c.Widget,
                icon    = c.Text,
                text    = {
                    primary   = c.Text,
                    secondary = {140, 140, 140, 255},
                    disabled  = {100, 100, 100, 255},
                }
            },
            midnight = c.Accent,
            transparent = p.Transparent,
        },
        shadows = {
            small  = { offset = {x=2, y=2}, color={0,0,0,40} },
            medium = { offset = {x=4, y=4}, color={0,0,0,60} },
        },
        corner_radius = {
            tiny   = 2,
            small  = 3, -- Egui uses small radii
            medium = 5,
            large  = 8,
        }
    }

    local widgets = {
        noninteractive = WidgetVisuals({
            bg_fill       = c.Panel,
            bg_stroke     = Stroke(1, c.Border),
            fg_stroke     = Stroke(1, c.Text),
            corner_radius = 2
        }),

        inactive = WidgetVisuals({
            bg_fill       = c.Widget,
            bg_stroke     = Stroke(0, p.Transparent), -- Flat look
            fg_stroke     = Stroke(1, c.Text),
            corner_radius = 4
        }),

        hovered = WidgetVisuals({
            bg_fill       = c.WidgetHov,
            bg_stroke     = Stroke(1, c.WidgetAct), -- Subtle highlight
            fg_stroke     = Stroke(1, c.Text),
            corner_radius = 4,
            expansion     = 0 
        }),

        active = WidgetVisuals({
            bg_fill       = c.WidgetAct,
            bg_stroke     = Stroke(0, p.Transparent),
            fg_stroke     = Stroke(1, (mode == "dark") and {255,255,255,255} or {0,0,0,255}),
            corner_radius = 4
        }),
        
        open = WidgetVisuals({
            bg_fill       = c.WidgetHov,
            bg_stroke     = Stroke(1, c.Text),
            fg_stroke     = Stroke(1, c.Text),
            corner_radius = 4
        })
    }

    local selection = {
        bg_fill = (mode == "dark") and {0, 72, 110, 255} or {150, 210, 255, 255},
        stroke  = Stroke(1, c.Accent)
    }

    return { visuals = visual_config, widgets = widgets, selection = selection }
end

M.dark = create_theme("dark")
M.light = create_theme("light")

return M
