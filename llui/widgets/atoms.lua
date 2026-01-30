local llay = require("init")
local theme = require("llui.design.theme")

local M = {}

-- 1. PRIMITIVES (Low-level shape drawing)

function M.shadow(rect, painter, radius, shadow_token)
    if not shadow_token then return end
    local s = shadow_token
    
    -- Simple hard shadow as requested
    painter.rect({
        x = rect.x + s.offset.x,
        y = rect.y + s.offset.y,
        width = rect.width,
        height = rect.height
    }, s.color, radius)
end

-- Molecule: A standardized Popup container
function M.popup(rect, painter, options)
    options = options or {}
    local radius = options.radius or theme.visuals.corner_radius.small
    
    M.shadow(rect, painter, radius, theme.visuals.shadows.medium)
    painter.rect(rect, theme.visuals.colors.bg_fill.primary, radius)
    painter.border(rect, 1, theme.visuals.colors.fg_stroke.border, radius)
end

-- 2. ATOMS (Component parts)

-- A generic container frame (Background + Border + Optional Shadow)
function M.frame(rect, painter, style, options)
    options = options or {}
    local radius = style.corner_radius or theme.visuals.corner_radius.small
    
    -- Shadow
    if options.shadow then
        M.shadow(rect, painter, radius, options.shadow)
    end

    -- Background
    if style.bg_fill and style.bg_fill[4] > 0 then
        painter.rect(rect, style.bg_fill, radius)
    end

    -- Border
    local border = style.bg_stroke or style.fg_stroke -- Fallback logic depending on style object
    if options.border_color then 
        border = { width = 1, color = options.border_color }
    end
    
    if border and border.width > 0 then
        painter.border(rect, border.width, border.color, radius)
    end
end

-- The interactive thumb/knob/handle
function M.thumb(center, radius, painter, options)
    options = options or {}
    
    -- Fill with icon color (Gray140) or similar high contrast
    painter.circle(center, radius, theme.visuals.colors.fg_stroke.icon)
    
    -- Border (optional, maybe not needed if filled with contrast)
    -- painter.circle_border(center, radius, 1, theme.visuals.colors.fg_stroke.border)
end

-- The background track/rail
function M.track(rect, painter, progress, options)
    options = options or {}
    local rail_height = options.height or 4
    local radius = options.radius or rail_height/2
    local center_y = rect.y + rect.height / 2
    
    -- Rail Background
    painter.rect({
        x = rect.x,
        y = center_y - rail_height / 2,
        width = rect.width,
        height = rail_height
    }, theme.visuals.colors.bg_fill.track, radius)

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
        }, theme.selection.bg_fill, radius)
    end
end

-- Checkbox/Radio input container
function M.input_box(rect, painter, checked, is_round)
    -- Unchecked: Gray60 (button), Checked: SelectionBg
    local bg = checked and theme.visuals.colors.midnight or theme.visuals.colors.bg_fill.button
    local border_color = checked and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border
    local min_side = math.min(rect.width, rect.height)
    local radius = is_round and (min_side / 2) or theme.visuals.corner_radius.tiny

    if is_round then
        local center = { x = rect.x + rect.width / 2, y = rect.y + rect.height / 2 }
        painter.circle(center, radius, bg)
        if not checked then
            -- Optional border for unchecked if needed, but Gray60 is visible on Gray27
            -- painter.circle_border(center, radius, 1, border_color)
        end
        if checked then
            painter.circle(center, radius * 0.4, theme.visuals.colors.bg_fill.primary) -- Dot is Gray27 (Window) or White? egui uses White or bg color.
            -- Let's use White for the dot/check
            painter.circle(center, radius * 0.4, {255, 255, 255, 255})
        end
    else
        painter.rect(rect, bg, radius)
        if not checked then
            -- painter.border(rect, 1, border_color, radius)
        end
        if checked then
            local center = { x = rect.x + rect.width/2, y = rect.y + rect.height/2 }
            local check_w = rect.width * 0.5
            -- White checkmark
            painter.rect({
                x = center.x - check_w/2,
                y = center.y - check_w/2,
                width = check_w,
                height = check_w
            }, {255, 255, 255, 255}, radius/2)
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

function M.Surface(options)
    options = options or {}
    local visuals = options.visuals or theme.widgets.inactive
    return {
        backgroundColor = visuals.bg_fill,
        cornerRadius = visuals.corner_radius,
        border = {
            width = visuals.bg_stroke.width,
            color = visuals.bg_stroke.color
        }
    }
end

function M.InputSurface(is_focused)
    return {
        backgroundColor = theme.visuals.colors.bg_fill.input,
        cornerRadius = theme.visuals.corner_radius.tiny,
        border = {
            width = 1,
            color = is_focused and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border
        }
    }
end

return M
