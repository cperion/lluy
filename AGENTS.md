# AGENTS - Llui Development Guide

## Build, Lint & Test Commands

```bash
# Main commands
make                    # Build all dependencies and run llay tests
make help               # Show all available targets

# Dependency management
make deps               # Initialize/update git submodules (llay, egui)

# Build targets
make llay               # Build llay reference library and golden files
make build              # Alias for make llay

# Testing
make test               # Run llay test suite (luajit tests/run.lua)
make llay-test          # Alias for make test

# Run single test file
luajit deps/llay/tests/test_layout.lua    # Run specific test
luajit deps/llay/tests/test_sizing.lua    # Run specific test

# Llui Demos
make llui-demo-raylib   # Run Llui Raylib demo (demo-raylib/)
make llui-demo-love2d   # Run Llui Love2D demo (demo-love2d/)

# Llay Demos (from deps/llay)
make llay-demo-raylib   # Run Llay Raylib workspace demo
make llay-demo-love2d   # Run Llay Love2D demo (requires love package)

# Aliases
make demo               # Alias for llay-demo-raylib

# Cleanup
make clean              # Remove all build artifacts
```

## Project Overview

Llui is a high-level UI framework built on the Llay layout engine for LuaJIT. It provides ergonomic, immediate-mode UI widgets following the "Lua-as-C" discipline for performance while maintaining declarative APIs for ergonomics.

**Architecture**:
- Core: Llay layout engine (C-like, data-oriented)
- Framework: Llui widgets and rendering (Lua-based, immediate mode)
- Backend: Raylib for rendering input (via _G.raylib global)

**Structure**:
```
llui/
├── init.lua              # Main entry point (init, begin_frame, end_frame)
├── backend/raylib.lua    # Raylib rendering backend
├── renderer.lua          # Command renderer (rectangles, text, borders)
├── interact.lua          # Interaction state (hover, active, clicked)
├── id.lua                # Widget ID system (prefix, label, counter)
├── memory.lua            # Frame & persistent state storage
├── round.lua             # FFI-based integer rounding utilities
├── style.lua             # Drawing style helpers
├── design/
│   ├── palette.lua       # Color primitives
│   └── theme.lua         # Theme system (spacing, visuals, text styles)
└── widgets/
    ├── init.lua          # Widget loader (auto-includes all widgets)
    ├── button.lua        # Button widget
    ├── checkbox.lua      # Checkbox widget
    ├── slider.lua        # Slider widget
    ├── text_edit.lua     # Text input widget
    └── ...               # Other widgets
├── demo-raylib/          # Llui Raylib demo (multiwindow gallery)
└── demo-love2d/          # Llui Love2D demo (multiwindow gallery)
```

## Code Style Guidelines

### Module Pattern

All modules use the standard Lua module pattern:

```lua
local M = {}
-- ... module implementation ...
return M
```

### Imports

```lua
-- Standard internal imports
local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")
local memory = require("llui.memory")

-- FFI for performance-critical code
local ffi = require("ffi")

-- External backend (via global)
local raylib = _G.raylib
```

Never import from absolute paths - use the module system. The main entry point sets up package.path.

### Naming Conventions

- **Modules**: lowercase files: `button.lua`, `interact.lua`
- **Functions**: snake_case: `begin_frame()`, `get_state()`
- **Constants**: UPPER_CASE: `local MAX_ELEMENTS = 1000`
- **Enums**: PascalCase tables: `States.Noninteractive`, `AlignY.CENTER`
- **Variables**: snake_case: `local clicked = false`, `local is_open = true`
- **Private module members**: underscore prefix: `_counters`, `_separator`

### Formatting

- Indentation: 4 spaces
- No trailing whitespace
- Line length: ~100-120 characters preferred
- Empty lines between functions: 1 blank line
- Section comments: `-- Section Name` (double hyphen, space, Title Case)

### Function Signatures

```lua
-- Required params first, options table last
function M.button(text, options)
    options = options or {}
    local id = id_sys.get("btn", text, options.id)
    -- ...
end

-- Options use sensible defaults
function M.slider(value, min, max, width, options)
    options = options or {}
    width = width or theme.spacing.slider_width
    local enabled = (options.enabled ~= false)
    -- ...
end
```

### Widget Pattern

All widgets follow this pattern:

```lua
local llay = require("init")
local theme = require("llui.design.theme")
local interact = require("llui.interact")
local id_sys = require("llui.id")

local M = {}

function M.widget_name(params, options)
    options = options or {}
    
    -- Get unique ID
    local id = id_sys.get("prefix", label, options.id)
    
    -- Get interaction state
    local resp = interact.response(id.id, options)
    local visuals = theme.interact(resp)
    
    -- Build llay element
    llay.Element({
        id = id,
        -- ... layout properties ...
    }, function()
        -- ... children ...
    end)
    
    -- Return state value or boolean
    return some_value
end

return M
```

### ID System

```lua
-- Auto-generated ID (sequential counter)
local id = id_sys.get("btn", nil, nil)

-- ID from label (hash-based)
local id = id_sys.get("btn", "Submit", nil)

-- Explicit ID override
local id = id_sys.get("btn", nil, "my_custom_id")

-- ID from "Label##Custom" format (auto-extracted)
local id = id_sys.get("btn", "ButtonLabel##unique_id", nil)
```

### State Management

```lua
-- Persistent state (across frames)
local is_open = memory.get_state(id.id, false)
memory.set_state(id.id, new_value)

-- Toggle helper
local is_open = memory.toggle_state(id.id, false)

-- Frame-local state (managed by id system)
-- Automatically cleared each frame via id_sys.begin_frame()
```

### Options Table Pattern

```lua
options = options or {}
local id = options.id
local enabled = (options.enabled ~= false)
local width = options.width or "FIT"
local height = options.height or "FIT"
```

### Color Representation

Colors are tables with 4 elements: `{r, g, b, a}` (0-255 range)

```lua
local white = {255, 255, 255, 255}
local red = {255, 0, 0, 255}
local transparent = {255, 255, 255, 0}

-- Access theme colors
local bg = theme.visuals.colors.bg_fill.primary
local text_color = theme.visuals.colors.fg_stroke.text.primary
```

### Error Handling

- Minimal error checking in hot paths
- Use sensible defaults for nil values
- No explicit error strings in widget code
- Assumes valid inputs (validation done by user)

```lua
-- Always guard against nil options
options = options or {}

-- Use short-circuit for false defaults
local enabled = (options.enabled ~= false)

-- Default fallbacks
local width = options.width or "GROW"
local padding = options.padding or 8
```

### Type Safety

Lua is dynamically typed - no explicit type annotations. Validate types only where critical:

```lua
-- Critical checks (rare in this codebase)
if type(callback) ~= "function" then
    return
end
```

### Performance Guidelines

- Use FFI for numeric operations (see `round.lua`)
- Cache layout lookups: `local s = theme.spacing`
- Local-bind hot functions: `local math_max = math.max`
- Avoid table creation in nested loops
- Reuse FFI structs where possible

### Drawing with llay.Element

```lua
llay.Element({
    id = id,
    backgroundColor = visuals.bg_fill,
    cornerRadius = visuals.corner_radius,
    border = {
        width = visuals.bg_stroke.width,
        color = visuals.bg_stroke.color
    },
    layout = {
        padding = {8, 4, 8, 4},  -- left, top, right, bottom
        sizing = { width = "FIT", height = "FIT" },
        layoutDirection = llay.LayoutDirection.LEFT_TO_RIGHT,
        childGap = 8,
        childAlignment = { x = llay.AlignX.LEFT, y = llay.AlignY.CENTER }
    }
}, function()
    -- Children elements
    llay.Text(text, { color = textColor, fontSize = 13 })
end)
```

### Custom Drawing with llay.Custom

```lua
llay.Custom({
    id = llay.ID_LOCAL("custom_draw"),
    layout = { sizing = { width = "GROW", height = "GROW" } }
}, function(rect, painter)
    -- rect = {x, y, width, height}
    painter.rect({x=0, y=0, width=100, height=50}, color, radius)
    painter.text({x=10, y=10}, "Text", 20, color)
    painter.circle({x=50, y=50}, radius, color)
end)
```

### Theme Access Patterns

```lua
-- Spacing tokens
local s = theme.spacing
local interactive_size = s.interact_size.minimum
local button_pad = s.button_padding.medium

-- Visual tokens
local visuals = theme.interact(response)
local bg = visuals.bg_fill
local stroke = visuals.bg_stroke

-- Text styles
local text_config = theme.text_styles.body
local font_size = text_config.size
local font_weight = text_config.weight

-- Direct color access
local primary_color = theme.visuals.colors.fg_stroke.text.primary
```

## Testing

Llui's layout core is tested via the llay dependency. Run llay tests:

```bash
cd deps/llay
luajit tests/run.lua

# Run single test
luajit tests/test_layout.lua
```

No unit tests currently in llui/ directory - testing is done manually via demos.

## Commit Guidelines

Use descriptive commit messages:

```
feat(widgets): add color picker widget
fix(slider): clamp values to min/max range
refactor(theme): unify color access patterns
docs(AGENTS): add testing section
```

## Demo Applications

Reference `demo-raylib/main.lua` or `demo-love2d/main.lua` for widget usage examples and patterns. The gallery demonstrates all available widgets and is a valuable reference for:
- Widget instantiations
- State management patterns
- Layout nesting examples
- Theme color usage
- Custom drawing with llui.Custom
