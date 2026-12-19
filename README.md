# Word of the Dead

A 2D pixel-art typing lane-defense roguelite built in Godot 4 (GDScript). Defend a garden gate across 5 lanes with an original Pod Sprout Guardian: clean typing builds **Bloom**, typos cause **wilt**, and pressing `Space` opens the slow-motion **Plant Menu** to place helper plants with **Dew**.

## Prerequisites
- Godot 4.x stable (verified with **Godot 4.8-stable**).
- On Windows via WinGet:
  ```powershell
  winget install --id GodotEngine.GodotEngine --exact
  ```

## Running the Game
From the repository root:

```powershell
# If godot is on PATH:
godot --path .

# Or run the WinGet-installed console binary directly:
$godot = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*" -Filter "*_console.exe" -Recurse | Select-Object -First 1).FullName
& $godot --path .
```

## Headless Verification & Tests
Run the project headless for a few frames (loads `main.tscn` and all autoloads) and run the automated test suite:

```powershell
& $godot --headless --path . --quit-after 10
& $godot --headless --path . --script res://tests/test_phase0_smoke.gd
& $godot --headless --path . --script res://tests/test_word_provider.gd
& $godot --headless --path . res://tests/test_phase1_runner.tscn
```

## Project Docs
- Spec: [AGENTS.md](AGENTS.md)
- Product record: [PRODUCT.md](PRODUCT.md)
- Decisions: [docs/DECISIONS.md](docs/DECISIONS.md)
- Assets & licenses: [docs/ASSETS.md](docs/ASSETS.md)
- Progress: [docs/PROGRESS.md](docs/PROGRESS.md)
- Deferred ideas: [docs/BACKLOG.md](docs/BACKLOG.md)
