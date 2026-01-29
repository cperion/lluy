-- ContinuousDrag FSM
-- Used by: Sliders, Scrollbars, DragValues, Window Titlebars
-- Handles continuous dragging operations with delta tracking
-- NOTE: Uses kernel for all input access (backend-agnostic)

return {
    name = "ContinuousDrag",
    initial = "idle",
    states = {
        idle = {
            on = {
                press = { to = "dragging", do_ = "init_drag" }
            }
        },
        dragging = {
            on = {
                drag = { to = "dragging", do_ = "update_pos" },
                release = { to = "idle", do_ = "stop_drag" },
                release_inside = { to = "idle", do_ = "stop_drag" },
                release_outside = { to = "idle", do_ = "stop_drag" },
                cancel = { to = "idle", do_ = "stop_drag" }
            }
        }
    },
    actions = {
        init_drag = function(inst, ctx)
            local kernel = require("llui.kernel")
            kernel.capture(ctx.id)
            inst.data.dragging = true
            inst.data.start_pos = { x = ctx.pos and ctx.pos.x or 0, y = ctx.pos and ctx.pos.y or 0 }
            local mp = kernel.pointer_pos()
            inst.data.start_mouse = { x = mp.x, y = mp.y }
            inst.data.delta = { x = 0, y = 0 }
        end,
        update_pos = function(inst, ctx)
            local kernel = require("llui.kernel")
            local delta = kernel.pointer_delta()
            inst.data.delta = { x = delta.x, y = delta.y }
            if inst.data.start_pos then
                local mp = kernel.pointer_pos()
                inst.data.current_pos = {
                    x = inst.data.start_pos.x + (mp.x - inst.data.start_mouse.x),
                    y = inst.data.start_pos.y + (mp.y - inst.data.start_mouse.y)
                }
            end
        end,
        stop_drag = function(inst, ctx)
            local kernel = require("llui.kernel")
            kernel.release()
            inst.data.dragging = false
            inst.data.delta = { x = 0, y = 0 }
        end
    }
}
