local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")

local M = {}

function M.button(text, options)
    options = options or {}
    local id = options.id or text

    local resp = interact.response(id, options)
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
        llay.Text(text, {
            color = visuals.fg_stroke.color,
            fontSize = theme.Typography.Button.size
        })
    end)

    return resp.clicked
end

function M.checkbox(label, checked, options)
    options = options or {}
    local id = options.id or ("chk_" .. label)

    local resp = interact.response(id, options)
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
    local id = options.id
    if not id then
        id = "slider_" .. tostring(min) .. "_" .. tostring(max)
    end

    local resp = interact.response(id, options)
    local visuals = theme.interact(resp)
    local s = theme.Spacing

    if value < min then value = min end
    if value > max then value = max end

    local normalized = (value - min) / (max - min)

    width = width or s.slider_width

    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = s.interact_size.y },
            padding = { 0, 0, 0, 0 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("paint"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            local center_y = rect.y + rect.height / 2

            local rail_height = 4
            local rail_rect = {
                x = rect.x,
                y = center_y - rail_height / 2,
                width = rect.width,
                height = rail_height
            }
            painter.rect(rail_rect, theme.active_theme.widgets.inactive.bg_fill, 2)

            local handle_radius = (rect.height * 0.6) / 2
            if visuals.expansion > 0 then
                handle_radius = handle_radius + visuals.expansion
            end

            local handle_x = rect.x + (rect.width * normalized)

            painter.circle(
                { x = handle_x, y = center_y },
                handle_radius,
                visuals.fg_stroke.color
            )
        end)
    end)

    if resp.active then
        local mp = _G.raylib.GetMousePosition()
        local data = llay.get_element_data(id)
        if data and data.boundingBox then
            local rect = data.boundingBox
            local local_x = mp.x - rect.x
            local new_norm = local_x / rect.width
            if new_norm < 0 then new_norm = 0 end
            if new_norm > 1 then new_norm = 1 end
            return min + new_norm * (max - min)
        end
    end

    return value
end

function M.toggle(id, checked, options)
    options = options or {}

    local resp = interact.response(id, options)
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
