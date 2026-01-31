local llay = require("init")
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local state = require("llui.state")
local interact = require("llui.interact")
local Rect = require("llui.internal.rect")
local ZStack = require("llui.internal.z_stack")

local M = {}

-- Module-level state (not persistent - rebuilt each frame)
local _windows = {}           -- id -> window state
local _window_order = {}      -- array of ids in declaration order
local _workspace_rect = nil
local _focused_id = nil
local _z_popup = 30000
local _press_focus_resolved = false

function M.init()
    _windows = {}
    _window_order = {}
    _workspace_rect = nil
    _focused_id = nil
    ZStack.reset()
end

function M.desktop(options, children_fn)
    options = options or {}
    
    layout.element({
        id = llay.ID("desktop_root"),
        backgroundColor = options.backgroundColor or theme.visuals.colors.bg_fill.primary,
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
        },
    }, children_fn)
end

function M.taskbar(options, children_fn)
    options = options or {}
    local s = theme.spacing
    local height = options.height or 40
    
    layout.element({
        id = llay.ID("taskbar"),
        backgroundColor = options.backgroundColor or theme.visuals.colors.bg_fill.secondary,
        border = { width = 1, color = theme.visuals.colors.fg_stroke.border },
        layout = {
            sizing = { width = "GROW", height = height },
            padding = { s.padding.sm, s.padding.xs, s.padding.sm, s.padding.xs },
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = s.gap.sm,
            childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER },
        },
    }, children_fn)
end

function M.begin_frame(workspace_rect)
    _workspace_rect = workspace_rect
    _window_order = {}
    _press_focus_resolved = false
    -- Note: _windows persists across frames for state management

    -- Resolve focus/z once per mouse press using CURRENT window z-order, not declaration order.
    local ptr = interact.pointer()
    if ptr.pressed then
        local best_id = nil
        local best_z = nil

        for id, win in pairs(_windows) do
            if win.open and not win.minimized and win.floating ~= false then
                local grab = win.resize_grab_px or 6
                local rect = Rect.expand(Rect.from_pos_size(win.pos, win.size), grab)
                if Rect.contains(rect, ptr.x, ptr.y) then
                    if best_z == nil or win.z_index > best_z then
                        best_id = id
                        best_z = win.z_index
                    end
                end
            end
        end

        if best_id then
            local w = _windows[best_id]
            w.z_index = ZStack.bring_to_front(w.z_index)
            _focused_id = best_id
        else
            _focused_id = nil
        end

        _press_focus_resolved = true
    end
end

-- Validation: IDs must be strings
local function validate_id(id)
    if type(id) ~= "string" then
        error("Window ID must be a string, got " .. type(id))
    end
    if id == "" then
        error("Window ID cannot be empty")
    end
end

function M.window(id, title, options, children_fn)
    options = options or {}
    validate_id(id)
    
    -- Check for duplicate in this frame
    if _windows[id] and _windows[id]._declared_this_frame then
        error("Duplicate window ID in same frame: " .. id)
    end
    
    -- Get or create window state
    local win = _windows[id]
    if not win then
        win = {
            id = id,
            title = title,
            open = options.open ~= false,
            minimized = false,
            maximized = false,
            pos = options.default_pos or {x = 140, y = 120},
            size = options.size or {width = 480, height = 360},
            restore_pos = nil,
            restore_size = nil,
            z_index = ZStack.allocate(),
            _declared_this_frame = true
        }
        _windows[id] = win
    else
        win._declared_this_frame = true
        win.title = title  -- Title can change
        win.floating = options.floating
        win.resize_grab_px = options.resize_grab_px or win.resize_grab_px
        -- Apply external open/close
        if options.open ~= nil then
            win.open = options.open
        end
    end
    
    -- Calculate geometry FIRST (before rendering) - FIXES maximize timing issue
    if win.maximized and (options.workspace_rect or _workspace_rect) then
        local wr = options.workspace_rect or _workspace_rect
        win.pos = {x = wr.x, y = wr.y}
        win.size = {width = wr.width, height = wr.height}
    end
    
    if not win.open then
        _window_order[#_window_order + 1] = win
        return win
    end
    
    if win.minimized then
        _window_order[#_window_order + 1] = win
        return win
    end
    
    local ptr = interact.pointer()
    local win_rect = Rect.from_pos_size(win.pos, win.size)
    local titlebar_h = options.titlebar_height or 28
    local grab = options.resize_grab_px or 6
    local outer_rect = Rect.expand(win_rect, grab)
    win.floating = options.floating
    win.resize_grab_px = grab
    
    -- Focus/z are resolved in begin_frame based on topmost window under cursor.
    
    local is_focused = (_focused_id == id)
    
    -- Drag handling
    local drag_id = interact.create_id_with_prefix("wm_drag", id, {})
    local drag_resp = interact.check(drag_id)
    
    if drag_resp.active and options.movable ~= false and not win.maximized then
        win.pos.x = win.pos.x + ptr.dx
        win.pos.y = win.pos.y + ptr.dy
        
        if options.clamp_to_workspace ~= false and (options.workspace_rect or _workspace_rect) then
            local wr = options.workspace_rect or _workspace_rect
            local min_vis = options.min_title_visible or 80
            win.pos.x = Rect.clamp(win.pos.x, 
                wr.x - win.size.width + min_vis,
                wr.x + wr.width - min_vis)
            win.pos.y = Rect.clamp(win.pos.y,
                wr.y,
                wr.y + wr.height - titlebar_h)
        end
    end
    
    -- Resize handling (if resizable and not maximized/minimized)
    if options.floating and options.resizable ~= false and not win.maximized and not win.minimized then
        -- Resize handles will be implemented here
        -- For now, the outer_rect hit testing above handles bring-to-front
    end
    
    -- Window root element
    layout.element({
        id = interact.create_id_with_prefix("oswin", id, {}),
        backgroundColor = theme.visuals.colors.bg_fill.primary,
        cornerRadius = theme.visuals.corner_radius.medium,
        border = { width = 1, color = is_focused and theme.selection.stroke.color or theme.visuals.colors.fg_stroke.border },
        layout = {
            sizing = win.size,
            layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
            childGap = 0,
        },
        floating = options.floating and { offset = win.pos, zIndex = win.z_index } or nil,
    }, function()
        -- Titlebar (drag target)
        layout.element({
            id = drag_id,
            backgroundColor = theme.visuals.colors.bg_fill.header,
            layout = {
                sizing = { width = "GROW", height = titlebar_h },
                padding = { theme.spacing.padding.sm, theme.spacing.padding.xs, theme.spacing.padding.xs, theme.spacing.padding.sm },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER },
            },
        }, function()
            llay.Text(title, {
                color = theme.visuals.colors.fg_stroke.text.primary,
                fontSize = theme.text_styles.button.size,
                fontWeight = "BOLD",
            })
            
            -- Spacer
            llay.Element({ layout = { sizing = { width = "GROW", height = 1 } } }, function() end)
            
            -- Window controls
            local function control_btn(name, label)
                local bid = interact.create_id_with_prefix("oswin_btn", id .. "_" .. name, {})
                local resp = interact.check(bid)
                
                local bg = { 0, 0, 0, 0 }
                if resp.hovered then
                    bg = theme.visuals.colors.bg_fill.secondary
                elseif resp.active then
                    bg = theme.visuals.colors.bg_fill.tertiary
                end
                
                layout.element({
                    id = bid,
                    backgroundColor = bg,
                    cornerRadius = theme.visuals.corner_radius.tiny,
                    layout = { sizing = { width = 22, height = 20 } },
                }, function()
                    llay.Text(label, {
                        color = theme.visuals.colors.fg_stroke.text.primary,
                        fontSize = 14,
                        fontWeight = "BOLD",
                    })
                end)
                
                return resp
            end
            
            -- Minimize button
            if options.minimizable ~= false then
                local r = control_btn("min", "–")
                if r.clicked then
                    win.minimized = true
                end
            end
            
            -- Maximize/Restore button
            if options.maximizable ~= false then
                local r = control_btn("max", win.maximized and "❐" or "□")
                if r.clicked then
                    if not win.maximized then
                        -- Save restore state
                        win.restore_pos = {x = win.pos.x, y = win.pos.y}
                        win.restore_size = {width = win.size.width, height = win.size.height}
                    else
                        -- Restore
                        if win.restore_pos then
                            win.pos = win.restore_pos
                        end
                        if win.restore_size then
                            win.size = win.restore_size
                        end
                    end
                    win.maximized = not win.maximized
                end
            end
            
            -- Close button
            if options.closable ~= false then
                local r = control_btn("close", "×")
                if r.clicked then
                    win.open = false
                end
            end
        end)
        
        -- Body
        if not win.minimized then
            layout.element({
                id = llay.ID_LOCAL("body"),
                layout = {
                    sizing = { width = "GROW", height = "GROW" },
                    padding = { theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin, theme.spacing.window_margin },
                    childGap = theme.spacing.gap.sm,
                    layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                },
            }, children_fn)
        end
    end)
    
    _window_order[#_window_order + 1] = win
    return win
end

function M.popup_z()
    return _z_popup
end

function M.windows()
    return _window_order
end

function M.get_focused_window_id()
    return _focused_id
end

function M.bring_to_front(id)
    validate_id(id)
    local win = _windows[id]
    if win then
        win.z_index = ZStack.bring_to_front(win.z_index)
        _focused_id = id
    end
end

function M.set_open(id, open)
    validate_id(id)
    local win = _windows[id]
    if win then
        win.open = open == true
        if win.open then
            win.minimized = false
        end
    end
end

function M.set_minimized(id, minimized)
    validate_id(id)
    local win = _windows[id]
    if win then
        win.minimized = minimized == true
    end
end

function M.close(id)
    validate_id(id)
    local win = _windows[id]
    if win then
        win.open = false
    end
end

function M.toggle_minimized(id)
    validate_id(id)
    local win = _windows[id]
    if win then
        win.minimized = not win.minimized
        return win.minimized
    end
    return false
end

function M.window_state(id)
    validate_id(id)
    return _windows[id]
end

-- Call at end of frame to clean up closed windows
function M.end_frame()
    -- Remove closed windows from _windows and clean up persistent state
    for id, win in pairs(_windows) do
        if not win.open and not win._declared_this_frame then
            -- Window was closed and not re-declared - clean up
            _windows[id] = nil
            -- Clean up persistent state for this window
            state.delete_scope("oswin_" .. id)
        end
        win._declared_this_frame = false  -- Reset for next frame
    end
end

return M
