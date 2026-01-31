local llay = require("init")
local layout = require("llui.layout")
local interact = require("llui.interact")
local core = require("llui.graph_editor.core")

local M = {}

local function default_opts(opts)
    opts = opts or {}
    opts.grid = opts.grid or { enabled = true, size = 24 }
    opts.zoom = opts.zoom or { min = 0.2, max = 2.5, step = 0.1, smooth = true }
    opts.minimap = opts.minimap or { enabled = true, size = { w = 220, h = 160 }, padding = 10 }
    opts.pin = opts.pin or { radius_px = 6 }
    opts.node = opts.node or { w = 220, header_h = 26, pin_gap = 18, pad = 10, body_min_h = 48 }
    return opts
end

function M.graph_editor(graph, dialect, opts)
    opts = default_opts(opts)
    local editor_id = opts.editor_id or (graph and graph.id) or "graph"

    local canvas_id = interact.create_id_with_prefix("graph_canvas", editor_id, { id = opts.id })
    local rect_prev = layout.get_rect(canvas_id)
    local rect = rect_prev.found and rect_prev or { x = 0, y = 0, width = 1, height = 1 }

    local ctx = core.begin(editor_id, rect, opts)
    core.update(ctx, graph, dialect)

    layout.element({
        id = canvas_id,
        clip = { horizontal = true, vertical = true },
        backgroundColor = opts.backgroundColor,
        layout = { sizing = { width = opts.width or "GROW", height = opts.height or "GROW" } },
    }, function()
        layout.custom({
            id = llay.ID_LOCAL("draw"),
            layout = { sizing = { width = "GROW", height = "GROW" } },
        }, function(draw_rect, painter)
            core.set_rect(ctx, draw_rect)
            if dialect.draw then
                dialect.draw(graph, ctx, painter, opts)
            elseif opts.draw then
                opts.draw(graph, ctx, painter, opts)
            end
        end)
    end)

    core.persist(ctx)
    return ctx.edits, canvas_id, ctx
end

return M

