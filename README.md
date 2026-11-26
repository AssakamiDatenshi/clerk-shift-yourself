# Клерк

Пиксельная игра про офис 80-х: из стажёра в архиве до босса на крыше. Godot 4.7.2, GDScript.
Описание игры — [GAME_DESIGN.md](GAME_DESIGN.md).

## Как открыть проект
1. Запусти Godot 4.7.2 (на этом компьютере —
   `C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe`).
2. В менеджере проектов нажми **Import**, выбери файл `project.godot` из этой папки, потом
   **Import & Edit**.

## Как запустить
В редакторе — клавиша **F5**. Без редактора, из PowerShell в папке проекта:

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64.exe" --path .
```

Собранная игра, если она уже собрана (см. ниже), — `build\Clerk.exe`.

## Управление
| Клавиша | Действие |
|---|---|
| WASD или стрелки | ходить, выбирать пункты меню |
| E или пробел | действие |
| Esc | пауза (там же «закончить рабочий день») |
| M | выключить и включить звук |

Кратко об игре: бери поручения у коллег со знаком «!», сдавай их в срок и выполняй дневную норму.
Репутация даёт повышения, три выговора — увольнение.

## Настройки
Меню **Settings** (в главном меню, в паузе офиса и на улице):

- **Graphics: high / low** — качество графики. На слабом компьютере выбирай `low`.
- Звук, громкость, полный экран.
- **Language** (только в главном меню) — English (по умолчанию) или русский.

Выбор запоминается в `%APPDATA%\Godot\app_userdata\Clerk\settings.json`. Значения по умолчанию —
в `data/settings.json`. Что именно выключает каждое качество, и отдельные эффекты —
`data/effects.json`.

## Отладочная панель
Скрытая панель для проверки: пропустить день, добавить репутацию, деньги или подозрения, перейти
на любой этаж. По умолчанию выключена.

1. Запусти игру один раз и поменяй любую настройку (например, громкость), чтобы файл настроек
   появился. Потом открой его:

```powershell
notepad "$env:APPDATA\Godot\app_userdata\Clerk\settings.json"
```

2. Добавь строку `"debug_panel": true,` сразу после первой скобки `{` и сохрани. Перезапуск не нужен.
3. В офисе, на улице или утром нажми **F12** или клавишу **`** (под Esc). Esc закрывает панель.

Чтобы выключить, поставь `false` или удали строку. Забеги с панелью тоже попадают в статистику.

## Сборка для Windows
В проекте есть настройка экспорта **Windows Desktop**. Нужны шаблоны экспорта Godot 4.7.2
(в редакторе: **Editor → Manage Export Templates → Download and Install**). Из PowerShell в папке
проекта:

```powershell
New-Item -ItemType Directory -Force build | Out-Null; & "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" build/Clerk.exe
```

Получится один файл `build\Clerk.exe`. Папка `build` в git не попадает.

## Проверки
Все команды — из PowerShell в папке проекта; в конце вывода должно быть `OK`.

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/playthrough.tscn
```

```powershell
& "C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/debug_run.tscn
```

Первая проверяет части игры, вторая проходит всю игру от меню до финала, третья — путь через
отладочную панель до финала и увольнение через рулетку. Баланс измеряют `tests/balance_sim.tscn`
и `tests/walkthrough.tscn` (подробности — в [CLAUDE.md](CLAUDE.md)).

## Документы
- [PROGRESS.md](PROGRESS.md) — что сделано и что проверить.
- [QUESTIONS.md](QUESTIONS.md) — спорные решения.
- [ASSETS.md](ASSETS.md) — имена файлов для замены графики и звука.
