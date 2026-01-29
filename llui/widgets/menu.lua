local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local Component = require("llui.component")
local atoms = require("llui.widgets.atoms")
local pointer_intent = require("llui.behaviors.pointer_intent")
local menu_structure = require("llui.behaviors.menu_structure")
local memory = require("llui.memory")
local fsm = require("llui.fsm")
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

    -- Get or create menu FSM for open/close state
    local menu_fsm_key = id_num .. "_menu_fsm"
    local menu_fsm = memory.get_state(menu_fsm_key)
    if not menu_fsm then
        menu_fsm = fsm.create(menu_structure)
        memory.set_state(menu_fsm_key, menu_fsm)
    end

    -- Get or create button FSM for interaction
    local btn_id = id_sys.get("menu_btn", label)
    local btn_id_num = id_sys.to_number(btn_id)
    local btn_fsm_key = btn_id_num .. "_btn_fsm"
    local btn_fsm = memory.get_state(btn_fsm_key)
    if not btn_fsm then
        btn_fsm = fsm.create(pointer_intent)
        memory.set_state(btn_fsm_key, btn_fsm)
    end

    -- Feed signals to button FSM
    local signals = kernel.get_signals(btn_id_num)
    for sig, _ in pairs(signals) do
        fsm.step(btn_fsm, sig, { id = btn_id_num })
    end

    -- Get element rect for popup positioning
    local data = llay._core.get_element_data(btn_id_num)
    local btn_rect = {x=0, y=0, width=0, height=0}
    if data and data.boundingBox then
        btn_rect = data.boundingBox
    end

    -- Toggle menu on click
    if btn_fsm.data.clicked then
        btn_fsm.data.clicked = false
        if menu_fsm.state == "closed" then
            fsm.step(menu_fsm, "press", { id = id_num })
        else
            fsm.step(menu_fsm, "press", { id = id_num })
        end
    end

    -- Determine visual state
    local visual_state = "inactive"
    if btn_fsm.state == "hot" then visual_state = "hovered"
    elseif btn_fsm.state == "active" then visual_state = "active" end

    if menu_fsm.state == "open" then visual_state = "open" end

    local visuals = theme.visuals_for_state(visual_state)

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

    -- Check rect width to ensure valid layout before showing popup
    if menu_fsm.state == "open" and btn_rect.width > 0 then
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
                atoms.popup(rect, painter)
            end)
            children_fn()
        end)
    end
end

return M
