# Llui/Llay Refactor Plan (Complexity Reduction)

Audience: an AI coding agent working in this repo.

Goal: reduce complexity and cognitive load while preserving behavior. Prefer deleting code to moving it. Make the interaction model explicit and boring.

This document is intentionally detailed and can be executed in multiple passes. Each pass should land as a small, working step with tests/verification.

---

## 0) Ground Rules / Invariants (Do Not Break)

1. Immediate-mode contract: input is interpreted using **previous frame geometry** (last completed layout).
2. Z-order contract: **higher zIndex renders later (on top) and hit-tests first**.
3. Capture contract (llui): when an element is active (captured), it receives drag/release even if pointer leaves it.
4. Hover bubbling: parent containers should be considered hovered when a child is under the pointer.
5. Widgets must not rely on `llay._core.*` directly once the new interfaces exist.
6. No new “framework” layer; keep modules deep and interfaces small.

---

## 1) Current State (What Exists Today)

### Where complexity comes from

- **Three interaction truths**:
  - `llui/kernel.lua` computes `hot_id`, routes signals, manages focus, and interprets capture.
  - `deps/llay/src/core.lua:set_pointer_state()` computes `pointerOverIds` and has capture-blocking semantics.
  - `deps/llay/src/core.lua` also has a manual capture API and scroll runtime.

- **Geometry timing mismatch**:
  - Widgets often need rectangles to compute pointer mapping (slider, scrollbars, windows).
  - The only reliable rect is from the previous layout (`llay._core.get_element_data`).

- **Scroll runtime split**:
  - Momentum and pointer scrolling live in llay (`update_scroll_containers`).
  - UI controls (scrollbar) live in llui and currently drive llay state via extra APIs.

### Files involved (non-exhaustive)

- llay:
  - `deps/llay/src/core.lua` (layout, floating, hit, scroll, capture)
  - `deps/llay/src/init.lua` (public API)
- llui:
  - `llui/init.lua` (frame orchestration)
  - `llui/kernel.lua` (signals/capture/focus)
  - widgets: `llui/widgets/*.lua`
  - behaviors: `llui/behaviors/*.lua`

---

## 2) Target Architecture (Simple Mental Model)

### llay (target responsibility)

> **Layout + geometry + hit-test only.**

llay should:

- produce render commands and store element bounding boxes (already does)
- provide stable hit-test data for “previous frame geometry”
- define z-order ordering once (render order and hit-test order consistent)

llay should not own:

- capture semantics (routing of input)
- focus
- scroll momentum / runtime scrolling

### llui (target responsibility)

> **Single source of truth for interaction routing and UI runtime state.**

llui should:

- read input and compute high-level interaction state (hot, active/captured, focus)
- provide widget-friendly primitives (pressed/released/drag_delta) without per-widget FSMs
- own scroll state (offset + momentum) and apply it to llay clip offsets

### Widgets (target responsibility)

> **Declarative layout + local computations.**

Widgets should:

- declare elements with stable IDs
- query kernel primitives for interaction state
- update only their own state/return values

Widgets should not:

- call `llay.hit_test`, `llay.pointer_over`, or `llay._core.get_element_data` directly
- manually reason about capture or hover bubbling

---

## 3) Strategy: Small Passes, Each Pass Works

This refactor is easiest if done in three major passes:

1) **Pass A (Unify interaction API in llui without changing llay much)**
2) **Pass B (Move scroll runtime to llui; llay becomes layout/geometry only)**
3) **Pass C (Delete/flatten per-widget FSM zoo; widgets become boring)**

Each pass is broken down into steps below.

---

## 4) Pass A — Make llui.kernel the only interaction API

### A1) Introduce an explicit “layout snapshot” concept

Problem: today it’s implicit that input uses previous frame geometry.

Change:

- Add module: `llui/layout_snapshot.lua`
  - Stores immutable data from the last `llay.end_layout()`:
    - bounding boxes (id -> rect)
    - hit-path lookup helpers
    - (optional) zIndex/root ordering if needed

Implementation details:

- In `llui/end_frame`, after `llay.end_layout()`:
  - build a snapshot map using existing llay bbox store (via a single API, see A2)

Deliverables:

- `llui.layout_snapshot` stored on `llui` module (or in kernel)
- Unit-style smoke test: snapshot contains a known element bbox after layout.

### A2) Add stable geometry API in llay (no `_core` usage from llui)

Change:

- Add to llay public API (shell): `llay.get_rect(id_variant) -> {found, x,y,width,height}`
  - wraps `core.get_element_data(...)` but returns a stable Lua table

Files:

- `deps/llay/src/init.lua` (export)
- possibly `deps/llay/src/core.lua` already has `get_element_data`, keep it internal

Migration:

- Replace all `llay._core.get_element_data(...)` in llui with `llay.get_rect(...)`.
  - targets: `llui/widgets/slider.lua`, `combo_box.lua`, `menu.lua`, `scrollbar.lua`, `tooltip.lua`, windows.

Verification:

- demo still runs; sliders/combos still work.

### A3) Redesign kernel interface (keep old signals temporarily)

Goal: widgets stop caring about the plumbing.

Introduce in `llui/kernel.lua`:

- `kernel.pointer()` -> `{pos, delta, down, pressed, released}`
- `kernel.hot_id()` (topmost id)
- `kernel.hot_path()` (array of hovered IDs, top to bottom)
- `kernel.is_hot(id)` / `kernel.is_active(id)` / `kernel.is_focused(id)`
- `kernel.pressed(id)` / `kernel.released(id)` / `kernel.drag_delta(id)`

Internal rules:

- Hot path comes from llay hit-test path (see A4).
- Capture (“active”) is purely llui state:
  - if `active_id` is set, drag/release are routed to it
  - hot path still computed for hover visuals, but doesn’t affect routing

Keep legacy:

- Keep `kernel.get_signals(id)` working for now by deriving it from primitives.
  - This allows incremental migration of widgets.

### A4) Create one hit-test primitive in llay: get_hit_path(x,y)

Change:

- Add: `llay.get_hit_path(x,y)` to public API.
  - Returns ordered list of IDs under pointer (topmost first), including parents (hover bubbling).

Implementation options:

- Minimal: expose `core.get_all_hovered_ids()` but guarantee ordering and inclusion.
- Better: in core, build and return `pointerOverIds` as an array (already available).

Then in kernel:

- Use `llay.get_hit_path(pointer.x, pointer.y)` for hover bubbling.
- Define hot_id = first element of that path.

Verification:

- existing regression tests still pass
- add a new llay regression test:
  - nested element + child text hovered -> parent appears in hit path.

### A5) Stop using llay capture for llui widgets (except floating pointer capture mode)

Change:

- Deprecate llui calling `llay.capture/release_capture/get_capture` for UI interaction.
- Keep llay’s `floating.pointerCaptureMode` semantics only as a *hit-blocking* mechanism.

Implementation:

- In `llui/behaviors/pointer_intent.lua`, switch `kernel.capture(ctx.id)` to only set `kernel.active_id` (llui-only).
- Remove/avoid calls to `llay.capture` from llui except where required by llay internal systems.

Risk:

- Some llay systems currently gate behavior on `current_capture` (scroll).
- In Pass A, do not change scroll yet; keep compatibility until Pass B.

---

## 5) Pass B — Move scroll runtime to llui

Goal: llay stops owning momentum and pointer scrolling.

### B1) Introduce llui scroll runtime module

Add module: `llui/scroll.lua`

Responsibilities:

- Store per-scroll-id state:
  - `offset` (x,y)
  - `momentum` (x,y)
  - `drag_active`, `drag_origin`, `scroll_origin`, `momentum_time`
- Update per-frame:
  - wheel scroll when hovered
  - drag scroll when pressed+dragged on scroll area
  - momentum decay when released
  - clamp every frame

Interface:

- `scroll.begin_frame(kernel)` resets per-frame temps
- `scroll.update(scroll_id, rect, content_size, opts)` returns `{offset, changed}`
- `scroll.set_offset(scroll_id, x, y)` clamps + clears momentum
- `scroll.get_offset(scroll_id)` returns offset

### B2) Modify widgets.scroll_area to use llui.scroll, not llay scroll system

Change `llui/widgets/containers.lua:scroll_area`:

- Compute offset via `llui.scroll.update(...)` using:
  - viewport rect from `llay.get_rect(scroll_id)` (previous frame)
  - content size from llay (needs B3)
- Apply offset in llay clip config:
  - `clip.childOffset = {x=offset.x, y=offset.y}`

### B3) Add one llay API to query scroll content size (geometry-only)

llui scroll runtime needs content size and viewport size.

Add to llay:

- `llay.get_clip_info(id)` -> `{found, viewport={w,h}, content={w,h}}`

Implementation notes:

- llay already computes and stores `scrollContainerDatas[i].contentSize` and element dims.
- Even if we later delete the scroll runtime, we can keep this as a geometry-only query:
  - treat “clip element” as “scroll container metrics provider”.

### B4) Deprecate and then delete llay.update_scroll_containers usage from llui

In `llui/init.lua`:

- stop calling `llay.update_scroll_containers(...)`
- wheel handling goes to llui.scroll

In llay:

- mark `update_scroll_containers` as deprecated (comment/docs).
- only delete it once llui behavior matches current demos.

Verification:

- demo scroll wheel works
- drag-to-scroll works (if desired)
- scrollbar widget drives llui scroll state (no engine runtime involvement)
- Add llui-level deterministic tests for scroll evolution.

---

## 6) Pass C — Delete/flatten widget FSM zoo

Goal: widgets don’t require per-widget FSM plumbing.

### C1) Replace PointerIntent FSM with kernel “button primitive”

Kernel adds:

- `kernel.button(id, opts)` -> `{hovered, held, pressed, released, clicked}`

Implementation:

- clicked = pressed+released inside same id while active id matches
- kernel owns capture for button interactions

Then update widgets:

- `llui/widgets/button.lua`, `checkbox.lua`, `radio_button.lua`, `selectable.lua`, `toggle.lua`:
  - remove `fsm.create(pointer_intent)` usage
  - remove per-widget FSM state stored in `memory`
  - use `kernel.button(...)` output directly

Delete:

- `llui/behaviors/pointer_intent.lua` (once all users migrated)

### C2) Replace ContinuousDrag FSM with kernel “drag primitive”

Kernel adds:

- `kernel.drag(id, opts)` -> `{dragging, delta, start_pos, current_pos, pressed, released}`

Then update:

- `slider.lua`, `drag_value.lua`, `scrollbar.lua`, `window_manager`:
  - remove `continuous_drag` FSM and memory storage
  - reduce to simple local computations

Delete:

- `llui/behaviors/continuous_drag.lua` (once migrated)

### C3) Simplify menu/combo outside click handling

Kernel adds:

- `kernel.outside_pressed(ids)` -> bool
  - true if pressed and hot_id not in provided set

Then menu/combo can:

- open on click
- close on outside press
- no need for multiple FSMs

Likely deletions:

- shrink `llui/behaviors/menu_structure.lua` or remove it entirely

Verification:

- combo/menu open/close stable across frames
- outside click closes

---

## 7) Concrete File-by-File Change List (Checklist)

### llay changes

- `deps/llay/src/init.lua`
  - Add: `get_rect(id_variant)`
  - Add: `get_hit_path(x,y)`
  - Add: `get_clip_info(id_variant)` (viewport/content sizes for clipped elements)
  - Keep: existing layout API unchanged
  - Deprecate (later): scroll runtime APIs if not needed

- `deps/llay/src/core.lua`
  - Ensure `pointerOverIds` ordering and z-order are consistent (already mostly done)
  - Add helpers used by new init.lua APIs:
    - return pointerOverIds list as Lua table
    - return rect and clip metrics
  - (Pass B late) remove scroll runtime from core or gate it behind compatibility flag

- `deps/llay/tests/test_regressions.lua`
  - Add regression tests for:
    - `get_hit_path` includes parents
    - zIndex affects both render and hit-test
    - scroll metrics returned by `get_clip_info`

### llui core changes

- `llui/init.lua`
  - Introduce explicit “last layout snapshot”
  - Eventually remove `llay.update_scroll_containers` call

- `llui/kernel.lua`
  - New primitives: pointer(), hot_path(), is_hot/is_active/is_focused, pressed/released/drag_delta
  - Keep get_signals temporarily (derived), then delete once widgets migrated

- New: `llui/layout_snapshot.lua` (optional but recommended)
- New: `llui/scroll.lua` (Pass B)

### llui widgets changes

- Replace all `llay._core.get_element_data` usage:
  - use `llay.get_rect` (or kernel rect helper)

- Replace per-widget FSM usage:
  - use kernel primitives (button/drag) instead of `pointer_intent`/`continuous_drag`

- `llui/widgets/containers.lua`
  - scroll_area uses llui.scroll
  - integrates scrollbar using llui.scroll state

### llui behaviors deletions (end-state)

- Delete: `llui/behaviors/pointer_intent.lua`
- Delete: `llui/behaviors/continuous_drag.lua`
- Possibly delete: `llui/behaviors/menu_structure.lua`

---

## 8) Verification / Testing Plan

### Always run

- `make test` (llay suite) after each pass.
- `make llui-demo-raylib` for manual sanity after each pass.

### Add tests as you refactor

llay regressions:

- `get_hit_path` correctness (parent bubbling).
- z-order: render order and hit-test order agree.
- clip metrics: viewport/content sizes stable between frames.

llui (new) tests (recommended):

- Add a small Lua test runner under `llui/tests/` (no external deps).
- Simulate:
  - button click sequence
  - drag sequence
  - combo open/close with outside click
  - scroll momentum + clamp

---

## 9) Execution Order (Recommended)

If an AI agent is executing this:

1. Pass A2 first: add `llay.get_rect` and migrate llui widgets off `_core.get_element_data`.
2. Pass A4: add `llay.get_hit_path`; wire kernel hover bubbling to it.
3. Pass A3: add kernel primitives while keeping legacy signals.
4. Pass B1–B4: move scroll runtime to llui; deprecate llay scroll runtime calls.
5. Pass C1: replace `pointer_intent` in simple widgets; delete it.
6. Pass C2: replace `continuous_drag` in drag widgets; delete it.
7. Pass C3: simplify menus/combos; delete menu FSMs if possible.

Each step should be merged only if:

- `make test` passes
- demo starts and basic interactions still work
