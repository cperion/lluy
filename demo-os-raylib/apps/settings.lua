local widgets = require("llui.widgets")
local state = require("llui.state")

local M = {}

M.id = "settings"
M.title = "Settings"
M.default_pos = { x = 420, y = 110 }
M.size = { width = 460, height = 360 }

function M.render()
    local scoped = state.scope("app_settings")
    local dark = scoped.persistent("dark", true)
    local vsync = scoped.persistent("vsync", true)

    widgets.label("System Settings", { style = "heading_2" })
    widgets.separator({ spacing = 10 })

    dark = widgets.checkbox("Dark Mode (demo-only)", dark, { id = "set_dark" })
    vsync = widgets.checkbox("VSync (demo-only)", vsync, { id = "set_vsync" })

    scoped.set_persistent("dark", dark)
    scoped.set_persistent("vsync", vsync)

    widgets.separator({ spacing = 10 })
    widgets.label("This demo is the dev playground for Llui/Llay.", { style = "caption" })
end

return M

