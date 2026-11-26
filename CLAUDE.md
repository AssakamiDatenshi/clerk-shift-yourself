# Клерк — правила проекта

Источник истины по игре: [GAME_DESIGN.md](GAME_DESIGN.md). Журнал: [PROGRESS.md](PROGRESS.md),
решения: [QUESTIONS.md](QUESTIONS.md), замена арта и звука: [ASSETS.md](ASSETS.md).

## Язык
Тексты игры и документы — на русском. Комментарии в коде и сообщения коммитов — на английском
(комментарии в `data/balance.gd` — на русском). Английские тексты игры лежат рядом на потом.

## Движок
Godot 4.7.2 (GDScript, 2D, рендер gl_compatibility). Окно 1280×720, внутреннее разрешение 640×360.

## Как запускать
PowerShell из корня репозитория:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe" --path .

Проверка без окна (код выхода 0 — всё хорошо):

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn

Бот проходит всю игру от меню до финала:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn

Быстрая проверка баланса и прогон дней в самой игре (этаж с нуля, число дней):

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/balance_sim.tscn

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/walkthrough.tscn -- 0 2

С папкой третьим аргументом и без `--headless` бот проходит один день в окне (офис, улица, утро)
и складывает туда снимки.

## Структура
- `scenes/` — сцены (минимальные .tscn: корневой узел + скрипт, интерфейс строится кодом)
- `scripts/` — игрок, сотрудники, помощник, задачи, шкалы, подозрения, экраны
- `data/` — `texts_ru.json` и `texts_en.json` (все тексты), `balance.gd` (все числа),
  `palettes.json` (цвета этажей), `effects.json` (эффекты и качество), должности, сотрудники,
  карты этажей
- `assets/` — спрайты, звуки, шрифты (если файла нет, рисуется заглушка из кода)
- `autoload/` — синглтоны: состояние забега, сохранения, статистика, звук, тексты, арт, эффекты
- `tests/` — автоматические проверки и снимки экрана

## Соглашения по коду
- GDScript, отступы табами, статические типы там, где это не мешает.
- Имена файлов и переменных — snake_case.
- Ни одной строки игрового текста в .gd: только `Texts.t("ключ")`. Новый ключ добавляется в оба
  языковых файла.
- Ни одного числа баланса вне `data/balance.gd`.
- Автозагрузки и `preload` вместо `class_name`, чтобы проект запускался на чистом клоне.
- Спрайты: PNG из Aseprite, сетка 32×32, фильтр Nearest. Заглушки: люди — `scripts/char_painter.gd`,
  тайлы — `scripts/tile_art.gd`.
- Любой эффект спрашивает `Effects.on("имя")` и выключается в `data/effects.json`.
- Читов в игре нет; для проверки есть боты в `tests/`.
- Git: только ветка main, без перезаписи истории. Коммит после каждого этапа.
- Сюжет и диалоги сверх описанного не придумывать. Насилие — только в финале, без деталей.
