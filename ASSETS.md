# Ассеты

Всё рисуется и звучит из кода, пока не появится файл. Чтобы заменить арт или звук, положи файл с
нужным именем в папку ниже и запусти игру. Код менять не нужно. Папки, которых ещё нет, создай.

Файл, только что положенный в папку, виден сразу при запуске из исходников. Для собранной игры
(`build/Clerk.exe`) нужно собрать заново.

## Правила
- PNG из Aseprite, **пиксельная сетка 32×32**, прозрачный фон, полный цвет.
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
`watch_steel.png`, `watch_gold.png`, `watch_chrono.png` — до 96×22. Время и полоса дня печатаются
поверх в области x 42–94, y 4–19.

## Тайлы и предметы: `assets/sprites/tiles/`
По 32×32. Добавь `_1` … `_5` к имени, чтобы сделать вариант только для этажа (`desk_1.png`).
Предмет выше 32 px прижимается к низу своей клетки.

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

Один PNG для `glass`, `meeting_table`, `boss_desk` и `roof_edge` заменяет все варианты стыков.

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

## Что нельзя заменить файлом
Сцены загрузки, утра, финала, расправы в переулке, окна магазинов, дневной свет, стрелка и «!»
и картинки мини-игр собраны кодом (`scripts/shop_art.gd`, `scripts/activities/`,
`scripts/reprisal.gd`, `scripts/daylight.gd`). В них подставляются твои персонажи, столы,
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

Имена петель (`hum`, `crowd`, `city`, `music`) зацикливаются сами.
