"""Writes docs/CODEMAP.md: where to change what, and one line per script with its functions.
Run from the repository root after adding or moving code:  python tools/codemap.py
"""
import io
import os
import re

HEAD = '''# Карта кода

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
'''

FOLDERS = ['autoload', 'scripts', 'scripts/activities', 'tests']


def describe(path):
    lines = io.open(path, encoding='utf-8').read().split('\n')
    doc = []
    for line in lines[:12]:
        if line.startswith('##'):
            doc.append(line.lstrip('# ').strip())
        elif doc:
            break
    names = []
    for line in lines:
        match = re.match(r'(?:static )?func ([a-z]\w*)\(', line)
        if match:
            names.append(match.group(1))
    return ' '.join(doc), names, len(lines)


def main():
    out = [HEAD]
    for folder in FOLDERS:
        out.append('\n### %s/\n' % folder)
        for name in sorted(os.listdir(folder)):
            if not name.endswith('.gd'):
                continue
            doc, names, length = describe(folder + '/' + name)
            shown = ', '.join(names[:14]) + (', …' if len(names) > 14 else '')
            line = '- **%s** (%d) — %s' % (name, length, doc[:170] if doc else '')
            if shown and folder != 'tests':
                line += '\n  `%s`' % shown
            out.append(line + '\n')
    os.makedirs('docs', exist_ok=True)
    io.open('docs/CODEMAP.md', 'w', encoding='utf-8', newline='\n').write(''.join(out))
    print('docs/CODEMAP.md written')


if __name__ == '__main__':
    main()
