local layout = require("llui.layout")
local llay = require("init")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
local state = require("llui.state")
local interact = require("llui.interact")
local scroll = require("llui.scroll")

local M = {}

function M.v_scrollbar(scroll_id, options)
    options = options or {}
    if not scroll_id then return end

    -- Get scroll info
    local content_size = state.scope("scroll_" .. interact._get_key(scroll_id)).persistent("content_size", { width = 0, height = 0 })

    -- Get viewport rect
    local viewport_rect = layout.get_rect(scroll_id)
    local viewport_h = viewport_rect.found and viewport_rect.height or 0
    local viewport_w = viewport_rect.found and viewport_rect.width or 0

    local content_h = content_size.height or 0
    local scroll_info = scroll.get_info(scroll_id, content_size, { width = viewport_w, height = viewport_h })
    local scroll_y = scroll_info.offset.y

    local overflow = content_h - viewport_h
    if overflow <= 0 and options.always_show ~= true then
        return
    end

    local s = theme.spacing
    local w = options.width or s.scrollbar.width
    local min_thumb = options.min_thumb or s.scrollbar.thumb_min
    local pad = options.padding or s.scrollbar.margin

    local track_h = math.max(0, viewport_h)
    local thumb_h = overflow > 0 and math.max(min_thumb, (viewport_h * viewport_h) / content_h) or track_h
    if thumb_h > track_h then thumb_h = track_h end
    local thumb_range = math.max(1, track_h - thumb_h)
    local scroll_range = math.max(1, overflow)

    local norm = 0
    if overflow > 0 then
        norm = math.max(0, math.min(1, (-scroll_y) / scroll_range))
    end

    local thumb_y = norm * thumb_range

    local key_base = options.id_base or ("scrollbar_" .. interact._get_key(scroll_id))
    local track_id = interact.create_id(nil, { id = key_base .. "_track" })
    local thumb_id = interact.create_id(nil, { id = key_base .. "_thumb" })

    -- Unified area() primitive for thumb (captures on press for dragging)
    local thumb_resp = interact.check(thumb_id)
    local is_hot = thumb_resp.hovered or thumb_resp.active

    -- Store drag start position
    local drag_start_y_key = interact._get_key(thumb_id) .. "_drag_start_y"
    local drag_start_thumb_key = interact._get_key(thumb_id) .. "_drag_start_thumb"
    if thumb_resp.pressed then
        local ptr = interact.pointer()
        state.set_persistent(drag_start_y_key, ptr.y)
        state.set_persistent(drag_start_thumb_key, thumb_y)
    end

    local visuals = theme.visuals
    local track_col = options.track_color or visuals.colors.bg_fill.secondary
    local thumb_col = options.thumb_color or visuals.colors.bg_fill.primary
    local thumb_col_hot = options.thumb_hover_color or visuals.colors.bg_fill.header
    local stroke_col = options.stroke_color or visuals.colors.fg_stroke.border

    layout.element({
        id = track_id,
        layout = {
            sizing = { width = w, height = "GROW" },
            padding = { 0, 0, 0, 0 },
        },
    }, function()
        layout.custom({
            id = llay.ID_LOCAL("paint"),
            layout = { sizing = { width = "GROW", height = "GROW" } },
        }, function(rect, painter)
            painter.rect(rect, track_col, visuals.corner_radius.tiny)
            painter.border(rect, 1, stroke_col, visuals.corner_radius.tiny)

            local thumb_rect = {
                x = rect.x + pad,
                y = rect.y + pad + thumb_y,
                width = math.max(0, rect.width - pad * 2),
                height = math.max(0, thumb_h - pad * 2),
            }
            painter.rect(thumb_rect, is_hot and thumb_col_hot or thumb_col, visuals.corner_radius.tiny)
        end)

        -- Thumb element for hit-testing
        layout.element({
            id = thumb_id,
            layout = {
                sizing = { width = "GROW", height = thumb_h },
            },
        }, function() end)
    end)

    -- Track click paging (when not dragging thumb)
    local track_resp = interact.check(track_id)
    if not thumb_resp.active and track_resp.pressed then
        local ptr = interact.pointer()
        local local_y = ptr.y - (viewport_rect.found and viewport_rect.y or 0)
        if local_y < thumb_y then
            scroll_y = scroll_y + viewport_h
        else
            scroll_y = scroll_y - viewport_h
        end
        scroll.set_offset(scroll_id, 0, scroll_y, content_size, { width = viewport_w, height = viewport_h })
    end

    -- Apply thumb drag
    if thumb_resp.dragging then
        local drag_start_y = state.persistent(drag_start_y_key, interact.pointer().y)
        local drag_start_thumb = state.persistent(drag_start_thumb_key, thumb_y)
        local ptr = interact.pointer()
        local delta_y = ptr.y - drag_start_y
        local new_thumb_y = math.max(0, math.min(thumb_range, drag_start_thumb + delta_y))
        local new_norm = new_thumb_y / thumb_range
        local new_scroll_y = -new_norm * scroll_range
        scroll.set_offset(scroll_id, 0, new_scroll_y, content_size, { width = viewport_w, height = viewport_h })
    end
end

return M
