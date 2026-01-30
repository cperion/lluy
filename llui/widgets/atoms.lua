local llay = require("init")

local M = {}

-- 1. PRIMITIVES (Low-level shape drawing)

-- Shadow now takes explicit shadow_config instead of looking up theme
function M.shadow(rect, painter, radius, shadow_config)
    if not shadow_config then return end
    
    painter.rect({
        x = rect.x + (shadow_config.offset.x or 0),
        y = rect.y + (shadow_config.offset.y or 0),
        width = rect.width,
        height = rect.height
    }, shadow_config.color, radius)
end

-- Molecule: A standardized Popup container
-- Pure function: accepts explicit style instead of looking up theme
function M.popup(rect, painter, style)
    style = style or {}
    local radius = style.corner_radius or 4
    
    if style.shadow then
        M.shadow(rect, painter, radius, style.shadow)
    end
    
    if style.bg_color then
        painter.rect(rect, style.bg_color, radius)
    end
    
    if style.border_width and style.border_width > 0 then
        painter.border(rect, style.border_width, style.border_color, radius)
    end
end

-- 2. ATOMS (Component parts)

-- A generic container frame (Background + Border + Optional Shadow)
-- Pure function: accepts explicit style instead of looking up theme
function M.frame(rect, painter, style)
    style = style or {}
    local radius = style.corner_radius or 0
    
    -- Shadow
    if style.shadow then
        M.shadow(rect, painter, radius, style.shadow)
    end

    -- Background
    if style.bg_color and style.bg_color[4] > 0 then
        painter.rect(rect, style.bg_color, radius)
    end

    -- Border
    if style.border_width and style.border_width > 0 then
        painter.border(rect, style.border_width, style.border_color, radius)
    end
end

-- The interactive thumb/knob/handle
-- Pure function: accepts explicit color instead of looking up theme
function M.thumb(center, radius, painter, color)
    painter.circle(center, radius, color)
end

-- The background track/rail
-- Pure function: accepts explicit colors instead of looking up theme
function M.track(rect, painter, progress, style)
    style = style or {}
    local rail_height = style.height or 4
    local radius = style.radius or rail_height/2
    local center_y = rect.y + rect.height / 2
    
    -- Rail Background
    painter.rect({
        x = rect.x,
        y = center_y - rail_height / 2,
        width = rect.width,
        height = rail_height
    }, style.track_color, radius)

    -- Active Fill
    if progress > 0 then
        local fill_width = rect.width * progress
        -- Clamp to min/max to ensure rounding looks good
        if fill_width < radius*2 then fill_width = radius*2 end 
        if fill_width > rect.width then fill_width = rect.width end

        painter.rect({
            x = rect.x,
            y = center_y - rail_height / 2,
            width = fill_width,
            height = rail_height
        }, style.fill_color, radius)
    end
end

-- Checkbox/Radio input container
-- Pure function: accepts explicit style instead of looking up theme
function M.input_box(rect, painter, checked, is_round, style)
    style = style or {}
    local bg = checked and style.active_color or style.inactive_color
    local border_color = style.border_color
    local min_side = math.min(rect.width, rect.height)
    local radius = is_round and (min_side / 2) or (style.corner_radius or 2)

    if is_round then
        local center = { x = rect.x + rect.width / 2, y = rect.y + rect.height / 2 }
        painter.circle(center, radius, bg)
        
        if style.show_border then
            painter.circle_border(center, radius, style.border_width, border_color)
        end
        
        if checked then
            painter.circle(center, radius * 0.4, style.check_color)
        end
    else
        painter.rect(rect, bg, radius)
        
        if style.show_border then
            painter.border(rect, style.border_width, border_color, radius)
        end
        
        if checked then
            local center = { x = rect.x + rect.width/2, y = rect.y + rect.height/2 }
            local check_w = rect.width * 0.5
            painter.rect({
                x = center.x - check_w/2,
                y = center.y - check_w/2,
                width = check_w,
                height = check_w
            }, style.check_color, radius/2)
        end
    end
end

-- Simple geometric arrow
function M.arrow(center, size, direction, color, painter)
    -- direction: "right", "down"
    local half = size / 2
    local thickness = 1.5
    
    if direction == "down" then
        painter.line({x=center.x-half, y=center.y-half/2}, {x=center.x, y=center.y+half/2}, thickness, color)
        painter.line({x=center.x, y=center.y+half/2}, {x=center.x+half, y=center.y-half/2}, thickness, color)
    else -- right
        painter.line({x=center.x-half/2, y=center.y-half}, {x=center.x+half/2, y=center.y}, thickness, color)
        painter.line({x=center.x+half/2, y=center.y}, {x=center.x-half/2, y=center.y+half}, thickness, color)
    end
end

-- 3. ELEMENT STYLES (Helpers for llay.Element props)
-- These are kept for backward compatibility but now work with the new flat style format

function M.Surface(style)
    style = style or {}
    return {
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        border = {
            width = style.border_width or 0,
            color = style.border_color
        }
    }
end

function M.InputSurface(style)
    style = style or {}
    return {
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        border = {
            width = style.border_width or 1,
            color = style.border_color
        }
    }
end

return M
