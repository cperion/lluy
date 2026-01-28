local llay = require("init")
local renderer = require("llui.renderer")
local backend = require("llui.backend.raylib")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

-- =============================================================================
-- Internal State
-- =============================================================================
local rt = nil
local capture_state = {
    width = 800,
    height = 600,
    output_dir = "screenshots",
    padding = 4,
}

-- =============================================================================
-- Core API
-- =============================================================================

function M.configure(config)
    config = config or {}
    capture_state.width = config.width or capture_state.width
    capture_state.height = config.height or capture_state.height
    capture_state.output_dir = config.output_dir or capture_state.output_dir
    capture_state.padding = config.padding or capture_state.padding

    -- Ensure output directory exists
    os.execute("mkdir -p " .. capture_state.output_dir)

    return M
end

function M.init(font_path)
    font_path = font_path or "fonts/Inter-Variable.ttf"

    -- Initialize llay
    llay.init(1024 * 1024 * 32, {
        width = capture_state.width,
        height = capture_state.height
    })

    -- Set up font
    local font = backend.set_font(font_path, 32)
    local base_size = font and 32 or 20

    llay.set_measure_text_function(function(text, config)
        local size = config and config.fontSize or base_size
        if font and font.texture.id > 0 then
            local m = raylib.MeasureTextEx(font, text, size, 0)
            return { width = m.x, height = m.y }
        end
        return { width = #text * (size * 0.6), height = size }
    end)

    return M
end

-- =============================================================================
-- Render Target Management
-- =============================================================================

local function ensure_rt()
    if not rt or rt.texture.width ~= capture_state.width or rt.texture.height ~= capture_state.height then
        if rt then
            raylib.UnloadRenderTexture(rt)
        end
        rt = raylib.LoadRenderTexture(capture_state.width, capture_state.height)
    end
    return rt
end

function M.begin_frame()
    -- Initialize frame
    llay.set_pointer_state(-1000, -1000, false)
    llay.update_scroll_containers(true, 0, 0, 0)
    llay.set_dimensions(capture_state.width, capture_state.height)

    id_sys.begin_frame()
    memory.begin_frame()
    llay.begin_layout()

    return M
end

function M.end_frame()
    local cmds = llay.end_layout()

    -- Render to texture
    local rt = ensure_rt()
    raylib.BeginTextureMode(rt)
    raylib.ClearBackground({ r = 0, g = 0, b = 0, a = 0 })

    renderer.render(cmds)

    raylib.EndTextureMode()

    return cmds
end

-- =============================================================================
-- Element Finding
-- =============================================================================

function M.find_element_bounds(cmds, element_id)
    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)

        if id == element_id then
            local b = cmd.boundingBox
            return {
                x = b.x,
                y = b.y,
                width = b.width,
                height = b.height
            }
        end
    end
    return nil
end

function M.find_all_elements(cmds)
    local elements = {}
    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)

        if id and id > 0 then
            local b = cmd.boundingBox
            elements[id] = {
                x = b.x,
                y = b.y,
                width = b.width,
                height = b.height
            }
        end
    end
    return elements
end

-- =============================================================================
-- Image Capture
-- =============================================================================

function M.capture_full(filename)
    local rt = ensure_rt()
    local image = raylib.LoadImageFromTexture(rt.texture)

    local filepath = capture_state.output_dir .. "/" .. filename .. ".png"
    raylib.ExportImage(image, filepath)
    raylib.UnloadImage(image)

    return filepath
end

function M.capture_element(element_id, filename)
    local cmds = M.end_frame()
    local bounds = M.find_element_bounds(cmds, element_id)

    if not bounds then
        error("Element not found: " .. tostring(element_id))
    end

    return M.capture_bounds(bounds, filename)
end

function M.capture_bounds(bounds, filename)
    local padding = capture_state.padding
    local rt = ensure_rt()

    -- Load the full image
    local full_image = raylib.LoadImageFromTexture(rt.texture)

    -- Calculate crop rect
    local x = math.max(0, math.floor(bounds.x - padding))
    local y = math.max(0, math.floor(bounds.y - padding))
    local w = math.min(full_image.width - x, math.ceil(bounds.width + padding * 2))
    local h = math.min(full_image.height - y, math.ceil(bounds.height + padding * 2))

    if w <= 0 or h <= 0 then
        raylib.UnloadImage(full_image)
        error("Invalid crop dimensions")
    end

    -- Crop the image
    local cropped = raylib.ImageFromImage(full_image, {
        x = x,
        y = y,
        width = w,
        height = h
    })

    -- Save
    local filepath = capture_state.output_dir .. "/" .. filename .. ".png"
    raylib.ExportImage(cropped, filepath)

    -- Cleanup
    raylib.UnloadImage(full_image)
    raylib.UnloadImage(cropped)

    return filepath, bounds
end

-- =============================================================================
-- Batch Capture Helpers
-- =============================================================================

function M.capture_multiple(elements_to_capture)
    -- elements_to_capture: array of {id = element_id, filename = "name"}

    local cmds = M.end_frame()
    local results = {}

    for _, spec in ipairs(elements_to_capture) do
        local bounds = M.find_element_bounds(cmds, spec.id)
        if bounds then
            local filepath = M.capture_bounds(bounds, spec.filename)
            table.insert(results, {
                id = spec.id,
                filename = spec.filename,
                filepath = filepath,
                bounds = bounds
            })
        end
    end

    return results
end

-- =============================================================================
-- High-Level Scenario API
-- =============================================================================

function M.scenario(name, config)
    local state = config.state or {}
    local padding = config.padding or capture_state.padding
    local prefix = config.prefix or name

    return {
        name = name,
        state = state,
        padding = padding,
        prefix = prefix,

        render = config.render,

        capture = function(element_id, suffix)
            -- Start fresh
            M.begin_frame()

            -- Render the scenario
            if config.render then
                config.render(state)
            end

            -- End frame to get commands
            M.end_frame()

            -- Capture specific element or full frame
            if element_id then
                local filename = prefix .. "_" .. (suffix or tostring(element_id))
                return M.capture_element(element_id, filename)
            else
                return M.capture_full(prefix .. "_full")
            end
        end,

        capture_all = function(element_ids)
            -- element_ids: array of element IDs to capture
            M.begin_frame()

            if config.render then
                config.render(state)
            end

            local results = {}
            for _, id in ipairs(element_ids) do
                local bounds = M.find_element_bounds(M.end_frame(), id)
                if bounds then
                    local filename = prefix .. "_" .. tostring(id)
                    local filepath = M.capture_bounds(bounds, filename)
                    table.insert(results, {
                        id = id,
                        filename = filename,
                        filepath = filepath,
                        bounds = bounds
                    })
                end
                -- Re-render for next capture
                if id ~= element_ids[#element_ids] then
                    M.begin_frame()
                    if config.render then
                        config.render(state)
                    end
                end
            end

            return results
        end
    }
end

-- =============================================================================
-- Cleanup
-- =============================================================================

function M.shutdown()
    if rt then
        raylib.UnloadRenderTexture(rt)
        rt = nil
    end
end

return M
