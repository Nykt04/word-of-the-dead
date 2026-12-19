# Decisions Log

## Phase 0
- **Renderer (`GL Compatibility`)**: Chosen over Forward+ for minimal overhead, broad Windows integrated-GPU support (60 FPS target at 640x360), and clean headless CI/CLI runs.
- **Window size override (`1280x720`)**: Base viewport is `640x360` with `canvas_items`, `keep`, and `integer` scaling; default desktop window opens at an exact 2x integer multiple (`1280x720`) so it is comfortable on modern displays without breaking pixel grid alignment.
- **Main scene location (`res://scenes/game/main.tscn`)**: Placed inside `scenes/game/` to match the project layout without adding extra top-level scene files. Phase 5 will switch entry to `scenes/main_menu/` when menus land.
- **Empty phase folders**: Tracked with `.gitkeep` files so the Phase 0 directory skeleton survives git commits and clones cleanly.
- **Autoload stubs**: Kept strictly to Phase 0 contracts (`EventBus` signals, `Rng` seed wrapper, `GameState` input mode & time scale, plus minimal stubs for `SaveManager`, `DataLoader`, `AudioManager`). Feature logic waits for its phase.

## Phase 1
- **Central field & combat tuning (`data/config.json`)**: Placed lane geometry, gate max HP, wilt duration, Guardian hop/seed speed, and Phase 1 spawner intervals in `data/config.json` so no gameplay numbers are hard-coded in logic.
- **Original procedural placeholder sprites (`scripts/core/pixel_sprites.gd`)**: Built 16px-grid `ImageTexture` sprites in code for the Pod Sprout Guardian (upright + wilted), Shambler (2-frame walk), SeedProjectile, and Garden Gate (intact/cracked/broken) on a dark twilight moss-garden palette so floating word labels stay high-contrast and original without external asset dependencies until Phase 5.
- **Explicit `preload(...)` over global `class_name`**: Cross-script references use `preload(...)` instead of relying on `.godot/global_script_class_cache.cfg` so a fresh git clone runs straight from CLI with zero `--import` step.
- **Unmatched key in `IDLE`**: Typing a valid letter while `IDLE` when no zombie starts with that letter triggers wilt and `key_wrong` (ignored only when the field has zero zombies, e.g., during the initial spawn delay) to discourage blind keyboard mashing.
- **Damage timing**: Each correct key fires a visual `SeedProjectile`; exact `1` HP damage applies deterministically on word completion so fast typing never double-hits or stalls on travel time.
- **Restart key (`R`)**: Active only after `run_ended` (`is_run_over == true`) so typing words containing `'r'` during combat never restarts a run.
- **EventBus additions**: Added `lock_cleared`, `wilt_started(duration)`, and `wilt_ended` signals so `LaneManager`, `Guardian`, `TypingController`, and HUD stay decoupled.
