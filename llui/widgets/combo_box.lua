local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local Component = require("llui.component")
local M_sel = require("llui.widgets.selectable")
local atoms = require("llui.widgets.atoms")
local pointer_intent = require("llui.behaviors.pointer_intent")
local menu_structure = require("llui.behaviors.menu_structure")
local memory = require("llui.memory")
local fsm = require("llui.fsm")
local kernel = require("llui.kernel")

-- ComboBox uses two FSMs, so we need custom handling
local M = {}

function M.combo_box(label, current_value, options_list, options)
    options = options or {}
    local id = id_sys.get("combo", label, options.id)
    local id_num = id_sys.to_number(id)

    local width = options.width or 120

    -- Get or create menu FSM for open/close state
    local fsm_key = id_num .. "_menu_fsm"
    local menu_fsm = memory.get_state(fsm_key)
    if not menu_fsm then
        menu_fsm = fsm.create(menu_structure)
        memory.set_state(fsm_key, menu_fsm)
    end

    -- Get or create trigger FSM for button interaction
    local trigger_fsm_key = id_num .. "_trigger_fsm"
    local trigger_fsm = memory.get_state(trigger_fsm_key)
    if not trigger_fsm then
        trigger_fsm = fsm.create(pointer_intent)
        memory.set_state(trigger_fsm_key, trigger_fsm)
    end

    local trigger_id = llay.ID(id_num .. "_trigger")
    local trigger_id_num = id_sys.to_number(trigger_id)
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
        -- Feed signals to trigger FSM
        local signals = kernel.get_signals(trigger_id_num)
        for sig, _ in pairs(signals) do
            fsm.step(trigger_fsm, sig, { id = trigger_id_num })
        end

        -- Get element rect for popup positioning
        local data = llay._core.get_element_data(trigger_id_num)
        if data and data.boundingBox then
            trigger_rect = data.boundingBox
        end

        -- Toggle menu on click
        if trigger_fsm.data.clicked then
            trigger_fsm.data.clicked = false
            if menu_fsm.state == "closed" then
                fsm.step(menu_fsm, "press", { id = id_num })
            else
                fsm.step(menu_fsm, "press", { id = id_num })
            end
        end

        -- Determine visual state
        local visual_state = "inactive"
        if trigger_fsm.state == "hot" then visual_state = "hovered"
        elseif trigger_fsm.state == "active" then visual_state = "active" end

        local is_open = (menu_fsm.state == "open")
        if is_open then visual_state = "open" end

        local visuals = theme.visuals_for_state(visual_state)
        local focused = kernel.is_focused(trigger_id_num)

        -- Focus border color
        local border_color = focused and theme.selection.stroke.color or visuals.bg_stroke.color

        llay.Element({
            id = trigger_id,
            backgroundColor = visuals.bg_fill,
            cornerRadius = visuals.corner_radius,
            border = { width = visuals.bg_stroke.width, color = border_color },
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

        -- Handle focus and keyboard
        if trigger_fsm.data.clicked and options.focusable ~= false then
            kernel.set_focus(trigger_id_num)
            focused = true
        end

        -- Toggle open on Enter/Space when focused
        if focused and (kernel.is_key_pressed(kernel.Key.ENTER) or kernel.is_key_pressed(kernel.Key.SPACE)) then
            if menu_fsm.state == "closed" then
                fsm.step(menu_fsm, "press", { id = id_num })
            else
                fsm.step(menu_fsm, "press", { id = id_num })
            end
        end

        -- Handle escape to close
        if is_open and kernel.is_key_pressed(kernel.Key.ESCAPE) then
            fsm.step(menu_fsm, "key_esc", { id = id_num })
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

    -- Only show popup if trigger_rect is valid
    if menu_fsm.state == "open" and trigger_rect.width > 0 then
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
                atoms.popup(rect, painter)
            end)

             for _, opt in ipairs(options_list) do
                 if M_sel.selectable(opt, opt == current_value, { id = id_num .. "_opt_" .. opt }) then
                     current_value = opt
                     fsm.step(menu_fsm, "select_item", { id = id_num, item = opt })
                 end
             end
         end)
    end

    kernel.set_last_item(trigger_id_num)
    return current_value
end

return M
