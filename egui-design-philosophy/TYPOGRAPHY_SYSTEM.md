# Typography System Documentation

This document describes the typography system in egui, covering text styles, font identification, resolution patterns, and configuration schemas.

---

## 1. TextStyle Enum Design

The `TextStyle` enum is an alias for a `FontId` (font of a certain size). It provides semantic text style identifiers that can be mapped to specific font configurations.

### Enum Variants

```rust
pub enum TextStyle {
    /// Used when small text is needed (e.g., captions, annotations)
    Small,

    /// Normal labels. Easily readable, doesn't take up too much space.
    Body,

    /// Same size as Body, but used when monospace is important 
    /// (for code snippets, aligning numbers, etc.)
    Monospace,

    /// Buttons. Maybe slightly bigger than Body.
    /// Signifies that the item can be interacted with.
    Button,

    /// Heading. Probably larger than Body.
    Heading,

    /// A user-chosen style, found in Style::text_styles.
    /// Allows defining custom named text styles.
    Name(std::sync::Arc<str>),
}
```

### Purpose of Each Style

| Style | Purpose | Typical Use Cases |
|-------|---------|------------------|
| `Small` | Compact text for secondary information | Footnotes, metadata, timestamps |
| `Body` | Primary readable text | Labels, descriptions, paragraphs |
| `Monospace` | Fixed-width characters | Code, tables, aligned data |
| `Button` | Interactive text | Button labels, clickable elements |
| `Heading` | Section titles | Headers, titles, emphasis |
| `Name` | Custom user-defined styles | Context-specific typography needs |

### Creating Custom Text Styles

```rust
// Define custom text styles using TextStyle::Name
fn heading2() -> TextStyle {
    TextStyle::Name("Heading2".into())
}

fn context_heading() -> TextStyle {
    TextStyle::Name("ContextHeading".into())
}
```

---

## 2. FontId Concept

`FontId` is the concrete font specification that defines which font family and size to use.

### Structure

```rust
#[derive(Clone, Debug, PartialEq)]
pub struct FontId {
    /// Height in points.
    pub size: f32,

    /// What font family to use.
    pub family: FontFamily,
}
```

### FontFamily Types

```rust
pub enum FontFamily {
    /// Proportional fonts (variable-width characters).
    /// Easier to read, should be the preferred choice in most situations.
    Proportional,

    /// Monospace fonts (fixed-width characters).
    /// Useful for code, aligning numbers, or tabular data.
    Monospace,

    /// User-chosen font family names defined in FontDefinitions.
    /// References fonts loaded into the system.
    Name(Arc<str>),
}
```

### Creating FontId Instances

```rust
// Constructor
FontId::new(size: f32, family: FontFamily) -> FontId

// Convenience constructors
FontId::proportional(size: f32) -> FontId
FontId::monospace(size: f32) -> FontId

// Default font (14pt Proportional)
FontId::default() -> FontId  // Returns FontId { size: 14.0, family: Proportional }
```

### Examples

```rust
use egui::{FontFamily, FontId};

// Standard sizes
let small_font = FontId::new(9.0, FontFamily::Proportional);
let body_font = FontId::new(13.0, FontFamily::Proportional);
let heading_font = FontId::new(18.0, FontFamily::Proportional);

// Using convenience constructors
let monospace_font = FontId::monospace(13.0);
let proportional_font = FontId::proportional(14.0);

// Custom font family
let custom_font = FontId::new(16.0, FontFamily::Name("serif".into()));
```

---

## 3. Text Style to Font Mapping

The typography system uses a `BTreeMap<TextStyle, FontId>` to map semantic text styles to concrete font specifications.

### Storage Location

```rust
pub struct Style {
    /// The FontFamily and size for a specific TextStyle.
    pub text_styles: BTreeMap<TextStyle, FontId>,
    // ... other fields
}
```

### Default Mapping

```rust
pub fn default_text_styles() -> BTreeMap<TextStyle, FontId> {
    use FontFamily::{Monospace, Proportional};

    [
        (TextStyle::Small, FontId::new(9.0, Proportional)),
        (TextStyle::Body, FontId::new(13.0, Proportional)),
        (TextStyle::Button, FontId::new(13.0, Proportional)),
        (TextStyle::Heading, FontId::new(18.0, Proportional)),
        (TextStyle::Monospace, FontId::new(13.0, Monospace)),
    ]
    .into()
}
```

### Custom Configuration Example

```rust
fn configure_text_styles(ctx: &egui::Context) {
    use egui::{FontFamily, FontId, TextStyle};
    use std::collections::BTreeMap;

    // Define custom text styles with semantic naming
    let text_styles: BTreeMap<TextStyle, FontId> = [
        (TextStyle::Heading, FontId::new(25.0, FontFamily::Proportional)),
        (TextStyle::Name("Heading2".into()), FontId::new(22.0, FontFamily::Proportional)),
        (TextStyle::Name("ContextHeading".into()), FontId::new(19.0, FontFamily::Proportional)),
        (TextStyle::Body, FontId::new(16.0, FontFamily::Proportional)),
        (TextStyle::Monospace, FontId::new(12.0, FontFamily::Monospace)),
        (TextStyle::Button, FontId::new(12.0, FontFamily::Proportional)),
        (TextStyle::Small, FontId::new(8.0, FontFamily::Proportional)),
    ]
    .into();

    // Apply to all styles
    ctx.all_styles_mut(move |style| style.text_styles = text_styles.clone());
}
```

---

## 4. Resolution Pattern

The resolution pattern converts a `TextStyle` into a concrete `FontId` by looking it up in the style's text_styles map.

### Resolution Method

```rust
impl TextStyle {
    /// Look up this TextStyle in Style::text_styles.
    pub fn resolve(&self, style: &Style) -> FontId {
        style.text_styles.get(self).cloned().unwrap_or_else(|| {
            panic!(
                "Failed to find {:?} in Style::text_styles. Available styles:\n{:#?}",
                self,
                style.text_styles()
            )
        })
    }
}
```

### Resolution Flow

```
+-------------------------------------+
|         TextStyle Variant           |
|  (Small, Body, Heading, Name, etc.) |
+------------------+------------------+
                   |
                   v
+-------------------------------------+
|    BTreeMap<TextStyle, FontId>      |
|         (Style.text_styles)         |
+------------------+------------------+
                   |
                   v
+-------------------------------------+
|           FontId                    |
|  (size + family combination)        |
+-------------------------------------+
```

### Using Text Style Resolution

```rust
// Get the FontId for the Body text style
let font_id = TextStyle::Body.resolve(ui.style());

// Use in text formatting
ui.label(
    RichText::new("Styled text")
        .font(TextStyle::Heading)
);

// Row height calculation based on text style
let row_height = ui.text_style_height(&TextStyle::Body);
```

### FontSelection Resolution

For more flexible font selection, use `FontSelection`:

```rust
pub enum FontSelection {
    /// Uses TextStyle::Body unless overridden
    Default,

    /// Direct FontId selection
    FontId(FontId),

    /// TextStyle-based selection
    Style(TextStyle),
}

impl FontSelection {
    pub fn resolve(self, style: &Style) -> FontId {
        self.resolve_with_fallback(style, TextStyle::Body.into())
    }

    pub fn resolve_with_fallback(self, style: &Style, fallback: Self) -> FontId {
        match self {
            Self::Default => {
                if let Some(override_font_id) = &style.override_font_id {
                    override_font_id.clone()
                } else if let Some(text_style) = &style.override_text_style {
                    text_style.resolve(style)
                } else {
                    fallback.resolve(style)
                }
            }
            Self::FontId(font_id) => font_id,
            Self::Style(text_style) => text_style.resolve(style),
        }
    }
}
```

---

## 5. Typography Token Structure

The typography system is built on several interconnected types:

### Type Hierarchy

```
+-----------------------------------------------------------------+
|                     Typography Components                        |
+-----------------------------------------------------------------+
|                                                                  |
|  +--------------+     +--------------+     +-----------------+  |
|  |  TextStyle   |---->|   FontId     |---->|   FontFamily    |  |
|  |  (Semantic)  |     |  (Concrete)  |     |  (Family Type)  |  |
|  +--------------+     +--------------+     +-----------------+  |
|         |                   |                      |              |
|         |                   |                      |              |
|         v                   v                      v              |
|  +-----------------------------------------------------------------+ |
|  |              FontDefinitions                                 | |
|  |  +-------------------------------------------------------+     | |
|  |  | font_data: BTreeMap<String, Arc<FontData>>          |     | |
|  |  | families: BTreeMap<FontFamily, Vec<String>>          |     | |
|  |  +-------------------------------------------------------+     | |
|  +-----------------------------------------------------------------+ |
|                                                                  |
+-----------------------------------------------------------------+
```

### FontDefinitions Structure

```rust
pub struct FontDefinitions {
    /// List of font names and their definitions (TTF/OTF data)
    pub font_data: BTreeMap<String, Arc<FontData>>,

    /// Which fonts to use for each FontFamily
    /// Ordered list of font names for fallback priority
    pub families: BTreeMap<FontFamily, Vec<String>>,
}
```

### FontData Structure

```rust
pub struct FontData {
    /// The content of a .ttf or .otf file
    pub font: Cow<'static, [u8]>,

    /// Which font face in the file to use (0 for default)
    pub index: u32,

    /// Extra scale and vertical tweak to apply to all text
    pub tweak: FontTweak,

    /// The font weight (100-900), if available
    pub weight: Option<u16>,
}
```

---

## 6. Language-Agnostic Schema Examples

### JSON Schema for Text Style Definitions

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "Typography Configuration",
  "type": "object",
  "properties": {
    "textStyles": {
      "type": "object",
      "additionalProperties": { "$ref": "#/definitions/FontId" }
    },
    "fontDefinitions": {
      "$ref": "#/definitions/FontDefinitions"
    }
  },
  "definitions": {
    "FontId": {
      "type": "object",
      "properties": {
        "size": { "type": "number", "description": "Font size in points" },
        "family": { "$ref": "#/definitions/FontFamily" }
      },
      "required": ["size", "family"]
    },
    "FontFamily": {
      "type": "string",
      "oneOf": [
        { "type": "string", "enum": ["Proportional"] },
        { "type": "string", "enum": ["Monospace"] },
        { "type": "object", "properties": { "Name": { "type": "string" } } }
      ]
    },
    "FontDefinitions": {
      "type": "object",
      "properties": {
        "fontData": {
          "type": "object",
          "additionalProperties": { "$ref": "#/definitions/FontData" }
        },
        "families": {
          "type": "object",
          "additionalProperties": {
            "type": "array",
            "items": { "type": "string" }
          }
        }
      }
    },
    "FontData": {
      "type": "object",
      "properties": {
        "font": { "type": "string", "format": "binary" },
        "index": { "type": "integer", "default": 0 },
        "tweak": { "$ref": "#/definitions/FontTweak" },
        "weight": { "type": "integer", "minimum": 100, "maximum": 900 }
      },
      "required": ["font"]
    },
    "FontTweak": {
      "type": "object",
      "properties": {
        "scale": { "type": "number", "default": 1.0 },
        "yOffsetFactor": { "type": "number", "default": 0.0 },
        "yOffset": { "type": "number", "default": 0.0 },
        "hintingOverride": { "type": ["boolean", "null"], "default": null }
      }
    }
  }
}
```

### Example JSON Configuration

```json
{
  "textStyles": {
    "Small": {
      "size": 9.0,
      "family": "Proportional"
    },
    "Body": {
      "size": 14.0,
      "family": "Proportional"
    },
    "Button": {
      "size": 14.0,
      "family": "Proportional"
    },
    "Heading": {
      "size": 20.0,
      "family": "Proportional"
    },
    "Monospace": {
      "size": 14.0,
      "family": "Monospace"
    },
    "Caption": {
      "size": 11.0,
      "family": { "Name": "serif" }
    }
  },
  "fontDefinitions": {
    "fontData": {
      "Inter": {
        "font": "base64_encoded_font_data...",
        "weight": 400
      },
      "JetBrains Mono": {
        "font": "base64_encoded_font_data...",
        "weight": 400
      },
      "Noto Sans": {
        "font": "base64_encoded_font_data...",
        "weight": 400
      }
    },
    "families": {
      "Proportional": ["Inter", "Noto Sans"],
      "Monospace": ["JetBrains Mono", "Noto Sans Mono"],
      "serif": ["Noto Serif"]
    }
  }
}
```

### YAML Configuration Example

```yaml
# typography.yaml
textStyles:
  Small:
    size: 9.0
    family: Proportional
  Body:
    size: 14.0
    family: Proportional
  Button:
    size: 14.0
    family: Proportional
  Heading:
    size: 20.0
    family: Proportional
  Monospace:
    size: 14.0
    family: Monospace
  Caption:
    size: 11.0
    family:
      Name: serif

fontDefinitions:
  fontData:
    Inter:
      font: /path/to/Inter-Regular.ttf
      weight: 400
    JetBrainsMono:
      font: /path/to/JetBrainsMono-Regular.ttf
      weight: 400
  families:
    Proportional:
      - Inter
      - NotoSans
    Monospace:
      - JetBrainsMono
      - Hack
```

### TypeScript Interface Definitions

```typescript
interface FontId {
  size: number;           // Font size in points
  family: FontFamily;     // Font family type
}

type FontFamily =
  | 'Proportional'
  | 'Monospace'
  | { Name: string };

interface TextStyles {
  Small?: FontId;
  Body?: FontId;
  Button?: FontId;
  Heading?: FontId;
  Monospace?: FontId;
  [key: string]: FontId | undefined;  // Custom named styles
}

interface FontDefinitions {
  fontData: Record<string, FontData>;
  families: Record<FontFamily, string[]>;
}

interface FontData {
  font: string | Uint8Array;  // Font file content
  index?: number;             // Font face index (default: 0)
  tweak?: FontTweak;
  weight?: number;            // 100-900
}

interface FontTweak {
  scale?: number;             // Scale factor (default: 1.0)
  yOffsetFactor?: number;     // Vertical offset factor (default: 0.0)
  yOffset?: number;           // Vertical offset in points (default: 0.0)
  hintingOverride?: boolean;  // Override global hinting
}
```

---

## Summary

The egui typography system provides a layered approach to text rendering:

1. **TextStyle** provides semantic identifiers for different text contexts
2. **FontId** specifies concrete font parameters (size + family)
3. **FontDefinitions** manages actual font file loading and fallback chains
4. The **resolution pattern** bridges semantic styles to concrete fonts
5. The system supports **custom named styles** for application-specific needs
6. Configuration can be expressed in **multiple formats** (code, JSON, YAML)

This design allows for:
- Consistent typography across the UI
- Easy customization of text appearance
- Per-context font optimization
- Internationalization support through fallback fonts
