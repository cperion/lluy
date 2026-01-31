local geom = require("llui.graph_editor.geom")
local theme = require("llui.design.theme")

local M = {}

local function node_metrics(node, opts)
    local header_h = (opts.node and opts.node.header_h) or 26
    local pin_gap = (opts.node and opts.node.pin_gap) or 18
    local body_min_h = (opts.node and opts.node.body_min_h) or 48
    local pad = (opts.node and opts.node.pad) or 10

    local in_count = #(node.pins and node.pins.in_ or {})
    local out_count = #(node.pins and node.pins.out or {})
    local pins_rows = math.max(in_count, out_count)
    local pins_h = pins_rows * pin_gap + pad * 2
    local h = header_h + math.max(body_min_h, pins_h)

    local w = (node.size and node.size.w) or (opts.node and opts.node.w) or 220
    if node.size and node.size.h then
        h = node.size.h
    end

    return { w = w, h = h, header_h = header_h, pin_gap = pin_gap, pad = pad }
end

local function node_rect(node, m)
    return geom.rect(node.pos.x, node.pos.y, m.w, m.h)
end

local function header_rect(node, m)
    return geom.rect(node.pos.x, node.pos.y, m.w, m.header_h)
end

local function pin_positions(node, m)
    local pins = { in_ = {}, out = {} }
    local top = node.pos.y + m.header_h + m.pad
    local left_x = node.pos.x + m.pad
    local right_x = node.pos.x + m.w - m.pad

    for i, p in ipairs(node.pins and node.pins.in_ or {}) do
        local y = top + (i - 1) * m.pin_gap
        pins.in_[#pins.in_ + 1] = { id = p.id, dir = "in", node = node.id, x = left_x, y = y, pin = p }
    end
    for i, p in ipairs(node.pins and node.pins.out or {}) do
        local y = top + (i - 1) * m.pin_gap
        pins.out[#pins.out + 1] = { id = p.id, dir = "out", node = node.id, x = right_x, y = y, pin = p }
    end
    return pins
end

local function dist2_point_segment(px, py, ax, ay, bx, by)
    local abx = bx - ax
    local aby = by - ay
    local apx = px - ax
    local apy = py - ay
    local ab2 = abx * abx + aby * aby
    if ab2 <= 0.000001 then
        return geom.dist2(px, py, ax, ay)
    end
    local t = (apx * abx + apy * aby) / ab2
    if t < 0 then t = 0 end
    if t > 1 then t = 1 end
    local cx = ax + abx * t
    local cy = ay + aby * t
    return geom.dist2(px, py, cx, cy)
end

local function pin_world_pos(graph, ref, dir, opts)
    local node = graph.nodes and graph.nodes[ref.node] or nil
    if not node then return nil end
    local m = node_metrics(node, opts)
    local pins = pin_positions(node, m)
    local list = (dir == "out") and pins.out or pins.in_
    for _, pp in ipairs(list) do
        if pp.id == ref.pin then
            return { x = pp.x, y = pp.y }
        end
    end
    return nil
end

local function node_ids(graph)
    if graph.node_order then
        return graph.node_order
    end
    local ids = {}
    for id in pairs(graph.nodes or {}) do
        ids[#ids + 1] = id
    end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    return ids
end

function M.hit_test(graph, ctx, transform, opts)
    local hits = { connector = nil, entity = nil, link = nil, background = false }
    local mx, my = ctx.view.frame.mouse_world.x, ctx.view.frame.mouse_world.y

    local pin_r_px = (opts.pin and opts.pin.radius_px) or 6
    local pin_r_world = pin_r_px / ctx.view.zoom
    local pin_r2 = pin_r_world * pin_r_world

    local ids = node_ids(graph)
    for i = #ids, 1, -1 do
        local nid = ids[i]
        local node = graph.nodes[nid]
        if node and node.pos then
            local m = node_metrics(node, opts)
            local rect = node_rect(node, m)
            if geom.point_in_rect(mx, my, rect) then
                local hrect = header_rect(node, m)
                local drag_handle = geom.point_in_rect(mx, my, hrect) and "move" or nil
                hits.entity = { id = nid, drag_handle = drag_handle }

                local pins = pin_positions(node, m)
                for _, pp in ipairs(pins.out) do
                    if geom.dist2(mx, my, pp.x, pp.y) <= pin_r2 then
                        hits.connector = { kind = "pin", node = nid, pin = pp.id, dir = "out", type = pp.pin.type }
                        return hits
                    end
                end
                for _, pp in ipairs(pins.in_) do
                    if geom.dist2(mx, my, pp.x, pp.y) <= pin_r2 then
                        hits.connector = { kind = "pin", node = nid, pin = pp.id, dir = "in", type = pp.pin.type }
                        return hits
                    end
                end

                return hits
            end
        end
    end

    -- Link hit test (screen-space threshold)
    do
        local mxs, mys = ctx.pointer.x, ctx.pointer.y
        local threshold = (opts.link and opts.link.hit_px) or 10
        local threshold2 = threshold * threshold

        local best_d2 = nil
        local best = nil
        for idx, link in ipairs(graph.links or {}) do
            if link and link.from and link.to then
                local a_w = pin_world_pos(graph, link.from, "out", opts)
                local b_w = pin_world_pos(graph, link.to, "in", opts)
                if a_w and b_w then
                    local a = transform.world_to_screen(a_w.x, a_w.y)
                    local b = transform.world_to_screen(b_w.x, b_w.y)

                    local dx = math.max(40, math.abs(b.x - a.x) * 0.5)
                    local p0 = { x = a.x, y = a.y }
                    local p3 = { x = b.x, y = b.y }
                    local p1 = { x = a.x + dx, y = a.y }
                    local p2 = { x = b.x - dx, y = b.y }

                    local segments = 18
                    local prev = p0
                    local min_d2 = 1e30
                    for si = 1, segments do
                        local t = si / segments
                        local pt = geom.bezier3(p0, p1, p2, p3, t)
                        local d2 = dist2_point_segment(mxs, mys, prev.x, prev.y, pt.x, pt.y)
                        if d2 < min_d2 then
                            min_d2 = d2
                        end
                        prev = pt
                    end

                    if min_d2 <= threshold2 and (best_d2 == nil or min_d2 < best_d2) then
                        best_d2 = min_d2
                        best = { kind = "flow_link", id = link.id, index = idx, link = link }
                    end
                end
            end
        end

        hits.link = best
        if hits.link then
            return hits
        end
    end

    hits.background = true
    return hits
end

function M.box_select(graph, ctx, transform, a, b, opts)
    if not a or not b then
        return {}
    end
    local x1, y1 = math.min(a.x, b.x), math.min(a.y, b.y)
    local x2, y2 = math.max(a.x, b.x), math.max(a.y, b.y)
    local r = geom.rect(x1, y1, x2 - x1, y2 - y1)

    local out = {}
    for _, nid in ipairs(node_ids(graph)) do
        local node = graph.nodes[nid]
        if node and node.pos then
            local m = node_metrics(node, opts)
            local nr = node_rect(node, m)
            if geom.rect_intersects(r, nr) then
                out[#out + 1] = nid
            end
        end
    end
    return out
end

function M.drag_items(graph, ids, ctx, opts)
    local items = {}
    for _, id in ipairs(ids or {}) do
        local node = graph.nodes and graph.nodes[id] or nil
        if node and node.pos then
            items[#items + 1] = { id = id, from = { x = node.pos.x, y = node.pos.y } }
        end
    end
    return items
end

function M.can_begin_connect(graph, ctx, connector, opts)
    return connector and connector.kind == "pin" and connector.dir == "out"
end

function M.draw(graph, ctx, painter, opts)
    local render_flow = require("llui.graph_editor.render_flow")
    render_flow.draw(ctx, graph, painter, opts)
end

local function links_equal(a, b)
    return a and b and a.from and a.to and b.from and b.to
        and a.from.node == b.from.node and a.from.pin == b.from.pin and a.to.node == b.to.node and a.to.pin == b.to.pin
end

function M.apply(graph, edits, opts)
    opts = opts or {}
    local apply_preview = (opts.apply_preview ~= false)
    local changed = false

    for _, e in ipairs(edits or {}) do
        if e.kind == "entity/move" or (apply_preview and e.kind == "entity/move_preview") then
            local node = graph.nodes and graph.nodes[e.id] or nil
            if node and node.pos and e.to then
                node.pos.x = e.to.x
                node.pos.y = e.to.y
                changed = true
            end

        elseif e.kind == "connect/commit" and e.from and e.to then
            local from = e.from
            local to = e.to
            if from.kind == "pin" and to.kind == "pin" and from.dir == "out" and to.dir == "in" and from.type == to.type then
                graph.links = graph.links or {}
                local candidate = {
                    from = { node = from.node, pin = from.pin },
                    to = { node = to.node, pin = to.pin },
                }
                local exists = false
                for _, l in ipairs(graph.links) do
                    if links_equal(l, candidate) then
                        exists = true
                        break
                    end
                end
                if not exists then
                    graph.links[#graph.links + 1] = candidate
                    changed = true
                end
            end

        elseif e.kind == "link/delete" and e.link then
            if graph.links then
                local next = {}
                for _, l in ipairs(graph.links) do
                    local remove = false
                    if e.link.id ~= nil and l.id ~= nil and l.id == e.link.id then
                        remove = true
                    elseif e.link.link and links_equal(l, e.link.link) then
                        remove = true
                    end
                    if remove then
                        changed = true
                    else
                        next[#next + 1] = l
                    end
                end
                graph.links = next
            end
        end
    end

    return changed
end

return M
