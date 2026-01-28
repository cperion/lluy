local llay = require("init")
local renderer = require("llui.renderer")
local backend = require("llui.backend.raylib")
local id_sys = require("llui.id")
local memory = require("llui.memory")
local raylib = _G.raylib
local ffi = require("ffi")

local M = {}

-- =============================================================================
-- State
-- =============================================================================
local render_texture = nil
local target_width = 1280
local target_height = 800
local font_path = nil
local scenarios = {}
local output_dir = "screenshots"

-- =============================================================================
-- Setup & Configuration
-- =============================================================================

function M.set_output_dir(dir)
    output_dir = dir
end

function M.set_size(width, height)
    target_width = width
    target_height = height
end

function M.init(custom_font_path)
    font_path = custom_font_path or "fonts/Inter-Variable.ttf"

    -- Initialize llay
    llay.init(1024 * 1024 * 32, {width = target_width, height = target_height})

    -- Set up text measurement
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
end

-- =============================================================================
-- Scenario Definition
-- =============================================================================

function M.define_scenario(name, config)
    scenarios[name] = {
        name = name,
        description = config.description or "",
        state = config.state or {},
        render_fn = config.render_fn,
        target_ids = config.target_ids or {}, -- IDs of elements to capture
        padding = config.padding or 4, -- Padding around the element
        filename_prefix = config.filename_prefix or name,
    }
    return scenarios[name]
end

function M.get_scenario(name)
    return scenarios[name]
end

function M.list_scenarios()
    local list = {}
    for name, _ in pairs(scenarios) do
        table.insert(list, name)
    end
    table.sort(list)
    return list
end

-- =============================================================================
-- Render Texture Management
-- =============================================================================

local function ensure_render_texture()
    if render_texture and (render_texture.texture.width ~= target_width or render_texture.texture.height ~= target_height) then
        raylib.UnloadRenderTexture(render_texture)
        render_texture = nil
    end

    if not render_texture then
        render_texture = raylib.LoadRenderTexture(target_width, target_height)
    end

    return render_texture
end

local function unload_render_texture()
    if render_texture then
        raylib.UnloadRenderTexture(render_texture)
        render_texture = nil
    end
end

-- =============================================================================
-- Core Rendering
-- =============================================================================

function M.begin_capture()
    local rt = ensure_render_texture()

    -- Set mouse to center (no interaction during capture)
    llay.set_pointer_state(-1000, -1000, false)
    llay.update_scroll_containers(true, 0, 0, 0)
    llay.set_dimensions(target_width, target_height)

    id_sys.begin_frame()
    memory.begin_frame()
    llay.begin_layout()

    return rt
end

function M.end_capture()
    local cmds = llay.end_layout()

    local rt = ensure_render_texture()

    -- Render to texture
    raylib.BeginTextureMode(rt)
    raylib.ClearBackground({ r = 0, g = 0, b = 0, a = 0 })

    -- Store scissor mode state
    local scissor_was_enabled = raylib.rlIsScissorEnabled and raylib.rlIsScissorEnabled() or false
    if scissor_was_enabled then
        raylib.EndScissorMode()
    end

    renderer.render(cmds)

    -- Restore scissor mode if it was enabled
    if scissor_was_enabled then
        -- We can't fully restore the previous scissor, but at least leave it as we found it
        raylib.EndScissorMode()
    end

    raylib.EndTextureMode()

    return cmds
end

-- =============================================================================
-- Element Extraction from Render Commands
-- =============================================================================

local function get_element_bounds(cmds, target_id)
    local bounds = nil

    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)

        if id == target_id then
            local b = cmd.boundingBox
            bounds = {
                x = b.x,
                y = b.y,
                width = b.width,
                height = b.height
            }
            -- Don't break, keep searching for the last/final bounds
        end
    end

    return bounds
end

local function get_all_element_bounds(cmds)
    local bounds_map = {}

    for i = 0, cmds.length - 1 do
        local cmd = cmds.internalArray[i]
        local id = tonumber(cmd.id)

        if id and id > 0 then
            local b = cmd.boundingBox
            bounds_map[id] = {
                x = b.x,
                y = b.y,
                width = b.width,
                height = b.height
            }
        end
    end

    return bounds_map
end

-- =============================================================================
-- Image Processing & Saving
-- =============================================================================

local function crop_image_to_bounds(image, bounds, padding)
    padding = padding or 0

    -- Calculate crop rectangle with padding
    local x = math.max(0, math.floor(bounds.x - padding))
    local y = math.max(0, math.floor(bounds.y - padding))
    local w = math.min(image.width - x, math.ceil(bounds.width + padding * 2))
    local h = math.min(image.height - y, math.ceil(bounds.height + padding * 2))

    if w <= 0 or h <= 0 then
        return nil
    end

    -- Create cropped image
    local cropped = raylib.GenImageColor(w, h, { r = 0, g = 0, b = 0, a = 0 })

    -- Copy pixels
    local src_data = ffi.cast("Color*", image.data)
    local dst_data = ffi.cast("Color*", cropped.data)

    for row = 0, h - 1 do
        for col = 0, w - 1 do
            local src_idx = (y + row) * image.width + (x + col)
            local dst_idx = row * w + col
            dst_data[dst_idx] = src_data[src_idx]
        end
    end

    return cropped
end

local function save_image(image, filename)
    -- Ensure output directory exists
    os.execute("mkdir -p " .. output_dir)

    local filepath = output_dir .. "/" .. filename .. ".png"
    raylib.ExportImage(image, filepath)
    return filepath
end

local function load_texture_pixels(rt)
    -- Load the texture from render texture
    local image = raylib.LoadImageFromTexture(rt.texture)
    return image
end

-- =============================================================================
-- Scenario Execution
-- =============================================================================

function M.capture_scenario(scenario_name)
    local scenario = scenarios[scenario_name]
    if not scenario then
        error("Unknown scenario: " .. tostring(scenario_name))
    end

    -- Run the scenario's render function
    M.begin_capture()

    -- Pass state to the render function
    if scenario.render_fn then
        scenario.render_fn(scenario.state)
    end

    local cmds = M.end_capture()
    local rt = ensure_render_texture()

    -- Get bounds for target elements
    local results = {}
    local all_bounds = get_all_element_bounds(cmds)

    if #scenario.target_ids > 0 then
        -- Capture specific elements
        for _, target_id in ipairs(scenario.target_ids) do
            local bounds = all_bounds[target_id]
            if bounds then
                local image = load_texture_pixels(rt)
                local cropped = crop_image_to_bounds(image, bounds, scenario.padding)

                if cropped then
                    local filename = scenario.filename_prefix .. "_" .. target_id
                    local filepath = save_image(cropped, filename)
                    table.insert(results, {
                        id = target_id,
                        bounds = bounds,
                        filepath = filepath,
                        filename = filename
                    })
                    raylib.UnloadImage(cropped)
                end

                raylib.UnloadImage(image)
            end
        end
    else
        -- Capture full frame
        local image = load_texture_pixels(rt)
        local filename = scenario.filename_prefix .. "_full"
        local filepath = save_image(image, filename)
        table.insert(results, {
            id = "full",
            bounds = { x = 0, y = 0, width = target_width, height = target_height },
            filepath = filepath,
            filename = filename
        })
        raylib.UnloadImage(image)
    end

    return results
end

function M.run_all(output_directory)
    if output_directory then
        M.set_output_dir(output_directory)
    end

    local all_results = {}

    for name, _ in pairs(scenarios) do
        print("Capturing scenario: " .. name)
        local results = M.capture_scenario(name)
        all_results[name] = results

        for _, result in ipairs(results) do
            print("  Saved: " .. result.filepath)
        end
    end

    return all_results
end

-- =============================================================================
-- ID Lookup Helper
-- =============================================================================

function M.get_element_id(id_variant)
    -- Convert ID variant to numeric ID for lookup
    if type(id_variant) == "string" then
        -- Assume it's a string ID that needs to be converted
        -- This is a helper - actual ID handling depends on your ID system
        return id_variant
    elseif type(id_variant) == "table" or type(id_variant) == "cdata" then
        return tonumber(id_variant.id)
    else
        return tonumber(id_variant)
    end
end

-- =============================================================================
-- Cleanup
-- =============================================================================

function M.shutdown()
    unload_render_texture()
end

-- Auto-cleanup on exit
-- Note: In LuaJIT, we can't reliably register atexit handlers,
-- but we expose shutdown() for manual cleanup

return M
