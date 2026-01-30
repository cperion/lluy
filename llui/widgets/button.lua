-- Button Widget
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local interact = require("llui.interact")

local M = {}

local function split_label(text)
    local sep = string.find(text, "##", 1, true)
    return sep and string.sub(text, 1, sep - 1) or text
end

function M.button(label, options)
    options = options or {}
    
    -- Create ID handle through interact
    local id = interact.create_id(label, options)
    local enabled = (options.enabled ~= false)
    
    -- Check interaction using opaque handle
    local state = interact.check(id, { enabled = enabled })
    local focused = interact.is_focused(id)
    
    if state.clicked and options.focusable ~= false then
        interact.focus(id)
        focused = true
    end
    
    -- Get visual style
    local style = theme.interact(state, {
        selected = options.selected,
        enabled = enabled,
        focused = focused
    })
    
    local s = theme.spacing
    
    -- Render via layout module (handles ID conversion internally)
    layout.element({
        id = id,
        backgroundColor = style.bg_color,
        cornerRadius = style.corner_radius,
        border = { width = style.border_width, color = style.border_color },
        layout = {
            padding = { s.button.padding_x, s.button.padding_y, s.button.padding_x, s.button.padding_y },
            sizing = { width = options.width or "FIT", height = "FIT" },
            minDimensions = { width = s.button.min_width, height = s.button.min_height },
            childAlignment = { x = layout.AlignX.CENTER, y = layout.AlignY.CENTER }
        }
    }, function()
        layout.text(split_label(label), {
            color = style.text_color,
            fontSize = theme.text_styles.button.size,
            fontWeight = theme.text_styles.button.weight,
            textAlignment = layout.TextAlignment.CENTER
        })
    end)
    
    -- Return clicked status AND the ID handle for explicit attachment
    return state.clicked, id
end

return M
