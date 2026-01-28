package.path = "../deps/llay/src/?.lua;../llui/?/init.lua;../llui/?.lua;../?.lua;./?.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local llay = require("init")

raylib.InitWindow(900, 600, "Llui - The Cute Lua UI")
raylib.SetTargetFPS(60)

llui.init(900, 600, 1024 * 1024 * 16, "fonts/Inter-Variable.ttf")

local state = {
    toggle1 = false,
    toggle2 = true,
    checkbox1 = false,
    slider_value = 0.5,
    volume = 75,
    name = ""
}

while not raylib.WindowShouldClose() do
    llui.begin_frame()

    llay.Element({
        layout = {
            padding = theme.Spacing.window_margin,
            childGap = theme.Spacing.item_spacing,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
        }
    }, function()
        llay.Text("Llui Design System Demo", {
            fontSize = theme.Typography.Heading.size,
            color = theme.active_theme.widgets.inactive.fg_stroke.color
        })

        llay.Element({
            layout = {
                sizing = { width = 300, height = 4 },
                backgroundColor = theme.active_theme.selection.bg_fill,
                cornerRadius = 2
            }
        })

        llay.Text("Buttons", {
            fontSize = theme.Typography.Body.size,
            color = theme.active_theme.widgets.inactive.fg_stroke.color
        })

        llay.Element({
            layout = {
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childGap = theme.Spacing.item_spacing
            }
        }, function()
            if widgets.button("Primary", { id = "btn_primary" }) then
                print("Primary button clicked!")
            end
            if widgets.button("Disabled", { id = "btn_disabled", enabled = false }) then
            end
        end)

        llay.Text("Toggles & Checkboxes", {
            fontSize = theme.Typography.Body.size,
            color = theme.active_theme.widgets.inactive.fg_stroke.color
        })

        llay.Element({
            layout = {
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childGap = theme.Spacing.item_spacing
            }
        }, function()
            state.toggle1 = widgets.toggle("t1", state.toggle1, { id = "toggle1" })
            state.toggle2 = widgets.toggle("t2", state.toggle2, { id = "toggle2" })
        end)

        llay.Element({
            layout = {
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childGap = theme.Spacing.item_spacing
            }
        }, function()
            state.checkbox1 = widgets.checkbox("Enable feature", state.checkbox1, { id = "chk_feature" })
            widgets.checkbox("Option A", true, { id = "chk_a" })
            widgets.checkbox("Option B", false, { id = "chk_b" })
        end)

        llay.Text("Sliders", {
            fontSize = theme.Typography.Body.size,
            color = theme.active_theme.widgets.inactive.fg_stroke.color
        })

        llay.Element({
            layout = {
                sizing = { width = "FIT", height = "FIT" }
            }
        }, function()
            llay.Text("Value: " .. string.format("%.2f", state.slider_value), {
                fontSize = theme.Typography.Small.size,
                color = theme.active_theme.widgets.inactive.fg_stroke.color
            })
            state.slider_value = widgets.slider(state.slider_value, 0, 1, 200, { id = "slider_value" })
        end)

        llay.Element({
            layout = {
                sizing = { width = "FIT", height = "FIT" }
            }
        }, function()
            llay.Text("Volume: " .. state.volume .. "%", {
                fontSize = theme.Typography.Small.size,
                color = theme.active_theme.widgets.inactive.fg_stroke.color
            })
            state.volume = widgets.slider(state.volume, 0, 100, 200, { id = "slider_volume" })
        end)

        llay.Text("Panel Example", {
            fontSize = theme.Typography.Body.size,
            color = theme.active_theme.widgets.inactive.fg_stroke.color
        })

        llay.Element({
            layout = {
                padding = theme.Spacing.window_margin,
                childGap = theme.Spacing.item_spacing,
                sizing = { width = 400, height = "FIT" },
                backgroundColor = theme.active_theme.panel_fill,
                cornerRadius = theme.active_theme.widgets.hovered.corner_radius,
                border = {
                    width = theme.active_theme.window_stroke.width,
                    color = theme.active_theme.window_stroke.color
                }
            }
        }, function()
            llay.Text("This is a panel with nested content", {
                fontSize = theme.Typography.Body.size,
                color = theme.active_theme.widgets.inactive.fg_stroke.color
            })

            llay.Element({
                layout = {
                    padding = 10,
                    backgroundColor = theme.active_theme.faint_bg_color,
                    cornerRadius = 4
                }
            }, function()
                llay.Text("Faint background area", {
                    fontSize = theme.Typography.Small.size,
                    color = theme.active_theme.widgets.inactive.fg_stroke.color
                })
            end)
        end)
    end)

    raylib.BeginDrawing()
    raylib.ClearBackground({
        r = theme.active_theme.extreme_bg_color[1],
        g = theme.active_theme.extreme_bg_color[2],
        b = theme.active_theme.extreme_bg_color[3],
        a = 255
    })

    llui.end_frame()

    raylib.EndDrawing()
end

raylib.CloseWindow()