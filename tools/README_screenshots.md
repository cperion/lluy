# Llui Screenshot Generator

Automated screenshot generation for Llui widgets. Capture UI components in different states for documentation, visual regression testing, and debugging.

## Features

- **Headless Rendering**: Renders to offscreen texture without displaying a window
- **Element Targeting**: Capture specific widgets by ID or capture entire frames
- **Automatic Cropping**: Crops screenshots to element bounding boxes with configurable padding
- **Batch Processing**: Define scenarios with multiple states and capture them all at once
- **Theme Support**: Capture widgets in different themes (light/dark, different styles)

## Quick Start

```lua
local screenshot = require("tools.screenshot")
local widgets = require("llui.widgets")

-- Initialize
screenshot.configure({
    width = 600,
    height = 400,
    output_dir = "screenshots",
    padding = 6
})

screenshot.init("fonts/Inter-Variable.ttf")

-- Capture a widget
screenshot.begin_frame()
widgets.button("Click Me", { id = "my_button" })
local cmds = screenshot.end_frame()

-- Save full frame
screenshot.capture_full("button_full")

-- Save just the button (auto-cropped)
local btn_id = id_sys.get("btn", "Click Me", "my_button").id
screenshot.capture_element(btn_id, "button_cropped")
```

## API Reference

### Configuration

```lua
screenshot.configure({
    width = 800,          -- Canvas width
    height = 600,         -- Canvas height
    output_dir = "shots", -- Output directory
    padding = 4           -- Padding around cropped elements
})
```

### Frame Management

```lua
-- Start a new frame
screenshot.begin_frame()

-- Render your UI...
widgets.button("Test", { id = "btn" })

-- End frame and get render commands
local cmds = screenshot.end_frame()
```

### Capture Methods

```lua
-- Capture full frame
screenshot.capture_full("filename")

-- Capture specific element by ID
screenshot.capture_element(element_id, "filename")

-- Capture specific bounds
screenshot.capture_bounds({x, y, width, height}, "filename")
```

### Element Discovery

```lua
-- Find specific element bounds
local bounds = screenshot.find_element_bounds(cmds, element_id)

-- Find all elements
local all_elements = screenshot.find_all_elements(cmds)
-- Returns: { [id] = {x, y, width, height}, ... }
```

### Scenario API

For reusable capture scenarios:

```lua
local scenario = screenshot.scenario("button_states", {
    state = { clicked = false },
    render = function(state)
        widgets.button("Button", { id = "btn" })
    end
})

-- Capture full scenario
screenshot.begin_frame()
scenario.render(scenario.state)
screenshot.end_frame()
screenshot.capture_full("buttons")

-- Capture specific element
screenshot.begin_frame()
scenario.render(scenario.state)
screenshot.end_frame()
local element_id = id_sys.get("btn", nil, "btn").id
screenshot.capture_element(element_id, "button_cropped")
```

## Tools

### `tools/capture_widget_states.lua`

Comprehensive capture of all widget states:

```bash
cd tools
luajit capture_widget_states.lua
```

Generates screenshots in `screenshots/widget_states/`:
- `button_normal.png` / `button_disabled.png`
- `checkbox_checked.png` / `checkbox_unchecked.png`
- `toggle_on.png` / `toggle_off.png`
- `slider_0.png` / `slider_50.png` / `slider_100.png`
- And more...

### `tools/screenshot_demo.lua`

Simple demonstration of the API:

```bash
cd tools
luajit screenshot_demo.lua
```

## Use Cases

### Documentation
Generate consistent images for documentation:

```lua
local doc_scenarios = {
    { name = "button", states = {"normal", "hover", "pressed", "disabled"} },
    { name = "checkbox", states = {"checked", "unchecked"} },
}
```

### Visual Regression Testing
Compare screenshots between versions:

```bash
# Generate baseline
luajit capture_widget_states.lua
mv screenshots/widget_states screenshots/baseline

# Generate current
luajit capture_widget_states.lua
mv screenshots/widget_states screenshots/current

# Compare with ImageMagick
cd screenshots
for img in baseline/*.png; do
    compare "$img" "current/$(basename $img)" "diff/$(basename $img)"
done
```

### Component Debugging
Generate component images to inspect rendering:

```lua
-- Capture all elements in a complex layout
local cmds = screenshot.end_frame()
local elements = screenshot.find_all_elements(cmds)

for id, bounds in pairs(elements) do
    screenshot.capture_bounds(bounds, "debug_element_" .. id)
end
```

## Technical Details

### How It Works

1. **Offscreen Rendering**: Uses Raylib's `LoadRenderTexture()` to render to a texture instead of the screen
2. **Element Tracking**: Extracts bounding boxes from llay's render command output
3. **Image Processing**: Uses Raylib's image functions to crop and save PNG files
4. **No Window Required**: Raylib is initialized with `FLAG_WINDOW_HIDDEN` for headless operation

### File Structure

```
tools/
├── screenshot.lua              # Main module
├── screenshot_demo.lua         # Simple demo
├── capture_widget_states.lua   # Comprehensive capture
└── screenshot_generator.lua    # Advanced scenario API
```

### Output Structure

```
screenshots/
├── widget_states/
│   ├── button_normal.png
│   ├── button_disabled.png
│   ├── checkbox_checked.png
│   └── ...
└── custom/
    └── your_screenshots.png
```

## Requirements

- LuaJIT
- Raylib FFI binding (`rl` global)
- Llui and its dependencies

## Tips

1. **Use IDs**: Always assign IDs to widgets you want to capture individually
2. **Padding**: Adjust `padding` config to add breathing room around elements
3. **Canvas Size**: Set canvas size large enough for your widgets
4. **Theme Testing**: Switch themes between captures to document all variants
5. **Batch Mode**: Use the scenario API for complex, repeatable captures

## Limitations

- Cannot capture hover/pressed states (no mouse interaction in headless mode)
- Animations are captured at current frame state only
- Some effects may differ between offscreen and onscreen rendering
