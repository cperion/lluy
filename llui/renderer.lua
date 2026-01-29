local ffi = require("ffi")
local llay = require("init")
local backend = require("llui.backend.raylib")

local M = {}

local scissor_stack = {}
local function extract_color(c) return {c.r, c.g, c.b, c.a} end

function M.render(commands)
    local raylib = _G.raylib

    raylib.EndScissorMode()
    for k in pairs(scissor_stack) do
        scissor_stack[k] = nil
    end

    for i = 0, commands.length - 1 do
        local cmd = commands.internalArray[i]
        local b = cmd.boundingBox

        -- Pass raw float coordinates; backend handles pixel snapping if needed.
        local rx, ry, rw, rh = b.x, b.y, b.width, b.height

        if cmd.commandType == llay.RenderCommandType.RECTANGLE then
            local rd = cmd.renderData.rectangle
            if rw > 0 and rh > 0 then
                backend.rect({x=rx, y=ry, width=rw, height=rh}, extract_color(rd.backgroundColor), rd.cornerRadius.topLeft)
            end

        elseif cmd.commandType == llay.RenderCommandType.BORDER then
             local rd = cmd.renderData.border
             if rw > 0 and rh > 0 then
                -- Inset the border by half its width to align with the fill rect
                -- This prevents the 1px gap caused by border being drawn centered on the edge
                local bw = rd.width.left
                local inset = bw * 0.5
                backend.border(
                    {x=rx + inset, y=ry + inset, width=rw - bw, height=rh - bw}, 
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
            raylib.BeginScissorMode(scissor_rect.x, scissor_rect.y, scissor_rect.width, scissor_rect.height)

        elseif cmd.commandType == llay.RenderCommandType.SCISSOR_END then
            table.remove(scissor_stack)
            if #scissor_stack > 0 then
                local prev = scissor_stack[#scissor_stack]
                raylib.BeginScissorMode(prev.x, prev.y, prev.width, prev.height)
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

    raylib.EndScissorMode()
end

return M
