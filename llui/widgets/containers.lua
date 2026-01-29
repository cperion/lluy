local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local atoms = require("llui.widgets.atoms")
local fsm = require("llui.fsm")
local kernel = require("llui.kernel")
local window_manager = require("llui.behaviors.window_manager")
local pointer_intent = require("llui.behaviors.pointer_intent")
local scrollbar = require("llui.widgets.scrollbar")

local M = {}

function M.panel(options, children_fn)
    options = options or {}
    local bg = options.backgroundColor or theme.visuals.colors.bg_fill.secondary
    local padding = options.padding or 10

    llay.Element({
        id = id_sys.get("panel", nil, options.id),
        backgroundColor = bg,
        layout = {
            sizing = options.width and { width = options.width } or { width = "GROW", height = "GROW" },
            padding = {padding, padding, padding, padding},
            childGap = theme.spacing.item_spacing.medium,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
        }
    }, children_fn)
end

-- Helper for window control buttons
local function window_button(id_suffix, parent_id, label, memory_key, state_var)
    local btn_id = llay.ID(parent_id .. id_suffix)

    -- Get or create FSM
    local fsm_key = btn_id.id .. "_fsm"
    local inst = memory.get_state(fsm_key)
    if not inst then
        inst = fsm.create(pointer_intent)
        memory.set_state(fsm_key, inst)
    end

    -- Feed kernel signals to FSM
    local signals = kernel.get_signals(btn_id.id)
    for sig, _ in pairs(signals) do
        fsm.step(inst, sig, { id = btn_id.id })
    end

    -- Determine visual state
    local visual_state = "inactive"
    if inst.state == "hot" then visual_state = "hovered"
    elseif inst.state == "active" then visual_state = "active" end

    local visuals = theme.visuals_for_state(visual_state)

    llay.Element({
        id = btn_id,
        backgroundColor = visuals.bg_fill,
        cornerRadius = theme.visuals.corner_radius.tiny,
        layout = {
            sizing = { width = 20, height = 20 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(label, {
            color = visuals.fg_stroke,
            fontSize = (id_suffix == "_close") and 16 or 14,
            fontWeight = "BOLD"
        })
    end)

    -- Check for click
    local clicked = inst.data.clicked == true
    if clicked then
        inst.data.clicked = false
        return true
    end
    return false
end

function M.window(title, options, children_fn)
    options = options or {}
    local id = id_sys.get("window", title, options.id)
    local key_base = options.id or tostring(id.id)

    -- Check if window is closed
    local is_open_key = key_base .. "_open"
    local is_open = memory.get_state(is_open_key, true)

    -- Check if window is collapsed/minimized
    local is_collapsed_key = key_base .. "_collapsed"
    local is_collapsed = memory.get_state(is_collapsed_key, false)

    -- Allow external control via options.open
    if options.open ~= nil then
        is_open = options.open
        memory.set_state(is_open_key, is_open)
    end

    -- If closed and not in preview mode, don't render
    if not is_open and not options.preview then
        return is_open, is_collapsed
    end

    -- Get or create window FSM instance
    local fsm_key = key_base .. "_window_fsm"
    local win_fsm = memory.get_state(fsm_key)
    if not win_fsm then
        win_fsm = fsm.create(window_manager)
        win_fsm.data.z_index = options.z_index or 50
        memory.set_state(fsm_key, win_fsm)
    end

    -- Externalized state so demos can drive/reset it easily via memory keys
    local pos_key = key_base .. "_pos"
    local size_key = key_base .. "_size"
    win_fsm.data.pos = memory.get_state(pos_key, win_fsm.data.pos or options.default_pos or { x = 100, y = 100 })
    win_fsm.data.size = memory.get_state(size_key, win_fsm.data.size or options.size or { width = 300, height = 200 })

    -- Floating Logic with z-index based on capture state
    local floating_props = nil
    if options.floating then
        local pos = win_fsm.data.pos
        local final_z = win_fsm.data.z_index or options.z_index or 50

        floating_props = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            offset = pos,
            zIndex = final_z,
            pointerCaptureMode = llay.PointerCapture.CAPTURE
        }
    end

    -- Window Container
    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.medium,
        border = {
            width = 1,
            color = theme.visuals.colors.fg_stroke.border
        },
        layout = {
            sizing = win_fsm.data.size or { width = 300, height = "FIT" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0
        },
        floating = floating_props
    }, function()
        -- Title Bar
        local tb_id = llay.ID(key_base .. "_titlebar")

        -- Check titlebar signals for FSM
        local tb_signals = kernel.get_signals(tb_id.id)

        -- Convert titlebar press to window-specific signal
        if tb_signals.press and kernel.hot_id == tb_id.id then
            fsm.step(win_fsm, "title_press", { id = id.id })
        end

        -- Feed drag signals to FSM when in moving state
        if win_fsm.state == "moving" or win_fsm.state == "resizing" then
            local signals = kernel.get_signals(id.id)
            for sig, _ in pairs(signals) do
                if sig == "drag" then
                    fsm.step(win_fsm, "drag", { id = id.id })
                elseif sig == "release_inside" or sig == "release_outside" then
                    fsm.step(win_fsm, "release", { id = id.id })
                end
            end
        end

        llay.Element({
            id = tb_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = "FIT" },
                padding = { 8, 4, 8, 4 },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
            }
        }, function()
            -- Title text
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.heading_3 and theme.text_styles.heading_3.size or 14,
                fontWeight = "BOLD"
            })

            -- Spacer
            llay.Element({
                layout = { sizing = { width = "GROW", height = 1 } }
            }, function() end)

            -- Collapse/Minimize button
            if options.collapsible ~= false then
                if window_button("_collapse", key_base, is_collapsed and "▾" or "▴") then
                    is_collapsed = not is_collapsed
                    memory.set_state(is_collapsed_key, is_collapsed)
                end
            end

            -- Close button
            if options.closable ~= false then
                if window_button("_close", key_base, "×") then
                    memory.set_state(is_open_key, false)
                    is_open = false
                end
            end
        end)

        -- Body (only show if not collapsed)
        if (is_open or options.preview) and not is_collapsed then
            llay.Element({
                id = llay.ID_LOCAL("body"),
                layout = {
                    sizing = { width = "GROW", height = options.body_height or "FIT" },
                    padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                    childGap = theme.spacing.item_spacing.medium,
                    layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
                }
            }, children_fn)
        end
    end)

    return is_open, is_collapsed
end

function M.scroll_area(options, children_fn)
    options = options or {}
    local id = id_sys.get("scroll_area", nil, options.id)
    local width = options.width or "GROW"
    local height = options.height or "GROW"

    local scroll_offset = llay.get_scroll_offset_for and llay.get_scroll_offset_for(id.id) or { x = 0, y = 0 }
    local show_scrollbar = (options.scrollbar ~= false)
    local sb_width = options.scrollbar_width or 12

    llay.Element({
        layout = {
            sizing = { width = width, height = height },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 0,
        },
    }, function()
        llay.Element({
            id = id,
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                childGap = theme.spacing.item_spacing.medium,
            },
            clip = {
                vertical = true,
                horizontal = options.horizontal or false,
                childOffset = scroll_offset,
            },
        }, children_fn)

        if show_scrollbar then
            scrollbar.v_scrollbar(id.id, {
                id_base = options.id or ("scroll_area_" .. id.id),
                width = sb_width,
                always_show = options.always_show_scrollbar,
            })
        end
    end)
end

return M
