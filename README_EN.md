# Clerk (Shift Yourself)

A pixel-art office career in the cold neon of the 1980s, made for **GitHub Game Off 2026**
(theme: **SHIFT**). Godot 4.7.2, GDScript. Russian documentation: [README.md](README.md).

You start as an intern in a grey basement archive and climb five floors to the boss's red chair.
**Hold the left Shift (or K) and you become the Shark:** black shades, and the whole office sinks
into slow motion around you — colleagues, thieves, the clock and every deadline — while you move a
little faster and earn 30% more reputation. Every second in the mask raises suspicion and makes
you hungry sooner; a starving clerk cannot be the Shark.

## Play
- **Windows build:** download `Clerk.zip` from the itch.io page, unzip, run `Clerk.exe`.
- **From source:** install Godot 4.7.2, import `project.godot`, press F5, or run
  `godot --path .` in this folder.

## Controls
| Key | Action |
|---|---|
| WASD / arrows | move, choose in menus |
| E / Space / Enter | act, talk, take |
| Left Shift (hold) or K | the Shark (in the office) |
| Q | hand work to your assistant (from the manager's floor) |
| Esc | pause; end the working day |
| M | mute |

"How to play" in the main menu and the pause menu explains every mechanic. The language follows
the system (English or Russian) and can be switched in Settings in the main menu.

## How the game works
- Tasks from colleagues marked "!" with deadlines and short mini-games: sorting, copying,
  filing, reports, phones, coffee, stamps, contracts, meetings. A daily quota; three warnings
  mean a demotion.
- Reputation earns promotions once you own the suit, watch and business cards the position asks
  for. Buy them on the evening street (bar, shops, diner, pharmacy, barber, car dealer, the alley).
- Hunger, lunch, haircuts, work thieves, rush tasks, daily events, an assistant, your own office.
- Five floors, four difficulties, a new office layout every run; saves every morning. A letter
  from the boss can spin the wheel of fate: nothing, demotion or firing.
- Content note: stylised violence in a short alley scene (shadows on a wall, blood can be
  switched off) and in the ending.

## How it was made
- Art: every sprite is drawn by Aseprite Lua scripts (`tools/aseprite/make_*.lua`) into
  `art_src/*.aseprite` and exported to `assets/` (`tools/export_all.ps1`).
- Sound and music: synthesized by code (`scripts/synth.gd`, `tools/make_music.py`,
  `tools/make_work_music.py`). The pixel font lives in `assets/fonts/pixel_font.txt`.
- Numbers of the balance: `data/balance.gd`; texts: `data/texts_en.json`, `data/texts_ru.json`.
- Code map: [docs/CODEMAP.md](docs/CODEMAP.md). No third-party assets.
- Built with the help of AI (Claude Code): code, art scripts, sound synthesis and texts; the
  author directed the design and playtested.

## Tests
```
godot --headless --path . res://tests/test_runner.tscn     # exit code 0 = OK
godot --headless --path . res://tests/playthrough.tscn     # a bot plays the whole career
```
