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
| Esc | пауза в офисе (там же «закончить рабочий день»), закрыть окно на улице |
| M | выключить и включить звук |

Кратко об игре: бери поручения у коллег со знаком «!», сдавай их в срок и выполняй дневную норму.
Репутация даёт повышения, но без нужных костюма и часов она упирается в замок. Не пропускай обед,
следи за ворами, три выговора — увольнение.

## Настройки
Меню **Настройки** (в главном меню, в паузе офиса и на улице):

- **Графика: высокое / среднее** — качество. На слабом компьютере выбирай «среднее».
- Звук, громкость, полный экран.
- **Отладочная панель** — вкл/выкл.
- **Язык** (только в главном меню) — русский (по умолчанию) или английский.

Выбор запоминается в `%APPDATA%\Godot\app_userdata\Clerk\settings.json`. Значения по умолчанию —
в `data/settings.json`. Что выключает каждое качество, и отдельные эффекты — `data/effects.json`.
Сколько прохожих и машин на улице при каждом качестве — `data/street.json`.

## Отладочная панель
Для проверки: пропустить день, добавить репутацию, деньги или подозрения, перейти на любой этаж.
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

## Проверки
Из PowerShell в папке проекта; в конце вывода должно быть `OK`, а в выводе не должно быть
`SCRIPT ERROR`.

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn --quit-after 100000
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn --quit-after 1000000
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/debug_run.tscn --quit-after 20000000
```

Первая проверяет части игры, вторая проходит игру от меню до финала, третья — путь через
отладочную панель и увольнение. Остальные проверки по частям игры — `tests/check_*.tscn`, баланс —
`tests/balance_sim.tscn` и `tests/walkthrough.tscn` (подробности — в [CLAUDE.md](CLAUDE.md)).

## Документы
- [PROGRESS.md](PROGRESS.md) — что сделано и что проверить.
- [QUESTIONS.md](QUESTIONS.md) — спорные решения.
- [ASSETS.md](ASSETS.md) — имена файлов для замены графики и звука.
