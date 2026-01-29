-- WindowManager FSM
-- Used by: Windows, Modals
-- Handles window movement, resizing, and focus management
-- NOTE: Uses kernel for all input access (backend-agnostic)

return {
    name = "WindowManager",
    initial = "resting",
    states = {
        resting = {
            on = {
                title_press = { to = "moving", do_ = "bring_to_front" },
                edge_press = { to = "resizing", do_ = "bring_to_front" },
                focus = { to = "resting", do_ = "bring_to_front" }
            }
        },
        moving = {
            on = {
                drag = { to = "moving", do_ = "apply_move" },
                release = { to = "resting", do_ = "stop_interaction" }
            }
        },
        resizing = {
            on = {
                drag = { to = "resizing", do_ = "apply_resize" },
                release = { to = "resting", do_ = "stop_interaction" }
            }
        }
    },
    actions = {
        bring_to_front = function(inst, ctx)
            inst.data.z_order = (inst.data.z_order or 0) + 1
        end,
        apply_move = function(inst, ctx)
            local kernel = require("llui.kernel")
            local delta = kernel.pointer_delta()
            if inst.data.pos then
                inst.data.pos.x = inst.data.pos.x + delta.x
                inst.data.pos.y = inst.data.pos.y + delta.y
            end
        end,
        apply_resize = function(inst, ctx)
            local kernel = require("llui.kernel")
            local delta = kernel.pointer_delta()
            if inst.data.size then
                inst.data.size.width = math.max(100, (inst.data.size.width or 200) + delta.x)
                inst.data.size.height = math.max(100, (inst.data.size.height or 200) + delta.y)
            end
        end,
        stop_interaction = function(inst, ctx)
            inst.data.is_moving = false
            inst.data.is_resizing = false
        end
    }
}
