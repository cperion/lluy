local M = {}

local font = nil

-- Convert llui color format {r, g, b, a} (0-255) to Love2D format (0-1)
local function to_love_color(c)
    if not c then
        return {1, 0, 1, 1}  -- Magenta for missing color
    end
    local r = (c[1] or 0) / 255
    local g = (c[2] or 0) / 255
    local b = (c[3] or 0) / 255
    local a = (c[4] or 255) / 255
    return {r, g, b, a}
end

function M.set_font(font_path, base_size)
    if font_path and love.filesystem.getInfo(font_path) then
        local size = base_size or 32
        font = love.graphics.newFont(font_path, size)
        if font then
            love.graphics.setFont(font)
        end
    end
    return font
end

function M.get_font()
    return font
end

function M.rect(rect, color, radius)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    -- Pixel snap to avoid blurry edges at fractional positions
    local x = math.floor((rect.x or 0) + 0.5)
    local y = math.floor((rect.y or 0) + 0.5)
    local w = math.max(0, math.floor((rect.width or 0) + 0.5))
    local h = math.max(0, math.floor((rect.height or 0) + 0.5))
    
    if radius and radius > 0 then
        -- Love2D uses rx, ry for rounded corners (quarter of the ellipse width/height)
        -- Convert pixel radius to Love2D's corner radius format
        local rx = math.min(radius, w / 2)
        local ry = math.min(radius, h / 2)
        love.graphics.rectangle("fill", x, y, w, h, rx, ry)
    else
        love.graphics.rectangle("fill", x, y, w, h)
    end
end

function M.border(rect, width, color, radius)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    local line_width = width or 1

    -- Pixel snap to avoid blurry borders at fractional positions
    local inset = line_width * 0.5
    local x = math.floor(((rect.x or 0) + inset) + 0.5)
    local y = math.floor(((rect.y or 0) + inset) + 0.5)
    local w = math.max(0, math.floor(((rect.width or 0) - line_width) + 0.5))
    local h = math.max(0, math.floor(((rect.height or 0) - line_width) + 0.5))
    
    -- Set line width for the border
    love.graphics.setLineWidth(line_width)
    
    local rad = radius
    if rad and rad > 0 then
        rad = math.max(0, rad - inset)
        -- Use rounded rectangle for border
        local rx = math.min(rad, w / 2)
        local ry = math.min(rad, h / 2)
        love.graphics.rectangle("line", x, y, w, h, rx, ry)
    else
        -- Standard rectangle outline
        love.graphics.rectangle("line", x, y, w, h)
    end
    
    -- Reset line width to default
    love.graphics.setLineWidth(1)
end

function M.circle(center, radius, color)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    local cx = center.x or 0
    local cy = center.y or 0
    local r = radius or 0
    
    love.graphics.circle("fill", cx, cy, r)
end

function M.circle_border(center, radius, thickness, color)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    local cx = center.x or 0
    local cy = center.y or 0
    local r = radius or 0
    local line_width = thickness or 1
    
    love.graphics.setLineWidth(line_width)
    love.graphics.circle("line", cx, cy, r)
    love.graphics.setLineWidth(1)
end

function M.line(start_pos, end_pos, thickness, color)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    local x1 = start_pos.x or 0
    local y1 = start_pos.y or 0
    local x2 = end_pos.x or 0
    local y2 = end_pos.y or 0
    local line_width = thickness or 1
    
    love.graphics.setLineWidth(line_width)
    love.graphics.line(x1, y1, x2, y2)
    love.graphics.setLineWidth(1)
end

function M.texture(tex, rect, tint)
    if tex and tex:typeOf("Drawable") then
        local col = to_love_color(tint)
        love.graphics.setColor(col)
        
        local x = rect.x or 0
        local y = rect.y or 0
        local w = rect.width or tex:getWidth()
        local h = rect.height or tex:getHeight()
        
        -- Calculate scale factors
        local scale_x = w / tex:getWidth()
        local scale_y = h / tex:getHeight()
        
        love.graphics.draw(tex, x, y, 0, scale_x, scale_y)
    end
end

function M.text(pos, text_str, size, color)
    local col = to_love_color(color)
    love.graphics.setColor(col)
    
    -- Pixel snap to avoid blurry text at fractional positions
    local x = math.floor((pos.x or 0) + 0.5)
    local y = math.floor((pos.y or 0) + 0.5)
    
    -- Set font if we have one and size differs
    if font then
        local current_font = love.graphics.getFont()
        if current_font ~= font then
            love.graphics.setFont(font)
        end
    end
    
    love.graphics.print(text_str, x, y)
end

-- Measure text dimensions
function M.measure_text(text, size, font_override)
    local f = font_override or font
    if f then
        local width = f:getWidth(text)
        local height = f:getHeight()
        return { width = width, height = height }
    end
    -- Fallback
    return { width = #text * (size * 0.6), height = size }
end

function M.scissor_start(rect)
    local x = rect.x or 0
    local y = rect.y or 0
    local w = math.max(0, rect.width or 0)
    local h = math.max(0, rect.height or 0)
    
    love.graphics.setScissor(x, y, w, h)
end

function M.scissor_end()
    love.graphics.setScissor()
end

return M
