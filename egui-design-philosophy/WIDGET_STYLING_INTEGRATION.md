# Widget Styling Integration Guide

This document describes how widgets integrate with the design system, covering the styling architecture, the 5-state widget visual model, and patterns for creating custom widgets that properly integrate with the theming system.

---

## 1. How Widgets Reference the Design System

Widgets access the design system through the UI context, which provides access to Style, Spacing, and Visuals. The architecture follows a hierarchical token system where widgets consume design tokens from the global style.

### 1.1 Core Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Widget Integration                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌──────────────┐    ┌──────────────┐    ┌──────────────┐    │
│   │     Ui       │───►│    Style     │───►│   Spacing    │    │
│   │   Context    │    │  (Tokens)    │    │   (Tokens)   │    │
│   └──────────────┘    └──────────────┘    └──────────────┘    │
│         │                   │                   │                │
│         │                   │                   │                │
│         ▼                   ▼                   ▼                │
│   ┌─────────────────────────────────────────────────────┐      │
│   │                     Visuals                          │      │
│   │  ┌──────────┐  ┌──────────┐  ┌──────────────────┐  │      │
│   │  │  Colors  │  │ Widgets  │  │ Selection, etc.  │  │      │
│   │  └──────────┘  └────┬─────┘  └──────────────────┘  │      │
│   └────────────────────┼───────────────────────────────┘      │
│                        │                                       │
│   ┌────────────────────┼───────────────────────────────┐     │
│   │                    ▼                                 │     │
│   │  ┌─────────────────────────────────────────────────┐│     │
│   │  │              Widget Response                     ││     │
│   │  │      (determines state for styling)             ││     │
│   │  └─────────────────────────────────────────────────┘│     │
│   └─────────────────────────────────────────────────────┘     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 Style Structure

The Style struct is the central hub for all design tokens:

```
Style
├── text_styles: Map<TextStyle, FontId>
├── spacing: Spacing
├── interaction: Interaction
└── visuals: Visuals
    ├── widgets: Widgets (5 states)
    ├── selection: Selection
    ├── colors (hyperlink, warn, error)
    └── layout (corner_radius, shadows)
```

### 1.3 Accessing Style in Widgets

Widgets access the design system through the UI context:

```
// In any widget implementation, access the style via ui.style()
let style = ui.style();

// Access different token categories
let spacing = style.spacing;      // Spacing tokens
let visuals = style.visuals;      // Visual design tokens
let text_styles = style.text_styles; // Typography tokens
```

---

## 2. The 5-State Widget Visual Model

The design system uses a 5-state model to represent widget appearance based on interaction state. This model allows for smooth visual transitions and clear feedback to users.

### 2.1 State Definitions

| State | Description | Interaction Context |
|-------|-------------|---------------------|
| `noninteractive` | Component cannot receive input | Disabled, read-only, or passive elements |
| `inactive` | Component is visible but not focused | Secondary panels, background elements |
| `hovered` | Pointer device is over the component | Mouse cursor positioned above component |
| `active` | Component is being actively manipulated | Pressing, dragging, or holding |
| `open` | Component has expanded or revealed content | Dropdowns, accordions, menus |

### 2.2 State Transition Diagram

```
                            STATE TRANSITIONS

       noninteractive ◄──────────────────────────┐
              ▲                                 │
              │ (enable)                        │
              │                                 ▼
       inactive ◄──────────────────────────── inactive
              │                                 ▲
              │              ┌────────┐         │
              │              │        │         │
              │              │        ▼         │
              │     ┌────────┘    hovered       │
              │     │             ▲ ▲ │ │       │
              │     │             │ │ │ │       │
              │     │             │ │ │ │       │
              │     │        ┌────┘ │ │ └───┐   │
              │     │        │      │ │     │   │
              │     │        ▼      │ │     ▼   │
              │     │    active ◄───┘ │   open  │
              │     │        │        │     ▲   │
              │     │        └────┬───┘     │   │
              │     │             ▼         │   │
              │     └────► inactive         │   │
              │                  │          │   │
              └──────────────────┴──────────┘   │
                     (leave widget)             │
                                                │
              ┌─────────────────────────────────┘
              │
              ▼ (enable returns to inactive)
       noninteractive
```

### 2.3 Visual Properties per State

Each state has a WidgetVisuals struct defining its appearance:

```
WidgetVisuals
├── bg_fill: Color           // Required background (checkboxes, sliders)
├── weak_bg_fill: Color      // Optional background (buttons)
├── bg_stroke: Stroke        // Frame outline
├── corner_radius: float     // Border radius
├── fg_stroke: Stroke        // Foreground/stroke/text color
└── expansion: float         // Frame expansion on hover

Widgets
├── noninteractive: WidgetVisuals
├── inactive: WidgetVisuals
├── hovered: WidgetVisuals
├── active: WidgetVisuals
└── open: WidgetVisuals
```

### 2.4 State Visual Characteristics

| State | bg_fill | weak_bg_fill | bg_stroke | fg_stroke | Typical Use |
|-------|---------|--------------|-----------|-----------|-------------|
| Noninteractive | Gray | Transparent | Thin gray | Gray text | Disabled widgets |
| Inactive | Default fill | Default weak | Default stroke | Default text | Widget at rest |
| Hovered | Lighter fill | Slightly brighter | Thicker stroke | Highlighted text | Mouse over widget |
| Active | Darkest fill | Pressed appearance | Thickest stroke | Active text | Pressing/dragging |
| Open | Varies | Varies | Varies | Varies | Dropdown/menu open |

---

## 3. The interact() Method Pattern

The interact() pattern provides a clean API for widgets to obtain their visual style based on interaction state.

### 3.1 Style.interact() Method

```
function Style.interact(response: Response): WidgetVisuals {
    // Returns the appropriate WidgetVisuals based on interaction state
    return this.visuals.widgets.style(response);
}

function Style.interact_selectable(response: Response, selected: bool): WidgetVisuals {
    // For selectable widgets (checkboxes, radio buttons)
    let mut visuals = this.visuals.widgets.style(response);
    if selected {
        visuals.weak_bg_fill = this.visuals.selection.bg_fill;
        visuals.bg_fill = this.visuals.selection.bg_fill;
        visuals.fg_stroke = this.visuals.selection.stroke;
    }
    return visuals;
}
```

### 3.2 Widgets.style() Implementation

The core state determination logic:

```
function Widgets.style(response: Response): WidgetVisuals {
    if not response.sense.interactive() {
        return this.noninteractive;
    }
    else if response.is_pointer_button_down_on() ||
           response.has_focus() ||
           response.clicked() {
        return this.active;
    }
    else if response.hovered() || response.highlighted() {
        return this.hovered;
    }
    else {
        return this.inactive;
    }
}
```

### 3.3 Response State Determination

The Response struct maintains state information:

```
function Response.widget_state(): WidgetState {
    if not this.sense.interactive() {
        return WidgetState.NONINTERACTIVE;
    }
    else if this.is_pointer_button_down_on() ||
           this.has_focus() ||
           this.clicked() {
        return WidgetState.ACTIVE;
    }
    else if this.hovered() || this.highlighted() {
        return WidgetState.HOVERED;
    }
    else {
        return WidgetState.INACTIVE;
    }
}
```

### 3.4 Complete Widget Integration Pattern

```
function custom_widget(ui: Ui): Response {
    // Allocate space and get response
    let id = ui.next_auto_id();
    let response = ui.allocate_response(
        size: vec2(100.0, 30.0),
        sense: Sense.click()
    );

    // Get the appropriate visuals based on interaction
    let visuals = ui.style().interact(response);

    // Get spacing tokens
    let padding = ui.spacing().button_padding;

    // Paint based on visuals
    if ui.is_rect_visible(response.rect) {
        let rect = response.rect.shrink(padding.x);

        // Draw background with corner radius
        ui.painter().rect_filled(
            rect: rect,
            radius: visuals.corner_radius,
            fill: visuals.weak_bg_fill
        );

        // Draw border stroke
        ui.painter().rect_stroke(
            rect: rect,
            radius: visuals.corner_radius,
            stroke: visuals.bg_stroke
        );
    }

    return response;
}
```

---

## 4. How Widgets Consume Design Tokens

Widgets consume tokens in a hierarchical manner, from global style to state-specific visuals.

### 4.1 Spacing Token Consumption

```
// Direct spacing token access
let item_spacing = ui.spacing().item_spacing;
let interact_size = ui.spacing().interact_size;
let button_padding = ui.spacing().button_padding;
let icon_dimensions = ui.spacing().icon_width;

// Usage in layout
ui.add_space(item_spacing.y);
let rect = ui.available_rect_before_wrap();

// Minimum interactable size enforcement
let min_size = vec2(
    ui.spacing().interact_size.x,
    ui.spacing().interact_size.y
);
desired_size = desired_size.max(min_size);
```

### 4.2 Visual Token Consumption

```
// Get state-specific visuals
let visuals = ui.style().interact(response);

// Consume visual tokens for painting
let fill_color = visuals.bg_fill;
let weak_fill = visuals.weak_bg_fill;
let stroke = visuals.bg_stroke;
let corner_radius = visuals.corner_radius;
let foreground = visuals.fg_stroke;
let expansion = visuals.expansion;

// Usage in painting
ui.painter().rect_filled(
    rect: response.rect.shrink(padding),
    radius: corner_radius,
    fill: weak_fill
);
```

### 4.3 Text Style Consumption

```
// Define required text styles
let text_style = TextStyle.Button;

// Resolve to actual FontId
let font_id = text_style.resolve(ui.style());

// Use in text painting
ui.painter().text(
    position: position,
    font: font_id,
    text: "Button Text",
    color: visuals.fg_stroke.color
);

// Alternative: using RichText
ui.label(
    RichText::new("Button Text")
        .font(TextStyle.Button)
        .color(visuals.fg_stroke.color)
);
```

### 4.4 Button Style Composite Consumption

The Button widget demonstrates comprehensive token consumption:

```
function Button.widget_style(state: WidgetState, selected: bool): ButtonStyle {
    let mut visuals = this.visuals.widgets.state(state);

    // Merge selection visuals if needed
    if selected {
        visuals.weak_bg_fill = this.visuals.selection.bg_fill;
        visuals.bg_fill = this.visuals.selection.bg_fill;
        visuals.fg_stroke = this.visuals.selection.stroke;
    }

    return ButtonStyle {
        frame: Frame {
            fill: visuals.weak_bg_fill,
            stroke: visuals.bg_stroke,
            corner_radius: visuals.corner_radius,
            inner_margin: this.spacing.button_padding,
            outer_margin: (-Vec2.splat(visuals.expansion)),
        },
        text_style: TextVisuals {
            color: this.visuals.override_text_color
                   .unwrap_or_else(|| visuals.text_color()),
            font_id: this.override_font_id
                     .clone()
                     .unwrap_or_else(|| TextStyle.Button.resolve(this)),
            strikethrough: Stroke.NONE,
            underline: Stroke.NONE,
        },
    };
}
```

### 4.5 Color Resolution Pattern

Colors may have overrides or fallbacks:

```
function Visuals.text_color(): Color {
    if this.override_text_color.is_some() {
        return this.override_text_color.unwrap();
    }
    return this.fg_stroke.color;
}

function Visuals.widget_text_color(response: Response): Color {
    let visuals = this.widgets.style(response);
    return this.override_text_color
           .unwrap_or_else(|| visuals.fg_stroke.color);
}
```

---

## 5. Extensibility Patterns for Custom Widgets

Custom widgets can integrate with the design system using several established patterns.

### 5.1 Basic Pattern: Direct Style Access

```
class MyWidget {
    custom_color: Optional<Color>;

    constructor() {
        this.custom_color = None;
    }

    function fill(color: Color): MyWidget {
        this.custom_color = Some(color);
        return this;
    }

    function ui(ui: Ui): Response {
        // Get response first (required for interact)
        let id = ui.next_auto_id();
        let response = ui.allocate_response(
            size: vec2(120.0, 40.0),
            sense: Sense.click()
        );

        // Get state-aware visuals
        let visuals = ui.style().interact(response);
        let spacing = ui.spacing();

        // Apply custom override if set
        let bg_fill = this.custom_color
                       .unwrap_or(visuals.weak_bg_fill);

        // Paint
        if ui.is_rect_visible(response.rect) {
            ui.painter().rect_filled(
                rect: response.rect,
                radius: visuals.corner_radius,
                fill: bg_fill
            );
        }

        return response;
    }
}

// Usage
ui.add(MyWidget.new().fill(Color.blue()));
```

### 5.2 Frame-Based Pattern

Using the Frame struct for consistent styling:

```
function framed_button(ui: Ui, label: string): Response {
    let response = ui.button(label);
    let style = ui.style();
    let state = response.widget_state();

    let frame = style.button_style(state, response.clicked());

    if ui.is_rect_visible(response.rect) {
        frame.frame.paint(ui, response.rect);
    }

    return response;
}

// Frame structure
class Frame {
    fill: Color;
    stroke: Stroke;
    corner_radius: float;
    inner_margin: Vec2;
    outer_margin: Vec2;

    function paint(ui: Ui, rect: Rect): void {
        let inner_rect = rect.shrink(this.inner_margin);
        ui.painter().rect_filled(
            rect: inner_rect,
            radius: this.corner_radius,
            fill: this.fill
        );
    }
}
```

### 5.3 Selectable Widget Pattern

For widgets that can be selected/toggled:

```
function selectable_item(ui: Ui, selected: bool): Response {
    let response = ui.selectable_label(selected, "Option");

    // Get visuals with selection applied
    let visuals = ui.style().interact_selectable(response, selected);

    // Paint selection indicator
    if ui.is_rect_visible(response.rect) {
        if selected {
            ui.painter().rect_filled(
                rect: response.rect,
                radius: visuals.corner_radius,
                fill: visuals.bg_fill
            );
        }
    }

    return response;
}

// Checkbox variant
function custom_checkbox(ui: Ui, checked: bool, label: string): Response {
    let response = ui.add(
        Checkbox::new(checked, label)
    );

    let spacing = ui.spacing();
    let visuals = ui.style().interact(response);

    // Paint checkbox box
    let box_size = spacing.icon_width;
    let box_rect = Rect.from_center_size(
        response.rect.left_center() + vec2(box_size / 2, 0),
        vec2(box_size, box_size)
    );

    if ui.is_rect_visible(box_rect) {
        // Background
        ui.painter().rect_filled(
            rect: box_rect,
            radius: visuals.corner_radius,
            fill: checked ? visuals.bg_fill : visuals.weak_bg_fill
        );

        // Check mark
        if checked {
            ui.painter().line(
                start: box_rect.left_center(),
                end: box_rect.right_center(),
                stroke: visuals.fg_stroke
            );
        }

        // Border
        ui.painter().rect_stroke(
            rect: box_rect,
            radius: visuals.corner_radius,
            stroke: visuals.bg_stroke
        );
    }

    return response;
}
```

### 5.4 Icon Widget Pattern

For widgets with icons that need to follow theme colors:

```
function themed_icon_button(ui: Ui, icon: Image): Response {
    let response = ui.add(
        Button::new(icon.image())
    );

    let visuals = ui.style().interact(response);

    if ui.is_rect_visible(response.rect) {
        // Icon tint follows text color
        let tinted_icon = icon.tint(visuals.fg_stroke.color);
        tinted_icon.paint_at(ui, response.rect);
    }

    return response;
}

// Slider with themed fill
function themed_slider(ui: Ui, value: float): Response {
    let response = ui.add(
        Slider::new(value, 0.0, 1.0)
    );

    let spacing = ui.spacing();
    let visuals = ui.style().interact(response);

    // Track background
    let track_rect = response.rect.shrink(
        vec2(spacing.scroll.bar_margin, 0)
    );

    if ui.is_rect_visible(track_rect) {
        // Track
        ui.painter().rect_filled(
            rect: track_rect,
            radius: visuals.corner_radius,
            fill: visuals.weak_bg_fill
        );

        // Filled portion (if trailing fill enabled)
        if ui.style().visuals.slider_trailing_fill {
            let fill_width = track_rect.width() * value;
            ui.painter().rect_filled(
                rect: Rect(
                    x: track_rect.left(),
                    y: track_rect.top(),
                    width: fill_width,
                    height: track_rect.height()
                ),
                radius: visuals.corner_radius,
                fill: visuals.bg_fill
            );
        }

        // Handle
        let handle_pos = track_rect.left() + track_rect.width() * value;
        let handle_rect = Rect.from_center_size(
            vec2(handle_pos, track_rect.center().y),
            vec2(spacing.icon_width, track_rect.height() * 0.8)
        );

        ui.painter().rect_filled(
            rect: handle_rect,
            radius: visuals.corner_radius,
            fill: visuals.fg_stroke.color
        );
    }

    return response;
}
```

### 5.5 Scoped Style Modification

Apply temporary style modifications within a scope:

```
// Apply custom spacing for a section
ui.scope(() => {
    let style = ui.style_mut();

    style.spacing.button_padding = vec2(8.0, 4.0);
    style.visuals.button_frame = true;
    style.visuals.widgets.hovered.expansion = 2.0;
});

// Widgets inside scope use modified style
if ui.button("Custom Padding").clicked() {
    // ...
}

// Style reverts after scope (automatic cleanup)

// Scoped Visuals Override
ui.scope(() => {
    let visuals = ui.visuals_mut();
    visuals.override_text_color = Some(Color.from_gray(200));
    visuals.extreme_bg_color = Color.from_gray(40);

    ui.label("Custom styled label");
});
```

### 5.6 Dynamic Style Updates

Widgets can respond to style changes:

```
class DynamicWidget {
    function ui(ui: Ui): Response {
        let response = ui.add(
            Button::new("Dynamic")
        );

        // Get current style
        let style = ui.style();

        // Check for style property changes
        if this.last_interact_size != style.spacing.interact_size {
            this.on_style_changed("interact_size");
        }

        if this.last_visuals != style.visuals {
            this.on_style_changed("visuals");
        }

        this.last_interact_size = style.spacing.interact_size;
        this.last_visuals = style.visuals;

        return response;
    }

    function on_style_changed(property: string): void {
        // Handle style property change
        match property {
            "interact_size" => this.recalculate_layout(),
            "visuals" => this.request_repaint(),
            _ => {}
        }
    }
}
```

---

## 6. Language-Agnostic Pseudo-Code Examples

### 6.1 Basic Widget Styling Pattern

```
FUNCTION style_widget(ui, widget_id):
    // Step 1: Allocate space and get response
    response = ui.allocate_response(
        size: vec2(100, 30),
        sense: Sense.click()
    )

    // Step 2: Determine visual state
    IF NOT response.sense.interactive:
        visuals = style.widgets.noninteractive
    ELSE IF response.is_pointer_button_down() OR response.has_focus():
        visuals = style.widgets.active
    ELSE IF response.hovered() OR response.highlighted():
        visuals = style.widgets.hovered
    ELSE:
        visuals = style.widgets.inactive

    // Step 3: Get spacing tokens
    padding = style.spacing.button_padding
    corner_radius = visuals.corner_radius

    // Step 4: Paint based on visual tokens
    ui.painter().rect_filled(
        rect = response.rect.shrink(padding),
        radius = corner_radius,
        fill = visuals.weak_bg_fill
    )
    ui.painter().rect_stroke(
        rect = response.rect.shrink(padding),
        radius = corner_radius,
        stroke = visuals.bg_stroke
    )

    RETURN response
```

### 6.2 Spacing Token Integration

```
FUNCTION layout_button_row(ui, labels):
    spacing = ui.style().spacing

    FOR EACH label IN labels:
        // Use item_spacing between widgets
        ui.add_space(spacing.item_spacing.x)

        // Button uses button_padding internally
        button = Button.new(label)
        button.min_size.y = spacing.interact_size.y
        ui.add(button)

FUNCTION calculate_layout(ui, items):
    let current_height = 0
    let spacing = ui.style().spacing.item_spacing

    FOR EACH item IN items:
        let item_size = item.measure()

        // Position with item_spacing
        item.position = vec2(
            ui.available_rect().left,
            current_height
        )

        current_height += item_size.height + spacing
```

### 6.3 Multi-State Visual Model

```
CLASS WidgetVisuals:
    PROPERTY bg_fill           // Required background color
    PROPERTY weak_bg_fill      // Optional background color
    PROPERTY bg_stroke         // Border styling
    PROPERTY corner_radius     // Border curvature
    PROPERTY fg_stroke         // Foreground/text color
    PROPERTY expansion         // Hover expansion amount

CLASS WidgetStyles:
    PROPERTY noninteractive    // Disabled widgets
    PROPERTY inactive          // Widget at rest
    PROPERTY hovered           // Mouse over
    PROPERTY active            // Being pressed
    PROPERTY open              // Menu dropdown open

FUNCTION get_appropriate_style(response, styles):
    IF NOT response.sense.interactive:
        RETURN styles.noninteractive
    ELSE IF response.is_pointer_button_down():
        RETURN styles.active
    ELSE IF response.hovered():
        RETURN styles.hovered
    ELSE:
        RETURN styles.inactive

// State transition animation
FUNCTION animate_state_transition(
    old_state: WidgetState,
    new_state: WidgetState,
    duration: float
):
    let start_props = styles[old_state]
    let end_props = styles[new_state]

    RETURN Animation.tween(
        from: start_props,
        to: end_props,
        duration: duration,
        easing: Easing.standard
    )
```

### 6.4 Complete Custom Widget

```
CLASS CustomToggle:
    PROPERTY checked: Boolean
    PROPERTY custom_fill: Optional<Color>

    FUNCTION ui(ui, label):
        // Allocate space with click/drag sense
        response = ui.allocate_response(
            size = vec2(100, 30),
            sense = Sense.click() | Sense.drag()
        )

        // Get styling
        style = ui.style()
        visuals = style.interact(response)
        spacing = style.spacing

        // Determine fill (custom override or theme)
        fill = COALESCE(
            this.custom_fill,
            IF response.clicked() OR response.dragged()
                THEN visuals.bg_fill
                ELSE visuals.weak_bg_fill
        )

        // Get text style
        font_id = TextStyle.Body.resolve(style)
        text_color = COALESCE(
            style.visuals.override_text_color,
            visuals.text_color()
        )

        // Paint
        IF ui.is_rect_visible(response.rect):
            // Background with corner radius
            ui.painter().rect_filled(
                rect = response.rect,
                radius = visuals.corner_radius,
                fill = fill
            )

            // Border
            ui.painter().rect_stroke(
                rect = response.rect,
                radius = visuals.corner_radius,
                stroke = visuals.bg_stroke
            )

            // Text with correct color
            ui.painter().text(
                position = response.rect.center(),
                font = font_id,
                text = label,
                color = text_color
            )

        RETURN response

CLASS ToggleState:
    PROPERTY ON: WidgetVisuals
    PROPERTY OFF: WidgetVisuals
```

### 6.5 Style Inheritance Pattern

```
// Parent creates styled child UI
FUNCTION create_styled_section(ui):
    // Create modified style for section
    section_style = clone(ui.style())
    section_style.visuals.widgets.hovered.bg_fill =
        Color.from_rgb(50, 50, 50)
    section_style.spacing.button_padding =
        vec2(8, 4)

    // Create child UI with styled context
    child_ui = ui.child_ui(
        rect = ui.available_rect_before_wrap(),
        style = section_style
    )

    // Widgets in child_ui use section_style
    child_ui.add(Button.new("Section Button"))

    RETURN child_ui

// Style inheritance chain
// GlobalStyle -> Context -> Ui -> Widget
//        ↓              ↓       ↓        ↓
//   Theme values    Theme   Modified  Resolved
//                   selection   style   values
```

### 6.6 Theme-Aware Component

```
CLASS ThemeAwareComponent:
    PROPERTY supports_dark_mode: Boolean
    PROPERTY supports_light_mode: Boolean

    FUNCTION apply_theme(theme: Theme):
        match theme:
            Theme.DARK =>
                this.apply_dark_theme()
            Theme.LIGHT =>
                this.apply_light_theme()
            Theme.SYSTEM =>
                this.apply_system_theme()

    FUNCTION apply_dark_theme():
        let dark_visuals = Visuals.dark()

        this.style.visuals = dark_visuals
        this.style.spacing = Spacing.default_dark()

    FUNCTION apply_light_theme():
        let light_visuals = Visuals.light()

        this.style.visuals = light_visuals
        this.style.spacing = Spacing.default_light()

    FUNCTION on_theme_change(old_theme, new_theme):
        // Smooth transition between themes
        this.animate_theme_transition(
            from: this.style.visuals,
            to: new_theme.visuals,
            duration: 200  // milliseconds
        )
```

### 6.7 Widget Builder Pattern

```
CLASS ButtonBuilder:
    PROPERTY text: Optional<String>
    PROPERTY icon: Optional<Image>
    PROPERTY enabled: Boolean = true
    PROPERTY custom_style: Optional<ButtonStyle>

    FUNCTION new(): ButtonBuilder
        RETURN ButtonBuilder()

    FUNCTION text(text: String): ButtonBuilder
        this.text = Some(text)
        RETURN this

    FUNCTION icon(icon: Image): ButtonBuilder
        this.icon = Some(icon)
        RETURN this

    FUNCTION enabled(enabled: Boolean): ButtonBuilder
        this.enabled = enabled
        RETURN this

    FUNCTION style(style: ButtonStyle): ButtonBuilder
        this.custom_style = Some(style)
        RETURN this

    FUNCTION build(ui: Ui): Response:
        let style = ui.style()
        let spacing = style.spacing

        // Apply custom style or default
        let button_style = this.custom_style
                           .unwrap_or_else(() =>
                               ButtonStyle.default(spacing)
                           )

        // Allocate response
        let response = ui.allocate_response(
            size: this.calculate_size(spacing, button_style),
            sense: Sense.click()
        )

        // Get state-aware visuals
        let visuals = style.interact(response)

        // Render
        if ui.is_rect_visible(response.rect) {
            this.paint(response.rect, visuals, button_style)
        }

        RETURN response

    FUNCTION calculate_size(spacing, style):
        let base_size = vec2(
            min_width(spacing.interact_size.x),
            spacing.interact_size.y
        )

        // Add text/icon size
        if this.text.is_some() {
            base_size.x += this.text.measure(style.font).width
        }

        // Add padding
        base_size.x += style.padding.x * 2
        base_size.y += style.padding.y * 2

        RETURN base_size
```

---

## 7. Summary

### 7.1 Key Principles

1. **Centralized Design Tokens**: All spacing, colors, and typography managed through Style
2. **5-State Visual Model**: Noninteractive, Inactive, Hovered, Active, Open
3. **State-Aware Styling**: interact() method determines visuals from interaction state
4. **Consistent Token Consumption**: Widgets read from ui.spacing(), ui.visuals(), and resolved text styles
5. **Extensibility**: Custom widgets integrate via direct style access, Frame compositing, or scoped modifications

### 7.2 Integration Checklist

When creating a new widget:

- [ ] Allocate response first (required for state determination)
- [ ] Call ui.style().interact(response) for state-aware visuals
- [ ] Use ui.spacing() for all dimensional tokens
- [ ] Resolve text styles via TextStyle.resolve()
- [ ] Apply corner_radius from visuals
- [ ] Use ui.painter() for all rendering
- [ ] Handle noninteractive state for disabled widgets
- [ ] Support scoped style modifications
- [ ] Test with both dark and light themes

### 7.3 Anti-Patterns to Avoid

- **Hardcoding values**: Never use magic numbers for spacing, colors, or sizes
- **Direct state access**: Always use ui.style().interact() for state-aware styling
- **Ignoring noninteractive state**: Disabled widgets must be visually distinct
- **Theme-specific logic**: Avoid if-dark-then-this-else-that patterns
- **Skipping response allocation**: Always allocate response before styling

---

*Document Version: 1.0.0*
*Last Updated: January 2026*