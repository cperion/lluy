local geom = require("llui.node.geom")
local model = require("llui.node.model")

local M = {}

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

    return {
        w = w,
        h = h,
        header_h = header_h,
        pin_gap = pin_gap,
        pad = pad,
    }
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
        pins.in_[#pins.in_ + 1] = { pin = p, x = left_x, y = y }
    end
    for i, p in ipairs(node.pins and node.pins.out or {}) do
        local y = top + (i - 1) * m.pin_gap
        pins.out[#pins.out + 1] = { pin = p, x = right_x, y = y }
    end

    return pins
end

function M.node_metrics(node, opts)
    return node_metrics(node, opts)
end

function M.node_rect(node, opts)
    local m = node_metrics(node, opts)
    return node_rect(node, m), m
end

function M.pin_positions(node, opts)
    local m = node_metrics(node, opts)
    return pin_positions(node, m), m
end

function M.hit_test(ctx, graph)
    local hits = {
        pin = nil,
        node_header = nil,
        node_body = nil,
        link = nil,
        background = false,
    }

    local mx, my = ctx.view.frame.mouse_world.x, ctx.view.frame.mouse_world.y
    local pin_r_px = (ctx.opts.pin and ctx.opts.pin.radius_px) or 6
    local pin_r_world = pin_r_px / ctx.view.zoom
    local pin_r2 = pin_r_world * pin_r_world

    local node_ids = model.node_ids(graph)
    for i = #node_ids, 1, -1 do
        local nid = node_ids[i]
        local node = graph.nodes[nid]
        if node and node.pos then
            local rect, m = M.node_rect(node, ctx.opts)

            if geom.point_in_rect(mx, my, rect) then
                local hrect = header_rect(node, m)
                if geom.point_in_rect(mx, my, hrect) then
                    hits.node_header = { id = nid }
                else
                    hits.node_body = { id = nid }
                end

                local pins = pin_positions(node, m)

                for _, pp in ipairs(pins.out) do
                    if geom.dist2(mx, my, pp.x, pp.y) <= pin_r2 then
                        hits.pin = { node = nid, pin = pp.pin.id, dir = "out" }
                        return hits
                    end
                end
                for _, pp in ipairs(pins.in_) do
                    if geom.dist2(mx, my, pp.x, pp.y) <= pin_r2 then
                        hits.pin = { node = nid, pin = pp.pin.id, dir = "in" }
                        return hits
                    end
                end

                return hits
            end
        end
    end

    -- Link hit test (screen-space threshold so it feels consistent across zoom)
    do
        local mxs, mys = ctx.pointer.x, ctx.pointer.y
        local threshold = (ctx.opts.link and ctx.opts.link.hit_px) or 10
        local threshold2 = threshold * threshold

        local function pin_world_pos(graph2, ref, dir)
            local node = model.get_node(graph2, ref.node)
            if not node then
                return nil
            end

            local pins, _ = M.pin_positions(node, ctx.opts)
            local list = (dir == "out") and pins.out or pins.in_
            for _, pp in ipairs(list) do
                if pp.pin.id == ref.pin then
                    return { x = pp.x, y = pp.y }
                end
            end
            return nil
        end

        local best_d2 = nil
        local best = nil

        for idx, link in ipairs(graph.links or {}) do
            if link and link.from and link.to then
                local a_w = pin_world_pos(graph, link.from, "out")
                local b_w = pin_world_pos(graph, link.to, "in")
                if a_w and b_w then
                    local a = ctx.transform.world_to_screen(a_w.x, a_w.y)
                    local b = ctx.transform.world_to_screen(b_w.x, b_w.y)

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
                        best = {
                            id = link.id,
                            index = idx,
                            link = {
                                from = { node = link.from.node, pin = link.from.pin },
                                to = { node = link.to.node, pin = link.to.pin },
                            },
                        }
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

return M
