local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.collapsing_header(label, options, children_fn)
    options = options or {}
    local id_str = options.id or label
    local id = id_sys.get("header", label, id_str)
    
    local default_open = options.default_open or false
    local is_open = memory.get_state(id.id, default_open)
    
    local resp = interact.response(id.id, options)
    
    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        layout = {
            sizing = { width = "GROW", height = "FIT" },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            padding = { 0, 4, 0, 4 },
            childGap = 4,
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        -- Arrow Icon
        llay.Custom({
            id = llay.ID_LOCAL("arrow"),
            layout = { sizing = { width = 12, height = 12 } }
        }, function(rect, painter)
             atoms.arrow(
                {x=rect.x+rect.width/2, y=rect.y+rect.height/2}, 
                8, 
                is_open and "down" or "right", 
                theme.visuals.colors.fg_stroke.icon, 
                painter
             )
        end)

        llay.Text(label, { fontSize = theme.text_styles.body.size, fontWeight = "BOLD", color = theme.visuals.colors.fg_stroke.text.primary })
    end)
    
    if resp.clicked then
        memory.set_state(id.id, not is_open)
    end
    
    if is_open and children_fn then
        llay.Element({
            layout = {
                padding = { 20, 0, 0, 0 },
                sizing = { width = "GROW", height = "FIT" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
            }
        }, children_fn)
    end
    
    return is_open
end

return M
