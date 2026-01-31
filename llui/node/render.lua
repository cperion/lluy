local geom = require("llui.node.geom")
local hit = require("llui.node.hit")
local model = require("llui.node.model")
local theme = require("llui.design.theme")

local M = {}

local function color(c)
    return c
end

local function draw_grid(ctx, painter)
    local g = ctx.opts.grid or {}
    if g.enabled == false then
        return
    end

    local size = g.size or 24
    local zoom = ctx.view.zoom
    local pan = ctx.view.pan
    local rect = ctx.rect

    local step = size * zoom
    if step < 6 then
        return
    end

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

local function draw_bezier(painter, p0, p1, p2, p3, thickness, col)
    local segments = 18
    local prev = p0
    for i = 1, segments do
        local t = i / segments
        local pt = geom.bezier3(p0, p1, p2, p3, t)
        painter.line(prev, pt, thickness, col)
        prev = pt
    end
end

local function pin_world_pos(node, pin_ref, opts)
    local pins, m = hit.pin_positions(node, opts)
    if pin_ref.dir == "out" then
        for _, pp in ipairs(pins.out) do
            if pp.pin.id == pin_ref.pin then
                return { x = pp.x, y = pp.y }
            end
        end
    else
        for _, pp in ipairs(pins.in_) do
            if pp.pin.id == pin_ref.pin then
                return { x = pp.x, y = pp.y }
            end
        end
    end
    return { x = node.pos.x, y = node.pos.y }
end

local function draw_links(ctx, graph, painter)
    local col = (ctx.opts.link and ctx.opts.link.color) or theme.selection.bg_fill
    local thickness = (ctx.opts.link and ctx.opts.link.width) or 2

    for _, link in ipairs(graph.links or {}) do
        local from_node = model.get_node(graph, link.from.node)
        local to_node = model.get_node(graph, link.to.node)
        if from_node and to_node then
            local a_w = pin_world_pos(from_node, { dir = "out", pin = link.from.pin }, ctx.opts)
            local b_w = pin_world_pos(to_node, { dir = "in", pin = link.to.pin }, ctx.opts)

            local a = ctx.transform.world_to_screen(a_w.x, a_w.y)
            local b = ctx.transform.world_to_screen(b_w.x, b_w.y)

            local dx = math.max(40, math.abs(b.x - a.x) * 0.5)
            local p0 = { x = a.x, y = a.y }
            local p3 = { x = b.x, y = b.y }
            local p1 = { x = a.x + dx, y = a.y }
            local p2 = { x = b.x - dx, y = b.y }

            draw_bezier(painter, p0, p1, p2, p3, thickness, col)
        end
    end

    if ctx.view.link.active and ctx.view.link.from then
        local from_node = model.get_node(graph, ctx.view.link.from.node)
        if from_node then
            local a_w = pin_world_pos(from_node, { dir = "out", pin = ctx.view.link.from.pin }, ctx.opts)
            local a = ctx.transform.world_to_screen(a_w.x, a_w.y)

            local b_world = ctx.view.link.mouse_world or ctx.view.frame.mouse_world
            local b = ctx.transform.world_to_screen(b_world.x, b_world.y)

            local dx = math.max(40, math.abs(b.x - a.x) * 0.5)
            local p0 = { x = a.x, y = a.y }
            local p3 = { x = b.x, y = b.y }
            local p1 = { x = a.x + dx, y = a.y }
            local p2 = { x = b.x - dx, y = b.y }

            draw_bezier(painter, p0, p1, p2, p3, thickness, col)
        end
    end
end

local function draw_nodes(ctx, graph, painter)
    local node_ids = model.node_ids(graph)

    local header_col = theme.visuals.colors.bg_fill.header
    local body_col = theme.visuals.colors.bg_fill.secondary
    local border_col = theme.visuals.colors.fg_stroke.border
    local text_col = theme.visuals.colors.fg_stroke.text.primary

    local pin_in_col = (ctx.opts.pin and ctx.opts.pin.in_color) or theme.visuals.colors.fg_stroke.text.secondary
    local pin_out_col = (ctx.opts.pin and ctx.opts.pin.out_color) or theme.visuals.colors.fg_stroke.text.secondary
    local pin_r = (ctx.opts.pin and ctx.opts.pin.radius_px) or 6

    for _, nid in ipairs(node_ids) do
        local node = graph.nodes[nid]
        if node and node.pos then
            local nrect_w, m = hit.node_rect(node, ctx.opts)
            local nrect = ctx.transform.world_rect_to_screen(nrect_w)

            painter.rect(nrect, body_col, 6)
            painter.border(nrect, 1, border_col, 6)

            local hrect = ctx.transform.world_rect_to_screen(geom.rect(nrect_w.x, nrect_w.y, nrect_w.width, m.header_h))
            painter.rect(hrect, header_col, 6)

            painter.text({ x = hrect.x + 10, y = hrect.y + 6 }, node.title or tostring(node.type or nid), 14, text_col)

            local pins, _ = hit.pin_positions(node, ctx.opts)
            for _, pp in ipairs(pins.in_) do
                local sp = ctx.transform.world_to_screen(pp.x, pp.y)
                painter.circle(sp, pin_r, pin_in_col)
                painter.text({ x = sp.x + 10, y = sp.y - 7 }, pp.pin.name or pp.pin.id, 12, text_col)
            end
            for _, pp in ipairs(pins.out) do
                local sp = ctx.transform.world_to_screen(pp.x, pp.y)
                painter.circle(sp, pin_r, pin_out_col)
                local label = pp.pin.name or pp.pin.id
                local tw = painter.measure_text and painter.measure_text(label, 12) or nil
                local tx = sp.x - 10
                if tw and tw.width then
                    tx = sp.x - 10 - tw.width
                else
                    tx = sp.x - 10 - (#label * 6)
                end
                painter.text({ x = tx, y = sp.y - 7 }, label, 12, text_col)
            end

            local sel = ctx.view.selection.set[tostring(nid)] == true
            if sel then
                painter.border(nrect, 2, theme.selection.stroke.color, 6)
            end
        end
    end
end

local function draw_selection_box(ctx, painter)
    if not ctx.view.box.active or not ctx.view.box.start_world or not ctx.view.box.end_world then
        return
    end

    local a = ctx.view.box.start_world
    local b = ctx.view.box.end_world
    local x1, y1 = math.min(a.x, b.x), math.min(a.y, b.y)
    local x2, y2 = math.max(a.x, b.x), math.max(a.y, b.y)

    local r = ctx.transform.world_rect_to_screen(geom.rect(x1, y1, x2 - x1, y2 - y1))
    painter.rect(r, theme.selection.bg_fill, 2)
    painter.border(r, 1, theme.selection.stroke.color, 2)
end

local function compute_graph_bounds(ctx, graph)
    local node_ids = model.node_ids(graph)
    local minx, miny, maxx, maxy = nil, nil, nil, nil

    for _, nid in ipairs(node_ids) do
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

local function draw_minimap(ctx, graph, painter)
    local mm = ctx.view.minimap
    local opts = ctx.opts.minimap or {}
    if opts.enabled == false or mm.open == false then
        return
    end

    local r = mm.rect
    if not r then
        local w = (opts.size and opts.size.w) or 220
        local h = (opts.size and opts.size.h) or 160
        local pad = opts.padding or 10
        r = geom.rect(ctx.rect.x + ctx.rect.width - w - pad, ctx.rect.y + ctx.rect.height - h - pad, w, h)
        mm.rect = r
    end

    painter.rect(r, theme.visuals.colors.bg_fill.primary, 6)
    painter.border(r, 1, theme.visuals.colors.fg_stroke.border, 6)

    local bounds = compute_graph_bounds(ctx, graph)
    local scale_x = (r.width - 12) / bounds.width
    local scale_y = (r.height - 12) / bounds.height
    local scale = math.min(scale_x, scale_y)

    local function world_to_mm(wx, wy)
        return {
            x = r.x + 6 + (wx - bounds.x) * scale,
            y = r.y + 6 + (wy - bounds.y) * scale,
        }
    end

    for _, nid in ipairs(model.node_ids(graph)) do
        local node = graph.nodes[nid]
        if node and node.pos then
            local nr, _ = hit.node_rect(node, ctx.opts)
            local p = world_to_mm(nr.x, nr.y)
            local rr = {
                x = p.x,
                y = p.y,
                width = math.max(2, nr.width * scale),
                height = math.max(2, nr.height * scale),
            }
            painter.rect(rr, theme.visuals.colors.bg_fill.secondary, 2)
        end
    end

    local view_world = ctx.transform.screen_rect_to_world(ctx.rect)
    local vp0 = world_to_mm(view_world.x, view_world.y)
    local vrect = {
        x = vp0.x,
        y = vp0.y,
        width = view_world.width * scale,
        height = view_world.height * scale,
    }
    painter.border(vrect, 1, theme.selection.stroke.color, 2)
end

function M.draw(ctx, graph, painter)
    draw_grid(ctx, painter)
    draw_links(ctx, graph, painter)
    draw_nodes(ctx, graph, painter)
    draw_selection_box(ctx, painter)
    draw_minimap(ctx, graph, painter)
end

return M
