local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")

local M = {}

-- Helper to extract label text from "Label##ID" format
local function split_label(text)
    local sep = string.find(text, "##", 1, true)
    if sep then
        return string.sub(text, 1, sep - 1)
    end
    return text
end

function M.button(text, options)
    options = options or {}
    local id = id_sys.get("btn", text, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)
    local spacing = theme.spacing

    -- Focus border color
    local border_color = resp.focused and theme.selection.stroke.color or visuals.bg_stroke.color

    llay.Element({
        id = id,
        backgroundColor = visuals.bg_fill,
        cornerRadius = visuals.corner_radius,
        border = {
            width = visuals.bg_stroke.width,
            color = border_color
        },
        layout = {
            padding = {
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical,
                spacing.button_padding.small.horizontal,
                spacing.button_padding.small.vertical
            },
            sizing = { width = options.width or "FIT", height = "FIT" },
            minDimensions = {
                width = spacing.interact_size.minimum.x,
                height = spacing.interact_size.minimum.y
            },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(split_label(text), {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.button.size,
            fontWeight = theme.text_styles.button.weight
        })
    end)

    return resp.clicked
end

return M
