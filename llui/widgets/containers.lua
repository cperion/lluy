local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local interact = require("llui.interact")
local atoms = require("llui.widgets.atoms")
local window_mgr = require("llui.behaviors.window_manager")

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
    
    -- Use window manager behavior for z-index management
    -- Check if this window should be brought to front
    window_mgr.check_bring_to_front(id.id)
    
    -- Floating Logic with dynamic z-index
    local floating_props = nil
    if options.floating then
        local pos = memory.get_state(id.id .. "_pos", options.default_pos or { x = 100, y = 100 })
        
        -- Calculate z-index using window manager
        local final_z = window_mgr.calculate_z_index(id.id, options.z_index)
        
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
        
        -- Check if window is clicked (anywhere) to bring to front
        -- Use interact.response to check hover state from previous frame's hit-test
        if options.floating then
            local window_resp = interact.response(id.id, { enabled = true })
            local tb_resp = interact.response(tb_id.id, { enabled = true })
            
            -- If window or title bar is clicked, bring to front
            if (window_resp.clicked or tb_resp.clicked) then
                -- Mark for bringing to front NEXT frame (avoids timing issues)
                window_mgr.mark_clicked(id.id)
            end
        end
        
        -- Drag handling  
        -- FIX: Only check hover/drag if nothing else has capture, or we already have it
        -- This prevents stealing input when a modal or other element is active
        if options.floating then
             local can_interact = not interact.has_capture() or interact.is_captured(tb_id.id)
             local down = _G.raylib.IsMouseButtonDown(0)
             
             local drag_state_key = id.id .. "_dragging"
             local is_dragging = memory.get_state(drag_state_key, false)
             
             if can_interact then
                 -- Check hover using interact.response which works with the new frame timing
                 local tb_resp = interact.response(tb_id.id, { enabled = true })
                 local hovered = tb_resp.hovered
                 
                 -- Check if any control buttons are hovered
                 local button_hovered = false
                 if options.collapsible ~= false then
                     local collapse_resp = interact.response(llay.ID(id.id .. "_collapse").id, { enabled = true })
                     button_hovered = button_hovered or collapse_resp.hovered
                 end
                 if options.closable ~= false then
                     local close_resp = interact.response(llay.ID(id.id .. "_close").id, { enabled = true })
                     button_hovered = button_hovered or close_resp.hovered
                 end
                 
                 -- Start dragging: must be hovered, not over buttons, mouse down, not already dragging
                 if down and hovered and not button_hovered and not is_dragging then
                     is_dragging = true
                     memory.set_state(drag_state_key, true)
                     -- Manually capture pointer for this window
                     interact.capture(tb_id.id)
                     -- Mark for bringing to front NEXT frame
                     window_mgr.mark_clicked(id.id)
                 end
             end
             
             -- Stop dragging when mouse released (always check this)
             if not down and is_dragging then
                 is_dragging = false
                 memory.set_state(drag_state_key, false)
                 -- Release capture if we have it
                 if interact.is_captured(tb_id.id) then
                     interact.release()
                 end
             end
             
             -- Continue dragging if we have capture
             if is_dragging and interact.is_captured(tb_id.id) then
                 local delta = _G.raylib.GetMouseDelta()
                 local pos = memory.get_state(id.id .. "_pos", options.default_pos or { x = 100, y = 100 })
                 pos.x = pos.x + delta.x
                 pos.y = pos.y + delta.y
                 memory.set_state(id.id .. "_pos", pos)
             elseif is_dragging and not interact.is_captured(tb_id.id) then
                 -- Lost capture to another element
                 is_dragging = false
                 memory.set_state(drag_state_key, false)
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
