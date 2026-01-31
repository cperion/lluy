local state = require("llui.state")
local interact = require("llui.interact")
local geom = require("llui.node.geom")
local hit = require("llui.node.hit")
local model = require("llui.node.model")

local M = {}

local function push_event(ctx, ev)
    ctx.events[#ctx.events + 1] = ev
end

local function default_can_connect(graph, from_ref, to_ref)
    local from_pin = model.get_pin(graph, from_ref)
    local to_pin = model.get_pin(graph, to_ref)
    if not from_pin or not to_pin then
        return false, "missing pin"
    end
    if from_pin.dir ~= "out" then
        return false, "from is not out"
    end
    if to_pin.dir ~= "in" then
        return false, "to is not in"
    end
    if from_pin.type ~= to_pin.type then
        return false, "type mismatch"
    end
    return true
end

local function load_view(graph_id, opts)
    local s = state.scope("node_editor_" .. tostring(graph_id))
    local v = s.persistent("view", nil)
    if v then
        return v, s
    end

    v = {
        pan = { x = 0, y = 0 },
        zoom = 1.0,
        zoom_target = 1.0,
        zoom_anchor = nil,
        hot = { kind = nil },
        active = { kind = nil },
        selection = { set = {}, order = {} },
        drag_node = { id = nil, start_world = nil, start_pos = nil },
        pan_drag = { start_screen = nil, start_pan = nil },
        box = { active = false, start_world = nil, end_world = nil },
        link = { active = false, from = nil, to_hover = nil, mouse_world = nil },
        minimap = { enabled = true, open = true, rect = nil, dragging = false, drag_offset = nil },
        frame = { rect = nil, mouse_screen = nil, mouse_world = nil },
    }

    local z = opts.zoom or {}
    v.zoom = z.default or 1.0
    v.zoom_target = v.zoom

    s.set_persistent("view", v)
    return v, s
end

function M.set_rect(ctx, rect)
    ctx.rect = rect
    ctx.view.frame.rect = rect

    local function screen_to_world(sx, sy)
        return {
            x = ctx.view.pan.x + (sx - rect.x) / ctx.view.zoom,
            y = ctx.view.pan.y + (sy - rect.y) / ctx.view.zoom,
        }
    end

    local function world_to_screen(wx, wy)
        return {
            x = rect.x + (wx - ctx.view.pan.x) * ctx.view.zoom,
            y = rect.y + (wy - ctx.view.pan.y) * ctx.view.zoom,
        }
    end

    local function world_rect_to_screen(rw)
        local p0 = world_to_screen(rw.x, rw.y)
        return {
            x = p0.x,
            y = p0.y,
            width = rw.width * ctx.view.zoom,
            height = rw.height * ctx.view.zoom,
        }
    end

    local function screen_rect_to_world(rs)
        local p0 = screen_to_world(rs.x, rs.y)
        return {
            x = p0.x,
            y = p0.y,
            width = rs.width / ctx.view.zoom,
            height = rs.height / ctx.view.zoom,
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
        local z_before = ctx.view.zoom_target or ctx.view.zoom
        local z_after = z_before

        if delta_steps > 0 then
            for _ = 1, delta_steps do z_after = z_after * factor end
        elseif delta_steps < 0 then
            for _ = 1, -delta_steps do z_after = z_after / factor end
        end

        z_after = clamp_zoom(z_after)

        ctx.view.zoom_target = z_after

        local smooth = (zo.smooth ~= false)
        if not smooth then
            local w_before = screen_to_world(cursor_sx, cursor_sy)
            ctx.view.zoom = z_after
            ctx.view.pan.x = w_before.x - (cursor_sx - rect.x) / z_after
            ctx.view.pan.y = w_before.y - (cursor_sy - rect.y) / z_after
            push_event(ctx, { kind = "view/zoom", zoom = ctx.view.zoom, pan = { x = ctx.view.pan.x, y = ctx.view.pan.y } })
        else
            local w_before = screen_to_world(cursor_sx, cursor_sy)
            ctx.view.zoom_anchor = {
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

    ctx.view.frame.mouse_world = ctx.transform.screen_to_world(ctx.pointer.x, ctx.pointer.y)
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
        local z_next = z_after
        if not smooth then
            local w_before = screen_to_world(cursor_sx, cursor_sy)
            view.zoom = z_after
            view.pan.x = w_before.x - (cursor_sx - rect.x) / z_after
            view.pan.y = w_before.y - (cursor_sy - rect.y) / z_after

            push_event(ctx, { kind = "view/zoom", zoom = view.zoom, pan = { x = view.pan.x, y = view.pan.y } })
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
end

local function update_zoom_smooth(ctx)
    local zo = ctx.opts.zoom or {}
    if zo.smooth == false then
        return
    end

    local target = ctx.view.zoom_target or ctx.view.zoom
    local z = ctx.view.zoom
    local next = z + (target - z) * 0.25
    if math.abs(next - z) < 0.0005 then
        next = target
    end
    if next ~= z then
        ctx.view.zoom = next
        if ctx.view.zoom_anchor and ctx.view.zoom_anchor.world and ctx.view.zoom_anchor.screen then
            local a = ctx.view.zoom_anchor
            local rect = ctx.rect
            ctx.view.pan.x = a.world.x - (a.screen.x - rect.x) / next
            ctx.view.pan.y = a.world.y - (a.screen.y - rect.y) / next
        end
        push_event(ctx, { kind = "view/zoom", zoom = next, pan = { x = ctx.view.pan.x, y = ctx.view.pan.y } })
    end

    if ctx.view.zoom_anchor and ctx.view.zoom == target then
        ctx.view.zoom_anchor = nil
    end
end

local function selection_set(view, ids)
    view.selection.set = {}
    view.selection.order = {}
    for _, id in ipairs(ids) do
        local k = tostring(id)
        if not view.selection.set[k] then
            view.selection.set[k] = true
            view.selection.order[#view.selection.order + 1] = id
        end
    end
end

local function selection_contains(view, id)
    return view.selection.set[tostring(id)] == true
end

local function selection_ids(view)
    return view.selection.order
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

local function point_in_canvas(ctx)
    local p = ctx.pointer
    return geom.point_in_rect(p.x, p.y, ctx.rect)
end

local function compute_minimap_rect(ctx)
    local opts = ctx.opts.minimap or {}
    if opts.enabled == false then
        ctx.view.minimap.rect = nil
        return nil
    end

    local w = (opts.size and opts.size.w) or 220
    local h = (opts.size and opts.size.h) or 160
    local pad = opts.padding or 10

    local r = geom.rect(ctx.rect.x + ctx.rect.width - w - pad, ctx.rect.y + ctx.rect.height - h - pad, w, h)
    ctx.view.minimap.rect = r
    return r
end

local function point_in_minimap(ctx)
    local mmr = ctx.view.minimap.rect or compute_minimap_rect(ctx)
    if not mmr then return false end
    local p = ctx.pointer
    return geom.point_in_rect(p.x, p.y, mmr)
end

local function minimap_center_view_on(ctx, graph, screen_x, screen_y)
    local mmr = ctx.view.minimap.rect
    if not mmr then return end

    local bounds = ctx._graph_bounds
    if not bounds then return end

    local opts = ctx.opts.minimap or {}
    local w = mmr.width
    local h = mmr.height
    local scale_x = (w - 12) / bounds.width
    local scale_y = (h - 12) / bounds.height
    local scale = math.min(scale_x, scale_y)

    local lx = geom.clamp(screen_x - (mmr.x + 6), 0, w - 12)
    local ly = geom.clamp(screen_y - (mmr.y + 6), 0, h - 12)

    local world_x = bounds.x + lx / scale
    local world_y = bounds.y + ly / scale

    local view_world = ctx.transform.screen_rect_to_world(ctx.rect)
    ctx.view.pan.x = world_x - view_world.width / 2
    ctx.view.pan.y = world_y - view_world.height / 2
    push_event(ctx, { kind = "view/pan", pan = { x = ctx.view.pan.x, y = ctx.view.pan.y } })
end

local function compute_graph_bounds(ctx, graph)
    local minx, miny, maxx, maxy = nil, nil, nil, nil
    for _, nid in ipairs(model.node_ids(graph)) do
        local node = graph.nodes[nid]
        if node and node.pos then
            local r, _ = hit.node_rect(node, ctx.opts)
            minx = (minx == nil) and r.x or math.min(minx, r.x)
            miny = (miny == nil) and r.y or math.min(miny, r.y)
            maxx = (maxx == nil) and (r.x + r.width) or math.max(maxx, r.x + r.width)
            maxy = (maxy == nil) and (r.y + r.height) or math.max(maxy, r.y + r.height)
        end
    end
    if minx == nil then
        return geom.rect(0, 0, 1, 1)
    end
    return geom.rect(minx, miny, maxx - minx, maxy - miny)
end

function M.begin(graph_id, rect, opts)
    opts = opts or {}

    local view, scope = load_view(graph_id, opts)

    local ctx = {
        graph_id = graph_id,
        rect = rect,
        opts = opts,
        view = view,
        _scope = scope,
        events = {},
        pointer = interact.pointer(),
        wheel = interact.wheel(),
    }

    view.frame.rect = rect
    view.frame.mouse_screen = { x = ctx.pointer.x, y = ctx.pointer.y }

    make_transform(ctx)
    view.frame.mouse_world = ctx.transform.screen_to_world(ctx.pointer.x, ctx.pointer.y)

    return ctx
end

function M.update(ctx, graph)
    update_zoom_smooth(ctx)

    local in_canvas = point_in_canvas(ctx)
    local p = ctx.pointer

    ctx._graph_bounds = compute_graph_bounds(ctx, graph)
    compute_minimap_rect(ctx)

    if (ctx.opts.minimap and ctx.opts.minimap.enabled ~= false) and in_canvas then
        if p.pressed and point_in_minimap(ctx) then
            ctx.view.active.kind = "minimap"
            ctx.view.minimap.dragging = true
            minimap_center_view_on(ctx, graph, p.x, p.y)
        end
    end

    if p.released and ctx.view.active.kind == "minimap" then
        ctx.view.active.kind = nil
        ctx.view.minimap.dragging = false
    end

    if ctx.view.active.kind == "minimap" and ctx.view.minimap.dragging then
        minimap_center_view_on(ctx, graph, p.x, p.y)
        return
    end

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

    if not in_canvas and ctx.view.active.kind == nil then
        return
    end

    ctx.hits = hit.hit_test(ctx, graph)

    local alt = interact.key_down(interact.Key.LEFT_ALT) or interact.key_down(interact.Key.RIGHT_ALT)
    local shift = interact.key_down(interact.Key.LEFT_SHIFT) or interact.key_down(interact.Key.RIGHT_SHIFT)

    if ctx.view.active.kind == nil and in_canvas and ctx.hits.link
        and (interact.key_pressed(interact.Key.DELETE) or interact.key_pressed(interact.Key.BACKSPACE))
    then
        push_event(ctx, {
            kind = "link/remove",
            id = ctx.hits.link.id,
            index = ctx.hits.link.index,
            link = ctx.hits.link.link,
        })
        return
    end

    if ctx.view.active.kind == "drag_node" then
        if p.released then
            local start_world = ctx.view.drag_node.start_world
            local mw = ctx.view.frame.mouse_world
            local dx = mw.x - start_world.x
            local dy = mw.y - start_world.y

            for _, item in ipairs(ctx.view.drag_node.items or {}) do
                local to = { x = item.from.x + dx, y = item.from.y + dy }
                if item.from.x ~= to.x or item.from.y ~= to.y then
                    push_event(ctx, { kind = "node/move", id = item.id, from = item.from, to = to })
                end
            end

            ctx.view.active.kind = nil
            ctx.view.drag_node = { start_world = nil, items = nil }
        else
            local start_world = ctx.view.drag_node.start_world
            local mw = ctx.view.frame.mouse_world
            local dx = mw.x - start_world.x
            local dy = mw.y - start_world.y

            for _, item in ipairs(ctx.view.drag_node.items or {}) do
                local to = { x = item.from.x + dx, y = item.from.y + dy }
                push_event(ctx, { kind = "node/move_preview", id = item.id, to = to })
            end
        end
        return
    end

    if ctx.view.active.kind == "pan" then
        if p.released then
            ctx.view.active.kind = nil
            ctx.view.pan_drag = { start_screen = nil, start_pan = nil }
        else
            local ss = ctx.view.pan_drag.start_screen
            local sp = ctx.view.pan_drag.start_pan
            local dx = (p.x - ss.x) / ctx.view.zoom
            local dy = (p.y - ss.y) / ctx.view.zoom
            ctx.view.pan.x = sp.x - dx
            ctx.view.pan.y = sp.y - dy
            push_event(ctx, { kind = "view/pan", pan = { x = ctx.view.pan.x, y = ctx.view.pan.y } })
        end
        return
    end

    if ctx.view.active.kind == "box" then
        if p.released then
            ctx.view.active.kind = nil
            ctx.view.box.active = false

            local a = ctx.view.box.start_world
            local b = ctx.view.box.end_world
            local x1, y1 = math.min(a.x, b.x), math.min(a.y, b.y)
            local x2, y2 = math.max(a.x, b.x), math.max(a.y, b.y)
            local r = geom.rect(x1, y1, x2 - x1, y2 - y1)

            local selected = {}
            for _, nid in ipairs(model.node_ids(graph)) do
                local node = graph.nodes[nid]
                if node and node.pos then
                    local nr, _ = hit.node_rect(node, ctx.opts)
                    if geom.rect_intersects(r, nr) then
                        selected[#selected + 1] = nid
                    end
                end
            end

            if shift then
                local merged = {}
                local seen = {}
                for _, nid in ipairs(selection_ids(ctx.view)) do
                    local k = tostring(nid)
                    if not seen[k] then
                        merged[#merged + 1] = nid
                        seen[k] = true
                    end
                end
                for _, nid in ipairs(selected) do
                    local k = tostring(nid)
                    if not seen[k] then
                        merged[#merged + 1] = nid
                        seen[k] = true
                    end
                end
                selection_set(ctx.view, merged)
                push_event(ctx, { kind = "select/set", ids = merged })
            else
                selection_set(ctx.view, selected)
                push_event(ctx, { kind = "select/set", ids = selected })
            end

            ctx.view.box.start_world = nil
            ctx.view.box.end_world = nil
        else
            ctx.view.box.end_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }
        end
        return
    end

    if ctx.view.active.kind == "link" then
        if p.released then
            local from_ref = ctx.view.link.from
            local to_ref = ctx.view.link.to_hover

            if from_ref and to_ref and to_ref.dir == "in" then
                local can = ctx.opts.can_connect or default_can_connect
                local ok, reason = can(graph, { node = from_ref.node, pin = from_ref.pin }, { node = to_ref.node, pin = to_ref.pin })
                push_event(ctx, {
                    kind = "link/request",
                    from = { node = from_ref.node, pin = from_ref.pin },
                    to = { node = to_ref.node, pin = to_ref.pin },
                    ok = ok,
                    reason = reason,
                })
                if ok then
                    push_event(ctx, {
                        kind = "link/add",
                        link = { from = { node = from_ref.node, pin = from_ref.pin }, to = { node = to_ref.node, pin = to_ref.pin } },
                    })
                end
            end

            ctx.view.active.kind = nil
            ctx.view.link = { active = false, from = nil, to_hover = nil, mouse_world = nil }
        else
            if ctx.hits.pin and ctx.hits.pin.dir == "in" then
                ctx.view.link.to_hover = { node = ctx.hits.pin.node, pin = ctx.hits.pin.pin, dir = "in" }
            else
                ctx.view.link.to_hover = nil
            end
            ctx.view.link.mouse_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }
        end
        return
    end

    if in_canvas and interact.key_pressed(interact.Key.F) then
        local bounds = nil
        if shift and #selection_ids(ctx.view) > 0 then
            local minx, miny, maxx, maxy = nil, nil, nil, nil
            for _, nid in ipairs(selection_ids(ctx.view)) do
                local node = graph.nodes[nid]
                if node and node.pos then
                    local r, _ = hit.node_rect(node, ctx.opts)
                    minx = (minx == nil) and r.x or math.min(minx, r.x)
                    miny = (miny == nil) and r.y or math.min(miny, r.y)
                    maxx = (maxx == nil) and (r.x + r.width) or math.max(maxx, r.x + r.width)
                    maxy = (maxy == nil) and (r.y + r.height) or math.max(maxy, r.y + r.height)
                end
            end
            if minx ~= nil then
                bounds = geom.rect(minx, miny, maxx - minx, maxy - miny)
            end
        end

        bounds = bounds or ctx._graph_bounds
        local pad = 40
        local target_w = math.max(1, bounds.width + pad)
        local target_h = math.max(1, bounds.height + pad)

        local zx = ctx.rect.width / target_w
        local zy = ctx.rect.height / target_h
        local z = ctx.transform.clamp_zoom(math.min(zx, zy))

        ctx.view.zoom_target = z
        if (ctx.opts.zoom or {}).smooth == false then
            ctx.view.zoom = z
        end

        ctx.view.pan.x = bounds.x - (ctx.rect.width / z - bounds.width) / 2
        ctx.view.pan.y = bounds.y - (ctx.rect.height / z - bounds.height) / 2
        push_event(ctx, { kind = "view/frame", zoom = ctx.view.zoom, pan = { x = ctx.view.pan.x, y = ctx.view.pan.y } })
    end

    if p.pressed then
        if alt and ctx.hits.background then
            ctx.view.active.kind = "pan"
            ctx.view.pan_drag.start_screen = { x = p.x, y = p.y }
            ctx.view.pan_drag.start_pan = { x = ctx.view.pan.x, y = ctx.view.pan.y }
            return
        end

        if ctx.hits.pin and ctx.hits.pin.dir == "out" then
            ctx.view.active.kind = "link"
            ctx.view.link.active = true
            ctx.view.link.from = { node = ctx.hits.pin.node, pin = ctx.hits.pin.pin }
            ctx.view.link.to_hover = nil
            ctx.view.link.mouse_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }
            return
        end

        if ctx.hits.node_header then
            local nid = ctx.hits.node_header.id
            ctx.view.active.kind = "drag_node"
            ctx.view.drag_node.start_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }

            if shift then
                selection_toggle(ctx.view, nid)
                push_event(ctx, { kind = "select/toggle", id = nid })
            elseif not selection_contains(ctx.view, nid) then
                selection_set(ctx.view, { nid })
                push_event(ctx, { kind = "select/set", ids = { nid } })
            end

            local ids = selection_ids(ctx.view)
            local items = {}
            for _, id in ipairs(ids) do
                local node = model.get_node(graph, id)
                if node and node.pos then
                    items[#items + 1] = { id = id, from = { x = node.pos.x, y = node.pos.y } }
                end
            end
            ctx.view.drag_node.items = items
            return
        end

        if ctx.hits.node_body then
            local nid = ctx.hits.node_body.id
            if shift then
                selection_toggle(ctx.view, nid)
                push_event(ctx, { kind = "select/toggle", id = nid })
            else
                selection_set(ctx.view, { nid })
                push_event(ctx, { kind = "select/set", ids = { nid } })
            end
            return
        end

        if ctx.hits.background then
            ctx.view.active.kind = "box"
            ctx.view.box.active = true
            ctx.view.box.start_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }
            ctx.view.box.end_world = { x = ctx.view.frame.mouse_world.x, y = ctx.view.frame.mouse_world.y }
            return
        end
    end
end

function M.persist(ctx)
    ctx._scope.set_persistent("view", ctx.view)
end

return M
