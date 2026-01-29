local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local pointer_intent = require("llui.behaviors.pointer_intent")

local M = {}

-- Helper to extract label text from "Label##ID" format
local function split_label(text)
    local sep = string.find(text, "##", 1, true)
    if sep then
        return string.sub(text, 1, sep - 1)
    end
    return text
end

function M.button(text, options)
    options = options or {}
    local id = id_sys.get("btn", text, options.id)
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

    local visuals = theme.visuals_for_state(visual_state)
    local spacing = theme.spacing

    -- Handle focus
    local focused = kernel.is_focused(id.id)
    if inst.data.clicked and options.focusable ~= false then
        kernel.set_focus(id.id)
        focused = true
    end

    local border_color = focused and theme.selection.stroke.color or visuals.bg_stroke.color

    -- Create the element FIRST so hit_test can find it next frame
    llay.Element({
        id = id,
        backgroundColor = visuals.bg_fill,
        cornerRadius = visuals.corner_radius,
        border = {
            width = visuals.bg_stroke.width,
            color = border_color
        },
        layout = {
            padding = {
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical,
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical
            },
            sizing = { width = options.width or "FIT", height = "FIT" },
            minDimensions = {
                width = spacing.interact_size.minimum.x,
                height = spacing.interact_size.minimum.y
            },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(split_label(text), {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.button.size,
            fontWeight = theme.text_styles.button.weight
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
    end

    return clicked
end

return M
