local llay = require("init")
local llui = require("llui.init")
local widgets = require("llui.widgets")
local theme = require("llui.design.theme")
local palette = require("llui.design.palette")

local state = {
    volume = 50,
    brightness = 75,
    contrast = 20,
    checks = {
        wifi = true,
        bluetooth = false,
        airplane = false
    },
    counter = 0
}

local function WidgetGallery()
    llay.Element({
        id = "MainWindow",
        backgroundColor = theme.active_theme.window_fill,
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            padding = { 20, 20, 20, 20 },
            childGap = 20,
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT
        }
    }, function()

        llay.Element({
            layout = {
                sizing = { width = 300, height = "GROW" },
                childGap = 10,
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
            }
        }, function()
            
            llay.Text("Settings", { color = palette.Primitives.White, fontSize = 24 })
            
            widgets.panel({ width = "GROW" }, function()
                llay.Text("Connectivity", { color = palette.Primitives.Silver, fontSize = 16 })
                
                state.checks.wifi = widgets.checkbox("Enable Wi-Fi", state.checks.wifi)
                state.checks.bluetooth = widgets.checkbox("Enable Bluetooth", state.checks.bluetooth)
                state.checks.airplane = widgets.checkbox("Airplane Mode", state.checks.airplane)
            end)

            widgets.panel({ width = "GROW" }, function()
                llay.Text("Display", { color = palette.Primitives.Silver, fontSize = 16 })
                
                llay.Text("Brightness: " .. math.floor(state.brightness), { fontSize = 12, color = palette.Primitives.Steel })
                state.brightness = widgets.slider(state.brightness, 0, 100, "GROW")

                llay.Text("Contrast: " .. math.floor(state.contrast), { fontSize = 12, color = palette.Primitives.Steel })
                state.contrast = widgets.slider(state.contrast, 0, 100, "GROW")
                
                llay.Text("Volume (Stereo L/R)", { fontSize = 12, color = palette.Primitives.Steel })
                llay.Element({ layout = { layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT, childGap = 10 } }, function()
                    state.volume = widgets.slider(state.volume, 0, 100, 130, { id = "vol_left" })
                    state.volume = widgets.slider(state.volume, 0, 100, 130, { id = "vol_right" })
                end)
            end)

            widgets.panel({ width = "GROW" }, function()
                llay.Text("Actions", { color = palette.Primitives.Silver, fontSize = 16 })
                
                if widgets.button("Click Me!") then
                    state.counter = state.counter + 1
                end

                llay.Text("Count: " .. state.counter, { fontSize = 14, color = palette.Primitives.Green })

                if widgets.button("Reset##1") then state.volume = 50 end
                if widgets.button("Reset##2") then state.brightness = 50 end
            end)
        end)

        llay.Element({
            backgroundColor = theme.active_theme.extreme_bg_color,
            cornerRadius = 8,
            border = { width = 1, color = theme.active_theme.window_stroke.color },
            layout = {
                sizing = { width = "GROW", height = "GROW" },
                childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
            }
        }, function()
            llay.Custom({
                layout = { sizing = { width = 200, height = 200 } }
            }, function(rect, painter)
                local center = { x = rect.x + rect.width/2, y = rect.y + rect.height/2 }
                local radius = (state.volume / 100) * 80 + 20
                local alpha = math.floor((state.brightness / 100) * 255)
                
                local col = {
                    r = math.floor((state.contrast/100) * 255),
                    g = 100,
                    b = 200,
                    a = alpha
                }
                
                painter.circle(center, radius, col)
                painter.text({x=rect.x + 10, y=rect.y + 10}, "Preview", 20, palette.Primitives.White)
            end)
        end)

    end)
end

llui.init(800, 600)

while not _G.raylib.WindowShouldClose() do
    _G.raylib.BeginDrawing()
    _G.raylib.ClearBackground(_G.raylib.BLACK)
    
    llui.begin_frame()
    WidgetGallery()
    llui.end_frame()
    
    _G.raylib.EndDrawing()
end