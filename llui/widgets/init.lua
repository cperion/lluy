local M = {}

-- Forward declaration of sub-modules
-- Each widget will inject itself into M

local function load_widget(name)
    local w = require("llui.widgets." .. name)
    for k, v in pairs(w) do
        M[k] = v
    end
end

load_widget("button")
load_widget("checkbox")
load_widget("radio_button")
load_widget("slider")
load_widget("toggle")
load_widget("label")
load_widget("progress_bar")
load_widget("separator")
load_widget("text_edit")
load_widget("image")
load_widget("color_picker")
load_widget("containers") -- panel, window, scroll_area
load_widget("combo_box")
load_widget("menu")
load_widget("drag_value")
load_widget("tooltip")
load_widget("selectable")
load_widget("collapsing_header")
load_widget("scrollbar")

return M
