-- PointerIntent FSM
-- Used by: Buttons, Checkboxes, RadioButtons, Selectables
-- The universal primitive for pointer-based interaction

return {
    name = "PointerIntent",
    initial = "idle",
    states = {
        idle = {
            on = { hover = "hot", disable = "disabled" }
        },
        hot = {
            on = {
                leave = "idle",
                press = { to = "active", do_ = "capture" },
                disable = "disabled"
            }
        },
        active = {
            on = {
                hold = "active",
                drag = "active",
                release_inside = { to = "hot", do_ = "release_and_commit" },
                release_outside = { to = "idle", do_ = "release_and_cancel" },
                cancel = { to = "idle", do_ = "release_and_cancel" }
            }
        },
        disabled = {
            on = { enable = "idle" }
        }
    },
    actions = {
        capture = function(inst, ctx)
            local kernel = require("llui.kernel")
            kernel.capture(ctx.id)
        end,
        release_and_commit = function(inst, ctx)
            local kernel = require("llui.kernel")
            kernel.release()
            inst.data.clicked = true
        end,
        release_and_cancel = function(inst, ctx)
            local kernel = require("llui.kernel")
            kernel.release()
            inst.data.clicked = false
        end
    }
}
