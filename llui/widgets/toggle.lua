local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local pointer_intent = require("llui.behaviors.pointer_intent")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.toggle(label, checked, options)
    options = options or {}
    local id = id_sys.get("toggle", label, options.id)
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

    -- Feed kernel signals to FSM
    local signals = kernel.get_signals(id.id)
    for sig, _ in pairs(signals) do
        fsm.step(inst, sig, { id = id.id })
    end

    -- Handle focus
    local focused = kernel.is_focused(id.id)
    if inst.data.clicked and options.focusable ~= false then
        kernel.set_focus(id.id)
        focused = true
    end

    llay.Custom({
        id = id,
        layout = { sizing = { width = 32, height = 16 } }
    }, function(rect, painter)
        atoms.track(rect, painter, checked and 1 or 0, { height = rect.height, radius = rect.height / 2 })

        local center_y = rect.y + rect.height / 2
        local radius = rect.height / 2
        local knob_radius = radius - 2
        local knob_x = checked and (rect.x + rect.width - radius) or (rect.x + radius)

        painter.circle({ x = knob_x, y = center_y }, knob_radius, theme.visuals.colors.bg_fill.primary)

        -- Focus ring
        if focused then
            painter.border(rect, 1, theme.selection.stroke.color, rect.height / 2)
        end
    end)

    -- Check for click
    local clicked = inst.data.clicked == true
    if clicked then
        inst.data.clicked = false
        checked = not checked
    end

    -- Keyboard toggle when focused (use kernel)
    if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
        checked = not checked
    end

    return checked
end

return M
