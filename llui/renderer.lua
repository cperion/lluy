local ffi = require("ffi")
local llay = require("init")
local backend = require("llui.backend.raylib")
local round = require("llui.round")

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

        local rrect = round.iround(b.x, b.y, b.width, b.height)
        local rx, ry, rw, rh = rrect.x, rrect.y, rrect.width, rrect.height

        if cmd.commandType == llay._core.Llay_RenderCommandType.RECTANGLE then
            local rd = cmd.renderData.rectangle
            if rw > 0 and rh > 0 then
                backend.rect({x=rx, y=ry, width=rw, height=rh}, extract_color(rd.backgroundColor), rd.cornerRadius.topLeft)
            end

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.BORDER then
             local rd = cmd.renderData.border
             if rw > 0 and rh > 0 then
                backend.border({x=rx, y=ry, width=rw, height=rh}, rd.width.left, extract_color(rd.color))
             end

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.TEXT then
            local rd = cmd.renderData.text
            local str = ffi.string(rd.stringContents.chars, rd.stringContents.length)
            backend.text({x=rx, y=ry}, str, rd.fontSize, extract_color(rd.textColor))

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.SCISSOR_START then
            local scissor_rect = {
                x = rx,
                y = ry,
                width = math.max(0, rw),
                height = math.max(0, rh)
            }
            table.insert(scissor_stack, scissor_rect)
            raylib.BeginScissorMode(scissor_rect.x, scissor_rect.y, scissor_rect.width, scissor_rect.height)

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.SCISSOR_END then
            table.remove(scissor_stack)
            if #scissor_stack > 0 then
                local prev = scissor_stack[#scissor_stack]
                raylib.BeginScissorMode(prev.x, prev.y, prev.width, prev.height)
            else
                backend.scissor_end()
            end

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.CUSTOM then
            local draw_fn = llay.get_render_callback(cmd.id)
            if draw_fn and rw > 0 and rh > 0 then
                draw_fn({x=rx, y=ry, width=rw, height=rh}, backend)
            end
        end
    end

    raylib.EndScissorMode()
end

return M
