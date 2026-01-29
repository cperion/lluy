local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local pointer_intent = require("llui.behaviors.pointer_intent")

local M = {}

function M.selectable(label, selected, options)
    options = options or {}
    local id = id_sys.get("sel", label, options.id)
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
    elseif not enabled then visual_state = "noninteractive" end

    local visuals = theme.visuals_for_state(visual_state, selected)

    -- Only draw background if selected or hovered/active (like egui)
    local bg_color = (selected or inst.state == "hot" or inst.state == "active") and visuals.weak_bg_fill or theme.visuals.colors.transparent

    -- Handle focus
    local focused = kernel.is_focused(id.id)
    if inst.data.clicked and options.focusable ~= false then
        kernel.set_focus(id.id)
        focused = true
    end

    -- Create element FIRST
    llay.Element({
        id = id,
        backgroundColor = bg_color,
        cornerRadius = visuals.corner_radius,
        border = focused and {
            width = 1,
            color = theme.selection.stroke.color
        } or nil,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            padding = { 6, 2, 6, 2 }
        }
    }, function()
        llay.Text(label, {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.body.size
        })
    end)

    -- NOW get signals and step FSM (element exists in layout now)
    local signals = kernel.get_signals(id.id)
    for sig, _ in pairs(signals) do
        fsm.step(inst, sig, { id = id.id })
    end

    -- Check for click
    local clicked = inst.data.clicked == true
    if clicked then
        inst.data.clicked = false
        return true
    end

    -- Keyboard selection when focused (use kernel)
    if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
        return true
    end

    return selected
end

return M
