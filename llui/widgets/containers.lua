local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local kernel = require("llui.kernel")
local scrollbar = require("llui.widgets.scrollbar")
local scroll = require("llui.scroll")

local M = {}

local function next_window_z()
    local key = "llui_window_z_counter"
    local z = memory.get_state(key, 1000) + 1
    if z > 28000 then
        z = 1000
    end
    memory.set_state(key, z)
    return z
end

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

-- Helper for window control buttons (using new kernel primitives and flat style API)
local function window_button(id_suffix, parent_id, label, memory_key, state_var)
    local btn_id = llay.ID(parent_id .. id_suffix)

    -- Use kernel button primitive
    local btn = kernel.button(btn_id.id)

    -- Determine visual state
    local visual_state = "inactive"
    if btn.hovered then visual_state = "hovered"
    elseif btn.held then visual_state = "active" end

    -- Use new flat style API
    local style = theme.interact(visual_state, { enabled = true, focused = false })

    llay.Element({
        id = btn_id,
        backgroundColor = style.bg_color,
        cornerRadius = theme.visuals.corner_radius.tiny,
        layout = {
            sizing = { width = 20, height = 20 },
            childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
        }
    }, function()
        llay.Text(label, {
            color = style.text_color,
            fontSize = (id_suffix == "_close") and 16 or 14,
            fontWeight = "BOLD"
        })
    end)

    return btn.clicked
end

function M.window(title, options, children_fn)
    options = options or {}
    local id = id_sys.get("window", title, options.id)
    local key_base = options.id or tostring(id.id)
    local id_num = id.id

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

    -- Window state (using memory instead of FSM)
    local pos_key = key_base .. "_pos"
    local size_key = key_base .. "_size"
    local z_index_key = key_base .. "_z_index"
    local is_moving_key = key_base .. "_is_moving"
    local drag_start_pos_key = key_base .. "_drag_start_pos"
    local drag_start_mouse_key = key_base .. "_drag_start_mouse"

    local pos = memory.get_state(pos_key, options.default_pos or { x = 100, y = 100 })
    local size = memory.get_state(size_key, options.size or { width = 300, height = 200 })
    local z_index = memory.get_state(z_index_key, options.z_index or 50)
    local is_moving = memory.get_state(is_moving_key, false)

    -- Bring to front if pressed anywhere within the window (including children).
    if options.floating and kernel.pressed_within(id_num) then
        z_index = next_window_z()
        memory.set_state(z_index_key, z_index)
    end

    -- Title bar ID for interaction
    local tb_id = llay.ID(key_base .. "_titlebar")
    local tb_id_num = tb_id.id

    -- Use kernel drag primitive for window movement
    local tb_drag = kernel.drag(tb_id_num)

    -- Start moving on titlebar press
    if tb_drag.pressed then
        memory.set_state(is_moving_key, true)
        memory.set_state(drag_start_pos_key, { x = pos.x, y = pos.y })
        memory.set_state(drag_start_mouse_key, { x = kernel.pointer_pos().x, y = kernel.pointer_pos().y })
        is_moving = true
    end

    -- Update position while moving
    if is_moving then
        local drag_start = memory.get_state(drag_start_pos_key, pos)
        local mouse_start = memory.get_state(drag_start_mouse_key, kernel.pointer_pos())
        local curr_mouse = kernel.pointer_pos()
        pos = {
            x = drag_start.x + (curr_mouse.x - mouse_start.x),
            y = drag_start.y + (curr_mouse.y - mouse_start.y)
        }
        memory.set_state(pos_key, pos)

        -- Stop moving on release
        if tb_drag.released then
            memory.set_state(is_moving_key, false)
        end
    end

    -- Floating Logic
    local floating_props = nil
    if options.floating then
        floating_props = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            offset = pos,
            zIndex = z_index,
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
            sizing = size or { width = 300, height = "FIT" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0
        },
        floating = floating_props
    }, function()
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
    local id_num = id.id
    local width = options.width or "GROW"
    local height = options.height or "GROW"
    local show_scrollbar = (options.scrollbar ~= false)
    local sb_width = options.scrollbar_width or 12

    -- Get viewport rect from previous frame
    local viewport_rect = llay.get_rect(id_num)
    if not viewport_rect.found then
        viewport_rect = { x = 0, y = 0, width = 0, height = 0 }
    end

    -- Get content size from previous frame (stored in memory by scroll system)
    local content_size_key = id_num .. "_scroll_content_size"
    local content_size = memory.get_state(content_size_key, { width = 0, height = 0 })

    -- Update scroll state with llui.scroll
    local wheel = kernel.wheel()
    local scroll_result = scroll.update(id_num, viewport_rect, content_size, {
        wheel_x = wheel.x,
        wheel_y = wheel.y
    })
    local scroll_offset = scroll_result.offset

    -- Measure content by rendering to a measurement element first
    -- We need content size to know how much we can scroll
    -- Store children_fn for measurement
    local measured_content_size = { width = 0, height = 0 }

    llay.Element({
        layout = {
            sizing = { width = width, height = height },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 0,
        },
    }, function()
        -- Measurement pass - render children to get content size
        llay.Element({
            id = llay.IDI_LOCAL("measure", 0),
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                childGap = theme.spacing.item_spacing.medium,
            },
        }, function()
            children_fn()
        end)

        -- Actual clipped scroll container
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
            scrollbar.v_scrollbar(id_num, {
                id_base = options.id or ("scroll_area_" .. id.id),
                width = sb_width,
                always_show = options.always_show_scrollbar,
            })
        end
    end)

    -- After layout, we would ideally get content size, but in immediate mode
    -- we use the previous frame's measurement. For now, update with estimated size.
    -- A more robust solution would use llay.get_scroll_info_for until fully migrated.
    if llay.get_scroll_info_for then
        local info = llay.get_scroll_info_for(id_num)
        if info and info.found then
            memory.set_state(content_size_key, info.contentSize)
        end
    end
end

return M
