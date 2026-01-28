local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")

local M = {}

function M.button(text, options)
    options = options or {}
    local id = id_sys.get("btn", text, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)

    llay.Element({
        id = id,
        backgroundColor = visuals.weak_bg_fill,
        cornerRadius = visuals.corner_radius,
        border = {
            width = visuals.bg_stroke.width,
            color = visuals.bg_stroke.color
        },
        layout = {
            padding = theme.Spacing.button_padding,
            sizing = { width = "FIT", height = "FIT" },
            minDimensions = {
                width = theme.Spacing.interact_size.x,
                height = theme.Spacing.interact_size.y
            }
        }
    }, function()
        local display_text = text
        local sep = string.find(text, "##", 1, true)
        if sep then display_text = string.sub(text, 1, sep - 1) end

        llay.Text(display_text, {
            color = visuals.fg_stroke.color,
            fontSize = theme.Typography.Button.size
        })
    end)

    return resp.clicked
end

function M.checkbox(label, checked, options)
    options = options or {}
    local id = id_sys.get("chk", label, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp, checked)

    llay.Element({
        id = id,
        layout = {
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = theme.Spacing.item_spacing,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Custom({
            id = llay.IDI_LOCAL("box", 0),
            layout = {
                sizing = { width = theme.Spacing.icon_width, height = theme.Spacing.icon_width }
            }
        }, function(rect, painter)
            painter.rect(rect, visuals.bg_fill, visuals.corner_radius)
            painter.border(rect, visuals.bg_stroke.width, visuals.bg_stroke.color)

            if checked then
                local check_color = visuals.fg_stroke.color
                local center = { x = rect.x + rect.width / 2, y = rect.y + rect.height / 2 }
                painter.circle(center, rect.width * 0.3, check_color)
            end
        end)

        llay.Text(label, {
            color = theme.active_theme.widgets.inactive.fg_stroke.color,
            fontSize = theme.Typography.Body.size
        })
    end)

    if resp.clicked then return not checked end
    return checked
end

function M.slider(value, min, max, width, options)
    options = options or {}
    local id = id_sys.get("slider", nil, options.id)

     local resp = interact.response(id.id, options)
     local visuals = theme.interact(resp)
     local s = theme.Spacing
     local EPSILON = 1e-9

    width = width or s.slider_width

    local render_val = math.max(min, math.min(max, value))
    local normalized = (render_val - min) / (max - min)

    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = s.interact_size.y },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("track"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            local center_y = rect.y + rect.height / 2
            local rail_height = 4
            
            local render_x = math.floor(rect.x + 0.5)
            local render_center_y = math.floor(center_y + 0.5)
            local render_rail_y = math.floor(center_y - rail_height / 2 + 0.5)
            local render_handle_x = math.floor(rect.x + (rect.width * normalized) + 0.5)
            
            painter.rect({
                x = render_x,
                y = render_rail_y,
                width = rect.width,
                height = rail_height
            }, theme.active_theme.widgets.inactive.bg_fill, 2)

            local handle_radius = (rect.height * 0.6) / 2
            if visuals.expansion > 0 then
                handle_radius = handle_radius + visuals.expansion
            end

            painter.circle(
                { x = render_handle_x, y = render_center_y },
                handle_radius,
                visuals.fg_stroke.color
            )
        end)
    end)

     if resp.active then
        local mp = _G.raylib.GetMousePosition()
        local rect = resp.rect
        
        if rect.width > 0 then
            local local_x = mp.x - rect.x
            local new_norm = local_x / rect.width
            
            if new_norm < 0 then new_norm = 0 end
            if new_norm > 1 then new_norm = 1 end

             local rawValue = min + new_norm * (max - min)
             local isIntegerRange = (math.abs(max - math.floor(max)) < EPSILON) and (math.abs(min - math.floor(min)) < EPSILON)
             if isIntegerRange then
                 return math.floor(rawValue + 0.5 + EPSILON)
             end
             
             local pixel_pos = rect.x + new_norm * rect.width
             local rounded_pixel = math.floor(pixel_pos + 0.5)
             local pixel_norm = (rounded_pixel - rect.x) / rect.width
             if pixel_norm < 0 then pixel_norm = 0 end
             if pixel_norm > 1 then pixel_norm = 1 end
             local consistent_value = min + pixel_norm * (max - min)
             return consistent_value
        end
     end

    return value
end

function M.panel(options, children_fn)
    options = options or {}
    local p = theme.active_theme
    
    llay.Element({
        id = id_sys.get("panel", nil, options.id),
        backgroundColor = p.panel_fill,
        layout = {
            sizing = options.width and { width = options.width } or { width = "GROW", height = "GROW" },
            padding = {10, 10, 10, 10},
            childGap = 10,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
        }
    }, children_fn)
end

function M.toggle(label, checked, options)
    options = options or {}
    local id = id_sys.get("toggle", label, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)

    llay.Custom({
        id = id,
        layout = { sizing = { width = 40, height = 20 } }
    }, function(rect, painter)
        local bg = checked and theme.active_theme.selection.bg_fill or visuals.weak_bg_fill
        painter.rect(rect, bg, 10)

        local center_y = rect.y + rect.height / 2
        local knob_x = checked and (rect.x + rect.width - 10) or (rect.x + 10)
        local knob_color = visuals.fg_stroke.color

        painter.circle({ x = knob_x, y = center_y }, 8, knob_color)
    end)

    if resp.clicked then checked = not checked end
    return checked
end

return M