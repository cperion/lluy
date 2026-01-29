-- MenuStructure FSM
-- Used by: ComboButtons, MenuBars, Dropdowns
-- Manages open/closed state and outside click detection

return {
    name = "MenuStructure",
    initial = "closed",
    states = {
        closed = {
            on = {
                press = { to = "open", do_ = "open_popup" }
            }
        },
        open = {
            on = {
                press = { to = "closed", do_ = "close_popup" },
                outside_press = { to = "closed", do_ = "close_popup" },
                select_item = { to = "closed", do_ = "close_and_emit" },
                key_esc = { to = "closed", do_ = "close_popup" }
            }
        }
    },
    actions = {
        open_popup = function(inst, ctx)
            inst.data.is_open = true
            inst.data.selected_item = nil
        end,
        close_popup = function(inst, ctx)
            inst.data.is_open = false
            inst.data.selected_item = nil
        end,
        close_and_emit = function(inst, ctx)
            inst.data.is_open = false
            inst.data.selected_item = ctx.item
            inst.data.item_selected = true
        end
    }
}
