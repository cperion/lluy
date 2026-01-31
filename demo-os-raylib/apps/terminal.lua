local widgets = require("llui.widgets")
local layout = require("llui.layout")
local state = require("llui.state")

local M = {}

M.id = "terminal"
M.title = "Terminal"
M.default_pos = { x = 260, y = 140 }
M.size = { width = 640, height = 360 }

local function append_line(key, line)
    local lines = state.persistent(key, {})
    local next = {}
    for i = 1, #lines do
        next[i] = lines[i]
    end
    next[#next + 1] = line
    state.set_persistent(key, next)
end

function M.render()
    local scoped = state.scope("app_terminal")
    local input = scoped.persistent("input", "")

    widgets.label("fake-shell$ " .. input, { style = "monospace" })
    input = widgets.text_edit(input, { width = "GROW", id = "term_input" })
    scoped.set_persistent("input", input)

    if widgets.button("Run", { id = "term_run" }) then
        append_line("app_terminal_output", "fake-shell$ " .. input)
        append_line("app_terminal_output", "ok")
        scoped.set_persistent("input", "")
    end

    widgets.separator({ spacing = 10 })

    widgets.scroll_area({ width = "GROW", height = "GROW" }, function()
        local lines = state.persistent("app_terminal_output", {})
        for _, line in ipairs(lines) do
            widgets.label(line, { style = "monospace" })
        end
    end)

    layout.element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)
end

return M

