local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")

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
    local is_open = memory.get_state(id.id, false)
    
    local btn_id = id_sys.get("menu_btn", label)
    local resp = interact.response(btn_id.id)
    
    -- Use theme interact for consistent 5-state styling
    local visuals = theme.interact(resp, { open = is_open })
    
    llay.Element({
        id = btn_id,
        backgroundColor = visuals.bg_fill,
        cornerRadius = visuals.corner_radius,
        layout = {
            padding = { 8, 2, 8, 2 },
            sizing = { width = "FIT", height = "FIT" }
        }
    }, function()
        llay.Text(label, {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.button.size
        })
    end)

    if resp.clicked then
        memory.set_state(id.id, not is_open)
    end
    
    -- Check rect width to ensure valid layout before showing popup
    if is_open and resp.rect.width > 0 then
        local r = resp.rect
        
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
                zIndex = 105,
                offset = { x = r.x, y = r.y + r.height + 1 } -- Position below button
            }
        }, function()
            llay.Custom({
                id = llay.ID_LOCAL("bg"),
                layout = { sizing = { width = "GROW", height = "GROW" } }
            }, function(rect, painter)
                atoms.popup(rect, painter)
            end)
            children_fn()
        end)
    end
end

return M
