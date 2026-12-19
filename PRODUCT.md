# Product

<!-- impeccable:product-schema 1 -->

## Platform

desktop

## Stack

Godot 4.x stable (4.8), GDScript, 2D (`GL Compatibility`), Windows desktop first with platform-neutral code, 640x360 integer-scaled pixel-art viewport (`canvas_items`, `keep`, nearest-neighbor filtering, 16px sprite grid).

## Users

Solo desktop players looking for a fast, high-skill typing game blended with tactical lane-defense and roguelite replayability.

## Product Purpose

Deliver an original 2D pixel-art typing lane-defense roguelite where typing accuracy directly powers combat and tactical garden placement across escalating waves and multi-phase bosses. Success for v1 means 50 reachable waves, 3 data-driven bosses, 20+ augments, 5+ helper plants, 3+ Guardians, stable 60 FPS on integrated graphics, and clear onboarding via a tutorial wave.

## Positioning

Combines two rhythmic typing layers in one lane-defense loop:
- **Reactive combat + Bloom meter:** Clean typing upgrades the Pod Sprout Guardian through 4 Bloom stages (Sprout -> Budding -> Blooming -> Full Bloom); typos trigger a brief wilt jam and meter drop (with a 2-second stage-floor grace window).
- **Tactical slow-motion Plant Menu:** Pressing `Space` from `IDLE` slows time to 20% so the player can spend Dew by typing helper plant names (`STUMP`, `THORN`, `DEW`, `PUFF`, `BERRY`) and picking a lane (`1`–`5`).

## Operating Context

- Single-player local desktop runs on Windows (`user://save.json` persistence, no networking in v1).
- Keyboard-first play (`a-z`, `'`, `-` for combat words; `Tab` cancel lock; `Space` Plant Menu; `1`–`5` lane select; `1`/`2`/`3` or mouse for augment pick; `R` quick restart).
- Data-driven content in `data/*.json` and `data/words/*.txt`; deterministic per-run seeding via `Rng`.

## Capabilities and Constraints

- **Strict original IP:** Do not reuse, trace, or recolor names, designs, sprites, sounds, music, or UI from *Plants vs. Zombies* or any other commercial game. Every asset must have a commercial-compatible license recorded in `docs/ASSETS.md`.
- **Phased delivery:** Build and verify strictly one phase at a time (Phases 0–5) before moving forward.
- **Explicitly out of scope for v1:** Online multiplayer, gamepad support, Steam integration, UI localization, replays, seasonal garden themes, and Phase 6 extras.

## Brand Commitments

- Title: **Word of the Dead**.
- Original Guardian concept: **Pod Sprout** (stalk with a hollow seed-pod head spitting seeds), evolving across Sprout, Budding, Blooming, and Full Bloom.
- Original enemy roster: `shambler`, `sprinter`, `barkback`, `sporecaster`, `leaper`, `grave_hulk`.
- Original helper plant roster: `stump` (`STUMP`), `thornvine` (`THORN`), `dewdrop` (`DEW`), `puffcap` (`PUFF`), `bombberry` (`BERRY`).
- Currency: **Dew** (in-run) and meta-shop currency (between runs).

## Evidence on Hand

- Project specification: [AGENTS.md](AGENTS.md).
- Art, audio, and word-list assets: none yet in Phase 0; future phases must not fabricate licensing or placeholder attribution.

## Product Principles

- **Keyboard clarity first:** Every target word, active lock, next letter, wilt jam, and Plant Menu rejection cue must read instantaneously at 640x360 without ambiguity.
- **Data-driven tuning:** All enemy, helper, Bloom, wave, and augment stats live in JSON so balance passes require zero logic edits.
- **Deterministic & testable:** Core logic (word selection, stats, Bloom, save/load, RNG) runs headlessly and reproduces identically from a run seed.
- **Original craft:** Distinct silhouettes, legible pixel typography, and original visual/audio identity with zero borrowed IP.

## Accessibility & Inclusion

- Colorblind-friendly letter highlight option in Settings (per `AGENTS.md` 6.10).
- Toggleable screen shake and effects in Settings (per `AGENTS.md` 5 & 6.10).
- Configurable cancel key and separate master/music/SFX volume controls.
- Dyslexia-friendly font and slow mode are explicitly deferred to post-v1 backlog (`docs/BACKLOG.md`).
