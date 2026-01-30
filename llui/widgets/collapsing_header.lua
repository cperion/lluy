local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local kernel = require("llui.kernel")
local memory = require("llui.memory")

local M = {}

function M.collapsing_header(label, options, children_fn)
    -- Handle children_fn being passed as second argument (legacy pattern)
    if type(options) == "function" then
        children_fn = options
        options = {}
    end
    options = options or {}

    -- 1. Identity
    local id_obj = id_sys.get("header", label, options.id)
    local id_num = id_sys.to_number(id_obj)
    local default_open = options.default_open or false

    -- 2. State
    local is_open = memory.get_state(id_num, default_open)

    -- 3. Logic
    local btn = kernel.button(id_num)

    if btn.clicked then
        is_open = not is_open
        memory.set_state(id_num, is_open)
    end

    -- 4. Visuals (Simplified - uses new flat style API)
    local style = theme.interact(btn, { enabled = true, focused = false })

    -- 5. Render header
    llay.Element({
        id = id_obj,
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
             local atoms = require("llui.widgets.atoms")
             atoms.arrow(
                {x=rect.x+rect.width/2, y=rect.y+rect.height/2},
                8,
                is_open and "down" or "right",
                theme.visuals.colors.fg_stroke.icon,
                painter
             )
        end)

        llay.Text(label, { 
            fontSize = theme.text_styles.body.size, 
            fontWeight = "BOLD", 
            color = style.text_color
        })
    end)

    -- 6. Render children if open
    if is_open and children_fn then
        llay.Element({
            layout = {
                padding = { 20, 0, 0, 0 },
                sizing = { width = "GROW", height = "FIT" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
            }
        }, children_fn)
    end

    kernel.set_last_item(id_num)
    return is_open
end

return M
