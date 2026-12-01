# Карта кода

Сначала эта таблица, потом поиск по имени функции. Не читай большие файлы целиком.
Файл создаётся командой `python tools/codemap.py`; таблицу правь в `tools/codemap.py`.

## Где что менять
| Задача | Где |
|---|---|
| Числа баланса | `data/balance.gd` (разделы с заголовками) |
| Тексты | `data/text_parts/<область>_ru.json` и `_en.json` поверх `data/texts_<язык>.json` |
| Состояние забега, сохранение, понижение, повышение | `autoload/game_state.gd`, `autoload/save_manager.gd` |
| День в офисе, кнопка действия, камера | `scripts/office.gd` (`nearest`, `interact`, `use_object`, `end_day`) |
| Стрелки, «!», рамки, полоски над людьми | `scripts/markers.gd` |
| Поручения и цепочки шагов, срочные поручения | `scripts/task_manager.gd` (`add_offer`, `make_rush`, числа `RUSH_*`); мини-игры `scripts/activities/`, окно `scripts/minigame.gd` |
| События дня (премии, проверка, ксерокс, аврал, тихий день) | `scripts/day_events.gd` (`choose`, `next_day`, эффекты), числа `DAY_EVENT_*`, `DAY_EVENTS`; проверка `tests/check_events.tscn` |
| Сотрудники и их ходьба | `scripts/employee.gd`, `scripts/staff.gd`, `data/staff.json` |
| Воры / обед и столовая / расправа и подозрения | `scripts/thieves.gd` / `lunch.gd`, `canteen.gd` / `suspicion.gd` |
| Сцена расправы в переулке | `scripts/reprisal.gd` (планы, камера, наклон, надписи-звуки), `cutscene_portrait.gd` (лица); все значения `data/cutscene.json` (подача — `style`); арт `tools/aseprite/make_cutscene_v2.lua` поверх `make_cutscene.lua` |
| Письмо босса и колесо | `scripts/boss_letter.gd`, `roulette_logic.gd`, экран `roulette.gd` |
| Костюмы и часы | `scripts/wardrobe.gd`, `watch_face.gd`; витрины `shop_window.gd`, `shop_wardrobe.gd` |
| Начало забега: резюме и печать HIRED | `scripts/hired.gd`, арт `tools/aseprite/make_screens_hired.lua`, звук `stamp` |
| Каталог машин и причёсок (меню, пауза, автосалон, парикмахерская) | `scripts/catalog.gd`; тексты `data/text_parts/catalog_*.json` |
| Вечерние места | `scripts/shops.gd` (что делает), `street_map.gd` (где стоит), `night_street.gd` |
| Улица: рисунок, толпа, машины, выход с работы | `street_view.gd`, `street_facades.gd`, `street_crowd.gd`, `street_traffic.gd`; выход одним куском — `office.gd` (`_leave_office`, `_walk_out`) и `night_street.gd` (`_start_arrival`, `_arrive`), проверка `tests/check_exit.tscn`; `commute.gd` больше не в игре |
| Этажи: карты, рисунок, свет | `data/floors/`, `scripts/floor_map.gd`, `office_view.gd`, `tile_loader.gd`, `lighting.gd`, `office_alive.gd` |
| Герой и люди на вид | `scripts/looks.gd`, `character_art.gd`, `autoload/art.gd` |
| Верхняя панель, блокнот, окна, меню, стиль | `scripts/hud.gd`, `notepad.gd`, `ui.gd`, `dialog.gd`, `choice_menu.gd`, `ui_theme.gd` |
| Подсказки новичку, слайды «Как играть» | `scripts/feedback_hints.gd` (`_wanted`, тексты `hints.*`), `help_window.gd` → `help_slides.gd` (слайды и их картинки, тексты `data/text_parts/help_*.json`); строка улицы — `night_street.gd` |
| Эффекты и качество, замер FPS / настройки игрока | `data/effects.json`, `autoload/effects.gd`, `tests/fps_probe.tscn` / `autoload/config.gd` |
| Звуки, музыка, громкость; прослушать все звуки | `autoload/sound.gd` (`VOLUME`, `wanted_track`), `scripts/synth.gd` (`_make_<имя>`), `tools/make_music.py`, `make_work_music.py`, `make_shark_music.py` (тема Акулы, `_fade_shark_music`); `tests/export_sounds.tscn` |
| Все проверки одной командой; план этапов, чек-лист и замечания | `tools/check_all.ps1`; `docs/PLAN.md`, `docs/PLAYTEST.md` |
| Графика: Aseprite, экспорт в PNG, загрузка | `docs/ART_PIPELINE.md`, `tools/aseprite/`, `tools/export_all.ps1`; `scripts/sprite_art.gd`, `tile_loader.gd`, `character_art.gd`, `car_art.gd` |
| Трейлер: дубли из игры, монтаж, музыка, надписи | `tools/trailer/director.gd`, `make_trailer.py`, `make_trailer_v2.py`…`make_trailer_v6.py`, `music.py`, `texts.json` |

## Правила, о которые легко споткнуться
- Экран 640×360; вид этажа и улицы увеличен вдвое (`scripts/layout.gd`, `office.to_screen`).
- Godot запускать с `--quit-after N`; «OK» не считается, если в выводе есть `SCRIPT ERROR`.
- Сцены меняются только через `GameState.go`.

## Скрипты

### autoload/
- **art.gd** (241) — Art access point: every picture of the game is a PNG of assets/sprites, drawn in Aseprite (docs/ART_PIPELINE.md), filter Nearest. A PNG the game needs and cannot find is 
  `font, text_size, text_width, draw_text, texture, find, sprite, need, missing, error_texture, blit, patch, hero_look, person_look, …`
- **config.gd** (69) — Game settings: defaults from data/settings.json, the player's choices on top of them in user://settings.json. Keys: language, quality, volume, music_volume, muted, fullsc
  `get_value, first_language, set_value`
- **effects.gd** (141) — Visual effects settings and the two effects of the whole screen: the fade between screens and the shake of the world. Presets live in data/effects.json, the chosen qualit
  `load_choice, on, toggle_setting, shark_bright, set_quality, toggle, fade_in, shake, shaking, stop_shake, menu_text`
- **game_state.gd** (530) — State of the current run and the rules that change it.
  `go, take_handover, new_run, fresh_run, clean_name, repaired, level, position_id, position_floor, position_name, card_points, rep_multiplier, add_rep, add_money, …`
- **save_manager.gd** (93) — The run is saved every morning, together with the letter from the boss if one came, so quitting cannot make a letter come or go. A failed run is deleted.
  `has_save, save_run, load_run, record_warnings, record_penalty, delete_run`
- **sound.gd** (586) — Sound. A file assets/sounds/<name>.ogg, .wav or .mp3 replaces the synthesized placeholder (scripts/synth.gd). The placeholders are prepared on a worker thread at the star
  `quit_game, prepare, reload, set_volume, cycle_volume, toggle_mute, set_music_volume, cycle_music, music_text, mute_text, volume_text, play, hush, wanted_track, …`
- **stats.gd** (158) — Run statistics. They survive failures and new games.
  `defaults, record_defaults, load_stats, save_stats, record, run_started, reached_level, demoted, run_ended`
- **texts.gd** (75) — All game texts come from data/texts_<language>.json.
  `load_language, set_language, raw, balance_args, t`

### scripts/
- **actor_view.gd** (49) — A character on screen: AnimatedSprite2D over a round shadow. The node position is the feet.
  `pose`
- **assistant.gd** (183) — The hero's assistant (from the manager level): takes assignments over and does them himself, one after another - at most Balance.ASSISTANT_SLOTS at a time. He walks to th
  `create, capacity, is_busy, is_full, accept, give_back, work, goal_of, part_seconds, estimate, backlog`
- **assistant_panel.gd** (131) — The window of delegation (Q, or talk to the assistant): what he is doing now, how many assignments he can hold, and what the hero may hand over - his own papers, the erra
  `open`
- **boss_letter.gd** (93) — The letter from the boss: whether one comes this morning and what it is about. Every reason adds its own share to the chance of a letter, and the content is drawn from th
  `since_last, progress, weights, possible, chance, pick, deliver, close`
- **cabinet.gd** (204) — The hero's own office: its size, the stations in it, the rent and the assistant's wage. Everything is kept in run["cabinet"]: "level" 0..2, "stations" (ids, bought once a
  `fresh, repair, state, level, stations, slots, rent, rent_in, locked, hired, morning, pay_rent, wage, wage_paid_today, …`
- **cabinet_confirm.gd** (42) — "Are you sure?" before anything that takes money: «No» comes first and is selected, Esc means no. The same node lets Esc leave any dialog.
  `buy, ask, escape`
- **cabinet_door.gd** (10) — The shut door of an unpaid office, drawn over its doorway. The node position is the bottom-left corner of the cell (for depth sorting). Picture: tiles/cabinet_door.
- **cabinet_menu.gd** (142) — The windows of the hero's office: the room, the stations, the assistant, the rent. "host" is scripts/cabinet_office.gd; its office holds the open window in "modal".
  `open, locked_door`
- **cabinet_office.gd** (91) — The hero's office during a working day: the shut door of an unpaid one, the line of the side panel and the assistant who is hired or dismissed on the spot.
  `setup, unlock, hidden, outside, open_menu, status, sync_assistant`
- **cabinet_plan.gd** (140) — The hero's own office inside a floor plan. A plan keeps free room for the largest office; here the office of the bought size is put into it, with its work stations. Only 
  `room_width, apply`
- **canteen.gd** (52) — The canteen counter: why it is closed, or what the hero may have for lunch. The way to the counter (the queue) and the game played there are in scripts/lunch_queue.gd.
  `open, menu`
- **car_art.gd** (36) — Cars: PNG files of assets/sprites/street (car_<tier or model>.png, traffic_<name>.png; facing right, wheels on the bottom row). The game reaches this through autoload/art
  `draw_car, hero_car, traffic_car`
- **catalog.gd** (361) — The catalogue of cars and haircuts: every model with its picture, name, price and what opens it, whether or not the hero can afford it. It opens from the main menu (brows
  `open, list, price, owned, blocker, can_buy, conditions`
- **character_art.gd** (148) — Builds the animations of a character from assets/sprites/characters: 1. a whole strip characters/<name>/<animation>.png (look "sprites", first name that has one), or the 
  `frames, strip, layers, hero_strip`
- **choice_menu.gd** (182) — Vertical list of options: arrows/WASD to move, action key or mouse to choose. Option: {"text": String, "call": Callable, "enabled": bool (optional), "adjust": Callable (o
  `row_height, setup, choose`
- **commute.gd** (147) — From the office door to the evening block: on foot along the pavement, or behind the wheel of the hero's current car along the road. Short, and one key skips it. No longe
  `is_open, finish`
- **cutscene_portrait.gd** (232) — Close-up portraits of the scene in the alley. The layers are drawn in Aseprite (art_src/cutscene, exported to assets/sprites/cutscene) in key colours; here they are put t
  `layers, compose, hand, part, shadow`
- **day_effects.gd** (221) — Food, medicine and hunger. Everything is kept in the run: "satiety" falls during a working day and food brings it back; the lower it is the harder the tiredness. "snacks"
  `satiety, fatigue_at, fatigue, speed_mult, time_mult, work_mult, deadline_mult, rep_mult, day_drain, drain, eat, lunch_eaten, lunch_missed, snack_price, …`
- **day_events.gd** (120) — Events of the day: a morning may bring one of Balance.DAY_EVENTS for that working day only (from the level Balance.DAY_EVENT_FROM_LEVEL and the day DAY_EVENT_FROM_DAY, ne
  `valid, possible, choose, next_day, repair, current, value, pay_mult, rep_mult, late_mult, offer_mult, allows, thieves_out, args, …`
- **daylight.gd** (198) — Daylight from the windows: bright patches on the floor that follow the time of day (cool in the morning and from the left, short and white at noon, long, warm and from th
  `setup, apply, update, colour`
- **debug_panel.gd** (207) — Hidden panel for testing: skip a day, add reputation, money and suspicion, jump to a floor. Works only while "debug_panel" is true in the settings; the flag is read on ev
  `enabled, is_open, screen, open, close, skip_day, add_rep, add_money, add_suspicion, ask_seed, set_seed, go_to_floor`
- **dialog.gd** (117) — Modal window with a title, a text and options. Closes itself before running an option. The same window serves talks, shops, the canteen, pause and settings.
  `open`
- **difficulty.gd** (43) — The difficulty of the run: chosen before a new game and kept in run["difficulty"]. The first one is the base balance of data/balance.gd, the others multiply it (Balance.D
  `current, valid, value, price, quota, suspicion, title`
- **difficulty_select.gd** (184) — The screen between "New game" and the name: four cards, one for every difficulty, with a badge, a few words and the record of that difficulty. The panel below lists what 
  `changes, select, confirm`
- **draw_node.gd** (18) — A node that draws itself with a given function: draw.call(self). Used to split scenery into separate canvas items (lights and sorting work per item).
  `make`
- **employee.gd** (123) — An office worker: sits at a desk or walks between desks.
  `setup, frame, act, update, route, face, step_along`
- **ending.gd** (83) — The only ending. After the day in the red chair the finale in the alley is played (scripts/finale_scene.gd), then the results of the run: difficulty, days, the position r
- **feedback.gd** (177) — Reactions to what happens during a working day: coloured frames, shakes, sparks and floating numbers. It only watches the office and changes nothing there. A child of the
  `setup, react, burst, float_number`
- **feedback_hints.gd** (282) — Short "what to do next" lines for a new player. They sit in the side panel, never over the floor. A hint goes away for good once the player has done what it says. A child
  `memory, remember, forget_all, setup, learn, text_of`
- **finale_scene.gd** (76) — The finale: the scene in the alley turned round. The hero walks home the way he once waited for others, stops and breathes out, tired; out of the dark comes his assistant
  `play`
- **floor_check.gd** (432) — Can a floor plan be played? Looks at the text rows of a plan (see scripts/floor_map.gd) and says what is wrong with it. Used by the floor generator on every plan it build
  `walk_length, problems`
- **floor_gen.gd** (1303) — Builds the floors of a run. A floor is put together from rooms: which rooms stand where, how wide they are, what stands in them, where the hero's office is, the mirroring
  `layout, generate, playable, build`
- **floor_map.gd** (192) — A floor: collisions, objects, spots and pathfinding. During a run the plan is built from the run's seed (scripts/floor_gen.gd); the hand-made plans of data/floors/<id>.tx
  `load_floor, hand_made, is_wall_letter, block, unblock, is_solid, rect_free, center, cell_of, pixel_size, is_wall, cells_of, free_neighbours, path_to, …`
- **grooming.gd** (37) — The hero's hair needs a barber every Balance.HAIRCUT_EVERY days (run["haircut_day"] is the day of the last cut). Past that he looks shaggy, later a mop; it shows on his s
  `days_since, overdue, stage, price, cut`
- **help_slides.gd** (493) — "How to play" as slides: one mechanic of the game on each, a small living picture made of the game's own sprites and a few lines of text. The list on the left jumps to a 
  `open, text_of`
- **help_window.gd** (12) — The "How to play" window of the main menu and the pause menus: slides, one mechanic on each (scripts/help_slides.gd).
  `open`
- **hired.gd** (127) — The start of a new run, between the name and the loading screen: the hero's resume drops onto the boss's desk with his name and photo, and a heavy stamp hits it with "HIR
- **hud.gd** (394) — The top bar (reputation with the way to the next position and the lock of its ceiling, money, the watch, the time of day, suspicion), the panel on the right (name plate, 
  `setup, toast`
- **icons.gd** (26) — Small pixel icons of the interface, 9x9: assets/sprites/ui/icon_<name>.png, drawn in a square of SIZE. Its own colours are kept; a file with the "tint" slice takes the co
  `draw`
- **key_hints.gd** (30) — One line of key hints: [key cap] what it does, side by side, centred in the width. pairs: [[key, text], ...]; a key may hold several caps separated by spaces.
- **layout.gd** (9) — Where the office screen puts things. The floor is drawn ZOOM times larger than its pixels, so the characters are big and every pixel stays square.
- **lighting.gd** (158) — 2D lights and soft shadows of an office floor: ceiling lamps, floor lamps, windows, monitors. Everything here is switched off by the "lights" effect. The light of the win
  `light_texture, setup, add_light, add_occluder, apply, update`
- **loading.gd** (87) — Loading screen: papers rain on a nerd sitting at a computer.
- **logo.gd** (62) — The title in the manner of the eighties (assets/sprites/ui/logo_<language>): a neon halo behind it that hums and now and then stumbles (logo_<language>_glow), and a glint
- **looks.gd** (222) — Who looks how: the hero by his purchases and position, every colleague by type, floor and place in the staff list. The dictionaries are read by scripts/character_art.gd (
  `hero, person`
- **lunch.gd** (118) — The lunch break, the main event of the day: one clear window. Coming while it is open is coming on time and is rewarded; being late and missing it are the same and cost r
  `applies, is_open, update, miss, cost, worth, eat, bonus_rep, reward`
- **lunch_game.gd** (163) — Dishes slide along three shelves of the counter, from right to left. The hero moves his tray between the shelves with up and down and takes the dishes of his own order wi
  `setup, title, note, quality, x_of, press, update, hint, draw`
- **lunch_queue.gd** (502) — The queue at the canteen counter. When the lunch window opens the colleagues leave their places, hurry to the canteen, stand in one line, are served one after another and
  `setup, find_line, point_at, tail_distance, tail_point, controls, update, can_join, has_hero, ahead, join, leave, take_escape, choose, …`
- **lunch_window.gd** (27) — The canteen counter: the window of the work mini-games around the game of catching the dishes (scripts/lunch_game.gd). Esc skips it; the lunch is already eaten.
  `setup_lunch`
- **markers.gd** (262) — Names of key people, "!" over people with assignments, arrows to task targets, frames round the furniture a task is waiting at and round whatever the action button would 
- **mask.gd** (144) — Shift Yourself: while the player holds Shift during a working day the hero is the Shark - black shades and slicked hair; the world round him slows down (people, thieves, 
  `update, stop, worn, grow, reset, speed_mult, world_scale, hunger_mult, rep_mult`
- **menu.gd** (96) — The title screen: the neon lettering over the living night city, the main menu in a window on the left (the layout of the first title screen), the hero's window on the ri
- **menu_backdrop.gd** (116) — The title screen behind the menu, layer by layer, each moving at its own pace: the neon sky with twinkling stars, drifting clouds, the far city, slow cars on the road, tw
- **minigame.gd** (214) — The window of a work mini-game: frame, deadline of the task, progress strip, keys and the reaction to every answer (tick or cross, sparks, a shaking mistake). The rules a
  `setup, press, hint, quality, close, good, bad, answer_part, tremble`
- **morning.gd** (143) — Morning: the hero arrives at work and hears the news on the notice board. News slides in line by line; the announcement of a disappearance comes as a red banner. What has
  `proceed`
- **name_input.gd** (158) — Taking the job: the hero's name goes into an employee form, and the pass beside it shows the name while it is typed.
- **night_street.gd** (350) — The evening: a walk along a crowded neon block. Pick an entrance and press the action key.
  `busy, hero_on_screen, is_open, mark_visited, show_toast, fade, go_home, nearby, enter`
- **notepad.gd** (264) — The list of assignments as a clipboard: title, reward and a bar of the deadline for every task. Urgent ones are lit red, a rush one carries a bolt; a finished or failed o
  `setup`
- **office.gd** (756) — One working day on an office floor.
  `busy, day_part, clock, clock_string, time_text, status_text, advance_time, end_day, chair_ready, person_position, give_to_assistant, take_from_assistant, object_point, to_screen, …`
- **office_alive.gd** (75) — Small moving things on the furniture: steam over the coffee, bubbles in the water, blinking lamps, a working copier. One node per object, sorted together with it, so that
  `wants, setup, update`
- **office_life.gd** (44) — What colleagues are seen doing: typing, drinking coffee, chatting, resting. Pure show: it never changes tasks, relations or any number of the game.
  `update`
- **office_view.gd** (395) — Everything visible on the floor: ground, decorations, furniture, people. The office holds the rules, this node only shows them.
  `setup, update`
- **papers.gd** (48) — Sheets of paper that take off from desks and sail across the room ("particles" effect).
  `update, burst`
- **pixel_font.gd** (106) — Builds a crisp bitmap font from assets/fonts/pixel_font.txt.
  `glyphs, build`
- **player.gd** (45) — The hero: four-direction movement with simple tile collisions.
  `frame, update`
- **promotion.gd** (147) — "Welcome, you are now ... We have heard about you." plus the instruction for the new position: the work, what opened, the daily quota and what has to be bought before the
- **reprisal.gd** (779) — The reprisal in the alley as a short scene of five shots over the street: the wide shot of the two on the wet asphalt, their faces, the red axe, the blow (a flash, a free
  `open, finish, picture_name`
- **roulette.gd** (268) — A letter from the boss, then the wheel of fate: it shows every sector, how likely each is and what made it so, and spins.
  `show_wheel, spin`
- **roulette_logic.gd** (85) — Odds of the wheel of fate that follows a letter from the boss: computed from suspicion, reputation, the letter itself and everything the player did in this run.
  `weights, chances, percents, pick`
- **settings_menu.gd** (78) — The "Settings" window of the main menu and the pause menus.
  `open`
- **shark_glow.gd** (51) — The Shark's sign on the floor instead of a badge over it: a soft oval of light at the hero's feet. Cyan and breathing while the mask is ready (fed, Shift not held), a sho
  `update`
- **shark_trail.gd** (123) — What the Shark (scripts/mask.gd) leaves on the floor: neon afterimages of the hero, speed lines, dust from under his feet, papers blown off as he passes, and the shockwav
  `shockwave, update`
- **shop_art.gd** (184) — The pictures in the windows of the night street: PNG pieces of assets/sprites/shops and the people, put together into the given area.
  `person, bar, pharmacy, diner, business_card, glint, mirror, showroom, alley, home`
- **shop_wardrobe.gd** (325) — The watch shop, the atelier and the print shop of business cards: what the position asks for, the model in the shop window and on the hero (a card: in his hand), its name
  `show_shop, flip`
- **shop_window.gd** (155) — The window of a place on the night street: a neon title strip with the money, a picture of the place, a text and the options. It closes itself before running an option, E
  `open, attach`
- **shops.gd** (277) — What happens inside the places of the night street. One action per place per evening.
  `open`
- **snack.gd** (29) — The kitchen corner of a floor (the water cooler or the coffee machine with no task waiting): a snack for money, at most Balance.SNACKS_PER_DAY a day, and a free glass of 
  `open`
- **sprite_art.gd** (96) — One exported picture of assets/sprites: the PNG (frames side by side) and the facts of its sidecar <name>.json written by tools/export_all.ps1 (see docs/ART_PIPELINE.md).
  `setup, region, frame_texture, has_slice, slice, corner, draw, draw_area, draw_patch`
- **staff.gd** (64) — Who works on each floor. Ids: key characters by their id, others "f<level>_<n>".
  `floor_data, list, alive, find`
- **stats_screen.gd** (137) — Statistics of all runs: big totals, how many runs reached each position, the best result and the latest runs.
- **street_crowd.gd** (353) — The rush hour: a fixed pool of passers-by. They walk both ways along the two pavements, stroll or hurry, stop to look at windows, chat, drink coffee, go into doors and co
  `setup, active_count, fill, step`
- **street_facades.gd** (51) — The line of houses and the things standing on the pavement, in world pixels. PNG files (bottom centre on the ground line): street/office, street/<place id>, street/alley,
  `override_name, house, alley, lamp, traffic_light, prop`
- **street_map.gd** (91) — Geometry of the evening street, in world pixels. The screen shows the world ZOOM times larger, so a part of 320 x 168 world pixels is visible under the top bar. Visual la
  `doors, place, on_road, crossing_at`
- **street_traffic.gd** (324) — The evening traffic: a fixed pool of cars on two lanes and the traffic lights of the zebras. Cars follow each other, stop at red lights and for people on a zebra, honk an
  `setup, light, walk_left, clear, active_count, fill, step, honk`
- **street_view.gd** (366) — The evening street of the eighties: sky, one unbroken line of houses with neon shop fronts, pavements full of people, two lanes of traffic, lights and glow. Visual only: 
  `setup, apply, update`
- **suspicion.gd** (90) — Eliminating rivals and thieves: who may be chosen, the suspicion it brings and the reputation it frees. What is seen of it in the evening is the scene of scripts/reprisal
  `can_eliminate, targets, known_thief, gain, reward, note, plan, resolve`
- **synth.gd** (675) — Code-made placeholder sounds: 16-bit mono, 22050 Hz. One instance renders one sound and touches nothing outside of itself, so it may run on a worker thread. Loops are bui
  `render, samples, to_wav`
- **synth_file.gd** (139) — Reads the player's own sound files (.wav, .ogg, .mp3) straight from disk, without the editor import. The structure is checked first, so a broken file gives null instead o
  `read, checked_wav, valid_ogg, valid_mp3`
- **talk.gd** (45) — Conversation with a colleague: assignments and social actions.
  `open`
- **task_manager.gd** (477) — Assignments of one working day: offers, steps, deadlines, rewards. A step is {"person": id} (walk up to someone) or {"object": name, "game": name}; "carry" says the hero 
  `setup, offer_interval, person, update, copier_phase, possible, add_offer, rush_possible, make_rush, make_task, hold, offer_from, hero_count, delegatable, …`
- **thieves.gd** (352) — Work thieves among the staff. They look like everybody else but hang about other people's desks. Once a day each of them goes for the hero's work: the papers of a task fr
  `ids, count, is_thief, setup, update, controls, nearest, stop, alerts, threats`
- **tile_loader.gd** (51) — Floor objects from assets/sprites/tiles. Looked up in this order: tiles/<tile>_<floor 1..5>[/<tag>].png, then tiles/<tile>[/<tag>].png tag: "m<mask>" of joined neighbours
  `draw, find`
- **tile_node.gd** (25) — One floor object as its own canvas item (needed for depth sorting and lighting). The node position is the bottom-left corner of the cell, so y sorting works.
  `setup`
- **title_backdrop.gd** (158) — The living background of the screens around the main menu: a night city with windows going on and off, cars on the road, papers falling and (with "office") a lit window w
- **tutorial.gd** (482) — The tutorial: one step for each mechanic, shown the first time that mechanic is there. The screen dims except a window of light over the thing explained; a callout beside
  `state, is_on, is_done, start, stop, setup, place`
- **ui.gd** (110) — Small helpers for building the interface from code. The shapes and colours come from ui_theme.gd (they follow the floor), the pictures from icons.gd.
  `label, slide_in, outline, panel, window, plate, icon, keys, text_height, rect`
- **ui_theme.gd** (106) — The 80s look of the interface: colours that follow the floor (data/ui_theme.json) and the shapes every screen is built from: windows, plates, bars and key caps. Each shap
  `theme_name, colors, accent, chamfer, window, plate, stripes, bar, key_width, key_cap`
- **wall_edges.gd** (141) — Makes the walls of an office floor read against the floor, in colour and in grey: the floor pattern is calmed (calm_floor.gdshader), the floor next to a wall gets a dark 
  `floor_material, wall_modulate, edge_node, setup`
- **wardrobe.gd** (127) — Suits, watches and business cards: the models, what the hero owns and wears, and what his position asks for. kind is "suit", "watch" or "card"; a model is {"id", "tier"} 
  `models, prices, tier_price, tier_of, equipped, tier, has_watch, owns, price_of, wear, required, missing, cheapest, capped, …`
- **watch_face.gd** (112) — The clock of the top bar: the face of the watch the hero wears, or a plain gauge of the working day while he has none. Every model shows the time, how much of the day is 
  `draw, is_lunch`

### scripts/activities/
- **activity.gd** (149) — Base of one work activity. The window (scripts/minigame.gd) owns the frame, the progress strip and the reactions; an activity holds its rules and draws its own picture.
  `start, setup, press, update, draw, hint, quality, title, note, advance, mistake, spoil, pic, patch, …`
- **coffee.gd** (117) — Coffee: E starts pouring, E again stops at the line; then the sugar the order asks for.
  `setup, title, note, zone, press, update, hint, draw`
- **contract.gd** (101) — A contract: read the clauses (accept what is within our limit, refuse the rest), then sign it - one arrow per stroke of the pen.
  `setup, title, note, press, hint, draw`
- **copier.gd** (139) — The copier: put the original straight, set the number of copies, wait, take them. The state lives in the task, so the machine goes on copying while the hero is away.
  `setup, title, note, press, update, hint, draw`
- **file.gd** (77) — Filing into the archive: a numbered document goes into the gap of a drawer where the numbers stay in order. Left and right choose the gap, E puts it in.
  `setup, wanted, press, hint, draw`
- **jam.gd** (56) — A paper jam: pull the sheet out with the down arrow, a little at a time. Pulling while it is still tight tears it.
  `setup, press, update, hint, draw`
- **meeting.gd** (70) — A meeting: press E while the marker is in the green zone.
  `setup, zone_width, update, press, hint, draw`
- **paper.gd** (63) — The printer is out of paper: fill the tray up to the mark and close it. Up adds a bundle, right adds one packet, down takes one out.
  `setup, title, press, hint, draw`
- **phone.gd** (82) — A phone call: pick up with E, then send every caller to the right department.
  `setup, title, note, press, hint, draw`
- **report.gd** (113) — A report at the computer: first type the text (arrows in order), then enter a figure digit by digit and send it.
  `setup, title, note, press, hint, draw`
- **sort.gd** (61) — Sorting papers into coloured folders: left, up or right.
  `setup, press, hint, draw`
- **stamp.gd** (66) — Stamps: move the stamp over the dotted box with the arrows and press E. The closer to the box, the better; a print cannot be taken back.
  `setup, press, hint, draw`

### tests/
- **balance_sim.gd** (863) — Balance simulator: plays working days with the real task logic, rules and real walking distances - the quality of every activity, the lunch queue and its counter game, ti
- **check_art.gd** (214) — The art pipeline: every exported PNG loads and matches its sidecar, and the loaders put pictures together as docs/ART_PIPELINE.md says (checked with pictures made here in
- **check_cabinet.gd** (330) — Checks of the hero's office: state and old saves, rent and wage, task filtering, the menu and the shut door in a real office, the confirmation of purchases. Never touches
- **check_characters.gd** (294) — Characters, watches and shops. Headless: checks only. Windowed with a folder after "--": also saves contact sheets and shop screens there. godot --path . res://tests/chec
- **check_cutscene.gd** (419) — The scene in the alley: art for every possible target and every look of the hero, the order of the shots, skipping at any moment, the time scale, the "blood" setting and 
- **check_evening.gd** (367) — The evening's rules and pictures: the last warning, medicines, food and tiredness, the pharmacy and the diner, the marks over thieves and targets, the scene in the alley.
- **check_events.gd** (278) — Checks of the events of the day (scripts/day_events.gd): when a morning brings one and which, never two mornings in a row, the save and old saves, the announcement and th
- **check_exit.gd** (136) — The way out of the office after the day as one unbroken piece: from the summary the hero walks to the elevator by himself, the panels fade, the street comes up without a 
- **check_floorgen.gd** (251) — Checks of the floor generator over many seeds. godot --headless --path . res://tests/check_floorgen.tscn --quit-after 40000            1000 seeds a level godot --headless
- **check_lunch.gd** (548) — Checks of the lunch queue and the counter game on every floor with lunch: the line on the floor, the rush of the colleagues, the hero early and late in the queue, Esc and
- **check_office.gd** (351) — Checks of the office floors: the hand-made plans and generated ones, walked with the hero's real collision box (many more seeds: tests/check_floorgen). godot --headless -
- **check_rules.gd** (695) — Checks of the rules: the reputation cap, lunch, work thieves, rewards for disappearances, the letter from the boss and the wheel of fate. Prints the measured frequencies.
- **check_sound.gd** (267) — Checks of the sound: every placeholder renders, the music has its own volume (old settings without it still load), the right track plays in each place, and the signals of
- **check_street.gd** (332) — Checks of the evening street. Headless: simulates several minutes of the crowd and the traffic and asserts that cars stay in their lanes and people leave the pavements on
- **check_ui.gd** (349) — Screenshots of the interface, four to a picture. Never touches the player's files. godot --path . res://tests/check_ui.tscn --quit-after 6000 -- <folder> <name> <lang> <s
- **check_ui_flow.gd** (158) — The interface screens by keyboard only: menu, form, loading, pause, settings, morning, letter, wheel, promotion, statistics.
- **check_work.gd** (694) — Checks of the work activities: every kind of assignment is taken, played and finished in the real office with key events, as badly and as well as possible; Esc, expiry, t
- **debug_run.gd** (464) — A bot drives the hidden debug panel with real key events. First run: from the menu through the office, the night street and the morning screen, jumping floors with the pa
- **export_sounds.gd** (64) — Writes every sound of the game to build/sounds_preview/<name>.wav, so that each can be listened to on its own: the code-made placeholders of autoload/sound.gd (a loop twi
- **fps_probe.gd** (64) — Frame rate of the office or the evening street at a chosen quality, in a real window. Never touches the player's files. godot --path . --disable-vsync res://tests/fps_pro
- **playthrough.gd** (710) — A bot plays the whole game from a new run to the finale through the real screens, with key events only: menu, name, loading, every floor on foot and with every mini-game,
- **screenshot.gd** (32) — Developer tool: renders a scene and saves a PNG. godot --path . res://tests/screenshot.tscn -- <scene> <level 0..4> <out.png> [frames]
- **test_runner.gd** (1367) — Headless check: every script loads and every scene starts. Exit code 0 means OK.
- **walkthrough.gd** (1157) — A bot that plays the game by pressing keys: it walks the real floors, talks, takes assignments, plays every mini-game, stops thieves, eats lunch, shops on the night stree
