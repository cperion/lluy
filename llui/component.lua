local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local fsm = require("llui.fsm")
local kernel = require("llui.kernel")

local M = {}

-- Creates a new Component class
-- name: string (e.g. "button")
-- behavior: FSM definition (e.g. pointer_intent)
-- render_fn: function(context) -> result
function M.create(name, behavior)
    return {
        name = name,
        behavior = behavior,

        -- The main render function called by the user
        render = function(self, label, options)
            options = options or {}

            -- 1. Identity
            -- Get the ID object (C struct) from id system
            local id_obj = id_sys.get(self.name, label, options.id)
            -- Extract the numeric ID for kernel/memory use
            local id_num = id_sys.to_number(id_obj)

            -- 2. Logic (FSM & Kernel)
            local fsm_key = id_num .. "_fsm"
            local inst = memory.get_state(fsm_key)

            if not inst then
                inst = fsm.create(self.behavior)
                memory.set_state(fsm_key, inst)
            end

            -- Pump signals
            local signals = kernel.get_signals(id_num)
            for sig, _ in pairs(signals) do
                fsm.step(inst, sig, { id = id_num })
            end

            -- Handle Focus
            local focused = kernel.is_focused(id_num)
            if inst.data.clicked and options.focusable ~= false then
                kernel.set_focus(id_num)
                focused = true
            end

            -- Enable/Disable
            local enabled = (options.enabled ~= false)
            if not enabled and inst.state ~= "disabled" then
                fsm.step(inst, "disable", { id = id_num })
            elseif enabled and inst.state == "disabled" then
                fsm.step(inst, "enable", { id = id_num })
            end

            -- 3. Visual State Mapping
            local visual_state = "inactive"
            if inst.state == "hot" or signals.hover then visual_state = "hovered" end
            if inst.state == "active" or inst.state == "dragging" then visual_state = "active" end
            if not enabled then visual_state = "noninteractive" end
            if options.selected then visual_state = "active" end -- Override

            local visuals = theme.visuals_for_state(visual_state, options.selected)
            local border_color = focused and theme.selection.stroke.color or visuals.bg_stroke.color

            -- 4. Context for Renderer
            local ctx = {
                id = id_obj,      -- Passed to Llay (Struct)
                id_num = id_num,  -- Passed to Kernel (Number)

                label = label,
                options = options,

                -- State
                state = inst.state,
                signals = signals,
                focused = focused,
                enabled = enabled,
                clicked = inst.data.clicked,
                data = inst.data, -- Raw FSM data (drag delta, etc)

                -- Styling
                visuals = visuals,
                border_color = border_color,
                spacing = theme.spacing
            }

            -- 5. Render
            local result = self.render_impl(ctx)

            -- 6. Cleanup
            if inst.data.clicked then
                inst.data.clicked = false
            end
            kernel.set_last_item(id_num)

            return result
        end
    }
end

return M
