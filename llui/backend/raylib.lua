local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

local font = nil
local temp_color = ffi.new("Color", { r = 0, g = 0, b = 0, a = 0 })
local temp_rect = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })

local _int_rect_cache = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })

local function to_int_rect(rect)
    _int_rect_cache.x = tonumber(ffi.cast("int", rect.x + 0.5))
    _int_rect_cache.y = tonumber(ffi.cast("int", rect.y + 0.5))
    _int_rect_cache.width = math.max(0, tonumber(ffi.cast("int", rect.width + 0.5)))
    _int_rect_cache.height = math.max(0, tonumber(ffi.cast("int", rect.height + 0.5)))
    return _int_rect_cache
end

function M.set_font(font_path, base_size)
    if font_path and raylib.FileExists(font_path) then
        local size = base_size or 32
        font = raylib.LoadFontEx(font_path, size, nil, 0)
        if font and font.texture.id > 0 then
            raylib.SetTextureFilter(font.texture, raylib.TEXTURE_FILTER_BILINEAR)
        end
    end
    return font
end

function M.get_font()
    return font
end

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
    local r = to_int_rect(rect)
    local col = to_rl(color)

    if radius and radius > 0 then
        local roundness = radius / math.min(r.width, r.height)
        raylib.DrawRectangleRounded(r, roundness, 8, col)
    else
        raylib.DrawRectangleRec(r, col)
    end
end

function M.border(rect, width, color)
    local r = to_int_rect(rect)
    raylib.DrawRectangleLinesEx(r, width, to_rl(color))
end

function M.circle(center, radius, color)
    local cx = tonumber(ffi.cast("int", center.x + 0.5))
    local cy = tonumber(ffi.cast("int", center.y + 0.5))
    raylib.DrawCircle(cx, cy, radius, to_rl(color))
end

function M.text(pos, text, size, color)
    local px = tonumber(ffi.cast("int", pos.x + 0.5))
    local py = tonumber(ffi.cast("int", pos.y + 0.5))
    local col = to_rl(color)

    if font and font.texture.id > 0 then
        raylib.DrawTextEx(font, text, {x=px, y=py}, size, 0, col)
    else
        raylib.DrawText(text, px, py, size, col)
    end
end

function M.scissor_start(rect)
    local r = to_int_rect(rect)
    raylib.BeginScissorMode(r.x, r.y, r.width, r.height)
end

function M.scissor_end()
    raylib.EndScissorMode()
end

return M