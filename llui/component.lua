local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")

local M = {}

-- Creates a new Component class using new kernel primitives
-- name: string (e.g. "button")
-- render_fn: function(context) -> result
function M.create(name)
    return {
        name = name,

        -- The main render function called by the user
        render = function(self, label, options)
            options = options or {}

            -- 1. Identity
            -- Get the ID object (C struct) from id system
            local id_obj = id_sys.get(self.name, label, options.id)
            -- Extract the numeric ID for kernel/memory use
            local id_num = id_sys.to_number(id_obj)

            -- Enable/Disable
            local enabled = (options.enabled ~= false)

            -- 2. Logic (Kernel Primitives)
            -- Use kernel.button() for simple click interactions
            local btn = kernel.button(id_num, { enabled = enabled })
            local focused = kernel.is_focused(id_num)

            -- Handle Focus on click
            if btn.clicked and options.focusable ~= false then
                kernel.set_focus(id_num)
                focused = true
            end

            -- 3. Visual State Mapping
            local visual_state = "inactive"
            if btn.hovered then visual_state = "hovered" end
            if btn.held then visual_state = "active" end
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

                -- State (using new primitives)
                hovered = btn.hovered,
                held = btn.held,
                pressed = btn.pressed,
                released = btn.released,
                clicked = btn.clicked,
                focused = focused,
                enabled = enabled,

                -- Styling
                visuals = visuals,
                border_color = border_color,
                spacing = theme.spacing
            }

            -- 5. Render
            local result = self.render_impl(ctx)

            -- 6. Cleanup
            kernel.set_last_item(id_num)

            return result
        end
    }
end

return M
