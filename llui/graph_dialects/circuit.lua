-- CircuitDialect (logical SoT).
-- Graph shape (suggested):
-- graph.components[id] = { id, name, pos={x,y}, size={w,h}, ports={ {id,name,side,type}, ... } }
-- graph.nets = { { id="net1", members={ {comp="u1", port="out"}, ... } }, ... }
-- graph.presentation = { wires = { ["u1:out"] = { bends = {...} } } } -- optional

local geom = require("llui.graph_editor.geom")
local theme = require("llui.design.theme")

local M = {}

local function component_ids(graph)
    if graph.component_order then
        return graph.component_order
    end
    local ids = {}
    for id in pairs(graph.components or {}) do
        ids[#ids + 1] = id
    end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    return ids
end

local function comp_rect(comp, opts)
    local w = (comp.size and comp.size.w) or (opts.component and opts.component.w) or 180
    local h = (comp.size and comp.size.h) or (opts.component and opts.component.h) or 120
    return geom.rect(comp.pos.x, comp.pos.y, w, h)
end

local function port_layout(comp, opts)
    local pad = (opts.component and opts.component.pad) or 10
    local port_gap = (opts.component and opts.component.port_gap) or 18
    local port_pad = (opts.component and opts.component.port_pad) or 14
    return { pad = pad, port_gap = port_gap, port_pad = port_pad }
end

local function ports_by_side(comp)
    local out = { left = {}, right = {}, top = {}, bottom = {} }
    for _, p in ipairs(comp.ports or {}) do
        local side = p.side or "left"
        out[side] = out[side] or {}
        out[side][#out[side] + 1] = p
    end
    return out
end

local function port_positions(comp, opts)
    local r = comp_rect(comp, opts)
    local l = port_layout(comp, opts)
    local sides = ports_by_side(comp)

    local pos = {}

    local function place_vertical(list, x, y0, y1, dir)
        local n = #list
        if n == 0 then return end
        local h = y1 - y0
        local step = (n > 1) and (h / (n - 1)) or 0
        for i, p in ipairs(list) do
            local y = (n > 1) and (y0 + (i - 1) * step) or (y0 + h * 0.5)
            pos[#pos + 1] = { kind = "port", comp = comp.id, port = p.id, dir = dir, type = p.type, x = x, y = y, port_def = p }
        end
    end

    local function place_horizontal(list, y, x0, x1, dir)
        local n = #list
        if n == 0 then return end
        local w = x1 - x0
        local step = (n > 1) and (w / (n - 1)) or 0
        for i, p in ipairs(list) do
            local x = (n > 1) and (x0 + (i - 1) * step) or (x0 + w * 0.5)
            pos[#pos + 1] = { kind = "port", comp = comp.id, port = p.id, dir = dir, type = p.type, x = x, y = y, port_def = p }
        end
    end

    local y0 = r.y + l.port_pad
    local y1 = r.y + r.height - l.port_pad
    local x0 = r.x + l.port_pad
    local x1 = r.x + r.width - l.port_pad

    place_vertical(sides.left, r.x, y0, y1, "io")
    place_vertical(sides.right, r.x + r.width, y0, y1, "io")
    place_horizontal(sides.top, r.y, x0, x1, "io")
    place_horizontal(sides.bottom, r.y + r.height, x0, x1, "io")

    return pos, r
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

local function build_port_index(graph)
    local idx = {}
    for _, cid in ipairs(component_ids(graph)) do
        local comp = graph.components[cid]
        if comp and comp.ports then
            for _, p in ipairs(comp.ports) do
                idx[cid .. ":" .. p.id] = { comp = cid, port = p.id, type = p.type, side = p.side }
            end
        end
    end
    return idx
end

local function port_key(conn)
    return tostring(conn.comp) .. ":" .. tostring(conn.port)
end

local function build_port_to_net(graph)
    local map = {}
    for _, net in ipairs(graph.nets or {}) do
        for _, m in ipairs(net.members or {}) do
            map[tostring(m.comp) .. ":" .. tostring(m.port)] = net.id
        end
    end
    return map
end

local function get_net(graph, net_id)
    for _, net in ipairs(graph.nets or {}) do
        if net.id == net_id then
            return net
        end
    end
    return nil
end

local function new_net_id(graph)
    local n = 0
    for _, net in ipairs(graph.nets or {}) do
        local id = tostring(net.id)
        local m = id:match("^net(%d+)$")
        if m then
            n = math.max(n, tonumber(m) or 0)
        end
    end
    return "net" .. tostring(n + 1)
end

function M.hit_test(graph, ctx, transform, opts)
    local hits = { connector = nil, entity = nil, link = nil, background = false }

    local mx, my = ctx.view.frame.mouse_world.x, ctx.view.frame.mouse_world.y

    local port_r_px = (opts.port and opts.port.radius_px) or 6
    local port_r_world = port_r_px / ctx.view.zoom
    local port_r2 = port_r_world * port_r_world

    local ids = component_ids(graph)
    for i = #ids, 1, -1 do
        local cid = ids[i]
        local comp = graph.components[cid]
        if comp and comp.pos then
            local ports, r = port_positions(comp, opts)

            for _, pp in ipairs(ports) do
                if geom.dist2(mx, my, pp.x, pp.y) <= port_r2 then
                    hits.connector = { kind = "port", comp = pp.comp, port = pp.port, type = pp.type }
                    return hits
                end
            end

            if geom.point_in_rect(mx, my, r) then
                hits.entity = { id = cid, drag_handle = "move" }
                return hits
            end
        end
    end

    -- Wire hit test (screen-space threshold); wires are implicit from nets.
    do
        local port_to_net = build_port_to_net(graph)
        local mxs, mys = ctx.pointer.x, ctx.pointer.y
        local threshold = (opts.wire and opts.wire.hit_px) or 10
        local threshold2 = threshold * threshold

        local function port_screen(comp_id, port_id)
            local comp = graph.components and graph.components[comp_id] or nil
            if not comp then return nil end
            local ports = port_positions(comp, opts)
            for _, pp in ipairs(ports) do
                if pp.port == port_id then
                    local s = transform.world_to_screen(pp.x, pp.y)
                    return s
                end
            end
            return nil
        end

        local best_d2, best = nil, nil
        for _, net in ipairs(graph.nets or {}) do
            local members = net.members or {}
            if #members >= 2 then
                local sx, sy = 0, 0
                local count = 0
                local pts = {}
                for _, m in ipairs(members) do
                    local ps = port_screen(m.comp, m.port)
                    if ps then
                        pts[#pts + 1] = { s = ps, m = m }
                        sx = sx + ps.x
                        sy = sy + ps.y
                        count = count + 1
                    end
                end
                if count >= 2 then
                    local hub = { x = sx / count, y = sy / count }
                    for _, pm in ipairs(pts) do
                        local d2 = dist2_point_segment(mxs, mys, pm.s.x, pm.s.y, hub.x, hub.y)
                        if d2 <= threshold2 and (best_d2 == nil or d2 < best_d2) then
                            best_d2 = d2
                            best = { kind = "wire", net = net.id, member = { comp = pm.m.comp, port = pm.m.port } }
                        end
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
    local rsel = geom.rect(x1, y1, x2 - x1, y2 - y1)

    local out = {}
    for _, cid in ipairs(component_ids(graph)) do
        local comp = graph.components[cid]
        if comp and comp.pos then
            local cr = comp_rect(comp, opts)
            if geom.rect_intersects(rsel, cr) then
                out[#out + 1] = cid
            end
        end
    end
    return out
end

function M.drag_items(graph, ids, ctx, opts)
    local items = {}
    for _, id in ipairs(ids or {}) do
        local comp = graph.components and graph.components[id] or nil
        if comp and comp.pos then
            items[#items + 1] = { id = id, from = { x = comp.pos.x, y = comp.pos.y } }
        end
    end
    return items
end

function M.can_begin_connect(graph, ctx, connector, opts)
    return connector and connector.kind == "port"
end

local function default_can_connect(graph, from, to)
    if not from or not to then
        return false, "missing endpoint"
    end
    if from.kind ~= "port" or to.kind ~= "port" then
        return false, "not a port"
    end
    if from.comp == to.comp and from.port == to.port then
        return false, "same port"
    end
    if from.type and to.type and from.type ~= to.type then
        return false, "type mismatch"
    end
    return true
end

local function net_remove_member(net, member)
    local next = {}
    local removed = false
    for _, m in ipairs(net.members or {}) do
        if m.comp == member.comp and m.port == member.port then
            removed = true
        else
            next[#next + 1] = m
        end
    end
    net.members = next
    return removed
end

local function net_add_member(net, member)
    for _, m in ipairs(net.members or {}) do
        if m.comp == member.comp and m.port == member.port then
            return false
        end
    end
    net.members = net.members or {}
    net.members[#net.members + 1] = { comp = member.comp, port = member.port }
    return true
end

local function merge_nets(graph, a_id, b_id)
    if a_id == b_id then
        return false
    end
    local a = get_net(graph, a_id)
    local b = get_net(graph, b_id)
    if not a or not b then
        return false
    end
    local changed = false
    for _, m in ipairs(b.members or {}) do
        changed = net_add_member(a, m) or changed
    end
    local next = {}
    for _, net in ipairs(graph.nets or {}) do
        if net.id ~= b_id then
            next[#next + 1] = net
        else
            changed = true
        end
    end
    graph.nets = next
    return changed
end

function M.apply(graph, edits, opts)
    opts = opts or {}
    graph.components = graph.components or {}
    graph.nets = graph.nets or {}

    local can_connect = opts.can_connect or default_can_connect
    local apply_preview = (opts.apply_preview ~= false)
    local changed = false

    for _, e in ipairs(edits or {}) do
        if e.kind == "entity/move" or (apply_preview and e.kind == "entity/move_preview") then
            local comp = graph.components[e.id]
            if comp and comp.pos and e.to then
                comp.pos.x = e.to.x
                comp.pos.y = e.to.y
                changed = true
            end

        elseif e.kind == "connect/commit" and e.from and e.to then
            local ok, _reason = can_connect(graph, e.from, e.to)
            if ok then
                local port_to_net = build_port_to_net(graph)
                local a_key = port_key(e.from)
                local b_key = port_key(e.to)
                local a_net = port_to_net[a_key]
                local b_net = port_to_net[b_key]

                if not a_net and not b_net then
                    local id = new_net_id(graph)
                    graph.nets[#graph.nets + 1] = { id = id, members = { { comp = e.from.comp, port = e.from.port }, { comp = e.to.comp, port = e.to.port } } }
                    changed = true
                elseif a_net and not b_net then
                    local net = get_net(graph, a_net)
                    changed = net_add_member(net, { comp = e.to.comp, port = e.to.port }) or changed
                elseif not a_net and b_net then
                    local net = get_net(graph, b_net)
                    changed = net_add_member(net, { comp = e.from.comp, port = e.from.port }) or changed
                else
                    changed = merge_nets(graph, a_net, b_net) or changed
                end
            end

        elseif e.kind == "link/delete" and e.link and e.link.kind == "wire" then
            local net = get_net(graph, e.link.net)
            if net then
                changed = net_remove_member(net, e.link.member) or changed
                if #(net.members or {}) < 2 then
                    local next = {}
                    for _, n in ipairs(graph.nets) do
                        if n.id ~= net.id then
                            next[#next + 1] = n
                        else
                            changed = true
                        end
                    end
                    graph.nets = next
                end
            end
        end
    end

    return changed
end

function M.draw(graph, ctx, painter, opts)
    opts = opts or {}

    -- grid (same as flow)
    do
        local g = opts.grid or {}
        if g.enabled ~= false then
            local size = g.size or 24
            local zoom = ctx.view.zoom
            local pan = ctx.view.pan
            local rect = ctx.rect
            local step = size * zoom
            if step >= 6 then
                local ox = rect.x - ((pan.x * zoom) % step)
                local oy = rect.y - ((pan.y * zoom) % step)
                local col = g.color or theme.visuals.colors.fg_stroke.border
                local thin = g.width or 1
                local x = ox
                while x <= (rect.x + rect.width) do
                    painter.line({ x = x, y = rect.y }, { x = x, y = rect.y + rect.height }, thin, col)
                    x = x + step
                end
                local y = oy
                while y <= (rect.y + rect.height) do
                    painter.line({ x = rect.x, y = y }, { x = rect.x + rect.width, y = y }, thin, col)
                    y = y + step
                end
            end
        end
    end

    -- wires (implicit from nets)
    do
        local wire_col = (opts.wire and opts.wire.color) or theme.selection.bg_fill
        local wire_w = (opts.wire and opts.wire.width) or 2

        local function port_world(comp_id, port_id)
            local comp = graph.components and graph.components[comp_id] or nil
            if not comp then return nil end
            local ports = port_positions(comp, opts)
            for _, pp in ipairs(ports) do
                if pp.port == port_id then
                    return { x = pp.x, y = pp.y }
                end
            end
            return nil
        end

        for _, net in ipairs(graph.nets or {}) do
            local members = net.members or {}
            if #members >= 2 then
                local pts = {}
                local sx, sy, count = 0, 0, 0
                for _, m in ipairs(members) do
                    local pw = port_world(m.comp, m.port)
                    if pw then
                        pts[#pts + 1] = pw
                        sx = sx + pw.x
                        sy = sy + pw.y
                        count = count + 1
                    end
                end
                if count >= 2 then
                    local hub_w = { x = sx / count, y = sy / count }
                    local hub = ctx.transform.world_to_screen(hub_w.x, hub_w.y)
                    for _, pw in ipairs(pts) do
                        local a = ctx.transform.world_to_screen(pw.x, pw.y)
                        painter.line(a, hub, wire_w, wire_col)
                    end
                end
            end
        end

        if ctx.view.connect.active and ctx.view.connect.from then
            local from = ctx.view.connect.from
            local pw = port_world(from.comp, from.port)
            if pw then
                local a = ctx.transform.world_to_screen(pw.x, pw.y)
                local b_world = ctx.view.connect.mouse_world or ctx.view.frame.mouse_world
                local b = ctx.transform.world_to_screen(b_world.x, b_world.y)
                painter.line(a, b, wire_w, wire_col)
            end
        end
    end

    -- components + ports
    do
        local body_col = theme.visuals.colors.bg_fill.secondary
        local border_col = theme.visuals.colors.fg_stroke.border
        local header_col = theme.visuals.colors.bg_fill.header
        local text_col = theme.visuals.colors.fg_stroke.text.primary
        local port_col = (opts.port and opts.port.color) or theme.visuals.colors.fg_stroke.text.secondary
        local port_r = (opts.port and opts.port.radius_px) or 6

        for _, cid in ipairs(component_ids(graph)) do
            local comp = graph.components[cid]
            if comp and comp.pos then
                local cr_w = comp_rect(comp, opts)
                local cr = ctx.transform.world_rect_to_screen(cr_w)

                painter.rect(cr, body_col, 6)
                painter.border(cr, 1, border_col, 6)

                local hh = (opts.component and opts.component.header_h) or 22
                local hrect = geom.rect(cr.x, cr.y, cr.width, hh)
                painter.rect(hrect, header_col, 6)
                painter.text({ x = hrect.x + 10, y = hrect.y + 5 }, comp.name or cid, 13, text_col)

                local ports = port_positions(comp, opts)
                for _, pp in ipairs(ports) do
                    local sp = ctx.transform.world_to_screen(pp.x, pp.y)
                    painter.circle(sp, port_r, port_col)
                    painter.text({ x = sp.x + 8, y = sp.y - 7 }, pp.port_def and (pp.port_def.name or pp.port_def.id) or pp.port, 11, text_col)
                end

                if ctx.view.selection.set[tostring(cid)] == true then
                    painter.border(cr, 2, theme.selection.stroke.color, 6)
                end
            end
        end
    end

    -- selection box
    do
        if ctx.view.box.active and ctx.view.box.start_world and ctx.view.box.end_world then
            local a = ctx.view.box.start_world
            local b = ctx.view.box.end_world
            local x1, y1 = math.min(a.x, b.x), math.min(a.y, b.y)
            local x2, y2 = math.max(a.x, b.x), math.max(a.y, b.y)
            local r = ctx.transform.world_rect_to_screen(geom.rect(x1, y1, x2 - x1, y2 - y1))
            painter.rect(r, theme.selection.bg_fill, 2)
            painter.border(r, 1, theme.selection.stroke.color, 2)
        end
    end

    -- minimap frame
    do
        local mm = ctx.view.minimap
        if mm and mm.rect and (opts.minimap or {}).enabled ~= false then
            painter.rect(mm.rect, theme.visuals.colors.bg_fill.primary, 6)
            painter.border(mm.rect, 1, theme.visuals.colors.fg_stroke.border, 6)
        end
    end
end

return M

