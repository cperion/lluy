local ffi = require("ffi")
local llay = require("init")

local M = {}

-- Active backend (lazy loaded)
local active_backend = nil
local scissor_stack = {}

local function extract_color(c) return {c.r, c.g, c.b, c.a} end

-- Set the active rendering backend
-- backend_name: "raylib" | "love2d"
function M.set_backend(backend_name)
    if backend_name == "raylib" then
        active_backend = require("llui.backend.raylib")
    elseif backend_name == "love2d" then
        active_backend = require("llui.backend.love2d")
    else
        error("Unknown backend: " .. tostring(backend_name) .. ". Use 'raylib' or 'love2d'.")
    end
end

-- Get the currently active backend
function M.get_backend()
    if not active_backend then
        -- Default to raylib if not set
        active_backend = require("llui.backend.raylib")
    end
    return active_backend
end

function M.render(commands)
    -- Ensure we have a backend
    local backend = M.get_backend()
    
    -- Clear scissor stack at start
    for k in pairs(scissor_stack) do
        scissor_stack[k] = nil
    end

    for i = 0, commands.length - 1 do
        local cmd = commands.internalArray[i]
        local b = cmd.boundingBox

        -- Snap bounding box to pixel grid to avoid 1px seams from subpixel sampling.
        -- Round both edges (start and end) then recompute size so fill and stroke
        -- share identical integer geometry.
        local rx_f, ry_f, rw_f, rh_f = b.x, b.y, b.width, b.height
        local sx = math.floor(rx_f + 0.5)
        local sy = math.floor(ry_f + 0.5)
        local ex = math.floor(rx_f + rw_f + 0.5)
        local ey = math.floor(ry_f + rh_f + 0.5)
        local rx, ry = sx, sy
        local rw, rh = math.max(0, ex - sx), math.max(0, ey - sy)

        if cmd.commandType == llay.RenderCommandType.RECTANGLE then
            local rd = cmd.renderData.rectangle
            if rw > 0 and rh > 0 then
                backend.rect({x=rx, y=ry, width=rw, height=rh}, extract_color(rd.backgroundColor), rd.cornerRadius.topLeft)
            end

        elseif cmd.commandType == llay.RenderCommandType.BORDER then
             local rd = cmd.renderData.border
             if rw > 0 and rh > 0 then
                local bw = rd.width.left
                -- Use exact same rect as fill (like Raylib example)
                -- DrawRectangleRounded + DrawRectangleRoundedLinesEx both use same rect
                backend.border(
                    {x=rx, y=ry, width=rw, height=rh}, 
                    bw, 
                    extract_color(rd.color), 
                    rd.cornerRadius.topLeft
                )
             end

        elseif cmd.commandType == llay.RenderCommandType.TEXT then
            local rd = cmd.renderData.text
            local str = ffi.string(rd.stringContents.chars, rd.stringContents.length)
            backend.text({x=rx, y=ry}, str, rd.fontSize, extract_color(rd.textColor))

        elseif cmd.commandType == llay.RenderCommandType.SCISSOR_START then
            local scissor_rect = {
                x = rx,
                y = ry,
                width = math.max(0, rw),
                height = math.max(0, rh)
            }
            table.insert(scissor_stack, scissor_rect)
            backend.scissor_start(scissor_rect)

        elseif cmd.commandType == llay.RenderCommandType.SCISSOR_END then
            table.remove(scissor_stack)
            if #scissor_stack > 0 then
                local prev = scissor_stack[#scissor_stack]
                backend.scissor_start(prev)
            else
                backend.scissor_end()
            end

        elseif cmd.commandType == llay.RenderCommandType.CUSTOM then
            local draw_fn = llay.get_render_callback(cmd.id)
            if draw_fn and rw > 0 and rh > 0 then
                draw_fn({x=rx, y=ry, width=rw, height=rh}, backend)
            end
        end
    end

    -- End any remaining scissor mode
    if #scissor_stack > 0 then
        backend.scissor_end()
    end
end

return M
