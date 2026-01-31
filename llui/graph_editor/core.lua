local state_mod = require("llui.graph_editor.state")
local geom = require("llui.graph_editor.geom")
local interact = require("llui.interact")

local M = {}

local function push(edits, ev)
    edits[#edits + 1] = ev
end

local function selection_set(view, ids)
    view.selection.set = {}
    view.selection.order = {}
    for _, id in ipairs(ids or {}) do
        local k = tostring(id)
        if not view.selection.set[k] then
            view.selection.set[k] = true
            view.selection.order[#view.selection.order + 1] = id
        end
    end
end

local function selection_toggle(view, id)
    local k = tostring(id)
    if view.selection.set[k] then
        view.selection.set[k] = nil
        local next = {}
        for _, v in ipairs(view.selection.order) do
            if tostring(v) ~= k then
                next[#next + 1] = v
            end
        end
        view.selection.order = next
    else
        view.selection.set[k] = true
        view.selection.order[#view.selection.order + 1] = id
    end
end

local function selection_contains(view, id)
    return view.selection.set[tostring(id)] == true
end

local function selection_ids(view)
    return view.selection.order
end

local function compute_minimap_rect(rect, minimap_opts)
    minimap_opts = minimap_opts or {}
    if minimap_opts.enabled == false then
        return nil
    end
    local w = (minimap_opts.size and minimap_opts.size.w) or 220
    local h = (minimap_opts.size and minimap_opts.size.h) or 160
    local pad = minimap_opts.padding or 10
    return geom.rect(rect.x + rect.width - w - pad, rect.y + rect.height - h - pad, w, h)
end

local function make_transform(ctx)
    local rect = ctx.rect
    local view = ctx.view

    local function screen_to_world(sx, sy)
        return {
            x = view.pan.x + (sx - rect.x) / view.zoom,
            y = view.pan.y + (sy - rect.y) / view.zoom,
        }
    end

    local function world_to_screen(wx, wy)
        return {
            x = rect.x + (wx - view.pan.x) * view.zoom,
            y = rect.y + (wy - view.pan.y) * view.zoom,
        }
    end

    local function world_rect_to_screen(rw)
        local p0 = world_to_screen(rw.x, rw.y)
        return {
            x = p0.x,
            y = p0.y,
            width = rw.width * view.zoom,
            height = rw.height * view.zoom,
        }
    end

    local function screen_rect_to_world(rs)
        local p0 = screen_to_world(rs.x, rs.y)
        return {
            x = p0.x,
            y = p0.y,
            width = rs.width / view.zoom,
            height = rs.height / view.zoom,
        }
    end

    local function clamp_zoom(z)
        local zo = ctx.opts.zoom or {}
        local minz = zo.min or 0.2
        local maxz = zo.max or 2.5
        return geom.clamp(z, minz, maxz)
    end

    local function apply_zoom_at(delta_steps, cursor_sx, cursor_sy)
        local zo = ctx.opts.zoom or {}
        local step = zo.step or 0.1
        local factor = 1 + step
        local z_before = view.zoom_target or view.zoom
        local z_after = z_before

        if delta_steps > 0 then
            for _ = 1, delta_steps do z_after = z_after * factor end
        elseif delta_steps < 0 then
            for _ = 1, -delta_steps do z_after = z_after / factor end
        end

        z_after = clamp_zoom(z_after)
        view.zoom_target = z_after

        local smooth = (zo.smooth ~= false)
        if not smooth then
            local w_before = screen_to_world(cursor_sx, cursor_sy)
            view.zoom = z_after
            view.pan.x = w_before.x - (cursor_sx - rect.x) / z_after
            view.pan.y = w_before.y - (cursor_sy - rect.y) / z_after
            push(ctx.edits, { kind = "viewport/zoom", zoom = view.zoom, pan = { x = view.pan.x, y = view.pan.y } })
        else
            local w_before = screen_to_world(cursor_sx, cursor_sy)
            view.zoom_anchor = {
                world = { x = w_before.x, y = w_before.y },
                screen = { x = cursor_sx, y = cursor_sy },
            }
        end
    end

    ctx.transform = {
        screen_to_world = screen_to_world,
        world_to_screen = world_to_screen,
        world_rect_to_screen = world_rect_to_screen,
        screen_rect_to_world = screen_rect_to_world,
        clamp_zoom = clamp_zoom,
        apply_zoom_at = apply_zoom_at,
    }

    view.frame.mouse_world = screen_to_world(ctx.pointer.x, ctx.pointer.y)
end

local function update_zoom_smooth(ctx)
    local zo = ctx.opts.zoom or {}
    if zo.smooth == false then
        return
    end
    local view = ctx.view
    local rect = ctx.rect
    local target = view.zoom_target or view.zoom
    local z = view.zoom
    local next = z + (target - z) * 0.25
    if math.abs(next - z) < 0.0005 then
        next = target
    end
    if next ~= z then
        view.zoom = next
        if view.zoom_anchor then
            local a = view.zoom_anchor
            view.pan.x = a.world.x - (a.screen.x - rect.x) / next
            view.pan.y = a.world.y - (a.screen.y - rect.y) / next
        end
        push(ctx.edits, { kind = "viewport/zoom", zoom = next, pan = { x = view.pan.x, y = view.pan.y } })
    end
    if view.zoom_anchor and view.zoom == target then
        view.zoom_anchor = nil
    end
end

function M.begin(editor_id, rect, opts)
    opts = opts or {}
    local view, scope = state_mod.load(editor_id, opts.defaults)

    local ctx = {
        editor_id = editor_id,
        rect = rect,
        opts = opts,
        view = view,
        _scope = scope,
        edits = {},
        pointer = interact.pointer(),
        wheel = interact.wheel(),
    }

    view.frame.rect = rect
    view.frame.mouse_screen = { x = ctx.pointer.x, y = ctx.pointer.y }
    view.minimap.rect = compute_minimap_rect(rect, opts.minimap)

    make_transform(ctx)
    return ctx
end

function M.set_rect(ctx, rect)
    ctx.rect = rect
    ctx.view.frame.rect = rect
    ctx.view.minimap.rect = compute_minimap_rect(rect, ctx.opts.minimap)
    make_transform(ctx)
end

function M.update(ctx, graph, dialect)
    update_zoom_smooth(ctx)

    local view = ctx.view
    local p = ctx.pointer

    local in_canvas = geom.point_in_rect(p.x, p.y, ctx.rect)
    if not in_canvas and view.active.kind == nil then
        return
    end

    -- wheel -> zoom
    local wheel_steps = 0
    if in_canvas and ctx.wheel and ctx.wheel.y and ctx.wheel.y ~= 0 then
        local wy = ctx.wheel.y
        if wy > 0 then
            wheel_steps = math.floor(wy + 0.5)
        else
            wheel_steps = -math.floor((-wy) + 0.5)
        end
        if wheel_steps == 0 then
            wheel_steps = (wy > 0) and 1 or -1
        end
    end
    if wheel_steps ~= 0 then
        ctx.transform.apply_zoom_at(wheel_steps, p.x, p.y)
    end

    -- dialect hit test
    ctx.hits = dialect.hit_test(graph, ctx, ctx.transform, ctx.opts)

    local alt = interact.key_down(interact.Key.LEFT_ALT) or interact.key_down(interact.Key.RIGHT_ALT)
    local shift = interact.key_down(interact.Key.LEFT_SHIFT) or interact.key_down(interact.Key.RIGHT_SHIFT)

    -- delete hovered link
    if view.active.kind == nil and in_canvas and ctx.hits and ctx.hits.link
        and (interact.key_pressed(interact.Key.DELETE) or interact.key_pressed(interact.Key.BACKSPACE))
    then
        push(ctx.edits, { kind = "link/delete", link = ctx.hits.link })
        return
    end

    -- active gestures
    if view.active.kind == "pan" then
        if p.released then
            view.active.kind = nil
            view.pan_drag = { start_screen = nil, start_pan = nil }
        else
            local ss = view.pan_drag.start_screen
            local sp = view.pan_drag.start_pan
            local dx = (p.x - ss.x) / view.zoom
            local dy = (p.y - ss.y) / view.zoom
            view.pan.x = sp.x - dx
            view.pan.y = sp.y - dy
            push(ctx.edits, { kind = "viewport/pan", pan = { x = view.pan.x, y = view.pan.y } })
        end
        return
    end

    if view.active.kind == "box" then
        if p.released then
            view.active.kind = nil
            view.box.active = false
            local selected = dialect.box_select(graph, ctx, ctx.transform, view.box.start_world, view.box.end_world, ctx.opts)

            if shift then
                local merged = {}
                local seen = {}
                for _, nid in ipairs(selection_ids(view)) do
                    local k = tostring(nid)
                    if not seen[k] then
                        merged[#merged + 1] = nid
                        seen[k] = true
                    end
                end
                for _, nid in ipairs(selected or {}) do
                    local k = tostring(nid)
                    if not seen[k] then
                        merged[#merged + 1] = nid
                        seen[k] = true
                    end
                end
                selection_set(view, merged)
                push(ctx.edits, { kind = "select/set", ids = merged })
            else
                selection_set(view, selected or {})
                push(ctx.edits, { kind = "select/set", ids = selected or {} })
            end

            view.box.start_world = nil
            view.box.end_world = nil
        else
            view.box.end_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
        end
        return
    end

    if view.active.kind == "drag" then
        if p.released then
            local start_world = view.drag.start_world
            local mw = view.frame.mouse_world
            local dx = mw.x - start_world.x
            local dy = mw.y - start_world.y

            for _, item in ipairs(view.drag.items or {}) do
                local to = { x = item.from.x + dx, y = item.from.y + dy }
                push(ctx.edits, { kind = "entity/move", id = item.id, from = item.from, to = to })
            end

            view.active.kind = nil
            view.drag = { start_world = nil, items = nil }
        else
            local start_world = view.drag.start_world
            local mw = view.frame.mouse_world
            local dx = mw.x - start_world.x
            local dy = mw.y - start_world.y

            for _, item in ipairs(view.drag.items or {}) do
                local to = { x = item.from.x + dx, y = item.from.y + dy }
                push(ctx.edits, { kind = "entity/move_preview", id = item.id, to = to })
            end
        end
        return
    end

    if view.active.kind == "connect" then
        if p.released then
            local from = view.connect.from
            local to = view.connect.to_hover
            push(ctx.edits, { kind = "connect/request", from = from, to = to })
            if from and to then
                push(ctx.edits, { kind = "connect/commit", from = from, to = to })
            end
            view.active.kind = nil
            view.connect = { active = false, from = nil, to_hover = nil, mouse_world = nil }
        else
            view.connect.to_hover = (ctx.hits and ctx.hits.connector) or nil
            view.connect.mouse_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
        end
        return
    end

    -- begin gestures
    if p.pressed then
        if alt and (ctx.hits and ctx.hits.background) then
            view.active.kind = "pan"
            view.pan_drag.start_screen = { x = p.x, y = p.y }
            view.pan_drag.start_pan = { x = view.pan.x, y = view.pan.y }
            return
        end

        if ctx.hits and ctx.hits.connector and dialect.can_begin_connect(graph, ctx, ctx.hits.connector, ctx.opts) then
            view.active.kind = "connect"
            view.connect.active = true
            view.connect.from = ctx.hits.connector
            view.connect.to_hover = nil
            view.connect.mouse_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
            return
        end

        if ctx.hits and ctx.hits.entity and ctx.hits.entity.drag_handle == "move" then
            local id = ctx.hits.entity.id

            if shift then
                selection_toggle(view, id)
                push(ctx.edits, { kind = "select/toggle", id = id })
            elseif not selection_contains(view, id) then
                selection_set(view, { id })
                push(ctx.edits, { kind = "select/set", ids = { id } })
            end

            local ids = selection_ids(view)
            view.active.kind = "drag"
            view.drag.start_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
            view.drag.items = dialect.drag_items(graph, ids, ctx, ctx.opts)
            return
        end

        if ctx.hits and ctx.hits.entity then
            local id = ctx.hits.entity.id
            if shift then
                selection_toggle(view, id)
                push(ctx.edits, { kind = "select/toggle", id = id })
            else
                selection_set(view, { id })
                push(ctx.edits, { kind = "select/set", ids = { id } })
            end
            return
        end

        if ctx.hits and ctx.hits.background then
            view.active.kind = "box"
            view.box.active = true
            view.box.start_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
            view.box.end_world = { x = view.frame.mouse_world.x, y = view.frame.mouse_world.y }
            return
        end
    end
end

function M.persist(ctx)
    state_mod.persist(ctx._scope, ctx.view)
end

return M

