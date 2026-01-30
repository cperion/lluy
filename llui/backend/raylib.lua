local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

local font = nil
local temp_color = ffi.new("Color", { r = 0, g = 0, b = 0, a = 0 })

function M.set_font(font_path, base_size)
    if font_path and raylib.FileExists(font_path) then
        local size = base_size or 32
        font = raylib.LoadFontEx(font_path, size, nil, 0)
        if font and font.texture.id > 0 then
            raylib.SetTextureFilter(font.texture, raylib.TEXTURE_FILTER_BILINEAR)
        end
    end
    return font
end

function M.get_font()
    return font
end

local function to_rl(c)
    if not c then
        temp_color.r = 255; temp_color.g = 0; temp_color.b = 255; temp_color.a = 255
        return temp_color
    end
    temp_color.r = c[1] or c.r or 0
    temp_color.g = c[2] or c.g or 0
    temp_color.b = c[3] or c.b or 0
    temp_color.a = c[4] or c.a or 255
    return temp_color
end

function M.rect(rect, color, radius)
    local col = to_rl(color)
    local r = {
        x = rect.x or 0,
        y = rect.y or 0,
        width = rect.width or 0,
        height = rect.height or 0
    }
    
    if radius and radius > 0 then
        local min_side = math.min(r.width, r.height)
        local roundness = min_side > 0 and math.min(1.0, (radius * 2) / min_side) or 0
        raylib.DrawRectangleRounded(r, roundness, 32, col)
    else
        raylib.DrawRectangleRec(r, col)
    end
end

function M.border(rect, width, color, radius)
    local bw = width or 1
    if bw <= 0 then return end

    local col = to_rl(color)
    -- Expand rect by border_width/2 so border is centered on the edge
    -- (Raylib draws lines on the inside, we want them centered like Love2D)
    local inset = bw * 0.5
    local r = {
        x = (rect.x or 0) - inset,
        y = (rect.y or 0) - inset,
        width = (rect.width or 0) + bw,
        height = (rect.height or 0) + bw
    }

    if radius and radius > 0 then
        -- Calculate roundness once using ORIGINAL rect dimensions
        -- so it matches the fill's triangle fan exactly
        local orig_min_side = math.min(rect.width or 0, rect.height or 0)
        local roundness = orig_min_side > 0 and math.min(1.0, (radius * 2) / orig_min_side) or 0

        raylib.DrawRectangleRoundedLines(r, roundness, 32, bw, col)

        -- Draw extra 1px line INSIDE the original border
        local inner_r = {
            x = r.x + 0.5,
            y = r.y + 0.5,
            width = r.width - 1,
            height = r.height - 1
        }
        -- Use same roundness so triangles align with fill
        raylib.DrawRectangleRoundedLines(inner_r, roundness, 32, 1, col)
    else
        raylib.DrawRectangleLinesEx(r, bw, col)
        -- Draw extra 1px line INSIDE
        local inner_r = {
            x = r.x + 0.5,
            y = r.y + 0.5,
            width = r.width - 1,
            height = r.height - 1
        }
        raylib.DrawRectangleLinesEx(inner_r, 1, col)
    end
end

function M.circle(center, radius, color)
    if raylib.DrawCircleV then
        raylib.DrawCircleV({ x = center.x, y = center.y }, radius, to_rl(color))
    else
        raylib.DrawCircle(center.x, center.y, radius, to_rl(color))
    end
end

function M.circle_border(center, radius, thickness, color)
    -- Note: Raylib doesn't have variable thickness circle lines
    -- We draw multiple circles or use a thick stroke approximation if needed
    local col = to_rl(color)
    if thickness <= 1 then
        -- Simple 1px outline
        if raylib.DrawCircleLinesV then
            raylib.DrawCircleLinesV({ x = center.x, y = center.y }, radius, col)
        else
            raylib.DrawCircleLines(center.x, center.y, radius, col)
        end
    else
        -- Thicker border: draw a ring
        for i = 0, thickness - 1 do
            local r = radius - i * 0.5
            if r > 0 then
                if raylib.DrawCircleLinesV then
                    raylib.DrawCircleLinesV({ x = center.x, y = center.y }, r, col)
                else
                    raylib.DrawCircleLines(center.x, center.y, r, col)
                end
            end
        end
    end
end

function M.line(start_pos, end_pos, thickness, color)
    raylib.DrawLineEx(start_pos, end_pos, thickness or 1, to_rl(color))
end

function M.texture(tex, rect, tint)
    if tex then
        local r = {
            x = rect.x or 0,
            y = rect.y or 0,
            width = rect.width or 0,
            height = rect.height or 0
        }
        local col = to_rl(tint)
        local source = {x=0, y=0, width=tex.width, height=tex.height}
        raylib.DrawTexturePro(tex, source, r, {x=0,y=0}, 0, col)
    end
end

local function get_vertical_centering_offset(text)
    if not font or font.texture.id == 0 or not text or #text == 0 then return 0 end
    
    -- We need to inspect the glyphs to find the visual bounding box
    local min_y = 10000
    local max_y = -10000
    local found = false
    
    for i = 1, #text do
        local b = string.byte(text, i)
        -- Support basic ASCII range for centering calculation
        -- (Complex scripts might need full UTF-8 decoding)
        if b > 32 then 
            local idx = raylib.GetGlyphIndex(font, b)
            if idx >= 0 then
                local g = font.glyphs[idx]
                local r = font.recs[idx]
                
                local top = g.offsetY
                local bottom = top + r.height
                
                if top < min_y then min_y = top end
                if bottom > max_y then max_y = bottom end
                found = true
            end
        end
    end
    
    if not found then return 0 end
    
    -- Calculate how much to shift to align the visual center with the line height center
    -- Expected line height is baseSize (which layout used)
    local visual_center = min_y + (max_y - min_y) / 2
    local line_center = font.baseSize / 2
    
    -- Positive offset pushes text down
    return line_center - visual_center
end

function M.text(pos, text, size, color)
    local px = pos.x
    local py = pos.y
    local col = to_rl(color)

    if font and font.texture.id > 0 then
        -- DISABLED: Text centering offset removed for testing alignment
        -- local scale = size / font.baseSize
        -- local offset = get_vertical_centering_offset(text) * scale
        -- py = py + offset
        
        raylib.DrawTextEx(font, text, {x=px, y=py}, size, 0, col)
    else
        raylib.DrawText(text, px, py, size, col)
    end
end

-- Measure text dimensions
function M.measure_text(text, size, font_override)
    local f = font_override or font
    if f and f.texture.id > 0 then
        local m = raylib.MeasureTextEx(f, text, size, 0)
        return { width = m.x, height = m.y }
    end
    -- Fallback
    return { width = #text * (size * 0.6), height = size }
end

function M.scissor_start(rect)
    raylib.BeginScissorMode(
        rect.x or 0, 
        rect.y or 0, 
        rect.width or 0, 
        rect.height or 0
    )
end

function M.scissor_end()
    raylib.EndScissorMode()
end

-- =============================================================================
-- Simple Widget Capture API (KISS)
-- =============================================================================

local capture_rt = nil

-- Capture a widget by rendering it and cropping to its bounding box
-- render_fn: function that renders the widget
-- filename: output filename (optional, if nil returns Image object)
-- padding: extra pixels around the widget (default: 2)
-- Returns: Image object (if no filename), or nil
function M.capture_widget(render_fn, filename, padding)
    padding = padding or 2
    local llay = require("init")
    
    -- Initialize layout
    llay.set_pointer_state(-1000, -1000, false)
    llay.update_scroll_containers(true, 0, 0, 0)
    llay.set_dimensions(400, 300)
    llay.begin_layout()
    
    -- Render widget centered
    llay.Element({
        layout = {
            sizing = { width = "GROW", height = "GROW" },
            childAlignment = { x = 1, y = 1 }, -- CENTER
            padding = { 50, 50, 50, 50 }
        }
    }, render_fn)
    
    -- Get render commands
    local cmds = llay.end_layout()
    
    -- Find the widget's bounding box (first non-zero ID)
    local bounds = nil
    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)
        if id and id > 0 then
            bounds = cmd.boundingBox
            break
        end
    end
    
    if not bounds then
        return nil
    end
    
    -- Create/resize render texture
    if not capture_rt or capture_rt.texture.width < 400 or capture_rt.texture.height < 300 then
        if capture_rt then
            raylib.UnloadRenderTexture(capture_rt)
        end
        capture_rt = raylib.LoadRenderTexture(400, 300)
    end
    
    -- Render to texture
    raylib.BeginTextureMode(capture_rt)
    raylib.ClearBackground({ r = 0, g = 0, b = 0, a = 0 })
    
    -- Use the renderer module to draw commands
    local renderer = require("llui.renderer")
    renderer.render(cmds)
    
    raylib.EndTextureMode()
    
    -- Load full image from texture
    local full_img = raylib.LoadImageFromTexture(capture_rt.texture)
    
    -- Calculate crop with padding
    local x = math.max(0, math.floor(bounds.x - padding))
    local y = math.max(0, math.floor(bounds.y - padding))
    local w = math.min(full_img.width - x, math.ceil(bounds.width + padding * 2))
    local h = math.min(full_img.height - y, math.ceil(bounds.height + padding * 2))
    
    if w <= 0 or h <= 0 then
        raylib.UnloadImage(full_img)
        return nil
    end
    
    -- Crop to widget bounds
    local cropped = raylib.ImageFromImage(full_img, {
        x = x, y = y, width = w, height = h
    })
    
    raylib.UnloadImage(full_img)
    
    -- Save or return
    if filename then
        raylib.ExportImage(cropped, filename)
        raylib.UnloadImage(cropped)
        return nil
    else
        return cropped
    end
end

-- Capture multiple states of the same widget
-- states: table of { name = render_fn }
-- output_dir: directory to save files
-- base_name: base filename (e.g., "button" -> "button_normal.png")
function M.capture_states(states, output_dir, base_name)
    output_dir = output_dir or "screenshots"
    base_name = base_name or "widget"
    
    -- Ensure directory exists
    os.execute("mkdir -p " .. output_dir)
    
    local results = {}
    for state_name, render_fn in pairs(states) do
        local filename = output_dir .. "/" .. base_name .. "_" .. state_name .. ".png"
        M.capture_widget(render_fn, filename)
        table.insert(results, filename)
    end
    
    return results
end

return M
