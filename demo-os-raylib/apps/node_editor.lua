local widgets = require("llui.widgets")
local layout = require("llui.layout")
local graph_editor = require("llui.graph_editor")
local dialects = require("llui.graph_dialects")
local state = require("llui.state")

local M = {}

M.id = "node_editor"
M.title = "Graph Editor"
M.default_pos = { x = 200, y = 220 }
M.size = { width = 760, height = 480 }

local function get_flow_graph()
    local graph = state.persistent("demo_flow_graph", nil)
    if graph then return graph end

    graph = {
        id = "demo_flow_graph",
        node_order = { "n1", "n2", "n3" },
        nodes = {
            n1 = {
                id = "n1",
                type = "Math/Add",
                title = "Add",
                pos = { x = 120, y = 80 },
                pins = {
                    in_ = {
                        { id = "a", name = "A", dir = "in", type = "float" },
                        { id = "b", name = "B", dir = "in", type = "float" },
                    },
                    out = {
                        { id = "out", name = "Out", dir = "out", type = "float" },
                    },
                },
            },
            n2 = {
                id = "n2",
                type = "Math/Mul",
                title = "Multiply",
                pos = { x = 460, y = 170 },
                pins = {
                    in_ = {
                        { id = "a", name = "A", dir = "in", type = "float" },
                        { id = "b", name = "B", dir = "in", type = "float" },
                    },
                    out = {
                        { id = "out", name = "Out", dir = "out", type = "float" },
                    },
                },
            },
            n3 = {
                id = "n3",
                type = "Output",
                title = "Output",
                pos = { x = 760, y = 130 },
                pins = {
                    in_ = {
                        { id = "in", name = "In", dir = "in", type = "float" },
                    },
                    out = {},
                },
            },
        },
        links = {
            { id = "l1", from = { node = "n1", pin = "out" }, to = { node = "n2", pin = "a" } },
        },
    }
    state.set_persistent("demo_flow_graph", graph)
    return graph
end

local function get_circuit_graph()
    local graph = state.persistent("demo_circuit_graph", nil)
    if graph then return graph end

    graph = {
        id = "demo_circuit_graph",
        component_order = { "v1", "u1", "r1", "d1" },
        components = {
            v1 = {
                id = "v1",
                name = "VCC",
                pos = { x = 120, y = 90 },
                size = { w = 140, h = 90 },
                ports = {
                    { id = "out", name = "OUT", side = "right", type = "pwr" },
                },
            },
            u1 = {
                id = "u1",
                name = "AND",
                pos = { x = 380, y = 80 },
                size = { w = 180, h = 140 },
                ports = {
                    { id = "a", name = "A", side = "left", type = "pwr" },
                    { id = "b", name = "B", side = "left", type = "pwr" },
                    { id = "y", name = "Y", side = "right", type = "pwr" },
                },
            },
            r1 = {
                id = "r1",
                name = "R",
                pos = { x = 640, y = 90 },
                size = { w = 140, h = 90 },
                ports = {
                    { id = "a", name = "A", side = "left", type = "pwr" },
                    { id = "b", name = "B", side = "right", type = "pwr" },
                },
            },
            d1 = {
                id = "d1",
                name = "LED",
                pos = { x = 860, y = 86 },
                size = { w = 160, h = 100 },
                ports = {
                    { id = "a", name = "A", side = "left", type = "pwr" },
                    { id = "k", name = "K", side = "right", type = "pwr" },
                },
            },
        },
        nets = {
            { id = "net1", members = { { comp = "v1", port = "out" }, { comp = "u1", port = "a" } } },
            { id = "net2", members = { { comp = "u1", port = "y" }, { comp = "r1", port = "a" } } },
        },
    }
    state.set_persistent("demo_circuit_graph", graph)
    return graph
end

function M.render()
    local scoped = state.scope("demo_graph_editor")
    local mode = scoped.persistent("mode", "flow")

    widgets.label("Alt+Drag: pan | Wheel: zoom | Drag: move | Drag connector: connect | Drag bg: box | Shift+Drag bg: add | Del: delete hovered link", { style = "caption" })
    widgets.separator({ spacing = 10 })

    layout.element({ layout = { layoutDirection = layout.LayoutDirection.LEFT_TO_RIGHT, childGap = 10, sizing = { width = "FIT", height = "FIT" } } }, function()
        if widgets.radio_button("Flow", mode == "flow", { id = "ge_mode_flow" }) then mode = "flow" end
        if widgets.radio_button("Circuit", mode == "circuit", { id = "ge_mode_circuit" }) then mode = "circuit" end
    end)
    scoped.set_persistent("mode", mode)

    local graph, dialect
    if mode == "circuit" then
        graph = get_circuit_graph()
        dialect = dialects.circuit
    else
        graph = get_flow_graph()
        dialect = dialects.flow
    end

    local edits = graph_editor.editor.graph_editor(graph, dialect, { editor_id = graph.id, id = "graph_canvas_demo" })
    if dialect.apply then
        dialect.apply(graph, edits)
    end

    layout.element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)
end

return M
