local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local pointer_intent = require("llui.behaviors.pointer_intent")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.checkbox(label, checked, options)
    options = options or {}
    local id = id_sys.get("chk", label, options.id)
    local enabled = (options.enabled ~= false)

    -- Get or create FSM
    local fsm_key = id.id .. "_fsm"
    local inst = memory.get_state(fsm_key)
    if not inst then
        inst = fsm.create(pointer_intent)
        memory.set_state(fsm_key, inst)
    end

    -- Handle enable/disable
    if not enabled and inst.state ~= "disabled" then
        fsm.step(inst, "disable", { id = id.id })
    elseif enabled and inst.state == "disabled" then
        fsm.step(inst, "enable", { id = id.id })
    end

    -- Map FSM state to visual response
    local visual_state = "inactive"
    if inst.state == "hot" then visual_state = "hovered"
    elseif inst.state == "active" then visual_state = "active"
    elseif inst.state == "disabled" then visual_state = "noninteractive" end

    -- Handle focus
    local focused = kernel.is_focused(id.id)
    if inst.data.clicked and options.focusable ~= false then
        kernel.set_focus(id.id)
        focused = true
    end

    local spacing = theme.spacing
    local icon_size = spacing.icon_width or 14

    -- Create the element FIRST so hit_test can find it next frame
    llay.Element({
        id = id,
        layout = {
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = spacing.item_spacing.small,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Custom({
            id = llay.IDI_LOCAL("box", 0),
            layout = { sizing = { width = icon_size, height = icon_size } }
        }, function(rect, painter)
            atoms.input_box(rect, painter, checked, false)
            -- Focus ring
            if focused then
                painter.border(rect, 1, theme.selection.stroke.color, 2)
            end
        end)

        llay.Text(label, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.body.size
        })
    end)

    -- NOW get signals and step FSM (element exists in layout now)
    local signals = kernel.get_signals(id.id)
    for sig, _ in pairs(signals) do
        fsm.step(inst, sig, { id = id.id })
    end

    -- Check for click and reset
    local clicked = inst.data.clicked == true
    if clicked then
        inst.data.clicked = false
        return not checked
    end

    return checked
end

return M
