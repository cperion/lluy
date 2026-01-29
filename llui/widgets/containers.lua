local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")
local Draggable = require("llui.behaviors.draggable")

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
    
    -- Check if window is closed
    local is_open_key = id.id .. "_open"
    local is_open = memory.get_state(is_open_key, true)
    
    -- Check if window is collapsed/minimized
    local is_collapsed_key = id.id .. "_collapsed"
    local is_collapsed = memory.get_state(is_collapsed_key, false)
    
    -- Allow external control via options.open
    if options.open ~= nil then
        is_open = options.open
        memory.set_state(is_open_key, is_open)
    end
    
    -- If closed and not in preview mode, don't render
    if not is_open and not options.preview then
        return is_open, is_collapsed
    end
    
    -- Use capture semantics for "frontness" - no manual window manager needed
    -- The window with capture automatically becomes the front window
    local capture = llay.get_capture()
    local is_front = (capture == id.id)
    
    -- Floating Logic with z-index based on capture state
    local floating_props = nil
    if options.floating then
        local pos = memory.get_state(id.id .. "_pos", options.default_pos or { x = 100, y = 100 })
        
        -- Front window (captured) gets lower z-index to render LAST (on top)
        -- In llay, LOWER z-index renders last
        local final_z = is_front and 1 or options.z_index or 50
        
        floating_props = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            offset = pos,
            zIndex = final_z,
            pointerCaptureMode = llay.PointerCapture.CAPTURE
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
        
        -- Check titlebar hover for drag initiation
        local titlebar_hovered = false
        if options.floating then
            local tb_data = llay._core.get_element_data(tb_id.id)
            if tb_data and tb_data.found then
                local mp = _G.raylib.GetMousePosition()
                titlebar_hovered = llay._core.point_is_inside_rect(mp, tb_data.boundingBox)
            end
        end
        
        llay.Element({
            id = tb_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = "FIT" },
                padding = { 8, 4, 8, 4 },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
            }
        }, function()
            -- Title text
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.heading_3 and theme.text_styles.heading_3.size or 14,
                fontWeight = "BOLD"
            })
            
            -- Spacer
            llay.Element({
                layout = { sizing = { width = "GROW", height = 1 } }
            }, function() end)
            
            -- Collapse/Minimize button (if collapsible)
            if options.collapsible ~= false then
                local collapse_id = llay.ID(id.id .. "_collapse")
                local collapse_resp = interact.response(collapse_id.id, { enabled = true })
                local collapse_visuals = theme.interact(collapse_resp)
                
                llay.Element({
                    id = collapse_id,
                    backgroundColor = collapse_visuals.bg_fill,
                    cornerRadius = theme.visuals.corner_radius.tiny,
                    layout = {
                        sizing = { width = 20, height = 20 },
                        childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
                    }
                }, function()
                    llay.Text(is_collapsed and "▾" or "▴", {
                        color = collapse_visuals.fg_stroke,
                        fontSize = 14,
                        fontWeight = "BOLD"
                    })
                end)
                
                if collapse_resp.clicked then
                    is_collapsed = not is_collapsed
                    memory.set_state(is_collapsed_key, is_collapsed)
                end
            end
            
            -- Close button (if closable)
            if options.closable ~= false then
                local close_id = llay.ID(id.id .. "_close")
                local close_resp = interact.response(close_id.id, { enabled = true })
                local close_visuals = theme.interact(close_resp)
                
                llay.Element({
                    id = close_id,
                    backgroundColor = close_visuals.bg_fill,
                    cornerRadius = theme.visuals.corner_radius.tiny,
                    layout = {
                        sizing = { width = 20, height = 20 },
                        childAlignment = { x = llay.AlignX.CENTER, y = llay.AlignY.CENTER }
                    }
                }, function()
                    llay.Text("×", {
                        color = close_visuals.fg_stroke,
                        fontSize = 16,
                        fontWeight = "BOLD"
                    })
                end)
                
                if close_resp.clicked then
                    memory.set_state(is_open_key, false)
                    is_open = false
                end
            end
        end)
        
        -- Drag handling using Draggable behavior
        if options.floating then
            -- Don't drag if control buttons are hovered
            local button_hovered = false
            if options.collapsible ~= false then
                button_hovered = button_hovered or llay._core.pointer_over(llay.ID(id.id .. "_collapse").id)
            end
            if options.closable ~= false then
                button_hovered = button_hovered or llay._core.pointer_over(llay.ID(id.id .. "_close").id)
            end
            
            -- Use Draggable behavior - simple interface, complex implementation hidden
            local drag = Draggable.update(tb_id.id, { 
                hovered = titlebar_hovered and not button_hovered 
            })
            
            if drag.dragging then
                local pos = memory.get_state(id.id .. "_pos", options.default_pos or { x = 100, y = 100 })
                pos.x = pos.x + drag.delta.x
                pos.y = pos.y + drag.delta.y
                memory.set_state(id.id .. "_pos", pos)
            end
        end
        
        -- Body (only show if not collapsed)
        if (is_open or options.preview) and not is_collapsed then
            llay.Element({
                id = llay.ID_LOCAL("body"),
                layout = {
                    sizing = { width = "GROW", height = options.body_height or "FIT" },
                    padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                    childGap = theme.spacing.item_spacing.medium,
                    layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM
                }
            }, children_fn)
        end
    end)
    
    return is_open, is_collapsed
end

function M.scroll_area(options, children_fn)
    options = options or {}
    local id = id_sys.get("scroll_area", nil, options.id)
    local width = options.width or "GROW"
    local height = options.height or "GROW"
    
    -- Get scroll offset from llay core
    local scroll_offset = llay._core.get_scroll_offset and llay._core.get_scroll_offset() or { x = 0, y = 0 }
    
    llay.Element({
        id = id,
        layout = {
            sizing = { width = width, height = height },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = theme.spacing.item_spacing.medium
        },
        clip = { 
            vertical = true, 
            horizontal = options.horizontal or false,
            childOffset = scroll_offset
        }
    }, children_fn)
end

return M
