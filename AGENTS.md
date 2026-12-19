# Project Spec: Word of the Dead

A 2D **pixel-art** typing lane-defense roguelite. A shooter plant defends a garden from zombies marching down 5 lanes. Each zombie carries a word. Correct keys fire seeds, typos make the plant wilt. The player's **Bloom** grows with clean typing, and helper plants are "planted" by typing their names.

Inspired by the *genre* of lane defense and typing shooters. This must be an **original game** (see the IP rules in section 0).

---

## 0. Instructions for the AI agent

1. Work **one phase at a time**. Do not start a phase until the previous phase's "Done when" passes.
2. After each task: run the game/tests, fix errors, commit with a clear message (`phase1: add lane lock-on`).
3. Prefer **small, readable scripts**. One responsibility per script.
4. Keep gameplay values in **data files** (JSON), never hard-coded in logic.
5. Do not add features outside the current phase. Put ideas in `docs/BACKLOG.md`.
6. If a requirement is ambiguous, pick the simplest option, note it in `docs/DECISIONS.md`, and continue.
7. **IP RULES (strict):**
   - Mechanics (lanes, plant that shoots, zombies walking in) are fine.
   - Do NOT use the names, designs, sprites, sounds, music or UI of *Plants vs. Zombies* (EA/PopCap) or any other commercial game. This includes: Peashooter, Sunflower, Wall-nut, Conehead, Buckethead, sun currency, the lawnmower, and the zombie character designs.
   - All characters in this spec are **original**. Draw or source your own pixel art with clearly different silhouettes. Do not trace or recolor existing sprites.
   - Record every asset in `docs/ASSETS.md` (name, author, license, URL). Only use licenses that allow commercial use.
8. Write tests or a manual test checklist for every system testable without the GUI (word selection, stats, scoring, RNG, save/load).

---

## 1. Tech stack and assumptions

- **Engine:** Godot 4.x (stable), **GDScript**, 2D.
- **Target:** Windows desktop first, keep code platform-neutral.
- **Resolution:** 640x360 base, integer scaling, nearest-neighbor filtering, stretch mode `canvas_items`, aspect `keep`. Sprites on a 16px grid.
- **Solo single-player first.** No networking in v1.
- **Data:** JSON for content, `.txt` for word lists, one JSON save file.

---

## 2. Game concept details

### 2.1 Field layout (640x360)
- Top 32px: HUD.
- **5 lanes**, each 48px tall, starting at y=40 (lane centers are computed in `lane_manager.gd` from data, not hard-coded elsewhere).
- Left 96px: the **Garden Gate** (the thing being protected) and the player's **Guardian** plant.
- Zombies spawn off-screen right and walk left along their lane.

### 2.2 The Guardian (player's plant)
- Original design: a pixel **"Pod Sprout"**, a stalk with a hollow seed-pod head that spits seeds. Silhouette and colors must be clearly different from any famous shooter plant.
- It sits on the gate column and **hops between lanes** (0.08s tween) to face the locked target's lane. Seeds travel along that lane.
- **Bloom stages** (the twist, see 2.3): Sprout -> Budding -> Blooming -> Full Bloom. Each stage has a different sprite and stats.

### 2.3 The twist: Bloom + Plant Menu
**A) Bloom meter (accuracy rewards).**
- Each correct key adds `bloom_gain_per_key`. A **perfect word** (no typos) gives a bonus.
- Meter thresholds move the Guardian up a stage (more damage, faster shots, piercing seeds at Full Bloom).
- A typo makes the plant **wilt**: gun jams for `jam_duration`, meter drops by `wilt_penalty`, and may drop a stage. Hold-to-recover: the meter does not fall below the current stage's floor for 2 seconds after a stage-up.

**B) Plant Menu (helper plants).**
- Press `Space` (configurable) from IDLE to open the **Plant Menu**: time scales to 20%, available helper plants show their words.
- Type a helper's word (e.g. `STUMP`), then press `1`-`5` to choose the lane. The plant is placed in that lane's first free slot.
- Costs **Dew**, earned from perfect words and kills. `Escape` closes the menu.
- Helper plants live in lanes and block zombies (zombies stop and chew until it is destroyed).

This gives two layers: fast reactive typing for zombies, and slower strategic typing for building.

### 2.4 Enemies (original zombies, all data-driven)
| id | Concept | Notes |
|---|---|---|
| `shambler` | basic zombie, mossy rags | slow, short words |
| `sprinter` | wiry, fast | very short words |
| `barkback` | wooden armor on back | high hp (needs multiple words) |
| `sporecaster` | cap-head, lobs spore clouds | ranged: damages plants in the lane |
| `leaper` | hops over the first helper plant in its lane | forces use of the Guardian |
| `grave_hulk` | mini-boss, huge | phases, words + sentences |

### 2.5 Helper plants (original, data-driven)
| id | Word | Role |
|---|---|---|
| `stump` | STUMP | wall, high hp, blocks a lane |
| `thornvine` | THORN | damages zombies that touch it |
| `dewdrop` | DEW | generates Dew over time |
| `puffcap` | PUFF | slows zombies in its lane with spores |
| `bombberry` | BERRY | one-time area explosion after a short fuse |

Do not rename these to known game plants.

---

## 3. Project structure

```
res://
  project.godot
  docs/  DECISIONS.md  BACKLOG.md  ASSETS.md  PROGRESS.md
  data/
    words/en_easy.txt  en_medium.txt  en_hard.txt
    enemies.json  waves.json  augments.json
    helpers.json  bloom.json  survivors.json  meta_upgrades.json
  scenes/  main_menu/ game/ hud/ enemies/ player/ plants/ ui/
  scripts/
    core/    game_state.gd  rng.gd  save_manager.gd  data_loader.gd  audio_manager.gd  event_bus.gd   (autoloads)
    field/   lane_manager.gd  gate.gd  slot_grid.gd
    typing/  typing_controller.gd  word_provider.gd  stats_tracker.gd  plant_menu_controller.gd
    combat/  guardian.gd  seed_projectile.gd  zombie.gd  zombie_spawner.gd  wave_manager.gd  boss.gd
    plants/  helper_plant.gd  helper_manager.gd
    roguelite/  augment_manager.gd  bloom_manager.gd  meta_progression.gd
    ui/      hud.gd  augment_choice_screen.gd  run_summary.gd  shop_screen.gd
  tests/  test_word_provider.gd  test_stats_tracker.gd  test_bloom_manager.gd  test_save_manager.gd
```

---

## 4. Architecture rules

- **EventBus (autoload)** signals, e.g. `word_started(zombie)`, `key_correct(ch)`, `key_wrong(ch)`, `word_completed(zombie)`, `zombie_killed(zombie)`, `gate_damaged(n)`, `bloom_changed(value, stage)`, `dew_changed(n)`, `helper_planted(id, lane)`, `wave_started(n)`, `wave_cleared(n)`, `augment_picked(id)`, `run_ended(summary)`.
- Systems talk through signals, not node paths.
- **Determinism:** one seed per run. All gameplay randomness uses `Rng`. Cosmetic randomness (particles, shake) may use global RNG.
- **Input modes:** `COMBAT` (default) and `PLANT_MENU`. Only `typing_controller.gd` and `plant_menu_controller.gd` read raw key input, and only one is active at a time.
- Movement uses `delta`; time scale changes go through `GameState.set_time_scale()`.

---

## 5. Data schemas

### enemies.json
```json
"barkback": { "hp": 3, "speed": 12, "word_difficulty": "medium", "word_len": [6,9], "gate_damage": 3, "dew": 8, "score": 40, "eats_plants": true }
```
`hp` = number of words to complete on that zombie (a new word appears after each).

### helpers.json
```json
"stump": { "word": "stump", "cost": 25, "hp": 12, "cooldown": 8.0, "behavior": "block" }
```

### bloom.json
```json
{ "stages": [
  { "name": "sprout",   "threshold": 0,   "damage_mult": 1.0, "fire_rate_mult": 1.0, "pierce": 0 },
  { "name": "budding",  "threshold": 30,  "damage_mult": 1.2, "fire_rate_mult": 1.2, "pierce": 0 },
  { "name": "blooming", "threshold": 70,  "damage_mult": 1.5, "fire_rate_mult": 1.5, "pierce": 0 },
  { "name": "full",     "threshold": 120, "damage_mult": 2.0, "fire_rate_mult": 1.8, "pierce": 1 } ],
  "gain_per_key": 1.0, "perfect_word_bonus": 3.0, "wilt_penalty": 12.0, "stage_floor_grace_seconds": 2.0 }
```

### waves.json
```json
{ "waves": [ { "wave": 1, "spawns": [ { "enemy": "shambler", "count": 5, "interval": 2.5, "lanes": "random" } ] } ],
  "scaling": { "after_wave": 10, "count_mult_per_wave": 1.06, "speed_mult_per_wave": 1.02, "interval_mult_per_wave": 0.98 },
  "boss_every": 10 }
```

### augments.json
```json
{ "id": "quick_roots", "name": "Quick Roots", "description": "Wilt duration -30%.", "rarity": "common", "max_stacks": 3,
  "effects": [ { "stat": "wilt_duration_mult", "op": "mul", "value": 0.7 } ] }
```
Augments only change entries in a central `PlayerStats` dictionary or set hook flags.

### save.json (user://save.json)
```json
{ "version": 1, "currency": 0, "unlocked_helpers": ["stump","dewdrop"], "unlocked_augments": [],
  "meta_upgrades": {}, "personal_bests": { "best_wave": 0, "best_wpm": 0, "best_accuracy": 0 },
  "settings": { "master_vol": 1.0, "music_vol": 0.8, "sfx_vol": 1.0, "screen_shake": true } }
```
Tolerate missing or corrupt save files by falling back to defaults.

---

## 6. Core systems

### 6.1 Typing controller (COMBAT mode)
States: `IDLE` -> `LOCKED(zombie, index)` -> `IDLE`.
- First letter in `IDLE`: among zombies whose word starts with that letter, lock onto the one **closest to the gate** (across all lanes). Count the key as correct.
- `LOCKED`, correct key: advance index, Guardian hops to that lane (if needed) and fires a seed, emit `key_correct`, add Bloom.
- `LOCKED`, wrong key: emit `key_wrong`, **wilt** (jam for `base_wilt_duration * wilt_duration_mult`, default 0.6s), reduce Bloom. Keys during a wilt are ignored but counted as errors. Lock is kept.
- Word complete: 1 hp damage, kill at 0 hp, award Dew/score, emit `word_completed`; award perfect-word bonus if no typos on that word.
- `Backspace` does nothing. `Tab` cancels the lock. `Space` enters PLANT_MENU only from `IDLE`.
- Case-insensitive; ASCII a-z plus apostrophe/hyphen in v1. Keep the matching function isolated for future languages. Use `_unhandled_input`, ignore `event.echo`.

### 6.2 Word provider
- Loads word lists per difficulty at startup; lowercase, trim, dedupe.
- `get_word(difficulty, min_len, max_len)`.
- Avoid first-letter collisions among currently active zombies (try up to 10 picks, then accept). Do not repeat a word within the last 20 picks.
- Helper plant words (`stump`, `thorn`, ...) are excluded from zombie word pools.

### 6.3 Stats tracker
- WPM = `(correct_chars / 5) / minutes`, rolling 10s window for HUD, total active time for summary.
- Accuracy = `correct / (correct + wrong)`. Track streak and best streak. Must be unit-testable with fake timestamps.

### 6.4 Bloom manager
- Owns the Bloom value and current stage, reads `bloom.json`.
- `add(amount)`, `wilt()`, `get_stage()`, emits `bloom_changed`. Applies the stage floor grace rule. Fully unit-testable.

### 6.5 Plant menu controller
- On `Space` in IDLE: set time scale 0.2, show helper words with costs and cooldowns.
- Typing a full helper word (same letter-by-letter matching, typos just reset the typed buffer) then lane key `1`-`5` plants it if Dew >= cost and the helper is off cooldown. Otherwise show a rejection cue and stay in the menu.
- `Escape` or `Space` closes the menu and restores time scale 1.0.
- Helper words may not conflict with menu control keys (`1`-`5`, `Space`, `Escape`).

### 6.6 Zombies, lanes, helper plants
- Zombies spawn in a lane, walk toward the gate. Show the word above the zombie with per-letter coloring (typed = green, next = highlighted, rest = white) and an outline for readability.
- If a helper plant occupies the next tile in its lane, a zombie with `eats_plants: true` stops and damages it; otherwise it walks through (or `leaper` hops over the first plant).
- Zombie reaching the gate deals `gate_damage` and is removed.
- `sporecaster` stops at range and damages the nearest plant or the gate periodically.
- Helper plants are generic scripts configured by `behavior` (`block`, `damage_on_touch`, `produce_dew`, `slow_aura`, `explode_after_fuse`).

### 6.7 Waves and bosses
- Wave states: `PREP` -> `ACTIVE` -> `CLEARED`, plus `BOSS`.
- After each cleared wave: offer **3 augments** (seeded, weighted by rarity, respecting `max_stacks`), chosen with mouse or keys `1`/`2`/`3`, which are only active on that screen.
- Every `boss_every` waves: boss with 3 phases (words, then sentences, then add-summoning). One boss fully in Phase 3, more via data later.

### 6.8 Gate
- `max_hp` from stats, damage states at 66% and 33%. At 0 HP, emit `run_ended`.

### 6.9 Meta progression
- Currency per run = f(waves, kills, accuracy, best Bloom stage). Document the formula in DECISIONS.md.
- Shop sells permanent upgrades, helper plant unlocks, starter augments, alternative Guardians. A failed run always pays something.

### 6.10 UI
Main menu, HUD (wave, gate HP, WPM, accuracy, streak, Bloom meter with stage icon, Dew counter, helper cooldowns), augment choice, pause, run summary, settings (volume, cancel key, shake toggle, colorblind-friendly highlight).

---

## 7. Phased task list

### Phase 0: Setup
- [ ] Create Godot project and the folder structure
- [ ] Configure pixel-perfect rendering
- [ ] Autoload stubs: EventBus, Rng, SaveManager, DataLoader, AudioManager, GameState
- [ ] Docs files and README with run instructions
- **Done when:** the project runs an empty scene with no errors and all autoloads load.

### Phase 1: Lane typing loop (vertical slice)
- [ ] `LaneManager` with 5 lanes and a placeholder field
- [ ] `WordProvider` + sample lists (200+ words per bucket) + tests
- [ ] Zombie scene with placeholder sprite and per-letter word label
- [ ] `ZombieSpawner` spawning shamblers in random lanes
- [ ] `TypingController` state machine (6.1)
- [ ] Guardian with lane-hop and `SeedProjectile`
- [ ] Wilt (jam) mechanic with visible feedback
- [ ] `Gate` HP and lose condition, restart with `R`
- **Done when:** one continuous round is playable, typing kills zombies, typos wilt the plant, the gate can be destroyed, and 5 minutes of play has no crashes.

### Phase 2: Waves, stats, Bloom
- [ ] `WaveManager` reading `waves.json`
- [ ] Add sprinter, barkback (multi-word), sporecaster
- [ ] `StatsTracker` + tests
- [ ] `BloomManager` + tests, stage-based Guardian sprites/stats
- [ ] HUD: wave, gate HP, WPM, accuracy, streak, Bloom meter
- [ ] Scaling after wave 10
- **Done when:** 15 waves are playable, difficulty ramps, Bloom visibly changes the Guardian, and HUD stats match manual calculation within 5%.

### Phase 3: Plant Menu and roguelite layer
- [ ] Dew currency and `PlantMenuController` (6.5)
- [ ] 5 helper plants working from `helpers.json`
- [ ] Add leaper zombie
- [ ] `PlayerStats` + `AugmentManager` + choice screen with 12 augments
- [ ] One 3-phase boss at wave 10
- [ ] Run summary screen
- **Done when:** a full run reaches the wave-10 boss, helper plants and augments visibly change gameplay, and the summary data is correct.

### Phase 4: Meta progression and saving
- [ ] `SaveManager` with versioning and corruption fallback + tests
- [ ] Currency payout, shop with 6+ items, personal bests, settings persistence
- **Done when:** progress survives a restart, and deleting `save.json` resets cleanly.

### Phase 5: Polish
- [ ] SFX and looping music via `AudioManager` (licensed or original)
- [ ] Screen shake, hit flash, death particles, Bloom stage-up effect (toggleable)
- [ ] Menus, pause, tutorial wave that teaches typing, Bloom, and the Plant Menu
- [ ] Replace placeholder art with licensed or original pixel art, update `ASSETS.md`
- [ ] Balance pass (JSON only), performance check
- **Done when:** a new player understands the game after the tutorial and can play a full run.

### Phase 6: Optional extras (after Phase 5 only)
Endless sentence mode, daily seeded run, extra languages, story mode, local leaderboard, more Guardians. Online multiplayer is out of scope.

---

## 8. Manual test checklist (run at the end of every phase)

- Type a full word correctly: the zombie takes exactly 1 hp damage, no extra shots.
- Wrong letter mid-word: wilt triggers, lock is kept, next correct letter works after the wilt.
- Two zombies in different lanes share a first letter: the one closest to the gate locks first.
- Guardian hops to the correct lane on lock-on.
- Perfect word grants the bonus; a typo word does not.
- Bloom stage up and down transitions match `bloom.json`, including the grace period.
- Open the Plant Menu: time slows, a typo resets the buffer, cancel restores time.
- Plant a helper without enough Dew: rejected, no Dew lost.
- Zombie reaches a helper plant: stops and chews; leaper hops over the first plant.
- Pause mid-word and resume: state preserved. Held keys do not repeat.
- Lose and restart: no state leaks (stats, Bloom, augments, plants, zombies).
- Same seed twice: identical spawn order and augment offers.
- Corrupt `save.json`: defaults load, no crash.

---

## 9. Definition of "v1 complete"

- Phases 0-5 done, every "Done when" met.
- 50 waves reachable, a boss every 10th wave (3 distinct bosses by data).
- 20+ augments, 5+ helper plants, 3+ Guardians with different passives.
- Stable 60 FPS on integrated graphics at 640x360.
- Every asset has a license entry, and nothing is copied or traced from other games.

---

## 10. Backlog (do NOT build yet)

Gamepad support, dyslexia-friendly font and slow mode, Steam integration, UI localization, replays, seasonal garden themes (night, fog, water lanes).
