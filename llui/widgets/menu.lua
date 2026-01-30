local layout = require("llui.layout")
local llay = require("init")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local state = require("llui.state")
local interact = require("llui.interact")

local M = {}

function M.menu_bar(children_fn)
    local s = theme.spacing
    layout.element({
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT,
            padding = { s.padding.xs, s._1, s.padding.xs, s._1 },
            childGap = s._1,
            childAlignment = { y = layout.AlignY.CENTER }
        },
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        border = { width = 1, color = theme.visuals.colors.fg_stroke.border }
    }, children_fn)
end

function M.menu_button(label, children_fn)
    local id = interact.create_id(label, {id = "menu_" .. (label or "")})

    -- Menu state
    local is_open_key = interact._get_key(id) .. "_is_open"
    local is_open = state.persistent(is_open_key, false)

    local btn_id = interact.create_id(label, {id = "menu_btn_" .. (label or "")})

    -- Unified area() primitive with bubbling
    local resp = interact.check(btn_id)

    -- Get element rect for popup positioning
    local btn_rect = layout.get_rect(btn_id)

    -- Toggle menu on click
    if resp.clicked then
        is_open = not is_open
        state.set_persistent(is_open_key, is_open)
    end

    -- Visual state
    local visual_state = "inactive"
    if resp.hovered then visual_state = "hovered"
    elseif resp.active then visual_state = "active" end
    if is_open then visual_state = "open" end

    local style = theme.interact(visual_state, { enabled = true, focused = false })

    local s = theme.spacing

    layout.element({
        id = btn_id,
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        layout = {
            padding = { s.padding.sm, s.padding.xs, s.padding.sm, s.padding.xs },
            sizing = { width = "FIT", height = "FIT" }
        }
    }, function()
        layout.text(label, {
            color = style.text_color,
            fontSize = theme.text_styles.button.size
        })
    end)

    -- Close on outside click
    if is_open and interact.pressed_outside({btn_id, id}) then
        is_open = false
        state.set_persistent(is_open_key, false)
    end

    -- Popup
    if is_open and btn_rect.found and btn_rect.width > 0 then
        local r = btn_rect

        layout.element({
            id = id,
            layout = {
                sizing = { width = "FIT", height = "FIT" },
                layoutDirection = layout.LayoutDirection.TOP_TO_BOTTOM,
                padding = s.padding.xs,
                childGap = s._1
            },
            floating = {
                zIndex = 30000,
                offset = { x = r.x, y = r.y + r.height + s._1 }
            }
        }, function()
            layout.custom({
                id = llay.ID_LOCAL("bg"),
                layout = { sizing = { width = "GROW", height = "GROW" } }
            }, function(rect, painter)
                atoms.popup(rect, painter, {
                    bg_color = theme.visuals.colors.bg_fill.primary,
                    border_color = theme.visuals.colors.fg_stroke.border,
                    border_width = 1,
                    corner_radius = theme.visuals.corner_radius.small
                })
            end)
            children_fn()
        end)
    end

    return id
end

return M
