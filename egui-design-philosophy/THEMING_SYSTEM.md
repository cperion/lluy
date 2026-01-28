# Theming System

egui provides a comprehensive theming system that supports dark mode, light mode, and system preference following. This documentation covers the theme architecture, visual presets, runtime switching, scoped overrides, and design token relationships.

---

## 1. Theme Concepts

### Theme Types

The theming system recognizes three core theme types:

| Theme Type | Description | Use Case |
|------------|-------------|----------|
| `Theme::Dark` | Light text on dark backgrounds | Low-light environments, reduced eye strain |
| `Theme::Light` | Dark text on light backgrounds | Bright environments, traditional document viewing |
| `ThemePreference::System` | Follows the operating system preference | Automatic adaptation to user settings |

### Theme Preference Enum

```rust
pub enum ThemePreference {
    /// Force dark mode
    Dark,

    /// Force light mode
    Light,

    /// Follow the system's theme preference (default)
    System,
}
```

The `ThemePreference` enum allows users to explicitly choose a theme or delegate the decision to the operating system. When set to `System`, egui automatically detects the platform's theme setting and adjusts accordingly.

### System Theme Detection

egui receives system theme information through platform-specific integrations:

- **macOS**: Detected via `NSAppearance`
- **Windows**: Uses `RegGetValue` to read the registry
- **Linux/Wayland**: Uses `xdg-desktop-portal` or GTK settings
- **Web**: Uses `window.matchMedia("(prefers-color-scheme: dark)")`

When the system theme is unknown (e.g., during early startup), the `fallback_theme` is used. By default, this is `Theme::Dark`.

---

## 2. Visual Presets (Factory Methods)

egui provides factory methods that return complete, production-ready visual configurations. These presets establish sensible defaults for all design tokens.

### Dark Mode Preset

```rust
pub fn dark() -> Visuals {
    Visuals {
        dark_mode: true,
        text_options: TextOptions { /* ... */ },
        override_text_color: None,
        weak_text_alpha: 0.6,
        widgets: Widgets::dark(),
        selection: Selection::dark(),
        hyperlink_color: Color32::from_rgb(90, 170, 255),
        faint_bg_color: Color32::from_additive_luminance(5),
        extreme_bg_color: Color32::from_gray(10),
        code_bg_color: Color32::from_gray(64),
        warn_fg_color: Color32::from_rgb(255, 143, 0),
        error_fg_color: Color32::from_rgb(255, 0, 0),
        window_fill: Color32::from_gray(27),
        window_stroke: Stroke::new(1.0, Color32::from_gray(60)),
        panel_fill: Color32::from_gray(27),
        popup_shadow: Shadow { /* ... */ },
        window_corner_radius: CornerRadius::same(6),
        slider_trailing_fill: false,
        handle_shape: HandleShape::Rect { aspect_ratio: 0.75 },
        disabled_alpha: 0.5,
        // ... additional tokens
    }
}
```

### Light Mode Preset

```rust
pub fn light() -> Visuals {
    Visuals {
        dark_mode: false,
        text_options: TextOptions { /* ... */ },
        widgets: Widgets::light(),
        selection: Selection::light(),
        hyperlink_color: Color32::from_rgb(0, 155, 255),
        faint_bg_color: Color32::from_additive_luminance(5),
        extreme_bg_color: Color32::from_gray(255),
        code_bg_color: Color32::from_gray(230),
        warn_fg_color: Color32::from_rgb(255, 100, 0),
        error_fg_color: Color32::from_rgb(255, 0, 0),
        window_fill: Color32::from_gray(248),
        window_stroke: Stroke::new(1.0, Color32::from_gray(190)),
        panel_fill: Color32::from_gray(248),
        // ... additional tokens
    }
}
```

### Widget State Presets

The `Widgets` struct contains visual definitions for four interaction states:

```rust
pub struct Widgets {
    pub noninteractive: WidgetVisuals,  // Cannot be interacted with
    pub inactive: WidgetVisuals,        // At rest, not hovered
    pub hovered: WidgetVisuals,         // Mouse hovering
    pub active: WidgetVisuals,          // Clicking or dragging
    pub open: WidgetVisuals,            // Menu open beneath
}
```

Each `WidgetVisuals` contains:
- `bg_fill`: Required background fill (checkboxes, sliders)
- `weak_bg_fill`: Optional background (buttons)
- `bg_stroke`: Frame outline
- `fg_stroke`: Foreground (text, icons)
- `corner_radius`: Corner rounding
- `expansion`: Widget enlargement amount

---

## 3. Runtime Theme Switching

### Setting the Theme Preference

Use `Context::set_theme()` to change themes at runtime:

```rust
// Force dark mode
ui.ctx().set_theme(Theme::Dark);

// Force light mode
ui.ctx().set_theme(Theme::Light);

// Follow system preference
ui.ctx().set_theme(ThemePreference::System);
```

### Mutating Theme Styles

The `style_mut_of()` method allows targeted modifications to a specific theme:

```rust
// Customize only the dark theme
ctx.style_mut_of(Theme::Dark, |style| {
    style.visuals.hyperlink_color = Color32::from_rgb(90, 170, 255);
    style.visuals.selection = Selection {
        bg_fill: Color32::from_rgb(0, 92, 128),
        stroke: Stroke::new(1.0, Color32::from_rgb(192, 222, 255)),
    };
});

// Customize only the light theme
ctx.style_mut_of(Theme::Light, |style| {
    style.visuals.hyperlink_color = Color32::from_rgb(0, 155, 255);
});
```

### Mutating Both Themes

Apply changes to both themes simultaneously:

```rust
ctx.all_styles_mut(|style| {
    style.spacing.item_spacing = vec2(10.0, 20.0);
    style.spacing.button_padding = vec2(8.0, 4.0);
});
```

### Reading Current Theme

```rust
let current_theme = ctx.theme();  // Returns Theme::Dark or Theme::Light
let current_style = ctx.global_style();  // Returns Arc<Style>
```

### UI Controls for Theme Switching

egui provides built-in widgets for theme preference UI:

```rust
// Small toggle button (single icon)
egui::global_dark_light_mode_switch(ui);

// Larger radio buttons with system option
global_theme_preference_buttons(ui);
```

These can also be accessed via:
```rust
ThemePreference::radio_buttons(ui);
Theme::small_toggle_button(ui);
```

---

## 4. Scoped Theme Overrides

The `ui.scope()` method creates temporary style overrides that apply only to a specific UI subtree.

### Basic Scoping Pattern

```rust
ui.scope(|ui| {
    // Modify this UI's style
    ui.style_mut().spacing.item_spacing = vec2(20.0, 10.0);

    ui.label("This label uses the modified spacing");
    ui.button("This button too");
});
// Style changes do not leak outside the scope
```

### Scoped Visuals Override

```rust
use egui::Visuals;

ui.scope(|ui| {
    ui.visuals_mut().override_text_color = Some(Color32::from_gray(200));
    ui.visuals_mut().extreme_bg_color = Color32::from_gray(40);

    ui.label("Custom styled label");
});
```

### Combining Scope with Theme Mutability

```rust
// Apply theme-specific styling within a scope
ui.scope(|ui| {
    ui.ctx().style_mut_of(ui.ctx().theme(), |style| {
        style.visuals.window_corner_radius = CornerRadius::same(12);
        style.visuals.button_frame = false;
    });

    // All subsequent widgets in this scope use the new window style
    egui::Window::new("Custom Window").show(ui.ctx(), |ui| {
        ui.label("This window has rounded corners");
    });
});
```

### UiBuilder with Scope

For more control, use `scope_builder()` with `UiBuilder`:

```rust
ui.scope_builder(
    UiBuilder::new()
        .layer_id(LayerId::new(Order::Tooltip, Id::new("floating")))
        .max_rect(rect),
    |ui| {
        // UI created with custom layer and max_rect
        ui.label("Floating label");
    }
);
```

---

## 5. Design Tokens Relationship

Themes in egui are composed of design tokens organized in a hierarchical structure:

```
Theme (global preference)
├── Style
│   ├── text_styles: BTreeMap<TextStyle, FontId>
│   ├── spacing: Spacing
│   ├── interaction: Interaction
│   └── visuals: Visuals
│       ├── widgets: Widgets
│       │   ├── noninteractive: WidgetVisuals
│       │   ├── inactive: WidgetVisuals
│       │   ├── hovered: WidgetVisuals
│       │   ├── active: WidgetVisuals
│       │   └── open: WidgetVisuals
│       ├── selection: Selection
│       ├── colors (hyperlink, warn, error)
│       └── layout (corner_radius, shadows)
```

### Token Categories

**Color Tokens:**
- `hyperlink_color`: Links and interactive references
- `warn_fg_color`: Warning states (orange)
- `error_fg_color`: Error states (red)
- `faint_bg_color`: Subtle alternation (grid stripes)
- `extreme_bg_color`: Text input backgrounds
- `code_bg_color`: Inline code blocks

**Typography Tokens:**
- `text_styles`: Maps semantic styles (Body, Heading, Button) to fonts
- `override_font_id`: Global font override
- `override_text_style`: Default text style for widgets

**Layout Tokens:**
- `item_spacing`: Vertical/horizontal spacing between widgets
- `button_padding`: Padding around button text
- `interact_size`: Minimum touch target size
- `slider_width`: Default slider width

**Component Tokens:**
- `window_corner_radius`: Window border radius
- `handle_shape`: Slider handle form (Circle or Rect)
- `slider_trailing_fill`: Visual fill behind slider handle

### Style Inheritance Chain

1. **Global Options**: Contains both `dark_style` and `light_style` Arc pointers
2. **Context**: Returns the appropriate style based on current theme
3. **Style**: Contains visuals, spacing, interaction rules
4. **Visuals**: Contains colors and widget appearances
5. **Widgets**: Contains state-specific visual definitions

---

## 6. Example Theme Definition Format

The following examples demonstrate theme definition patterns in a language-agnostic format.

### Complete Theme Definition

```json
{
  "name": "Midnight Blue",
  "variant": "dark",
  "compatibility": {
    "egui_version": ">=0.28.0"
  },
  "style": {
    "text_styles": {
      "body": { "family": "proportional", "size": 16.0 },
      "heading": { "family": "proportional", "size": 24.0 },
      "button": { "family": "proportional", "size": 14.0 },
      "monospace": { "family": "monospace", "size": 14.0 }
    },
    "spacing": {
      "item_spacing": { "x": 8.0, "y": 8.0 },
      "button_padding": { "x": 10.0, "y": 6.0 },
      "interact_size": { "x": 40.0, "y": 24.0 },
      "slider_width": 200.0,
      "window_margin": { "x": 16.0, "y": 16.0 }
    },
    "visuals": {
      "dark_mode": true,
      "hyperlink_color": { "r": 90, "g": 170, "b": 255 },
      "faint_bg_color": { "r": 5, "g": 5, "b": 5, "a": 255 },
      "extreme_bg_color": { "r": 10, "g": 10, "b": 10, "a": 255 },
      "code_bg_color": { "r": 64, "g": 64, "b": 64, "a": 255 },
      "warn_fg_color": { "r": 255, "g": 143, "b": 0 },
      "error_fg_color": { "r": 255, "g": 0, "b": 0 },
      "window_fill": { "r": 27, "g": 27, "b": 27 },
      "window_stroke": { "width": 1.0, "color": { "r": 60, "g": 60, "b": 60 } },
      "panel_fill": { "r": 27, "g": 27, "b": 27 },
      "window_corner_radius": 6,
      "button_frame": true,
      "striped": false,
      "handle_shape": "rect",
      "disabled_alpha": 0.5
    },
    "widgets": {
      "noninteractive": {
        "bg_fill": { "r": 27, "g": 27, "b": 27 },
        "bg_stroke": { "width": 1.0, "color": { "r": 60, "g": 60, "b": 60 } },
        "fg_stroke": { "width": 1.0, "color": { "r": 140, "g": 140, "b": 140 } },
        "corner_radius": 2
      },
      "inactive": {
        "bg_fill": { "r": 60, "g": 60, "b": 60 },
        "bg_stroke": { "width": 0.0 },
        "fg_stroke": { "width": 1.0, "color": { "r": 180, "g": 180, "b": 180 } },
        "corner_radius": 2
      },
      "hovered": {
        "bg_fill": { "r": 70, "g": 70, "b": 70 },
        "bg_stroke": { "width": 1.0, "color": { "r": 150, "g": 150, "b": 150 } },
        "fg_stroke": { "width": 1.5, "color": { "r": 240, "g": 240, "b": 240 } },
        "corner_radius": 3
      },
      "active": {
        "bg_fill": { "r": 55, "g": 55, "b": 55 },
        "bg_stroke": { "width": 1.0, "color": { "r": 255, "g": 255, "b": 255 } },
        "fg_stroke": { "width": 2.0, "color": { "r": 255, "g": 255, "b": 255 } },
        "corner_radius": 2
      }
    },
    "selection": {
      "bg_fill": { "r": 0, "g": 92, "b": 128 },
      "stroke": { "width": 1.0, "color": { "r": 192, "g": 222, "b": 255 } }
    }
  }
}
```

### Programmatic Theme Application (Language Agnostic Pseudocode)

```pseudocode
class ThemeManager {
    // Load theme from definition
    function loadTheme(themeDefinition) {
        ctx.allStylesMut(style => {
            // Apply spacing tokens
            style.spacing.item_spacing = themeDefinition.style.spacing.item_spacing;
            style.spacing.button_padding = themeDefinition.style.spacing.button_padding;
            style.spacing.slider_width = themeDefinition.style.spacing.slider_width;

            // Apply visual tokens
            applyVisuals(style.visuals, themeDefinition.style.visuals);

            // Apply text styles
            style.text_styles = themeDefinition.style.text_styles;
        });
    }

    // Runtime theme switch
    function switchTheme(themeType) {
        ctx.setTheme(themeType);  // Dark, Light, or System
    }

    // Apply accent colors per theme
    function setAccentColor(accentColor) {
        ctx.styleMutOf(Theme.Dark, style => {
            style.visuals.hyperlink_color = accentColor;
            style.visuals.selection.bg_fill = accentColor.withAlpha(200);
        });
        ctx.styleMutOf(Theme.Light, style => {
            style.visuals.hyperlink_color = accentColor;
            style.visuals.selection.bg_fill = accentColor.withAlpha(220);
        });
    }
}

// Usage
themeManager.loadTheme(midnightBlueTheme);
themeManager.setAccentColor(Color(90, 170, 255));
```

### Scoped Theme Override Example

```pseudocode
function renderCustomPanel(ui, themeOverrides) {
    ui.scope(() => {
        // Apply theme-specific overrides
        if (themeOverrides.window_corner_radius) {
            ui.style().visuals.window_corner_radius = themeOverrides.window_corner_radius;
        }

        if (themeOverrides.override_text_color) {
            ui.visuals().override_text_color = themeOverrides.override_text_color;
        }

        // Render with overridden theme
        Window.new("Panel").show(ui.ctx(), panelUi => {
            panelUi.label("Custom themed content");
        });
    });
    // Changes are automatically reverted after scope
}
```

---

## Best Practices

1. **Use factory methods as starting points**: Initialize themes with `Visuals::dark()` or `Visuals::light()`, then customize only what you need.

2. **Apply theme changes early**: Set custom themes during application initialization or in `setup` callbacks to avoid visual flickering.

3. **Consider both themes**: When modifying colors, update both `Theme::Dark` and `Theme::Light` unless you intentionally want different appearances.

4. **Use scopes for temporary changes**: When styling a specific component differently, use `ui.scope()` instead of modifying global styles.

5. **Preserve design token relationships**: When customizing themes, maintain consistency between related tokens (e.g., corner radius should match across components).

6. **Test with system preference**: Always test with `ThemePreference::System` to ensure your app handles theme changes gracefully.

---

## Related API

- `Context::set_theme()` - Set theme preference
- `Context::style_mut_of()` - Mutate specific theme
- `Context::all_styles_mut()` - Mutate both themes
- `Visuals::dark()` - Dark preset factory
- `Visuals::light()` - Light preset factory
- `Ui::scope()` - Create scoped style overrides
