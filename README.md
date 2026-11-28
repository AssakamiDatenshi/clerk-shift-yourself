# Клерк

Пиксельная игра про офис 80-х: из стажёра в архиве до босса на крыше. Godot 4.7.2, GDScript.
Описание игры — [GAME_DESIGN.md](GAME_DESIGN.md).

## Как открыть проект
1. Запусти Godot 4.7.2 (на этом компьютере —
   `C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe`).
2. В менеджере проектов нажми **Import**, выбери файл `project.godot` из этой папки, потом
   **Import & Edit**.

## Как запустить
Дважды щёлкни значок **Клерк** на рабочем столе: он открывает собранную игру
`build\Clerk.exe`.

В редакторе — клавиша **F5**. Без редактора, из PowerShell в папке проекта:

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe" --path .
```

Собранная игра, если она уже собрана (см. ниже), — `build\Clerk.exe`.

## Управление
| Клавиша | Действие |
|---|---|
| WASD или стрелки | ходить, выбирать пункты меню, листать витрину |
| E, пробел или Enter | действие, пропуск перехода после работы |
| Q | поручения помощнику (с этажа менеджера, когда он нанят) |
| Esc | пауза в офисе (там же «закончить рабочий день»), закрыть окно на улице |
| M | выключить и включить звук |

Кратко об игре: выбери сложность, бери поручения у коллег со знаком «!», сдавай их в срок и
выполняй дневную норму. Репутация даёт повышения, но без нужных костюма, часов и визиток она
упирается в замок. Ешь вовремя (обед, перекус у кулера, ужин), стригись раз в несколько дней,
следи за ворами. С третьего этажа найми помощника и отдавай ему дела клавишей Q. Три выговора —
понижение, а изредка увольнение.

## Как поправить картинку
Вся графика нарисована в Aseprite. У каждой картинки есть исходник `art_src\<папка>\<имя>.aseprite`,
а игра берёт PNG из `assets\sprites\` (значок — из `assets\icon\`). PNG и лежащие рядом `*.json`
руками не правь: их перезаписывает экспорт.

1. Найди исходник по таблице в [ASSETS.md](ASSETS.md) («Инвентаризация арта»). У каждого PNG в
   соседнем `.json` поле `src` тоже называет его исходник.
2. Открой файл двойным щелчком или из Aseprite: **File → Open**.
3. Поправь. Слои: `shadow`, `color`, `shade`, `outline`, `light`. Группы `@1` … `@5` — этажи
   (в интерфейсе ещё `@menu`), теги — анимации и варианты, slices (`origin`, `foot`, `patch` и
   другие) говорят игре, куда ставить картинку. Не меняй размер кадра, имена тегов и slices.
   Слой с именем на `_` и скрытый слой в PNG не попадают.
4. Сохрани (**Ctrl+S**) и экспортируй из PowerShell в папке проекта:

```powershell
powershell -ExecutionPolicy Bypass -File tools\export_all.ps1
```

Один файл или папку — быстрее: `... -File tools\export_all.ps1 -Only tiles/plant`. Если скрипт не
находит Aseprite, укажи путь: `-Aseprite "D:\steam\steamapps\common\Aseprite\Aseprite.exe"`.
В конце должно быть `EXPORT OK`.

5. Запусти игру из исходников: свежий PNG виден сразу. Новым файлам нужен импорт
   (`... Godot_v4.7.2-stable_win64_console.exe --headless --path . --import`), а `Clerk.exe` надо
   собрать заново.

Исходники впервые нарисованы скриптами `tools\aseprite\make_*.lua`
(`tools\aseprite\generate.ps1 -Name <имя>`). Готовый `.aseprite` они **никогда не
перезаписывают без `-Force`**, поэтому твои правки в безопасности; с `-Force` правки в выбранных
файлах пропадут. Если нужной картинки нет, игра пишет ошибку `ART MISSING <путь>` и показывает
розовый квадрат. Подробно — [docs/ART_PIPELINE.md](docs/ART_PIPELINE.md).

## Настройки
Меню **Настройки** (в главном меню, в паузе офиса и на улице):

- **Графика: высокое / среднее** — качество. На слабом компьютере выбирай «среднее».
- Звук, громкость, полный экран.
- **Отладочная панель** — вкл/выкл.
- **Язык** (только в главном меню) — русский (по умолчанию) или английский.

Выбор запоминается в `%APPDATA%\Godot\app_userdata\Clerk\settings.json`. Значения по умолчанию —
в `data/settings.json`. Что выключает каждое качество, и отдельные эффекты — `data/effects.json`.
Сколько прохожих и машин на улице при каждом качестве — `data/street.json`.

## Музыка
Музыка меню — `assets\audio\music\menu_theme.wav` (заглушку делает `python tools\make_music.py`).
Положи свой трек с тем же именем, чтобы заменить её.

## Отладочная панель
Для проверки: пропустить день, добавить репутацию, деньги или подозрения, перейти на любой этаж,
задать seed этажей забега (по нему можно воспроизвести планировку).
По умолчанию выключена. Включи её в настройках, затем в офисе, на улице или утром нажми **F12**
или клавишу **`** (под Esc). Esc закрывает панель.

Панель меняет текущее сохранение, а такие забеги тоже попадают в статистику.

## Сборка для Windows
В проекте есть настройка экспорта **Windows Desktop**. Нужны шаблоны экспорта Godot 4.7.2
(в редакторе: **Editor → Manage Export Templates → Download and Install**). Из PowerShell в папке
проекта (запущенную `Clerk.exe` сначала закрой):

```powershell
New-Item -ItemType Directory -Force build | Out-Null; & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" build/Clerk.exe
```

Получится один файл `build\Clerk.exe`. Папка `build` в git не попадает.

## Трейлер
Ролик к выходу игры записывается из самой игры: `tools/trailer/director.gd` ставит сцены, бот
играет их настоящими клавишами, Movie Maker пишет кадры и звук, а `make_trailer.py` монтирует их
под выбранную музыку из `music.py`. Нужны Python с пакетами `numpy`, `scipy`, `pillow`, `imageio-ffmpeg`.
Из папки проекта:

```powershell
python tools/trailer/make_trailer.py record
```

```powershell
python tools/trailer/music.py
```

Послушай варианты музыки в `build\trailer\music` и укажи выбранный при монтаже:

```powershell
python tools/trailer/make_trailer.py edit --music 4_cinematic
```

Результат — `build\trailer\clerk_trailer_ru.mp4` (1920×1080, 60 кадров в секунду). Английская
версия — те же команды с `--lang en`. Запись идёт около 25 минут и открывает окно игры: **не
сворачивай его**, иначе кадры застынут (скрипт это замечает и переснимает дубль).

- Надписи и слово на последнем экране («скоро») — `tools/trailer/texts.json`.
- Порядок и длина кадров — функция `cut_list` в `make_trailer.py`; черновик монтажа без
  кодирования — команда `preview`, кадры одного дубля — `sheet <дубль>`.
- Переснять часть дублей: `record alley:1 shops:3`.

Второй трейлер (31 с, на английском, по раскадровке) собирает `make_trailer_v2.py` командами
`record`, `edit` и `check`; результат — `build\trailer\clerk_trailer_v2.mp4`.

## Проверки
Все проверки без окна одной командой, из PowerShell в папке проекта:

```powershell
powershell -ExecutionPolicy Bypass -File tools\check_all.ps1
```

В конце — таблица «имя — время — результат» и строка `CHECK ALL: OK`. Проверка считается
упавшей, если она не дошла до своего `OK`, вышла с ошибкой или в выводе есть `SCRIPT ERROR` или
неожиданный `ART MISSING`; полный вывод каждой — в `build\check_logs`. Полный прогон идёт около
25 минут, половину занимает `check_floorgen`. Снимки интерфейса (`check_ui`) требуют окна и
пропускаются. Одну проверку или несколько:
`... -File tools\check_all.ps1 -Only check_work,check_lunch`. Другой путь к Godot — ключ `-Godot`
или переменная `GODOT`.

Отдельные проверки так же; в конце вывода должно быть `OK`, а в выводе не должно быть
`SCRIPT ERROR`.

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn --quit-after 100000
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn --fixed-fps 30 --quit-after 2000000
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/debug_run.tscn --fixed-fps 60 --quit-after 200000
```

Первая проверяет части игры, вторая проходит игру от меню до финала, третья — путь через
отладочную панель и увольнение. Остальные проверки по частям игры — `tests/check_*.tscn`, баланс —
`tests/balance_sim.tscn` и `tests/walkthrough.tscn` (подробности — в [CLAUDE.md](CLAUDE.md)).

## Документы
- [PROGRESS.md](PROGRESS.md) — что сделано и что проверить.
- [docs/PLAN.md](docs/PLAN.md) — план улучшения по этапам и раздел «Передача».
- [docs/PLAYTEST.md](docs/PLAYTEST.md) — чек-лист игры руками и замечания.
- [QUESTIONS.md](QUESTIONS.md) — спорные решения.
- [ASSETS.md](ASSETS.md) — список арта с размерами и имена звуков для замены.
