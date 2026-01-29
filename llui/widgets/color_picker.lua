local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local atoms = require("llui.widgets.atoms")
local fsm = require("llui.fsm")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local pointer_intent = require("llui.behaviors.pointer_intent")

local M = {}

function M.color_picker(color, options)
    options = options or {}
    local id = id_sys.get("color_picker", nil, options.id)
    local size = options.size or 20

    -- Get or create FSM
    local fsm_key = id.id .. "_fsm"
    local inst = memory.get_state(fsm_key)
    if not inst then
        inst = fsm.create(pointer_intent)
        memory.set_state(fsm_key, inst)
    end

    -- Feed kernel signals to FSM
    local signals = kernel.get_signals(id.id)
    for sig, _ in pairs(signals) do
        fsm.step(inst, sig, { id = id.id })
    end

    -- Determine visual state
    local hovered = (inst.state == "hot" or inst.state == "active")

    llay.Custom({
        id = id,
        layout = { sizing = { width = size, height = size } }
    }, function(rect, painter)
        -- Checkerboard background (simulated)
        painter.rect(rect, {200, 200, 200, 255}, theme.visuals.corner_radius.tiny)

        -- Color
        painter.rect(rect, color, theme.visuals.corner_radius.tiny)

        -- Border
        local border_col = hovered and theme.visuals.colors.midnight or theme.visuals.colors.fg_stroke.border
        painter.border(rect, 1, border_col)
    end)

    -- Check for click
    local clicked = inst.data.clicked == true
    if clicked then
        inst.data.clicked = false
        -- Placeholder for picking logic
        return color, true
    end

    return color, false
end

return M
