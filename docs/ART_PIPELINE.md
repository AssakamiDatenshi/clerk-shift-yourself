# Art pipeline

Every picture of the game is pixel art drawn with Aseprite (1.3, Lua API) by the scripts of
`tools/aseprite/`, saved as a source `art_src/**/*.aseprite` and exported to the PNG files of
`assets/sprites/`. The list of all pictures with sizes is in [ASSETS.md](../ASSETS.md)
(inventory). Code drawing remains only as a fallback while a PNG is missing.

## Commands (PowerShell, repository root)

    powershell -ExecutionPolicy Bypass -File tools\aseprite\generate.ps1 -Name office_plant
    powershell -ExecutionPolicy Bypass -File tools\export_all.ps1

* `generate.ps1 [-Name x]` runs `tools/aseprite/make_x*.lua` (all generators without `-Name`).
  A source that already exists is **kept**: the user edits sources by hand and afterwards runs
  only `export_all.ps1`. `-Force` (only with `-Name` or `-Only <part of a path>`) draws again.
* `export_all.ps1 [-Only text]` exports every source. A full run also removes PNG files that an
  earlier export made and no source makes any more. Output is deterministic (a second run says
  `0 changed`).
* Both find Aseprite by `-Aseprite <path>`, `$env:ASEPRITE`, PATH, Program Files, the Steam
  libraries, and say so clearly if there is none.
* Look at pictures (enlarged contact sheet; read the PNG afterwards):

      & "D:\steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param dir=assets/sprites/tiles `
        --script-param only=plant --script-param out=C:/Temp/sheet.png --script-param scale=8 `
        --script tools/aseprite/preview.lua | Out-String

* Today's placeholders as references (look only, never import or trace them):
  `godot --path . res://tests/art_refs.tscn --quit-after 3000 -- <folder>` (windowed) writes
  PNG files named like the targets, `sizes.json` (frame size, origin, frames) and
  `characters/looks.json` (colours, hair style, pose of every person).
* What is still code-drawn: add `--art-log` to any run of the game or of a test; every missing
  picture prints `ART MISSING assets/sprites/...png` once. Only code that asks for a PNG can
  report it, so adding the hook is part of drawing a picture that has none yet.
* `res://tests/check_art.tscn` checks every exported PNG against its sidecar and the loaders;
  windowed with `-- <folder>` it saves shots of the office.

## File conventions

Everything follows from the source file; there is no list of files to maintain.

| In the .aseprite | Result |
|---|---|
| path `art_src/<dir>/<name>.aseprite` | `assets/sprites/<dir>/<name>.png`, frames side by side |
| animation tags | one strip per tag: `<dir>/<name>/<tag>.png` |
| top-level layer groups `@x` | one export per group: `<name>_x...` (layers outside groups are common) |
| slice `origin` (its top-left pixel) | the point of the frame the game draws at |
| slice `foot` | where the game draws the soft shadow of furniture (`s:foot`) |
| slice with a centre (`s:patch`) | nine-patch borders |
| slice `tint` (`s:tint`) | the picture is white/grey and takes the game's colour |
| other slices | named rectangles (watch `dial`, `time`, ...) |
| layers named `_...`, hidden layers | not exported |

Next to every PNG the export writes `<png>.json`: `src`, `w`, `h`, `frames`, `origin`, `patch`,
`tint`, `slices`. Never edit PNG or JSON by hand. After adding files run
`godot --headless --path . --import` once (creates the `.import` files that are committed).

Style: the spirit of the eighties, release quality; dark outline (`ink`), 2-3 tone cel shading,
light from the upper left; transparent background; **exactly the size of the placeholder**
(ASSETS.md), same anchors. Layers of a drawing, bottom up: `shadow` (rim, painted shadows),
`color`, `shade`, `outline`, `light`.

## Library `tools/aseprite/lib/clerk.lua`

```lua
local A = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*[/\\])") or "") .. "lib/clerk.lua")

A.sprite("tiles/bin", { w = 32, h = 32, frames = 2, groups = { "1", "2", "3", "4", "5" } }, function(s)
	s:origin(0, 0)                  -- top-left of the 32x32 cell inside the frame
	s:foot(8, 16)                   -- soft shadow under it (x, w in cell pixels); after origin
	for floor = 1, 5 do
		local p = A.floor(floor)    -- colours of data/palettes.json
		for frame = 1, 2 do
			local c = s:canvas { group = floor, frame = frame }
			local metal = A.ramp(p("metal"))
			c:on("color"):poly({ 9, 12, 23, 12, 21, 30, 11, 30 }, metal.base)
			c:shade_side(1, 0, 0.25, 3)
			c:on("light"):vline(12, 14, 12, metal.light)
			c:outline(A.color("ink"))
		end
	end
end)
A.done()                            -- the last line of every generator
```

* Sheet: `A.sprite(path, {w, h, frames | tags = {{name, count, fps}}, groups}, draw)`;
  `s:canvas{group=, tag=, frame=}` (frames count from 1); `s:origin`, `s:foot`,
  `s:patch(l,t,r,b)`, `s:tint()`, `s:slice(name,x,y,w,h)`.
* Colours: `A.hex`, `A.rgb`, `A.color(name)` (`tools/aseprite/palette.json`), `A.floor(n)(key)`,
  `A.ui("menu"|n, key)` (`data/ui_theme.json`), `A.lighten`, `A.darken`, `A.mix`, `A.alpha`,
  `A.ramp(c)` = `{dark, shade, base, light, shine}`.
* Canvas: `on(layer)`, `px`, `rect`, `frame`, `hline`, `vline`, `line`, `ellipse(cx,cy,rx,ry)`,
  `disc(cx,cy,r)`, `poly{x,y,...}`, `map(x,y,rows,legend,{mirror=})` (legend values may be
  `A.shade(c)` / `A.light(c)`), `box` (outlined block), `dither`, `shade_rect`,
  `shade_side(dx,dy,amount,depth)`, `outline(ink,{rim=,diagonal=})`, `mirrored(axis,fn)`,
  `shift(dx,dy,fn)`, `flip()`, `paste(canvas,dx,dy)` with `A.canvas(w,h)`, `erase`, `get`,
  `covered`. Drawing opaque pixels on `color` removes shading and outline under them, so paint
  back to front and call `outline` last.

Finished samples to follow: `make_office_plant.lua` (tile, floor groups, looks, foot slice) and
`make_characters_grimsby.lua` (a character with all 16 animations from pixel maps).

## Godot side

`autoload/art.gd`: `Art.sprite(name)` returns a `scripts/sprite_art.gd` or null and reports the
missing path; `Art.find(name)` is silent (optional pieces); `Art.blit(ci, name, at, frame,
color, anchor, scale) -> bool`; `Art.patch(ci, name, rect, frame, color) -> bool`;
`Art.texture(name)`. A new hook looks like this:

```gdscript
if not Art.blit(self, "screens/morning_sky", Vector2.ZERO):
	_draw_city()
```

Keep Nearest and integer positions and scales; never change sizes, anchors, collisions or
behaviour. Text stays printed by the font. Effects keep asking `Effects.on`. Remove the code
drawing only at the very end (the integrator's step), when `--art-log` is silent.

## Rules for parallel workers

Each category edits only its own sources, generators and code files. Generators are named
`make_<category>_<anything>.lua`; shared helpers of a category go into
`tools/aseprite/lib/<category>.lua`. Nobody edits `lib/clerk.lua`, `export.lua`,
`palette.json` colours already used, `autoload/art.gd` or `scripts/sprite_art.gd` — ask the
integrator (adding new names to `palette.json` is fine with a small edit). Run
`export_all.ps1 -Only <your folder>` while others work. Do not commit.

| Category | Generators, sources | Code files it may change |
|---|---|---|
| characters | `make_characters*`; `art_src/characters/` | `character_art.gd`, `looks.gd`, `char_painter.gd`, `actor_view.gd` |
| office | `make_office*`; `art_src/tiles/` except `paper`, `axe` | `tile_loader.gd`, `tile_art.gd`, `tile_extra.gd`, `tile_node.gd`, `cabinet_door.gd` |
| street | `make_street*`; `art_src/street/` | `street_view.gd`, `street_facades.gd`, `street_crowd.gd`, `street_traffic.gd`, `car_art.gd`, `commute.gd`, `night_street.gd` |
| interface and screens | `make_ui*`, `make_screens*`, `make_shops*`; `art_src/ui/`, `screens/`, `shops/` | `ui_theme.gd`, `ui.gd`, `icons.gd`, `hud.gd`, `notepad.gd`, `choice_menu.gd`, `dialog.gd`, `key_hints.gd`, `menu.gd`, `title_backdrop.gd`, `logo.gd`, `loading.gd`, `name_input.gd`, `morning.gd`, `promotion.gd`, `roulette.gd`, `stats_screen.gd`, `ending.gd`, `shop_window.gd`, `shop_art.gd`, `shop_wardrobe.gd`, `cabinet_menu.gd`, `feedback_hints.gd`, `tools/make_icon.py` |
| cutscene (the alley scene) | `make_cutscene*`; `art_src/cutscene/` | `reprisal.gd`, `cutscene_portrait.gd`, `data/cutscene.json` |
| items and effects | `make_items*`, `make_fx*`; `art_src/watches/`, `lunch/`, `activities/`, `fx/`, `markers/`, `tiles/paper`, `tiles/axe` | `watch_face.gd`, `minigame.gd`, `activities/*.gd`, `lunch_game.gd`, `lunch_queue.gd`, `office_view.gd`, `office_alive.gd`, `markers.gd`, `papers.gd`, `feedback.gd` |

## Category notes

### Characters (`assets/sprites/characters/`)
* 32x32 frames, feet on row 30, strips per animation: `idle_`, `walk_`, `carry_` (down, left,
  right, up), `pickup`, `desk`, `drink`, `talk`. Any frame count; speeds are fixed in
  `char_painter.gd` (FPS). Draw all 16 for everybody (passers-by too), otherwise the unused ones
  are reported as missing. The assistant also has `raise_down` (3 frames: the finale).
* Targets: 10 key people, `assistant`, 58 colleagues `f<floor 0-4>_<n>` (12, 13, 12, 12, 9),
  20 `passerby_<n>`. Their looks follow `looks.gd`; take them from the reference
  `characters/looks.json` (copy what a generator needs into `tools/aseprite/data/`). `desk`
  numbers: 0 type, 1 chin on hand, 2 reading, 3 phone, 4 writing, 5 sip, 6 hands behind head.
* `make_characters_grimsby.lua` holds a working rig (heads as pixel maps, legs, torso, arms,
  props); turn its general parts into `lib/characters.lua`.
* The hero is composed at run time from `characters/hero/<part>/<animation>.png`, bottom up:
  `<suit>_body`, `<suit>_pads` (optional), `head_<neutral|smile|smug|tired>`, `hair_<0..2>`,
  `glasses_<1|2|3|5>`, `<suit>_front` (optional: what comes before the face), `watch_<model>`,
  `car_1..3`. Sources: `hero/<suit>.aseprite` with groups `@body @front @pads`, and
  `hero/head.aseprite` with groups `@neutral...`, or one file per part. Export every animation
  of every needed layer (empty frames are fine). Paint skin with `A.ramp(A.color("skin_1"))`:
  the game swaps these five colours for the pale skin and for the shop dummy. For a tired hero
  the game lowers head, hair and glasses by 1 px (idle, walk, carry, desk, drink). The dummy of
  the atelier is the `_body` layer alone, rows 17-31.
* The wrist of the watch: front view about (22,22).
* A whole strip `characters/hero_<suit>/...` still overrides the layers (the user's own art).

### Office (`assets/sprites/tiles/`)
* Frame number = the look the plan asks for modulo the frame count: grounds, walls, furniture
  and decor use 0..7, `desk` 0..15, `office_chair` 0..14, `side_window` 0 left / 1 right.
* Per floor: groups `@1`..`@5` (`<name>_<floor>`); one file without groups if all floors share
  it. Draw only the floors listed in ASSETS.md (more do no harm).
* `glass`, `meeting_table`, `boss_desk`, `roof_edge`: tags `m<mask>`, bits UP 1, DOWN 2, LEFT 4,
  RIGHT 8 (glass, tables: joined neighbours; roof edge: sides with roof).
* `wall`: tags `s<style>` (0 usual, 1 tiled, 2 brick, 3 wood, 4 accent, 5 light). `window`,
  `board`, `clock`, `door`, `sign` are transparent overlays without style tags: the game draws
  the wall first (their placeholder references still include the wall).
* Furniture taller than a cell: bigger frame with `origin`. Contact shadow: `s:foot(x, w)` with
  the numbers of the `_foot(...)` call of the placeholder; do not paint it.
* Moving dots are drawn by `office_alive.gd` over coffee, sink, cooler, aquarium, server,
  vending, my_desk, copier at fixed points: keep those parts where they are.
* Floors, walls and wall overlays fill exactly the 32x32 cell.

### Street (`assets/sprites/street/`)
* World pixels (shown at 2x). Houses and props: bottom centre on the ground line, or an `origin`
  slice. Hooks already exist for houses (frame 0 open, frame 1 closed), alley, lamp, traffic
  lights, pavement props, hero and traffic cars (facing right, wheels on the bottom row).
* To add: sky, skyline, ground, crossings, reflections, neon boxes and plates, steam, marker,
  passer-by extras (`_paint_extra`), headlight glows, horn. Neon text stays text.

### Interface and screens (`assets/sprites/ui/`, `screens/`, `shops/`)
* Hooks exist for: windows (`window_<theme>` body, `window_frame` tinted ring, `window_shadow`),
  plates (`plate_<theme>` or `plate_fill`, plus `plate_edge`), `bar_back` + `bar_fill`,
  `button_<theme>`, `marker_<theme>`, `key_cap`, `stripes_<theme>`, `chamfer_<cut>`, icons
  (`icon_<name>`; tinted ones: 3 white mask frames main, light, dark), `logo_<ru|en>`,
  `title_back`. A pair (body and ring) is used only when both exist. `<theme>` is `menu` or
  `1`..`5`. All other screens need hooks (see above).
* Window nine-patch: 3 px frame, corner sparks at 4..6 px, so borders of 7.

### Items and effects
* Watches (hook exists, `watch_face.gd` `_assemble`): case `watches/<id>.png` 96x22, frame 0
  usual, frame 1 lunch; slices `dial` (odd square round the centre), `time`, `seconds`, `bar`;
  sheets `<id>_hours`, `<id>_minutes` (frame = position of a turn from twelve, e.g. 48 and 60
  frames of the dial's size), optional `<id>_seconds`, `<id>_marks`; `<id>_digits` (0-9, colon,
  then 11 lunch-coloured); `<id>_bar` (spent, rest, lunch, lunch over, cursor). `none.png` with
  slice `track` and `none_sun.png`. Digital models have no `dial`. A part is drawn only if its
  slice exists.
* Dishes: hook exists (`lunch/dish_<name>`, 32x32). Paper and axe: hooks exist. Everything else
  needs hooks. Activity pictures move: split them into the still background and the moving
  pieces.
