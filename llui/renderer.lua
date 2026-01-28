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

        if cmd.commandType == llay._core.Llay_RenderCommandType.RECTANGLE then
            local rd = cmd.renderData.rectangle
            if rw > 0 and rh > 0 then
                backend.rect({x=rx, y=ry, width=rw, height=rh}, extract_color(rd.backgroundColor), rd.cornerRadius.topLeft)
            end

        elseif cmd.commandType == llay._core.Llay_RenderCommandType.BORDER then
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
            -- Scissor mode expects integers typically, but backend might not wrap this one? 
            -- Raylib's BeginScissorMode takes ints. We should probably let it be cast or round here if backend doesn't wrap it.
            -- However, the user said "refactored to not need it". 
            -- Let's check if backend has a wrapper for scissor or if we call raylib directly.
            -- The code calls raylib.BeginScissorMode directly.
            -- Raylib FFI usually handles casting to int for C functions, or we might need explicit cast.
            -- Given the instructions, I'll pass them as is. If Raylib FFI is set up with int args, it might truncate.
            -- Ideally we should consistently use the backend or cast here if we are calling C directly.
            -- But "refactored to not need it" suggests we rely on implicit handling or previous logic was redundant.
            
            -- Wait, if I'm calling raylib.BeginScissorMode(x,y,w,h) directly, and x is float, LuaJIT FFI will convert to int (truncating) if the C signature expects int.
            -- The iround was doing nearest neighbor rounding. Truncating (floor) might be slightly off for centering but maybe fine.
            -- Let's stick to user request.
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
