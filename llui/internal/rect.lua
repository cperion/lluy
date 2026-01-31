local M = {}

function M.from_pos_size(pos, size)
    return {
        x = pos.x,
        y = pos.y,
        width = size.width,
        height = size.height
    }
end

function M.expand(rect, margin)
    return {
        x = rect.x - margin,
        y = rect.y - margin,
        width = rect.width + margin * 2,
        height = rect.height + margin * 2
    }
end

function M.contains(rect, px, py)
    return px >= rect.x and px <= (rect.x + rect.width)
       and py >= rect.y and py <= (rect.y + rect.height)
end

function M.clamp(v, lo, hi)
    if lo and v < lo then return lo end
    if hi and v > hi then return hi end
    return v
end

return M
