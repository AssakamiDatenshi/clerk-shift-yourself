# Страница на itch.io и подача в Game Off 2026

Всё, что вставляется на страницу, — по-английски (судьи джема в основном англоязычные). Файлы:
- архив игры — `build/Clerk.zip` (Windows x64, внутри один `Clerk.exe`);
- обложка 630×500 — `build/itch/cover_630x500.png`;
- скриншоты 1280×720 — `build/itch/01_menu.png` … `08_alley_axe.png`;
- исходники — https://github.com/AssakamiDatenshi/clerk-shift-yourself

Срок: GitHub — до 1 декабря 13:37 PST, подача на itch.io — до 2 декабря 00:37 по Москве.

## 1. Создать страницу
itch.io → аватар → **Upload new project**.

| Поле | Что вписать |
|---|---|
| Title | `Clerk (Shift Yourself)` |
| Project URL | `clerk-shift-yourself` |
| Short description or tagline | `Hold Shift and the office slows down. Climb from the basement archive to the boss's red chair — and don't get caught.` |
| Classification | Games |
| Kind of project | HTML (игра в браузере; архив для Windows скачивается) |
| Release status | Released |
| Pricing | No payments (или «$0 or donate») |
| Uploads | `build/Clerk.zip` → **Windows**; `build/Clerk_web.zip` → **played in the browser** (раздел 6) |
| Description | текст из раздела 2 |
| Genre | Simulation |
| Tags | `pixel-art`, `retro`, `80s`, `synthwave`, `office`, `roguelite`, `singleplayer`, `time-manipulation` |
| AI generation disclosure | Yes: code, graphics, sound, text (см. раздел 3) |
| Custom noun | — |
| Community | Comments |
| Visibility | **Draft** для проверки, потом **Public** |
| Cover image | `build/itch/cover_630x500.png` |
| Screenshots | `build/itch/01…08` (по порядку) |
| Gameplay video or trailer | ссылка на YouTube с `build/trailer/clerk_trailer_v3.mp4` |

## 2. Описание (вставить в Description)
Тексты страницы на английском — в [ITCH_TEXTS.md](ITCH_TEXTS.md): короткое описание, описание
(блок целиком вставить в Description), раскрытие ИИ, теги.

## 3. Проверить страницу
- Открыть черновик по ссылке, скачать архив, запустить `Clerk.exe`.
- Проверить, что обложка и 8 скриншотов на месте, описание читается.
- Перевести страницу в **Public**.

## 4. Подать в джем
https://itch.io/jam/game-off-2026 → **Submit your project** → выбрать `Clerk (Shift Yourself)`.
Если форма спросит репозиторий — https://github.com/AssakamiDatenshi/clerk-shift-yourself
После подачи страница появится в списке работ джема; её можно обновлять до конца приёма.

## 5. Версия для браузера (добавить к уже поданной странице)
Архив — `build/Clerk_web.zip` (в корне `index.html`, 13,6 МБ). Подача в джем при этом не меняется.
1. **Edit game** → **Kind of project**: `HTML — You have a ZIP or HTML file that will be played in the browser`.
2. **Uploads** → **Upload files** → `build\Clerk_web.zip` → у файла отметить
   **This file will be played in the browser**. Архив для Windows оставить как есть (галочка Windows).
3. Ниже появится **Embed options**: `Viewport dimensions` — **1280 × 720**; отметить
   **Mobile friendly** — нет; **Automatically start on page load** — нет;
   **Fullscreen button** — да; **Enable scrollbars** — нет. `SharedArrayBuffer support` — не нужен.
4. Описание — текст из раздела 2 (в нём уже строки про браузер и звук после первого щелчка).
5. **Save** и открыть страницу: игра должна запуститься по кнопке **Run game**; звук включается после
   первого щелчка или нажатия клавиши (так устроены браузеры).
