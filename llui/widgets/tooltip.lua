local llay = require("init")
local theme = require("llui.design.theme")
local atoms = require("llui.widgets.atoms")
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

function M.tooltip(text, options)
    options = options or {}

    local target_id = to_element_id(options.for_id or options.target or kernel.get_last_item())
    if not target_id then return end

    if not kernel.has_signal(target_id, "hover") then
        return
    end

    -- Get element data to check if it has a tooltip
    local data = llay._core.get_element_data(target_id)
    if not data or not data.found then return end

    -- Use kernel for mouse position (backend-agnostic)
    local mp = kernel.pointer_pos()
    local radius = theme.visuals.corner_radius.small

    llay.Element({
        id = llay.ID("tooltip_" .. target_id),
        layout = {
            sizing = { width = "FIT", height = "FIT" },
            padding = { 6, 4, 6, 4 }
        },
        floating = {
            attachTo = llay.FloatingAttachToElement.ROOT,
            zIndex = 200,
            offset = { x = mp.x + 12, y = mp.y + 12 }
        }
    }, function()
        llay.Custom({
            id = llay.ID_LOCAL("bg"),
            layout = { sizing = { width = "GROW", height = "GROW" } }
        }, function(rect, painter)
            atoms.frame(rect, painter, {
                bg_fill = theme.visuals.colors.bg_fill.primary,
                bg_stroke = { width = 1, color = theme.visuals.colors.fg_stroke.border },
                corner_radius = radius
            }, { shadow = theme.visuals.shadows.medium })
        end)

        llay.Text(text, {
            color = theme.visuals.colors.fg_stroke.text.primary,
            fontSize = theme.text_styles.caption.size
        })
    end)
end

return M
