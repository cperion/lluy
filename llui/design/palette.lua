local M = {}

local function rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

M.Primitives = {
    -- Core Shades (Slate-based)
    Midnight    = rgba(15, 23, 42),   -- Slate-900 (Primary Backgrounds)
    DeepSlate   = rgba(30, 41, 59),   -- Slate-800
    Slate       = rgba(71, 85, 105),  -- Slate-600
    CoolSlate   = rgba(148, 163, 184), -- Slate-400
    Silver      = rgba(203, 213, 225), -- Slate-300
    Fog         = rgba(226, 232, 240), -- Slate-200 (Borders)
    Ghost       = rgba(241, 245, 249), -- Slate-100 (Secondary/Subtle)
    Snow        = rgba(248, 250, 252), -- Slate-50 (Input Backgrounds)
    White       = rgba(255, 255, 255),

    -- Accents
    Blue        = rgba(37, 99, 235),  -- Blue-600
    BrightBlue  = rgba(59, 130, 246), -- Blue-500
    FaintBlue   = rgba(219, 234, 254), -- Blue-100

    Red         = rgba(239, 68, 68),  -- Red-500
    DeepRed     = rgba(220, 38, 38),  -- Red-600
    Orange      = rgba(249, 115, 22), -- Orange-500
    Green       = rgba(34, 197, 94),  -- Green-500

    Transparent = rgba(0, 0, 0, 0)
}

M.EguiDark = {
    -- Grays
    Gray10  = rgba(10, 10, 10),
    Gray27  = rgba(27, 27, 27),
    Gray45  = rgba(45, 45, 45),
    Gray55  = rgba(55, 55, 55),
    Gray60  = rgba(60, 60, 60),
    Gray70  = rgba(70, 70, 70),
    Gray140 = rgba(140, 140, 140),
    Gray150 = rgba(150, 150, 150),
    Gray160 = rgba(160, 160, 160),
    Gray180 = rgba(180, 180, 180),
    Gray210 = rgba(210, 210, 210),
    Gray240 = rgba(240, 240, 240),
    
    -- Special
    Hyperlink = rgba(90, 170, 255),
    Warn      = rgba(255, 143, 0),
    Error     = rgba(255, 0, 0),
    SelectionBg = rgba(0, 92, 128),
    SelectionStroke = rgba(192, 222, 255),
    CodeBg    = rgba(64, 64, 64),
}

M.EguiLight = {
    -- Grays
    Gray255 = rgba(255, 255, 255),
    Gray248 = rgba(248, 248, 248),
    Gray240 = rgba(240, 240, 240),
    Gray230 = rgba(230, 230, 230),
    Gray220 = rgba(220, 220, 220),
    Gray190 = rgba(190, 190, 190),
    Gray165 = rgba(165, 165, 165),
    Gray160 = rgba(160, 160, 160),
    Gray105 = rgba(105, 105, 105),
    Gray80  = rgba(80, 80, 80),
    Gray60  = rgba(60, 60, 60),
    
    -- Special
    Hyperlink = rgba(0, 155, 255),
    Warn      = rgba(255, 100, 0),
    Error     = rgba(255, 0, 0),
    SelectionBg = rgba(144, 209, 255),
    SelectionStroke = rgba(0, 83, 125),
    CodeBg    = rgba(230, 230, 230),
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