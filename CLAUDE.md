# Клерк (Shift Yourself) — правила проекта

Источник истины по игре: [GAME_DESIGN.md](GAME_DESIGN.md). Как открыть и запустить:
[README_RU.md](README_RU.md). Журнал: [PROGRESS.md](PROGRESS.md), решения:
[QUESTIONS.md](QUESTIONS.md), замена арта и звука: [ASSETS.md](ASSETS.md).

## Карта кода
Перед поиском по проекту открой [docs/CODEMAP.md](docs/CODEMAP.md): там видно, где что менять.
После добавления или переноса кода обнови карту: `python tools/codemap.py`.

## Язык
Игра при первом запуске на английском (и в Windows, и в браузере), русский включается в настройках главного меню. Основные
файлы — `data/texts_ru.json` и `data/texts_en.json`, тексты областей — `data/text_parts/`. Документы — на русском. Комментарии в коде и сообщения
коммитов — на английском (комментарии в `data/balance.gd` — на русском).

## Движок
Godot 4.7.2 (GDScript, 2D, рендер gl_compatibility). Окно 1280×720, внутреннее разрешение 640×360.

## Как запускать
PowerShell из корня репозитория:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe" --path .

Проверка без окна (код выхода 0 — всё хорошо):

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn

Бот проходит всю игру от меню до финала:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn

Бот с отладочной панелью: финал и увольнение через рулетку:

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/debug_run.tscn

Быстрая проверка баланса и прогон дней в самой игре (этаж с нуля, число дней):

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/balance_sim.tscn

    & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/walkthrough.tscn -- 0 2

С папкой третьим аргументом и без `--headless` бот проходит один день на этом этаже в окне (офис,
улица, утро) и складывает туда снимки. Скорость в окне: `res://tests/fps_probe.tscn` (см. заголовок).

## Структура
- `scenes/` — сцены (минимальные .tscn: корневой узел + скрипт, интерфейс строится кодом)
- `scripts/` — игрок, сотрудники, помощник, задачи, шкалы, подозрения, экраны, отладочная панель
- `data/` — `texts_en.json` и `texts_ru.json` (все тексты), `balance.gd` (все числа),
  `settings.json` (настройки по умолчанию), `palettes.json` (цвета этажей), `effects.json`
  (эффекты и качество), должности, сотрудники, карты этажей и их декор
- `art_src/` — исходники арта `.aseprite`; `tools/aseprite/` — скрипты, `tools/export_all.ps1` —
  экспорт
- `assets/` — PNG из экспорта, звуки (если файла нет, синтезируется заглушка), музыка меню
  (`assets/audio/music`, заглушку делает `tools/make_music.py`), шрифты
- `autoload/` — синглтоны: настройки, тексты, эффекты, статистика, состояние забега, сохранения,
  звук, арт
- `tests/` — автоматические проверки и боты

## Соглашения по коду
- GDScript, отступы табами, статические типы там, где это не мешает.
- Имена файлов и переменных — snake_case.
- Ни одной строки игрового текста в .gd: только `Texts.t("ключ")`. Новый ключ добавляется в оба
  языковых файла.
- Ни одного числа баланса вне `data/balance.gd`. Числа там — для «Практиканта»; цены, норму и
  прочее другие сложности получают через `scripts/difficulty.gd` — читай их оттуда.
- Настройки игрока — только через `Config.get_value` / `Config.set_value`.
- Автозагрузки и `preload` вместо `class_name`, чтобы проект запускался на чистом клоне.
- Арт: только из `art_src/` через `tools/export_all.ps1`; PNG и их `.json` в `assets/` руками не
  править. Генераторы `make_*.lua` без `-Force` существующие исходники не перезаписывают, а `-Force`
  стирает ручные правки. Сетка 32×32, фильтр Nearest, целый масштаб, размеры — по ASSETS.md.
- Картинки кодом не рисуются (кодом — только динамика: полосы, секторы колеса, свет, затемнения).
  Брать через `Art.sprite` / `Art.blit` / `Art.patch` / `Art.need`: пропажа PNG даёт `push_error`
  и розовую метку; необязательные части — `Art.find`. Порядок — docs/ART_PIPELINE.md.
- Звук: заглушки синтезирует `scripts/synth.gd`.
- Любой эффект спрашивает `Effects.on("имя")` и выключается в `data/effects.json`.
- Читов в обычной игре нет: отладочная панель включается только настройкой `debug_panel`.
- Тесты и боты пишут в свои файлы `user://`, не трогая сохранение, статистику и настройки игрока.
- Git: только ветка main, без перезаписи истории. Коммит после каждого этапа.
- Сюжет и диалоги сверх описанного не придумывать. Насилие — только в сцене расправы и в финале,
  без ран и подробностей.
