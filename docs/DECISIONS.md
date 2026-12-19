# Decisions Log

## Phase 0
- **Renderer (`GL Compatibility`)**: Chosen over Forward+ for minimal overhead, broad Windows integrated-GPU support (60 FPS target at 640x360), and clean headless CI/CLI runs.
- **Window size override (`1280x720`)**: Base viewport is `640x360` with `canvas_items`, `keep`, and `integer` scaling; default desktop window opens at an exact 2x integer multiple (`1280x720`) so it is comfortable on modern displays without breaking pixel grid alignment.
- **Main scene location (`res://scenes/game/main.tscn`)**: Placed inside `scenes/game/` to match the project layout without adding extra top-level scene files. Phase 5 will switch entry to `scenes/main_menu/` when menus land.
- **Empty phase folders**: Tracked with `.gitkeep` files so the Phase 0 directory skeleton survives git commits and clones cleanly.
- **Autoload stubs**: Kept strictly to Phase 0 contracts (`EventBus` signals, `Rng` seed wrapper, `GameState` input mode & time scale, plus minimal stubs for `SaveManager`, `DataLoader`, `AudioManager`). Feature logic waits for its phase.
