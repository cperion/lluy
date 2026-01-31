local M = {}

local function ordered_node_ids(graph)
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

function M.node_ids(graph)
    return ordered_node_ids(graph)
end

function M.get_node(graph, node_id)
    return graph.nodes and graph.nodes[node_id] or nil
end

function M.find_pin(node, pin_id)
    if not node or not node.pins then
        return nil
    end
    for _, p in ipairs(node.pins.in_ or {}) do
        if p.id == pin_id then return p end
    end
    for _, p in ipairs(node.pins.out or {}) do
        if p.id == pin_id then return p end
    end
    return nil
end

function M.get_pin(graph, ref)
    if not ref or not ref.node or not ref.pin then
        return nil
    end
    local node = M.get_node(graph, ref.node)
    if not node then
        return nil
    end
    return M.find_pin(node, ref.pin)
end

return M

