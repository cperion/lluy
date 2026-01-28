local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local interact = require("llui.interact")
local memory = require("llui.memory")
local M_sel = require("llui.widgets.selectable")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.combo_box(label, current_value, options_list, options)
    options = options or {}
    local id = id_sys.get("combo", label, options.id)
    
    local is_open = memory.get_state(id.id, false)
    local width = options.width or 120
    
    local trigger_rect = {x=0, y=0, width=0, height=0}

    llay.Element({
        layout = {
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 8,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        if label and label ~= "" then
            llay.Text(label, { fontSize = theme.text_styles.body.size, color = theme.visuals.colors.fg_stroke.text.primary })
        end
        
        -- Trigger Box
        local trigger_id = llay.ID_LOCAL("trigger")
        local resp = interact.response(trigger_id.id, { id = trigger_id })
        trigger_rect = resp.rect
        
        -- Use new interact state with open flag
        local visuals = theme.interact(resp, { open = is_open })
        
        -- Focus border color
        local border_color = resp.focused and theme.selection.stroke.color or visuals.bg_stroke.color

        llay.Element({
            id = trigger_id,
            backgroundColor = visuals.bg_fill,
            cornerRadius = visuals.corner_radius,
            border = { width = visuals.bg_stroke.width, color = border_color },
            layout = {
                sizing = { width = width, height = 24 }, -- Explicit height for atom-like feel
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                padding = { 8, 0, 8, 0 },
                childAlignment = { y = llay.AlignY.CENTER },
                childGap = 4
            }
        }, function()
            -- Value
            llay.Element({ layout = { sizing = { width = "GROW", height = "FIT" } } }, function()
                 local txt = current_value and tostring(current_value) or "Select..."
                 llay.Text(txt, { 
                    fontSize = theme.text_styles.body.size, 
                    color = visuals.fg_stroke.color
                })
            end)
            
            -- Arrow
            llay.Custom({
                id = llay.ID_LOCAL("arrow"),
                layout = { sizing = { width = 10, height = 10 } }
            }, function(rect, painter)
                atoms.arrow(
                    {x=rect.x+rect.width/2, y=rect.y+rect.height/2}, 
                    8, 
                    "down", 
                    visuals.fg_stroke.color, 
                    painter
                )
            end)
        end)
        
        -- Toggle open on click or Enter/Space when focused
        if resp.clicked or (resp.focused and (_G.raylib.IsKeyPressed(_G.raylib.KEY_ENTER) or _G.raylib.IsKeyPressed(_G.raylib.KEY_SPACE))) then
             memory.set_state(id.id, not is_open)
        end
        
        -- Keyboard navigation when open
        if is_open and resp.focused then
            local current_idx = 0
            for i, opt in ipairs(options_list) do
                if opt == current_value then
                    current_idx = i
                    break
                end
            end
            
            if _G.raylib.IsKeyPressed(_G.raylib.KEY_DOWN) or _G.raylib.IsKeyPressed(_G.raylib.KEY_RIGHT) then
                current_idx = current_idx + 1
                if current_idx > #options_list then current_idx = 1 end
                current_value = options_list[current_idx]
            elseif _G.raylib.IsKeyPressed(_G.raylib.KEY_UP) or _G.raylib.IsKeyPressed(_G.raylib.KEY_LEFT) then
                current_idx = current_idx - 1
                if current_idx < 1 then current_idx = #options_list end
                current_value = options_list[current_idx]
            elseif _G.raylib.IsKeyPressed(_G.raylib.KEY_ESCAPE) then
                memory.set_state(id.id, false)
            end
        end
    end)
    
    -- Only show popup if trigger_rect is valid (avoid 0,0 issue)
    if is_open and trigger_rect.width > 0 then
         local r = trigger_rect
         local pos_x = r.x
         local pos_y = r.y + r.height

         llay.Element({
             id = llay.ID(id.id .. "_popup"),
             layout = {
                 sizing = { width = width, height = "FIT" },
                 layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                 padding = 2,
                 childGap = 1
             },
             floating = {
                 attachTo = llay.FloatingAttachToElement.ROOT,
                 zIndex = 100,
                 offset = { x = pos_x, y = pos_y + 2 } -- Position below trigger with slight gap
             }
         }, function()
             llay.Custom({
                id = llay.ID_LOCAL("bg"),
                layout = { sizing = { width = "GROW", height = "GROW" } }
            }, function(rect, painter)
                atoms.popup(rect, painter)
            end)

             for _, opt in ipairs(options_list) do
                 if M_sel.selectable(opt, opt == current_value, { id = id.id .. "_opt_" .. opt }) then
                     current_value = opt
                     memory.set_state(id.id, false)
                 end
             end
         end)
    end
    
    return current_value
end

return M
