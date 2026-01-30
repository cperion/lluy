-- Layout Integration Layer
-- Bridges llui widgets with llay layout engine
-- Handles all ID conversions internally

local llay = require("init")
local M = {}

-- Internal ID handle type marker
local ID_HANDLE_TYPE = "llui_id"

-- Begin layout frame (called by llui.init)
function M.begin_frame()
    -- Reset any per-frame layout state
end

-- Check if value is a valid ID handle
local function is_id_handle(v)
    return type(v) == "table" and v._type == ID_HANDLE_TYPE
end

-- Convert ID handle to llay ID object (internal use)
function M._to_llay(id_handle)
    if not is_id_handle(id_handle) then
        error("Expected ID handle, got " .. type(id_handle))
    end
    return id_handle._llay_id
end

-- Convert ID handle to string key (for state/lookup)
function M._to_key(id_handle)
    if not is_id_handle(id_handle) then
        error("Expected ID handle, got " .. type(id_handle))
    end
    return id_handle._key
end

-- Create ID handle (called by interact.create_id, not widgets directly)
function M._create_handle(key, llay_id)
    return {
        _type = ID_HANDLE_TYPE,
        _key = key,
        _llay_id = llay_id
    }
end

-- Shallow table copy helper
local function shallow_copy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        if type(v) == "table" then
            copy[k] = shallow_copy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

-- Create layout element (converts ID handle to llay ID internally)
function M.element(options, children_fn)
    options = shallow_copy(options)
    
    -- Convert ID handle to llay ID if present
    if options.id and is_id_handle(options.id) then
        options.id = options.id._llay_id
    end
    
    llay.Element(options, children_fn)
end

-- Create text element
function M.text(text, options)
    llay.Text(text, options)
end

-- Create custom render element
function M.custom(options, render_fn)
    options = shallow_copy(options)
    
    -- Convert ID handle to llay ID if present
    if options.id and is_id_handle(options.id) then
        options.id = options.id._llay_id
    end
    
    llay.Custom(options, render_fn)
end

-- Get rectangle for an element
function M.get_rect(id_handle)
    if not is_id_handle(id_handle) then
        error("Expected ID handle")
    end
    return llay.get_rect(id_handle._llay_id)
end

-- End layout frame and return commands
function M.end_frame()
    return llay.end_layout()
end

-- Export llay constants for convenience
M.LayoutDirection = llay.LayoutDirection
M.AlignX = llay.AlignX
M.AlignY = llay.AlignY
M.TextAlignment = llay.TextAlignment

return M
