local M = {}

local function rgba(r, g, b, a)
    return { r, g, b, a or 255 }
end

-- 1. PRIMITIVE SCALES
-- Professional UI scales based on modern design systems (Tailwind/Radix influence)

M.Zinc = {
    [50]  = rgba(250, 250, 250),
    [100] = rgba(244, 244, 245),
    [200] = rgba(228, 228, 231), -- Light Borders
    [300] = rgba(212, 212, 216),
    [400] = rgba(161, 161, 170), -- Disabled Text
    [500] = rgba(113, 113, 122), -- Secondary Text
    [600] = rgba(82, 82, 91),
    [700] = rgba(63, 63, 70),    -- Dark Borders
    [800] = rgba(39, 39, 42),    -- Dark Surfaces (Elevated)
    [900] = rgba(24, 24, 27),    -- Dark Surfaces (Base)
    [950] = rgba(9, 9, 11),      -- Deep Dark
}

M.Neutral = {
    Black = rgba(0, 0, 0),
    White = rgba(255, 255, 255),
    GlassDark = rgba(0, 0, 0, 180),
    GlassLight = rgba(255, 255, 255, 200),
}

M.Accents = {
    -- Professional Blue (Inter/System blue)
    Blue = {
        Base  = rgba(37, 99, 235),   -- Primary Action
        Hover = rgba(29, 78, 216),
        Pale  = rgba(219, 234, 254), -- Selection BG (Light)
        Deep  = rgba(30, 58, 138),   -- Selection BG (Dark)
    },
    -- Semantic Status
    Red = {
        Base = rgba(220, 38, 38),    -- Error/Destructive
        Bg   = rgba(254, 242, 242),
    },
    Green = {
        Base = rgba(22, 163, 74),    -- Success
    },
    Orange = {
        Base = rgba(234, 88, 12),    -- Warning
    }
}

-- 2. SEMANTIC MAPPING (Legacy compatibility + New system)
M.Primitives = {
    Transparent = rgba(0, 0, 0, 0),
    
    -- Expose Zinc as standard grays
    White       = M.Neutral.White,
    Snow        = M.Zinc[50],
    Ghost       = M.Zinc[100],
    Fog         = M.Zinc[200],
    Silver      = M.Zinc[300],
    CoolSlate   = M.Zinc[400],
    Slate       = M.Zinc[600],
    DeepSlate   = M.Zinc[800],
    Midnight    = M.Zinc[950],

    -- Accents
    Blue        = M.Accents.Blue.Base,
    Red         = M.Accents.Red.Base,
    Green       = M.Accents.Green.Base,
    Orange      = M.Accents.Orange.Base,
}

return M
