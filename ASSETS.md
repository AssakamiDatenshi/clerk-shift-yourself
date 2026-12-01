# Ассеты

Графика делается в Aseprite: исходники `art_src/**/*.aseprite`, а PNG в `assets/sprites/`
получаются одной командой:

    powershell -ExecutionPolicy Bypass -File tools\export_all.ps1

Как устроены файлы, слои, теги и slices — [docs/ART_PIPELINE.md](docs/ART_PIPELINE.md). Полный список
арта с размерами — раздел «Инвентаризация арта» в конце. Рисованных кодом заглушек нет: если
нужного PNG нет, игра один раз пишет ошибку `ART MISSING <путь>` и показывает розовую метку.
Звуки пока синтезируются кодом (раздел «Звуки»).

Свежий PNG виден сразу при запуске из исходников. Для собранной игры (`build/Clerk.exe`) нужно
собрать заново (перед этим `godot --headless --path . --import`).

## Правила
- PNG из Aseprite, **пиксельная сетка 32×32**, прозрачный фон, полный цвет.
- Файл, выгруженный из `art_src/`, не правь в `assets/sprites/`: следующий экспорт его перезапишет.
- Фильтр Nearest (настройка проекта). Офис и улица показываются в двойном масштабе, рисовать
  крупнее не нужно.
- Насыщенность и яркость этажей накладывает шейдер, поэтому не крась подвал в блёклые цвета сам.

## Цвета: `data/palettes.json` и `data/ui_theme.json`
`palettes.json` — по блоку на этаж: `saturation`, `brightness` и `colors` (`#rrggbb` или
`#rrggbbaa`). Игра берёт оттуда насыщенность, яркость и цвета света; остальные цвета читают
генераторы Aseprite. Правка цветов не меняет готовые PNG: перерисовка генератором с `-Force`
сотрёт ручные правки.
`ui_theme.json` — цвета интерфейса: меню и каждый этаж.

## Шрифт: `assets/fonts/`
Свой пиксельный шрифт нарисован текстом в `assets/fonts/pixel_font.txt` (латиница и кириллица).
Файл `assets/fonts/main.ttf`, если положить, заменяет его.

## Персонажи: `assets/sprites/characters/`
Клетка 32×32, ноги на строке 30, по центру. Каждая анимация — горизонтальная полоса:
`characters/<имя>/<анимация>.png` (ширина = 32 × число кадров; кадров может быть любое число).
PNG делает `tools\export_all.ps1` из исходника: по тегу на файл. Нужны все 16 анимаций.

| Анимация | Когда | Кадров | Кадров в секунду |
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
строки 17. Внешность задана в `scripts/looks.gd` (копия для генераторов —
`tools/aseprite/data/characters.json`); у сотрудников в `desk` разные позы (печатает,
подпирает голову, читает, говорит по телефону, пишет, пьёт, руки за головой) — своя `desk.png`
заменяет позу.

В финале помощник с твоим спрайтом показывается как есть, топор рисуется рядом.

## Часы в верхней панели: `assets/sprites/watches/`
`watch_plastic_red.png`, `watch_plastic_blue.png`, `watch_digital.png`, `watch_calculator.png`,
`watch_steel.png`, `watch_gold.png`, `watch_chrono.png` — до 96×22, `none.png` — шкала без часов.
Стрелки, цифры и полоса дня собираются из отдельных листов по slices файла (docs/ART_PIPELINE.md).
Без slices рисуется только корпус: стрелки, цифры и полоса появляются там, где есть slice.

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

**Бумага и топор:** `paper.png`, `axe.png`. Чашка кофе в руке, пар, пузырьки и огоньки — PNG из
`fx/`, их двигает игра.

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
- Машины носом вправо, колёса на нижней строке. Машины героя (96×48), все марки
  выдуманные, без эмблем: `car_breeze.png` (Yorimi Breeze, синий компакт со сколами), `car_2.png`
  (Falkenwerk Ritter), `car_rossetti.png` (Rossetti Furia), `car_castellan.png` (Castellan Strale).
  `car_1.png` (старый ржавый седан) в игре больше не покупается. Прежние исходники двух
  суперкаров лежат в `art_src_retired/street/` (не экспортируются). Поток (80×40): `traffic_taxi`,
  `traffic_red`, `traffic_van`, `traffic_green`, `traffic_white`, `traffic_black`,
  `traffic_blue`, `traffic_orange.png`.

## Интерфейс: `assets/sprites/ui/`
Рамки, плашки, кнопки, шкалы и значки — nine-patch и полосы кадров (список — в инвентаризации).
Логотип — `logo_ru.png`, `logo_en.png`, их блики `*_glint.png` и свечение `*_glow.png`; главное меню —
`menu_*.png` (генератор `make_ui_menu.lua`). Значки 9×9 (`icon_<имя>.png`) с
slice `tint` берут цвет у игры.

## Иконка игры: `assets/icon/`
`clerk.png` (256×256, значок окна) и `clerk.ico` (значок ярлыка) получаются из
`art_src/icon/clerk.aseprite` и `clerk_small.aseprite` тем же `export_all.ps1`.

## Сцена расправы: `assets/sprites/cutscene/`
Исходники — `art_src/cutscene/*.aseprite`, генератор `tools/aseprite/make_cutscene.lua`
(`generate.ps1 -Name cutscene`, затем `export_all.ps1 -Only cutscene`). Все длительности и силы —
в `data/cutscene.json`. Файлы лежат в репозитории.

**Второй вид (с 30.11.2026)** — `art_src/cutscene/v2/`, генератор `tools/aseprite/make_cutscene_v2.lua`
(`generate.ps1 -Name cutscene_v2`, затем `export_all.ps1 -Only cutscene/v2`). Подача в духе манги:
двойные жирные контуры, жёсткие плоские тени без штриховки, реалистичные пропорции. Игра берёт картинку из `v2`,
если она там есть, иначе из первого вида (`scripts/reprisal.gd`, `picture_name`;
`scripts/cutscene_portrait.gd`, `FOLDER_V2`). Первый вид не тронут.
- Лица: `head` (male, female), `eyes`, `brows`, `mouth` — те же 128×150, ключевые цвета и места глаз,
  поэтому волосы, очки и одежда первого вида подходят.
- Топор: `axe` (красная краска, голая сталь фаски со сколами, ясеневое топорище), `axe_blade` (маска
  отблеска), `axe_hand` (кулак на топорище) — 180×180.
- Тени: `shadow_raise`, `shadow_strike`, `shadow_stand`, `shadow_victim` — 150×180, взрослые пропорции,
  срез `head` 34×29.
- Линии скорости на взмахе: `speed_side` — 320×180, 2 кадра.
Сила линий — раздел `style` в `data/cutscene.json`. Камера не наклоняется и приближает только в целое
число раз: так пиксели арта остаются квадратными и чёткими.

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

## Музыка: `assets/audio/music/`
`menu_theme.wav` — музыка главного меню (и экранов выбора сложности, имени и статистики): синтвейв
с запоминающимся мотивом (ля минор, 100 ударов в минуту, 16 тактов: мотив, повтор, середина, мотив
октавой выше), петля 38,4 с без шва. Заглушку делает `python tools/make_music.py`.
`work_theme.wav` — тихая тема рабочего дня (офис, утро, загрузка): медленное электропиано без
ударных, петля 26,7 с; звучит далеко под гулом офиса. Заглушку делает
`python tools/make_work_music.py`.
Замени своим треком с тем же именем (`.ogg`, `.wav` или `.mp3`; если файлов несколько, берётся первый
в этом порядке). Обе темы и музыка бара на улице (`music`) идут через шину «Music» с отдельной
громкостью в настройках («Музыка», `music_volume`); общая громкость и выключение звука действуют и
на неё. Уровни тем — `MUSIC_DB`, нарастание и затухание — `MUSIC_IN` и `MUSIC_OUT` в
`autoload/sound.gd`.

## Эффекты
Свет, тени, свечение, мерцание, вспышки, тряска и движение частиц делает код поверх арта.
Переключатели — `data/effects.json`. Что остаётся кодом — в конце файла.

## Звуки: `assets/sounds/`
Все звуки — заглушки, их синтезирует код (`scripts/synth.gd`, функция `_make_<имя>`). Файл
`<имя>.ogg`, `<имя>.wav` или `<имя>.mp3` с тем же именем в `assets/sounds/` по-прежнему заменяет
заглушку; если есть несколько, берётся первый в этом порядке. После замены перезапусти игру.
Сломанный файл тихо пропускается. WAV — PCM 8/16/24/32 бит или float 32; OGG — Vorbis.
Нормализуй громкость до пика около −2 дБ: общий баланс задан в `autoload/sound.gd` (`VOLUME`).

`assets/sounds_web/` — те же заглушки, записанные заранее в WAV для сборки в браузере (там нет
потоков, и синтез при старте заморозил бы игру на секунды); их пишет `tools/web_sounds.tscn`, в сборку
для Windows они не попадают. Свой файл в `assets/sounds/` главнее и в браузере. Поменял звук в
`synth.gd` — перепиши эту папку (README, «Сборка для браузера»).

Послушать все звуки по одному: команда ниже кладёт их в `build/sounds_preview/*.wav` (петли — два
раза подряд, чтобы был слышен шов; рядом копии обеих музыкальных тем) и печатает пик и громкость
каждого.

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/export_sounds.tscn --quit-after 20000

Сигналы дня короткие (до 2 с) и мягкие: они звучат много раз за день и не должны раздражать.
Новый звук: запись в `VOLUME` (`autoload/sound.gd`) и `_make_<имя>` в `scripts/synth.gd`.

| Имя | Что звучит | Где |
|---|---|---|
| `hum` | гул офиса (вентиляция, далёкие лампы), петля 6 с | офис, утро, загрузка |
| `type` | **один** щелчок клавиши | офис, мини-игры |
| `paper` | шорох бумаги | офис, занятия, загрузка |
| `phone` | звонок телефона | офис, звонки |
| `crowd`, `city` | толпа и город, петли около 6 с | вечерняя улица |
| `music` | музыка из бара за дверью, приглушённая, петля 8 с (шина «Music») | вечерняя улица |
| `laugh`, `cheer`, `glass` | короткий смех, возглас «эй!», бокалы | вечерняя улица, занятия |
| `car`, `horn` | машина, гудок | улица, выезд с работы |
| `click` | выбор в меню | все экраны |
| `done`, `fail` | удача и ошибка | офис, кабинет, колесо |
| `tick` | щелчок колеса | колесо судьбы, занятия |
| `promotion` | фанфары | экран повышения |
| `morning` | мягкое восходящее арпеджио | утро нового дня (`morning.gd`) |
| `hurry` | два тихих деревянных стука | срок поручения стал красным (`task_manager.gd`, порог `URGENT`) |
| `thief` | низкое «у-у» и шорох бумаг | вор взялся за работу героя (`thieves.gd`) |
| `lunch` | колокольчик «динь-дон» | открылась столовая (с часами) или заурчал живот (без часов), `lunch.gd` |
| `buy` | монеты и звонок кассы | покупки на улице и в кабинете (`shops.gd`, `shop_wardrobe.gd`, `cabinet_menu.gd`) |
| `day_end` | три ноты вниз, офисный сигнал | конец рабочего дня (`office.end_day`) |
| `rush` | три быстрые мягкие ноты вверх | пришло срочное поручение (`task_manager.gd` `add_offer`) |
| `shark` | удар баса вниз, аккорд пилой вверх и порыв воздуха | герой надел маску Акулы, Shift (`office.gd` `_mask_event`) |
| `shark_off` | тот же аккорд вниз и мягкий выдох | маска снята, конец дня в маске, голод снял маску |
| `shark_denied` | глухой приглушённый удар | Shift нажат, а герой голоден (не чаще раза в 0.8 с) |
| `stomach` | урчание живота, два низких рыка | вместе с `shark_denied` и когда голод снял маску (не чаще раза в 2.5 с) |
| `shark_ready` | две быстрые светлые ноты вверх | герой поел, Акула снова доступна |
| `shark_step` | короткий щелчок каблука | шаги Акулы (у обычного клерка шагов нет) |
| `shark_pulse` (петля 2 с) | бас «четыре в пол», 120 ударов в минуту, хэт между долями | пока маска надета; офис и его музыка приглушаются на 9 дБ |
| `shark_wind` (петля 4 с) | воздушный шум, дважды за петлю нарастает | ветер шага Акулы |

В маске фоновые звуки офиса и музыка дня звучат ниже и медленнее (до −16 % высоты): мир в замедлении.
Все звуки Акулы синтезированы в `scripts/synth.gd` (`_make_shark*`, `_make_stomach`): чужих записей и
музыки в них нет. Громкость — общая и музыки из настроек, как у остальных звуков.
| `steps` | шаги, около 3.4 с | финал |
| `tension` | нарастание, около 2 с | финал |
| `axe` | удар за кадром | финал |
| `alley_steps` | шаги по мокрому асфальту, около 3 с | сцена расправы |
| `breath` | дыхание, около 2,6 с | сцена расправы |
| `swing` | свист топора, 0,3 с | сцена расправы |
| `hit` | удар, после него тишина | сцена расправы |

Имена петель (`hum`, `crowd`, `city`, `music`) зацикливаются сами. У событий дня своего звука и
арта нет: объявление идёт утренней новостью, напоминание — строкой в боковой панели (QUESTIONS 167).

## Инвентаризация арта

Всё нарисовано в Aseprite и подключено к игре. Пути — внутри `art_src/` (исходник) и
`assets/sprites/` (PNG). Размер — один кадр в пикселях; кадры лежат в PNG горизонтальной лентой.
`origin` — точка кадра, которую игра ставит в нужное место. Таблица построена по файлам
рядом с PNG (`*.json`).

### Персонажи

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `characters/assistant.aseprite` | `characters/assistant/<тег> (17).png` | 32×32 | 3–4 | помощник; `raise_down` — финал |
| `characters/brooks.aseprite` | `characters/brooks/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/edward.aseprite` | `characters/edward/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/f0_<n>.aseprite` (12) | `characters/f0_<n>/<тег> (16).png` | 32×32 | 4 | сотрудники этажа 1 |
| `characters/f1_<n>.aseprite` (13) | `characters/f1_<n>/<тег> (16).png` | 32×32 | 4 | сотрудники этажа 2 |
| `characters/f2_<n>.aseprite` (12) | `characters/f2_<n>/<тег> (16).png` | 32×32 | 4 | сотрудники этажа 3 |
| `characters/f3_<n>.aseprite` (12) | `characters/f3_<n>/<тег> (16).png` | 32×32 | 4 | сотрудники этажа 4 |
| `characters/f4_<n>.aseprite` (9) | `characters/f4_<n>/<тег> (16).png` | 32×32 | 4 | сотрудники этажа 5 |
| `characters/gene.aseprite` | `characters/gene/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/grimsby.aseprite` | `characters/grimsby/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/hero/car_<n>.aseprite` (3) | `characters/hero/car_<n>/<тег> (16).png` | 32×32 | 4 | брелок, портфель, значок по машине |
| `characters/hero/glasses_<n>.aseprite` (4) | `characters/hero/glasses_<n>/<тег> (16).png` | 32×32 | 4 | очки героя |
| `characters/hero/hair_<n>.aseprite` (3) | `characters/hero/hair_<n>/<тег> (16).png` | 32×32 | 4 | причёски героя |
| `characters/hero/hair_<n>_messy<1,2>.aseprite` (6) | `characters/hero/hair_<n>_messy<1,2>/<тег> (16).png` | 32×32 | 4 | давно не стриженный герой: оброс и лохматый (слой `tufts` поверх обычной причёски) |
| `characters/hero/head.aseprite` | `characters/hero/head{_neutral,_smile,_smug,_tired}/<тег> (16).png` | 32×32 | 4 | лицо героя (четыре настроения) |
| `characters/hero/suit_<цвет>.aseprite` (9) | `characters/hero/suit_<цвет>{_body,_front,_pads}/<тег> (16).png` | 32×32 | 4 | слои героя: костюм (@body, @front, @pads) |
| `characters/hero/watch_<модель>.aseprite` (7) | `characters/hero/watch_<модель>/<тег> (16).png` | 32×32 | 4 | часы на руке |
| `characters/howard.aseprite` | `characters/howard/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/inga.aseprite` | `characters/inga/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/max.aseprite` | `characters/max/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/passerby_<n>.aseprite` (20) | `characters/passerby_<n>/<тег> (16).png` | 32×32 | 4 | прохожие улицы |
| `characters/paula.aseprite` | `characters/paula/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/roman.aseprite` | `characters/roman/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |
| `characters/sterling.aseprite` | `characters/sterling/<тег> (16).png` | 32×32 | 4 | ключевой сотрудник |

### Офис, бумага и топор

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `tiles/aquarium.aseprite` | `tiles/aquarium_{1,2,3,4,5}.png` | 32×37, origin (0,5) | 1 | предмет `i` на карте этажа, этажи 3,4,5 |
| `tiles/armchair.aseprite` | `tiles/armchair_{1,2,3,4,5}.png` | 32×33, origin (0,1) | 1 | предмет `j` на карте этажа, этажи 2,3,4,5 |
| `tiles/axe.aseprite` | `tiles/axe.png` | 20×36 | 1 | этажи офиса |
| `tiles/bench.aseprite` | `tiles/bench_{1,2,3,4,5}.png` | 34×32, origin (1,0) | 1 | предмет `m` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/bin.aseprite` | `tiles/bin_{1,2,3,4,5}.png` | 32×32 | 2 | предмет `n` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/board.aseprite` | `tiles/board_{1,2,3,4,5}.png` | 32×32 | 1 | предмет `N` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/boiler.aseprite` | `tiles/boiler.png` | 32×46, origin (0,14) | 1 | предмет `A` на карте этажа, этажи 1 |
| `tiles/boss_desk.aseprite` | `tiles/boss_desk/<тег> (16).png` | 42×43, origin (5,11) | 6 | предмет `W` на карте этажа, этажи 5 |
| `tiles/boxes.aseprite` | `tiles/boxes_{1,2,3,4,5}.png` | 32×32 | 4 | предмет `B` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/cabinet.aseprite` | `tiles/cabinet_{1,2,3,4,5}.png` | 32×39, origin (0,7) | 2 | предмет `U` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/cabinet_door.aseprite` | `tiles/cabinet_door.png` | 32×32 | 1 | запертая дверь кабинета |
| `tiles/cafeteria.aseprite` | `tiles/cafeteria_{1,2,3,4,5}.png` | 34×34, origin (1,2) | 3 | предмет `C` на карте этажа, этажи 2,3,4,5 |
| `tiles/carpet.aseprite` | `tiles/carpet_{1,2,3,4,5}.png` | 32×32 | 8 | покрытие пола `,`, этажи 2,3,4 |
| `tiles/clock.aseprite` | `tiles/clock_{1,2,3,4,5}.png` | 32×32 | 1 | предмет `Y` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/coat_rack.aseprite` | `tiles/coat_rack_{1,2,3,4,5}.png` | 32×48, origin (0,16) | 1 | предмет `u` на карте этажа, этажи 1,2,3,5 |
| `tiles/coffee.aseprite` | `tiles/coffee_{1,2,3,4,5}.png` | 32×39, origin (0,7) | 1 | предмет `F` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/concrete.aseprite` | `tiles/concrete.png` | 32×32 | 8 | покрытие пола `c`, этажи 1 |
| `tiles/cooler.aseprite` | `tiles/cooler_{1,2,3,4,5}.png` | 32×45, origin (0,13) | 1 | предмет `H` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/copier.aseprite` | `tiles/copier_{1,2,3,4,5}.png` | 32×40, origin (0,8) | 1 | предмет `X` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/deck.aseprite` | `tiles/deck.png` | 32×32 | 8 | покрытие пола `d`, этажи 5 |
| `tiles/decor_aircon.aseprite` | `tiles/decor_aircon_{1,2,3,4,5}.png` | 32×32 | 1 | декор `j`, этажи 1,2,3 |
| `tiles/decor_antenna.aseprite` | `tiles/decor_antenna.png` | 32×51, origin (0,19) | 1 | декор `A`, этажи 5 |
| `tiles/decor_arrow.aseprite` | `tiles/decor_arrow.png` | 32×32 | 1 | декор `O` (ни один план сейчас не ставит) |
| `tiles/decor_cables.aseprite` | `tiles/decor_cables_{1,2,3,4,5}.png` | 32×32 | 8 | декор `C`, этажи 1,2,3,4,5 |
| `tiles/decor_calendar.aseprite` | `tiles/decor_calendar_{1,2,3,4,5}.png` | 32×32 | 1 | декор `k`, этажи 1,2,3,4,5 |
| `tiles/decor_certificates.aseprite` | `tiles/decor_certificates_{1,2,3,4,5}.png` | 32×32 | 1 | декор `d`, этажи 3,4,5 |
| `tiles/decor_chandelier.aseprite` | `tiles/decor_chandelier_{1,2,3,4,5}.png` | 38×80, origin (3,48) | 1 | декор `3`, этажи 4,5 |
| `tiles/decor_chart.aseprite` | `tiles/decor_chart_{1,2,3,4,5}.png` | 32×32 | 3 | декор `c`, этажи 2,3 |
| `tiles/decor_cobweb.aseprite` | `tiles/decor_cobweb.png` | 32×32 | 1 | декор `h`, этажи 1 |
| `tiles/decor_crack.aseprite` | `tiles/decor_crack.png` | 32×32 | 3 | декор `X`, этажи 1 |
| `tiles/decor_drain.aseprite` | `tiles/decor_drain.png` | 32×32 | 1 | декор `D`, этажи 1 |
| `tiles/decor_duct.aseprite` | `tiles/decor_duct.png` | 32×32 | 8 | декор `v` (ни один план сейчас не ставит) |
| `tiles/decor_exit.aseprite` | `tiles/decor_exit.png` | 32×32 | 1 | декор `e`, этажи 2 |
| `tiles/decor_extinguisher.aseprite` | `tiles/decor_extinguisher_{1,2,3,4,5}.png` | 32×32 | 1 | декор `x`, этажи 1,2,3 |
| `tiles/decor_fan.aseprite` | `tiles/decor_fan.png` | 46×72, origin (7,40) | 2 | декор `4` (ни один план сейчас не ставит) |
| `tiles/decor_fusebox.aseprite` | `tiles/decor_fusebox.png` | 32×32 | 1 | декор `f`, этажи 1 |
| `tiles/decor_garland.aseprite` | `tiles/decor_garland.png` | 32×58, origin (0,26) | 3 | декор `5` (ни один план сейчас не ставит) |
| `tiles/decor_grate.aseprite` | `tiles/decor_grate.png` | 32×32 | 1 | декор `F` (ни один план сейчас не ставит) |
| `tiles/decor_hatch.aseprite` | `tiles/decor_hatch.png` | 32×32 | 1 | декор `T`, этажи 5 |
| `tiles/decor_helipad.aseprite` | `tiles/decor_helipad.png` | 126×78, origin (31,23) | 1 | декор `H`, этажи 5 |
| `tiles/decor_hero_mat.aseprite` | `tiles/decor_hero_mat_{1,2,3,4,5}.png` | 52×32, origin (10,0) | 1 | декор `I`, этажи 1,2,3,4,5 |
| `tiles/decor_hero_rug.aseprite` | `tiles/decor_hero_rug_{1,2,3,4,5}.png` | 82×46, origin (25,7) | 1 | декор `V`, этажи 1,2,3,4,5 |
| `tiles/decor_hooks.aseprite` | `tiles/decor_hooks_{1,2,3,4,5}.png` | 32×32 | 1 | декор `r`, этажи 1,2 |
| `tiles/decor_litter.aseprite` | `tiles/decor_litter_{1,2,3,4,5}.png` | 32×32 | 8 | декор `B`, этажи 1,2 |
| `tiles/decor_logo.aseprite` | `tiles/decor_logo_{1,2,3,4,5}.png` | 80×60, origin (8,0) | 1 | декор `L`, этажи 4,5 |
| `tiles/decor_map.aseprite` | `tiles/decor_map_{1,2,3,4,5}.png` | 32×32 | 1 | декор `m`, этажи 1,2,3,4,5 |
| `tiles/decor_mat.aseprite` | `tiles/decor_mat_{1,2,3,4,5}.png` | 32×32 | 1 | декор `M`, этажи 2,3,4,5 |
| `tiles/decor_menu.aseprite` | `tiles/decor_menu.png` | 32×32 | 3 | декор `u` (ни один план сейчас не ставит) |
| `tiles/decor_mirror.aseprite` | `tiles/decor_mirror_{1,2,3,4,5}.png` | 32×32 | 1 | декор `y`, этажи 4,5 |
| `tiles/decor_nameplate.aseprite` | `tiles/decor_nameplate_{1,2,3,4,5}.png` | 32×32 | 1 | декор `q`, этажи 1,2,3,4,5 |
| `tiles/decor_neon.aseprite` | `tiles/decor_neon.png` | 32×32 | 1 | декор `z`, этажи 5 |
| `tiles/decor_notes.aseprite` | `tiles/decor_notes_{1,2,3,4,5}.png` | 32×32 | 2 | декор `n`, этажи 1,2 |
| `tiles/decor_painting.aseprite` | `tiles/decor_painting_{1,2,3,4,5}.png` | 32×32 | 2 | декор `a`, этажи 3,4,5 |
| `tiles/decor_papers.aseprite` | `tiles/decor_papers_{1,2,3,4,5}.png` | 32×32 | 8 | декор `Q`, этажи 1,2,3 |
| `tiles/decor_pendant.aseprite` | `tiles/decor_pendant_{1,2,3,4,5}.png` | 32×76, origin (0,44) | 1 | декор `1`, этажи 1,2,3 |
| `tiles/decor_pipe.aseprite` | `tiles/decor_pipe.png` | 32×32 | 1 | декор `p`, этажи 1 |
| `tiles/decor_portrait.aseprite` | `tiles/decor_portrait_{1,2,3,4,5}.png` | 32×32 | 1 | декор `b`, этажи 4,5 |
| `tiles/decor_poster.aseprite` | `tiles/decor_poster_{1,2,3,4,5}.png` | 32×32 | 2 | декор `o`, этажи 1,2,3,4 |
| `tiles/decor_powerstrip.aseprite` | `tiles/decor_powerstrip_{1,2,3,4,5}.png` | 32×32 | 8 | декор `J`, этажи 1,2,3 |
| `tiles/decor_puddle.aseprite` | `tiles/decor_puddle.png` | 32×32 | 1 | декор `U`, этажи 1 |
| `tiles/decor_rug.aseprite` | `tiles/decor_rug.png` | 188×105, origin (78,36) | 1 | декор `R`, этажи 5 |
| `tiles/decor_runner.aseprite` | `tiles/decor_runner_{1,2,3,4,5}.png` | 32×32 | 1 | декор `N`, этажи 3,4 |
| `tiles/decor_sconce.aseprite` | `tiles/decor_sconce_{1,2,3,4,5}.png` | 32×32 | 1 | декор `l`, этажи 4,5 |
| `tiles/decor_screen.aseprite` | `tiles/decor_screen.png` | 32×32 | 8 | декор `t`, этажи 3 |
| `tiles/decor_skylight.aseprite` | `tiles/decor_skylight.png` | 63×32 | 1 | декор `W`, этажи 5 |
| `tiles/decor_socket.aseprite` | `tiles/decor_socket_{1,2,3,4,5}.png` | 32×32 | 1 | декор `s`, этажи 1,2,3 |
| `tiles/decor_spill.aseprite` | `tiles/decor_spill.png` | 32×32 | 1 | декор `G`, этажи 1 |
| `tiles/decor_stain.aseprite` | `tiles/decor_stain_{1,2,3,4,5}.png` | 34×32 | 8 | декор `S`, этажи 1,2 |
| `tiles/decor_station_mark.aseprite` | `tiles/decor_station_mark.png` | 32×32 | 1 | декор `E`, этажи 1,2,3,4,5 |
| `tiles/decor_stripe.aseprite` | `tiles/decor_stripe.png` | 32×32 | 8 | декор `Y` (ни один план сейчас не ставит) |
| `tiles/decor_tower.aseprite` | `tiles/decor_tower.png` | 32×41, origin (0,9) | 1 | декор `K`, этажи 5 |
| `tiles/decor_tube.aseprite` | `tiles/decor_tube_{1,2,3,4,5}.png` | 32×74, origin (0,42) | 1 | декор `2`, этажи 1,2,3 |
| `tiles/decor_vent.aseprite` | `tiles/decor_vent.png` | 32×32 | 1 | декор `g`, этажи 1 |
| `tiles/decor_wall_shelf.aseprite` | `tiles/decor_wall_shelf_{1,2,3,4,5}.png` | 32×32 | 3 | декор `w`, этажи 2,3,4 |
| `tiles/decor_whiteboard.aseprite` | `tiles/decor_whiteboard.png` | 32×32 | 8 | декор `i`, этажи 3 |
| `tiles/desk.aseprite` | `tiles/desk_{1,2,3,4,5}.png` | 38×42, origin (3,10) | 16 | предмет `D` на карте этажа, загрузка, меню, этажи 1,2,3,4,5 |
| `tiles/door.aseprite` | `tiles/door_{1,2,3,4,5}.png` | 32×32 | 1 | предмет `Z` на карте этажа, этажи 1,2,3,4 |
| `tiles/elevator.aseprite` | `tiles/elevator_{1,2,3,4,5}.png` | 32×45, origin (0,13) | 1 | предмет `E` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/ficus.aseprite` | `tiles/ficus_{1,2,3,4,5}.png` | 32×48, origin (0,16) | 1 | предмет `p` на карте этажа, этажи 2,4,5 |
| `tiles/file_cart.aseprite` | `tiles/file_cart_{1,2,3,4,5}.png` | 32×32 | 4 | предмет `l` на карте этажа, этажи 1,2,3,4 |
| `tiles/flipchart.aseprite` | `tiles/flipchart_{1,2,3,4,5}.png` | 32×43, origin (0,11) | 3 | предмет `z` на карте этажа, этажи 2,3,4,5 |
| `tiles/floor.aseprite` | `tiles/floor_{1,2,3,4,5}.png` | 32×32 | 8 | покрытие пола `.`, этажи 1,2,3,4,5 |
| `tiles/fridge.aseprite` | `tiles/fridge_{1,2,3,4,5}.png` | 32×43, origin (0,11) | 1 | предмет `f` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/glass.aseprite` | `tiles/glass_{1,2,3,4,5}/<тег> (16).png` | 32×40, origin (0,8) | 1 | предмет `G` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/globe.aseprite` | `tiles/globe_{1,2,3,4,5}.png` | 32×37, origin (0,5) | 1 | предмет `g` на карте этажа, этажи 2,4,5 |
| `tiles/herringbone.aseprite` | `tiles/herringbone_{1,2,3,4,5}.png` | 32×32 | 6 | покрытие пола `h`, этажи 3,4,5 |
| `tiles/kitchen.aseprite` | `tiles/kitchen_{1,2,3,4,5}.png` | 32×32 | 1 | покрытие пола `=`, этажи 1,2,3 |
| `tiles/lamp.aseprite` | `tiles/lamp_{1,2,3,4,5}.png` | 32×46, origin (0,14) | 1 | предмет `L` на карте этажа, этажи 4,5 |
| `tiles/lino.aseprite` | `tiles/lino_{1,2,3,4,5}.png` | 32×32 | 8 | покрытие пола `l`, этажи 1,2,3 |
| `tiles/marble.aseprite` | `tiles/marble_{1,2,3,4,5}.png` | 32×32 | 8 | покрытие пола `;`, этажи 4,5 |
| `tiles/meeting_carpet.aseprite` | `tiles/meeting_carpet_{1,2,3,4,5}.png` | 32×32 | 8 | покрытие пола `m`, этажи 3,4,5 |
| `tiles/meeting_table.aseprite` | `tiles/meeting_table_{1,2,3,4,5}/<тег> (16).png` | 32×38, origin (0,6) | 3 | предмет `R` на карте этажа, этажи 3,4,5 |
| `tiles/my_desk.aseprite` | `tiles/my_desk_{1,2,3,4,5}.png` | 32×39, origin (0,7) | 1 | предмет `M` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/office_chair.aseprite` | `tiles/office_chair_{1,2,3,4,5}.png` | 32×32 | 15 | стулья под сидящими, этажи 1,2,3,4,5 |
| `tiles/paper.aseprite` | `tiles/paper.png` | 32×32 | 1 | загрузка, летящие листы меню, этажи 1 |
| `tiles/paper_stack.aseprite` | `tiles/paper_stack.png` | 32×34, origin (0,2) | 8 | предмет `Q` на карте этажа (ни один план сейчас не ставит) |
| `tiles/parquet.aseprite` | `tiles/parquet_{1,2,3,4,5}.png` | 32×32 | 3 | покрытие пола `:`, этажи 1,2,3,4,5 |
| `tiles/phone.aseprite` | `tiles/phone_{1,2,3,4,5}.png` | 32×34, origin (0,2) | 1 | предмет `h` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/plant.aseprite` | `tiles/plant_{1,2,3,4,5}.png` | 32×40, origin (0,8) | 2 | предмет `P` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/printer.aseprite` | `tiles/printer_{1,2,3,4,5}.png` | 32×38, origin (0,6) | 1 | предмет `O` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/reception.aseprite` | `tiles/reception_{1,2,3,4,5}.png` | 34×34, origin (1,2) | 1 | предмет `r` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/red_chair.aseprite` | `tiles/red_chair.png` | 38×55, origin (3,23) | 1 | предмет `K` на карте этажа, этажи 5 |
| `tiles/roof_edge.aseprite` | `tiles/roof_edge/<тег> (16).png` | 32×37 | 8 | предмет `~` на карте этажа, этажи 5 |
| `tiles/roof_floor.aseprite` | `tiles/roof_floor.png` | 32×32 | 8 | покрытие пола `^`, этажи 5 |
| `tiles/round_table.aseprite` | `tiles/round_table_{1,2,3,4,5}.png` | 32×32 | 3 | предмет `o` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/rug_bottom.aseprite` | `tiles/rug_bottom_{1,2,3,4,5}.png` | 32×32 | 1 | стыки покрытий и кайма ковра, этажи 4,5 |
| `tiles/rug_left.aseprite` | `tiles/rug_left_{1,2,3,4,5}.png` | 32×32 | 1 | стыки покрытий и кайма ковра, этажи 4,5 |
| `tiles/rug_right.aseprite` | `tiles/rug_right_{1,2,3,4,5}.png` | 32×32 | 1 | стыки покрытий и кайма ковра, этажи 4,5 |
| `tiles/rug_top.aseprite` | `tiles/rug_top_{1,2,3,4,5}.png` | 32×32 | 1 | стыки покрытий и кайма ковра, этажи 4,5 |
| `tiles/safe.aseprite` | `tiles/safe_{1,2,3,4,5}.png` | 32×36, origin (0,4) | 2 | предмет `x` на карте этажа, этажи 1,5 |
| `tiles/server.aseprite` | `tiles/server_{1,2,3,4,5}.png` | 32×45, origin (0,13) | 3 | предмет `e` на карте этажа, этажи 3,4 |
| `tiles/shelf.aseprite` | `tiles/shelf_{1,2,3,4,5}.png` | 34×51, origin (1,19) | 8 | предмет `S` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/side_table.aseprite` | `tiles/side_table_{1,2,3,4,5}.png` | 32×35, origin (0,3) | 2 | предмет `q` на карте этажа, этажи 3,4 |
| `tiles/side_window.aseprite` | `tiles/side_window_{1,2,3,4,5}.png` | 32×32 | 2 | предмет `<` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/sign.aseprite` | `tiles/sign_{1,2,3,4,5}.png` | 32×32 | 1 | предмет `I` на карте этажа, этажи 1,2,3,4 |
| `tiles/sink.aseprite` | `tiles/sink_{1,2,3,4,5}.png` | 34×32, origin (1,0) | 1 | предмет `k` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/sofa.aseprite` | `tiles/sofa_{1,2,3,4,5}.png` | 34×32, origin (1,0) | 2 | предмет `J` на карте этажа, этажи 2,3,4,5 |
| `tiles/sort_table.aseprite` | `tiles/sort_table_{1,2,3,4,5}.png` | 34×32, origin (1,0) | 1 | предмет `T` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/stamp_desk.aseprite` | `tiles/stamp_desk_{1,2,3,4,5}.png` | 32×37, origin (0,5) | 1 | предмет `t` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/stationery.aseprite` | `tiles/stationery_{1,2,3,4,5}.png` | 32×43, origin (0,11) | 8 | предмет `y` на карте этажа, этажи 1,2,3,4 |
| `tiles/tiles.aseprite` | `tiles/tiles_{1,2,3,4,5}.png` | 32×32 | 7 | покрытие пола `t`, этажи 1,2 |
| `tiles/trim_left.aseprite` | `tiles/trim_left_{1,2,3,4,5}.png` | 33×32, origin (1,0) | 1 | стыки покрытий и кайма ковра, этажи 1,2,3,4,5 |
| `tiles/trim_top.aseprite` | `tiles/trim_top_{1,2,3,4,5}.png` | 32×33, origin (0,1) | 1 | стыки покрытий и кайма ковра, этажи 1,2,3,4,5 |
| `tiles/vending.aseprite` | `tiles/vending_{1,2,3,4,5}.png` | 32×45, origin (0,13) | 4 | предмет `v` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/wall.aseprite` | `tiles/wall_{1,2,3,4,5}/<тег> (6).png` | 32×32 | 8 | предмет `#` на карте этажа, этажи 1,2,3,4,5 |
| `tiles/wall_top.aseprite` | `tiles/wall_top_{1,2,3,4,5}.png` | 32×32 | 8 | стена без лица, этажи 1,2,3,4,5 |
| `tiles/window.aseprite` | `tiles/window_{1,2,3,4,5}.png` | 32×32 | 8 | предмет `V` на карте этажа, этажи 1,2,3,4 |

### Улица

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `street/alley.aseprite` | `street/alley.png` | 60×114, origin (30,114) | 1 | переулок |
| `street/atelier.aseprite` | `street/atelier.png` | 122×92, origin (61,92) | 2 | дом улицы: atelier |
| `street/bar.aseprite` | `street/bar.png` | 122×85, origin (61,82) | 2 | дом улицы: bar |
| `street/barber.aseprite` | `street/barber.png` | 122×96, origin (61,96) | 2 | дом улицы: barber |
| `street/bin.aseprite` | `street/bin.png` | 20×19, origin (10,16) | 1 | урна |
| `street/booth.aseprite` | `street/booth.png` | 20×43, origin (10,40) | 1 | телефонная будка |
| `street/car_1.aseprite` | `street/car_1.png` | 96×48, origin (0,48) | 1 | прежняя первая машина (не используется) |
| `street/car_breeze.aseprite` | `street/car_breeze.png` | 96×48, origin (0,48) | 1 | машина героя: улица, утро, салон, выезд |
| `street/car_2.aseprite` | `street/car_2.png` | 96×48, origin (0,48) | 1 | машина героя: улица, утро, салон, выезд |
| `street/car_castellan.aseprite` | `street/car_castellan.png` | 96×48, origin (0,48) | 1 | машина героя: улица, утро, салон, выезд |
| `street/car_rossetti.aseprite` | `street/car_rossetti.png` | 96×48, origin (0,48) | 1 | машина героя: улица, утро, салон, выезд |
| `street/cards.aseprite` | `street/cards.png` | 122×72, origin (61,72) | 2 | дом улицы: cards |
| `street/cars.aseprite` | `street/cars.png` | 122×68, origin (61,68) | 2 | дом улицы: cars |
| `street/crosswalk.aseprite` | `street/crosswalk.png` | 48×44, origin (24,0) | 1 | зебра и стоп-линии |
| `street/extra_backpack.aseprite` | `street/extra_backpack.png` | 16×10 | 1 | вечерняя улица, выезд, утро |
| `street/extra_bag.aseprite` | `street/extra_bag.png` | 16×10 | 1 | вечерняя улица, выезд, утро |
| `street/extra_cap.aseprite` | `street/extra_cap.png` | 16×10 | 1 | вечерняя улица, выезд, утро |
| `street/extra_hat.aseprite` | `street/extra_hat.png` | 16×10 | 1 | вечерняя улица, выезд, утро |
| `street/food.aseprite` | `street/food.png` | 92×102, origin (46,102) | 2 | дом улицы: food |
| `street/ground.aseprite` | `street/ground.png` | 320×100 | 2 | дальний тротуар, дорога, ближний тротуар |
| `street/headlight.aseprite` | `street/headlight.png` | 52×22, origin (0,11) | 1 | свет фар |
| `street/hero_marker.aseprite` | `street/hero_marker.png` | 10×6, origin (5,4) | 1 | стрелка над героем |
| `street/home.aseprite` | `street/home.png` | 122×136, origin (61,132) | 2 | дом улицы: home |
| `street/horn.aseprite` | `street/horn.png` | 12×12, origin (6,6) | 2 | гудок машины |
| `street/house_10.aseprite` | `street/house_10.png` | 62×78, origin (31,78) | 1 | дом улицы: house_10 |
| `street/house_14.aseprite` | `street/house_14.png` | 92×99, origin (46,98) | 1 | дом улицы: house_14 |
| `street/house_17.aseprite` | `street/house_17.png` | 82×74, origin (41,74) | 1 | дом улицы: house_17 |
| `street/house_6.aseprite` | `street/house_6.png` | 62×78, origin (31,76) | 1 | дом улицы: house_6 |
| `street/house_cinema.aseprite` | `street/house_cinema.png` | 92×90, origin (46,90) | 1 | дом улицы: house_cinema |
| `street/house_photo.aseprite` | `street/house_photo.png` | 62×66, origin (31,66) | 1 | дом улицы: house_photo |
| `street/house_post.aseprite` | `street/house_post.png` | 62×113, origin (31,112) | 1 | дом улицы: house_post |
| `street/house_video.aseprite` | `street/house_video.png` | 92×87, origin (46,86) | 1 | дом улицы: house_video |
| `street/hydrant.aseprite` | `street/hydrant.png` | 20×15, origin (10,12) | 1 | гидрант |
| `street/lamp.aseprite` | `street/lamp.png` | 18×60, origin (9,57) | 1 | фонарь |
| `street/lane_dash.aseprite` | `street/lane_dash.png` | 16×1 | 1 | вечерняя улица, выезд, утро |
| `street/mailbox.aseprite` | `street/mailbox.png` | 20×22, origin (10,19) | 1 | почтовый ящик |
| `street/neon_box.aseprite` | `street/neon_box.png` | 16×14 | 1 | неоновые вывески и таблички под текстом |
| `street/newsbox.aseprite` | `street/newsbox.png` | 20×19, origin (10,16) | 1 | газетный автомат |
| `street/office.aseprite` | `street/office.png` | 202×138, origin (101,136) | 1 | здание офиса |
| `street/pharmacy.aseprite` | `street/pharmacy.png` | 62×116, origin (31,116) | 2 | дом улицы: pharmacy |
| `street/reflection.aseprite` | `street/reflection.png` | 56×28, origin (28,0) | 1 | отражение неона на тротуаре |
| `street/sign_plate.aseprite` | `street/sign_plate.png` | 16×13 | 2 | вечерняя улица, выезд, утро |
| `street/sky.aseprite` | `street/sky.png` | 320×84 | 1 | небо, луна |
| `street/skyline_far.aseprite` | `street/skyline_far.png` | 432×84 | 1 | два дальних плана с параллаксом |
| `street/skyline_near.aseprite` | `street/skyline_near.png` | 432×84 | 1 | вечерняя улица, выезд, утро |
| `street/stars.aseprite` | `street/stars.png` | 320×84 | 3 | вечерняя улица, выезд, утро |
| `street/steam.aseprite` | `street/steam.png` | 16×16, origin (8,8) | 5 | пар из решётки у переулка |
| `street/taillight.aseprite` | `street/taillight.png` | 12×10, origin (0,5) | 1 | вечерняя улица, выезд, утро |
| `street/traffic_black.aseprite` | `street/traffic_black.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_blue.aseprite` | `street/traffic_blue.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_green.aseprite` | `street/traffic_green.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_light_0.aseprite` | `street/traffic_light_0.png` | 8×39, origin (4,39) | 1 | светофор |
| `street/traffic_light_1.aseprite` | `street/traffic_light_1.png` | 8×39, origin (4,39) | 1 | светофор |
| `street/traffic_light_2.aseprite` | `street/traffic_light_2.png` | 8×39, origin (4,39) | 1 | светофор |
| `street/traffic_orange.aseprite` | `street/traffic_orange.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_red.aseprite` | `street/traffic_red.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_taxi.aseprite` | `street/traffic_taxi.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_van.aseprite` | `street/traffic_van.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/traffic_white.aseprite` | `street/traffic_white.png` | 80×40, origin (0,40) | 1 | машина потока |
| `street/watch.aseprite` | `street/watch.png` | 122×120, origin (61,120) | 2 | дом улицы: watch |

### Часы

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `watches/none.aseprite` | `watches/none.png` | 96×22 | 2 | шкала дня без часов |
| `watches/none_bar.aseprite` | `watches/none_bar.png` | 4×4 | 2 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/none_sun.aseprite` | `watches/none_sun.png` | 13×13, origin (6,6) | 1 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>.aseprite` (7) | `watches/watch_<модель>.png` | 96×22 | 2 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_bar.aseprite` (7) | `watches/watch_<модель>_bar.png` | 4×4 | 5 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_digits.aseprite` (7) | `watches/watch_<модель>_digits.png` | 7×11, 8×10 | 22 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_hours.aseprite` (5) | `watches/watch_<модель>_hours.png` | 15×15, 17×17, 19×19 | 60 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_marks.aseprite` (5) | `watches/watch_<модель>_marks.png` | 96×22 | 1 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_minutes.aseprite` (5) | `watches/watch_<модель>_minutes.png` | 15×15, 17×17, 19×19 | 60 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_seconds.aseprite` | `watches/watch_chrono_seconds.png` | 19×19 | 60 | часы верхней панели и витрина (`watch_face.gd`) |
| `watches/watch_<модель>_small.aseprite` | `watches/watch_digital_small.png` | 4×5 | 11 | часы верхней панели и витрина (`watch_face.gd`) |

### Обед

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `lunch/belt.aseprite` | `lunch/belt.png` | 2×3 | 1 | обед: прилавок и очередь |
| `lunch/dish_bun.aseprite` | `lunch/dish_bun.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_cake.aseprite` | `lunch/dish_cake.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_compote.aseprite` | `lunch/dish_compote.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_cutlet.aseprite` | `lunch/dish_cutlet.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_salad.aseprite` | `lunch/dish_salad.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_soup.aseprite` | `lunch/dish_soup.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_steak.aseprite` | `lunch/dish_steak.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/dish_tea.aseprite` | `lunch/dish_tea.png` | 32×32 | 1 | обед: прилавок и очередь |
| `lunch/order_cell.aseprite` | `lunch/order_cell.png` | 24×22 | 2 | обед: прилавок и очередь |
| `lunch/queue_arrow.aseprite` | `lunch/queue_arrow.png` | 16×20, origin (13,10) | 1 | обед: прилавок и очередь |
| `lunch/queue_bar.aseprite` | `lunch/queue_bar.png` | 26×6, origin (13,3) | 1 | обед: прилавок и очередь |
| `lunch/queue_fill.aseprite` | `lunch/queue_fill.png` | 8×4 | 1 | обед: прилавок и очередь |
| `lunch/shelf.aseprite` | `lunch/shelf.png` | 356×36 | 2 | обед: прилавок и очередь |
| `lunch/tray.aseprite` | `lunch/tray.png` | 40×7, origin (20,1) | 1 | обед: прилавок и очередь |

### Мини-игры

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `activities/bar_back.aseprite` | `activities/bar_back.png` | 8×8 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/bar_fill.aseprite` | `activities/bar_fill.png` | 8×8 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/card.aseprite` | `activities/card.png` | 12×12 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_band.aseprite` | `activities/coffee_band.png` | 8×8 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_cube.aseprite` | `activities/coffee_cube.png` | 14×14, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_foam.aseprite` | `activities/coffee_foam.png` | 12×4 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_glass.aseprite` | `activities/coffee_glass.png` | 72×96 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_line.aseprite` | `activities/coffee_line.png` | 12×2 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_liquid.aseprite` | `activities/coffee_liquid.png` | 12×12 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_pour.aseprite` | `activities/coffee_pour.png` | 6×8 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/coffee_set.aseprite` | `activities/coffee_set.png` | 134×130 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/contract_blot.aseprite` | `activities/contract_blot.png` | 13×11 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/contract_card.aseprite` | `activities/contract_card.png` | 112×20 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/contract_rule.aseprite` | `activities/contract_rule.png` | 220×2 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/contract_sheet.aseprite` | `activities/contract_sheet.png` | 282×134, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/copier_glass.aseprite` | `activities/copier_glass.png` | 156×126 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/copier_lamp.aseprite` | `activities/copier_lamp.png` | 16×16 | 3 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/copier_machine.aseprite` | `activities/copier_machine.png` | 182×106, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/copier_mark.aseprite` | `activities/copier_mark.png` | 12×12 | 8 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/copier_scan.aseprite` | `activities/copier_scan.png` | 8×10 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/deadline_back.aseprite` | `activities/deadline_back.png` | 372×4 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/deadline_fill.aseprite` | `activities/deadline_fill.png` | 8×4 | 3 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/file_arrow.aseprite` | `activities/file_arrow.png` | 16×23 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/file_drawer.aseprite` | `activities/file_drawer.png` | 362×54, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/file_folder.aseprite` | `activities/file_folder.png` | 16×36 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/file_gap.aseprite` | `activities/file_gap.png` | 2×48 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/file_tab.aseprite` | `activities/file_tab.png` | 12×5 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/gauge_back.aseprite` | `activities/gauge_back.png` | 10×18 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/gauge_marker.aseprite` | `activities/gauge_marker.png` | 6×32, origin (3,7) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/gauge_zone.aseprite` | `activities/gauge_zone.png` | 10×18 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_edge.aseprite` | `activities/jam_edge.png` | 88×9 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_gauge.aseprite` | `activities/jam_gauge.png` | 28×120 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_limit.aseprite` | `activities/jam_limit.png` | 28×5 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_page.aseprite` | `activities/jam_page.png` | 88×12 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_printer.aseprite` | `activities/jam_printer.png` | 182×60, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/jam_tear.aseprite` | `activities/jam_tear.png` | 76×40 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/key.aseprite` | `activities/key.png` | 24×24 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/meeting_body.aseprite` | `activities/meeting_body.png` | 28×10 | 4 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/meeting_head.aseprite` | `activities/meeting_head.png` | 22×22 | 4 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/meeting_hit.aseprite` | `activities/meeting_hit.png` | 8×3 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/meeting_table.aseprite` | `activities/meeting_table.png` | 222×16, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/outline.aseprite` | `activities/outline.png` | 10×10 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/paper_mark.aseprite` | `activities/paper_mark.png` | 172×8 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/paper_packet.aseprite` | `activities/paper_packet.png` | 16×8 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/paper_tray.aseprite` | `activities/paper_tray.png` | 132×136 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/phone_base.aseprite` | `activities/phone_base.png` | 70×40, origin (35,9) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/phone_bubble.aseprite` | `activities/phone_bubble.png` | 266×64 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/phone_handset.aseprite` | `activities/phone_handset.png` | 78×18, origin (39,5) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/phone_ring.aseprite` | `activities/phone_ring.png` | 24×24 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/report_cell.aseprite` | `activities/report_cell.png` | 34×40, origin (1,1) | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/report_cursor.aseprite` | `activities/report_cursor.png` | 14×8 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/report_line.aseprite` | `activities/report_line.png` | 12×3 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/report_monitor.aseprite` | `activities/report_monitor.png` | 340×146 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/sheet.aseprite` | `activities/sheet.png` | 12×12 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/sheet_head.aseprite` | `activities/sheet_head.png` | 8×6 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/sheet_line.aseprite` | `activities/sheet_line.png` | 12×2 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/sort_folder.aseprite` | `activities/sort_folder.png` | 82×43, origin (1,6) | 3 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/stamp_form.aseprite` | `activities/stamp_form.png` | 172×138, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/stamp_over.aseprite` | `activities/stamp_over.png` | 36×24 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/stamp_print.aseprite` | `activities/stamp_print.png` | 36×24 | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/stamp_target.aseprite` | `activities/stamp_target.png` | 40×28 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/stamp_tool.aseprite` | `activities/stamp_tool.png` | 20×29 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/step.aseprite` | `activities/step.png` | 8×5 | 4 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/verdict.aseprite` | `activities/verdict.png` | 24×24, origin (1,1) | 2 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/window.aseprite` | `activities/window.png` | 380×258 | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |
| `activities/window_frame.aseprite` | `activities/window_frame.png` | 382×260, origin (1,1) | 1 | мини-игры (`scripts/activities/`, `minigame.gd`) |

### Музыка: `assets/audio/music/`
`menu_theme.wav` — музыка главного меню (и экранов выбора сложности, имени и статистики): синтвейв
с запоминающимся мотивом (ля минор, 100 ударов в минуту, 16 тактов: мотив, повтор, середина, мотив
октавой выше), петля 38,4 с без шва. Заглушку делает `python tools/make_music.py`.
`work_theme.wav` — тихая тема рабочего дня (офис, утро, загрузка): медленное электропиано без
ударных, петля 26,7 с; звучит далеко под гулом офиса. Заглушку делает
`python tools/make_work_music.py`.
Замени своим треком с тем же именем (`.ogg`, `.wav` или `.mp3`; если файлов несколько, берётся первый
в этом порядке). Обе темы и музыка бара на улице (`music`) идут через шину «Music» с отдельной
громкостью в настройках («Музыка», `music_volume`); общая громкость и выключение звука действуют и
на неё. Уровни тем — `MUSIC_DB`, нарастание и затухание — `MUSIC_IN` и `MUSIC_OUT` в
`autoload/sound.gd`.

## Эффекты

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `fx/bubble.aseprite` | `fx/bubble.png` | 18×14, origin (1,1) | 3 | эффекты и мелкое движение |
| `fx/confetti.aseprite` | `fx/confetti.png` | 6×7 | 6 | эффекты и мелкое движение |
| `fx/copier_light.aseprite` | `fx/copier_light_{1,2,3,4,5}.png` | 2×4 | 1 | эффекты и мелкое движение |
| `fx/cup.aseprite` | `fx/cup_{1,2,3,4,5}.png` | 14×9, origin (4,1) | 2 | кружка в руке, взятые листы, «+», пузырь разговора |
| `fx/cursor.aseprite` | `fx/cursor_{1,2,3,4,5}.png` | 3×2 | 1 | эффекты и мелкое движение |
| `fx/fish.aseprite` | `fx/fish_{1,2,3,4,5}.png` | 4×2 | 2 | эффекты и мелкое движение |
| `fx/grab_sheet.aseprite` | `fx/grab_sheet_{1,2,3,4,5}.png` | 12×14, origin (1,1) | 1 | эффекты и мелкое движение |
| `fx/paper_fly.aseprite` | `fx/paper_fly_{1,2,3,4,5}.png` | 10×12, origin (5,6) | 1 | летающие листы в офисе |
| `fx/plus.aseprite` | `fx/plus_{1,2,3,4,5}.png` | 7×7 | 1 | эффекты и мелкое движение |
| `fx/server_lamp.aseprite` | `fx/server_lamp.png` | 2×1 | 1 | эффекты и мелкое движение |
| `fx/shadow.aseprite` | `fx/shadow.png` | 22×8 | 1 | эффекты и мелкое движение |
| `fx/smoke.aseprite` | `fx/smoke.png` | 14×14 | 11 | эффекты и мелкое движение; пыль из-под ног Акулы (`shark_trail.gd`) |
| `fx/spark.aseprite` | `fx/spark.png` | 4×3 | 2 | искры реакций, дым «Лады», конфетти повышения |
| `fx/steam.aseprite` | `fx/steam.png` | 2×2 | 1 | эффекты и мелкое движение |
| `fx/steam_cup.aseprite` | `fx/steam_cup.png` | 1×2 | 1 | эффекты и мелкое движение |
| `fx/vending_scan.aseprite` | `fx/vending_scan.png` | 17×1 | 1 | эффекты и мелкое движение |
| `fx/water_bubble.aseprite` | `fx/water_bubble.png` | 3×3 | 1 | эффекты и мелкое движение |
| `fx/water_dot.aseprite` | `fx/water_dot.png` | 1×1 | 1 | эффекты и мелкое движение |

### Метки

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `markers/arrow.aseprite` | `markers/arrow.png` | 76×76, origin (38,38) | 96 | метки над этажом (`markers.gd`) |
| `markers/bar_back.aseprite` | `markers/bar_back.png` | 34×7 | 1 | метки над этажом (`markers.gd`) |
| `markers/bar_fill.aseprite` | `markers/bar_fill.png` | 8×5 | 3 | метки над этажом (`markers.gd`) |
| `markers/corners.aseprite` | `markers/corners.png` | 9×9 | 4 | метки над этажом (`markers.gd`) |
| `markers/offer.aseprite` | `markers/offer.png` | 12×22, origin (4,2) | 1 | «!», полоски над людьми, уголки рамки, стрелка-указатель |
| `markers/ring.aseprite` | `markers/ring.png` | 15×16 | 2 | метки над этажом (`markers.gd`) |
| `markers/rush.aseprite` | `markers/rush.png` | 20×22, origin (8,2) | 1 | «!!» над коллегой со срочным поручением (`markers.gd`) |
| `markers/thief.aseprite` | `markers/thief.png` | 24×42, origin (12,4) | 2 | метки над этажом (`markers.gd`) |

### Интерфейс

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `ui/bar_back.aseprite` | `ui/bar_back.png` | 8×8 | 1 | шкалы (репутация, подозрение и др.) |
| `ui/bar_fill.aseprite` | `ui/bar_fill.png` | 4×4 | 1 | интерфейс |
| `ui/bar_shine.aseprite` | `ui/bar_shine.png` | 4×4 | 1 | интерфейс |
| `ui/button.aseprite` | `ui/button_<вариант> (6).png` | 16×15 | 1 | интерфейс |
| `ui/card.aseprite` | `ui/card.png` | 8×8 | 1 | интерфейс |
| `ui/card_urgent.aseprite` | `ui/card_urgent.png` | 3×6 | 1 | интерфейс |
| `ui/chamfer_1.aseprite` | `ui/chamfer_1.png` | 4×4 | 1 | интерфейс |
| `ui/chamfer_10.aseprite` | `ui/chamfer_10.png` | 22×22 | 1 | интерфейс |
| `ui/chamfer_2.aseprite` | `ui/chamfer_2.png` | 6×6 | 1 | интерфейс |
| `ui/chamfer_3.aseprite` | `ui/chamfer_3.png` | 8×8 | 1 | интерфейс |
| `ui/chamfer_4.aseprite` | `ui/chamfer_4.png` | 10×10 | 1 | интерфейс |
| `ui/chamfer_5.aseprite` | `ui/chamfer_5.png` | 12×12 | 1 | интерфейс |
| `ui/chamfer_6.aseprite` | `ui/chamfer_6.png` | 14×14 | 1 | интерфейс |
| `ui/chamfer_7.aseprite` | `ui/chamfer_7.png` | 16×16 | 1 | интерфейс |
| `ui/chamfer_8.aseprite` | `ui/chamfer_8.png` | 18×18 | 1 | интерфейс |
| `ui/chamfer_9.aseprite` | `ui/chamfer_9.png` | 20×20 | 1 | интерфейс |
| `ui/effect_tag.aseprite` | `ui/effect_tag.png` | 8×11 | 1 | интерфейс |
| `ui/hint.aseprite` | `ui/hint.png` | 12×12 | 1 | интерфейс |
| `ui/hint_frame.aseprite` | `ui/hint_frame.png` | 12×12 | 1 | интерфейс |
| `ui/hud_panel.aseprite` | `ui/hud_panel_<вариант> (6).png` | 160×336 | 1 | интерфейс |
| `ui/hud_top.aseprite` | `ui/hud_top_<вариант> (6).png` | 640×24 | 1 | верхняя панель и правая панель |
| `ui/icon_arrow.aseprite` | `ui/icon_arrow.png` | 9×9 | 3 | интерфейс |
| `ui/icon_bolt.aseprite` | `ui/icon_bolt.png` | 9×9 | 3 | молния срочного поручения в блокноте (`notepad.gd`) |
| `ui/shark_badge.aseprite` | `ui/shark_badge.png` | 20×15 | 3 | голова акулы в чёрных очках: готова, включена, голоден (`shark_badge.gd`, слайд); генератор `make_ui_shark.lua` |
| `ui/icon_case.aseprite` | `ui/icon_case.png` | 9×9 | 3 | интерфейс |
| `ui/icon_check.aseprite` | `ui/icon_check.png` | 9×9 | 3 | интерфейс |
| `ui/icon_clock.aseprite` | `ui/icon_clock.png` | 9×9 | 3 | интерфейс |
| `ui/icon_coin.aseprite` | `ui/icon_coin.png` | 9×9 | 3 | интерфейс |
| `ui/icon_cross.aseprite` | `ui/icon_cross.png` | 9×9 | 3 | интерфейс |
| `ui/icon_eye.aseprite` | `ui/icon_eye.png` | 9×9 | 3 | интерфейс |
| `ui/icon_fork.aseprite` | `ui/icon_fork.png` | 9×9 | 3 | интерфейс |
| `ui/icon_lock.aseprite` | `ui/icon_lock.png` | 9×9 | 3 | интерфейс |
| `ui/icon_mail.aseprite` | `ui/icon_mail.png` | 9×9 | 3 | интерфейс |
| `ui/icon_moon.aseprite` | `ui/icon_moon.png` | 9×9 | 3 | интерфейс |
| `ui/icon_person.aseprite` | `ui/icon_person.png` | 9×9 | 3 | интерфейс |
| `ui/icon_star.aseprite` | `ui/icon_star.png` | 9×9 | 3 | интерфейс |
| `ui/icon_suit.aseprite` | `ui/icon_suit.png` | 9×9 | 3 | интерфейс |
| `ui/icon_sun.aseprite` | `ui/icon_sun.png` | 9×9 | 3 | интерфейс |
| `ui/icon_sunrise.aseprite` | `ui/icon_sunrise.png` | 9×9 | 3 | интерфейс |
| `ui/icon_trophy.aseprite` | `ui/icon_trophy.png` | 9×9 | 3 | интерфейс |
| `ui/icon_warn.aseprite` | `ui/icon_warn.png` | 9×9 | 3 | интерфейс |
| `ui/key_cap.aseprite` | `ui/key_cap.png` | 13×13 | 1 | клавиша в подсказках |
| `ui/logo_en.aseprite` | `ui/logo_en.png` | 356×94 | 1 | интерфейс |
| `ui/logo_en_glow.aseprite` | `ui/logo_en_glow.png` | 374×112, origin (9,9) | 1 | неоновое свечение за надписью |
| `ui/logo_en_glint.aseprite` | `ui/logo_en_glint.png` | 356×94 | 1 | интерфейс |
| `ui/logo_ru.aseprite` | `ui/logo_ru.png` | 356×94 | 1 | интерфейс |
| `ui/logo_ru_glow.aseprite` | `ui/logo_ru_glow.png` | 374×112, origin (9,9) | 1 | неоновое свечение за надписью |
| `ui/logo_ru_glint.aseprite` | `ui/logo_ru_glint.png` | 356×94 | 1 | интерфейс |
| `ui/marker.aseprite` | `ui/marker_<вариант> (6).png` | 4×7 | 2 | интерфейс |
| `ui/notepad.aseprite` | `ui/notepad_<вариант> (6).png` | 158×190, origin (0,3) | 1 | интерфейс |
| `ui/plate.aseprite` | `ui/plate_<вариант> (6).png` | 16×16 | 1 | интерфейс |
| `ui/plate_edge.aseprite` | `ui/plate_edge.png` | 16×16 | 1 | интерфейс |
| `ui/plate_fill.aseprite` | `ui/plate_fill.png` | 16×16 | 1 | интерфейс |
| `ui/quota_met.aseprite` | `ui/quota_met.png` | 10×13 | 1 | интерфейс |
| `ui/stripes.aseprite` | `ui/stripes_<вариант> (6).png` | 16×10 | 1 | интерфейс |
| `ui/title_back.aseprite` | `ui/title_back.png` | 640×360 | 1 | небо и дальний город меню |
| `ui/title_bar.aseprite` | `ui/title_bar_<вариант> (6).png` | 8×18 | 1 | интерфейс |
| `ui/title_block.aseprite` | `ui/title_block.png` | 270×192, origin (4,2) | 1 | интерфейс |
| `ui/title_dash.aseprite` | `ui/title_dash.png` | 24×1 | 1 | интерфейс |
| `ui/title_lamp.aseprite` | `ui/title_lamp.png` | 4×3 | 1 | интерфейс |
| `ui/title_light.aseprite` | `ui/title_light.png` | 34×2 | 2 | интерфейс |
| `ui/title_pane.aseprite` | `ui/title_pane.png` | 20×18 | 3 | интерфейс |
| `ui/title_road.aseprite` | `ui/title_road.png` | 640×68 | 1 | интерфейс |
| `ui/title_room.aseprite` | `ui/title_room.png` | 242×131, origin (9,5) | 1 | интерфейс |
| `ui/title_room_front.aseprite` | `ui/title_room_front.png` | 242×131, origin (9,5) | 1 | интерфейс |
| `ui/title_star.aseprite` | `ui/title_star.png` | 3×3, origin (1,1) | 2 | интерфейс |
| `ui/menu_sky.aseprite` | `ui/menu_sky.png` | 640×360 | 1 | небо главного меню |
| `ui/menu_clouds.aseprite` | `ui/menu_clouds.png` | 640×150 | 1 | облака, повторяются по горизонтали |
| `ui/menu_far.aseprite` | `ui/menu_far.png` | 640×140 | 1 | дальний город, повторяется по горизонтали |
| `ui/menu_road.aseprite` | `ui/menu_road.png` | 640×102 | 1 | дорога |
| `ui/menu_block_left.aseprite` | `ui/menu_block_left.png` | 156×176 | 1 | здание с окном героя |
| `ui/menu_silhouette.aseprite` | `ui/menu_silhouette.png` | 60×50 | 2 | силуэт героя за машинкой |
| `ui/menu_block_right.aseprite` | `ui/menu_block_right.png` | 160×168 | 1 | здание с вывесками |
| `ui/menu_sign_<glass,star,number,bolt>.aseprite` | `ui/menu_sign_<glass,star,number,bolt>.png` | до 40×32 | 2 | неоновые вывески: тёмная и горящая |
| `ui/menu_desk.aseprite` | `ui/menu_desk.png` | 640×64 | 1 | стол на переднем плане |
| `ui/menu_lamp.aseprite` | `ui/menu_lamp.png` | 84×76 | 1 | настольная лампа |
| `ui/menu_lamp_light.aseprite` | `ui/menu_lamp_light.png` | 170×80 | 1 | свет лампы (прибавляется, эффект `lights`) |
| `ui/menu_mug.aseprite` | `ui/menu_mug.png` | 34×32 | 1 | кружка |
| `ui/menu_papers.aseprite` | `ui/menu_papers.png` | 132×58 | 1 | стопки бумаг |
| `ui/menu_vignette.aseprite` | `ui/menu_vignette.png` | 640×360 | 1 | затемнение по краям |
| `ui/title_window.aseprite` | `ui/title_window.png` | 5×6 | 3 | интерфейс |
| `ui/window.aseprite` | `ui/window_<вариант> (6).png` | 24×24 | 1 | интерфейс |
| `ui/window_frame.aseprite` | `ui/window_frame.png` | 24×24 | 1 | кольцо рамки (tint) и тень окна |
| `ui/window_shadow.aseprite` | `ui/window_shadow.png` | 12×12 | 1 | интерфейс |

### Экраны

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `screens/desk.aseprite` | `screens/desk.png` | 640×360 | 1 | отдельные экраны |
| `screens/desk_light.aseprite` | `screens/desk_light.png` | 380×380, origin (190,190) | 1 | отдельные экраны |
| `screens/ending_chair.aseprite` | `screens/ending_chair.png` | 220×200 | 1 | отдельные экраны |
| `screens/ending_desk.aseprite` | `screens/ending_desk.png` | 424×140 | 1 | отдельные экраны |
| `screens/difficulty_<intern,employee,careerist,shark>.aseprite` (4) | `screens/difficulty_<…>.png` | 64×64 | 1 | значки экрана сложности |
| `screens/ending_room.aseprite` | `screens/ending_room.png` | 640×360 | 1 | кабинет босса в финале, кресло, стол |
| `screens/letter_paper.aseprite` | `screens/letter_paper.png` | 408×232, origin (1,1) | 1 | письмо босса и стол |
| `screens/loading.aseprite` | `screens/loading_<вариант> (6).png` | 640×360 | 1 | отдельные экраны |
| `screens/morning_banner.aseprite` | `screens/morning_banner.png` | 64×24 | 2 | отдельные экраны |
| `screens/morning_city.aseprite` | `screens/morning_city.png` | 640×360 | 1 | отдельные экраны |
| `screens/morning_cloud.aseprite` | `screens/morning_cloud.png` | 112×9, origin (1,4) | 3 | отдельные экраны |
| `screens/morning_sky.aseprite` | `screens/morning_sky.png` | 640×360 | 1 | утро: город, башня офиса, красная плашка |
| `screens/morning_tower.aseprite` | `screens/morning_tower.png` | 144×158 | 1 | отдельные экраны |
| `screens/name_badge.aseprite` | `screens/name_badge.png` | 170×275, origin (1,80) | 1 | отдельные экраны |
| `screens/name_field.aseprite` | `screens/name_field.png` | 12×12 | 1 | отдельные экраны |
| `screens/name_form.aseprite` | `screens/name_form.png` | 346×239, origin (1,8) | 1 | анкета и пропуск |
| `screens/promotion.aseprite` | `screens/promotion_<вариант> (6).png` | 640×360 | 1 | отдельные экраны |
| `screens/promotion_ray.aseprite` | `screens/promotion_ray.png` | 462×76 | 1 | отдельные экраны |
| `screens/promotion_stage.aseprite` | `screens/promotion_stage.png` | 96×20 | 1 | отдельные экраны |
| `screens/wheel_back.aseprite` | `screens/wheel_back.png` | 234×236, origin (115,115) | 1 | отдельные экраны |
| `screens/wheel_gloss.aseprite` | `screens/wheel_gloss.png` | 200×200, origin (100,100) | 1 | отдельные экраны |
| `screens/wheel_glow.aseprite` | `screens/wheel_glow.png` | 246×246, origin (123,123) | 1 | отдельные экраны |
| `screens/wheel_hub.aseprite` | `screens/wheel_hub.png` | 23×23, origin (11,11) | 1 | отдельные экраны |
| `screens/wheel_lamp.aseprite` | `screens/wheel_lamp.png` | 7×7, origin (3,3) | 2 | отдельные экраны |
| `screens/wheel_pointer.aseprite` | `screens/wheel_pointer.png` | 37×29, origin (18,26) | 3 | отдельные экраны |
| `screens/wheel_rim.aseprite` | `screens/wheel_rim.png` | 226×226, origin (113,113) | 1 | колесо судьбы |

### Вечерние места

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `shops/alley_back.aseprite` | `shops/alley_back.png` | 180×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_cat.aseprite` | `shops/alley_cat.png` | 22×22, origin (5,9) | 2 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_ground.aseprite` | `shops/alley_ground.png` | 180×56 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_lamp.aseprite` | `shops/alley_lamp.png` | 22×12, origin (11,1) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_light.aseprite` | `shops/alley_light.png` | 180×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_photo.aseprite` | `shops/alley_photo.png` | 105×114 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/alley_pin.aseprite` | `shops/alley_pin.png` | 14×14, origin (1,1) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/bar_back.aseprite` | `shops/bar_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/bar_counter.aseprite` | `shops/bar_counter.png` | 212×54 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/diner_back.aseprite` | `shops/diner_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/diner_counter.aseprite` | `shops/diner_counter.png` | 212×60 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/dummy_knob.aseprite` | `shops/dummy_knob.png` | 10×8, origin (1,1) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/fitting.aseprite` | `shops/fitting.png` | 168×168 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/home_back.aseprite` | `shops/home_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/home_bed.aseprite` | `shops/home_bed.png` | 112×46 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/home_floor.aseprite` | `shops/home_floor.png` | 212×30 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/home_star.aseprite` | `shops/home_star.png` | 3×3, origin (1,1) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/lens.aseprite` | `shops/lens.png` | 80×72, origin (12,4) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/mirror_back.aseprite` | `shops/mirror_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/mirror_frame.aseprite` | `shops/mirror_frame.png` | 48×48 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/mirror_glare.aseprite` | `shops/mirror_glare.png` | 56×64 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/mirror_lamp.aseprite` | `shops/mirror_lamp.png` | 11×11, origin (5,5) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/mirror_shelf.aseprite` | `shops/mirror_shelf.png` | 212×40 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_back.aseprite` | `shops/pharmacy_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_counter.aseprite` | `shops/pharmacy_counter.png` | 212×46 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_cross.aseprite` | `shops/pharmacy_cross.png` | 24×30 | 2 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_halo.aseprite` | `shops/pharmacy_halo.png` | 60×60, origin (30,30) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_med.aseprite` | `shops/pharmacy_med.png` | 36×52 | 3 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/pharmacy_taken.aseprite` | `shops/pharmacy_taken.png` | 26×24, origin (5,12) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/showcase_glass.aseprite` | `shops/showcase_glass.png` | 208×168 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/showcase_suit.aseprite` | `shops/showcase_suit.png` | 208×168 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `cards/card_<модель>.aseprite` (10) | `cards/card_<модель>.png` | 194×115, origin (0,0) | 1 | визитки в витрине; имя и должность пишет игра |
| `cards/card_<модель>_small.aseprite` (10) | `cards/card_<модель>_small.png` | 46×27, origin (0,0) | 1 | визитки в ряду моделей и в руке |
| `shops/showcase_card.aseprite` | `shops/showcase_card.png` | 208×168 | 1 | сукно витрины визиток |
| `shops/showcase_watch.aseprite` | `shops/showcase_watch.png` | 208×168 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/showroom_back.aseprite` | `shops/showroom_back.png` | 212×292 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/showroom_floor.aseprite` | `shops/showroom_floor.png` | 212×40 | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/spark.aseprite` | `shops/spark.png` | 7×7, origin (3,3) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |
| `shops/steam.aseprite` | `shops/steam.png` | 4×7, origin (1,1) | 1 | окна вечерних мест (`shop_art.gd`, `shop_wardrobe.gd`) |

### Сцена расправы

| Исходник | PNG | Размер кадра | Кадров | Где используется |
|---|---|---|---|---|
| `cutscene/alley.aseprite` | `cutscene/alley.png` | 320×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/alley_glow.aseprite` | `cutscene/alley_glow.png` | 320×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/axe.aseprite` | `cutscene/axe.png` | 180×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/axe_blade.aseprite` | `cutscene/axe_blade.png` | 180×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/axe_hand.aseprite` | `cutscene/axe_hand.png` | 180×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/beard.aseprite` | `cutscene/beard/{b1,b2,b3}.png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/body.aseprite` | `cutscene/body/<тег> (18).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/brows.aseprite` | `cutscene/brows/<тег> (6).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/extra.aseprite` | `cutscene/extra/<тег> (9).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/eyes.aseprite` | `cutscene/eyes/<тег> (10).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/face_splash.aseprite` | `cutscene/face_splash.png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/glasses.aseprite` | `cutscene/glasses/{g1,g2,g3,g4,g5}.png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/hair.aseprite` | `cutscene/hair/<тег> (14).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/hair_back.aseprite` | `cutscene/hair_back/<тег> (7).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/head.aseprite` | `cutscene/head/{female,male}.png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/mouth.aseprite` | `cutscene/mouth/<тег> (7).png` | 128×150 | 1 | сцена расправы (таблица выше) |
| `cutscene/puff.aseprite` | `cutscene/puff.png` | 16×16 | 1 | сцена расправы (таблица выше) |
| `cutscene/shadow_raise.aseprite` | `cutscene/shadow_raise.png` | 150×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/shadow_stand.aseprite` | `cutscene/shadow_stand.png` | 150×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/shadow_strike.aseprite` | `cutscene/shadow_strike.png` | 150×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/shadow_victim.aseprite` | `cutscene/shadow_victim.png` | 150×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/splat.aseprite` | `cutscene/splat/{s0,s1,s2,s3}.png` | 80×80 | 1 | сцена расправы (таблица выше) |
| `cutscene/vignette.aseprite` | `cutscene/vignette.png` | 320×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/wall.aseprite` | `cutscene/wall.png` | 320×180 | 1 | сцена расправы (таблица выше) |
| `cutscene/wall_blur.aseprite` | `cutscene/wall_blur.png` | 320×180 | 1 | сцена расправы (таблица выше) |

### Иконка игры

| Исходник | Результат | Размер | Где используется |
|---|---|---|---|
| `icon/clerk.aseprite` | `assets/icon/clerk.png`, `clerk.ico` | 32×32 → 256×256; в ico 16, 32, 48, 64, 128, 256 | окно и ярлык |
| `icon/clerk_small.aseprite` | входит в `clerk.ico` | 16×16 → 16 и 48 | мелкие значки |

### Что рисует код

| Что | Как |
|---|---|
| Шкалы, полосы срока и прогресса, уровень кофе, высота листа | PNG растягивается по ширине или высоте; деления шкал — линии кода |
| Тексты, деньги, время, надписи вывесок | пиксельный шрифт `assets/fonts/pixel_font.txt`; цифры часов — кадры PNG |
| Секторы колеса судьбы | многоугольники по шансам; обод, блик, лампы, ступица и указатель — PNG |
| Свет, дневной свет из окон, свечение, виньетки, затемнения, вспышки | PointLight2D, градиенты, полигоны и заливки поверх кадра |
| Подсветка целей, ореолы под стрелкой и «!», рамки тревоги на панели | пульсирующие прямоугольники и круги |
| Тонкие линии и ровные подложки окон | разделители диалогов и магазинов, заголовок окна места, витринные панели в цвете места |
| Стрелки часов в окне героя на фоне меню, линия подписи в договоре | линии, которые двигает игра или игрок |
| Сцена расправы: тени под ногами, блики на асфальте, косая полоса между лицами, дождь и капли | простые фигуры и частицы поверх PNG |
| Розовый квадрат 8×8 | метка отсутствующей картинки (`Art.error_texture`) |
