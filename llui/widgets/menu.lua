local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local memory = require("llui.memory")
local kernel = require("llui.kernel")

local M = {}

function M.menu_bar(children_fn)
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            padding = { 4, 1, 4, 1 },
            childGap = 2,
            childAlignment = { y = llay.AlignY.CENTER }
        },
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        border = { width = 1, color = theme.visuals.colors.fg_stroke.border }
    }, children_fn)
end

function M.menu_button(label, children_fn)
    local id = id_sys.get("menu", label)
    local id_num = id_sys.to_number(id)

    -- Menu state (using memory instead of FSM)
    local is_open_key = id_num .. "_is_open"
    local is_open = memory.get_state(is_open_key, false)

    local btn_id = id_sys.get("menu_btn", label)
    local btn_id_num = id_sys.to_number(btn_id)

    -- Use kernel button primitive
    local btn = kernel.button(btn_id_num)

    -- Get element rect for popup positioning
    local rect = llay.get_rect(btn_id_num)
    local btn_rect = {x=0, y=0, width=0, height=0}
    if rect.found then
        btn_rect = rect
    end

    -- Toggle menu on click
    if btn.clicked then
        is_open = not is_open
        memory.set_state(is_open_key, is_open)
    end

    -- Determine visual state
    local visual_state = "inactive"
    if btn.hovered then visual_state = "hovered"
    elseif btn.held then visual_state = "active" end
    if is_open then visual_state = "open" end

    -- Use new flat style API
    local style = theme.interact(visual_state, { enabled = true, focused = false })

    llay.Element({
        id = btn_id,
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        layout = {
            padding = { 8, 2, 8, 2 },
            sizing = { width = "FIT", height = "FIT" }
        }
    }, function()
        llay.Text(label, {
            color = style.text_color,
            fontSize = theme.text_styles.button.size
        })
    end)

    -- Close on outside click
    if is_open and kernel.outside_pressed({btn_id_num, id_num}) then
        is_open = false
        memory.set_state(is_open_key, false)
    end

    -- Check rect width to ensure valid layout before showing popup
    if is_open and btn_rect.width > 0 then
        local r = btn_rect

        llay.Element({
            id = id_sys.get("menu_popup", label),
            layout = {
                sizing = { width = "FIT", height = "FIT" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                padding = 2,
                childGap = 1
            },
            floating = {
                attachTo = llay.FloatingAttachToElement.ROOT,
                zIndex = 30000,
                offset = { x = r.x, y = r.y + r.height + 1 }
            }
        }, function()
            llay.Custom({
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
end

return M
