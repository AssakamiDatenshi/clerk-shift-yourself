# Ассеты

Графика делается в Aseprite: исходники `art_src/**/*.aseprite`, а PNG в `assets/sprites/`
получаются одной командой:

    powershell -ExecutionPolicy Bypass -File tools\export_all.ps1

Как устроены файлы, слои, теги и slices — [docs/ART_PIPELINE.md](docs/ART_PIPELINE.md). Полный список
арта с размерами — раздел «Инвентаризация арта» в конце. Пока для чего-то нет PNG, игра рисует
заглушку кодом и звучит синтезом; с ключом `--art-log` она печатает `ART MISSING <путь>` для
каждой такой картинки.

Свежий PNG виден сразу при запуске из исходников. Для собранной игры (`build/Clerk.exe`) нужно
собрать заново (перед этим `godot --headless --path . --import`).

## Правила
- PNG из Aseprite, **пиксельная сетка 32×32**, прозрачный фон, полный цвет.
- Файл, выгруженный из `art_src/`, не правь в `assets/sprites/`: следующий экспорт его перезапишет.
- Фильтр Nearest (настройка проекта). Офис и улица показываются в двойном масштабе, рисовать
  крупнее не нужно.
- Насыщенность и яркость этажей накладывает шейдер, поэтому не крась подвал в блёклые цвета сам.

## Цвета: `data/palettes.json` и `data/ui_theme.json`
`palettes.json` — по блоку на этаж: `saturation`, `brightness` и `colors` (пол, стены, мебель
заглушек в виде `#rrggbb` или `#rrggbbaa`). Твои PNG берут оттуда только насыщенность и яркость.
`ui_theme.json` — цвета интерфейса: меню и каждый этаж.

## Шрифт: `assets/fonts/`
Свой пиксельный шрифт нарисован текстом в `assets/fonts/pixel_font.txt` (латиница и кириллица).
Файл `assets/fonts/main.ttf`, если положить, заменяет его.

## Персонажи: `assets/sprites/characters/`
Клетка 32×32, ноги на строке 30, по центру. Каждая анимация — горизонтальная полоса:
`characters/<имя>/<анимация>.png` (ширина = 32 × число кадров; кадров может быть любое число).
Заменять можно по одной анимации: чего нет, то рисует код. Aseprite: File > Export Sprite Sheet,
Layout: Horizontal Strip, по тегу на файл.

| Анимация | Когда | Кадров в заглушке | Кадров в секунду |
|---|---|---|---|
| `idle_down`, `idle_left`, `idle_right`, `idle_up` | покой, дыхание | 4 | 2.5 |
| `walk_down`, `walk_left`, `walk_right`, `walk_up` | ходьба | 4 | 8 |
| `carry_down`, `carry_left`, `carry_right`, `carry_up` | ходьба с бумагами (стоя — 1-й кадр) | 4 | 8 |
| `pickup` | берёт бумаги (один раз) | 4 | 9 |
| `desk` | за столом, лицом к камере | 4 | 6 |
| `drink` | пьёт кофе | 4 | 3 |
| `talk` | разговаривает | 4 | 5 |

Герой собирается из слоёв `characters/hero/` (костюм, лицо, причёска, очки, часы, машина — см.
инвентаризацию). Целая полоса из таблицы ниже, если положить, заменяет все слои.

Имя папки (проверяются по порядку):

| Имя папки | Кто |
|---|---|
| `hero_suit_start`, `hero_suit_grey`, `hero_suit_corduroy`, `hero_suit_navy`, `hero_suit_pinstripe`, `hero_suit_charcoal`, `hero_suit_burgundy`, `hero_suit_black`, `hero_suit_white` | герой в этом костюме |
| `hero_suit0`, `hero_suit1`, `hero_suit2` | герой по группе костюма (уровень 0; 1–2; 3–4) |
| `hero` | герой, если нет папки для костюма |
| `assistant` | помощник |
| `grimsby`, `gene` | этаж 1: Mrs. Grimsby, Dusty Gene |
| `brooks`, `max` | этаж 2: Victor Brooks, Slick Max |
| `paula`, `edward` | этаж 3: Paula Ostrow, Edward Cole |
| `sterling`, `inga` | этаж 4: Gordon Sterling, Inga Steel |
| `howard`, `roman` | этаж 5: Howard Blackwell, Roman Vale |
| `staff_sycophant`, `staff_workaholic`, `staff_gossip` | типы сотрудников |
| `staff` | любой сотрудник без папки типа |
| `f0_0` … `f4_8` | конкретный сотрудник: этаж с нуля и номер в списке этажа |
| `passerby_0` … `passerby_19` (или один лист `passerby.png`) | прохожие: `walk_*`, `idle_*`, `carry_left`, `carry_right`, `drink`, `talk` |

Простой вариант: один лист `characters/<имя>.png`, строки — вниз, влево, вправо, вверх, столбцы —
кадры ходьбы. Он заменяет `idle`, `walk` и `carry`.

Свой спрайт героя заменяет и часы на руке, и причёску. В витрине ателье берётся `idle_down` ниже
строки 17. Заглушки описаны в `scripts/looks.gd`; у сотрудников в `desk` разные позы (печатает,
подпирает голову, читает, говорит по телефону, пишет, пьёт, руки за головой) — своя `desk.png`
заменяет позу.

В финале помощник с твоим спрайтом показывается как есть, топор рисуется рядом.

## Часы в верхней панели: `assets/sprites/watches/`
`watch_plastic_red.png`, `watch_plastic_blue.png`, `watch_digital.png`, `watch_calculator.png`,
`watch_steel.png`, `watch_gold.png`, `watch_chrono.png` — до 96×22, `none.png` — шкала без часов.
Стрелки, цифры и полоса дня собираются из отдельных листов по slices файла (docs/ART_PIPELINE.md).
PNG без slices получает время и полосу дня поверх в области x 42–94, y 4–19.

## Тайлы и предметы: `assets/sprites/tiles/`
По 32×32. Добавь `_1` … `_5` к имени, чтобы сделать вариант только для этажа (`desk_1.png`; в
Aseprite это группы слоёв `@1` … `@5`). Кадры полосы — случайные варианты предмета. Предмет без
slice `origin` прижимается к низу своей клетки. Стыки — теги `m<маска>`, стиль комнаты у стен —
теги `s<номер>`. Окно, доска, часы, дверь и табличка рисуются поверх стены (прозрачный фон,
без стилей).

**Полы и стены:** `floor`, `carpet`, `parquet`, `marble`, `kitchen`, `concrete`, `tiles`,
`meeting_carpet`, `deck`, `lino`, `herringbone`, `roof_floor`, `roof_edge`, `wall`, `wall_top`,
`glass`, `window`, `door`, `trim_top`, `trim_left` (все `.png`). Свой PNG стены заменяет и все
комнатные варианты. Кайма ковра: `rug_top`, `rug_bottom`, `rug_left`, `rug_right`.

**Мебель и предметы** (в скобках буква на карте): `desk` (D), `my_desk` (M), `office_chair`,
`shelf` (S), `sort_table` (T), `meeting_table` (R), `boss_desk` (W), `red_chair` (K),
`cafeteria` (C), `elevator` (E), `plant` (P), `printer` (O), `cooler` (H), `coffee` (F),
`boxes` (B), `paper_stack` (Q), `lamp` (L), `cabinet` (U), `sofa` (J), `board` (N), `clock` (Y),
`sign` (I), `copier` (X), `phone` (h), `stamp_desk` (t), `reception` (r), `bin` (n), `sink` (k),
`fridge` (f), `vending` (v), `round_table` (o), `armchair` (j), `coat_rack` (u),
`side_table` (q), `flipchart` (z), `server` (e), `aquarium` (i), `globe` (g), `safe` (x),
`stationery` (y), `file_cart` (l), `bench` (m), `ficus` (p), `boiler` (A). Все `.png`.

**Бумага и топор:** `paper.png`, `axe.png`. Чашка кофе в руке, пар, пузырьки и огоньки рисуются
кодом поверх.

Один PNG без тегов для `glass`, `meeting_table`, `boss_desk` и `roof_edge` заменяет все варианты
стыков.

**Декор на стенах:** `decor_pipe`, `decor_fusebox`, `decor_vent`, `decor_cobweb`,
`decor_extinguisher`, `decor_poster`, `decor_chart`, `decor_screen`, `decor_painting`,
`decor_sconce`, `decor_calendar`, `decor_portrait`, `decor_exit`, `decor_map`, `decor_notes`,
`decor_wall_shelf`, `decor_aircon`, `decor_hooks`, `decor_socket`, `decor_certificates`,
`decor_whiteboard`, `decor_menu`, `decor_mirror`, `decor_neon`, `decor_duct`.

**Декор на полу:** `decor_stain`, `decor_crack`, `decor_drain`, `decor_papers`, `decor_stripe`,
`decor_puddle`, `decor_mat`, `decor_cables`, `decor_hatch`, `decor_antenna`, `decor_tower`,
`decor_spill`, `decor_litter`, `decor_powerstrip`, `decor_runner`, `decor_arrow`,
`decor_grate`.

**Крупный декор** (прижимается к левому нижнему углу клетки): `decor_skylight`,
`decor_helipad`, `decor_logo`, `decor_rug`.

**Под потолком** (поверх людей, рисунок выше своей клетки): `decor_pendant`, `decor_tube`,
`decor_chandelier`, `decor_fan`, `decor_garland`.

**Кабинет:** `cabinet_door` (запертая дверь с замком), `side_window` (окно в боковой стене),
`decor_station_mark` (свободное место под стойку), `decor_hero_mat`, `decor_hero_rug` (коврики),
`decor_nameplate` (табличка у двери).

## Блюда на раздаче: `assets/sprites/lunch/`
`dish_soup`, `dish_cutlet`, `dish_steak`, `dish_salad`, `dish_cake`, `dish_compote`, `dish_tea`,
`dish_bun` (`.png`, 32×32, без анимации).

## Улица: `assets/sprites/street/`
Размеры в пикселях мира (на экране вдвое крупнее), привязка — низ по центру.

- Здания: `office.png` (200×132); `bar`, `watch`, `cards`, `atelier`, `barber`, `cars`,
  `home.png` (ширина 120, высота 64–112); `alley.png` (60×114); `food.png` (закусочная) и
  `pharmacy.png` (аптека).
- Соседние дома: `house_video`, `house_cinema` (ширина 90), `house_photo`, `house_post` (60), `house_6`, `house_10` (60), `house_14` (90),
  `house_17.png` (80). Неоновые вывески рисуются поверх.
- Предметы: `lamp.png`, `traffic_light_0.png` (зелёный), `traffic_light_1.png` (жёлтый),
  `traffic_light_2.png` (красный), `bin`, `hydrant`, `mailbox`, `booth`, `newsbox.png`.
- Машины носом вправо, колёса на нижней строке. Машины героя (96×48): `car_1.png` («Лада»),
  `car_2.png` (немец), `car_ferrari.png`, `car_lambo.png`. Поток (80×40): `traffic_taxi`,
  `traffic_red`, `traffic_van`, `traffic_green`, `traffic_white`, `traffic_black`,
  `traffic_blue`, `traffic_orange.png`.

## Интерфейс: `assets/sprites/ui/`
- `logo_ru.png`, `logo_en.png` — логотип титула (около 270×66).
- `title_back.png` — небо и дальний город меню, 640×360 (дорога, окно героя и бумаги рисуются
  поверх).
- `icon_<имя>.png` 9×9: `star`, `coin`, `eye`, `lock`, `sun`, `sunrise`, `moon`, `fork`, `case`,
  `check`, `cross`, `mail`, `warn`, `clock`, `person`, `suit`, `trophy`, `arrow`.

## Иконка игры: `assets/icon/`
`clerk.png` (256×256, значок окна) и `clerk.ico` (значок ярлыка). Обе рисует
`python tools/make_icon.py`; положив свои файлы с теми же именами, скрипт больше не запускай.

## Сцена расправы: `assets/sprites/cutscene/`
Исходники — `art_src/cutscene/*.aseprite`, генератор `tools/aseprite/make_cutscene.lua`
(`generate.ps1 -Name cutscene`, затем `export_all.ps1 -Only cutscene`). Все длительности и силы —
в `data/cutscene.json`. Запасной отрисовки кодом нет: файлы лежат в репозитории.

| Файл (`.png`) | Размер | Что это |
|---|---|---|
| `alley` | 320×180 | переулок на общем плане |
| `alley_glow` | 320×180 | свечение неона (прибавляется поверх, эффект `glow`) |
| `wall` | 320×180 | кирпичная стена с тенями |
| `wall_blur` | 320×180 | размытый задний план крупных планов |
| `vignette` | 320×180 | затемнение по краям |
| `puff` | 16×16 | клуб пара |
| `splat/s0` … `splat/s3` | 80×80 | пятна крови на стене и «на объективе» |
| `face_splash` | 128×150 | брызги на лице героя |
| `axe`, `axe_blade`, `axe_hand` | 180×180 | топор, маска отблеска (белая по лезвию), рука в рукаве |
| `shadow_raise`, `shadow_strike`, `shadow_stand`, `shadow_victim` | 150×180 | тела теней; срез `head` (64×54) — куда ставится голова |

**Лица** (все 128×150, накладываются друг на друга снизу вверх):
`hair_back/s3,s5,s6,s10,s11,s12,s13`; `body/<верх>` (`shirt`, `stripes`, `check`, `vest`,
`cardigan`, `jacket`, `suspenders`, `sweater`, `blouse`) и `body/suit_start` … `body/suit_white`;
`extra/scarf`, `bowtie`, `badge`; `head/male`, `head/female`; `extra/freckles`, `tired`;
`beard/b1`–`b3`; `mouth/calm`, `calm_smile`, `calm_grim`, `smirk`, `wild`, `surprise`, `fear`;
`eyes/calm`, `smirk`, `wild`, `surprise`, `fear` и те же с `_f`; `glasses/g1`–`g5`;
`brows/calm`, `calm_grim`, `smirk`, `wild`, `surprise`, `fear`; `hair/s0`–`s13`;
`extra/headband`, `earrings`, `pencil`, `sweat`.

Детали лица, `body`, `extra` и `axe_hand` нарисованы ключевыми цветами из `data/cutscene.json`
(`keys`) и их оттенками (темнее на 45% и 22%, светлее на 22% и 45%): игра заменяет их цветами
человека из `scripts/looks.gd`. Любой другой цвет остаётся как нарисован.

## Что нельзя заменить файлом
Сцены загрузки, утра, финала, окна магазинов, дневной свет, стрелка и «!»
и картинки мини-игр собраны кодом (`scripts/shop_art.gd`, `scripts/activities/`,
`scripts/daylight.gd`). В них подставляются твои персонажи, столы,
бумага, машины и топор, остальное рисуется кодом.

## Карты этажей: `data/floors/`
Этажи каждого забега собираются кодом (`scripts/floor_gen.gd`). Файлы здесь — запасные
планы на случай, если план не соберётся: `floor_N.txt` — предметы и люди (20×14 символов, этаж
5 — 20×16), `floor_N_ground.txt` — покрытия пола, `floor_N_decor.txt` — украшения. Один символ
на клетку.

Предметы — буквы из списка выше, плюс: `.` пусто, `#` стена, `G` стеклянная стена, `~` край крыши,
`V` окно в стене, `Z` дверь, `@` старт героя, `s` сидящий сотрудник, `w` ходящий, `a` и `b`
ключевые персонажи.

Покрытия (только в `_ground`): `.` пол, `,` ковёр, `:` паркет, `;` мрамор, `=` кухня, `^` крыша,
`c` бетон, `t` плитка, `m` ковёр переговорной, `d` настил, `l` линолеум, `h` паркет ёлочкой.

Буквы декора перечислены в `scripts/office_view.gd` (`DECOR`).

## Эффекты
Свет, тени, свечение, мерцание, летающие бумаги, вспышки, тряска и анимации рисуются кодом поверх
арта и работают с твоими спрайтами. Переключатели — `data/effects.json`.

## Звуки: `assets/sounds/`
`<имя>.ogg`, `<имя>.wav` или `<имя>.mp3` заменяет синтезированную заглушку; если есть несколько,
берётся первый в этом порядке. После замены перезапусти игру. Сломанный файл тихо пропускается.
WAV — PCM 8/16/24/32 бит или float 32; OGG — Vorbis. Нормализуй громкость до пика около −2 дБ:
общий баланс задан в `autoload/sound.gd` (`VOLUME`).

| Имя | Что звучит | Где |
|---|---|---|
| `hum` | гул офиса, петля около 4 с | офис, утро, загрузка |
| `type` | **один** щелчок клавиши | офис, мини-игры |
| `paper` | шорох бумаги | офис, занятия, загрузка |
| `phone` | звонок телефона | офис, звонки |
| `crowd`, `city` | толпа и город, петли около 6 с | вечерняя улица |
| `music` | музыка из бара, петля около 4 с | вечерняя улица |
| `laugh`, `cheer`, `glass` | смех, возгласы, бокалы | вечерняя улица, занятия |
| `car`, `horn` | машина, гудок | улица, выезд с работы |
| `click` | выбор в меню | все экраны |
| `done`, `fail` | удача и ошибка | офис, магазины, колесо |
| `tick` | щелчок колеса | колесо судьбы, занятия |
| `promotion` | фанфары | экран повышения |
| `steps` | шаги, около 3.4 с | финал |
| `tension` | нарастание, около 2 с | финал |
| `axe` | удар за кадром | финал |
| `alley_steps` | шаги по мокрому асфальту, около 3 с | сцена расправы |
| `breath` | дыхание, около 2,6 с | сцена расправы |
| `swing` | свист топора, 0,3 с | сцена расправы |
| `hit` | удар, после него тишина | сцена расправы |

Имена петель (`hum`, `crowd`, `city`, `music`) зацикливаются сами.

## Инвентаризация арта

Размер — кадр в пикселях; «клетка с (x,y)» — где в кадре левый верхний угол клетки 32×32 (slice `origin`).
Пути целей — внутри `assets/sprites/`, исходники — внутри `art_src/`. «Сейчас» — файл в `scripts/`, который рисует
заглушку кодом. Все цели, кроме отмеченных «готов», пока рисуются кодом. Эталоны заглушек (только посмотреть):
`godot --path . res://tests/art_refs.tscn --quit-after 3000 -- <папка>`.

### Персонажи

| Цель PNG | Где используется | Размер | Сейчас | Исходник | Заметки |
|---|---|---|---|---|---|
| `characters/grimsby/<анимация>.png` | ключевой сотрудник, этаж 1 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/grimsby.aseprite | готов (образец) |
| `characters/gene/<анимация>.png` | ключевой сотрудник, этаж 1 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/gene.aseprite |  |
| `characters/brooks/<анимация>.png` | ключевой сотрудник, этаж 2 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/brooks.aseprite |  |
| `characters/max/<анимация>.png` | ключевой сотрудник, этаж 2 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/max.aseprite |  |
| `characters/paula/<анимация>.png` | ключевой сотрудник, этаж 3 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/paula.aseprite |  |
| `characters/edward/<анимация>.png` | ключевой сотрудник, этаж 3 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/edward.aseprite |  |
| `characters/sterling/<анимация>.png` | ключевой сотрудник, этаж 4 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/sterling.aseprite |  |
| `characters/inga/<анимация>.png` | ключевой сотрудник, этаж 4 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/inga.aseprite |  |
| `characters/howard/<анимация>.png` | ключевой сотрудник, этаж 5 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/howard.aseprite |  |
| `characters/roman/<анимация>.png` | ключевой сотрудник, этаж 5 | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/roman.aseprite |  |
| `characters/assistant/<анимация>.png` | помощник, финал | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) и `raise_down` (3 кадра) | char_painter.gd | characters/assistant.aseprite |  |
| `characters/f0_<n>/<анимация>.png, n = 0…11` | сотрудники этажа 1 (12 человек), он же образ в баре и переулке | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/f0_<n>.aseprite (12 файлов) |  |
| `characters/f1_<n>/<анимация>.png, n = 0…12` | сотрудники этажа 2 (13 человек), он же образ в баре и переулке | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/f1_<n>.aseprite (13 файлов) |  |
| `characters/f2_<n>/<анимация>.png, n = 0…11` | сотрудники этажа 3 (12 человек), он же образ в баре и переулке | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/f2_<n>.aseprite (12 файлов) |  |
| `characters/f3_<n>/<анимация>.png, n = 0…11` | сотрудники этажа 4 (12 человек), он же образ в баре и переулке | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/f3_<n>.aseprite (12 файлов) |  |
| `characters/f4_<n>/<анимация>.png, n = 0…8` | сотрудники этажа 5 (9 человек), он же образ в баре и переулке | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + looks.gd | characters/f4_<n>.aseprite (9 файлов) |  |
| `characters/passerby_<n>/<анимация>.png, n = 0…19` | прохожие вечерней улицы | 16 анимаций по 4 кадра 32×32 (ноги на строке 30) | char_painter.gd + street_crowd.gd | characters/passerby_<n>.aseprite (20 файлов) |  |
| `characters/hero/<костюм>_body/<анимация>.png (9 костюмов)` | герой: ноги, торс, рукава, руки | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/<костюм>.aseprite, группа @body | кожа нарисована цветом skin_1, игра перекрашивает |
| `characters/hero/<костюм>_front/<анимация>.png` | руки, бумаги, кружка перед лицом (за столом, питьё) | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | тот же файл, группа @front | необязателен |
| `characters/hero/<костюм>_pads/<анимация>.png` | плечи уверенной осанки (должности 4–5) | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | тот же файл, группа @pads | необязателен |
| `characters/hero/head_{neutral,smile,smug,tired}/<анимация>.png` | лицо героя: уход и должность | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/head.aseprite, группы | «tired» игра опускает на 1 px вместе с волосами и очками |
| `characters/hero/hair_{0,1,2}/<анимация>.png` | причёски: горшок, пробор, назад | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/hair_<n>.aseprite |  |
| `characters/hero/glasses_{1,2,3,5}/<анимация>.png` | очки героя (3 — тёмные очки босса) | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/glasses_<n>.aseprite |  |
| `characters/hero/watch_<модель>/<анимация>.png (7)` | часы на руке | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/watch_<модель>.aseprite |  |
| `characters/hero/car_{1,2,3}/<анимация>.png` | брелок (1), портфель (2), значок (3) по машине | 16 анимаций по 4 кадра 32×32, слой | char_painter.gd | characters/hero/car_<n>.aseprite | пустые полосы там, где ничего не видно |

### Офис: полы, стены, мебель, декор

| Цель PNG | Где используется | Размер | Сейчас | Исходник | Заметки |
|---|---|---|---|---|---|
| `tiles/aquarium_<этаж>.png` | предмет `i` на карте этажа, этажи 3,4,5 | 32×37, клетка с (0,5) | tile_extra.gd | tiles/aquarium.aseprite | этажи 345 (группы @N) |
| `tiles/armchair_<этаж>.png` | предмет `j` на карте этажа, этажи 2,3,4,5 | 32×33, клетка с (0,1) | tile_extra.gd | tiles/armchair.aseprite | этажи 2345 (группы @N) |
| `tiles/bench_<этаж>.png` | предмет `m` на карте этажа, этажи 1,2,3,4,5 | 34×32, клетка с (1,0) | tile_extra.gd | tiles/bench.aseprite | этажи 12345 (группы @N) |
| `tiles/bin_<этаж>.png` | предмет `n` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 2 | tile_extra.gd | tiles/bin.aseprite | этажи 12345 (группы @N) |
| `tiles/board_<этаж>.png` | предмет `N` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/board.aseprite | этажи 12345 (группы @N) |
| `tiles/boiler.png` | предмет `A` на карте этажа, этажи 1 | 32×46, клетка с (0,14) | tile_extra.gd | tiles/boiler.aseprite |  |
| `tiles/boss_desk/<тег>.png` | предмет `W` на карте этажа, этажи 5 | 42×43, клетка с (5,11), кадров 6 | tile_art.gd | tiles/boss_desk.aseprite | теги m4 m8 m12 |
| `tiles/boxes_<этаж>.png` | предмет `B` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 4 | tile_art.gd | tiles/boxes.aseprite | этажи 12345 (группы @N) |
| `tiles/cabinet_<этаж>.png` | предмет `U` на карте этажа, этажи 1,2,3,4,5 | 32×39, клетка с (0,7), кадров 2 | tile_art.gd | tiles/cabinet.aseprite | этажи 12345 (группы @N) |
| `tiles/cafeteria_<этаж>.png` | предмет `C` на карте этажа, этажи 2,3,4,5 | 34×34, клетка с (1,2), кадров 3 | tile_art.gd | tiles/cafeteria.aseprite | этажи 2345 (группы @N) |
| `tiles/carpet_<этаж>.png` | покрытие пола `,`, этажи 2,3,4 | 32×32, кадров 8 | tile_art.gd | tiles/carpet.aseprite | этажи 234 (группы @N) |
| `tiles/clock_<этаж>.png` | предмет `Y` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/clock.aseprite | этажи 12345 (группы @N) |
| `tiles/coat_rack_<этаж>.png` | предмет `u` на карте этажа, этажи 1,2,3,5 | 32×48, клетка с (0,16) | tile_extra.gd | tiles/coat_rack.aseprite | этажи 1235 (группы @N) |
| `tiles/coffee_<этаж>.png` | предмет `F` на карте этажа, этажи 1,2,3,4,5 | 32×39, клетка с (0,7) | tile_art.gd | tiles/coffee.aseprite | этажи 12345 (группы @N) |
| `tiles/concrete.png` | покрытие пола `c`, этажи 1 | 32×32, кадров 8 | tile_extra.gd | tiles/concrete.aseprite |  |
| `tiles/cooler_<этаж>.png` | предмет `H` на карте этажа, этажи 1,2,3,4,5 | 32×45, клетка с (0,13) | tile_art.gd | tiles/cooler.aseprite | этажи 12345 (группы @N) |
| `tiles/copier_<этаж>.png` | предмет `X` на карте этажа, этажи 1,2,3,4,5 | 32×40, клетка с (0,8) | tile_extra.gd | tiles/copier.aseprite | этажи 12345 (группы @N) |
| `tiles/deck.png` | покрытие пола `d`, этажи 5 | 32×32, кадров 8 | tile_extra.gd | tiles/deck.aseprite |  |
| `tiles/decor_aircon_<этаж>.png` | декор `j`, этажи 1,2,3 | 32×32 | tile_extra.gd | tiles/decor_aircon.aseprite | этажи 123 (группы @N) |
| `tiles/decor_antenna.png` | декор `A`, этажи 5 | 32×51, клетка с (0,19) | tile_art.gd | tiles/decor_antenna.aseprite |  |
| `tiles/decor_arrow.png` | декор `O` (ни один план сейчас не ставит) | 32×32 | tile_extra.gd | tiles/decor_arrow.aseprite |  |
| `tiles/decor_cables_<этаж>.png` | декор `C`, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/decor_cables.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_calendar_<этаж>.png` | декор `k`, этажи 1,2,3,4,5 | 32×32 | tile_art.gd | tiles/decor_calendar.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_certificates_<этаж>.png` | декор `d`, этажи 3,4,5 | 32×32 | tile_extra.gd | tiles/decor_certificates.aseprite | этажи 345 (группы @N) |
| `tiles/decor_chandelier_<этаж>.png` | декор `3`, этажи 4,5 | 38×80, клетка с (3,48) | tile_extra.gd | tiles/decor_chandelier.aseprite | этажи 45 (группы @N) |
| `tiles/decor_chart_<этаж>.png` | декор `c`, этажи 2,3 | 32×32, кадров 3 | tile_art.gd | tiles/decor_chart.aseprite | этажи 23 (группы @N) |
| `tiles/decor_cobweb.png` | декор `h`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_cobweb.aseprite |  |
| `tiles/decor_crack.png` | декор `X`, этажи 1 | 32×32, кадров 3 | tile_art.gd | tiles/decor_crack.aseprite |  |
| `tiles/decor_drain.png` | декор `D`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_drain.aseprite |  |
| `tiles/decor_duct.png` | декор `v` (ни один план сейчас не ставит) | 32×32, кадров 8 | tile_extra.gd | tiles/decor_duct.aseprite |  |
| `tiles/decor_exit.png` | декор `e`, этажи 2 | 32×32 | tile_art.gd | tiles/decor_exit.aseprite |  |
| `tiles/decor_extinguisher_<этаж>.png` | декор `x`, этажи 1,2,3 | 32×32 | tile_art.gd | tiles/decor_extinguisher.aseprite | этажи 123 (группы @N) |
| `tiles/decor_fan.png` | декор `4` (ни один план сейчас не ставит) | 46×72, клетка с (7,40), кадров 2 | tile_extra.gd | tiles/decor_fan.aseprite |  |
| `tiles/decor_fusebox.png` | декор `f`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_fusebox.aseprite |  |
| `tiles/decor_garland.png` | декор `5` (ни один план сейчас не ставит) | 32×58, клетка с (0,26), кадров 3 | tile_extra.gd | tiles/decor_garland.aseprite |  |
| `tiles/decor_grate.png` | декор `F` (ни один план сейчас не ставит) | 32×32 | tile_extra.gd | tiles/decor_grate.aseprite |  |
| `tiles/decor_hatch.png` | декор `T`, этажи 5 | 32×32 | tile_art.gd | tiles/decor_hatch.aseprite |  |
| `tiles/decor_helipad.png` | декор `H`, этажи 5 | 126×78, клетка с (31,23) | tile_art.gd | tiles/decor_helipad.aseprite |  |
| `tiles/decor_hero_mat_<этаж>.png` | декор `I`, этажи 1,2,3,4,5 | 52×32, клетка с (10,0) | tile_extra.gd | tiles/decor_hero_mat.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_hero_rug_<этаж>.png` | декор `V`, этажи 1,2,3,4,5 | 82×46, клетка с (25,7) | tile_extra.gd | tiles/decor_hero_rug.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_hooks_<этаж>.png` | декор `r`, этажи 1,2 | 32×32 | tile_extra.gd | tiles/decor_hooks.aseprite | этажи 12 (группы @N) |
| `tiles/decor_litter_<этаж>.png` | декор `B`, этажи 1,2 | 32×32, кадров 8 | tile_extra.gd | tiles/decor_litter.aseprite | этажи 12 (группы @N) |
| `tiles/decor_logo_<этаж>.png` | декор `L`, этажи 4,5 | 80×60, клетка с (8,0) | tile_art.gd | tiles/decor_logo.aseprite | этажи 45 (группы @N) |
| `tiles/decor_map_<этаж>.png` | декор `m`, этажи 1,2,3,4,5 | 32×32 | tile_extra.gd | tiles/decor_map.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_mat_<этаж>.png` | декор `M`, этажи 2,3,4,5 | 32×32 | tile_art.gd | tiles/decor_mat.aseprite | этажи 2345 (группы @N) |
| `tiles/decor_menu.png` | декор `u` (ни один план сейчас не ставит) | 32×32, кадров 3 | tile_extra.gd | tiles/decor_menu.aseprite |  |
| `tiles/decor_mirror_<этаж>.png` | декор `y`, этажи 4,5 | 32×32 | tile_extra.gd | tiles/decor_mirror.aseprite | этажи 45 (группы @N) |
| `tiles/decor_nameplate_<этаж>.png` | декор `q`, этажи 1,2,3,4,5 | 32×32 | tile_extra.gd | tiles/decor_nameplate.aseprite | этажи 12345 (группы @N) |
| `tiles/decor_neon.png` | декор `z`, этажи 5 | 32×32 | tile_extra.gd | tiles/decor_neon.aseprite |  |
| `tiles/decor_notes_<этаж>.png` | декор `n`, этажи 1,2 | 32×32, кадров 2 | tile_extra.gd | tiles/decor_notes.aseprite | этажи 12 (группы @N) |
| `tiles/decor_painting_<этаж>.png` | декор `a`, этажи 3,4,5 | 32×32, кадров 2 | tile_art.gd | tiles/decor_painting.aseprite | этажи 345 (группы @N) |
| `tiles/decor_papers_<этаж>.png` | декор `Q`, этажи 1,2,3 | 32×32, кадров 8 | tile_art.gd | tiles/decor_papers.aseprite | этажи 123 (группы @N) |
| `tiles/decor_pendant_<этаж>.png` | декор `1`, этажи 1,2,3 | 32×76, клетка с (0,44) | tile_extra.gd | tiles/decor_pendant.aseprite | этажи 123 (группы @N) |
| `tiles/decor_pipe.png` | декор `p`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_pipe.aseprite |  |
| `tiles/decor_portrait_<этаж>.png` | декор `b`, этажи 4,5 | 32×32 | tile_art.gd | tiles/decor_portrait.aseprite | этажи 45 (группы @N) |
| `tiles/decor_poster_<этаж>.png` | декор `o`, этажи 1,2,3,4 | 32×32, кадров 2 | tile_art.gd | tiles/decor_poster.aseprite | этажи 1234 (группы @N) |
| `tiles/decor_powerstrip_<этаж>.png` | декор `J`, этажи 1,2,3 | 32×32, кадров 8 | tile_extra.gd | tiles/decor_powerstrip.aseprite | этажи 123 (группы @N) |
| `tiles/decor_puddle.png` | декор `U`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_puddle.aseprite |  |
| `tiles/decor_rug.png` | декор `R`, этажи 5 | 188×105, клетка с (78,36) | tile_art.gd | tiles/decor_rug.aseprite |  |
| `tiles/decor_runner_<этаж>.png` | декор `N`, этажи 3,4 | 32×32 | tile_extra.gd | tiles/decor_runner.aseprite | этажи 34 (группы @N) |
| `tiles/decor_sconce_<этаж>.png` | декор `l`, этажи 4,5 | 32×32 | tile_art.gd | tiles/decor_sconce.aseprite | этажи 45 (группы @N) |
| `tiles/decor_screen.png` | декор `t`, этажи 3 | 32×32, кадров 8 | tile_art.gd | tiles/decor_screen.aseprite |  |
| `tiles/decor_skylight.png` | декор `W`, этажи 5 | 63×32 | tile_art.gd | tiles/decor_skylight.aseprite |  |
| `tiles/decor_socket_<этаж>.png` | декор `s`, этажи 1,2,3 | 32×32 | tile_extra.gd | tiles/decor_socket.aseprite | этажи 123 (группы @N) |
| `tiles/decor_spill.png` | декор `G`, этажи 1 | 32×32 | tile_extra.gd | tiles/decor_spill.aseprite |  |
| `tiles/decor_stain_<этаж>.png` | декор `S`, этажи 1,2 | 34×32, кадров 8 | tile_art.gd | tiles/decor_stain.aseprite | этажи 12 (группы @N) |
| `tiles/decor_station_mark.png` | декор `E`, этажи 1,2,3,4,5 | 32×32 | tile_extra.gd | tiles/decor_station_mark.aseprite |  |
| `tiles/decor_stripe.png` | декор `Y` (ни один план сейчас не ставит) | 32×32, кадров 8 | tile_art.gd | tiles/decor_stripe.aseprite |  |
| `tiles/decor_tower.png` | декор `K`, этажи 5 | 32×41, клетка с (0,9) | tile_art.gd | tiles/decor_tower.aseprite |  |
| `tiles/decor_tube_<этаж>.png` | декор `2`, этажи 1,2,3 | 32×74, клетка с (0,42) | tile_extra.gd | tiles/decor_tube.aseprite | этажи 123 (группы @N) |
| `tiles/decor_vent.png` | декор `g`, этажи 1 | 32×32 | tile_art.gd | tiles/decor_vent.aseprite |  |
| `tiles/decor_wall_shelf_<этаж>.png` | декор `w`, этажи 2,3,4 | 32×32, кадров 3 | tile_extra.gd | tiles/decor_wall_shelf.aseprite | этажи 234 (группы @N) |
| `tiles/decor_whiteboard.png` | декор `i`, этажи 3 | 32×32, кадров 8 | tile_extra.gd | tiles/decor_whiteboard.aseprite |  |
| `tiles/desk_<этаж>.png` | предмет `D` на карте этажа, загрузка, меню, этажи 1,2,3,4,5 | 38×42, клетка с (3,10), кадров 16 | tile_art.gd | tiles/desk.aseprite | этажи 12345 (группы @N) |
| `tiles/door_<этаж>.png` | предмет `Z` на карте этажа, этажи 1,2,3,4 | 32×32, кадров 8 | tile_art.gd | tiles/door.aseprite | этажи 1234 (группы @N) |
| `tiles/elevator_<этаж>.png` | предмет `E` на карте этажа, этажи 1,2,3,4,5 | 32×45, клетка с (0,13) | tile_art.gd | tiles/elevator.aseprite | этажи 12345 (группы @N) |
| `tiles/ficus_<этаж>.png` | предмет `p` на карте этажа, этажи 2,4,5 | 32×48, клетка с (0,16) | tile_extra.gd | tiles/ficus.aseprite | этажи 245 (группы @N) |
| `tiles/file_cart_<этаж>.png` | предмет `l` на карте этажа, этажи 1,2,3,4 | 32×32, кадров 4 | tile_extra.gd | tiles/file_cart.aseprite | этажи 1234 (группы @N) |
| `tiles/flipchart_<этаж>.png` | предмет `z` на карте этажа, этажи 2,3,4,5 | 32×43, клетка с (0,11), кадров 3 | tile_extra.gd | tiles/flipchart.aseprite | этажи 2345 (группы @N) |
| `tiles/floor_<этаж>.png` | покрытие пола `.`, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/floor.aseprite | этажи 12345 (группы @N) |
| `tiles/fridge_<этаж>.png` | предмет `f` на карте этажа, этажи 1,2,3,4,5 | 32×43, клетка с (0,11) | tile_extra.gd | tiles/fridge.aseprite | этажи 12345 (группы @N) |
| `tiles/glass/<тег>.png` | предмет `G` на карте этажа, этажи 1,2,3,4,5 | 32×40, клетка с (0,8) | tile_art.gd | tiles/glass.aseprite | теги m0 m1 m2 m3 m4 m5 m6 m7 m8 m9 m10 m11 m12 |
| `tiles/globe_<этаж>.png` | предмет `g` на карте этажа, этажи 2,4,5 | 32×37, клетка с (0,5) | tile_extra.gd | tiles/globe.aseprite | этажи 245 (группы @N) |
| `tiles/herringbone_<этаж>.png` | покрытие пола `h`, этажи 3,4,5 | 32×32, кадров 6 | tile_extra.gd | tiles/herringbone.aseprite | этажи 345 (группы @N) |
| `tiles/kitchen_<этаж>.png` | покрытие пола `=`, этажи 1,2,3 | 32×32 | tile_art.gd | tiles/kitchen.aseprite | этажи 123 (группы @N) |
| `tiles/lamp_<этаж>.png` | предмет `L` на карте этажа, этажи 4,5 | 32×46, клетка с (0,14) | tile_art.gd | tiles/lamp.aseprite | этажи 45 (группы @N) |
| `tiles/lino_<этаж>.png` | покрытие пола `l`, этажи 1,2,3 | 32×32, кадров 2 | tile_extra.gd | tiles/lino.aseprite | этажи 123 (группы @N) |
| `tiles/marble_<этаж>.png` | покрытие пола `;`, этажи 4,5 | 32×32, кадров 8 | tile_art.gd | tiles/marble.aseprite | этажи 45 (группы @N) |
| `tiles/meeting_carpet_<этаж>.png` | покрытие пола `m`, этажи 3,4,5 | 32×32, кадров 8 | tile_extra.gd | tiles/meeting_carpet.aseprite | этажи 345 (группы @N) |
| `tiles/meeting_table_<этаж>/<тег>.png` | предмет `R` на карте этажа, этажи 3,4,5 | 32×38, клетка с (0,6), кадров 3 | tile_art.gd | tiles/meeting_table.aseprite | этажи 345 (группы @N); теги m4 m8 m12 |
| `tiles/my_desk_<этаж>.png` | предмет `M` на карте этажа, этажи 1,2,3,4,5 | 32×39, клетка с (0,7) | tile_art.gd | tiles/my_desk.aseprite | этажи 12345 (группы @N) |
| `tiles/office_chair_<этаж>.png` | стулья под сидящими, этажи 1,2,3,4,5 | 32×32, кадров 4 | tile_art.gd | tiles/office_chair.aseprite | этажи 12345 (группы @N) |
| `tiles/paper.png` | загрузка, летящие листы меню, этажи 1 | 32×32 | tile_art.gd | tiles/paper.aseprite |  |
| `tiles/paper_stack.png` | предмет `Q` на карте этажа (ни один план сейчас не ставит) | 32×34, клетка с (0,2), кадров 8 | tile_art.gd | tiles/paper_stack.aseprite |  |
| `tiles/parquet_<этаж>.png` | покрытие пола `:`, этажи 1,2,3,4,5 | 32×32, кадров 3 | tile_art.gd | tiles/parquet.aseprite | этажи 12345 (группы @N) |
| `tiles/phone_<этаж>.png` | предмет `h` на карте этажа, этажи 1,2,3,4,5 | 32×34, клетка с (0,2) | tile_extra.gd | tiles/phone.aseprite | этажи 12345 (группы @N) |
| `tiles/plant_<этаж>.png` | предмет `P` на карте этажа, этажи 1,2,3,4,5 | 32×40, клетка с (0,8), кадров 2 | tile_art.gd | tiles/plant.aseprite | готов (образец); этажи 12345 (группы @N) |
| `tiles/printer_<этаж>.png` | предмет `O` на карте этажа, этажи 1,2,3,4,5 | 32×38, клетка с (0,6) | tile_art.gd | tiles/printer.aseprite | этажи 12345 (группы @N) |
| `tiles/reception_<этаж>.png` | предмет `r` на карте этажа, этажи 1,2,3,4,5 | 34×34, клетка с (1,2) | tile_extra.gd | tiles/reception.aseprite | этажи 12345 (группы @N) |
| `tiles/red_chair.png` | предмет `K` на карте этажа, этажи 5 | 38×55, клетка с (3,23) | tile_art.gd | tiles/red_chair.aseprite |  |
| `tiles/roof_edge/<тег>.png` | предмет `~` на карте этажа, этажи 5 | 32×37, кадров 8 | tile_art.gd | tiles/roof_edge.aseprite | теги m0 m2 m4 m8 |
| `tiles/roof_floor.png` | покрытие пола `^`, этажи 5 | 32×32, кадров 8 | tile_art.gd | tiles/roof_floor.aseprite |  |
| `tiles/round_table_<этаж>.png` | предмет `o` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 3 | tile_extra.gd | tiles/round_table.aseprite | этажи 12345 (группы @N) |
| `tiles/rug_bottom_<этаж>.png` | стыки покрытий и кайма ковра, этажи 4,5 | 32×32 | tile_art.gd | tiles/rug_bottom.aseprite | этажи 45 (группы @N) |
| `tiles/rug_left_<этаж>.png` | стыки покрытий и кайма ковра, этажи 4,5 | 32×32 | tile_art.gd | tiles/rug_left.aseprite | этажи 45 (группы @N) |
| `tiles/rug_right_<этаж>.png` | стыки покрытий и кайма ковра, этажи 4,5 | 32×32 | tile_art.gd | tiles/rug_right.aseprite | этажи 45 (группы @N) |
| `tiles/rug_top_<этаж>.png` | стыки покрытий и кайма ковра, этажи 4,5 | 32×32 | tile_art.gd | tiles/rug_top.aseprite | этажи 45 (группы @N) |
| `tiles/safe_<этаж>.png` | предмет `x` на карте этажа, этажи 1,5 | 32×36, клетка с (0,4), кадров 2 | tile_extra.gd | tiles/safe.aseprite | этажи 15 (группы @N) |
| `tiles/server_<этаж>.png` | предмет `e` на карте этажа, этажи 3,4 | 32×45, клетка с (0,13), кадров 3 | tile_extra.gd | tiles/server.aseprite | этажи 34 (группы @N) |
| `tiles/shelf_<этаж>.png` | предмет `S` на карте этажа, этажи 1,2,3,4,5 | 34×51, клетка с (1,19), кадров 8 | tile_art.gd | tiles/shelf.aseprite | этажи 12345 (группы @N) |
| `tiles/side_table_<этаж>.png` | предмет `q` на карте этажа, этажи 3,4 | 32×35, клетка с (0,3), кадров 2 | tile_extra.gd | tiles/side_table.aseprite | этажи 34 (группы @N) |
| `tiles/side_window_<этаж>.png` | предмет `<` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 2 | tile_extra.gd | tiles/side_window.aseprite | этажи 12345 (группы @N) |
| `tiles/sign_<этаж>.png` | предмет `I` на карте этажа, этажи 1,2,3,4 | 32×32, кадров 8 | tile_art.gd | tiles/sign.aseprite | этажи 1234 (группы @N) |
| `tiles/sink_<этаж>.png` | предмет `k` на карте этажа, этажи 1,2,3,4,5 | 34×32, клетка с (1,0) | tile_extra.gd | tiles/sink.aseprite | этажи 12345 (группы @N) |
| `tiles/sofa_<этаж>.png` | предмет `J` на карте этажа, этажи 2,3,4,5 | 34×32, клетка с (1,0), кадров 2 | tile_art.gd | tiles/sofa.aseprite | этажи 2345 (группы @N) |
| `tiles/sort_table_<этаж>.png` | предмет `T` на карте этажа, этажи 1,2,3,4,5 | 34×32, клетка с (1,0) | tile_art.gd | tiles/sort_table.aseprite | этажи 12345 (группы @N) |
| `tiles/stamp_desk_<этаж>.png` | предмет `t` на карте этажа, этажи 1,2,3,4,5 | 32×37, клетка с (0,5) | tile_extra.gd | tiles/stamp_desk.aseprite | этажи 12345 (группы @N) |
| `tiles/stationery_<этаж>.png` | предмет `y` на карте этажа, этажи 1,2,3,4 | 32×43, клетка с (0,11), кадров 8 | tile_extra.gd | tiles/stationery.aseprite | этажи 1234 (группы @N) |
| `tiles/tiles_<этаж>.png` | покрытие пола `t`, этажи 1,2 | 32×32, кадров 7 | tile_extra.gd | tiles/tiles.aseprite | этажи 12 (группы @N) |
| `tiles/trim_left_<этаж>.png` | стыки покрытий и кайма ковра, этажи 1,2,3,4,5 | 33×32, клетка с (1,0) | tile_art.gd | tiles/trim_left.aseprite | этажи 12345 (группы @N) |
| `tiles/trim_top_<этаж>.png` | стыки покрытий и кайма ковра, этажи 1,2,3,4,5 | 32×33, клетка с (0,1) | tile_art.gd | tiles/trim_top.aseprite | этажи 12345 (группы @N) |
| `tiles/vending_<этаж>.png` | предмет `v` на карте этажа, этажи 1,2,3,4,5 | 32×45, клетка с (0,13), кадров 4 | tile_extra.gd | tiles/vending.aseprite | этажи 12345 (группы @N) |
| `tiles/wall_<этаж>/<тег>.png` | предмет `#` на карте этажа, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/wall.aseprite | этажи 12345 (группы @N); теги s0 s1 s2 s3 s4 s5 |
| `tiles/wall_top_<этаж>.png` | стена без лица, этажи 1,2,3,4,5 | 32×32, кадров 8 | tile_art.gd | tiles/wall_top.aseprite | этажи 12345 (группы @N) |
| `tiles/window_<этаж>.png` | предмет `V` на карте этажа, этажи 1,2,3,4 | 32×32, кадров 8 | tile_art.gd | tiles/window.aseprite | этажи 1234 (группы @N) |
| `tiles/cabinet_door.png` | запертая дверь кабинета | 32×32 | cabinet_door.gd | tiles/cabinet_door.aseprite |  |

### Улица

| Цель PNG | Где используется | Размер | Сейчас | Исходник | Заметки |
|---|---|---|---|---|---|
| `street/alley.png` | переулок | 60×114 | street_facades.gd | street/alley.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/atelier.png` | дом улицы: atelier | 122×92, кадров 2 | street_facades.gd | street/atelier.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/bar.png` | дом улицы: bar | 122×85, земля на y=82, кадров 2 | street_facades.gd | street/bar.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/barber.png` | дом улицы: barber | 122×96, кадров 2 | street_facades.gd | street/barber.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/bin.png` | урна | 20×19, земля на y=16 | street_facades.gd | street/bin.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/booth.png` | телефонная будка | 20×43, земля на y=40 | street_facades.gd | street/booth.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/car_1.png` | машина героя: улица, утро, салон, выезд | 96×48 | car_art.gd | street/car_1.aseprite | нос вправо, колёса на нижней строке |
| `street/car_2.png` | машина героя: улица, утро, салон, выезд | 96×48 | car_art.gd | street/car_2.aseprite | нос вправо, колёса на нижней строке |
| `street/car_ferrari.png` | машина героя: улица, утро, салон, выезд | 96×48 | car_art.gd | street/car_ferrari.aseprite | нос вправо, колёса на нижней строке |
| `street/car_lambo.png` | машина героя: улица, утро, салон, выезд | 96×48 | car_art.gd | street/car_lambo.aseprite | нос вправо, колёса на нижней строке |
| `street/cards.png` | дом улицы: cards | 122×72, кадров 2 | street_facades.gd | street/cards.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/cars.png` | дом улицы: cars | 122×68, кадров 2 | street_facades.gd | street/cars.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/food.png` | дом улицы: food | 92×102, кадров 2 | street_facades.gd | street/food.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/home.png` | дом улицы: home | 122×136, земля на y=132, кадров 2 | street_facades.gd | street/home.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/house_10.png` | дом улицы: house_10 | 62×78 | street_facades.gd | street/house_10.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_14.png` | дом улицы: house_14 | 92×99, земля на y=98 | street_facades.gd | street/house_14.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_17.png` | дом улицы: house_17 | 82×74 | street_facades.gd | street/house_17.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_6.png` | дом улицы: house_6 | 62×78, земля на y=76 | street_facades.gd | street/house_6.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_cinema.png` | дом улицы: house_cinema | 92×90 | street_facades.gd | street/house_cinema.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_photo.png` | дом улицы: house_photo | 62×66 | street_facades.gd | street/house_photo.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_post.png` | дом улицы: house_post | 62×113, земля на y=112 | street_facades.gd | street/house_post.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/house_video.png` | дом улицы: house_video | 92×87, земля на y=86 | street_facades.gd | street/house_video.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/hydrant.png` | гидрант | 20×15, земля на y=12 | street_facades.gd | street/hydrant.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/lamp.png` | фонарь | 18×60, земля на y=57 | street_facades.gd | street/lamp.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/mailbox.png` | почтовый ящик | 20×22, земля на y=19 | street_facades.gd | street/mailbox.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/newsbox.png` | газетный автомат | 20×19, земля на y=16 | street_facades.gd | street/newsbox.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/office.png` | здание офиса | 202×138, земля на y=136 | street_facades.gd | street/office.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin |
| `street/pharmacy.png` | дом улицы: pharmacy | 62×116, кадров 2 | street_facades.gd | street/pharmacy.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/traffic_black.png` | машина потока | 80×40 | car_art.gd | street/traffic_black.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_blue.png` | машина потока | 80×40 | car_art.gd | street/traffic_blue.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_green.png` | машина потока | 80×40 | car_art.gd | street/traffic_green.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_light_0.png` | светофор | 8×39 | street_facades.gd | street/traffic_light_0.aseprite | низ по центру |
| `street/traffic_light_1.png` | светофор | 8×39 | street_facades.gd | street/traffic_light_1.aseprite | низ по центру |
| `street/traffic_light_2.png` | светофор | 8×39 | street_facades.gd | street/traffic_light_2.aseprite | низ по центру |
| `street/traffic_orange.png` | машина потока | 80×40 | car_art.gd | street/traffic_orange.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_red.png` | машина потока | 80×40 | car_art.gd | street/traffic_red.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_taxi.png` | машина потока | 80×40 | car_art.gd | street/traffic_taxi.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_van.png` | машина потока | 80×40 | car_art.gd | street/traffic_van.aseprite | нос вправо, колёса на нижней строке |
| `street/traffic_white.png` | машина потока | 80×40 | car_art.gd | street/traffic_white.aseprite | нос вправо, колёса на нижней строке |
| `street/watch.png` | дом улицы: watch | 122×120, кадров 2 | street_facades.gd | street/watch.aseprite | низ по центру на линии земли (y=84); низ кадра может быть ниже неё: ставь slice origin; 2 кадра: открыто, закрыто |
| `street/extra_{hat,cap,bag,backpack}.png` | шляпы и сумки прохожих | 16×10 | street_crowd.gd `_paint_extra` | street/extra_<вид>.aseprite | крючок в загрузке добавить |
| `street/sky.png` | небо, луна | 320×84 | street_view.gd `_draw_sky` | street/sky.aseprite | звёзды мерцают кодом |
| `street/skyline_far.png, skyline_near.png` | два дальних плана с параллаксом | повторяемая полоса, шаг 27 px, высота до 84 | street_view.gd `_draw_sky` | street/skyline_far.aseprite | сдвиг — код |
| `street/ground.png` | дальний тротуар, дорога, ближний тротуар | кусок кратный 160 по ширине, y 84–184 (100 px) | street_view.gd `_draw_ground` | street/ground.aseprite |  |
| `street/crosswalk.png` | зебра и стоп-линии | ≈48×44 | street_view.gd `_draw_ground` | street/crosswalk.aseprite |  |
| `street/reflection.png` | отражение неона на тротуаре | ≈52×28, tint | street_view.gd `_draw_reflection` | street/reflection.aseprite | цвет неона задаёт игра |
| `street/neon_box.png, sign_plate.png` | неоновые вывески и таблички под текстом | nine-patch, высота 14 и 13 | street_view.gd `_draw_neon`, `_draw_place_sign` | street/neon_box.aseprite | текст печатается шрифтом |
| `street/steam.png` | пар из решётки у переулка | кадры пара ≈12×12 | street_view.gd `_draw_steam` | street/steam.aseprite | движение — код |
| `street/hero_marker.png` | стрелка над героем | 10×6 | street_view.gd `_draw_marker` | street/hero_marker.aseprite |  |
| `street/headlight.png, taillight.png` | свет фар | размеры в `_glow_cone` | street_traffic.gd, commute.gd | street/headlight.aseprite | можно оставить светом (код) |
| `street/horn.png` | гудок машины | мелкий значок | street_traffic.gd `_draw_horn` | street/horn.aseprite |  |

### Предметы и эффекты

| Цель PNG | Где используется | Размер | Сейчас | Исходник | Заметки |
|---|---|---|---|---|---|
| `watches/watch_<модель>.png (7)` | часы верхней панели и витрина | 96×22, кадры: обычный и обеденный | watch_face.gd | watches/watch_<модель>.aseprite | динамика по slices dial/time/seconds/bar |
| `watches/<модель>_hours.png, _minutes.png, _seconds.png, _marks.png` | стрелки аналоговых моделей (кадр = положение), метки обеда | нечётный квадрат под slice dial | watch_face.gd `_hand` | рядом с корпусом | _seconds и _marks необязательны |
| `watches/<модель>_digits.png` | цифры времени | кадры 0–9, «:» (11) + 11 обеденных | watch_face.gd `_small`, `_lcd` | watches/… | печатает игра |
| `watches/<модель>_bar.png` | полоса дня | 5 кадров: прошло, осталось, обед, обед прошёл, курсор | watch_face.gd `_day_bar` | watches/… | растягивает игра |
| `watches/none.png, none_sun.png` | шкала дня без часов | 96×22; солнце ≈13×13 | watch_face.gd `_plain` | watches/none.aseprite | slice track — путь солнца |
| `lunch/dish_{soup,cutlet,steak,salad,cake,compote,tea,bun}.png` | блюда на раздаче | 32×32 | lunch_game.gd `_dish` | lunch/dish_<имя>.aseprite |  |
| `lunch/counter*.png, tray.png` | полки, поднос, ячейки заказа; полоска очереди | полки 356×36, поднос 38×5, ячейка ≤120×22, полоска 26×6 | lunch_game.gd `draw`, lunch_queue.gd `_draw` | lunch/… |  |
| `tiles/paper.png, tiles/axe.png` | лист бумаги; топор финала | 32×32; 20×36 | tile_art.gd; ending.gd `_paint_axe` | tiles/paper.aseprite, tiles/axe.aseprite |  |
| `fx/cup.png, grab_sheet.png, plus.png, bubble.png` | кружка в руке, взятые листы, «+», пузырь разговора | 8×9; 12×14; 7×7; 18×14 | office_view.gd `_draw_cup`, `_draw_grab`, `_draw_bubbles` | fx/<имя>.aseprite | пар и точки пузыря — кадры |
| `fx/paper_fly.png` | летающие листы в офисе | 10×12, кадры поворота | papers.gd | fx/paper_fly.aseprite | полёт — код |
| `fx/steam, bubbles, server_lamp, cursor, copier_light, scan` | движение на мебели | 1×1…17×4 | office_alive.gd | fx/<имя>.aseprite | движение и мигание — код |
| `fx/spark.png, rain/smoke/confetti` | искры реакций, дым «Лады», конфетти повышения | 1…14 px | feedback.gd, morning.gd, promotion.gd, minigame.gd | fx/<имя>.aseprite | частицы: спрайт PNG, полёт — код |
| `markers/offer.png, thief_bar.png, corners.png, arrow.png` | «!», полоски над людьми, уголки рамки, стрелка-указатель | 12×22; 34×7; 9×9 на угол; стрелка ≈40×26 (по кадру на направление) | markers.gd | markers/<имя>.aseprite | пульсация и положение — код |
| `activities/window_*.png` | мини-игра «window» | 380×258 (minigame.gd PANEL): рамка, прогресс, срок, галочка/крест | minigame.gd | activities/window_….aseprite | бары растягиваются |
| `activities/sort_*.png` | мини-игра «sort» | лист 48×64, папки (3) | activities/sort.gd | activities/sort_….aseprite |  |
| `activities/file_*.png` | мини-игра «file» | ящик 360×52, лист 46×54 | activities/file.gd | activities/file_….aseprite |  |
| `activities/copier_*.png` | мини-игра «copier» | крышка/стекло 140×110, лист 60×76, пульт 180×104 | activities/copier.gd | activities/copier_….aseprite |  |
| `activities/report_*.png` | мини-игра «report» | монитор 340×146 | activities/report.gd | activities/report_….aseprite | буквы и цифры печатает игра |
| `activities/phone_*.png` | мини-игра «phone» | аппарат 68×40, трубка 76×16 | activities/phone.gd | activities/phone_….aseprite |  |
| `activities/coffee_*.png` | мини-игра «coffee» | кружка 72×96, носик 120×14 | activities/coffee.gd | activities/coffee_….aseprite | уровень кофе растягивается |
| `activities/jam_*.png` | мини-игра «jam» | принтер 180×58, лист 88×переменная | activities/jam.gd | activities/jam_….aseprite |  |
| `activities/paper_*.png` | мини-игра «paper» | лоток 120×124, пачки | activities/paper.gd | activities/paper_….aseprite |  |
| `activities/meeting_*.png` | мини-игра «meeting» | стол 220×14, участники 26×28, шкала 300×18 | activities/meeting.gd | activities/meeting_….aseprite | маркер движется |
| `activities/stamp_*.png` | мини-игра «stamp» | бланк 170×136, штамп и оттиск 36×24 | activities/stamp.gd | activities/stamp_….aseprite |  |
| `activities/contract_*.png` | мини-игра «contract» | лист 280×132, подпись | activities/contract.gd | activities/contract_….aseprite | линия подписи — динамика |

### Интерфейс и экраны

| Цель PNG | Где используется | Размер | Сейчас | Исходник | Заметки |
|---|---|---|---|---|---|
| `ui/window_{menu,1..5}.png` | тело окна с уголками-искрами | nine-patch, рекоменд. 24×24, поля 7 | ui_theme.gd `window` | ui/… | группы @menu,@1…@5 |
| `ui/window_frame.png, window_shadow.png` | кольцо рамки (tint) и тень окна | nine-patch, поля 7 / 3 | ui_theme.gd `window` | ui/… |  |
| `ui/plate_{menu,1..5}.png, plate_fill.png, plate_edge.png` | тёмные плашки | nine-patch, поля 3 | ui_theme.gd `plate` | ui/… | edge и fill белые (tint) |
| `ui/button_{menu,1..5}.png, marker_{menu,1..5}.png` | выделенная строка меню и треугольник | nine-patch поля 3, высота ≥15; 4×7, 2 кадра | choice_menu.gd | ui/… |  |
| `ui/bar_back.png, bar_fill.png` | шкалы (репутация, подозрение и др.) | nine-patch поля 1; fill белый (tint) | ui_theme.gd `bar` | ui/… | ширину заполнения задаёт игра; деления вписать в fill или добавить крючок |
| `ui/key_cap.png` | клавиша в подсказках | nine-patch, высота 13 | ui_theme.gd `key_cap` | ui/… | буква шрифтом |
| `ui/stripes_{menu,1..5}.png` | три полосы заголовка 80-х | nine-patch 16×10, поля 8,0,1,0 | ui_theme.gd `stripes` | ui/… |  |
| `ui/chamfer_{1,2,3,5,7,8}.png` | прямоугольники со срезанными углами всех экранов | белые nine-patch, поля = срез (tint) | ui_theme.gd `chamfer` | ui/… | какие срезы нужны, покажет --art-log |
| `ui/icon_{star,coin,eye,lock,sun,sunrise,moon,fork,case,check,cross,mail,warn,clock,person,suit,trophy,arrow}.png` | значки HUD, блокнота, утра, магазинов | 9×9; tint: 3 кадра-маски | icons.gd | ui/… | замок — icon_lock |
| `ui/logo_{ru,en}.png` | логотип «Клерк» | 255×66 | logo.gd | ui/… | блик — код |
| `ui/title_back.png` | небо и дальний город меню | 640×360 | title_backdrop.gd `_sky`, `_city` | ui/… | огни окон можно нарисовать кадрами |
| `ui/title_{road,block,room}.png, lamp, car` | дорога, дом с окном героя, комната | дом 270×~200 от x 358; комната 224×118 | title_backdrop.gd | ui/… | машины и листья движутся |
| `ui/hud_top.png, hud_panel.png` | верхняя панель и правая панель | 640×24; 160×336 | hud.gd `_draw` | ui/… | цвета по этажам |
| `ui/prompt, toast, effect_tag, hint` | плашки подсказки, всплывающих сообщений, эффектов дня, совета | nine-patch; совет 154×44 | hud.gd, feedback_hints.gd | ui/… |  |
| `ui/notepad*.png` | планшет заданий, карточки, штампы | 156×184 | notepad.gd | ui/… |  |
| `screens/loading*.png` | дождь бумаг и очкарик за компьютером | 640×360 | loading.gd | screens/… | герой и стол — готовые спрайты |
| `screens/name_form.png, name_badge.png` | анкета и пропуск | 340×224; 164×188 | name_input.gd | screens/… | имя печатает игра |
| `screens/morning_sky.png, morning_tower.png, banner` | утро: город, башня офиса, красная плашка | 640×360; башня 144×156; плашка 640×≈20 | morning.gd | screens/… |  |
| `screens/promotion*.png` | экран повышения | 640×360, окно до 532×198 | promotion.gd | screens/… |  |
| `screens/letter_paper.png, desk.png` | письмо босса и стол | 400×222; 640×360 | roulette.gd `_draw_paper`, `_draw_backdrop` | screens/… |  |
| `screens/wheel_rim.png, wheel_hub.png, wheel_pointer.png, wheel_lamp.png` | колесо судьбы | 226×226; 22×22; 21×25; 7×7, 2 кадра | roulette.gd `_draw` | screens/… | секторы — динамика: углы из шансов (полигон с PNG-текстурой) |
| `screens/stats*.png` | экран статистики | окна из ui, столбцы bar | stats_screen.gd | screens/… |  |
| `screens/ending_room.png, chair.png, desk.png` | кабинет босса в финале, кресло, стол | 640×360; кресло и стол по `_draw_chair`/`_draw_desk` | ending.gd | screens/… | затемнения — код |
| `cutscene/*.png` | сцена расправы в переулке (отдельный исполнитель) | 320×180, крупные планы 128×150 и др. (по сайдкарам) | reprisal.gd, cutscene_portrait.gd | cutscene/*.aseprite | делается отдельно: make_cutscene.lua |
| `shops/window*.png` | окна мест: неоновый заголовок | до 624×346 | shop_window.gd, shop_wardrobe.gd | shops/… |  |
| `shops/{bar,pharmacy,diner,card,mirror,showroom,alley,home}.png` | картинки в окнах вечерних мест | область окна из shop_window.gd (art_size) | shop_art.gd | shops/… | люди и машины — спрайты |
| `shops/showcase_*.png, fitting_*.png, dummy` | витрина часов и ателье, манекен | 208×168; 168×168; 212×168 | shop_wardrobe.gd | shops/… | костюм на манекене = слой _body героя |
| `assets/icon/clerk.png, clerk.ico` | значок окна и ярлыка | 256×256 | tools/make_icon.py | assets/… | категория interface, экспорт отдельным шагом |

### Что остаётся динамическим и как собирается из PNG

| Что | Как |
|---|---|
| Шкалы, полосы срока, прогресс, уровень кофе, высота листа в замятии | PNG-плашка растягивается по ширине или высоте (nine-patch, tint) |
| Цифры часов, время, деньги, тексты на табличках и вывесках | цифры часов — кадры `_digits`; остальное печатает шрифт `assets/fonts/pixel_font.txt` |
| Стрелки часов | листы `_hours`, `_minutes`: кадр по времени |
| Секторы колеса судьбы | углы считаются из шансов: полигоны (с PNG-текстурой), обод, лампы и указатель — PNG |
| Частицы: листья, искры, пар, дым, конфетти, пузырьки | спрайт или кадры из PNG, траектория и прозрачность — код |
| Свет, тени от ламп, пятна дневного света, свечение, виньетка | PointLight2D и полигоны по времени дня (`lighting.gd`, `daylight.gd`): не картинки |
| Затемнения, вспышки, тряска, переливы неона, мерцание звёзд | цвет поверх кадра, код |
| Тень под людьми и мебелью | `Art.shadow_texture()` (22×8), можно заменить на `fx/shadow.png` крючком в art.gd |
