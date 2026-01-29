-- TextEdit FSM
-- Used by: TextEdit, SearchBars
-- Manages text editing sessions with focus and input handling

return {
    name = "TextEdit",
    initial = "idle",
    states = {
        idle = {
            on = {
                focus = { to = "editing", do_ = "start_session" }
            }
        },
        editing = {
            on = {
                text_input = { to = "editing", do_ = "insert" },
                key_backspace = { to = "editing", do_ = "delete_back" },
                key_enter = { to = "committed", do_ = "save" },
                key_esc = { to = "reverted", do_ = "undo" },
                blur = { to = "committed", do_ = "save" }
            }
        },
        committed = {
            on = { frame = "idle" } -- Reset to idle after 1 frame
        },
        reverted = {
            on = { frame = "idle" } -- Reset to idle after 1 frame
        }
    },
    actions = {
        start_session = function(inst, ctx)
            inst.data.original_text = ctx.text or ""
            inst.data.text = ctx.text or ""
            inst.data.cursor_pos = #inst.data.text
            inst.data.select_start = nil
            inst.data.select_end = nil
            inst.data.committed = false
            inst.data.reverted = false
        end,
        insert = function(inst, ctx)
            if ctx.char then
                local text = inst.data.text or ""
                local pos = inst.data.cursor_pos or #text
                inst.data.text = string.sub(text, 1, pos) .. ctx.char .. string.sub(text, pos + 1)
                inst.data.cursor_pos = pos + 1
            end
        end,
        delete_back = function(inst, ctx)
            local text = inst.data.text or ""
            local pos = inst.data.cursor_pos or #text
            if pos > 0 then
                inst.data.text = string.sub(text, 1, pos - 1) .. string.sub(text, pos + 1)
                inst.data.cursor_pos = pos - 1
            end
        end,
        save = function(inst, ctx)
            inst.data.committed = true
            inst.data.reverted = false
        end,
        undo = function(inst, ctx)
            inst.data.text = inst.data.original_text or ""
            inst.data.committed = false
            inst.data.reverted = true
        end
    }
}
