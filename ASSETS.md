# Assets

Everything is drawn by code until a file appears. To replace art, put a file with the right name into
the folder below and start the game. No code changes are needed.

## Rules
- PNG exported from Aseprite, **32x32 pixel grid**, transparent background, full colour.
- Filter is Nearest (project default).
- Floor colourfulness is applied by a shader, so do not paint the basement grey yourself
  (strength per floor: `data/positions.json`).
- A custom font goes to `assets/fonts/main.ttf`.

## Characters: `assets/sprites/characters/`
Sprite sheet: **rows = down, left, right, up** (in this order), **columns = animation frames**,
each cell 32x32. A two-frame walk is a 64x128 PNG. A single 32x32 picture also works.
Aseprite: File > Export Sprite Sheet, with one row per direction.

| File | Who |
|---|---|
| `hero_suit0.png`, `hero_suit1.png`, `hero_suit2.png` | hero in a cheap, decent, expensive suit |
| `hero.png` | hero, used when there is no file for the suit |
| `assistant.png` | assistant |
| `staff_sycophant.png`, `staff_workaholic.png`, `staff_gossip.png` | employee types |
| `staff.png` | any employee without a type file |
| `grimsby.png`, `gene.png` | key characters, floor 1 |
| `brooks.png`, `max.png` | floor 2 |
| `paula.png`, `edward.png` | floor 3 |
| `sterling.png`, `inga.png` | floor 4 |
| `howard.png`, `roman.png` | floor 5 |

## Floor tiles and objects: `assets/sprites/tiles/`
32x32 each. Add `_1` ... `_5` to a name for a floor-specific version (`desk_1.png` is the basement
desk). An object taller than 32 px (for example 32x64) is aligned to the bottom of its cell.

`floor.png`, `carpet.png`, `roof_floor.png`, `roof_edge.png`, `wall.png`, `glass.png`, `desk.png`,
`my_desk.png`, `shelf.png`, `sort_table.png`, `plant.png`, `elevator.png`, `cafeteria.png`,
`meeting_table.png`, `boss_desk.png`, `red_chair.png`, `paper.png`

## Floor maps: `data/floors/floor_N.txt`
Text, 30x21 characters, one character per cell.

| Char | Meaning | Char | Meaning |
|---|---|---|---|
| `.` | floor | `#` | wall |
| `,` | carpet | `G` | glass wall |
| `^` | roof floor | `~` | roof edge / window |
| `@` | hero start | `E` | elevator |
| `M` | hero desk | `D` | desk |
| `S` | archive shelf | `T` | sorting table |
| `C` | canteen counter | `R` | meeting table |
| `W` | boss desk | `K` | red chair |
| `P` | plant | `s` | seated employee |
| `w` | walking employee | `a`, `b` | key characters |

## Sounds: `assets/sounds/`
`<name>.wav` or `<name>.ogg` replaces the synthesized placeholder.

| Name | Sound |
|---|---|
| `type`, `paper`, `phone` | office noises |
| `crowd`, `city`, `music` | evening street loops (looped automatically) |
| `laugh`, `car` | evening street one-shots |
| `click`, `done`, `fail`, `tick`, `axe` | interface, task result, roulette, finale |
