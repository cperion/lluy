local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local Component = require("llui.component")
local text_edit_fsm = require("llui.behaviors.text_edit")
local memory = require("llui.memory")
local fsm = require("llui.fsm")
local kernel = require("llui.kernel")

-- TextEdit uses a custom FSM, so we need a slightly different approach
local M = {}

function M.text_edit(text, options)
    options = options or {}
    local id = id_sys.get("text_edit", nil, options.id)
    local id_num = id_sys.to_number(id)
    local hint = options.hint or ""

    -- Get or create TextEdit FSM instance
    local fsm_key = id_num .. "_text_fsm"
    local edit_fsm = memory.get_state(fsm_key)
    if not edit_fsm then
        edit_fsm = fsm.create(text_edit_fsm)
        memory.set_state(fsm_key, edit_fsm)
    end

    -- Get signals from kernel
    local signals = kernel.get_signals(id_num)

    -- Handle focus/blur signals
    if signals.focus then
        fsm.step(edit_fsm, "focus", { id = id_num, text = text })
    elseif signals.blur then
        fsm.step(edit_fsm, "blur", { id = id_num })
    end

    -- Handle text input when in editing state
    if edit_fsm.state == "editing" then
        if kernel.is_key_pressed(kernel.Key.BACKSPACE) then
            fsm.step(edit_fsm, "key_backspace", { id = id_num })
        end

        if kernel.is_key_pressed(kernel.Key.ENTER) then
            fsm.step(edit_fsm, "key_enter", { id = id_num })
        end

        if kernel.is_key_pressed(kernel.Key.ESCAPE) then
            fsm.step(edit_fsm, "key_esc", { id = id_num })
        end

        local chars = kernel.get_chars_pressed()
        for _, char in ipairs(chars) do
            if char >= 32 and char <= 125 then -- Printable ASCII
                fsm.step(edit_fsm, "text_input", { id = id_num, char = string.char(char) })
            end
        end

        text = edit_fsm.data.text or text
    end

    -- Handle commit/revert transitions and reset to idle
    if edit_fsm.state == "committed" or edit_fsm.state == "reverted" then
        if edit_fsm.data.committed then
            text = edit_fsm.data.text or text
        elseif edit_fsm.data.reverted then
            text = edit_fsm.data.original_text or text
        end
        fsm.step(edit_fsm, "frame", { id = id_num })
    end

    local is_focused = kernel.is_focused(id_num) or edit_fsm.state == "editing"

    local display_text = text
    if #text == 0 and not is_focused then
        display_text = hint
    end

    local text_color = (text and #text > 0) and theme.visuals.colors.fg_stroke.text.primary
                       or theme.visuals.colors.fg_stroke.text.disabled

    local border_color = is_focused and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border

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
