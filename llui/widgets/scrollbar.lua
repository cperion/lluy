local llay = require("init")
local theme = require("llui.design.theme")
local id_sys = require("llui.id")
local Component = require("llui.component")
local continuous_drag = require("llui.behaviors.continuous_drag")
local atoms = require("llui.widgets.atoms")
local memory = require("llui.memory")
local fsm = require("llui.fsm")
local kernel = require("llui.kernel")

local M = {}

local function to_element_id(id_variant)
    if not id_variant then return nil end
    local t = type(id_variant)
    if t == "number" then
        return id_variant
    end
    if t == "string" then
        return llay.ID(id_variant).id
    end
    if (t == "table" or t == "cdata") and id_variant.id then
        return id_variant.id
    end
    return nil
end

function M.v_scrollbar(scroll_id, options)
    options = options or {}
    local sid = to_element_id(scroll_id)
    if not sid then return end

    local info = llay.get_scroll_info_for and llay.get_scroll_info_for(sid) or nil
    if not info or not info.found or not info.clip or not info.clip.vertical then
        return
    end

    local viewport_h = info.viewport and info.viewport.height or 0
    local content_h = info.contentSize and info.contentSize.height or 0
    local scroll_y = info.scrollPosition and info.scrollPosition.y or 0

    local overflow = content_h - viewport_h
    if overflow <= 0 and options.always_show ~= true then
        return
    end

    local w = options.width or 10
    local min_thumb = options.min_thumb or 24
    local pad = options.padding or 2

    local track_h = math.max(0, viewport_h)
    local thumb_h = overflow > 0 and math.max(min_thumb, (viewport_h * viewport_h) / content_h) or track_h
    if thumb_h > track_h then thumb_h = track_h end
    local thumb_range = math.max(1, track_h - thumb_h)
    local scroll_range = math.max(1, overflow)

    local norm = 0
    if overflow > 0 then
        norm = (-scroll_y) / scroll_range
        if norm < 0 then norm = 0 end
        if norm > 1 then norm = 1 end
    end

    local thumb_y = norm * thumb_range

    local key_base = options.id_base or ("scrollbar_" .. sid)
    local track_id = llay.ID(key_base .. "_track")
    local track_id_num = id_sys.to_number(track_id)
    local thumb_id = llay.ID(key_base .. "_thumb")
    local thumb_id_num = id_sys.to_number(thumb_id)

    -- Drag FSM for thumb (pixel-space drag, mapped to scroll-space)
    local fsm_key = thumb_id_num .. "_drag_fsm"
    local drag_fsm = memory.get_state(fsm_key)
    if not drag_fsm then
        drag_fsm = fsm.create(continuous_drag)
        memory.set_state(fsm_key, drag_fsm)
    end

    local thumb_signals = kernel.get_signals(thumb_id_num)
    for sig, _ in pairs(thumb_signals) do
        local ctx = { id = thumb_id_num }
        if sig == "press" then
            ctx.pos = { x = 0, y = thumb_y }
        end
        fsm.step(drag_fsm, sig, ctx)
    end

    local visuals = theme.visuals
    local track_col = options.track_color or visuals.colors.bg_fill.secondary
    local thumb_col = options.thumb_color or visuals.colors.bg_fill.primary
    local thumb_col_hot = options.thumb_hover_color or visuals.colors.bg_fill.header
    local stroke_col = options.stroke_color or visuals.colors.fg_stroke.border

    local is_hot = thumb_signals.hover or drag_fsm.state == "dragging"

    llay.Element({
        id = track_id,
        layout = {
            sizing = { width = w, height = "GROW" },
            padding = { 0, 0, 0, 0 },
        },
    }, function()
        llay.Custom({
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

        -- Thumb element for hit-testing / capture
        llay.Element({
            id = thumb_id,
            layout = {
                sizing = { width = "GROW", height = thumb_h },
            },
        }, function() end)
    end)

    -- Track click paging (only when not dragging thumb)
    if drag_fsm.state ~= "dragging" and kernel.has_signal(track_id_num, "press") then
        local mp = kernel.pointer_pos()
        local local_y = mp.y - (info.boundingBox and info.boundingBox.y or 0)
        if local_y < thumb_y then
            scroll_y = scroll_y + viewport_h
        else
            scroll_y = scroll_y - viewport_h
        end
        llay.set_scroll_offset_for(sid, 0, scroll_y)
    end

    -- Apply thumb drag
    if drag_fsm.state == "dragging" and drag_fsm.data.current_pos then
        local new_thumb_y = drag_fsm.data.current_pos.y
        if new_thumb_y < 0 then new_thumb_y = 0 end
        if new_thumb_y > thumb_range then new_thumb_y = thumb_range end
        local new_norm = new_thumb_y / thumb_range
        local new_scroll_y = -new_norm * scroll_range
        llay.set_scroll_offset_for(sid, 0, new_scroll_y)
    end

    kernel.set_last_item(track_id_num)
end

return M
