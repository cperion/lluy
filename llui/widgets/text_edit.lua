local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local memory = require("llui.memory")

local M = {}

function M.text_edit(text, options)
    options = options or {}
    local id = id_sys.get("text_edit", nil, options.id)
    local hint = options.hint or ""
    
    local is_focused = memory.get_state(id.id .. "_focus", false)
    
    local resp = interact.response(id.id, options)
    
    if resp.clicked then
        is_focused = true
        memory.set_state(id.id .. "_focus", true)
    elseif _G.raylib.IsMouseButtonPressed(0) and not resp.hovered then
        -- Clicked outside
        is_focused = false
        memory.set_state(id.id .. "_focus", false)
    end
    
    -- Input Handling
    if is_focused then
        -- Handle Backspace
        if _G.raylib.IsKeyPressed(259) then -- KEY_BACKSPACE
            if #text > 0 then
                text = string.sub(text, 1, -2)
            end
        end
        
        -- Handle Char Input
        while true do
            local key = _G.raylib.GetCharPressed()
            if key == 0 then break end
            if key >= 32 and key <= 125 then -- Printable ASCII
                 text = text .. string.char(key)
            end
        end
    end
    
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
    
    return text
end

return M
