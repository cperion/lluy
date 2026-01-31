-- Temporary renderer for FlowDialect, until we port the old node renderer into dialect-owned draw().

local theme = require("llui.design.theme")
local geom = require("llui.graph_editor.geom")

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

local function pin_world_pos(node, pin_id, dir, opts)
    local m = node_metrics(node, opts)
    local pins = pin_positions(node, m)
    local list = (dir == "out") and pins.out or pins.in_
    for _, pp in ipairs(list) do
        if pp.pin.id == pin_id then
            return { x = pp.x, y = pp.y }
        end
    end
    return { x = node.pos.x, y = node.pos.y }
end

function M.draw(ctx, graph, painter, opts)
    opts = opts or {}

    -- grid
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

    -- links
    do
        local col = (opts.link and opts.link.color) or theme.selection.bg_fill
        local thickness = (opts.link and opts.link.width) or 2
        for _, link in ipairs(graph.links or {}) do
            local from_node = graph.nodes and graph.nodes[link.from.node] or nil
            local to_node = graph.nodes and graph.nodes[link.to.node] or nil
            if from_node and to_node then
                local a_w = pin_world_pos(from_node, link.from.pin, "out", opts)
                local b_w = pin_world_pos(to_node, link.to.pin, "in", opts)
                local a = ctx.transform.world_to_screen(a_w.x, a_w.y)
                local b = ctx.transform.world_to_screen(b_w.x, b_w.y)
                local dx = math.max(40, math.abs(b.x - a.x) * 0.5)
                draw_bezier(
                    painter,
                    { x = a.x, y = a.y },
                    { x = a.x + dx, y = a.y },
                    { x = b.x - dx, y = b.y },
                    { x = b.x, y = b.y },
                    thickness,
                    col
                )
            end
        end

        if ctx.view.connect.active and ctx.view.connect.from then
            local from = ctx.view.connect.from
            local node = graph.nodes and graph.nodes[from.node] or nil
            if node then
                local a_w = pin_world_pos(node, from.pin, "out", opts)
                local a = ctx.transform.world_to_screen(a_w.x, a_w.y)
                local b_world = ctx.view.connect.mouse_world or ctx.view.frame.mouse_world
                local b = ctx.transform.world_to_screen(b_world.x, b_world.y)
                local dx = math.max(40, math.abs(b.x - a.x) * 0.5)
                draw_bezier(
                    painter,
                    { x = a.x, y = a.y },
                    { x = a.x + dx, y = a.y },
                    { x = b.x - dx, y = b.y },
                    { x = b.x, y = b.y },
                    thickness,
                    col
                )
            end
        end
    end

    -- nodes
    do
        local header_col = theme.visuals.colors.bg_fill.header
        local body_col = theme.visuals.colors.bg_fill.secondary
        local border_col = theme.visuals.colors.fg_stroke.border
        local text_col = theme.visuals.colors.fg_stroke.text.primary
        local pin_in_col = (opts.pin and opts.pin.in_color) or theme.visuals.colors.fg_stroke.text.secondary
        local pin_out_col = (opts.pin and opts.pin.out_color) or theme.visuals.colors.fg_stroke.text.secondary
        local pin_r = (opts.pin and opts.pin.radius_px) or 6

        for _, nid in ipairs(node_ids(graph)) do
            local node = graph.nodes[nid]
            if node and node.pos then
                local m = node_metrics(node, opts)
                local nrect_w = node_rect(node, m)
                local nrect = ctx.transform.world_rect_to_screen(nrect_w)

                painter.rect(nrect, body_col, 6)
                painter.border(nrect, 1, border_col, 6)

                local hrect = ctx.transform.world_rect_to_screen(geom.rect(nrect_w.x, nrect_w.y, nrect_w.width, m.header_h))
                painter.rect(hrect, header_col, 6)
                painter.text({ x = hrect.x + 10, y = hrect.y + 6 }, node.title or tostring(node.type or nid), 14, text_col)

                local pins = pin_positions(node, m)
                for _, pp in ipairs(pins.in_) do
                    local sp = ctx.transform.world_to_screen(pp.x, pp.y)
                    painter.circle(sp, pin_r, pin_in_col)
                    painter.text({ x = sp.x + 10, y = sp.y - 7 }, pp.pin.name or pp.pin.id, 12, text_col)
                end
                for _, pp in ipairs(pins.out) do
                    local sp = ctx.transform.world_to_screen(pp.x, pp.y)
                    painter.circle(sp, pin_r, pin_out_col)
                    painter.text({ x = sp.x - 60, y = sp.y - 7 }, pp.pin.name or pp.pin.id, 12, text_col)
                end

                if ctx.view.selection.set[tostring(nid)] == true then
                    painter.border(nrect, 2, theme.selection.stroke.color, 6)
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

    -- minimap (visual only for now; core owns rect + interaction)
    do
        local mm = ctx.view.minimap
        local mmr = mm and mm.rect or nil
        local mmopts = opts.minimap or {}
        if mmr and mmopts.enabled ~= false then
            painter.rect(mmr, theme.visuals.colors.bg_fill.primary, 6)
            painter.border(mmr, 1, theme.visuals.colors.fg_stroke.border, 6)
        end
    end
end

return M

