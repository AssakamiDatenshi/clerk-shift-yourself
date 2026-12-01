# Clerk (Shift Yourself)

A pixel-art office career in the cold neon of the 1980s, made for **GitHub Game Off 2026**
(theme: **SHIFT**). Godot 4.7.2, GDScript. Russian documentation: [README_RU.md](README_RU.md).

You start as an intern in a grey basement archive and climb five floors to the boss's red chair
on the roof. **Hold the left Shift (or K) and you become the Shark:** black shades, slicked-back
hair, a driving synth track, and the whole office sinks into slow motion around you —
colleagues, thieves, the clock and every deadline — while you move a little faster and earn 30%
more reputation. Every second in the mask raises suspicion and makes you hungry sooner, and a
starving clerk cannot be the Shark. A soft glow at your feet tells you when the Shark is ready.

## How SHIFT is the game
- **Shift, the key:** the Shark is a held button, a choice every few seconds — slow the world
  to beat a deadline, or stay a quiet clerk and keep suspicion and hunger down.
- **Shift, the change:** each promotion moves you up a floor, and the office shifts with you —
  from a dull grey archive to an open space, glass meeting rooms, the directors' floor and the
  roof, brighter and richer every time. Your suit, watch, cards, haircut and car change too.
- **Shift, the work day:** after the day shift comes the night street — a bar, shops, a diner,
  a pharmacy, a barber, a car dealer… and the alley, where rivals can quietly disappear.

## Play
- **In the browser:** on the itch.io page (click the game once to turn the sound on).
- **Windows:** download `Clerk.zip` from the itch.io page, unzip, run `Clerk.exe`. SmartScreen
  may warn about an unknown publisher: *More info → Run anyway*.
- **From source:** install Godot 4.7.2, import `project.godot`, press F5, or run
  `godot --path .` in this folder.

The game starts in English; Russian can be switched on in *Settings* in the main menu.

## Controls
| Key | Action |
|---|---|
| WASD / arrows | move, choose in menus; left/right change the volume in Settings |
| E / Space / Enter | act, talk, take |
| Left Shift (hold) or K | the Shark (in the office) |
| Q | hand work to your assistant (from the manager's floor) |
| Esc | pause; end the working day |
| M | mute |

A new game asks *"Would you like a tutorial?"*. The tutorial explains each mechanic once, the
first time it appears, with the clock stopped while you read; it can be skipped, and taken again
from the main menu or the pause menu. *How to play* in both menus explains every mechanic with a
small live picture.

## How the game works
- Tasks from colleagues marked "!" with deadlines and short mini-games: sorting, copying,
  filing, reports, phones, coffee, printers, stamps, contracts, meetings. A daily quota; three
  warnings mean a demotion.
- Reputation earns promotions. Money buys the suit, watch, business cards, haircuts, lunch and
  a car on the evening street.
- Hunger and lunch, work thieves, rush tasks, daily events, an assistant, your own office.
- Five floors, four difficulties, a new office layout every run; the game saves every morning.
  A letter from the boss can spin the wheel of fate: nothing, a demotion or the sack.
- Content note: stylised violence in a short alley scene (shadows on a wall; blood can be
  switched off in Settings) and in the ending. No gore.

## Settings and accessibility
Volume and music sliders, mute (M), graphics quality, fullscreen; screen shake, bright flashes
and blood can each be switched off. The Shark listens to the **left** Shift or K only (holding
the right Shift for 8 seconds opens Windows Filter Keys).

## How it was made
- **Art:** every sprite is drawn by Aseprite Lua scripts (`tools/aseprite/make_*.lua`) into
  `art_src/*.aseprite` and exported to `assets/` (`tools/export_all.ps1`). The pixel font is
  described pixel by pixel in `assets/fonts/pixel_font.txt`.
- **Sound and music:** synthesized by code — the sound effects by `scripts/synth.gd`, the menu,
  office and Shark themes by `tools/make_music.py`, `tools/make_work_music.py` and
  `tools/make_shark_music.py`.
- **Balance:** every number lives in `data/balance.gd`; texts in `data/texts_en.json`,
  `data/texts_ru.json` and `data/text_parts/`. Code map: [docs/CODEMAP.md](docs/CODEMAP.md).
- **Licenses and credits:** [CREDITS.md](CREDITS.md). No third-party assets, no real brands.

### Use of AI
The game was made with Claude Code (an AI coding assistant). AI wrote the code, the Aseprite
scripts that draw the sprites, the sound and music synthesis, the texts and the trailer
scripts. The author came up with the game, directed the design, art and sound, playtested and
decided what stays.

## Building
```powershell
# Windows
godot --headless --path . --export-release "Windows Desktop" build/Clerk.exe
# Browser: the sounds are rendered ahead of time, because a web build has no threads
godot --headless --path . res://tools/web_sounds.tscn
godot --headless --path . --export-release "Web" build/web/index.html
```
The Godot 4.7.2 export templates must be installed. More details (in Russian): [README_RU.md](README_RU.md).

## Tests
```
godot --headless --path . res://tests/test_runner.tscn     # exit code 0 = OK
godot --headless --path . res://tests/playthrough.tscn     # a bot plays the whole career
godot --headless --path . res://tests/debug_run.tscn       # the finale and the sack by the wheel
godot --headless --path . res://tests/balance_sim.tscn     # the balance in numbers
```
Set the environment variable `CLERK_BOT_TUTORIAL=1` to let the bots take the tutorial too.
