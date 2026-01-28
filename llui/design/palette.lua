local M = {}

local function rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

M.Primitives = {
    Carbon      = rgba(15, 15, 15),
    Charcoal    = rgba(27, 27, 27),
    Graphite    = rgba(40, 40, 40),
    Slate       = rgba(60, 60, 60),
    LightSlate  = rgba(70, 70, 70),
    Steel       = rgba(140, 140, 140),
    Silver      = rgba(180, 180, 180),
    Cloud       = rgba(210, 210, 210),
    White       = rgba(255, 255, 255),

    Blue        = rgba(0, 92, 128),
    BrightBlue  = rgba(50, 160, 235),
    FaintBlue   = rgba(192, 222, 255),

    Red         = rgba(235, 60, 60),
    Orange      = rgba(235, 140, 20),
    Green       = rgba(80, 210, 100),

    Transparent = rgba(0, 0, 0, 0)
}

M.PrimitivesLight = {
    Window      = rgba(248, 248, 248),
    Panel       = rgba(255, 255, 255),
    Widget      = rgba(220, 220, 220),
    WidgetHover = rgba(230, 230, 230),
    Text        = rgba(0, 0, 0),
    Border      = rgba(190, 190, 190),
}

return M