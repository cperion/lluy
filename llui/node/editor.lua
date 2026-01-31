local llay = require("init")
local layout = require("llui.layout")
local interact = require("llui.interact")
local canvas = require("llui.node.canvas")
local render = require("llui.node.render")

local M = {}

local function default_opts(graph, opts)
    opts = opts or {}
    opts.graph_id = opts.graph_id or graph.id or "graph"
    opts.grid = opts.grid or { enabled = true, size = 24 }
    opts.zoom = opts.zoom or { min = 0.2, max = 2.5, step = 0.1, smooth = true, default = 1.0 }
    opts.minimap = opts.minimap or { enabled = true, size = { w = 220, h = 160 }, padding = 10 }
    opts.pin = opts.pin or { radius_px = 6 }
    opts.node = opts.node or { w = 220, header_h = 26, pin_gap = 18, pad = 10, body_min_h = 48 }
    return opts
end

function M.node_editor(graph, opts)
    opts = default_opts(graph, opts)

    local canvas_id = interact.create_id_with_prefix("node_canvas", opts.graph_id, { id = opts.id })
    local rect_prev = layout.get_rect(canvas_id)
    local rect = rect_prev.found and rect_prev or { x = 0, y = 0, width = 1, height = 1 }

    local ctx = canvas.begin(opts.graph_id, rect, opts)

    canvas.update(ctx, graph)

    layout.element({
        id = canvas_id,
        clip = { horizontal = true, vertical = true },
        backgroundColor = opts.backgroundColor,
        layout = {
            sizing = { width = opts.width or "GROW", height = opts.height or "GROW" },
        },
    }, function()
        layout.custom({
            id = llay.ID_LOCAL("draw"),
            layout = { sizing = { width = "GROW", height = "GROW" } },
        }, function(draw_rect, painter)
            canvas.set_rect(ctx, draw_rect)
            render.draw(ctx, graph, painter)
        end)
    end)

    canvas.persist(ctx)
    return ctx.events, canvas_id
end

return M
