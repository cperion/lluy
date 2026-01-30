local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

local font = nil
local temp_color = ffi.new("Color", { r = 0, g = 0, b = 0, a = 0 })
local temp_rect = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })

local _rect_cache = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })
local _pixel_rect_cache = ffi.new("Rectangle", { x = 0, y = 0, width = 0, height = 0 })

local function to_rect(rect)
    _rect_cache.x = rect.x
    _rect_cache.y = rect.y
    _rect_cache.width = math.max(0, rect.width)
    _rect_cache.height = math.max(0, rect.height)
    return _rect_cache
end

local function to_pixel_rect(rect)
    _pixel_rect_cache.x = math.floor((rect.x or 0) + 0.5)
    _pixel_rect_cache.y = math.floor((rect.y or 0) + 0.5)
    _pixel_rect_cache.width = math.max(0, math.floor((rect.width or 0) + 0.5))
    _pixel_rect_cache.height = math.max(0, math.floor((rect.height or 0) + 0.5))
    return _pixel_rect_cache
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
    local r = to_rect(rect)
    local col = to_rl(color)

    if radius and radius > 0 then
        -- Use DrawRectangleRounded when we have a radius (matches the border)
        -- Raylib roundness is 0.0-1.0, where 1.0 is a perfect semi-circle (radius = min_side / 2)
        local min_side = math.min(r.width, r.height)
        if min_side > 0 then
            local roundness = (radius * 2) / min_side
            if roundness > 1.0 then roundness = 1.0 end
            raylib.DrawRectangleRounded(r, roundness, 8, col)
        else
             raylib.DrawRectangleRec(r, col)
        end
    else
        raylib.DrawRectangleRec(r, col)
    end
end

function M.border(rect, width, color, radius)
    local bw = width or 1
    local col = to_rl(color)
    -- Calculate desired visual width (thicker for better visibility)
    local visual_width = math.max(2.5, bw * 1.8)
    
    -- For borders: DrawRectangleRoundedLinesEx extends OUTWARD from the rect
    -- So we use the exact same rect as the fill
    local rr = {
        x = rect.x or 0,
        y = rect.y or 0,
        width = rect.width or 0,
        height = rect.height or 0
    }
    
    local rad = radius
    if rad and rad > 0 then
        local min_side = math.min(rr.width, rr.height)
        if min_side > 0 then
            local roundness = (rad * 2) / min_side
            if roundness > 1.0 then roundness = 1.0 end
            -- Draw thick rounded border using the lineThick parameter (4th param in raylua)
            raylib.DrawRectangleRoundedLines(rr, roundness, 32, visual_width, col)
        else
            raylib.DrawRectangleLinesEx(rr, visual_width, col)
        end
    else
        -- Non-rounded: Use DrawRectangleLinesEx for thick borders
        raylib.DrawRectangleLinesEx(rr, visual_width, col)
    end
end

function M.circle(center, radius, color)
    if raylib.DrawCircleV then
        raylib.DrawCircleV({ x = center.x, y = center.y }, radius, to_rl(color))
    else
        raylib.DrawCircle(center.x, center.y, radius, to_rl(color))
    end
end

function M.circle_border(center, radius, thickness, color)
    if raylib.DrawCircleLinesV then
        raylib.DrawCircleLinesV({ x = center.x, y = center.y }, radius, to_rl(color))
    else
        raylib.DrawCircleLines(center.x, center.y, radius, to_rl(color))
    end
end

function M.line(start_pos, end_pos, thickness, color)
    raylib.DrawLineEx(start_pos, end_pos, thickness or 1, to_rl(color))
end

function M.texture(tex, rect, tint)
    if tex then
        local r = to_rect(rect)
        local col = to_rl(tint)
        local source = ffi.new("Rectangle", {x=0, y=0, width=tex.width, height=tex.height})
        raylib.DrawTexturePro(tex, source, r, {x=0,y=0}, 0, col)
    end
end

local function get_vertical_centering_offset(text)
    if not font or font.texture.id == 0 or not text or #text == 0 then return 0 end
    
    -- We need to inspect the glyphs to find the visual bounding box
    local min_y = 10000
    local max_y = -10000
    local found = false
    
    for i = 1, #text do
        local b = string.byte(text, i)
        -- Support basic ASCII range for centering calculation
        -- (Complex scripts might need full UTF-8 decoding)
        if b > 32 then 
            local idx = raylib.GetGlyphIndex(font, b)
            if idx >= 0 then
                local g = font.glyphs[idx]
                local r = font.recs[idx]
                
                local top = g.offsetY
                local bottom = top + r.height
                
                if top < min_y then min_y = top end
                if bottom > max_y then max_y = bottom end
                found = true
            end
        end
    end
    
    if not found then return 0 end
    
    -- Calculate how much to shift to align the visual center with the line height center
    -- Expected line height is baseSize (which layout used)
    local visual_center = min_y + (max_y - min_y) / 2
    local line_center = font.baseSize / 2
    
    -- Positive offset pushes text down
    return line_center - visual_center
end

function M.text(pos, text, size, color)
    local px = pos.x
    local py = pos.y
    local col = to_rl(color)

    if font and font.texture.id > 0 then
        -- DISABLED: Text centering offset removed for testing alignment
        -- local scale = size / font.baseSize
        -- local offset = get_vertical_centering_offset(text) * scale
        -- py = py + offset
        
        raylib.DrawTextEx(font, text, {x=px, y=py}, size, 0, col)
    else
        raylib.DrawText(text, px, py, size, col)
    end
end

-- Measure text dimensions
function M.measure_text(text, size, font_override)
    local f = font_override or font
    if f and f.texture.id > 0 then
        local m = raylib.MeasureTextEx(f, text, size, 0)
        return { width = m.x, height = m.y }
    end
    -- Fallback
    return { width = #text * (size * 0.6), height = size }
end

function M.scissor_start(rect)
    local r = to_rect(rect)
    raylib.BeginScissorMode(r.x, r.y, r.width, r.height)
end

function M.scissor_end()
    raylib.EndScissorMode()
end

return M
