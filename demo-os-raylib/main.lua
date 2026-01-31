package.path = "../deps/llay/src/?.lua;../?.lua;../?/init.lua;./?.lua;./?/init.lua;" .. package.path

_G.raylib_ffi = rl
_G.raylib = rl

local llui = require("llui.init")
local widgets = require("llui.widgets")
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local os = require("llui.os")
local llay = require("init")

local explorer = require("apps.explorer")
local terminal = require("apps.terminal")
local settings = require("apps.settings")
local node_editor = require("apps.node_editor")

local raylib = _G.raylib

raylib.SetConfigFlags(raylib.FLAG_VSYNC_HINT)
raylib.SetConfigFlags(raylib.FLAG_MSAA_4X_HINT)
raylib.InitWindow(1600, 900, "Llui OS Playground")
raylib.SetTargetFPS(60)

if rl.rlEnableSmoothLines then
    rl.rlEnableSmoothLines()
end

llui.init(1600, 900, 1024 * 1024 * 32, "../demo-raylib/fonts/Inter-Variable.ttf")

-- Initialize the new window manager
os.window_manager.init()

local apps = { explorer, terminal, settings, node_editor }

local function ensure_open(app_id)
    os.window_manager.set_open(app_id, true)
end

local function desktop_ui()
    local screen_w = raylib.GetScreenWidth()
    local screen_h = raylib.GetScreenHeight()
    local taskbar_h = 40
    local workspace = { x = 0, y = 0, width = screen_w, height = screen_h - taskbar_h }

    os.window_manager.desktop({}, function()
        -- Workspace (floating roots live "on top" of this container)
        layout.element({
            id = llay.ID("workspace"),
            layout = { sizing = { width = "GROW", height = "GROW" } },
        }, function()
            os.window_manager.begin_frame(workspace)
            for _, app in ipairs(apps) do
                os.window_manager.window(app.id, app.title, {
                    floating = true,
                    default_pos = app.default_pos,
                    size = app.size,
                    workspace_rect = workspace,
                    minimizable = true,
                    maximizable = true,
                    closable = true,
                    resizable = true,
                }, app.render)
            end
            os.window_manager.end_frame()
        end)

        os.window_manager.taskbar({ height = taskbar_h }, function()
            if widgets.button("Start", { id = "tb_start" }) then
                ensure_open("settings")
            end

            widgets.separator({ spacing = 10 })

            for _, app in ipairs(apps) do
                local win = os.window_manager.window_state(app.id)
                local is_open = win and win.open or false
                local is_min = win and win.minimized or false

                if widgets.button(app.title, { id = "tb_app_" .. app.id }) then
                    os.window_manager.set_open(app.id, true)
                    os.window_manager.set_minimized(app.id, false)
                    os.window_manager.bring_to_front(app.id)
                elseif is_open and not is_min and widgets.button("–", { id = "tb_min_" .. app.id }) then
                    os.window_manager.set_minimized(app.id, true)
                end
            end

            layout.element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)

            local ptr = require("llui.interact").pointer()
            widgets.label(string.format("x=%d y=%d", ptr.x, ptr.y), { style = "caption" })
        end)
    end)
end

ensure_open("explorer")
ensure_open("terminal")
ensure_open("settings")

while not raylib.WindowShouldClose() do
    llui.begin_frame()

    raylib.BeginDrawing()
    local bg = theme.visuals.colors.bg_fill.primary
    raylib.ClearBackground({ r = bg[1], g = bg[2], b = bg[3], a = 255 })

    desktop_ui()
    llui.end_frame()

    raylib.EndDrawing()
end

raylib.CloseWindow()
