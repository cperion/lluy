local layout = require("llui.layout")
local theme = require("llui.design.theme")
local state = require("llui.state")
local interact = require("llui.interact")

local M = {}

function M.text_edit(text, options)
    options = options or {}
    local id = interact.create_id(nil, options)
    local hint = options.hint or ""

    -- Text edit state stored in state
    local scoped = state.scope(id)
    local edit_state = scoped.persistent("edit_state", "idle")
    local orig_text = scoped.persistent("orig_text", text)
    local curr_text = scoped.persistent("curr_text", text)
    local cursor = scoped.persistent("cursor_pos", #text)

    local focused = interact.is_focused(id)

    -- Unified check() primitive - captures on press
    local resp = interact.check(id)

    -- Start editing on focus/press
    if edit_state == "idle" and (focused or resp.pressed) then
        edit_state = "editing"
        scoped.set_persistent("edit_state", "editing")
        scoped.set_persistent("orig_text", text)
        scoped.set_persistent("curr_text", text)
        scoped.set_persistent("cursor_pos", #text)
    end

    -- Stop editing on blur (commit)
    if edit_state == "editing" and not focused then
        edit_state = "idle"
        scoped.set_persistent("edit_state", "idle")
        text = scoped.persistent("curr_text", text)
    end

    -- Handle text input when editing
    if edit_state == "editing" then
        local curr_text_val = scoped.persistent("curr_text", text)
        local cursor_pos = scoped.persistent("cursor_pos", #curr_text_val)

        -- Handle backspace
        if interact.key_pressed(interact.Key.BACKSPACE) then
            if cursor_pos > 0 then
                curr_text_val = string.sub(curr_text_val, 1, cursor_pos - 1) .. string.sub(curr_text_val, cursor_pos + 1)
                cursor_pos = cursor_pos - 1
                scoped.set_persistent("curr_text", curr_text_val)
                scoped.set_persistent("cursor_pos", cursor_pos)
            end
        end

        -- Handle enter (commit)
        if interact.key_pressed(interact.Key.ENTER) then
            edit_state = "idle"
            scoped.set_persistent("edit_state", "idle")
            text = curr_text_val
        end

        -- Handle escape (revert)
        if interact.key_pressed(interact.Key.ESCAPE) then
            edit_state = "idle"
            scoped.set_persistent("edit_state", "idle")
            text = scoped.persistent("orig_text", text)
        end

        -- Handle text input
        local chars = interact.chars()
        for _, char in ipairs(chars) do
            if char >= 32 and char <= 125 then -- Printable ASCII
                curr_text_val = string.sub(curr_text_val, 1, cursor_pos) .. string.char(char) .. string.sub(curr_text_val, cursor_pos + 1)
                cursor_pos = cursor_pos + 1
                scoped.set_persistent("curr_text", curr_text_val)
                scoped.set_persistent("cursor_pos", cursor_pos)
            end
        end

        -- Use current text for display while editing
        text = curr_text_val
    end

    local display_text = text
    if #text == 0 and edit_state ~= "editing" then
        display_text = hint
    end

    local text_color = (text and #text > 0) and theme.visuals.colors.fg_stroke.text.primary
                       or theme.visuals.colors.fg_stroke.text.disabled

    local border_color = (focused or edit_state == "editing") and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border

    local s = theme.spacing

    layout.element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.input,
        cornerRadius = theme.visuals.corner_radius.small,
        border = {
            width = 1,
            color = border_color
        },
        layout = {
            sizing = options.width and { width = options.width, height = "FIT" } or { width = s.input.min_width, height = "FIT" },
            padding = { s.input.padding_x, s.input.padding_y, s.input.padding_x, s.input.padding_y }
        }
    }, function()
        layout.text(display_text, {
            color = text_color,
            fontSize = theme.text_styles.body.size
        })
    end)

    return text, id
end

return M
