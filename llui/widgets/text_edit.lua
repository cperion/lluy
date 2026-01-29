local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local Component = require("llui.component")
local memory = require("llui.memory")
local kernel = require("llui.kernel")

-- TextEdit using kernel primitives (no FSM)
local M = {}

function M.text_edit(text, options)
    options = options or {}
    local id = id_sys.get("text_edit", nil, options.id)
    local id_num = id_sys.to_number(id)
    local hint = options.hint or ""

    -- Text edit state stored in memory
    local state_key = id_num .. "_edit_state"  -- "idle" or "editing"
    local orig_text_key = id_num .. "_orig_text"
    local curr_text_key = id_num .. "_curr_text"
    local cursor_key = id_num .. "_cursor_pos"

    local state = memory.get_state(state_key, "idle")
    local is_focused = kernel.is_focused(id_num)

    -- Start editing on focus/press
    if state == "idle" and (is_focused or kernel.pressed(id_num)) then
        state = "editing"
        memory.set_state(state_key, "editing")
        memory.set_state(orig_text_key, text)
        memory.set_state(curr_text_key, text)
        memory.set_state(cursor_key, #text)
    end

    -- Stop editing on blur (commit)
    if state == "editing" and not is_focused then
        state = "idle"
        memory.set_state(state_key, "idle")
        text = memory.get_state(curr_text_key, text)
    end

    -- Handle text input when editing
    if state == "editing" then
        local curr_text = memory.get_state(curr_text_key, text)
        local cursor_pos = memory.get_state(cursor_key, #curr_text)

        -- Handle backspace
        if kernel.is_key_pressed(kernel.Key.BACKSPACE) then
            if cursor_pos > 0 then
                curr_text = string.sub(curr_text, 1, cursor_pos - 1) .. string.sub(curr_text, cursor_pos + 1)
                cursor_pos = cursor_pos - 1
                memory.set_state(curr_text_key, curr_text)
                memory.set_state(cursor_key, cursor_pos)
            end
        end

        -- Handle enter (commit)
        if kernel.is_key_pressed(kernel.Key.ENTER) then
            state = "idle"
            memory.set_state(state_key, "idle")
            text = curr_text
        end

        -- Handle escape (revert)
        if kernel.is_key_pressed(kernel.Key.ESCAPE) then
            state = "idle"
            memory.set_state(state_key, "idle")
            text = memory.get_state(orig_text_key, text)
        end

        -- Handle text input
        local chars = kernel.get_chars_pressed()
        for _, char in ipairs(chars) do
            if char >= 32 and char <= 125 then -- Printable ASCII
                curr_text = string.sub(curr_text, 1, cursor_pos) .. string.char(char) .. string.sub(curr_text, cursor_pos + 1)
                cursor_pos = cursor_pos + 1
                memory.set_state(curr_text_key, curr_text)
                memory.set_state(cursor_key, cursor_pos)
            end
        end

        -- Use current text for display while editing
        text = curr_text
    end

    local display_text = text
    if #text == 0 and state ~= "editing" then
        display_text = hint
    end

    local text_color = (text and #text > 0) and theme.visuals.colors.fg_stroke.text.primary
                       or theme.visuals.colors.fg_stroke.text.disabled

    local border_color = (is_focused or state == "editing") and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border

    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.input,
        cornerRadius = theme.visuals.corner_radius.small,
        border = {
            width = 1,
            color = border_color
        },
        layout = {
            sizing = options.width and { width = options.width, height = "FIT" } or { width = 120, height = "FIT" },
            padding = { 6, 4, 6, 4 }
        }
    }, function()
        llay.Text(display_text, {
            color = text_color,
            fontSize = theme.text_styles.body.size
        })
    end)

    kernel.set_last_item(id_num)
    return text
end

return M
