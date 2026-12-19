# Progress

## Phase 0: Setup
- [x] Create Godot project and folder structure
- [x] Configure pixel-perfect rendering (640x360, integer scale, nearest filtering, `canvas_items`, `keep`)
- [x] Autoload stubs: `EventBus`, `Rng`, `SaveManager`, `DataLoader`, `AudioManager`, `GameState`
- [x] Docs files (`DECISIONS.md`, `BACKLOG.md`, `ASSETS.md`, `PROGRESS.md`) and `README.md`
- [x] Verify empty scene runs with no errors and all autoloads load (Godot 4.8-stable headless boot + `tests/test_phase0_smoke.gd` passed)

## Phase 1: Lane typing loop (vertical slice)
- [x] `LaneManager` with 5 lanes and twilight garden placeholder field (`data/config.json`)
- [x] `WordProvider` + curated word lists (351 easy / 355 medium / 364 hard) + `tests/test_word_provider.gd`
- [x] `Zombie` scene with original procedural pixel sprite and per-letter word label
- [x] `ZombieSpawner` spawning shamblers in random lanes via `Rng`
- [x] `TypingController` state machine (6.1) with closest-to-gate lock-on, `Tab` unlock, `Backspace`/`echo` guards
- [x] `Guardian` Pod Sprout with 0.08s lane-hop tween and `SeedProjectile`
- [x] Wilt (jam) mechanic with drooping sprite, shiver, draining jam bar, and top `WILTED` cue
- [x] `Gate` HP (66%/33% damage visuals), lose condition, and leak-free `R` restart
- [x] Verified via `tests/test_phase1_runner.tscn` (checklist invariants + 300s soak test) and rendered GPU screenshots

## Phase 2: Waves, stats, Bloom
- [ ] Not started

## Phase 3: Plant Menu and roguelite layer
- [ ] Not started

## Phase 4: Meta progression and saving
- [ ] Not started

## Phase 5: Polish
- [ ] Not started
