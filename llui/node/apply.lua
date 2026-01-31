local model = require("llui.node.model")

local M = {}

local function links_equal(a, b)
    return a.from.node == b.from.node and a.from.pin == b.from.pin and a.to.node == b.to.node and a.to.pin == b.to.pin
end

function M.apply(graph, events, opts)
    opts = opts or {}
    local apply_preview = (opts.apply_preview ~= false)
    local changed = false
    for _, ev in ipairs(events or {}) do
        if ev.kind == "node/move" or (apply_preview and ev.kind == "node/move_preview") then
            local node = model.get_node(graph, ev.id)
            if node and node.pos then
                node.pos.x = ev.to.x
                node.pos.y = ev.to.y
                changed = true
            end
        elseif ev.kind == "link/add" then
            graph.links = graph.links or {}
            local exists = false
            for _, l in ipairs(graph.links) do
                if links_equal(l, ev.link) then
                    exists = true
                    break
                end
            end
            if not exists then
                graph.links[#graph.links + 1] = {
                    from = { node = ev.link.from.node, pin = ev.link.from.pin },
                    to = { node = ev.link.to.node, pin = ev.link.to.pin },
                }
                changed = true
            end
        elseif ev.kind == "link/remove" then
            if graph.links then
                local next = {}
                for _, l in ipairs(graph.links) do
                    local remove = false
                    if ev.id ~= nil and l.id ~= nil and l.id == ev.id then
                        remove = true
                    elseif ev.link and links_equal(l, ev.link) then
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
