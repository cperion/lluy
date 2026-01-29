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
                title_press = { to = "moving", do_ = "start_move" },
                edge_press = { to = "resizing", do_ = "start_resize" },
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
            local memory = require("llui.memory")
            local key = "llui_window_z_counter"
            local z = memory.get_state(key, 1000)
            z = z + 1
            if z > 28000 then
                z = 1000
            end
            memory.set_state(key, z)
            inst.data.z_index = z
        end,
        start_move = function(inst, ctx)
            local kernel = require("llui.kernel")
            inst.config.actions.bring_to_front(inst, ctx)
            kernel.capture(ctx.id)
            inst.data.is_moving = true
        end,
        start_resize = function(inst, ctx)
            local kernel = require("llui.kernel")
            inst.config.actions.bring_to_front(inst, ctx)
            kernel.capture(ctx.id)
            inst.data.is_resizing = true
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
            local kernel = require("llui.kernel")
            if kernel.get_capture() == ctx.id then
                kernel.release()
            end
            inst.data.is_moving = false
            inst.data.is_resizing = false
        end
    }
}
