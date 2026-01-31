-- icons.lua
-- A minimalist, modern, and elegant procedural icon pack for Llui.
-- Designed for high-definition rendering with clean lines and proportional geometry.

local M = {}

-- Internal helper for center calculation
local function get_center(rect)
    return { x = rect.x + rect.width / 2, y = rect.y + rect.height / 2 }
end

-- Line thickness helper (default to 1.5 for a "modern hairline" look)
local function get_thick(rect, weight)
    return weight or math.max(1, math.min(rect.width, rect.height) * 0.075)
end

-- =============================================================================
-- ICON DEFINITIONS
-- =============================================================================

M.icons = {
    -- Navigation
    chevron_down = function(r, p, c, w)
        local t = get_thick(r, w)
        local pad = r.width * 0.25
        p.line({x = r.x + pad, y = r.y + r.height * 0.4}, {x = r.x + r.width/2, y = r.y + r.height * 0.7}, t, c)
        p.line({x = r.x + r.width/2, y = r.y + r.height * 0.7}, {x = r.x + r.width - pad, y = r.y + r.height * 0.4}, t, c)
    end,

    chevron_right = function(r, p, c, w)
        local t = get_thick(r, w)
        local pad = r.height * 0.25
        p.line({x = r.x + r.width * 0.4, y = r.y + pad}, {x = r.x + r.width * 0.7, y = r.y + r.height/2}, t, c)
        p.line({x = r.x + r.width * 0.7, y = r.y + r.height/2}, {x = r.x + r.width * 0.4, y = r.y + r.height - pad}, t, c)
    end,

    chevron_up = function(r, p, c, w)
        local t = get_thick(r, w)
        local pad = r.width * 0.25
        p.line({x = r.x + pad, y = r.y + r.height * 0.6}, {x = r.x + r.width/2, y = r.y + r.height * 0.3}, t, c)
        p.line({x = r.x + r.width/2, y = r.y + r.height * 0.3}, {x = r.x + r.width - pad, y = r.y + r.height * 0.6}, t, c)
    end,

    chevron_left = function(r, p, c, w)
        local t = get_thick(r, w)
        local pad = r.height * 0.25
        p.line({x = r.x + r.width * 0.6, y = r.y + pad}, {x = r.x + r.width * 0.3, y = r.y + r.height/2}, t, c)
        p.line({x = r.x + r.width * 0.3, y = r.y + r.height/2}, {x = r.x + r.width * 0.6, y = r.y + r.height - pad}, t, c)
    end,

    -- Common Actions
    plus = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.25
        p.line({x = r.x + r.width/2, y = r.y + m}, {x = r.x + r.width/2, y = r.y + r.height - m}, t, c)
        p.line({x = r.x + m, y = r.y + r.height/2}, {x = r.x + r.width - m, y = r.y + r.height/2}, t, c)
    end,

    minus = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.25
        p.line({x = r.x + m, y = r.y + r.height/2}, {x = r.x + r.width - m, y = r.y + r.height/2}, t, c)
    end,

    close = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.3
        p.line({x = r.x + m, y = r.y + m}, {x = r.x + r.width - m, y = r.y + r.height - m}, t, c)
        p.line({x = r.x + r.width - m, y = r.y + m}, {x = r.x + m, y = r.y + r.height - m}, t, c)
    end,

    check = function(r, p, c, w)
        local t = get_thick(r, w)
        p.line({x = r.x + r.width * 0.25, y = r.y + r.height * 0.5}, {x = r.x + r.width * 0.45, y = r.y + r.height * 0.7}, t, c)
        p.line({x = r.x + r.width * 0.45, y = r.y + r.height * 0.7}, {x = r.x + r.width * 0.8, y = r.y + r.height * 0.25}, t, c)
    end,

    -- Interface elements
    search = function(r, p, c, w)
        local t = get_thick(r, w)
        local ctr = get_center(r)
        local radius = r.width * 0.22
        p.circle_border({x = ctr.x - r.width * 0.05, y = ctr.y - r.height * 0.05}, radius, t, c)
        p.line({x = ctr.x + r.width * 0.1, y = ctr.y + r.height * 0.1}, {x = r.x + r.width * 0.8, y = r.y + r.height * 0.8}, t, c)
    end,

    settings = function(r, p, c, w)
        local t = get_thick(r, w)
        local ctr = get_center(r)
        p.circle_border(ctr, r.width * 0.25, t, c)
        p.circle_border(ctr, r.width * 0.08, t, c)
        -- Teeth
        for i = 0, 7 do
            local angle = i * (math.pi / 4)
            local x1 = ctr.x + math.cos(angle) * (r.width * 0.25)
            local y1 = ctr.y + math.sin(angle) * (r.width * 0.25)
            local x2 = ctr.x + math.cos(angle) * (r.width * 0.38)
            local y2 = ctr.y + math.sin(angle) * (r.width * 0.38)
            p.line({x=x1, y=y1}, {x=x2, y=y2}, t, c)
        end
    end,

    menu = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.2
        local h = r.height
        p.line({x = r.x + m, y = r.y + h * 0.3}, {x = r.x + r.width - m, y = r.y + h * 0.3}, t, c)
        p.line({x = r.x + m, y = r.y + h * 0.5}, {x = r.x + r.width - m, y = r.y + h * 0.5}, t, c)
        p.line({x = r.x + m, y = r.y + h * 0.7}, {x = r.x + r.width - m, y = r.y + h * 0.7}, t, c)
    end,

    more_horizontal = function(r, p, c, w)
        local ctr = get_center(r)
        local dot = r.width * 0.06
        local spc = r.width * 0.22
        p.circle({x = ctr.x - spc, y = ctr.y}, dot, c)
        p.circle({x = ctr.x, y = ctr.y}, dot, c)
        p.circle({x = ctr.x + spc, y = ctr.y}, dot, c)
    end,

    -- Media
    play = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.3
        p.line({x = r.x + m, y = r.y + m}, {x = r.x + r.width - m, y = r.y + r.height / 2}, t, c)
        p.line({x = r.x + r.width - m, y = r.y + r.height / 2}, {x = r.x + m, y = r.y + r.height - m}, t, c)
        p.line({x = r.x + m, y = r.y + r.height - m}, {x = r.x + m, y = r.y + m}, t, c)
    end,

    pause = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.3
        local gap = r.width * 0.12
        p.line({x = r.x + m, y = r.y + m}, {x = r.x + m, y = r.y + r.height - m}, t * 1.5, c)
        p.line({x = r.x + r.width - m, y = r.y + m}, {x = r.x + r.width - m, y = r.y + r.height - m}, t * 1.5, c)
    end,

    -- Folders & Files
    folder = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.2
        -- Main body
        p.rect({x = r.x + m, y = r.y + m * 1.5, width = r.width - m * 2, height = r.height - m * 2.5}, {0,0,0,0}, 2)
        p.border({x = r.x + m, y = r.y + m * 1.5, width = r.width - m * 2, height = r.height - m * 2.5}, t, c, 1)
        -- Tab
        p.line({x = r.x + m, y = r.y + m * 1.5}, {x = r.x + m, y = r.y + m}, t, c)
        p.line({x = r.x + m, y = r.y + m}, {x = r.x + m * 2.5, y = r.y + m}, t, c)
        p.line({x = r.x + m * 2.5, y = r.y + m}, {x = r.x + m * 3, y = r.y + m * 1.5}, t, c)
    end,

    file = function(r, p, c, w)
        local t = get_thick(r, w)
        local mx = r.width * 0.25
        local my = r.height * 0.2
        local fold = r.width * 0.2
        -- Main Outline
        p.line({x = r.x + mx, y = r.y + my}, {x = r.x + r.width - mx - fold, y = r.y + my}, t, c)
        p.line({x = r.x + r.width - mx - fold, y = r.y + my}, {x = r.x + r.width - mx, y = r.y + my + fold}, t, c)
        p.line({x = r.x + r.width - mx, y = r.y + my + fold}, {x = r.x + r.width - mx, y = r.y + r.height - my}, t, c)
        p.line({x = r.x + r.width - mx, y = r.y + r.height - my}, {x = r.x + mx, y = r.y + r.height - my}, t, c)
        p.line({x = r.x + mx, y = r.y + r.height - my}, {x = r.x + mx, y = r.y + my}, t, c)
        -- Fold line
        p.line({x = r.x + r.width - mx - fold, y = r.y + my}, {x = r.x + r.width - mx - fold, y = r.y + my + fold}, t, c)
        p.line({x = r.x + r.width - mx - fold, y = r.y + my + fold}, {x = r.x + r.width - mx, y = r.y + my + fold}, t, c)
    end,

    -- Information
    info = function(r, p, c, w)
        local t = get_thick(r, w)
        local ctr = get_center(r)
        p.circle_border(ctr, r.width * 0.4, t, c)
        p.circle({x = ctr.x, y = ctr.y - r.height * 0.18}, t * 0.6, c)
        p.line({x = ctr.x, y = ctr.y - r.height * 0.05}, {x = ctr.x, y = ctr.y + r.height * 0.22}, t, c)
    end,

    help = function(r, p, c, w)
        local t = get_thick(r, w)
        local ctr = get_center(r)
        p.circle_border(ctr, r.width * 0.4, t, c)
        -- Question mark curve simplified
        local top = ctr.y - r.height * 0.2
        p.line({x = ctr.x - r.width * 0.12, y = top}, {x = ctr.x + r.width * 0.12, y = top}, t, c)
        p.line({x = ctr.x + r.width * 0.12, y = top}, {x = ctr.x + r.width * 0.12, y = ctr.y}, t, c)
        p.line({x = ctr.x + r.width * 0.12, y = ctr.y}, {x = ctr.x, y = ctr.y}, t, c)
        p.line({x = ctr.x, y = ctr.y}, {x = ctr.x, y = ctr.y + r.height * 0.1}, t, c)
        p.circle({x = ctr.x, y = ctr.y + r.height * 0.22}, t * 0.6, c)
    end,

    trash = function(r, p, c, w)
        local t = get_thick(r, w)
        local m = r.width * 0.25
        local ty = r.y + r.height * 0.3
        -- Lid
        p.line({x = r.x + m - 5, y = ty}, {x = r.x + r.width - m + 5, y = ty}, t, c)
        p.line({x = r.x + r.width/2 - 5, y = ty - 4}, {x = r.x + r.width/2 + 5, y = ty - 4}, t, c)
        -- Can
        p.line({x = r.x + m, y = ty}, {x = r.x + m + 3, y = r.y + r.height - m}, t, c)
        p.line({x = r.x + r.width - m, y = ty}, {x = r.x + r.width - m - 3, y = r.y + r.height - m}, t, c)
        p.line({x = r.x + m + 3, y = r.y + r.height - m}, {x = r.x + r.width - m - 3, y = r.y + r.height - m}, t, c)
    end,

    user = function(r, p, c, w)
        local t = get_thick(r, w)
        local ctr = get_center(r)
        -- Head
        p.circle_border({x = ctr.x, y = ctr.y - r.height * 0.15}, r.width * 0.15, t, c)
        -- Body/Shoulders
        local sy = ctr.y + r.height * 0.1
        p.line({x = ctr.x - r.width * 0.3, y = r.y + r.height - r.height * 0.2}, {x = ctr.x - r.width * 0.25, y = sy}, t, c)
        p.line({x = ctr.x - r.width * 0.25, y = sy}, {x = ctr.x + r.width * 0.25, y = sy}, t, c)
        p.line({x = ctr.x + r.width * 0.25, y = sy}, {x = ctr.x + r.width * 0.3, y = r.y + r.height - r.height * 0.2}, t, c)
    end,
}

-- =============================================================================
-- PUBLIC API
-- =============================================================================

--- Draws an icon by name within the given rect.
-- @param name string The name of the icon (e.g., "chevron_down", "search")
-- @param rect table {x, y, width, height}
-- @param painter table The Llui painter object
-- @param color table {r, g, b, a}
-- @param thickness number (optional) Explicit line thickness
function M.draw(name, rect, painter, color, thickness)
    local draw_fn = M.icons[name]
    if draw_fn then
        draw_fn(rect, painter, color, thickness)
    else
        -- Fallback: Draw a small '?' or generic box if icon missing
        painter.border(rect, 1, color or {255, 0, 0, 255})
    end
end

return M
