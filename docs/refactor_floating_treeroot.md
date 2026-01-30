## 4. File Impact Map (Complete Checklist)

### 4.1 Files to Add
**None.** This is a refactoring with no new file creation.

### 4.2 Files to Modify

**`llay/src/core.lua`** (Primary Layout Engine)
- Purpose: Layout calculation, render command generation, tree root management
- Key types/functions: `Llay__ConfigureOpenElement()`, `Clay__CalculateFinalLayout()`, element config types
- What gets removed:
  - Lines ~1595-1660: Attach point positioning logic (60 lines of magic number conditionals)
  - `attachTo` checks in tree root positioning
  - Automatic tree root conversion from floating (already removed in earlier refactor, verify gone)
- What gets changed:
  - Tree root positioning simplified to use `floating.offset` directly
  - `isTreeRoot` flag handling (already present, verify working)
- Lines of change: ~70 removed, ~5 modified

**`llay/src/shell.lua`** (Public API Layer)
- Purpose: Parse Lua element configs into internal representation
- Key types/functions: `parse_floating_config()`, element declaration parsing
- What gets removed:
  - `attachTo` field parsing from floating config
  - `attachPoints` field parsing from floating config
  - References to `FloatingAttachToElement` enum values in parsing
- What gets added:
  - `isTreeRoot` field extraction from element config
- What gets changed:
  - Floating config becomes minimal: only `offset` and `zIndex`
- Lines of change: ~10 removed, ~3 added

**`llui/widgets/containers.lua`** (Window Widget)
- Purpose: Draggable, z-index managed windows
- Key types/functions: `M.window()`, window state management
- What gets removed:
  - `attachTo = llay.FloatingAttachToElement.ROOT` from floating config
- What gets added:
  - `isTreeRoot = true` to element configuration
- What gets changed:
  - Window element declaration uses new API
- Lines of change: ~2 removed, ~1 added

**`llui/widgets/menu.lua`** (Menu Widget)
- Purpose: Menu bar with dropdown popups
- Key types/functions: `M.menu_button()`, popup positioning
- What gets removed:
  - `attachTo = llay.FloatingAttachToElement.ROOT` from floating config (if present)
- What gets added:
  - Nothing (menus should NOT be tree roots, verify current state)
- What gets changed:
  - Verify positioning still works as floating child
- Lines of change: ~0-2 removed

**`llui/widgets/tooltip.lua`** (Tooltip Widget)
- Purpose: Hover-triggered informational popups
- Key types/functions: `M.tooltip()`
- What gets removed:
  - `attachTo = llay.FloatingAttachToElement.ROOT` from floating config (if present)
- What gets added:
  - Nothing (tooltips should NOT be tree roots)
- Lines of change: ~0-1 removed

**`demo-raylib/main.lua`** (Demo Application)
- Purpose: Example usage of all widgets
- Key types/functions: Main loop, window creation
- What gets removed: Nothing
- What gets added: Nothing
- What gets changed: Nothing (should work unchanged if refactor is correct)
- Verification: Run demo, test windows and combo boxes

### 4.3 Files to Delete
**None.** No files are deleted in this refactor.

### 4.4 Files to Rename/Move
**None.** No renames or moves.

### 4.5 Symbol Removal Checklist

After all modifications, verify these symbols/concepts are completely gone:
- [ ] `FloatingAttachToElement` enum references in widget code
- [ ] `attachTo` field usage in floating configs (outside of core.lua internal storage)
- [ ] `attachPoints` field usage anywhere
- [ ] Attach point calculation logic (0-8 magic numbers)
- [ ] Automatic tree root conversion based on floating config

Grep commands for verification:
```bash
grep -r "attachTo" llui/widgets/ || echo "No attachTo in widgets - GOOD"
grep -r "attachPoints" llui/ deps/llay/src/shell.lua || echo "No attachPoints - GOOD"
grep -r "FloatingAttachToElement" llui/widgets/ || echo "No enum in widgets - GOOD"
```

## 5. Migration Strategy (No Backward Compatibility)

### Philosophy
This refactor removes the old API completely. There is no compatibility layer, no dual-path code, no "deprecated but works" period. The old way (`attachTo`, attach points) stops working immediately.

### Landing Strategy

**Step 1: Update Core (llay/src/core.lua)**
- Remove attach point positioning logic
- Simplify tree root positioning to use `floating.offset`
- Verify `isTreeRoot` flag is already working from earlier work
- **Breaks:** Nothing yet (widgets still use old API but core ignores attachTo)

**Step 2: Update Shell (llay/src/shell.lua)**
- Remove `attachTo` and `attachPoints` from parsing
- Add `isTreeRoot` parsing
- **Breaks:** Nothing yet (core still accepts the fields even if shell doesn't parse them)

**Step 3: Update Widgets (llui/widgets/)**
- Update containers.lua: Add `isTreeRoot = true`, remove `attachTo`
- Update menu.lua: Remove `attachTo` if present (should not be tree root)
- Update tooltip.lua: Remove `attachTo` if present (should not be tree root)
- **Breaks:** At this point, the new API is required. Old code would fail if it existed.

**Step 4: Verification**
- Run demo-raylib
- Test windows (drag, bring-to-front)
- Test combo boxes (popup positioning)
- Grep for old symbols to confirm removal

### What Breaks Are Acceptable

**Acceptable:**
- Old code using `attachTo` will stop working (intentional - we removed it)
- Code relying on attach points will need to use simple offsets (intentional - we removed them)
- Any external code using the old floating API (assumption: no external users yet)

**NOT Acceptable (must work after refactor):**
- Windows must still drag and bring-to-front
- Combo boxes must still show popups in correct position
- Menus must still work
- Tooltips must still work
- All existing widget functionality preserved

### How to Verify No Legacy Code Remains

After all steps, run these verification commands:

```bash
# 1. Check for old API usage in widgets
grep -r "attachTo" /home/cedric/dev/llui/llui/widgets/ && echo "FAIL: Found attachTo" || echo "PASS: No attachTo in widgets"

# 2. Check for attachPoints
grep -r "attachPoints" /home/cedric/dev/llui/ && echo "FAIL: Found attachPoints" || echo "PASS: No attachPoints"

# 3. Check for enum usage in widgets  
grep -r "FloatingAttachToElement" /home/cedric/dev/llui/llui/widgets/ && echo "FAIL: Found enum" || echo "PASS: No enum in widgets"

# 4. Verify isTreeRoot used in containers
grep "isTreeRoot" /home/cedric/dev/llui/llui/widgets/containers.lua && echo "PASS: isTreeRoot found" || echo "FAIL: isTreeRoot missing"

# 5. Run tests
make llui-demo-raylib
```

CONTINUE → Chunk 4
