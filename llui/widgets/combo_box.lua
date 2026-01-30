local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local M_sel = require("llui.widgets.selectable")
local atoms = require("llui.widgets.atoms")
local memory = require("llui.memory")
local kernel = require("llui.kernel")

-- ComboBox using kernel primitives (no FSMs)
local M = {}

function M.combo_box(label, current_value, options_list, options)
    options = options or {}
    local id = id_sys.get("combo", label, options.id)
    local id_num = id_sys.to_number(id)

    local width = options.width or 120

    -- Menu state (using memory instead of FSM)
    local is_open_key = id_num .. "_is_open"
    local is_open = memory.get_state(is_open_key, false)

    local trigger_id = llay.ID(id_num .. "_trigger")
    local trigger_id_num = id_sys.to_number(trigger_id)
    local trigger_rect = {x=0, y=0, width=0, height=0}

    -- Use kernel button primitive for trigger
    local btn = kernel.button(trigger_id_num)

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

        -- Get element rect for popup positioning
        local rect = llay.get_rect(trigger_id_num)
        if rect.found then
            trigger_rect = rect
        end

        -- Toggle menu on click
        if btn.clicked then
            is_open = not is_open
            memory.set_state(is_open_key, is_open)
        end

        -- Determine visual state
        local visual_state = "inactive"
        if btn.hovered then visual_state = "hovered"
        elseif btn.held then visual_state = "active" end
        if is_open then visual_state = "open" end

        -- Use new flat style API with focus support
        local focused = kernel.is_focused(trigger_id_num)
        local style = theme.interact(visual_state, { enabled = true, focused = focused })

        llay.Element({
            id = trigger_id,
            backgroundColor = style.bg_color,
            cornerRadius = style.corner_radius,
            border = { width = style.border_width, color = style.border_color },
            layout = {
                sizing = { width = width, height = 24 },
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
                    color = style.text_color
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
                    style.text_color,
                    painter
                )
            end)
        end)

        -- Handle focus on click
        if btn.clicked and options.focusable ~= false then
            kernel.set_focus(trigger_id_num)
            focused = true
        end

        -- Toggle open on Enter/Space when focused
        if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
            is_open = not is_open
            memory.set_state(is_open_key, is_open)
        end

        -- Handle escape to close
        if is_open and kernel.is_key_pressed(kernel.Key.ESCAPE) then
            is_open = false
            memory.set_state(is_open_key, false)
        end

        -- Keyboard navigation when open
        if is_open and focused then
            local current_idx = 0
            for i, opt in ipairs(options_list) do
                if opt == current_value then
                    current_idx = i
                    break
                end
            end

            if kernel.is_key_pressed(kernel.Key.DOWN) or kernel.is_key_pressed(kernel.Key.RIGHT) then
                current_idx = current_idx + 1
                if current_idx > #options_list then current_idx = 1 end
                current_value = options_list[current_idx]
            elseif kernel.is_key_pressed(kernel.Key.UP) or kernel.is_key_pressed(kernel.Key.LEFT) then
                current_idx = current_idx - 1
                if current_idx < 1 then current_idx = #options_list end
                current_value = options_list[current_idx]
            end
        end
    end)

    -- Close on outside click (using kernel.outside_pressed)
    if is_open and kernel.outside_pressed({trigger_id_num, id_num}) then
        is_open = false
        memory.set_state(is_open_key, false)
    end

    -- Only show popup if trigger_rect is valid
    if is_open and trigger_rect.width > 0 then
         local r = trigger_rect
         local pos_x = r.x
         local pos_y = r.y + r.height

         llay.Element({
             id = llay.ID(id_num .. "_popup"),
             layout = {
                 sizing = { width = width, height = "FIT" },
                 layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                 padding = 2,
                 childGap = 1
             },
             floating = {
                 attachTo = llay.FloatingAttachToElement.ROOT,
                 zIndex = 30000,
                 offset = { x = pos_x, y = pos_y + 2 }
             }
         }, function()
             llay.Custom({
                id = llay.ID_LOCAL("bg"),
                layout = { sizing = { width = "GROW", height = "GROW" } }
            }, function(rect, painter)
                atoms.popup(rect, painter, {
                    bg_color = theme.visuals.colors.bg_fill.primary,
                    border_color = theme.visuals.colors.fg_stroke.border,
                    border_width = 1,
                    corner_radius = theme.visuals.corner_radius.small
                })
            end)

             for _, opt in ipairs(options_list) do
                 if M_sel.selectable(opt, opt == current_value, { id = id_num .. "_opt_" .. opt }) then
                     current_value = opt
                     is_open = false
                     memory.set_state(is_open_key, false)
                 end
             end
         end)
    end

    kernel.set_last_item(trigger_id_num)
    return current_value
end

return M
