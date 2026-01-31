local M = {}

function M.clamp(v, lo, hi)
    if lo ~= nil and v < lo then return lo end
    if hi ~= nil and v > hi then return hi end
    return v
end

function M.lerp(a, b, t)
    return a + (b - a) * t
end

function M.rect(x, y, w, h)
    return { x = x, y = y, width = w, height = h }
end

function M.point_in_rect(px, py, r)
    return px >= r.x and px <= (r.x + r.width) and py >= r.y and py <= (r.y + r.height)
end

function M.rect_intersects(a, b)
    return not (
        (a.x + a.width) < b.x
        or (b.x + b.width) < a.x
        or (a.y + a.height) < b.y
        or (b.y + b.height) < a.y
    )
end

function M.dist2(ax, ay, bx, by)
    local dx = ax - bx
    local dy = ay - by
    return dx * dx + dy * dy
end

function M.bezier3(p0, p1, p2, p3, t)
    local u = 1 - t
    local tt = t * t
    local uu = u * u
    local uuu = uu * u
    local ttt = tt * t

    return {
        x = uuu * p0.x + 3 * uu * t * p1.x + 3 * u * tt * p2.x + ttt * p3.x,
        y = uuu * p0.y + 3 * uu * t * p1.y + 3 * u * tt * p2.y + ttt * p3.y,
    }
end

return M

