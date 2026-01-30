local llay = require("init")
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local state = require("llui.state")
local interact = require("llui.interact")
local scrollbar = require("llui.widgets.scrollbar")
local scroll = require("llui.scroll")

local M = {}

-- Global z-index counter (still needed for window ordering)
local _window_z_counter = 1000

local function next_window_z()
    _window_z_counter = _window_z_counter + 1
    if _window_z_counter > 28000 then
        _window_z_counter = 1000
    end
    return _window_z_counter
end

function M.panel(options, children_fn)
    options = options or {}
    local bg = options.backgroundColor or theme.visuals.colors.bg_fill.secondary
    local padding = options.padding or theme.spacing.panel_padding
    local id = interact.create_id_with_prefix("panel", nil, options)

    layout.element({
        id = id,
        backgroundColor = bg,
        layout = {
            sizing = options.width and { width = options.width } or { width = "GROW", height = "GROW" },
            padding = {padding, padding, padding, padding},
            childGap = theme.spacing.gap.sm,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
        }
    }, children_fn)

    return id
end

-- Helper for window control buttons
local function window_button(id_suffix, parent_id, label, click_handler)
    local btn_id = interact.create_id_with_prefix("winbtn", parent_id._key .. id_suffix, {})

    -- Check interaction
    local btn_state = interact.check(btn_id)

    local visual_state = "inactive"
    if btn_state.hovered then visual_state = "hovered"
    elseif btn_state.active then visual_state = "active" end

    local style = theme.interact(visual_state, { enabled = true, focused = false })

    layout.element({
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

    if btn_state.clicked and click_handler then
        click_handler()
    end

    return btn_state.clicked
end

function M.window(title, options, children_fn)
    options = options or {}

    -- Generate ID
    local id = interact.create_id_with_prefix("window", title, options)
    local key_base = "window_" .. id._key

    -- Scoped state
    local win_state = state.scope(key_base)

    local is_open = win_state.persistent("open", true)
    local is_collapsed = win_state.persistent("collapsed", false)
    local pos = win_state.persistent("pos", options.default_pos or { x = 100, y = 100 })
    local size = win_state.persistent("size", options.size or { width = 300, height = 200 })
    local z_index = win_state.persistent("z_index", options.z_index or 50)

    -- External control
    if options.open ~= nil then
        is_open = options.open
        win_state.set_persistent("open", is_open)
    end

    if not is_open and not options.preview then
        return is_open, is_collapsed, id
    end

    -- Interactions (BEFORE element declaration)
    local titlebar_id = interact.create_id_with_prefix("titlebar", id._key .. "_titlebar", {})
    local tb_state = interact.check(titlebar_id)

    if tb_state.active then
        local ptr = interact.pointer()
        pos.x = pos.x + ptr.dx
        pos.y = pos.y + ptr.dy
        win_state.set_persistent("pos", pos)
    end

    -- Bring to front on press
    if options.floating then
        -- NOTE: titlebar captures active on press, which would block a subsequent
        -- interact.check(id) from seeing the press. Use the titlebar's press as a
        -- signal to bring the window to front.
        local win_interact = interact.check(id, { capture = false })
        if win_interact.pressed or tb_state.pressed then
            z_index = next_window_z()
            win_state.set_persistent("z_index", z_index)
        end
    end

    -- Window element
    layout.element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.medium,
        border = { width = 1, color = theme.visuals.colors.fg_stroke.border },
        layout = {
            sizing = size,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0
        },
        floating = options.floating and {
            offset = pos,
            zIndex = z_index
        } or nil
    }, function()
        -- Title bar
        layout.element({
            id = titlebar_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = "FIT" },
                padding = { theme.spacing.padding.sm, theme.spacing.padding.xs, theme.spacing.padding.sm, theme.spacing.padding.xs },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
            }
        }, function()
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.heading_3 and theme.text_styles.heading_3.size or 14,
                fontWeight = "BOLD"
            })

            -- Spacer
            llay.Element({
                layout = { sizing = { width = "GROW", height = 1 } }
            }, function() end)

            -- Collapse button
            if options.collapsible ~= false then
                window_button("_collapse", id, is_collapsed and "▾" or "▴", function()
                    is_collapsed = not is_collapsed
                    win_state.set_persistent("collapsed", is_collapsed)
                end)
            end

            -- Close button
            if options.closable ~= false then
                window_button("_close", id, "×", function()
                    win_state.set_persistent("open", false)
                    is_open = false
                end)
            end
        end)

        -- Body
        if (is_open or options.preview) and not is_collapsed then
            llay.Element({
                id = llay.ID_LOCAL("body"),
                layout = {
                    sizing = { width = "GROW", height = options.body_height or "FIT" },
                    padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                    childGap = theme.spacing.gap.sm,
                    layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
                }
            }, children_fn)
        end
    end)

    return is_open, is_collapsed, id
end

function M.scroll_area(options, children_fn)
    options = options or {}
    local id = interact.create_id_with_prefix("scroll", nil, options)
    local width = options.width or "GROW"
    local height = options.height or "GROW"
    local s = theme.spacing
    local show_scrollbar = (options.scrollbar ~= false)
    local sb_width = options.scrollbar_width or s.scrollbar.width

    -- Get viewport rect from previous frame
    local viewport_rect = layout.get_rect(id)
    if not viewport_rect.found then
        viewport_rect = { x = 0, y = 0, width = 0, height = 0 }
    end

    -- State for content size
    local scroll_state = state.scope("scroll_" .. id._key)
    local content_size = scroll_state.persistent("content_size", { width = 0, height = 0 })

    -- Update scroll state
    local wheel = interact.wheel()
    local scroll_result = scroll.update(id, viewport_rect, content_size, {
        wheel_x = wheel.x,
        wheel_y = wheel.y
    })
    local scroll_offset = scroll_result.offset

    layout.element({
        layout = {
            sizing = { width = width, height = height },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = 0,
        },
    }, function()
        -- Measurement pass
        llay.Element({
            id = llay.IDI_LOCAL("measure", 0),
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                childGap = s.gap.sm,
            },
        }, function()
            children_fn()
        end)

        -- Actual clipped scroll container
        layout.element({
            id = id,
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                childGap = s.gap.sm,
            },
            clip = {
                vertical = true,
                horizontal = options.horizontal or false,
                childOffset = scroll_offset,
            },
        }, children_fn)

        if show_scrollbar then
            scrollbar.v_scrollbar(id, {
                id_base = options.id or ("scroll_area_" .. id._key),
                width = sb_width,
                always_show = options.always_show_scrollbar,
            })
        end
    end)

    -- Update content size from layout info
    if llay.get_scroll_info_for then
        local info = llay.get_scroll_info_for(id._llay_id)
        if info and info.found then
            scroll_state.set_persistent("content_size", info.contentSize)
        end
    end

    return id
end

return M
