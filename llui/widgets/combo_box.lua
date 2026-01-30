local llay = require("init")
local layout = require("llui.layout")
local theme = require("llui.design.theme")
local M_sel = require("llui.widgets.selectable")
local atoms = require("llui.widgets.atoms")
local state = require("llui.state")
local interact = require("llui.interact")

local M = {}

function M.combo_box(label, current_value, options_list, options)
    options = options or {}

    -- Generate IDs
    local id = interact.create_id_with_prefix("combo", label, options)
    local trigger_id = interact.create_id_with_prefix("combo_trigger", id._key .. "_trigger", {})
    local popup_id = interact.create_id_with_prefix("combo_popup", id._key .. "_popup", {})

    local s = theme.spacing
    local width = options.width or s.combo.width

    -- State (scoped to this combobox)
    local combo_state = state.scope("combo_" .. id._key)
    local is_open = combo_state.local_key("is_open", false)

    -- CRITICAL FIX: Process interactions FIRST, before declaring elements
    -- This ensures state changes are visible during element declaration

    local trigger_state = interact.check(trigger_id, { enabled = true })

    -- Toggle on click
    if trigger_state.clicked then
        is_open = not is_open
        combo_state.set_local("is_open", is_open)
    end

    -- Close on outside click
    if is_open and interact.pressed_outside({trigger_id, popup_id}) then
        is_open = false
        combo_state.set_local("is_open", false)
    end

    -- Close on escape
    if is_open and interact.key_pressed(interact.Key.ESCAPE) then
        is_open = false
        combo_state.set_local("is_open", false)
    end

    -- Now declare elements with the CORRECT is_open value
    layout.element({
        layout = {
            layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
            childGap = s.gap.sm,
            sizing = { width = "FIT", height = "FIT" },
            childAlignment = { y = llay.AlignY.CENTER }
        }
    }, function()
        if label and label ~= "" then
            llay.Text(label, {
                fontSize = theme.text_styles.body.size,
                color = theme.visuals.colors.fg_stroke.text.primary
            })
        end

        -- Trigger button
        local visual = is_open and "open" or "inactive"
        local style = theme.interact(visual, { enabled = true })

        layout.element({
            id = trigger_id,
            backgroundColor = style.bg_color,
            cornerRadius = style.corner_radius,
            border = { width = style.border_width, color = style.border_color },
            layout = {
                sizing = { width = width, height = s.component.md },
                layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
                padding = { s.padding.sm, 0, s.padding.sm, 0 },
                childAlignment = { y = llay.AlignY.CENTER },
                childGap = s.gap.xs
            }
        }, function()
            -- Value text
            llay.Element({ layout = { sizing = { width = "GROW", height = "FIT" } } }, function()
                llay.Text(tostring(current_value or "Select..."), {
                    fontSize = theme.text_styles.body.size,
                    color = style.text_color
                })
            end)

            -- Arrow
            llay.Custom({
                id = llay.ID_LOCAL("arrow"),
                layout = { sizing = { width = s.icon.sm, height = s.icon.sm } }
            }, function(rect, painter)
                atoms.arrow({x=rect.x+rect.width/2, y=rect.y+rect.height/2}, s.icon.xs, "down", style.text_color, painter)
            end)

            -- Popup (only if is_open is true)
            if is_open then
                layout.element({
                    id = popup_id,
                    layout = {
                        sizing = { width = width, height = "FIT" },
                        layoutDirection = llay.LayoutDirection.TOP_TO_BOTTOM,
                        padding = s.padding.xs,
                        childGap = s._1
                    },
                    floating = {
                        zIndex = 30000,
                        offset = { x = 0, y = s.component.md + s._1 }
                    }
                }, function()
                    -- Popup background
                    llay.Custom({
                        id = llay.ID_LOCAL("bg"),
                        layout = { sizing = { width = "GROW", height = "GROW" } }
                    }, function(r, p)
                        atoms.popup(r, p, {
                            bg_color = theme.visuals.colors.bg_fill.primary,
                            border_color = theme.visuals.colors.fg_stroke.border,
                            border_width = 1,
                            corner_radius = theme.visuals.corner_radius.small
                        })
                    end)

                    -- Options
                    for _, opt in ipairs(options_list) do
                        if M_sel.selectable(opt, opt == current_value) then
                            current_value = opt
                            -- Close on selection
                            combo_state.set_local("is_open", false)
                        end
                    end
                end)
            end
        end)
    end)

    return current_value, id
end

return M
