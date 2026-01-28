# Widget Implementation Guide

This document provides a comprehensive guide to egui's widget implementation, covering the state machine, drawing patterns, and pseudo-code for all widget types.

---

## 1. Core State Machine

All interactive widgets share the same state machine defined by `WidgetState` in `widget_style.rs`.

### State Enum

```pseudo-code
enum WidgetState {
    Noninteractive,  // Widget cannot receive input (disabled)
    #[default]
    Inactive,        // Widget at rest (not hovered, not active)
    Hovered,         // Mouse pointer over widget
    Active,          // Widget being interacted with (clicked, dragged, focused)
}
```

### State Determination (from Response)

```pseudo-code
function Response.widget_state(): WidgetState {
    if !this.sense.interactive() {
        return WidgetState.Noninteractive;
    } else if this.is_pointer_button_down_on() ||
              this.has_focus() ||
              this.clicked() {
        return WidgetState.Active;
    } else if this.hovered() || this.highlighted() {
        return WidgetState.Hovered;
    } else {
        return WidgetState.Inactive;
    }
}
```

### Visual Properties (WidgetVisuals)

```pseudo-code
struct WidgetVisuals {
    bg_fill: Color32,           // Required background fill (checkboxes, sliders, etc.)
    weak_bg_fill: Color32,      // Optional background fill (buttons)
    bg_stroke: Stroke,          // Frame/outline stroke
    corner_radius: CornerRadius, // Corner rounding
    fg_stroke: Stroke,          // Foreground stroke (text, icons, handle)
    expansion: f32,             // Visual expansion on hover/active
}

function WidgetVisuals.text_color(): Color32 {
    return this.fg_stroke.color;
}
```

---

## 2. Button and Clickable Widgets

### Button Structure

```pseudo-code
struct Button {
    layout: AtomLayout,              // Text + optional image layout
    fill: Option<Color32>,           // Override background color
    stroke: Option<Stroke>,          // Override border stroke
    small: bool,                     // Remove vertical padding
    frame: Option<bool>,             // Draw frame around button
    frame_when_inactive: bool,       // Draw frame when inactive
    min_size: Vec2,                  // Minimum button size
    corner_radius: Option<CornerRadius>, // Override corner radius
    selected: bool,                  // Toggle/selection state
    image_tint_follows_text_color: bool, // Image color follows text
    limit_image_size: bool,          // Limit image to font height
}
```

### Button Rendering Pipeline

```pseudo-code
function Button.ui(ui): Response {
    // === STEP 1: Calculate minimum size ===
    min_size = this.min_size;
    if !this.small {
        min_size.y = min_size.y.at_least(ui.spacing().interact_size.y);
    }

    // === STEP 2: Limit image sizes if requested ===
    if this.limit_image_size {
        for each atom in this.layout {
            if atom is Image {
                atom.max_height = font_height();
            }
        }
    }

    // === STEP 3: Get current widget state ===
    id = ui.next_auto_id();
    response: Option<Response> = ui.ctx().read_response(id);
    state = response.map(|r| r.widget_state()).unwrap_or_default();

    // === STEP 4: Get style for state ===
    button_style = ui.style().button_style(state, this.selected);

    // === STEP 5: Calculate padding ===
    has_frame_margin = this.frame
        .unwrap_or_else(|| ui.visuals().button_frame);
    mut button_padding = if has_frame_margin {
        ui.spacing().button_padding
    } else {
        Margin::ZERO
    };

    if this.small {
        button_padding.top = 0;
        button_padding.bottom = 0;
    }

    // === STEP 6: Apply overrides to frame ===
    actual_frame = button_style.frame;
    if this.fill.is_some() { actual_frame.fill = this.fill; }
    if this.corner_radius.is_some() { actual_frame.corner_radius = this.corner_radius; }
    if this.stroke.is_some() { actual_frame.stroke = this.stroke; }
    actual_frame.inner_margin = button_padding;

    // === STEP 7: Apply frame to layout ===
    if has_frame_margin &&
       (state != WidgetState.Inactive || this.frame_when_inactive) {
        layout = layout.frame(actual_frame);
    } else {
        layout = layout.frame(Frame.new().inner_margin(actual_frame.inner_margin));
    }

    // === STEP 8: Allocate space ===
    mut prepared = layout
        .min_size(min_size)
        .sense(Sense::click())
        .allocate(ui);

    // === STEP 9: Handle click (toggle) ===
    if prepared.response.clicked() {
        // Toggle handled by caller (Button just reports click)
    }

    // === STEP 10: Paint if visible ===
    if ui.is_rect_visible(prepared.response.rect) {
        if this.image_tint_follows_text_color {
            prepared.map_images(|image| image.tint(text_style.color));
        }
        prepared.fallback_text_color = text_style.color;
        prepared.paint(ui);
    }

    // === STEP 11: Record widget info ===
    prepared.response.widget_info(|| {
        WidgetInfo.labeled(WidgetType::Button, ui.is_enabled(), text)
    });

    return prepared.response;
}
```

### Visual Mapping by State

| State | bg_fill | fg_stroke | expansion | Effect |
|-------|---------|-----------|-----------|--------|
| Noninteractive | gray(27) | gray(140) | 0.0 | Grayed out |
| Inactive | gray(60) | gray(180) | 0.0 | Normal |
| Hovered | gray(70) | gray(240) | 1.0 | Slight glow |
| Active | gray(55) | WHITE | 2.0 | Pressed look |

---

## 3. Selection Widgets (Checkbox, RadioButton)

### Checkbox Structure and Rendering

```pseudo-code
struct Checkbox {
    checked: &'a mut bool,
    atoms: Atoms,
    indeterminate: bool,  // Third state
}

function Checkbox.ui(ui): Response {
    // === STEP 1: Get state ===
    id = ui.next_auto_id();
    response = ui.ctx().read_response(id);
    state = response.widget_state();

    // === STEP 2: Get checkbox style for state ===
    style = ui.style().checkbox_style(state);

    // === STEP 3: Prepare layout ===
    icon_size = ui.spacing().icon_width;
    rect_id = Id.new("egui::checkbox");
    this.atoms.push_left(Atom::custom(rect_id, icon_size));

    mut prepared = AtomLayout.new(this.atoms)
        .sense(Sense::click())
        .min_size(Vec2::splat(ui.spacing().interact_size.y))
        .frame(style.frame)
        .allocate(ui);

    // === STEP 4: Handle toggle ===
    if prepared.response.clicked() {
        *this.checked = !*this.checked;
        prepared.response.mark_changed();
    }

    // === STEP 5: Record info ===
    prepared.response.widget_info(|| {
        if this.indeterminate {
            WidgetInfo.labeled(WidgetType::Checkbox, ui.is_enabled(), text)
        } else {
            WidgetInfo.selected(WidgetType::Checkbox, ui.is_enabled(), *checked, text)
        }
    });

    // === STEP 6: Paint if visible ===
    if ui.is_rect_visible(prepared.response.rect) {
        prepared.fallback_text_color = style.text_style.color;
        paint_response = prepared.paint(ui);

        if let Some(rect) = paint_response.rect(rect_id) {
            // Calculate icon rectangles
            big_icon_rect = Rect.from_center_size(
                pos2(rect.left() + checkbox_size / 2.0, rect.center().y),
                Vec2::splat(checkbox_size)
            );
            small_icon_rect = Rect.from_center_size(
                big_icon_rect.center(),
                Vec2::splat(check_size)
            );

            // Draw outer checkbox frame (bg_fill changes by state!)
            ui.painter().add(RectShape.new(
                big_icon_rect.expand(style.checkbox_frame.inner_margin.left),
                style.checkbox_frame.corner_radius,
                style.checkbox_frame.fill,      // STATE-DEPENDENT!
                style.checkbox_frame.stroke,
                StrokeKind::Inside
            ));

            // Draw check/indeterminate mark
            if this.indeterminate {
                // Horizontal line (minus)
                ui.painter().add(Shape.hline(
                    small_icon_rect.x_range(),
                    small_icon_rect.center().y,
                    style.check_stroke
                ));
            } else if *this.checked {
                // Checkmark (V shape)
                ui.painter().add(Shape.line(vec![
                    pos2(small_icon_rect.left(), small_icon_rect.center().y),
                    pos2(small_icon_rect.center().x, small_icon_rect.bottom()),
                    pos2(small_icon_rect.right(), small_icon_rect.top())
                ], style.check_stroke));
            }
        }
    }

    return prepared.response;
}
```

### RadioButton Structure and Rendering

```pseudo-code
struct RadioButton {
    checked: bool,
    atoms: Atoms,
}

function RadioButton.ui(ui): Response {
    // === STEP 1: Similar layout to Checkbox ===
    icon_width = ui.spacing().icon_width;
    min_size = Vec2::splat(ui.spacing().interact_size.y);
    min_size.y = min_size.y.at_least(icon_width);

    rect_id = Id.new("egui::radio_button");
    this.atoms.push_left(Atom::custom(rect_id, Vec2::splat(icon_width)));

    mut prepared = AtomLayout.new(this.atoms)
        .sense(Sense::click())
        .min_size(min_size)
        .allocate(ui);

    // === STEP 2: Record info ===
    prepared.response.widget_info(|| {
        WidgetInfo.selected(WidgetType::RadioButton, ui.is_enabled(),
                           this.checked, text)
    });

    // === STEP 3: Paint ===
    if ui.is_rect_visible(prepared.response.rect) {
        // Get INTERACTION state (not selection state!)
        visuals = *ui.style().interact(&prepared.response);

        prepared.fallback_text_color = visuals.text_color();
        paint_response = prepared.paint(ui);

        if let Some(rect) = paint_response.rect(rect_id) {
            (small_icon_rect, big_icon_rect) = ui.spacing().icon_rectangles(rect);

            // Draw outer circle (bg_fill changes by hover/active!)
            ui.painter().add(CircleShape {
                center: big_icon_rect.center(),
                radius: big_icon_rect.width() / 2.0 + visuals.expansion,
                fill: visuals.bg_fill,      // STATE-DEPENDENT!
                stroke: visuals.bg_stroke,
            });

            // Draw inner dot (only when checked)
            if this.checked {
                ui.painter().add(CircleShape {
                    center: small_icon_rect.center(),
                    radius: small_icon_rect.width() / 3.0,
                    fill: visuals.fg_stroke.color,
                    stroke: Default::default(),
                });
            }
        }
    }

    return prepared.response;
}
```

---

## 4. Slider, DragValue, and ProgressBar

### Slider Structure

```pseudo-code
struct Slider {
    get_set_value: GetSetValue,       // Gets/sets f64 value
    range: RangeInclusive<f64>,       // Value range
    clamping: SliderClamping,         // How to clamp
    show_value: bool,                 // Display numeric value?
    orientation: SliderOrientation,   // Horizontal/Vertical
    handle_shape: HandleShape,        // Circle or Rect
    trailing_fill: bool,              // Fill track after handle?
    // ... many formatting options
}
```

### Slider Rendering Pipeline

```pseudo-code
function Slider.ui(ui): Response {
    // === STEP 1: Get state ===
    response = ui.allocate_response(desired_size, Sense::click_and_drag());

    // === STEP 2: Handle interaction (update value) ===
    if let Some(pointer_pos) = response.interact_pointer_pos() {
        pos_1d = extract_1d(pointer_pos, this.orientation);

        if this.smart_aim {
            aim_radius = ui.input().aim_radius();
            new_value = smart_aim_best(
                value_from_position(pos_1d - aim_radius),
                value_from_position(pos_1d + aim_radius)
            );
        } else {
            new_value = value_from_position(pos_1d);
        }

        set_value(clamp(new_value, this.range));
    }

    // === STEP 3: Get current value and visuals ===
    value = get_value();
    visuals = ui.style().interact(&response);
    widget_visuals = ui.visuals().widgets;
    spacing = ui.style().spacing;

    // === STEP 4: Draw rail/track ===
    rail_radius = (spacing.slider_rail_height / 2.0).at_least(0.0);
    rail_rect = calculate_rail_rect(response.rect, rail_radius, this.orientation);
    corner_radius = widget_visuals.inactive.corner_radius;

    // Rail background (always inactive color)
    ui.painter().rect_filled(
        rail_rect,
        corner_radius,
        widget_visuals.inactive.bg_fill  // Dark background
    );

    // === STEP 5: Calculate handle position from value ===
    position_1d = this.position_from_value(value, position_range);
    center = calculate_marker_center(position_1d, rail_rect, this.orientation);

    // === STEP 6: Draw trailing fill (optional) ===
    if trailing_fill_enabled {
        trailing_rect = rail_rect.clone();
        if this.orientation == Horizontal {
            trailing_rect.max.x = center.x + corner_radius.nw;
        } else {
            trailing_rect.min.y = center.y - corner_radius.se;
        }

        // Uses selection color!
        ui.painter().rect_filled(
            trailing_rect,
            corner_radius,
            ui.visuals().selection.bg_fill
        );
    }

    // === STEP 7: Draw handle ===
    handle_radius = this.handle_radius(response.rect);

    match this.handle_shape {
        HandleShape.Circle => {
            ui.painter().add(CircleShape {
                center: center,
                radius: handle_radius + visuals.expansion,  // Expands on hover/active
                fill: visuals.bg_fill,       // Handle background
                stroke: visuals.fg_stroke    // Handle outline
            });
        }
        HandleShape.Rect { aspect_ratio } => {
            if this.orientation == Horizontal {
                size = Vec2(handle_radius * aspect_ratio, handle_radius);
            } else {
                size = Vec2(handle_radius, handle_radius * aspect_ratio);
            }
            size = size + Vec2::splat(visuals.expansion);
            rect = Rect.from_center_size(center, 2.0 * size);

            ui.painter().rect(
                rect,
                visuals.corner_radius,
                visuals.bg_fill,
                visuals.fg_stroke,
                StrokeKind::Inside
            );
        }
    }

    return response;
}
```

### Value-to-Visual Mapping

```pseudo-code
// Normalize value to 0.0..1.0
function normalized_from_value(value, range, spec): f64 {
    (min, max) = (range.start, range.end);

    if min == max { return 0.5; }
    if min > max {
        // Reverse range
        return 1.0 - normalized_from_value(value, max..=min, spec);
    }
    if value <= min { return 0.0; }
    if value >= max { return 1.0; }

    if spec.logarithmic {
        // Logarithmic mapping for large ranges
        // ...
    } else {
        // Linear mapping
        return remap_clamp(value, min..=max, 0.0..=1.0);
    }
}

// Position on rail from normalized value
function position_from_value(value, position_range): f32 {
    normalized = normalized_from_value(value);
    return lerp(position_range, normalized as f32);
}
```

### ProgressBar Rendering

```pseudo-code
struct ProgressBar {
    progress: f32,              // 0.0 to 1.0
    desired_width: Option<f32>,
    desired_height: Option<f32>,
    text: Option<ProgressBarText>,
    fill: Option<Color32>,
    animate: bool,
    corner_radius: Option<CornerRadius>,
}

function ProgressBar.ui(ui): Response {
    // === STEP 1: Allocate space ===
    desired_width = this.desired_width
        .unwrap_or_else(ui.available_size_before_wrap().x.at_least(96.0));
    height = this.desired_height
        .unwrap_or_else(ui.spacing().interact_size.y);

    (outer_rect, response) = ui.allocate_exact_size(
        Vec2::new(desired_width, height),
        Sense::hover()
    );

    // === STEP 2: Draw background ===
    half_height = outer_rect.height() / 2.0;
    corner_radius = this.corner_radius
        .unwrap_or_else(half_height.into());

    ui.painter().rect_filled(
        outer_rect,
        corner_radius,
        ui.visuals().extreme_bg_color  // Dark background
    );

    // === STEP 3: Calculate filled rectangle ===
    min_width = 2.0 * max(corner_radius.sw, corner_radius.nw).at_most(half_height);
    filled_width = (outer_rect.width() * this.progress).at_least(min_width);
    inner_rect = Rect.from_min_size(
        outer_rect.min,
        Vec2::new(filled_width, outer_rect.height())
    );

    // === STEP 4: Calculate color (with optional animation) ===
    if this.animate {
        color_factor = lerp(0.7..=1.0, ui.input().time.cos().abs());
        ui.request_repaint();  // Continuous animation
    } else {
        color_factor = 1.0;
    }

    fill_color = this.fill
        .unwrap_or_else(ui.visuals().selection.bg_fill);

    ui.painter().rect_filled(
        inner_rect,
        corner_radius,
        Color32.from(Rgba.from(fill_color) * color_factor as f32)
    );

    // === STEP 5: Draw text (optional) ===
    if this.text.is_some() {
        text_content = match this.text {
            Custom(t) => t,
            Percentage => format("{}%", (this.progress * 100) as usize)
        };

        galley = text_content.into_galley(ui,
            TextWrapMode::Extend,
            f32.INFINITY,
            TextStyle::Button
        );

        text_pos = outer_rect.left_center() -
                   Vec2::new(0.0, galley.size().y / 2.0) +
                   Vec2::new(ui.spacing().item_spacing.x, 0.0);

        ui.painter().with_clip_rect(outer_rect)
            .galley(text_pos, galley, text_color);
    }

    return response;
}
```

---

## 5. Text Input (TextEdit)

### TextEdit Structure

```pseudo-code
struct TextEdit {
    text: &'t mut dyn TextBuffer,
    desired_height_rows: usize,
    multiline: bool,
    frame: bool,
    interactive: bool,
    event_filter: EventFilter,
    clip_text: bool,
    return_key: Option<KeyboardShortcut>,
    // ... more options
}

// Two constructors:
function TextEdit.singleline(text): TextEdit {
    return TextEdit {
        desired_height_rows: 1,
        multiline: false,
        clip_text: true,
        ..TextEdit::multiline(text)
    };
}

function TextEdit.multiline(text): TextEdit {
    return TextEdit {
        desired_height_rows: 4,
        multiline: true,
        clip_text: false,
        ..default()
    };
}
```

### TextEdit State Machine

```pseudo-code
enum CursorState {
    NoFocus,           // Not focused, no cursor
    Focus,             // Focused, show blinking cursor
    SelectionActive,   // Text selected
}

struct TextCursorState {
    ccursor_range: Option<CCursorRange>,  // primary + secondary cursor
    undoer: Arc<Mutex<Undoer>>,
    last_interaction_time: f64,            // For blinking
}

struct CCursorRange {
    primary: CCursor,       // Current position
    secondary: CCursor,     // Selection anchor
    h_pos: Option<f32>,     // Saved horizontal position
}
```

### TextEdit Rendering Pipeline

```pseudo-code
function TextEdit.ui(ui): Response {
    // === STEP 1: Determine focus state ===
    is_kb_editing = ui.is_enabled() &&
                    ui.memory().interested_in_focus(id) &&
                    ui.memory().has_focus(id);

    // === STEP 2: Create default layouter ===
    layouter = |ui, text, wrap_width| {
        if this.multiline {
            job = LayoutJob.simple(
                text,
                font_id.clone(),
                text_color,
                wrap_width  // wraps at wrap_width
            );
        } else {
            job = LayoutJob.simple_singleline(
                text,
                font_id.clone(),
                text_color  // no wrap, single line
            );
        }
        ui.fonts().layout_job(job)
    };

    // === STEP 3: Layout text ===
    galley = layouter(ui, this.text.as_str(), wrap_width);

    // === STEP 4: Allocate space ===
    desired_inner_size = Vec2::new(
        galley.size().x.max(wrap_width),
        galley.size().y.max(desired_height_rows * row_height)
    );

    // === STEP 5: Handle scroll (multiline only) ===
    extra_size = galley.size() - rect.size();
    if extra_size.x > 0 || extra_size.y > 0 {
        // Allocate space for scroll bars
        ui.allocate_extra_space_for_scroll(extra_size);
    }

    // === STEP 6: Paint frame and cursor ===
    paint_frame_and_cursor(has_focus, response, this.text.is_mutable());

    // === STEP 7: Paint selection (if any) ===
    if cursor_range.is_non_empty() {
        paint_text_selection(galley, visuals, cursor_range);
    }

    // === STEP 8: Paint text galley ===
    ui.painter().galley(galley_pos, galley, text_color);

    // === STEP 9: Paint cursor (if focused) ===
    if has_focus {
        paint_blinking_cursor();
    }

    // === STEP 10: Scroll to cursor if out of view ===
    if response.changed() || selection_changed {
        scroll_to_cursor();
    }

    return response;
}

function paint_frame_and_cursor(has_focus, response, is_mutable): void {
    visuals = ui.style().interact(&response);
    frame_rect = response.rect.expand(visuals.expansion);

    if is_mutable {
        if has_focus {
            // FOCUSED: colored selection stroke
            ui.painter().add(RectShape.new(
                frame_rect,
                corner_radius,
                background_color,
                stroke: ui.visuals().selection.stroke,  // Colored!
                StrokeKind::Inside
            ));
        } else {
            // NOT FOCUSED: normal outline
            ui.painter().add(RectShape.new(
                frame_rect,
                corner_radius,
                background_color,
                stroke: visuals.bg_stroke,  // Gray
                StrokeKind::Inside
            ));
        }
    } else {
        // READ-ONLY: standard styling
        ui.painter().add(RectShape.stroke(
            frame_rect,
            corner_radius,
            visuals.bg_stroke,
            StrokeKind::Inside
        ));
    }

    if has_focus {
        draw_cursor();
    }
}

function paint_blinking_cursor(): void {
    time_since_interaction = now - last_interaction_time;

    if blink_settings.blink {
        on_duration = blink_settings.on_duration;
        off_duration = blink_settings.off_duration;
        total_duration = on_duration + off_duration;

        time_in_cycle = time_since_interaction % total_duration;

        if time_in_cycle < on_duration {
            // ON phase - show cursor
            paint_cursor_end();
            // Request repaint to turn off
            ui.request_repaint_after_secs(on_duration - time_in_cycle);
        } else {
            // OFF phase - hide cursor
            ui.request_repaint_after_secs(total_duration - time_in_cycle);
        }
    } else {
        // No blinking - always show
        paint_cursor_end();
    }
}

function paint_cursor_end(): void {
    top = cursor_rect.center_top();
    bottom = cursor_rect.center_bottom();
    ui.painter().line_segment([top, bottom], Stroke.new(1.0, cursor_color));
}

function paint_text_selection(galley, visuals, cursor_range): void {
    if cursor_range.is_empty() { return; }

    background_color = visuals.selection.bg_fill;
    text_color = visuals.selection.stroke.color;

    [min, max] = cursor_range.sorted_cursors();
    min_row = galley.layout_from_cursor(min);
    max_row = galley.layout_from_cursor(max);

    for row_index in min_row.row ..= max_row.row {
        row = galley.rows[row_index];

        if row_index == min_row.row {
            left = row.x_offset(min_row.column);
        } else {
            left = 0.0;
        }

        if row_index == max_row.row {
            right = row.x_offset(max_row.column);
        } else {
            right = row.size.x;
        }

        // Add selection rectangle to row mesh
        rect = Rect.from_min_max(
            pos2(left, 0.0),
            pos2(right, row.size.y)
        );
        mesh.add_colored_rect(rect, background_color);

        // Change text color within selection
        for glyph in row.glyphs[min_column..max_column] {
            glyph.color = text_color;
        }
    }
}
```

---

## 6. Container Widgets

### Window Rendering Pipeline

```pseudo-code
struct Window {
    title: WidgetText,
    open: Option<&'open mut bool>,
    area: Area,
    frame: Option<Frame>,
    resize: Resize,
    scroll: ScrollArea,
    collapsible: bool,
    with_title_bar: bool,
}

function Window.show(ctx, add_contents): Option<InnerResponse<R>> {
    // === STEP 1: Setup frame ===
    style = ctx.global_style();
    mut window_frame = frame.unwrap_or_else(|| Frame::window(&style));

    // === STEP 2: Check open state ===
    is_open = !is_explicitly_closed || ctx.memory(|mem| everything_is_visible);
    opacity = ctx.animate_bool_with_easing(area_id.with("fade-out"), is_open);
    if opacity <= 0.0 { return None; }

    // === STEP 3: Begin area (creates layer) ===
    area_id = area.id;
    area_layer_id = area.layer();  // Order::Middle for normal windows
    mut area = area.begin(ctx);

    // === STEP 4: Calculate title bar ===
    if with_title_bar {
        title_bar_height = font_height + window_frame.inner_margin.sum().y;
    } else {
        title_bar_height = 0.0;
    }

    // === STEP 5: Handle resize interaction ===
    resize_interaction = do_resize_interaction(ctx, possible, area_id,
                                               area_layer_id, last_rect, window_frame);

    // === STEP 6: Begin frame painting ===
    mut frame = window_frame.begin(&mut area_content_ui);
    where_to_put_header = ui.painter().add(Shape::Noop);

    // === STEP 7: Draw title bar ===
    if with_title_bar {
        TitleBar::new(&frame.content_ui, title, show_close_button,
                      collapsible, window_frame, title_bar_height);
    }

    // === STEP 8: Draw content (with optional scroll) ===
    content_inner = collapsing.show_body_unindented(&frame.content_ui, |ui| {
        resize.show(ui, |ui| {
            if scroll.is_any_scroll_enabled() {
                scroll.show(ui, add_contents).inner;
            } else {
                add_contents(ui);
            }
        });
    });

    // === STEP 9: End frame ===
    outer_rect = frame.end(&mut area_content_ui).rect;

    // === STEP 10: Paint resize corner ===
    paint_resize_corner(&area_content_ui, outer_rect, window_frame, resize_interaction);

    // === STEP 11: Paint title bar background (highlight if topmost) ===
    if on_top && ui.visuals().window_highlight_topmost {
        ui.painter().set(where_to_put_header,
            RectShape.filled(
                title_bar.inner_rect,
                corner_radius - stroke_width.round(),
                header_color
            )
        );
    }

    area.end(ctx, area_content_ui);
}
```

### Frame Structure and Rendering

```pseudo-code
struct Frame {
    inner_margin: Margin,
    fill: Color32,
    stroke: Stroke,
    corner_radius: CornerRadius,
    outer_margin: Margin,
    shadow: Shadow,
}

// Pre-defined frames:
Frame::window(style)          // Window with shadow, title bar area
Frame::side_top_panel(style)  // Side/top panels (minimal)
Frame::central_panel(style)   // Central area (no margin)
Frame::menu(style)            // Dropdown menus (shadow + margin)
Frame::popup(style)           // Popups (same as menu)
Frame::group(style)           // Grouped content (border + margin)

function Frame.begin(ui): Prepared {
    where_to_put_background = ui.painter().add(Shape::Noop);
    outer_rect_bounds = ui.available_rect_before_wrap();

    max_content_rect = outer_rect_bounds - this.total_margin();
    content_ui = ui.new_child(
        UiBuilder.new()
            .max_rect(max_content_rect)
    );

    Prepared {
        frame: this,
        where_to_put_background,
        content_ui,
    };
}

function Frame.paint(content_rect): Shape {
    widget_rect = this.widget_rect(content_rect);

    let frame_shape = Shape::Rect(RectShape.new(
        widget_rect,
        corner_radius,
        fill,
        stroke,
        StrokeKind::Inside,
    ));

    if shadow != Default.default() {
        shadow_shape = shadow.as_shape(widget_rect, corner_radius);
        return Shape::Vec(vec![shadow_shape, frame_shape]);
    } else {
        return frame_shape;
    }
}
```

### ScrollArea Rendering

```pseudo-code
struct ScrollArea {
    direction_enabled: Vec2b,      // [horizontal, vertical]
    auto_shrink: Vec2b,
    max_size: Vec2,
    scroll_bar_visibility: ScrollBarVisibility,
}

function ScrollArea.show(ui, add_contents): ScrollAreaOutput {
    // === STEP 1: Create scroll area ===
    id = ui.make_persistent_id(id_salt);
    state = State.load(ctx, id).unwrap_or_default();

    // === STEP 2: Calculate scroll bar visibility ===
    show_bars = match scroll_bar_visibility {
        AlwaysHidden => FALSE,
        VisibleWhenNeeded => state.show_scroll,
        AlwaysVisible => direction_enabled,
    };

    show_bars_factor = Vec2::new(
        ctx.animate_bool_responsive(id.with("h"), show_bars[0]),
        ctx.animate_bool_responsive(id.with("v"), show_bars[1]),
    );

    // === STEP 3: Calculate layout ===
    available_outer = ui.available_rect_before_wrap();
    outer_size = available_outer.size().at_most(max_size);
    inner_size = outer_size - (show_bars_factor.yx() * scroll_bar_width);
    inner_rect = Rect::from_min_size(available_outer.min, inner_size);

    content_max_rect = Rect::from_min_size(
        inner_rect.min - state.offset,
        inner_size
    );

    content_ui = ui.new_child(
        UiBuilder.new()
            .max_rect(content_max_rect)
    );

    content_ui.set_clip_rect(inner_rect + state.offset);

    // === STEP 4: Show content with margin ===
    Frame::NONE
        .inner_margin(margin)
        .show(&mut content_ui, |ui| {
            add_contents(ui, viewport)
        });

    // === STEP 5: Calculate content size ===
    content_size = content_ui.min_size();

    // === STEP 6: Paint scroll bars ===
    for d in 0..2 {  // 0 = horizontal, 1 = vertical
        if show_bars_factor[d] > 0.0 {
            // Calculate scroll bar position and handle
            bar_rect = calculate_scroll_bar_rect(d, state, content_size, inner_rect);
            handle_rect = calculate_handle_rect(d, state.offset);

            // Draw bar background
            ui.painter().add(RectShape.filled(
                bar_rect,
                corner_radius,
                visuals.bg_fill
            ));

            // Draw handle
            ui.painter().add(RectShape.filled(
                handle_rect,
                handle_corner_radius,
                visuals.bg_fill
            ));
        }
    }

    (content_size, state)
}
```

### Layering System

```pseudo-code
enum Order {
    Background = 0,  // Panels, background elements
    Middle = 1,      // Normal windows
    Foreground = 2,  // Menus, popups, dialogs
    Tooltip = 3,     // Tooltips (always on top)
}

struct LayerId {
    order: Order,
    id: Id,  // Unique identifier within layer
}

// Example layer assignments:
Window              -> Order::Middle
Panel               -> Order::Background
ComboBox popup      -> Order::Foreground
Menu                -> Order::Foreground
Tooltip             -> Order::Tooltip
```

---

## 7. Display Widgets

### Label Rendering

```pseudo-code
struct Label {
    text: WidgetText,
    wrap_mode: Option<TextWrapMode>,
    sense: Option<Sense>,
    selectable: Option<bool>,
}

function Label.ui(ui): Response {
    // === STEP 1: Determine interactivity ===
    interactive = sense.is_some() && sense != Sense::hover();
    selectable = selectable || ui.style().interaction.selectable_labels;

    sense = if selectable {
        if ui.input().has_touch_screen() {
            Sense::click();
        } else {
            Sense::click_and_drag() - Sense::FOCUSABLE;
        }
    } else {
        Sense::hover();
    };

    // === STEP 2: Layout text ===
    (galley_pos, galley, response) = layout_in_ui(ui);

    // === STEP 3: Record info ===
    response.widget_info(|| {
        WidgetInfo.labeled(WidgetType::Label, enabled, galley.text)
    });

    // === STEP 4: Paint if visible ===
    if ui.is_rect_visible(response.rect) {
        // Determine color
        if interactive {
            color = ui.style().interact(&response).text_color();
        } else {
            color = ui.style().visuals.text_color();
        }

        // Underline on focus/highlight
        if response.has_focus() || response.highlighted() {
            underline = Stroke.new(1.0, color);
        } else {
            underline = Stroke::NONE;
        }

        // Draw text
        if selectable {
            LabelSelectionState.label_text_selection(
                ui, &response, galley_pos, galley, color, underline
            );
        } else {
            ui.painter().add(TextShape.new(galley_pos, galley, color)
                .with_underline(underline));
        }
    }

    return response;
}
```

### Image Rendering

```pseudo-code
struct Image {
    source: ImageSource,
    texture_options: TextureOptions,
    image_options: ImageOptions,
    size: ImageSize,
}

function Image.ui(ui): Response {
    // === STEP 1: Load texture ===
    tlr = load_for_size(ui.ctx(), ui.available_size());
    image_source_size = tlr.ok()?.size();

    // === STEP 2: Calculate size ===
    ui_size = calc_size(ui.available_size(), image_source_size);

    // === STEP 3: Allocate space ===
    (rect, response) = ui.allocate_exact_size(ui_size, sense);
    response.widget_info(|| WidgetInfo.new(WidgetType::Image, alt_text));

    // === STEP 4: Paint if visible ===
    if ui.is_rect_visible(rect) {
        paint_texture_load_result(ui, tlr, rect, show_loading_spinner,
                                  image_options, alt_text);
    }

    return texture_load_result_response(source, tlr, response);
}

function paint_texture_load_result(ui, tlr, rect, show_spinner, options, alt): void {
    match tlr {
        Ok(Ready { texture }) => {
            // Draw textured rectangle
            ui.painter().add(RectShape.filled(rect, options.corner_radius, options.tint)
                .with_texture(texture.id, options.uv));
        }
        Ok(Pending) => {
            // Draw loading spinner
            if show_spinner || ui.visuals().image_loading_spinners {
                Spinner.new().paint_at(ui, rect);
            }
        }
        Err => {
            // Draw error indicator
            job = LayoutJob {
                wrap: truncate_at_width(rect.width()),
                halign: Align::Center,
            };
            job.append("⚠", 0.0, TextFormat.simple(font_id, error_fg_color));
            if alt {
                job.append(alt, item_spacing.x, TextFormat.simple(font_id, text_color));
            }
            galley = painter.layout_job(job);
            painter.galley(rect.center() - galley.size() * 0.5, galley, text_color);
        }
    }
}
```

### Color Picker Rendering

```pseudo-code
function show_color(ui, color, desired_size): Response {
    (rect, response) = ui.allocate_at_least(desired_size, Sense::hover());
    if ui.is_rect_visible(rect) {
        show_color_at(ui.painter(), color, rect);
    }
    return response;
}

function show_color_at(painter, color, rect): void {
    if color.is_opaque() {
        painter.rect_filled(rect, 0.0, color);
    } else {
        // Draw checkerboard for transparency
        background_checkers(painter, rect);
        if color != TRANSPARENT {
            left = Rect.from_min_max(rect.left_top(), rect.center_bottom());
            right = Rect.from_min_max(rect.center_top(), rect.right_bottom());
            painter.rect_filled(left, 0.0, color);
            painter.rect_filled(right, 0.0, color.to_opaque());
        }
    }
}

function color_slider_1d(ui, value, color_at): Response {
    desired_size = vec2(ui.spacing().slider_width, ui.spacing().interact_size.y);
    (rect, response) = ui.allocate_at_least(desired_size, Sense::click_and_drag());

    if let Some(mpos) = response.interact_pointer_pos() {
        *value = remap_clamp(mpos.x, rect.left()..rect.right(), 0.0..=1.0);
    }

    if ui.is_rect_visible(rect) {
        visuals = ui.style().interact(&response);

        // Draw gradient mesh
        mesh = Mesh.default();
        for i in 0..=N {
            t = i / N;
            color = color_at(t);
            x = lerp(rect.left()..rect.right(), t);
            mesh.colored_vertex(pos2(x, rect.top()), color);
            mesh.colored_vertex(pos2(x, rect.bottom()), color);
            if i < N {
                mesh.add_triangle(2*i, 2*i+1, 2*i+2);
                mesh.add_triangle(2*i+1, 2*i+2, 2*i+3);
            }
        }
        painter.add(Shape.mesh(mesh));

        // Outline
        painter.rect_stroke(rect, 0.0, visuals.bg_stroke, StrokeKind::Inside);

        // Draw slider handle
        x = lerp(rect.left()..rect.right(), *value);
        picked = color_at(*value);
        painter.add(Shape.convex_polygon(
            [pos2(x, rect.center().y),
             pos2(x + r, rect.bottom()),
             pos2(x - r, rect.bottom())],
            picked,
            Stroke.new(visuals.fg_stroke.width, contrast_color(picked))
        ));
    }

    return response;
}
```

---

## 8. Summary: Generic Widget Pattern

All widgets follow this general pattern:

```pseudo-code
function GenericWidget.ui(ui): Response {
    // 1. Calculate desired size
    size = calculate_desired_size(ui);

    // 2. Allocate space and get response
    (rect, response) = ui.allocate_exact_size(size, sense);

    // 3. Get current widget state
    state = response.widget_state();

    // 4. Get style for state
    visuals = get_style_for_state(state);

    // 5. Handle interaction (update value, handle click, etc.)
    if response.clicked() {
        // Handle click
    }
    if let Some(pos) = response.interact_pointer_pos() {
        // Handle drag or position update
    }

    // 6. Paint if visible
    if ui.is_rect_visible(rect) {
        painter = ui.painter();

        // Draw background
        painter.rect_filled(rect, corner_radius, visuals.bg_fill);

        // Draw content
        draw_content(painter, rect, visuals, ...);

        // Draw stroke/border
        painter.rect_stroke(rect, corner_radius, visuals.bg_stroke,
                           StrokeKind::Inside);

        // Draw any additional elements (handles, icons, etc.)
        draw_extras(painter, rect, visuals, ...);
    }

    // 7. Return response
    return response;
}
```

### Painter Methods Used by Widgets

| Method | Purpose |
|--------|---------|
| `painter.rect_filled(rect, radius, color)` | Filled rectangles |
| `painter.rect_stroke(rect, radius, stroke, kind)` | Rectangle outlines |
| `painter.circle_filled(center, radius, color)` | Filled circles |
| `painter.circle_stroke(center, radius, stroke)` | Circle outlines |
| `painter.line_segment([p1, p2], stroke)` | Line segments |
| `painter.hline(x_range, y, stroke)` | Horizontal lines |
| `painter.vline(x, y_range, stroke)` | Vertical lines |
| `painter.galley(pos, galley, color)` | Text rendering |
| `painter.add(Shape.mesh(mesh))` | Custom colored meshes |
| `painter.add(Shape.convex_polygon(...))` | Arbitrary polygons |

---

*Document Version: 1.0.0*
*Last Updated: January 2026*