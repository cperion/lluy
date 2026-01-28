# Low-Level Drawing API

This document describes egui's low-level drawing API, covering the Painter interface, shape primitives, stroke/fill system, layer management, tessellation, and mesh generation.

---

## 1. Painter API

The `Painter` struct is the primary interface for low-level drawing operations in egui. All drawing happens through painters, which manage the target layer, clip rectangle, and opacity.

### Painter Structure

```
┌─────────────────────────────────────────────────────────┐
│                      Painter                            │
├─────────────────────────────────────────────────────────┤
│ ctx: Context              // Source of fonts & graphics │
│ pixels_per_point: f32     // DPI scale factor           │
│ layer_id: LayerId         // Target rendering layer     │
│ clip_rect: Rect           // Visible region boundary    │
│ fade_to_color: Option     // Gray-out effect            │
│ opacity_factor: f32       // Global opacity multiplier  │
└─────────────────────────────────────────────────────────┘
```

### How Widgets Access the Painter

```pseudo-code
// In any widget, access the painter via:
Painter painter = ui.painter();

// The painter is scoped to the current UI region
// All coordinates are in SCREEN POINTS (not physical pixels)
```

### Key Painter Methods

```pseudo-code
// === CLIP RECT MANAGEMENT ===

// Create sub-painter with reduced clip rect
Painter sub_painter = painter.with_clip_rect(rect);

// Shrink existing clip rect
Painter shrunk = painter.shrink_clip_rect(amount);

// Get current clip rect
Rect clip = painter.clip_rect();

// === VISIBILITY ===

// Check if visible before drawing
bool visible = painter.is_visible();

// === LAYER ACCESS ===

// Get the target layer
LayerId layer = painter.layer_id();

// === SHAPE ADDITION ===

// Add a single shape, get index for later modification
ShapeIdx idx = painter.add(shape);

// Add multiple shapes at once
void extend(shapes);

// Update a shape by its index
void set(ShapeIdx idx, Shape new_shape);

// === TEXT OPERATIONS ===

// Layout text (returns Galley for positioned text)
Galley galley = painter.layout(
    text: String,
    font_id: FontId,
    color: Color32,
    wrap_width: f32
);

// Paint a pre-laid-out galley
void galley(Pos2 pos, Galley galley, Color32 fallback_color);

// === CONVENIENCE DRAWING ===

// Rectangle with filled interior
void rect_filled(Rect rect, float corner_radius, Color32 color);

// Rectangle with stroke outline
void rect_stroke(
    Rect rect,
    float corner_radius,
    Stroke stroke
);
void rect_stroke_outline(
    Rect rect,
    float corner_radius,
    float stroke_width,
    Color32 color
);

// Circle (filled or stroked)
void circle_filled(Pos2 center, float radius, Color32 color);
void circle_stroke(Pos2 center, float radius, Stroke stroke);

// Line segment between two points
void line_segment([Pos2 p1, Pos2 p2], Stroke stroke);

// Dashed line
void dashed_line(
    Vec<Pos2> points,
    Stroke stroke,
    float dash_length,
    float gap_length
);

// Path (convex polygon)
void convex_polygon(
    Vec<Pos2> vertices,
    Color32 fill,
    Stroke stroke
);

// === TEXT PAINTING ===

// Simple text at position
void text(
    Pos2 pos,
    FontId font_id,
    String text,
    Color32 color
);

// === ADVANCED ===

// Paint arbitrary shapes with color override
void paint_with_override_color(Shape shape, Color32 color);

// Get bounds for clipping
Rect paint_area();
```

---

## 2. Shape Primitives

The `Shape` enum defines all drawable primitives. All coordinates are in screen space (points, not pixels).

### Shape Hierarchy

```
Shape
├── Noop                                    // Empty placeholder
├── Vec(Vec<Shape>)                         // Nested shapes (avoid for performance)
├── Circle(CircleShape)                     // Circle with optional outline
├── Ellipse(EllipseShape)                   // Ellipse
├── LineSegment                             // Single line (2 points)
├── Path(PathShape)                         // Multi-point path
├── Rect(RectShape)                         // Rectangle
├── Text(TextShape)                         // Text render
├── Mesh(Arc<Mesh>)                         // Triangle mesh (images, custom geometry)
├── QuadraticBezier                         // Quadratic curve
├── CubicBezier                             // Cubic curve
└── Callback                                // Backend-specific rendering
```

### Shape Creation Examples

```pseudo-code
// === CIRCLE ===
Shape circle = Shape::circle_filled(center, radius, color);

Shape circle_with_stroke = Shape::circle(
    center,
    radius,
    fill: color,           // Optional fill color
    stroke: Stroke         // Optional outline
);

// === RECTANGLE ===
// Filled rectangle
Shape rect = Shape::rect_filled(
    rect: Rect,
    corner_radius: float,
    fill_color: Color32
);

// Rectangle with outline
Shape rect_with_outline = Shape::rect(
    rect: Rect,
    corner_radius: float,
    fill: Color32,
    stroke: Stroke
);

// Stroke-only (hollow rectangle)
Shape hollow = Shape::rect_stroke(
    rect: Rect,
    corner_radius: float,
    stroke: Stroke
);

// === LINES ===
// Single line segment
Shape line_seg = Shape::line_segment(
    [p1, p2],      // Two points
    stroke: Stroke
);

// Multi-point line (polyline)
Shape multi_line = Shape::line(
    points: Vec<Pos2>,
    stroke: Stroke
);

// Dashed line
Shape dashed = Shape::dashed_line(
    points: Vec<Pos2>,
    stroke: Stroke,
    dash_len: float,
    gap_len: float
);

// === PATH ===
Shape path = Shape::convex_polygon(
    vertices: Vec<Pos2>,
    fill: Color32,        // Fill color
    stroke: Stroke        // Outline
);

// === TEXT ===
// Text requires layout first
Galley galley = fonts.layout(text, font_id, color, wrap_width);
Shape text = Shape::galley(
    pos: Pos2,
    galley: Galley,
    fallback_color: Color32
);

// === MESH ===
Mesh mesh = Mesh.with_texture(texture_id);
mesh.add_rect_with_uv(rect, uv_rect, tint);
Shape mesh_shape = Shape::mesh(mesh);

// === BEZIER CURVES ===
Shape quad = Shape::quadratic_bezier(
    [p0, p1, p2],      // Control points
    stroke: Stroke
);

Shape cubic = Shape::cubic_bezier(
    [p0, p1, p2, p3],  // Control points
    stroke: Stroke
);
```

### Shape Transformations

```pseudo-code
// Shapes support in-place transformation
shape.translate(delta: Vec2);           // Move by Vec2
shape.scale(factor: float);             // Scale uniformly
shape.transform(transform: TSTransform); // Apply transform
```

---

## 3. Stroke/Fill System

### Stroke Structure

```
┌─────────────────────────────────────────────────────────┐
│                      Stroke                             │
├─────────────────────────────────────────────────────────┤
│ width: f32          // Line thickness in points         │
│ color: Color32      // sRGBA with premultiplied alpha   │
└─────────────────────────────────────────────────────────┘

Constants:
  Stroke.NONE = { width: 0, color: TRANSPARENT }
  Stroke::new(width: f32, color: Color32)
```

### PathStroke (for multi-point paths)

```
┌─────────────────────────────────────────────────────────┐
│                   PathStroke                            │
├─────────────────────────────────────────────────────────┤
│ width: f32          // Stroke thickness                 │
│ color: ColorMode    // Solid color OR UV function       │
│ kind: StrokeKind    // Inside/Middle/Outside            │
└─────────────────────────────────────────────────────────┘
```

### StrokeKind Options

```pseudo-code
enum StrokeKind {
    Inside,   // Stroke entirely inside shape boundary
    Middle,   // Half inside, half outside (default)
    Outside   // Stroke entirely outside shape boundary
}
```

### Usage Patterns

```pseudo-code
// Simple solid stroke
Stroke stroke = Stroke.new(2.0, Color32::BLACK);

// From tuple (shorthand)
Stroke stroke = (1.5, Color32::RED);

// Stroke.NONE for no outline
painter.rect_filled(rect, radius, fill_color);
painter.rect_stroke(rect, radius, Stroke.NONE);  // No stroke

// For paths with texture/color function
PathStroke textured = PathStroke.new_uv(width, callback_function);
```

### Color Types

```pseudo-code
// Color32: sRGBA with premultiplied alpha
// Used for: fills, strokes, text

// Construction
Color32.from_rgb(r, g, b)                    // Opaque
Color32.from_rgba(r, g, b, a)                // With alpha
Color32.from_gray(lightness)                 // Grayscale
Color32.from_additive_luminance(value)       // Additive (glow effects)

// ColorMode: For path strokes
enum ColorMode {
    Solid(color: Color32),           // Single solid color
    UV(callback: fn(Pos2) -> Color32) // Color from position function
}
```

---

## 4. Layer System

Layers control z-ordering and grouping of painted content.

### Layer Order (Bottom to Top)

```
Order.Background   // Background elements (panels, windows)
Order.Middle       // Normal UI (default for most widgets)
Order.Foreground   // Popups, menus, tooltips, combo boxes
Order.Tooltip      // Tooltips (floating above all)
Order.Debug        // Debug overlays (always on top)
```

### LayerId Structure

```
┌─────────────────────────────────────────────────────────┐
│                     LayerId                             │
├─────────────────────────────────────────────────────────┤
│ order: Order        // Z-order category                 │
│ id: Id              // Unique identifier within order   │
└─────────────────────────────────────────────────────────┘

// Pre-defined layer IDs
LayerId background = LayerId.background();
LayerId debug = LayerId.debug();
```

### Layer Hierarchy

```
GraphicLayers (container)
└── [Order::COUNT] layers (one per Order value)
    └── IdMap<LayerId, PaintList>
        └── PaintList (ordered shapes with clip rects)
            └── Vec<ClippedShape>
                ├── clip_rect: Rect
                └── shape: Shape
```

### Working with Layers

```pseudo-code
// === CREATING LAYER IDS ===

LayerId background = LayerId.background();
LayerId debug = LayerId.debug();
LayerId custom = LayerId.new(Order::Foreground, Id::new("my_layer"));

// === CREATING PAINTER ON SPECIFIC LAYER ===

Painter layer_painter = ctx.painter().with_layer_id(custom);

// === ACCESSING LAYER SHAPES ===

ctx.graphics(|g| {
    PaintList list = g.entry(layer_id);
    // Iterate shapes
    for shape in list.shapes() {
        // Process shape
    }
});

// === LAYER TRANSFORMATIONS ===

// Extract shapes from area order
Vec<ClippedShape> shapes = ctx.graphics().drain(
    area_order,
    to_global: bool  // Transform to global coordinates
);
```

### ShapeIdx (Shape Index)

```pseudo-code
// Shapes can be stored and referenced for later modification
ShapeIdx idx = painter.add(initial_shape);

// Later: update the shape
painter.set(idx, modified_shape);

// Useful for:
// - Cursor blinking (update shape each frame)
// - Animation (update position/color over time)
// - Debug overlays (toggle visibility)
```

---

## 5. Transformations & Anti-Aliasing

### Tessellator

The `Tessellator` converts high-level shapes into triangle meshes for GPU rendering.

```pseudo-code
Tessellator tessellator = Tessellator.new(
    pixels_per_point: f32,       // DPI scale
    options: TessellationOptions,
    font_tex_size: Vec2,         // Font atlas dimensions
    prepared_discs               // Pre-rasterized circles
);

void tessellate_clipped_shape(ClippedShape, out_primitives);
void tessellate_shape(Shape, out_mesh);
```

### TessellationOptions

```
┌─────────────────────────────────────────────────────────┐
│                 TessellationOptions                     │
├─────────────────────────────────────────────────────────┤
│ feathering: bool              // Anti-aliasing enabled  │
│ feathering_size_in_pixels: f32// AA edge width (def=1) │
│ coarse_tessellation_culling: bool                      │
│ prerasterized_discs: bool     // Use pre-made circles  │
│ round_text_to_pixels: bool    // Snap text to grid     │
│ round_line_segments_to_pixels:// Snap lines to grid    │
│ round_rects_to_pixels: bool   // Snap rects to grid    │
│ bezier_tolerance: f32         // Curve flattening      │
└─────────────────────────────────────────────────────────┘
```

### Anti-Aliasing via Feathering

```pseudo-code
// Feathering creates a gradient from opaque to transparent
// at shape edges, creating smooth anti-aliased appearance

// When feathering is enabled:
// 1. Shapes are slightly larger than their bounds
// 2. Edge pixels fade from opaque to transparent
// 3. Result: smooth, subpixel-accurate edges

// Feathering size controls edge softness
// Smaller = crisper edges, larger = softer edges

// Thin line optimization:
// Lines narrower than feathering_size are rendered
// with reduced opacity instead of making them thinner
```

### Path Tessellation

```pseudo-code
// Internal path representation during tessellation
struct PathPoint {
    pos: Pos2              // Vertex position
    normal: Vec2           // Edge normal (for AA)
}

// Path types
enum PathType {
    Open,    // Open path (line)
    Closed   // Closed path (polygon)
}

// Tessellation produces:
// - Fill triangles (for filled areas)
// - Stroke triangles (for outlined paths)
// - Feathering triangles (for anti-aliased edges)
```

### Circle Tessellation (Precomputed)

```pseudo-code
// Precomputed vertex arrays for circles by size:
CIRCLE_8   - radius <= 2.0
CIRCLE_16  - radius <= 5.0
CIRCLE_32  - radius < 18.0
CIRCLE_64  - radius < 50.0
CIRCLE_128 - larger radii

// Using prerasterized_discs improves performance
// for small-to-medium circles
```

---

## 6. Clipping System

Clipping restricts drawing to a specific rectangular region.

### Clipping Architecture

```
┌─────────────────────────────────────────────────────────┐
│                   Clipping Flow                         │
├─────────────────────────────────────────────────────────┤
│                                                 │
│  Shape + ClipRect ──► Tessellator ──► ClippedPrimitive │
│      (high-level)        (AA + clip)         (low-level)│
└─────────────────────────────────────────────────────────┘

ClippedPrimitive
├── clip_rect: Rect           // Final clipping rectangle
└── primitive: Primitive
    ├── Mesh(triangles)
    └── Callback(render_fn)
```

### Painter Clipping

```pseudo-code
// === CREATING CLIPPED PAINTER ===

// Create painter with reduced clip rect
Painter clipped = painter.with_clip_rect(region);

// Intersection clip (shrink existing)
clipped.shrink_clip_rect(new_region);

// === DIRECT CLIP RECT ACCESS ===

Rect current = painter.clip_rect();
painter.set_clip_rect(rect);

// === CHECKING VISIBILITY ===

if (!painter.is_rect_visible(rect)) {
    return;  // Skip drawing outside clip
}
```

### Clipping at Tessellation Level

```pseudo-code
// Tessellator operates with a clip rect for culling
tessellator.set_clip_rect(clip_rect);

// Culling optimization: skip shapes outside clip
if (shape.visual_bounding_rect().intersects(clip_rect)) {
    tessellate_shape(shape, out_mesh);
}
// Else: skip, shape is outside visible area
```

### Clip Rect Rules

```pseudo-code
// Clip rects are always intersected (never expanded)
parent_clip_rect = painter.clip_rect()
child_clip_rect = parent_clip_rect.intersect(requested_rect)

// Empty/nan clip rects are ignored
if (clip_rect.is_empty() || clip_rect.has_nan()) {
    // No clipping
}
```

---

## 7. Mesh (Final Rendering Primitive)

The `Mesh` is the output of tessellation - triangles ready for GPU rendering.

### Mesh Structure

```
┌─────────────────────────────────────────────────────────┐
│                       Mesh                              │
├─────────────────────────────────────────────────────────┤
│ vertices: Vec<Vertex>      // Triangle vertices         │
│ indices: Vec<u32>          // Triangle indices (3 per)  │
│ texture_id: TextureId      // Texture to bind           │
└─────────────────────────────────────────────────────────┘

Vertex
├── pos: Pos2     // Screen position (points)
├── uv: Pos2      // Texture coordinates (0-1 normalized)
└── color: Color32 // sRGBA with premultiplied alpha
```

### Mesh Operations

```pseudo-code
// === CREATION ===

// Create empty mesh (colored, no texture)
Mesh mesh = Mesh.new();

// Create mesh with texture
Mesh mesh = Mesh.with_texture(texture_id);

// === VERTEX ADDITION ===

// Add colored vertex (no texture)
mesh.colored_vertex(pos: Pos2, color: Color32);

// Add textured vertex
mesh.textured_vertex(pos: Pos2, uv: Pos2, color: Color32);

// === RECTANGLE ADDITION ===

// Textured rectangle (for images)
mesh.add_rect_with_uv(
    rect: Rect,
    uv_rect: Rect,      // Texture coordinates
    tint: Color32       // Color tint (white = no tint)
);

// === TRIANGLE ADDITION ===

mesh.add_triangle(a_idx: u32, b_idx: u32, c_idx: u32);

// === MESH COMBINATION ===

// Append another mesh (must have same texture_id)
mesh.append(other_mesh: Mesh);

// === TRANSFORMATIONS ===

mesh.translate(delta: Vec2);
mesh.transform(transform: TSTransform);
mesh.rotate(rotation: float, origin: Pos2);

// === UTILITY ===

// Get vertex count
int num_vertices = mesh.num_vertices();

// Get index count
int num_indices = mesh.num_indices();

// Clear mesh
mesh.clear();

// 16-bit index split (for APIs with limited index precision)
Vec<Mesh16> split = mesh.split_to_u16();
```

### Primitive (Render Command)

```
┌─────────────────────────────────────────────────────────┐
│                     Primitive                           │
├─────────────────────────────────────────────────────────┤
│ Mesh: Mesh                    // Colored triangles      │
│ Callback: RenderCallbackFn    // Custom GPU rendering   │
└─────────────────────────────────────────────────────────┘
```

---

## 8. Rectangle Shape Detail

### RectShape Structure

```
┌─────────────────────────────────────────────────────────┐
│                    RectShape                            │
├─────────────────────────────────────────────────────────┤
│ rect: Rect              // Bounding rectangle           │
│ corner_radius: f32      // Corner roundness             │
│ fill: Color32           // Interior fill color          │
│ stroke: Stroke          // Border outline               │
└─────────────────────────────────────────────────────────┘
```

### Corner Radius Handling

```pseudo-code
// Special corner radius values
corner_radius = 0        // Sharp corners
corner_radius >= min(rect.width(), rect.height()) / 2
                        // Full circle/semicircle

// Rounding modes
if (width == height && corner_radius >= width / 2) {
    // Circle
} else {
    // Rounded rectangle
}
```

### Painting Rectangles

```pseudo-code
// Filled rectangle (no stroke)
painter.rect_filled(rect, radius, color);

// Stroke outline only
painter.rect_stroke(rect, radius, stroke);

// Filled with stroke
painter.rect(rect, radius, fill, stroke);

// With different stroke alignment
painter.rect_stroke_outline(
    rect,
    radius,
    outer: bool,         // Stroke outside, inside, or centered
    stroke_width: float,
    color: Color32
);
```

---

## 9. Complete Drawing Example

```pseudo-code
// === COMPLETE WIDGET DRAWING PATTERN ===

function draw_custom_widget(ui, rect: Rect): Response {
    // Allocate space and get response
    Response response = ui.allocate_response(
        size: vec2(100, 40),
        sense: Sense.click()
    );

    // Get painter scoped to widget area
    Painter painter = ui.painter().with_clip_rect(rect);

    if (!painter.is_visible()) return response;

    // Get current style for theming
    Style style = ui.style();
    Visuals visuals = style.interact(response);
    Spacing spacing = style.spacing;

    // Draw background with state-aware color
    painter.rect_filled(
        rect.shrink(spacing.button_padding),
        visuals.corner_radius,
        visuals.weak_bg_fill
    );

    // Draw border with state-aware stroke
    painter.rect_stroke(
        rect.shrink(spacing.button_padding),
        visuals.corner_radius,
        visuals.bg_stroke
    );

    // Draw decorative circle
    painter.circle_filled(
        rect.center().sub(vec2(30, 0)),
        15.0,
        Color32::RED
    );

    // Draw text with layout
    Galley galley = painter.layout(
        text: "Click Me",
        font_id: FontId::proportional(14.0),
        color: visuals.fg_stroke.color,
        wrap_width: rect.width() - 60.0
    );

    // Position text
    Pos2 text_pos = rect.center().sub(galley.size().scale(0.5));
    painter.galley(text_pos, galley, Color32::WHITE);

    // Draw lines (decorative)
    painter.line_segment(
        [rect.left_bottom().add(vec2(0, 1)),
         rect.right_bottom().add(vec2(0, 1))],
        Stroke.new(1.0, Color32::BLACK)
    );

    return response;
}

// === ALTERNATIVE: USING SHAPE ENUM DIRECTLY ===

function draw_with_shapes(ui, rect: Rect): Response {
    Response response = ui.allocate_response(rect.size(), Sense.click());
    Painter painter = ui.painter().with_clip_rect(rect);

    if (!painter.is_visible()) return response;

    // Build shape directly
    Vec<Shape> shapes = Vec::new();

    // Background
    shapes.push(Shape::rect_filled(
        rect,
        4.0,
        Color32::from_gray(40)
    ));

    // Border
    shapes.push(Shape::rect_stroke(
        rect,
        4.0,
        Stroke.new(1.0, Color32::from_gray(100))
    ));

    // Circle
    shapes.push(Shape::circle_filled(
        rect.center(),
        20.0,
        Color32::BLUE
    ));

    // Add all shapes at once
    painter.extend(shapes);

    return response;
}
```

---

## 10. Coordinate System

### Screen Points vs Pixels

```pseudo-code
// All Painter coordinates are in SCREEN POINTS
// Physical pixels = points * pixels_per_point

pixels_per_point = native_dpi / 96.0

// Example: 96 DPI display
pixels_per_point = 1.0  // 1 point = 1 pixel

// Example: 192 DPI display (Retina)
pixels_per_point = 2.0  // 1 point = 2 pixels
```

### Position Types

```pseudo-code
// Pos2: 2D position
Pos2 { x: f32, y: f32 }

// Vec2: 2D vector (same data, different meaning)
Vec2 { x: f32, y: f32 }

// Rect: Axis-aligned rectangle
Rect {
    min: Pos2,  // Top-left (in GUI coordinates, Y points down)
    max: Pos2   // Bottom-right
}

// Common position helpers
Pos2::ZERO                    // (0, 0)
Pos2::new(x, y)
pos.to_vec2()                 // Convert to Vec2
vec2.to_pos2()                // Convert to Pos2

// Rect helpers
Rect::from_min_max(min, max)
Rect::from_min_size(min, size)
Rect::from_center_size(center, size)
rect.center()
rect.width()
rect.height()
rect.shrink(amount)           // Shrink from all sides
rect.expand(amount)           // Expand from all sides
```

### Y-Axis Direction

```pseudo-code
// GUI coordinates: Y points DOWN (screen coordinates)
// (0, 0) is top-left corner

// Mathematical coordinates: Y points UP
// This matches how text flows in documents

// Conversion
screen_y = rect_height - math_y
math_y = rect_height - screen_y
```

---

## Key Files Reference

| Component | File |
|-----------|------|
| Painter | `crates/egui/src/painter.rs` |
| Layers | `crates/egui/src/layers.rs` |
| Shape Enum | `crates/epaint/src/shapes/shape.rs` |
| RectShape | `crates/epaint/src/shapes/rect_shape.rs` |
| CircleShape | `crates/epaint/src/shapes/circle_shape.rs` |
| PathShape | `crates/epaint/src/shapes/path_shape.rs` |
| TextShape | `crates/epaint/src/shapes/text_shape.rs` |
| Stroke | `crates/epaint/src/stroke.rs` |
| Mesh | `crates/epaint/src/mesh.rs` |
| Tessellator | `crates/epaint/src/tessellator.rs` |

---

*Document Version: 1.0.0*
*Last Updated: January 2026*