# =============================================================================
# Llui - High-Level UI Framework built on Llay Layout Engine
# =============================================================================

# Directories
LLAY_DIR = deps/llay
EGUI_DIR = deps/egui
DEMO_RAYLIB_DIR = $(LLAY_DIR)/demo-raylib
DEMO_LOVE2D_DIR = $(LLAY_DIR)/demo-love2d

# =============================================================================
# Main Targets
# =============================================================================

.PHONY: all help deps llay llay-test llay-demo-raylib llay-demo-love2d llui-demo-raylib llui-demo-love2d llui-demo-os-raylib screenshots clean

all: deps llay-test

help:
	@echo "Llui Build System"
	@echo "================="
	@echo ""
	@echo "Targets:"
	@echo "  all                - Build all dependencies and tests (default)"
	@echo "  deps               - Initialize and update git submodules"
	@echo "  llay               - Build llay reference library and golden files"
	@echo "  llay-test          - Run llay test suite"
	@echo "  llay-demo-raylib   - Run Llay Raylib demo (deps/llay)"
	@echo "  llay-demo-love2d   - Run Llay Love2D demo (deps/llay)"
	@echo "  llui-demo-raylib   - Run Llui Raylib demo"
	@echo "  llui-demo-love2d   - Run Llui Love2D demo"
	@echo "  llui-demo-os-raylib - Run Llui OS Raylib playground demo"
	@echo "  screenshots        - Generate widget state screenshots"
	@echo "  screenshots-demo   - Run screenshot demo"
	@echo "  clean              - Clean all build artifacts"
	@echo "  clean-llay         - Clean llay build artifacts"
	@echo ""
	@echo "Examples:"
	@echo "  make                     # Build everything and run tests"
	@echo "  make llui-demo-raylib    # Run the Llui Raylib gallery demo"
	@echo "  make llui-demo-love2d    # Run the Llui Love2D gallery demo"
	@echo "  make llui-demo-os-raylib # Run the Llui OS playground demo"
	@echo "  make screenshots         # Generate all widget screenshots"
	@echo ""

# =============================================================================
# Dependencies
# =============================================================================

deps:
	@echo "Initializing and updating git submodules..."
	@git submodule update --init --recursive

# =============================================================================
# Llay (Layout Engine)
# =============================================================================

llay: $(LLAY_DIR)/tests/clay_ref/libclay_ref.so $(LLAY_DIR)/tests/clay_ref/generate_golden
	@echo "Building llay..."
	@cd $(LLAY_DIR) && $(MAKE) golden-files

$(LLAY_DIR)/tests/clay_ref/libclay_ref.so:
	@echo "Building llay reference library..."
	@cd $(LLAY_DIR) && $(MAKE) $(LLAY_DIR)/tests/clay_ref/libclay_ref.so

$(LLAY_DIR)/tests/clay_ref/generate_golden: $(LLAY_DIR)/tests/clay_ref/libclay_ref.so
	@echo "Building golden file generator..."
	@cd $(LLAY_DIR) && $(MAKE) $(LLAY_DIR)/tests/clay_ref/generate_golden

llay-test:
	@echo "Running llay test suite..."
	@cd $(LLAY_DIR) && luajit tests/run.lua

# =============================================================================
# Llay Demos
# =============================================================================

llay-demo-raylib: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Running Raylib workspace demo..."
	@cd $(DEMO_RAYLIB_DIR) && ./raylib-lua/raylua_s main.lua

llay-demo-cards: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Running Raylib cards demo..."
	@cd $(DEMO_RAYLIB_DIR) && ./raylib-lua/raylua_s cards.lua

$(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s:
	@echo "Building raylib-lua bindings..."
	@cd $(DEMO_RAYLIB_DIR)/raylib-lua && $(MAKE)

llay-demo-love2d:
	@echo "Running Love2D demo..."
	@if command -v love >/dev/null 2>&1; then \
		cd $(DEMO_LOVE2D_DIR) && love .; \
	else \
		echo "Error: Love2D not found. Install with: sudo apt install love"; \
		exit 1; \
	fi

# =============================================================================
# Llui (UI Framework)
# =============================================================================

DEMO_RAYLIB_DIR_LLUI = demo-raylib
DEMO_LOVE2D_DIR_LLUI = demo-love2d
DEMO_OS_RAYLIB_DIR_LLUI = demo-os-raylib

llui-demo-raylib: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Running Llui Raylib demo..."
	@cd $(DEMO_RAYLIB_DIR_LLUI) && ../$(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s main.lua

llui-demo-love2d:
	@echo "Running Llui Love2D demo..."
	@if command -v love >/dev/null 2>&1; then \
		cd $(DEMO_LOVE2D_DIR_LLUI) && love .; \
	else \
		echo "Error: Love2D not found. Install with: sudo apt install love"; \
		exit 1; \
	fi

llui-demo-os-raylib: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Running Llui OS Raylib demo..."
	@cd $(DEMO_OS_RAYLIB_DIR_LLUI) && ../$(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s main.lua

# =============================================================================
# Cleanup
# =============================================================================

clean:
	@echo "Cleaning all build artifacts..."
	@rm -rf deps/*/tests/clay_ref/*.so deps/*/tests/clay_ref/generate_golden
	@rm -rf deps/*/tests/clay_ref/golden_*.txt
	@rm -rf deps/llay/demo-raylib/raylib-lua/*.so
	@rm -rf deps/llay/demo-raylib/raylib-lua/raylua_s
	@rm -rf deps/llay/demo-raylib/raylib-lua/raylib/src/*.o
	@rm -rf deps/llay/demo-raylib/raylib-lua/luajit/src/ljamalg.o
	@rm -rf deps/llay/demo-raylib/raylib-lua/luajit/src/luajit
	@echo "Clean complete!"

clean-llay:
	@cd $(LLAY_DIR) && $(MAKE) clean

# =============================================================================
# Screenshot Generation
# =============================================================================

screenshots: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Generating widget state screenshots..."
	@./$(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s tools/capture_widget_states.lua
	@echo "Screenshots saved to: screenshots/widget_states/"

screenshots-demo: $(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s
	@echo "Running screenshot demo..."
	@./$(DEMO_RAYLIB_DIR)/raylib-lua/raylua_s tools/screenshot_demo.lua

screenshots-clean:
	@echo "Cleaning screenshots..."
	@rm -rf screenshots/

# =============================================================================
# Aliases
# =============================================================================

demo: llay-demo-raylib
demo-raylib: llay-demo-raylib
demo-love: llay-demo-love2d
test: llay-test
build: llay
