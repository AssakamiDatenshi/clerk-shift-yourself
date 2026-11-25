# Clerk - project rules

The source of truth about the game: [GAME_DESIGN.md](GAME_DESIGN.md). Log: [PROGRESS.md](PROGRESS.md),
decisions: [QUESTIONS.md](QUESTIONS.md), replacing art and sound: [ASSETS.md](ASSETS.md).

## Language
Everything in the project is in English: game texts, documents, comments, names, commit messages.

## Engine
Godot 4.7.2 (GDScript, 2D, gl_compatibility renderer). Window 1280x720, base resolution 640x360.

## Run
PowerShell, from the repository root:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe" --path .

Headless check (exit code 0 means OK):

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn

The whole game, played by a bot from the menu to the finale:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn

## Folders
- `scenes/` - scenes (minimal .tscn files: root node + script, UI is built in code)
- `scripts/` - player, employees, assistant, tasks, scales, suspicion, screens
- `data/` - `texts.json` (all texts), `balance.gd` (all numbers), positions, staff, floor maps
- `assets/` - sprites, sounds, fonts (a missing file falls back to a code placeholder)
- `autoload/` - singletons: run state, saves, statistics, sound, texts, art
- `tests/` - automatic checks and a screenshot tool

## Code conventions
- GDScript, tab indentation, static types where they do not get in the way.
- File and variable names in snake_case.
- No game text in .gd files: only `Texts.t("key")`.
- No balance numbers outside `data/balance.gd`.
- Use autoloads and `preload` instead of `class_name`, so a fresh clone runs without the editor.
- Sprites: PNG from Aseprite, 32x32 grid, Nearest filter.
- Git: main branch only, no history rewriting. Commit after each stage.
- Do not invent a story or dialogue beyond the design. Violence only in the finale, without detail.
