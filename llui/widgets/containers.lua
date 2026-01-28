local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local atoms = require("llui.widgets.atoms")

local M = {}

function M.panel(options, children_fn)
    options = options or {}
    local bg = options.backgroundColor or theme.visuals.colors.bg_fill.secondary
    local padding = options.padding or 10
    
    llay.Element({
        id = id_sys.get("panel", nil, options.id),
        backgroundColor = bg,
        layout = {
            sizing = options.width and { width = options.width } or { width = "GROW", height = "GROW" },
            padding = {padding, padding, padding, padding},
            childGap = theme.spacing.item_spacing.medium,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
        }
    }, children_fn)
end

function M.window(title, options, children_fn)
    options = options or {}
    local id = id_sys.get("window", title, options.id)
    
    -- Floating Logic
    local floating_props = nil
    if options.floating then
        local pos = memory.get_state(id.id .. "_pos", { x = 100, y = 100 })
        
        floating_props = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            offset = pos,
            zIndex = 50
        }
    end

    -- Window Container
    llay.Element({
        id = id,
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.medium,
        border = {
            width = 1,
            color = theme.visuals.colors.fg_stroke.border
        },
        layout = {
            sizing = options.size or { width = 300, height = "FIT" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0
        },
        floating = floating_props
    }, function()
        -- Title Bar
        local tb_id = llay.ID(id.id .. "_titlebar")
        llay.Element({
            id = tb_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = "FIT" },
                padding = { 8, 4, 8, 4 }
            }
        }, function()
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.heading_3 and theme.text_styles.heading_3.size or 14,
                fontWeight = "BOLD"
            })
        end)
        
        -- Drag handling
        if options.floating then
             local hovered = llay._core.pointer_over(tb_id.id)
             local down = _G.raylib.IsMouseButtonDown(0)
             
             local drag_state_key = id.id .. "_dragging"
             local is_dragging = memory.get_state(drag_state_key, false)
             
             if down and hovered and not is_dragging then
                 is_dragging = true
                 memory.set_state(drag_state_key, true)
             elseif not down and is_dragging then
                 is_dragging = false
                 memory.set_state(drag_state_key, false)
             end
             
             if is_dragging then
                 local delta = _G.raylib.GetMouseDelta()
                 local pos = memory.get_state(id.id .. "_pos", { x = 100, y = 100 })
                 pos.x = pos.x + delta.x
                 pos.y = pos.y + delta.y
                 memory.set_state(id.id .. "_pos", pos)
             end
        end
        
        -- Body
        llay.Element({
            id = llay.ID_LOCAL("body"),
            layout = {
                sizing = { width = "GROW", height = "FIT" },
                padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                childGap = theme.spacing.item_spacing.medium,
                layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
            }
        }, children_fn)
    end)
end

function M.scroll_area(options, children_fn)
    options = options or {}
    local id = id_sys.get("scroll_area", nil, options.id)
    local width = options.width or "GROW"
    local height = options.height or "GROW"
    
    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = height },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = theme.spacing.item_spacing.medium
        },
        clip = { vertical = true, horizontal = false } -- Enable scrolling
    }, children_fn)
end

return M
