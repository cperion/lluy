local llay = require("init")
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local state = require("llui.state")
local interact = require("llui.interact")

local M = {}

local _z_counter = 1000
local _z_popup = 30000
local _frame_windows = {}
local _frame_window_order = {}
local _workspace_rect = nil
local _frame_any_window_pressed = false
local _registered = {}

local function next_z()
    _z_counter = _z_counter + 1
    if _z_counter > 28000 then
        _z_counter = 1000
    end
    return _z_counter
end

local function clamp(v, lo, hi)
    if lo and v < lo then return lo end
    if hi and v > hi then return hi end
    return v
end

local function point_in_rect(px, py, r)
    return px >= r.x and px <= (r.x + r.width) and py >= r.y and py <= (r.y + r.height)
end

local function rect_from_pos_size(pos, size)
    return { x = pos.x, y = pos.y, width = size.width, height = size.height }
end

local function win_scope(win_id)
    return state.scope("oswin_" .. tostring(win_id))
end

local function set_focused(win_id)
    state.set_persistent("__os_wm_focused", tostring(win_id))
end

local function get_focused()
    return state.persistent("__os_wm_focused", nil)
end

function M.begin_frame(workspace_rect)
    _workspace_rect = workspace_rect or _workspace_rect
    _frame_windows = {}
    _frame_window_order = {}
    _frame_any_window_pressed = false
    _registered = {}
end

function M.windows()
    return _frame_window_order
end

function M.get_focused_window_id()
    return get_focused()
end

function M.bring_to_front(win_id)
    local s = win_scope(win_id)
    local z = next_z()
    s.set_persistent("z_index", z)
    set_focused(win_id)
    return z
end

function M.register_window(win_id, title, options, children_fn)
    options = options or {}
    _registered[#_registered + 1] = {
        id = tostring(win_id),
        title = title or tostring(win_id),
        options = options,
        children_fn = children_fn,
    }
end

local function window_outer_rect(pos, size, options)
    local grab = (options and options.resize_grab_px) or 6
    return { x = pos.x - grab, y = pos.y - grab, width = size.width + grab * 2, height = size.height + grab * 2 }
end

local function resolve_focus_and_z()
    local ptr = interact.pointer()
    if not ptr.pressed then
        return
    end

    local best = nil
    for _, r in ipairs(_registered) do
        local s = win_scope(r.id)
        local open = s.persistent("open", r.options.open ~= false)
        local minimized = s.persistent("minimized", false)
        if open and not minimized and (r.options.floating ~= false) then
            local pos = s.persistent("pos", r.options.default_pos or { x = 140, y = 120 })
            local size = s.persistent("size", r.options.size or { width = 480, height = 360 })
            local z = s.persistent("z_index", r.options.z_index or 100)
            local outer = window_outer_rect(pos, size, r.options)
            if point_in_rect(ptr.x, ptr.y, outer) then
                if (not best) or z > best.z then
                    best = { id = r.id, z = z }
                end
            end
        end
    end

    if best then
        M.bring_to_front(best.id)
        _frame_any_window_pressed = true
    end
end

local function sort_registered()
    table.sort(_registered, function(a, b)
        local sa = win_scope(a.id)
        local sb = win_scope(b.id)
        local za = sa.persistent("z_index", (a.options and a.options.z_index) or 100)
        local zb = sb.persistent("z_index", (b.options and b.options.z_index) or 100)
        if za == zb then
            return tostring(a.id) < tostring(b.id)
        end
        return za < zb
    end)
end

function M.draw_windows()
    resolve_focus_and_z()
    sort_registered()
    for _, r in ipairs(_registered) do
        local opts = {}
        for k, v in pairs(r.options or {}) do
            opts[k] = v
        end
        opts._wm_managed = true
        M.window(r.title, opts, r.children_fn)
    end
end

local function resize_handles(win_key, pos, size, z_index, options, on_resize)
    local t = options.resize_grab_px or 6
    local corner = options.resize_corner_px or (t * 3)
    local edge_long = corner

    local function handle(suffix, x, y, w, h, cursor)
        local hid = interact.create_id_with_prefix("win_resize", win_key .. "_" .. suffix, {})
        local resp = interact.check(hid)

        if resp.active then
            local ptr = interact.pointer()
            on_resize(suffix, ptr.dx, ptr.dy)
        end

        local bg = { 0, 0, 0, 0 }
        if options.debug_resize_handles then
            if resp.hovered then
                bg = { 255, 0, 255, 60 }
            else
                bg = { 255, 0, 255, 18 }
            end
        end

        layout.element({
            id = hid,
            backgroundColor = bg,
            layout = { sizing = { width = w, height = h } },
            floating = {
                zIndex = z_index + 2,
                offset = { x = x, y = y },
            },
            -- cursor hint is backend-specific; keep as data for future
            cursor = cursor,
        }, function() end)
    end

    -- Corners (outside the frame)
    handle("nw", pos.x - t, pos.y - t, corner, corner, "RESIZE_NWSE")
    handle("ne", pos.x + size.width - corner + t, pos.y - t, corner, corner, "RESIZE_NESW")
    handle("sw", pos.x - t, pos.y + size.height - corner + t, corner, corner, "RESIZE_NESW")
    handle("se", pos.x + size.width - corner + t, pos.y + size.height - corner + t, corner, corner, "RESIZE_NWSE")

    -- Edges (outside the frame; avoid covering corners)
    handle("n", pos.x + corner - t, pos.y - t, size.width - (corner * 2) + (t * 2), edge_long, "RESIZE_NS")
    handle("s", pos.x + corner - t, pos.y + size.height - edge_long + t, size.width - (corner * 2) + (t * 2), edge_long, "RESIZE_NS")
    handle("w", pos.x - t, pos.y + corner - t, edge_long, size.height - (corner * 2) + (t * 2), "RESIZE_EW")
    handle("e", pos.x + size.width - edge_long + t, pos.y + corner - t, edge_long, size.height - (corner * 2) + (t * 2), "RESIZE_EW")
end

function M.desktop(options, children_fn)
    options = options or {}

    local desktop_id = interact.create_id(nil, { id = "os_desktop" })
    local desktop_resp = interact.check(desktop_id, { capture = false })

    layout.element({
        id = desktop_id,
        backgroundColor = options.backgroundColor or theme.visuals.colors.bg_fill.primary,
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
        },
    }, children_fn)

    if desktop_resp.pressed and not _frame_any_window_pressed then
        state.set_persistent("__os_wm_focused", nil)
    end
end

function M.taskbar(options, children_fn)
    options = options or {}
    local s = theme.spacing
    local height = options.height or 40

    layout.element({
        id = llay.ID("taskbar"),
        backgroundColor = options.backgroundColor or theme.visuals.colors.bg_fill.secondary,
        border = { width = 1, color = theme.visuals.colors.fg_stroke.border },
        layout = {
            sizing = { width = "GROW", height = height },
            padding = { s.padding.sm, s.padding.xs, s.padding.sm, s.padding.xs },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = s.gap.sm,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER },
        },
    }, children_fn)
end

function M.window(title, options, children_fn)
    options = options or {}

    local win_id = tostring(options.id or title)
    local win_state = win_scope(win_id)
    local id = interact.create_id(nil, { id = "oswin##" .. win_id })

    local open = win_state.persistent("open", options.open ~= false)
    local minimized = win_state.persistent("minimized", false)
    local maximized = win_state.persistent("maximized", false)

    local min_size = options.min_size or { width = 220, height = 140 }
    local max_size = options.max_size

    local pos = win_state.persistent("pos", options.default_pos or { x = 140, y = 120 })
    local size = win_state.persistent("size", options.size or { width = 480, height = 360 })
    local z_index = win_state.persistent("z_index", options.z_index or 100)
    local restore_pos = win_state.persistent("restore_pos", pos)
    local restore_size = win_state.persistent("restore_size", size)

    if options.open ~= nil and options.open ~= open then
        open = options.open
        win_state.set_persistent("open", open)
    end

    if not open then
        _frame_windows[win_id] = { id = win_id, title = title, open = false, minimized = minimized, maximized = maximized, z_index = z_index }
        _frame_window_order[#_frame_window_order + 1] = _frame_windows[win_id]
        return { open = false, minimized = minimized, maximized = maximized, id = id }
    end

    if minimized then
        _frame_windows[win_id] = { id = win_id, title = title, open = true, minimized = true, maximized = maximized, z_index = z_index }
        _frame_window_order[#_frame_window_order + 1] = _frame_windows[win_id]
        return { open = true, minimized = true, maximized = maximized, id = id, z_index = z_index }
    end

    local ptr = interact.pointer()
    local win_rect = rect_from_pos_size(pos, size)

    local titlebar_h = options.titlebar_height or 28
    local titlebar_rect = { x = pos.x, y = pos.y, width = size.width, height = titlebar_h }
    -- Bring-to-front + focus based on hit-testing (prevents multiple overlapping windows
    -- from "all" seeing the press via geometry checks).
    local window_hit = interact.check(id, { capture = false })

    local focused_id = get_focused()
    local is_focused = (focused_id == win_id)

    local drag_id = interact.create_id(nil, { id = "oswin_drag##" .. win_id })
    local drag_resp = interact.check(drag_id)

    local resize_pressed = false
    if options.floating and options.resizable ~= false and not maximized and not minimized then
        local function handle_id(suffix)
            return interact.create_id_with_prefix("win_resize", "oswin_" .. win_id .. "_" .. suffix, {})
        end
        local suffixes = { "nw", "ne", "sw", "se", "n", "s", "w", "e" }
        for _, suf in ipairs(suffixes) do
            local hid = handle_id(suf)
            local r = interact.check(hid, { capture = false })
            if r.pressed then
                resize_pressed = true
                break
            end
        end
    end

    if (not options._wm_managed) and options.floating and (window_hit.pressed or drag_resp.pressed or resize_pressed) then
        _frame_any_window_pressed = true
        z_index = M.bring_to_front(win_id)
        is_focused = true
    end

    if drag_resp.active and options.movable ~= false and not maximized and not minimized then
        pos.x = pos.x + ptr.dx
        pos.y = pos.y + ptr.dy

        if (options.clamp_to_workspace ~= false) and (options.workspace_rect or _workspace_rect) then
            local wr = options.workspace_rect or _workspace_rect
            local min_vis = options.min_title_visible or 80
            pos.x = clamp(pos.x, wr.x - size.width + min_vis, wr.x + wr.width - min_vis)
            pos.y = clamp(pos.y, wr.y, wr.y + wr.height - titlebar_h)
        end

        win_state.set_persistent("pos", pos)
    end

    local function on_resize(which, dx, dy)
        if options.resizable == false or maximized or minimized then
            return
        end

        local px, py = pos.x, pos.y
        local w, h = size.width, size.height

        if which == "e" or which == "ne" or which == "se" then
            w = w + dx
        end
        if which == "s" or which == "sw" or which == "se" then
            h = h + dy
        end
        if which == "w" or which == "nw" or which == "sw" then
            px = px + dx
            w = w - dx
        end
        if which == "n" or which == "nw" or which == "ne" then
            py = py + dy
            h = h - dy
        end

        w = clamp(w, min_size.width, max_size and max_size.width)
        h = clamp(h, min_size.height, max_size and max_size.height)

        -- Prevent "inversion" when clamping under west/north resize.
        if (which == "w" or which == "nw" or which == "sw") and w == min_size.width and dx > 0 then
            px = pos.x
        end
        if (which == "n" or which == "nw" or which == "ne") and h == min_size.height and dy > 0 then
            py = pos.y
        end

        pos = { x = px, y = py }
        size = { width = w, height = h }

        if (options.clamp_to_workspace ~= false) and (options.workspace_rect or _workspace_rect) then
            local wr = options.workspace_rect or _workspace_rect
            local min_vis = options.min_title_visible or 80
            pos.x = clamp(pos.x, wr.x - size.width + min_vis, wr.x + wr.width - min_vis)
            pos.y = clamp(pos.y, wr.y, wr.y + wr.height - titlebar_h)
        end

        win_state.set_persistent("pos", pos)
        win_state.set_persistent("size", size)
    end

    if options.floating and options.resizable ~= false and not maximized and not minimized then
        resize_handles("oswin_" .. win_id, pos, size, z_index, options, on_resize)
    end

    -- Window root
    layout.element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.medium,
        border = { width = 1, color = is_focused and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border },
        layout = {
            sizing = size,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0,
        },
        floating = options.floating and { offset = pos, zIndex = z_index } or nil,
    }, function()
        -- Titlebar (drag target)
        layout.element({
            id = drag_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = titlebar_h },
                padding = { theme.spacing.padding.sm, theme.spacing.padding.xs, theme.spacing.padding.sm, theme.spacing.padding.xs },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER },
            },
        }, function()
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.button.size,
                fontWeight = "BOLD",
            })

            -- Spacer
            llay.Element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)

            -- Window controls
            local function control_btn(name, label)
                local bid = interact.create_id_with_prefix("oswin_btn", id._key .. "_" .. name, {})
                local resp = interact.check(bid)

                local bg = { 0, 0, 0, 0 }
                if resp.hovered then
                    bg = theme.visuals.colors.bg_fill.secondary
                elseif resp.active then
                    bg = theme.visuals.colors.bg_fill.tertiary
                end

                layout.element({
                    id = bid,
                    backgroundColor = bg,
                    cornerRadius = theme.visuals.corner_radius.tiny,
                    layout = { sizing = { width = 22, height = 20 } },
                }, function()
                    llay.Text(label, {
                        color = theme.visuals.colors.fg_stroke.text.primary,
                        fontSize = 14,
                        fontWeight = "BOLD",
                    })
                end)

                return resp
            end

            if options.minimizable ~= false then
                local r = control_btn("min", "–")
                if r.clicked then
                    minimized = true
                    win_state.set_persistent("minimized", true)
                end
            end

            if options.maximizable ~= false then
                local r = control_btn("max", maximized and "❐" or "□")
                if r.clicked then
                    if not maximized then
                        win_state.set_persistent("restore_pos", pos)
                        win_state.set_persistent("restore_size", size)
                    else
                        restore_pos = win_state.persistent("restore_pos", pos)
                        restore_size = win_state.persistent("restore_size", size)
                        pos = restore_pos
                        size = restore_size
                        win_state.set_persistent("pos", pos)
                        win_state.set_persistent("size", size)
                    end

                    maximized = not maximized
                    win_state.set_persistent("maximized", maximized)
                end
            end

            if options.closable ~= false then
                local r = control_btn("close", "×")
                if r.clicked then
                    open = false
                    win_state.set_persistent("open", false)
                end
            end
        end)

        -- Body
        if not minimized then
            layout.element({
                id = llay.ID_LOCAL("body"),
                layout = {
                    sizing = { width = "GROW", height = "GROW" },
                    padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                    childGap = theme.spacing.gap.sm,
                    layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                },
            }, children_fn)
        end
    end)

    -- Simple maximize behavior (uses last-known desktop size if provided by caller).
    if maximized and (options.workspace_rect or _workspace_rect) then
        local wr = options.workspace_rect or _workspace_rect
        local max_pos = { x = wr.x, y = wr.y }
        local max_size2 = { width = wr.width, height = wr.height }
        pos = max_pos
        size = max_size2
        win_state.set_persistent("pos", pos)
        win_state.set_persistent("size", size)
    end

    _frame_windows[win_id] = { id = win_id, title = title, open = true, minimized = false, maximized = maximized, z_index = z_index }
    _frame_window_order[#_frame_window_order + 1] = _frame_windows[win_id]

    return {
        open = open,
        minimized = minimized,
        maximized = maximized,
        id = id,
        z_index = z_index,
        rect = win_rect,
        titlebar_rect = titlebar_rect,
    }
end

function M.popup_z()
    return _z_popup
end

function M.window_state(win_id)
    return win_scope(win_id)
end

function M.set_open(win_id, open)
    local s = M.window_state(win_id)
    s.set_persistent("open", open == true)
    if open == true then
        s.set_persistent("minimized", false)
    end
end

function M.set_minimized(win_id, minimized)
    local s = M.window_state(win_id)
    s.set_persistent("minimized", minimized == true)
end

function M.close(win_id)
    local s = M.window_state(win_id)
    s.set_persistent("open", false)
end

function M.toggle_minimized(win_id)
    local s = M.window_state(win_id)
    local cur = s.persistent("minimized", false)
    s.set_persistent("minimized", not cur)
    return not cur
end

return M
