# Text Rendering Architecture

This document describes egui's text rendering pipeline, covering the multi-stage process from high-level text APIs to low-level glyph rasterization and mesh generation.

---

## 1. Overview

egui uses a multi-stage text rendering pipeline that transforms text strings into textured glyph meshes for GPU rendering:

```
┌─────────────────────────────────────────────────────────────────────┐
│                     Text Rendering Pipeline                         │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌──────┐ │
│  │ High-Level  │───►│   Layout    │───►│   Glyph     │───►│Mesh  │ │
│  │    API      │    │   Engine    │    │Rasterization│    │Gen   │ │
│  └─────────────┘    └─────────────┘    └─────────────┘    └──────┘ │
│       │                  │                  │                  │       │
│       ▼                  ▼                  ▼                  ▼       │
│  RichText/Label    LayoutJob/Galley   Font/Atlas/UV    Triangles    │
│  WidgetText        TextWrapping       Glyph caching    for GPU       │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### Pipeline Stages

1. **High-level API** - RichText, WidgetText for user-facing text styling
2. **Layout Engine** - LayoutJob, Galley for text positioning and line breaking
3. **Font System** - FontData, FontDefinitions, Fonts for font loading and glyph lookup
4. **Glyph Rasterizer** - skrifa/vello_cpu for glyph outline rendering to texture atlas
5. **Tessellation** - Mesh generation for GPU rendering

---

## 2. High-Level Text API

### RichText

`RichText` is the primary API for styled text in egui.

```pseudo-code
class RichText {
    text: String,
    size: Optional<f32>,
    extra_letter_spacing: f32,
    line_height: Optional<f32>,
    family: Optional<FontFamily>,
    text_style: Optional<TextStyle>,
    background_color: Color32,
    text_color: Optional<Color32>,
    code: bool,
    strong: bool,
    weak: bool,
    strikethrough: bool,
    underline: bool,
    italics: bool,
    raised: bool,
}

// === COMMON USAGE ===

// Basic styled text
ui.label(RichText::new("Hello").color(Color32::RED));
ui.label(RichText::new("Bold").strong());
ui.label(RichText::new("Italic").italics());

// Combined styling
ui.label(RichText::new("Styled")
    .color(Color32::BLUE)
    .strong()
    .underline()
    .size(18.0));

// Background and text color
ui.label(RichText::new("Highlighted")
    .background_color(Color32::YELLOW)
    .color(Color32::BLACK));

// Code style
ui.label(RichText::new("let x = 1").code());

// Monospace
ui.label(RichText::new("monospace").font(FontId::monospace(14.0)));
```

### WidgetText (Unified Text API)

`WidgetText` is a unified enum that accepts multiple text input types:

```pseudo-code
enum WidgetText {
    Text(String),                           // Plain string
    RichText(Arc<RichText>),                // Styled text
    LayoutJob(Arc<LayoutJob>),              // Full layout control
    Galley(Arc<Galley>),                    // Pre-laid out text
}

// Any widget accepting text uses impl Into<WidgetText>:
ui.label("plain string");           // -> WidgetText::Text
ui.label(RichText::new("styled"));  // -> WidgetText::RichText
ui.label(LayoutJob::new(...));      // -> WidgetText::LayoutJob
ui.label(galley);                   // -> WidgetText::Galley
```

### Converting to Galley

```pseudo-code
// WidgetText -> Galley conversion
WidgetText.into_galley(ui, wrap_mode, width, fallback_font)
    |
    +-- Build TextWrapping from wrap_mode
    |
    +-- Match on variant:
    |   Text -> LayoutJob::simple_format()
    |   RichText -> RichText::into_layout_job()
    |   LayoutJob -> use as-is
    |   Galley -> return as-is
    |
    +-- ctx.fonts_mut().layout_job(job)
            |
            +-- Check cache (GalleyCache)
            +-- If miss: call layout()
            +-- Return cached/calculated Galley
```

---

## 3. Layout Engine

### Key Data Structures

#### Galley

The `Galley` is the final laid-out text, ready for rendering.

```pseudo-code
class Galley {
    job: Arc<LayoutJob>,           // Original layout job
    rows: Vec<PlacedRow>,          // Rows from top to bottom
    rect: Rect,                    // Bounding rectangle
    mesh_bounds: Rect,             // Tight bounds for culling
    num_vertices: usize,           // Total vertex count
    num_indices: usize,            // Total index count
    pixels_per_point: f32,         // DPI scale factor
    elided: bool,                  // Was text truncated?
    intrinsic_size: Vec2,          // Natural size before wrapping
}

// Access galley properties
Vec2 size = galley.size();
Rect bounds = galley.rect;
float width = galley.rect.width();
float height = galley.rect.height();
bool is_elided = galley.elided;
```

#### PlacedRow

A `PlacedRow` represents a single row of positioned text.

```pseudo-code
class PlacedRow {
    pos: Pos2,                     // Position relative to galley
    row: Arc<Row>,                 // The actual row data
    ends_with_newline: bool,       // Came from \n character?
}
```

#### Row

`Row` contains the actual row data before vertical positioning.

```pseudo-code
class Row {
    glyphs: Vec<Glyph>,            // One per character
    size: Vec2,                    // Logical size
    visuals: RowVisuals,           // Tessellated mesh
}
```

#### Glyph

A `Glyph` represents a single positioned character.

```pseudo-code
class Glyph {
    chr: char,                     // The character
    pos: Pos2,                     // Baseline position
    advance_width: f32,            // Width to next glyph
    line_height: f32,              // Height of this row
    uv_rect: UvRect,               // Texture coordinates
    font_ascent: f32,              // Font ascent
    section_index: u32,            // Which TextFormat applies
    first_vertex: u32,             // Index in mesh
}
```

### LayoutJob

`LayoutJob` is the text layout specification.

```pseudo-code
class LayoutJob {
    text: String,                          // Full text content
    sections: Vec<LayoutSection>,          // Styled sections
    wrap: TextWrapping,                    // Wrapping behavior
    break_on_newline: bool,                // \n creates new row
    halign: Align,                         // Horizontal alignment
    justify: bool,                         // Justify text
    first_row_min_height: f32,             // Minimum first row height
    round_output_to_gui: bool,             // Round to GUI rounding
}

class LayoutSection {
    leading_space: f32,            // Indentation
    byte_range: Range<usize>,      // Range in job.text
    format: TextFormat,            // Formatting applied
}

class TextFormat {
    font_id: FontId,
    extra_letter_spacing: f32,
    line_height: Optional<f32>,
    color: Color32,
    background: Color32,
    expand_bg: f32,
    italics: bool,
    underline: Stroke,
    strikethrough: Stroke,
    valign: Align,
}
```

### TextWrapping

```pseudo-code
class TextWrapping {
    max_width: f32,                        // Wrap at this width
    max_rows: usize,                       // Max rows before elision
    break_anywhere: bool,                  // Allow breaking anywhere
    overflow_character: Optional<char>,    // Elision char (default …)
}

// Common wrapping modes
TextWrapping.no_max_width()         // No wrapping
TextWrapping.wrap_at_width(width)   // Wrap at width
TextWrapping.truncate_at_width(width)  // Elide with ...
```

---

## 4. Font System

### FontData

```pseudo-code
class FontData {
    font: Cow<'static, [u8]>,      // Raw font bytes (TTF/OTF)
    index: u32,                    // Font face index in file
    tweak: FontTweak,              // Visual adjustments
    weight: Optional<u16>,         // Font weight (100-900)
}

class FontTweak {
    scale: f32,                    // Visual scaling
    y_offset_factor: f32,          // Vertical shift (fraction)
    y_offset: f32,                 // Vertical shift (points)
    hinting_override: Optional<bool>,
}
```

### FontDefinitions

```pseudo-code
class FontDefinitions {
    font_data: BTreeMap<String, Arc<FontData>>,  // Named fonts
    families: BTreeMap<FontFamily, Vec<String>>, // Family->fonts mapping
}

// Example structure:
// FontDefinitions {
//     font_data: {
//         "Inter": FontData { ... },
//         "NotoSans": FontData { ... },
//         "JetBrainsMono": FontData { ... },
//     },
//     families: {
//         FontFamily::Proportional => ["Inter", "NotoSans", ...],
//         FontFamily::Monospace => ["JetBrainsMono", ...],
//         FontFamily::Name("serif") => ["NotoSerif", ...],
//     }
// }
```

### FontFamily and FontId

```pseudo-code
enum FontFamily {
    Proportional,                       // Variable-width (default)
    Monospace,                          // Fixed-width
    Name(Arc<str>),                     // Custom named family
}

class FontId {
    size: f32,
    family: FontFamily,

    // Convenience constructors
    static proportional(size: f32) -> FontId
    static monospace(size: f32) -> FontId
    static new(size: f32, family: FontFamily) -> FontId
}

// Usage
FontId body = FontId.proportional(14.0);
FontId code = FontId.monospace(13.0);
FontId custom = FontId.new(16.0, FontFamily::Name("serif".into()));
```

---

## 5. Text Layout Algorithm

### Line Breaking

The line breaking algorithm uses `RowBreakCandidates` to find optimal break points:

```pseudo-code
class RowBreakCandidates {
    space: Optional<usize>,           // Break at space
    cjk: Optional<usize>,             // Break at CJK
    pre_cjk: Optional<usize>,         // Before CJK character
    dash: Optional<usize>,            // Break at dash
    punctuation: Option<usize>,       // Break at punctuation
    any: Option<usize>,               // Break anywhere
}

// Priority for break location (highest to lowest):
// 1. space         - Preferred word break
// 2. cjk           - For CJK text
// 3. pre_cjk       - Before CJK character
// 4. dash          - Hyphenation
// 5. punctuation   - Punctuation break
// 6. any           - Fallback (break anywhere)

function add_glyph_to_break_candidates(index: usize, chr: char) {
    if chr.is_whitespace() && chr != '\u{00A0}' {
        space = index;               // Break at space
    }
    if chr.is_cjk() {
        cjk = index;                 // CJK break point
    }
    if chr == '-' {
        dash = index;                // Hyphenation
    }
    if chr.is_punctuation() {
        punctuation = index;         // Punctuation break
    }
    any = index;                     // Break anywhere

    // CJK-specific: mark position before CJK for break
    if next_char_is_cjk {
        pre_cjk = index;
    }
}
```

### Layout Flow

```
layout() function
    |
    +-- Initialize paragraphs (one per section)
    |
    +-- For each LayoutSection:
    |   |
    |   +-- Get Font from FontFamily
    |   |
    |   +-- Iterate characters in byte_range:
    |   |   |
    |   |   +-- font.glyph_info(chr) -> (FontFaceKey, GlyphInfo)
    |   |   |
    |   |   +-- Apply pair kerning (if applicable)
    |   |   |
    |   |   +-- font_face.allocate_glyph(atlas, metrics, glyph_info, chr, x_pos)
    |   |   |       |
    |   |   |       +-- Rasterize glyph to atlas if not cached
    |   |   |       |
    |   |   |       +-- Return GlyphAllocation with UvRect
    |   |   |
    |   |   +-- Create Glyph with position and UV
    |   |   |
    |   |   +-- Advance cursor_x_px
    |   |
    +-- Calculate intrinsic size (max width, total height)
    |
    +-- Break into rows (handle line wrapping)
    |   |
    |   +-- RowBreakCandidates tracks break points
    |   |
    |   +-- When row exceeds max_width:
    |           Break at best candidate position
    |
    +-- Apply horizontal alignment (LEFT/CENTER/RIGHT)
    |
    +-- Position rows vertically
    |   |
    |   +-- Calculate max row height
    |   |
    |   +-- For each glyph: pos.y = font_ascent + valign_offset
    |   |
    |   +-- tessellate_row() -> create Mesh
    |
    +-- Return Galley with rows and meshes
```

### Horizontal Alignment

```pseudo-code
enum Align {
    LEFT,
    CENTER,
    RIGHT,
}

// Alignment calculation
function apply_halign(row_width: f32, galley_width: f32, halign: Align) -> f32 {
    match halign {
        LEFT => return 0,
        CENTER => return (galley_width - row_width) / 2,
        RIGHT => return galley_width - row_width,
    }
}

// Justification
if (justify && row.is_last_row && !row.ends_with_newline) {
    // Don't justify last row unless it ends with newline
} else if (justify) {
    // Distribute extra space among word gaps
    // (more complex implementation)
}
```

---

## 6. Glyph Rasterization

### FontFace

```pseudo-code
class FontFace {
    name: String,
    font: FontCell,                         // skrifa::FontRef
    tweak: FontTweak,
    location: skrifa::instance::Location,   // Variable font axes
    glyph_info_cache: HashMap<char, GlyphInfo>,
    glyph_alloc_cache: HashMap<GlyphCacheKey, GlyphAllocation>,
}
```

### Subpixel Positioning

egui uses subpixel positioning for improved text rendering quality:

```pseudo-code
enum SubpixelBin { Zero, One, Two, Three }

function SubpixelBin::new(pos: f32) -> (i32, SubpixelBin) {
    // Separate integer and fractional parts
    int_part = floor(pos);
    frac = pos - int_part;

    // Bin fractional part into quarters
    bin = match frac {
        0.0...0.125 => Zero,
        0.125...0.375 => One,
        0.375...0.625 => Two,
        0.625...0.875 => Three,
        0.875...1.0 => Zero,
    };

    return (int_part, bin);
}

// CJK always uses bin 0 to save memory
// Other scripts use 4 bins for subpixel accuracy
```

### Glyph Allocation

```pseudo-code
function FontFace.allocate_glyph(
    atlas: TextureAtlas,
    metrics: FontMetrics,
    glyph_info: GlyphInfo,
    chr: char,
    x_pos: f32
) -> GlyphAllocation {
    // 1. Determine subpixel bin
    let (x_offset, subpixel_bin) = SubpixelBin::new(x_pos);

    // 2. Check cache
    let cache_key = (glyph_info.id, subpixel_bin, x_offset);
    if let Some(alloc) = this.glyph_alloc_cache.get(cache_key) {
        return alloc;
    }

    // 3. Cache miss: rasterize glyph
    return allocate_glyph_uncached(atlas, metrics, glyph_info, x_offset);
}

function allocate_glyph_uncached(
    atlas: TextureAtlas,
    metrics: FontMetrics,
    glyph_info: GlyphInfo,
    x_offset: f32
) -> GlyphAllocation {
    // 1. Get glyph outline from skrifa
    let outline = this.font.outline_glyphs().get(glyph_info.id);

    // 2. Apply hinting if enabled
    // ... hinting logic ...

    // 3. Draw to VelloPen (Bezier path)
    let mut pen = VelloPen::new();
    outline.draw(draw_settings, &mut pen);

    // 4. Rasterize with vello_cpu
    let mut ctx = RenderContext::new(width, height);
    ctx.fill_path(&path);
    ctx.render_to_pixmap(&mut dest);

    // 5. Convert to alpha format
    let alpha_data = alpha_from_coverage.color_from_coverage(dest);

    // 6. Allocate in TextureAtlas
    let uv_rect = atlas.allocate((width, height));

    // 7. Create GlyphAllocation
    return GlyphAllocation {
        uv_rect: uv_rect,
        advance_width: glyph_info.advance_width,
        id: glyph_info.id,
        // ...
    };
}
```

---

## 7. Mesh Generation (Tessellation)

### Row Tessellation

```pseudo-code
function tessellate_row(row: Row, pixels_per_point: f32) -> RowVisuals {
    let mesh = Mesh.new();

    // === BACKGROUND RECTANGLES ===
    if (row.has_background) {
        add_row_backgrounds(&row, &mut mesh);
    }

    // === GLYPH QUADS ===
    for glyph in row.glyphs {
        // Calculate rectangle
        rect = Rect {
            min: glyph.pos + glyph.uv_rect.offset,
            max: rect.min + glyph.uv_rect.size,
        };

        // Calculate UV coordinates
        uv = Rect {
            min: glyph.uv_rect.min / atlas_size,
            max: glyph.uv_rect.max / atlas_size,
        };

        // Apply italics (shear transform)
        if (glyph.section.italics) {
            rect = shear_rect(rect, row.height() * 0.25);
        }

        // Add textured quad to mesh
        mesh.add_rect_with_uv(rect, uv, glyph.color);
    }

    // === UNDERLINES ===
    if (row.has_underline) {
        add_row_hline(&row, RowElement::Underline, &mut mesh);
    }

    // === STRIKETHROUGHS ===
    if (row.has_strikethrough) {
        add_row_hline(&row, RowElement::Strikethrough, &mut mesh);
    }

    return RowVisuals {
        mesh: mesh,
        // ... other fields
    };
}

function shear_rect(rect: Rect, offset: f32) -> Rect {
    // Shear transform for italics
    return Rect {
        min: Pos2 { x: rect.min.x + offset, y: rect.min.y },
        max: Pos2 { x: rect.max.x + offset, y: rect.max.y },
    };
}
```

### Galley Assembly

```pseudo-code
function galley_from_rows(
    rows: Vec<Row>,
    pixels_per_point: f32,
    galley_width: f32
) -> Galley {
    let mut placed_rows = Vec::new();
    let mut total_height = 0;
    let mut max_row_height = 0;

    // === VERTICAL POSITIONING ===
    for (i, row) in rows.iter().enumerate() {
        let row_height = row.size.y;
        let row_pos = Pos2 {
            x: 0,  // Will be adjusted by halign later
            y: total_height,
        };

        // Create placed row
        placed_rows.push(PlacedRow {
            pos: row_pos,
            row: Arc::new(row),
            ends_with_newline: row.ends_with_newline,
        });

        total_height += row_height;
        max_row_height = max(max_row_height, row_height);
    }

    // === HORIZONTAL ALIGNMENT ===
    for placed_row in &mut placed_rows {
        let row_width = placed_row.row.size.x;
        let halign_offset = match galley.halign {
            LEFT => 0,
            CENTER => (galley_width - row_width) / 2,
            RIGHT => galley_width - row_width,
        };
        placed_row.pos.x = halign_offset;
    }

    // === BUILD GALLEY ===
    return Galley {
        job: job,
        rows: placed_rows,
        rect: Rect::from_min_size(Pos2::ZERO, vec2(galley_width, total_height)),
        mesh_bounds: calculate_tight_bounds(&placed_rows),
        num_vertices: total_vertices,
        num_indices: total_indices,
        pixels_per_point: pixels_per_point,
        elided: is_elided,
        intrinsic_size: vec2(galley_width, total_height),
    };
}
```

---

## 8. Complete Text Rendering Pipeline

```
=== STEP 1: HIGH-LEVEL API ===

ui.label(RichText::new("Hello World").color(RED))

1. RichText -> WidgetText::RichText(Arc::new(RichText))


=== STEP 2: GALLEY CONVERSION ===

WidgetText::into_galley(ui, wrap_mode, width, fallback_font)
    |
    +-- RichText.into_layout_job(style, fallback_font, valign)
    |   |
    |   +-- Resolve FontId from text_style
    |   +-- Create TextFormat with color=PLACEHOLDER
    |   +-- Return LayoutJob::single_section(text, format)
    |
    +-- ctx.fonts_mut().layout_job(job)
        |
        +-- GalleyCache::layout(fonts, pixels_per_point, job)
            |
            +-- Compute hash: hash((job, pixels_per_point))
            |
            +-- Check cache for hash
            |
            +-- If miss: layout(fonts, pixels_per_point, job)
                |
                +-- Create paragraphs from sections
                |
                +-- For each section:
                |   for char in text[byte_range]:
                |       font = fonts.font(&format.font_id.family)
                |       (font_id, glyph_info) = font.glyph_info(char)
                |       font_face = fonts.fonts_by_id[font_id]
                |
                |       // Kerning
                |       if last_glyph_id and glyph_id:
                |           cursor_x += font_face.pair_kerning(...)
                |
                |       // Glyph allocation
                |       (glyph_alloc, h_pos_round) =
                |           font_face.allocate_glyph(
                |               atlas, metrics, glyph_info,
                |               char, cursor_x)
                |
                |       // Create Glyph
                |       glyph = Glyph {
                |           chr: char,
                |           pos: pos2(h_pos_round/ppp, NAN),
                |           advance_width: alloc.advance_width/ppp,
                |           uv_rect: alloc.uv_rect,
                |           ...
                |       }
                |
                |       cursor_x += alloc.advance_width_px
                |       last_glyph_id = alloc.id
                |
                +-- Break into rows (line_break function)
                |   Uses RowBreakCandidates for optimal breaks
                |
                +-- Apply horizontal alignment
                |
                +-- galley_from_rows()
                    |
                    +-- Position rows vertically
                    |
                    +-- For each row: tessellate_row()
                        |
                        +-- Create Mesh
                        |
                        +-- tessellate_glyphs()
                        |   for glyph in row.glyphs:
                        |       rect = Rect::from_min_max(
                        |           glyph.pos + uv_rect.offset,
                        |           glyph.pos + uv_rect.offset + uv_rect.size)
                        |       uv = Rect::from_min_max(
                        |           uv_rect.min / atlas_size,
                        |           uv_rect.max / atlas_size)
                        |       mesh.add_rect_with_uv(rect, uv, color)
                        |
                        +-- Add underlines/strikethroughs
                        |
                        +-- Return RowVisuals with mesh
                    |
                    +-- Combine into Galley
                    |
                    +-- Round to pixels if round_output_to_gui
                    |
                    +-- Return Galley


=== STEP 3: RENDERING ===

Painter::galley_blit(galley, pos, color, ...)
    |
    +-- For each placed_row in galley.rows:
    |   |
    |   +-- row_mesh = placed_row.visuals.mesh
    |   |
    |   +-- Transform vertices by (pos + placed_row.pos)
    |   |
    |   +-- Replace PLACEHOLDER color with actual color
    |   |
    +-- Add all triangles to painter's shape list

// GPU renders textured quads from texture atlas
```

---

## 9. Font Atlas

egui uses a dynamic texture atlas for glyph caching:

```pseudo-code
class FontAtlas {
    width: u32,
    height: u32,
    entries: Vec<AtlasEntry>,
    free_rects: Vec<Rect>,
}

class AtlasEntry {
    glyph_chr: char,
    font_face_key: FontFaceKey,
    uv_rect: Rect,
    mesh: Mesh,
}

// Atlas properties:
INITIAL_SIZE: Vec2 = (2048, 32)
MAX_TEXTURE_SIDE: u32 = 4096  // Configurable

// When to expand:
// - Atlas is >80% full
// - New glyph doesn't fit
// - Font options changed

// Caching strategy:
// - CJK: 1 cached version per glyph
// - Other: 4 cached versions (subpixel bins)
```

---

## 10. Cursor and Selection

### Cursor Position

```pseudo-code
class CCursor {
    pub(crate) paragraph: usize,    // Which paragraph
    pub(crate) char_index: usize,   // Which character
    pub(crate) priority: CursorPriority,
}

class Cursor {
    pub ccursor: CCursor,           // Logical position
    pub(crate) byte_offset: usize,  // Byte offset in text
}

// Get cursor from mouse position
function Galley.cursor_from_pos(mouse_pos: Pos2) -> Cursor {
    // Find which row
    // Find which character in row
    // Return cursor
}
```

---

## 11. API Reference Summary

### High-Level

```pseudo-code
// Labels
ui.label(text)
ui.heading(text)
ui.code(text)
ui.small(text)
ui.strong(text)
ui.weak(text)

// RichText styling
RichText::new(text)
    .color(color)
    .background(color)
    .strong()
    .weak()
    .italics()
    .underline()
    .strikethrough()
    .code()
    .size(points)
    .font(font_id)
    .text_style(style)
```

### Layout

```pseudo-code
// Create layout job
LayoutJob job = LayoutJob {
    text: "...",
    sections: vec![...],
    wrap: TextWrapping { max_width: 100.0, .. },
    halign: Align::CENTER,
    justify: true,
    ..Default::default()
};

// Layout to galley
Galley galley = ctx.fonts().layout_job(job);

// Query galley
Vec2 size = galley.size();
float width = galley.rect.width();
bool elided = galley.elided;

// Position text
Pos2 galley_center = rect.center() - galley.size() / 2;
painter.galley(galley_center, galley, color);
```

### Text Queries

```pseudo-code
// Get text dimensions
Vec2 text_size = ctx.fonts().layout_job(...).size;

// Cursor from position
Cursor cursor = galley.cursor_from_pos(mouse_pos);

// Selection
CCursor selection_start = ...;
CCursor selection_end = ...;
// Render selection as highlighted region
```

---

## Key Files Reference

| File | Purpose |
|------|---------|
| `crates/epaint/src/text/mod.rs` | Module exports, TextOptions |
| `crates/epaint/src/text/fonts.rs` | Fonts, FontsImpl, FontDefinitions, FontData |
| `crates/epaint/src/text/font.rs` | FontFace, glyph caching, rasterization |
| `crates/epaint/src/text/text_layout.rs` | layout(), line breaking, tessellation |
| `crates/epaint/src/text/text_layout_types.rs` | Galley, Row, Glyph, LayoutJob, TextFormat |
| `crates/epaint/src/text/cursor.rs` | CCursor, LayoutCursor |
| `crates/egui/src/widget_text.rs` | RichText, WidgetText |

---

## Summary

The text rendering pipeline consists of:

1. **High-level API** - RichText, WidgetText for styling
2. **Layout Engine** - Galley, Row, Glyph for positioning
3. **Font System** - FontData, FontDefinitions, FontFace for font management
4. **Glyph Rasterization** - Atlas caching, subpixel positioning
5. **Tessellation** - Mesh generation for GPU rendering

All stages are cached and optimized for performance, with subpixel text rendering and comprehensive text shaping support.

---

*Document Version: 1.0.0*
*Last Updated: January 2026*