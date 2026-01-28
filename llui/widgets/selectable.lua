local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")

local M = {}

function M.selectable(label, selected, options)
    options = options or {}
    local id = id_sys.get("sel", label, options.id)

    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp, { selected = selected })
    
    -- Only draw background if selected or hovered/active (like egui)
    local bg_color = (selected or resp.hovered or resp.active) and visuals.weak_bg_fill or theme.visuals.colors.transparent

    llay.Element({
        id = id,
        backgroundColor = bg_color,
        cornerRadius = visuals.corner_radius,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            padding = { 6, 2, 6, 2 }
        }
    }, function()
        llay.Text(label, {
            color = visuals.fg_stroke.color,
            fontSize = theme.text_styles.body.size
        })
    end)
    
    if resp.clicked then return true end
    return selected
end

return M
