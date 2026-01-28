local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

local temp_color = ffi.new("Color", { r = 0, g = 0, b = 0, a = 0 })
local temp_rect = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })

local function to_rl(c)
    if not c then
        temp_color.r = 255; temp_color.g = 0; temp_color.b = 255; temp_color.a = 255
        return temp_color
    end
    temp_color.r = c[1] or c.r or 0
    temp_color.g = c[2] or c.g or 0
    temp_color.b = c[3] or c.b or 0
    temp_color.a = c[4] or c.a or 255
    return temp_color
end

function M.rect(rect, color, radius)
    temp_rect.x = rect.x
    temp_rect.y = rect.y
    temp_rect.width = rect.width
    temp_rect.height = rect.height
    local col = to_rl(color)

    if radius and radius > 0 then
        local roundness = radius / math.min(rect.width, rect.height)
        raylib.DrawRectangleRounded(temp_rect, roundness, 8, col)
    else
        raylib.DrawRectangleRec(temp_rect, col)
    end
end

function M.border(rect, width, color)
    temp_rect.x = rect.x
    temp_rect.y = rect.y
    temp_rect.width = rect.width
    temp_rect.height = rect.height
    raylib.DrawRectangleLinesEx(temp_rect, width, to_rl(color))
end

function M.circle(center, radius, color)
    raylib.DrawCircle(center.x, center.y, radius, to_rl(color))
end

function M.text(pos, text, size, color)
    raylib.DrawText(text, pos.x, pos.y, size, to_rl(color))
end

function M.scissor_start(rect)
    raylib.BeginScissorMode(rect.x, rect.y, rect.width, rect.height)
end

function M.scissor_end()
    raylib.EndScissorMode()
end

return M