# Design Tokens Specification

## Language-Agnostic Design System Documentation

---

## 1. Overview

Design tokens are the atomic values of a design system—they represent the smallest pieces of design decisions that can be composed to create consistent, maintainable user interfaces. This specification defines a hierarchical token structure that separates concerns between spacing, visual properties, typography, and interaction behaviors while maintaining a unified state system for widgets.

The token architecture presented here is designed to be platform-agnostic and can be serialized to JSON, YAML, or any configuration format suitable for your implementation. Tokens follow a strict naming convention and hierarchy that ensures predictability and discoverability.

---

## 2. Token Hierarchy

Design tokens are organized in a four-level hierarchy that progresses from broad categories to specific properties. The root level defines the style category, the second level groups related tokens, the third level specifies the widget or component type, and the fourth level identifies the specific property value.

### 2.1 Hierarchy Diagram

```
Style
├── Spacing
│   ├── interact_size
│   ├── button_padding
│   ├── item_spacing
│   └── scroll
├── Visuals
│   ├── colors
│   │   ├── bg_fill
│   │   └── fg_stroke
│   ├── corner_radius
│   └── strokes
├── TextStyles
│   └── [font properties]
└── Interaction
    └── [response curves, timings]
```

### 2.2 Category Definitions

**Spacing Tokens** define all spatial relationships in the system including touch targets, padding, gaps, and scroll behaviors. These tokens ensure consistent rhythm across all components and enable responsive layouts that scale proportionally.

**Visual Tokens** encompass all aesthetic properties that affect the appearance of components. This includes color definitions, corner rounding values, stroke styles, and fill properties. Visual tokens are state-aware and may have different values for each widget state.

**TextStyle Tokens** define typography settings including font families, sizes, weights, line heights, and letter spacing. TextStyle tokens are referenced by name rather than by their individual property values.

**Interaction Tokens** govern how components respond to user input. This includes animation timings, response curves, haptic feedback patterns, and other behavioral properties that define the feel of the system.

---

## 3. Spacing Tokens Structure

Spacing tokens establish the fundamental spatial vocabulary of the design system. All spacing values should be defined in a consistent unit system, typically pixels or rems, and should follow a geometric progression to ensure visual harmony.

### 3.1 Token Reference Table

| Token Path | Description | Typical Values |
|------------|-------------|----------------|
| `spacing.interact_size` | Minimum touch target size | 24px, 32px, 44px |
| `spacing.button_padding` | Internal padding for buttons | [12, 16] or [8, 12, 8, 16] |
| `spacing.item_spacing` | Gap between list items or children | 4px, 8px, 12px, 16px |
| `spacing.scroll` | Scrollbar and interaction margins | 8px, 10px, 12px |

### 3.2 interact_size

The `interact_size` token defines the minimum dimension for interactive elements, ensuring accessibility compliance for touch targets. This token should be defined at the system level and rarely overridden at the component level.

**Concept**: Interactive elements should have a minimum touch target size of 44×44 points on iOS and 48×48 density-independent pixels on Android. Desktop applications may use smaller targets (24×24 minimum) but should prefer larger targets for frequently used actions.

**Structure**:
```
spacing.interact_size.minimum        → 24px
spacing.interact_size.recommended    → 32px
spacing.interact_size.accessible     → 44px
```

**Implementation Example (Pseudo-Code)**:
```
const spacing = {
    interact_size: {
        minimum: 24,
        recommended: 32,
        accessible: 44,
        unit: "px"
    }
}

function getTouchTarget(component: Component): Size {
    const minTarget = spacing.interact_size.recommended
    return component.explicitTargetSize ?? {
        width: max(component.layout.width, minTarget),
        height: max(component.layout.height, minTarget)
    }
}
```

### 3.3 button_padding

The `button_padding` token defines the internal spacing between a button's content and its boundaries. This token supports both uniform padding (single value) and directional padding (individual values for top, right, bottom, left).

**Concept**: Button padding creates visual breathing room around text or icon content, improving readability and establishing hierarchy. Horizontal padding typically exceeds vertical padding to accommodate the longer text strings commonly found in buttons.

**Structure**:
```
spacing.button_padding.small      → { horizontal: 8, vertical: 4 }
spacing.button_padding.medium     → { horizontal: 12, vertical: 8 }
spacing.button_padding.large      → { horizontal: 16, vertical: 12 }
spacing.button_padding.icon_only  → { uniform: 8 }
```

**Implementation Example (Pseudo-Code)**:
```
struct Padding {
    top:    float
    right:  float
    bottom: float
    left:   float
}

spacing.button_padding = {
    small:  Padding(8, 12, 8, 12),
    medium: Padding(12, 16, 12, 16),
    large:  Padding(16, 20, 16, 20)
}

function applyButtonPadding(
    contentSize: Size,
    padding: Padding
): Rect {
    return Rect(
        x: padding.left,
        y: padding.top,
        width: contentSize.width + padding.left + padding.right,
        height: contentSize.height + padding.top + padding.bottom
    )
}
```

### 3.4 item_spacing

The `item_spacing` token defines the gap between adjacent elements in lists, grids, and flex layouts. This token establishes the rhythm of repeated content and should remain consistent across similar component types.

**Concept**: Proper item spacing creates visual separation that helps users parse collections of content. The spacing scale should include enough granularity to support various nesting depths and content densities while maintaining visual coherence.

**Structure**:
```
spacing.item_spacing.none     → 0px
spacing.item_spacing.tiny     → 2px
spacing.item_spacing.small    → 4px
spacing.item_spacing.medium   → 8px
spacing.item_spacing.large    → 16px
spacing.item_spacing.xlarge   → 24px
spacing.item_spacing.xxlarge  → 32px
```

**Implementation Example (Pseudo-Code)**:
```
spacing.item_spacing = {
    none: 0,
    tiny: 2,
    small: 4,
    medium: 8,
    large: 16,
    xlarge: 24,
    xxlarge: 32,
    scale: "geometric",
    ratio: 2.0
}

class LayoutEngine {
    function calculateListBounds(
        items: List<Item>,
        itemSpacing: float
    ): Rect {
        var currentY = 0.0
        var maxWidth = 0.0

        for item in items {
            item.bounds.y = currentY
            currentY += item.bounds.height + itemSpacing
            maxWidth = max(maxWidth, item.bounds.width)
        }

        return Rect(0, 0, maxWidth, currentY - itemSpacing)
    }
}
```

### 3.5 scroll

The `scroll` token governs all spacing related to scrollable content including scrollbar dimensions, touch margins, and content insets from scrollable boundaries.

**Concept**: Scroll interactions require careful spacing considerations. Scrollbars must be large enough to grab easily but not so large they distract from content. Content within scrollable areas needs inset padding to prevent touching scroll boundaries.

**Structure**:
```
spacing.scroll.bar_width             → 8px, 10px, 12px, 15px
spacing.scroll.bar_margin            → 2px, 4px
spacing.scroll.touch_margin          → 50px (from scroll edge)
spacing.scroll.content_inset         → 8px, 16px
spacing.scroll.snap_point_spacing    → 100px
```

**Implementation Example (Pseudo-Code)**:
```
spacing.scroll = {
    bar_width: {
        thin: 6,
        medium: 10,
        thick: 15,
        default: "medium"
    },
    bar_margin: 4,
    touch_margin: 50,
    content_inset: 8,
    snap_threshold: 0.5  // 50% of viewport triggers snap
}

class ScrollRegion {
    var scrollbarWidth: float = spacing.scroll.bar_width.medium
    var showsScrollbars: bool = true

    function layout(content: Content): LayoutResult {
        val scrollBounds = this.bounds.inset(
            left: showsScrollbars ? scrollbarWidth + spacing.scroll.bar_margin : 0
        )

        return LayoutResult(
            scrollArea: scrollBounds,
            scrollbar: if showsScrollbars then Scrollbar(
                width: scrollbarWidth,
                margin: spacing.scroll.bar_margin,
                track: this.bounds
            )
        )
    }
}
```

---

## 4. Visual Tokens

Visual tokens define the aesthetic properties that give components their distinctive appearance. These tokens are state-aware, allowing for smooth visual transitions between widget states while maintaining design consistency.

### 4.1 Color System

Colors in the design system follow a semantic naming convention that describes their purpose rather than their specific hue. This approach separates color decisions from component implementations, enabling theme switching and accessibility adjustments without code changes.

#### 4.1.1 Color Token Structure

```
visuals.colors.background
├── bg_fill    → Primary, Secondary, Button, Card, Input, Header
├── fg_stroke  → Border, Divider, Icon, Text
└── states     → Each state contains variant color values
```

**Implementation Example (Pseudo-Code)**:
```
class Color {
    red:    float  // 0.0 - 1.0 or 0 - 255
    green:  float
    blue:   float
    alpha:  float

    constructor(r: float, g: float, b: float, a: float = 1.0) {
        this.red = r
        this.green = g
        this.blue = b
        this.alpha = a
    }

    function withAlpha(newAlpha: float): Color {
        return Color(this.red, this.green, this.blue, newAlpha)
    }

    function multiply(other: Color): Color {
        return Color(
            this.red * other.red,
            this.green * other.green,
            this.blue * other.blue,
            this.alpha * other.alpha
        )
    }
}

visuals.colors = {
    bg_fill: {
        primary:   Color(1.0, 1.0, 1.0),      // #FFFFFF
        secondary: Color(0.95, 0.95, 0.97),   // #F2F2F7
        button:    Color(0.0, 0.48, 1.0),     // #007AFF
        card:      Color(1.0, 1.0, 1.0),      // #FFFFFF
        input:     Color(1.0, 1.0, 1.0),      // #FFFFFF
        header:    Color(0.98, 0.98, 1.0)     // #FAFAFF
    },
    fg_stroke: {
        border:    Color(0.82, 0.82, 0.85),   // #D2D2D9
        divider:   Color(0.78, 0.78, 0.80),   // #C7C7CC
        icon:      Color(0.40, 0.40, 0.45),   // #666673
        text: {
            primary:   Color(0.0, 0.0, 0.0),  // #000000
            secondary: Color(0.40, 0.40, 0.45),
            disabled:  Color(0.75, 0.75, 0.78)
        }
    },
    accent: {
        blue:      Color(0.0, 0.48, 1.0),
        green:     Color(0.3, 0.85, 0.4),
        red:       Color(1.0, 0.23, 0.19),
        orange:    Color(1.0, 0.58, 0.0),
        purple:    Color(0.58, 0.35, 0.9)
    }
}
```

### 4.2 Corner Radius

The `corner_radius` token defines rounded corner values for components. Consistent corner radii create visual harmony and establish the geometric vocabulary of the design system.

**Structure**:
```
visuals.corner_radius.none        → 0px
visuals.corner_radius.small       → 2px, 4px
visuals.corner_radius.medium      → 8px, 10px
visuals.corner_radius.large       → 12px, 16px
visuals.corner_radius.full        → 9999px (pill shape)
```

**Implementation Example (Pseudo-Code)**:
```
visuals.corner_radius = {
    none: 0,
    tiny: 2,
    small: 4,
    medium: 8,
    large: 12,
    xlarge: 16,
    full: 9999,  // Pill-shaped (exceeds any reasonable dimension)

    // Component-specific overrides
    button: "medium",
    card: "large",
    input: "medium",
    dialog: "xlarge",
    tooltip: "medium"
}

class RoundedRect {
    var rect: Rect
    var radii: [float, float, float, float]  // top-left, top-right, bottom-right, bottom-left

    static function create(
        bounds: Rect,
        radius: float
    ): RoundedRect {
        // All corners same radius
        return RoundedRect(bounds, [radius; 4])
    }

    static function createPill(
        bounds: Rect,
        height: float
    ): RoundedRect {
        // Full-width horizontal pill
        val radius = height / 2
        return RoundedRect(bounds, [radius; 4])
    }
}
```

### 4.3 Stroke Tokens

Stroke tokens define all border and outline properties used throughout the system. Strokes should be consistent across component types and follow a predictable scale.

**Structure**:
```
visuals.stroke.width
├── none            → 0px
├── hairline        → 0.5px, 1px
├── thin            → 1px, 1.5px
├── medium          → 2px
├── thick           → 3px, 4px

visuals.stroke.style
├── solid           → Solid line
├── dashed          → Dashed line
├── dotted          → Dotted line
└── none            → No stroke
```

**Implementation Example (Pseudo-Code)**:
```
class Stroke {
    width:  float
    color:  Color
    style:  StrokeStyle
}

enum StrokeStyle {
    SOLID,
    DASHED,
    DOTTED,
    NONE
}

visuals.stroke = {
    width: {
        none: 0,
        hairline: 0.5,
        thin: 1,
        medium: 2,
        thick: 3,
        heavy: 4
    },
    style: {
        default: StrokeStyle.SOLID,
        alternate: StrokeStyle.DASHED,
        focus: StrokeStyle.DASHED,
        disabled: StrokeStyle.SOLID
    },
    // Common stroke configurations
    default: Stroke(width: 1, color: colors.fg_stroke.border, style: SOLID),
    focus:   Stroke(width: 2, color: colors.accent.blue, style: DASHED)
}

function applyStroke(bounds: Rect, stroke: Stroke): Path {
    if stroke.style == StrokeStyle.NONE || stroke.width == 0 {
        return Path.empty()
    }

    val inset = stroke.width / 2
    val innerBounds = bounds.inset(inset)

    return Path.roundedRect(
        rect: innerBounds,
        radii: calculateStrokeJoin(bounds, stroke.width)
    )
}
```

### 4.4 Background and Foreground Fills

Background fill (`bg_fill`) tokens define the base color of components, while foreground stroke (`fg_stroke`) tokens define the color of borders, dividers, icons, and text. These tokens work together to establish component hierarchy.

**Implementation Example (Pseudo-Code)**:
```
visuals.bg_fill = {
    // Surface fills
    surface: {
        primary:   colors.white,
        secondary: Color(0.95, 0.95, 0.97),
        tertiary:  Color(0.90, 0.90, 0.92)
    },

    // Component fills
    button: {
        default:    colors.accent.blue,
        hover:      Color(0.0, 0.40, 0.95),
        active:     Color(0.0, 0.32, 0.90),
        disabled:   Color(0.85, 0.85, 0.87)
    },
    card: {
        default:    colors.white,
        elevated:   colors.white,
        outlined:   Color(1, 1, 1, 0)  // Transparent (shows parent background)
    },
    input: {
        default:    colors.white,
        focused:    colors.white,
        error:      Color(1.0, 0.95, 0.95)
    }
}

visuals.fg_stroke = {
    border: {
        default: Color(0.82, 0.82, 0.85),
        subtle:  Color(0.90, 0.90, 0.92),
        strong:  Color(0.60, 0.60, 0.65)
    },
    text: {
        primary:   Color(0.0, 0.0, 0.0),
        secondary: Color(0.40, 0.40, 0.45),
        tertiary:  Color(0.65, 0.65, 0.68),
        disabled:  Color(0.75, 0.75, 0.78),
        inverse:   Color(1.0, 1.0, 1.0)
    },
    icon: {
        default:   Color(0.40, 0.40, 0.45),
        subtle:    Color(0.65, 0.65, 0.68),
        disabled:  Color(0.80, 0.80, 0.82)
    }
}
```

---

## 5. Widget State System

The widget state system defines five distinct interactive states that all components may occupy. Each state can have unique visual token values, allowing for rich, responsive user interfaces.

### 5.1 State Definitions

| State | Description | Interaction Context |
|-------|-------------|---------------------|
| `noninteractive` | Component exists but cannot receive input | Disabled, read-only, or passive elements |
| `inactive` | Component is visible but not the primary focus | Secondary panels, background elements |
| `hovered` | Pointer device is over the component | Mouse cursor positioned above component |
| `active` | Component is being actively manipulated | Pressing, dragging, or holding |
| `open` | Component has expanded or revealed content | Dropdowns, accordions, modals |

### 5.2 State Transition Diagram

```
                              STATE TRANSITIONS

   noninteractive ──────────────────────────┐
         ▲                                  │
         │ (enable)                         │
         │                                  ▼
   inactive ◄──────────────────────────── inactive
         │                                  ▲
         │             ┌────────┐           │
         │             │        │           │
         │             │        ▼           │
         │    ┌────────┘   hovered          │
         │    │          ▲ ▲ │ │            │
         │    │          │ │ │ │            │
         │    │          │ │ │ │            │
         │    │     ┌────┘ │ │ └──────┐     │
         │    │     │      │ │        │     │
         │    │     ▼      │ │        ▼     │
         │    │  active ◄──┘ │   open  ◄───┘
         │    │     │         │      ▲      │
         │    │     └────┬────┘      │      │
         │    │          ▼           │      │
         │    └────► inactive        │      │
         │               │           │      │
         └───────────────┴───────────┴──────┘
                  (leave widget)
```

### 5.3 State-Specific Token Application

**Implementation Example (Pseudo-Code)**:
```
enum WidgetState {
    NONINTERACTIVE,
    INACTIVE,
    HOVERED,
    ACTIVE,
    OPEN
}

class Widget {
    var currentState: WidgetState = WidgetState.INACTIVE
    var visualProperties: Map<WidgetState, VisualProperties>

    function updateState(newState: WidgetState): void {
        val oldState = this.currentState
        this.currentState = newState

        if stateHasChanged(oldState, newState) {
            this.onStateTransition(oldState, newState)
            this.requestAnimation(this.animateStateChange)
        }
    }

    function getVisualProps(): VisualProperties {
        return this.visualProperties[this.currentState]
    }

    private function animateStateChange(): void {
        // Interpolate between old and new visual properties
        val startProps = this.visualProperties[this.previousState]
        val endProps = this.visualProperties[this.currentState]

        this.animation = Animation.tween(
            from: startProps,
            to: endProps,
            duration: interaction.timing.stateTransition,
            easing: interaction.easing.standard
        )
    }
}

// Default state properties assignment
visualProperties = {
    [NONINTERACTIVE]: VisualProperties(
        opacity: 0.5,
        bgFill: colors.bg_fill.button.disabled,
        fgStroke: colors.fg_stroke.text.disabled,
        cornerRadius: cornerRadius.button,
        cursor: Cursor.DISABLED
    ),

    [INACTIVE]: VisualProperties(
        opacity: 1.0,
        bgFill: colors.bg_fill.button.default,
        fgStroke: colors.fg_stroke.text.primary,
        cornerRadius: cornerRadius.button,
        cursor: Cursor.ARROW
    ),

    [HOVERED]: VisualProperties(
        opacity: 1.0,
        bgFill: colors.bg_fill.button.hover,
        fgStroke: colors.fg_stroke.text.primary,
        cornerRadius: cornerRadius.button,
        cursor: Cursor.HAND,
        shadow: shadows.medium
    ),

    [ACTIVE]: VisualProperties(
        opacity: 1.0,
        bgFill: colors.bg_fill.button.active,
        fgStroke: colors.fg_stroke.text.primary,
        cornerRadius: cornerRadius.button,
        transform: Transform.scale(0.98),
        cursor: Cursor.GRAB
    ),

    [OPEN]: VisualProperties(
        opacity: 1.0,
        bgFill: colors.bg_fill.card.elevated,
        fgStroke: colors.fg_stroke.border,
        cornerRadius: cornerRadius.dialog,
        shadow: shadows.large,
        outline: Stroke(width: 2, color: colors.accent.blue)
    )
}
```

### 5.4 State Interaction Patterns

Different states imply different visual treatments that reinforce the component's current interaction mode. The following patterns describe how states should affect visual properties:

**Noninteractive State**: Components in the noninteractive state should display reduced visual prominence through opacity reduction (typically 40-60%), muted colors from the disabled palette, and a cursor change to indicate unavailability. Interactive elements should not show hover or active states when noninteractive.

**Inactive State**: The default state for components that are visible but not focused or engaged. This state shows full opacity with standard colors and normal cursor behavior. Components in the inactive state should not respond to hover events unless they become the target of a pointer.

**Hovered State**: Applied when a pointer device is positioned over the component. The hovered state typically introduces a subtle background color shift, cursor change to indicate interactivity, optional shadow or outline addition, and potential slight scale increase. Transition to this state should be quick (100-150ms).

**Active State**: Applied when the user is actively manipulating the component. This state often includes visual feedback that indicates user control such as pressing down effects, drag indicators, or selection highlights. The active state should feel responsive with minimal transition delay.

**Open State**: Applied to components that have expanded or revealed content such as dropdowns, accordions, or modal overlays. The open state typically shows elevated visual treatment with increased shadow, border emphasis, and potentially an outline to distinguish the open component from surrounding content.

---

## 6. Token Serialization and Definition

Tokens should be defined in a serialization-friendly format that enables tooling integration, version control, and cross-platform usage. This section provides JSON and YAML schemas with detailed examples.

### 6.1 JSON Schema Definition

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "Design System Tokens",
  "description": "Complete design token definition for a language-agnostic design system",
  "type": "object",
  "properties": {
    "version": {
      "type": "string",
      "description": "Token schema version for compatibility tracking"
    },
    "spacing": {
      "type": "object",
      "properties": {
        "interact_size": {
          "type": "object",
          "properties": {
            "minimum": { "type": "number", "description": "Minimum touch target size" },
            "recommended": { "type": "number", "description": "Recommended touch target size" },
            "accessible": { "type": "number", "description": "WCAG-compliant touch target size" }
          },
          "required": ["minimum", "recommended", "accessible"]
        },
        "button_padding": {
          "type": "object",
          "properties": {
            "small": { "$ref": "#/definitions/padding" },
            "medium": { "$ref": "#/definitions/padding" },
            "large": { "$ref": "#/definitions/padding" }
          }
        },
        "item_spacing": {
          "type": "object",
          "properties": {
            "none": { "type": "number" },
            "tiny": { "type": "number" },
            "small": { "type": "number" },
            "medium": { "type": "number" },
            "large": { "type": "number" },
            "xlarge": { "type": "number" },
            "xxlarge": { "type": "number" }
          }
        },
        "scroll": {
          "type": "object",
          "properties": {
            "bar_width": { "$ref": "#/definitions/scale" },
            "bar_margin": { "type": "number" },
            "touch_margin": { "type": "number" },
            "content_inset": { "type": "number" }
          }
        }
      },
      "required": ["interact_size", "button_padding", "item_spacing", "scroll"]
    },
    "visuals": {
      "type": "object",
      "properties": {
        "colors": {
          "type": "object",
          "properties": {
            "bg_fill": { "$ref": "#/definitions/colorMap" },
            "fg_stroke": { "$ref": "#/definitions/colorMap" },
            "accent": { "$ref": "#/definitions/colorMap" }
          },
          "required": ["bg_fill", "fg_stroke", "accent"]
        },
        "corner_radius": {
          "type": "object",
          "properties": {
            "none": { "type": "number" },
            "tiny": { "type": "number" },
            "small": { "type": "number" },
            "medium": { "type": "number" },
            "large": { "type": "number" },
            "xlarge": { "type": "number" },
            "full": { "type": "number" }
          }
        },
        "strokes": {
          "type": "object",
          "properties": {
            "width": { "$ref": "#/definitions/scale" },
            "style": {
              "type": "object",
              "properties": {
                "solid": { "type": "string", "enum": ["SOLID"] },
                "dashed": { "type": "string", "enum": ["DASHED"] },
                "dotted": { "type": "string", "enum": ["DOTTED"] },
                "none": { "type": "string", "enum": ["NONE"] }
              }
            }
          }
        }
      },
      "required": ["colors", "corner_radius", "strokes"]
    },
    "text_styles": {
      "type": "object",
      "additionalProperties": { "$ref": "#/definitions/textStyle" }
    },
    "interaction": {
      "type": "object",
      "properties": {
        "timing": {
          "type": "object",
          "properties": {
            "state_transition": { "type": "number", "description": "Milliseconds" },
            "animation_short": { "type": "number" },
            "animation_medium": { "type": "number" },
            "animation_long": { "type": "number" }
          }
        },
        "easing": {
          "type": "object",
          "properties": {
            "standard": { "$ref": "#/definitions/easing" },
            "accelerate": { "$ref": "#/definitions/easing" },
            "decelerate": { "$ref": "#/definitions/easing" }
          }
        }
      }
    }
  },
  "definitions": {
    "padding": {
      "type": "object",
      "properties": {
        "horizontal": { "type": "number" },
        "vertical": { "type": "number" },
        "top": { "type": "number" },
        "right": { "type": "number" },
        "bottom": { "type": "number" },
        "left": { "type": "number" }
      }
    },
    "colorMap": {
      "type": "object",
      "additionalProperties": { "$ref": "#/definitions/color" }
    },
    "color": {
      "type": "object",
      "properties": {
        "r": { "type": "number", "minimum": 0, "maximum": 255 },
        "g": { "type": "number", "minimum": 0, "maximum": 255 },
        "b": { "type": "number", "minimum": 0, "maximum": 255 },
        "a": { "type": "number", "minimum": 0, "maximum": 1, "default": 1 }
      },
      "required": ["r", "g", "b"]
    },
    "scale": {
      "type": "object",
      "additionalProperties": { "type": "number" }
    },
    "textStyle": {
      "type": "object",
      "properties": {
        "font_family": { "type": "string" },
        "font_size": { "type": "number" },
        "font_weight": { "type": "string", "enum": ["NORMAL", "BOLD"] },
        "line_height": { "type": "number" },
        "letter_spacing": { "type": "number" }
      }
    },
    "easing": {
      "type": "object",
      "properties": {
        "type": { "type": "string", "enum": ["CUBIC_BEZIER", "SPRING"] },
        "value": { "type": "array", "items": { "type": "number" }, "minItems": 4 }
      }
    }
  },
  "required": ["version", "spacing", "visuals", "text_styles", "interaction"]
}
```

### 6.2 JSON Token File Example

```json
{
  "version": "1.0.0",
  "spacing": {
    "interact_size": {
      "minimum": 24,
      "recommended": 32,
      "accessible": 44
    },
    "button_padding": {
      "small": { "horizontal": 8, "vertical": 4 },
      "medium": { "horizontal": 12, "vertical": 8 },
      "large": { "horizontal": 16, "vertical": 12 }
    },
    "item_spacing": {
      "none": 0,
      "tiny": 2,
      "small": 4,
      "medium": 8,
      "large": 16,
      "xlarge": 24,
      "xxlarge": 32
    },
    "scroll": {
      "bar_width": { "thin": 6, "medium": 10, "thick": 15 },
      "bar_margin": 4,
      "touch_margin": 50,
      "content_inset": 8
    }
  },
  "visuals": {
    "colors": {
      "bg_fill": {
        "primary": { "r": 255, "g": 255, "b": 255 },
        "secondary": { "r": 242, "g": 242, "b": 247 },
        "button": { "r": 0, "g": 122, "b": 255 },
        "card": { "r": 255, "g": 255, "b": 255 },
        "input": { "r": 255, "g": 255, "b": 255 }
      },
      "fg_stroke": {
        "border": { "r": 210, "g": 210, "b": 217 },
        "divider": { "r": 199, "g": 199, "b": 204 },
        "icon": { "r": 102, "g": 102, "b": 115 },
        "text": {
          "primary": { "r": 0, "g": 0, "b": 0 },
          "secondary": { "r": 102, "g": 102, "b": 115 },
          "disabled": { "r": 191, "g": 191, "b": 199 }
        }
      },
      "accent": {
        "blue": { "r": 0, "g": 122, "b": 255 },
        "green": { "r": 76, "g": 217, "b": 100 },
        "red": { "r": 255, "g": 59, "b": 48 },
        "orange": { "r": 255, "g": 149, "b": 0 },
        "purple": { "r": 88, "g": 86, "b": 214 }
      }
    },
    "corner_radius": {
      "none": 0,
      "tiny": 2,
      "small": 4,
      "medium": 8,
      "large": 12,
      "xlarge": 16,
      "full": 9999
    },
    "strokes": {
      "width": {
        "none": 0,
        "hairline": 0.5,
        "thin": 1,
        "medium": 2,
        "thick": 3,
        "heavy": 4
      },
      "style": {
        "solid": "SOLID",
        "dashed": "DASHED",
        "dotted": "DOTTED",
        "none": "NONE"
      }
    }
  },
  "text_styles": {
    "heading_1": {
      "font_family": "system-ui",
      "font_size": 32,
      "font_weight": "BOLD",
      "line_height": 40,
      "letter_spacing": -0.5
    },
    "heading_2": {
      "font_family": "system-ui",
      "font_size": 24,
      "font_weight": "BOLD",
      "line_height": 32
    },
    "body": {
      "font_family": "system-ui",
      "font_size": 16,
      "font_weight": "NORMAL",
      "line_height": 24
    },
    "caption": {
      "font_family": "system-ui",
      "font_size": 12,
      "font_weight": "NORMAL",
      "line_height": 16
    }
  },
  "interaction": {
    "timing": {
      "state_transition": 150,
      "animation_short": 100,
      "animation_medium": 250,
      "animation_long": 400
    },
    "easing": {
      "standard": { "type": "CUBIC_BEZIER", "value": [0.4, 0, 0.2, 1] },
      "accelerate": { "type": "CUBIC_BEZIER", "value": [0.4, 0, 1, 1] },
      "decelerate": { "type": "CUBIC_BEZIER", "value": [0, 0, 0.2, 1] }
    }
  },
  "states": {
    "noninteractive": {
      "opacity": 0.5,
      "cursor": "DISABLED"
    },
    "inactive": {
      "opacity": 1.0,
      "cursor": "ARROW"
    },
    "hovered": {
      "opacity": 1.0,
      "cursor": "HAND"
    },
    "active": {
      "opacity": 1.0,
      "cursor": "GRAB"
    },
    "open": {
      "opacity": 1.0,
      "cursor": "DEFAULT"
    }
  }
}
```

### 6.3 YAML Schema Definition

```yaml
# Design System Tokens - YAML Schema Definition
# Version: 1.0.0

$schema: "https://json-schema.org/draft-07/schema#"
title: Design System Tokens (YAML)

definitions:
  color:
    type: object
    properties:
      r:
        type: number
        minimum: 0
        maximum: 255
      g:
        type: number
        minimum: 0
        maximum: 255
      b:
        type: number
        minimum: 0
        maximum: 255
      a:
        type: number
        minimum: 0
        maximum: 1
        default: 1
    required: [r, g, b]

  padding:
    type: object
    properties:
      horizontal:
        type: number
      vertical:
        type: number
      top:
        type: number
      right:
        type: number
      bottom:
        type: number
      left:
        type: number

  easing:
    type: object
    properties:
      type:
        type: string
        enum: [CUBIC_BEZIER, SPRING]
      value:
        type: array
        items:
          type: number
        minItems: 4
```

### 6.4 YAML Token File Example

```yaml
# Design Tokens - Complete Definition
# All values use pixels as base unit unless otherwise noted

version: "1.0.0"

spacing:
  interact_size:
    minimum: 24
    recommended: 32
    accessible: 44

  button_padding:
    small:
      horizontal: 8
      vertical: 4
    medium:
      horizontal: 12
      vertical: 8
    large:
      horizontal: 16
      vertical: 12

  item_spacing:
    none: 0
    tiny: 2
    small: 4
    medium: 8
    large: 16
    xlarge: 24
    xxlarge: 32

  scroll:
    bar_width:
      thin: 6
      medium: 10
      thick: 15
    bar_margin: 4
    touch_margin: 50
    content_inset: 8

visuals:
  colors:
    bg_fill:
      primary:    { r: 255, g: 255, b: 255 }
      secondary:  { r: 242, g: 242, b: 247 }
      button:     { r: 0, g: 122, b: 255 }
      card:       { r: 255, g: 255, b: 255 }
      input:      { r: 255, g: 255, b: 255 }

    fg_stroke:
      border:
        default:  { r: 210, g: 210, b: 217 }
        subtle:   { r: 230, g: 230, b: 232 }
        strong:   { r: 153, g: 153, b: 153 }
      divider:    { r: 199, g: 199, b: 204 }
      icon:
        default:  { r: 102, g: 102, b: 115 }
        subtle:   { r: 165, g: 165, b: 170 }
        disabled: { r: 204, g: 204, b: 207 }
      text:
        primary:    { r: 0, g: 0, b: 0 }
        secondary:  { r: 102, g: 102, b: 115 }
        tertiary:   { r: 165, g: 165, b: 170 }
        disabled:   { r: 191, g: 191, b: 199 }
        inverse:    { r: 255, g: 255, b: 255 }

    accent:
      blue:    { r: 0, g: 122, b: 255 }
      green:   { r: 76, g: 217, b: 100 }
      red:     { r: 255, g: 59, b: 48 }
      orange:  { r: 255, g: 149, b: 0 }
      purple:  { r: 88, g: 86, b: 214 }

  corner_radius:
    none: 0
    tiny: 2
    small: 4
    medium: 8
    large: 12
    xlarge: 16
    full: 9999

  strokes:
    width:
      none: 0
      hairline: 0.5
      thin: 1
      medium: 2
      thick: 3
      heavy: 4
    style:
      solid: SOLID
      dashed: DASHED
      dotted: DOTTED
      none: NONE

text_styles:
  heading_1:
    font_family: "system-ui"
    font_size: 32
    font_weight: BOLD
    line_height: 40
    letter_spacing: -0.5

  heading_2:
    font_family: "system-ui"
    font_size: 24
    font_weight: BOLD
    line_height: 32

  heading_3:
    font_family: "system-ui"
    font_size: 20
    font_weight: BOLD
    line_height: 28

  body:
    font_family: "system-ui"
    font_size: 16
    font_weight: NORMAL
    line_height: 24

  body_small:
    font_family: "system-ui"
    font_size: 14
    font_weight: NORMAL
    line_height: 20

  caption:
    font_family: "system-ui"
    font_size: 12
    font_weight: NORMAL
    line_height: 16
    letter_spacing: 0.4

  overline:
    font_family: "system-ui"
    font_size: 10
    font_weight: BOLD
    line_height: 14
    letter_spacing: 1.5
    text_transform: UPPERCASE

interaction:
  timing:
    state_transition: 150
    animation_short: 100
    animation_medium: 250
    animation_long: 400

  easing:
    standard:
      type: CUBIC_BEZIER
      value: [0.4, 0, 0.2, 1]
    accelerate:
      type: CUBIC_BEZIER
      value: [0.4, 0, 1, 1]
    decelerate:
      type: CUBIC_BEZIER
      value: [0, 0, 0.2, 1]

  haptic:
    light: "LIGHT"
    medium: "MEDIUM"
    heavy: "HEAVY"
    selection: "SELECTION"

states:
  noninteractive:
    opacity: 0.5
    cursor: DISABLED
    bg_fill: colors.bg_fill.button.disabled
    fg_stroke: colors.fg_stroke.text.disabled

  inactive:
    opacity: 1.0
    cursor: ARROW
    bg_fill: colors.bg_fill.button.default
    fg_stroke: colors.fg_stroke.text.primary

  hovered:
    opacity: 1.0
    cursor: HAND
    bg_fill: colors.bg_fill.button.hover
    fg_stroke: colors.fg_stroke.text.primary

  active:
    opacity: 1.0
    cursor: GRAB
    bg_fill: colors.bg_fill.button.active
    fg_stroke: colors.fg_stroke.text.primary

  open:
    opacity: 1.0
    cursor: DEFAULT
    bg_fill: colors.bg_fill.card.elevated
    fg_stroke: colors.fg_stroke.border
```

### 6.5 Pseudo-Code Token Loading

The following pseudo-code demonstrates how tokens might be loaded and accessed at runtime:

```pseudocode
class DesignTokenSystem {
    var tokens: TokenStore
    var theme: Theme

    function loadTokens(source: TokenSource): void {
        match source {
            File(path) => {
                val content = FileSystem.readAllText(path)
                val format = this.detectFormat(path)
                this.tokens = TokenParser.parse(content, format)
            },
            URL(url) => {
                val content = Network.fetch(url)
                this.tokens = TokenParser.parse(content, Format.JSON)
            }
        }
    }

    function token(path: string): Token {
        // Resolves dot-notation path to actual token value
        return this.tokens.resolve(path)
    }

    function color(path: string): Color {
        val token = this.token("colors." + path)
        return Color(token.r, token.g, token.b, token.a ?? 1.0)
    }

    function spacing(path: string): float {
        return this.token("spacing." + path).value
    }

    function cornerRadius(path: string): float {
        return this.token("corner_radius." + path)
    }

    function textStyle(name: string): TextStyle {
        return this.token("text_styles." + name)
    }

    function easing(name: string): EasingCurve {
        return this.token("interaction.easing." + name)
    }

    function stateProps(state: WidgetState): StateProperties {
        val base = this.tokens.resolve("states." + state.name)
        return this.applyThemeVariants(base, this.theme)
    }
}

// Usage examples
val tokens = DesignTokenSystem()
tokens.loadTokens(File("design-tokens.json"))

val primaryColor = tokens.color("accent.blue")
val buttonPadding = tokens.spacing("button_padding.medium")
val cardCornerRadius = tokens.cornerRadius("card")
val headingStyle = tokens.textStyle("heading_1")
val smoothEasing = tokens.easing("standard")

val button = Button()
button.backgroundFill = tokens.color("button." + buttonState.name)
button.padding = buttonPadding
button.cornerRadius = cardCornerRadius
button.font = tokens.textStyle("body")

// Theme switching
tokens.setTheme(Theme.DARK)
val darkPrimary = tokens.color("accent.blue")
```

---

## 7. Best Practices

### 7.1 Token Naming Conventions

Follow these naming guidelines to ensure token consistency and discoverability:

- Use **kebab-case** for token names in serialization (e.g., `button_padding`, `item_spacing`)
- Use **CamelCase** for category names in code (e.g., `buttonPadding`, `itemSpacing`)
- Group related tokens under common parent names (e.g., `colors.bg_fill.button`)
- Use semantic names for colors rather than literal descriptions (e.g., `primary` not `light_blue`)
- Include variants in the name (e.g., `button_padding.small`, `button_padding.large`)

### 7.2 State Management

When implementing the widget state system:

- Ensure all components support the five defined states
- Provide smooth transitions between states using the defined timing tokens
- Maintain consistency in state transitions across similar component types
- Document any state exceptions or component-specific behaviors
- Consider accessibility implications of state visibility

### 7.3 Token Evolution

When updating tokens in production:

- Increment the version number with semantic versioning
- Provide migration paths for deprecated tokens
- Deprecate tokens over at least one major version cycle
- Maintain backwards compatibility for token path aliases
- Document breaking changes clearly

---

## 8. Appendices

### 8.1 Complete Token Path Reference

```
spacing
├── interact_size.minimum
├── interact_size.recommended
├── interact_size.accessible
├── button_padding.small.{horizontal,vertical}
├── button_padding.medium.{horizontal,vertical}
├── button_padding.large.{horizontal,vertical}
├── item_spacing.{none,tiny,small,medium,large,xlarge,xxlarge}
├── scroll.bar_width.{thin,medium,thick}
├── scroll.bar_margin
├── scroll.touch_margin
└── scroll.content_inset

visuals
├── colors.bg_fill.{primary,secondary,button,card,input,header}
├── colors.fg_stroke.border.{default,subtle,strong}
├── colors.fg_stroke.divider
├── colors.fg_stroke.icon.{default,subtle,disabled}
├── colors.fg_stroke.text.{primary,secondary,tertiary,disabled,inverse}
├── colors.accent.{blue,green,red,orange,purple}
├── corner_radius.{none,tiny,small,medium,large,xlarge,full}
└── strokes.width.{none,hairline,thin,medium,thick,heavy}

text_styles
├── heading_1
├── heading_2
├── heading_3
├── body
├── body_small
├── caption
└── overline

interaction
├── timing.{state_transition,animation_short,animation_medium,animation_long}
├── easing.{standard,accelerate,decelerate}
└── haptic.{light,medium,heavy,selection}

states
├── noninteractive.{opacity,cursor,bg_fill,fg_stroke}
├── inactive.{opacity,cursor,bg_fill,fg_stroke}
├── hovered.{opacity,cursor,bg_fill,fg_stroke}
├── active.{opacity,cursor,bg_fill,fg_stroke}
└── open.{opacity,cursor,bg_fill,fg_stroke}
```

### 8.2 File Extensions by Format

| Format | Extension | MIME Type |
|--------|-----------|-----------|
| JSON | `.json` | `application/json` |
| YAML | `.yaml`, `.yml` | `application/x-yaml` |
| JavaScript | `.js` | `application/javascript` |
| TypeScript | `.d.ts` | `application/typescript` |

---

*Document Version: 1.0.0*
*Last Updated: January 2026*