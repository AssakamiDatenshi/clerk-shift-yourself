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

```
CLERK (SHIFT YOURSELF)
A pixel-art office career in the cold neon of the 1980s. You start as an intern in a grey basement archive. You want the red leather chair on the roof.

THE SHIFT
Hold Shift and you become the Shark: black shades, slicked-back hair, and the whole office sinks into slow motion around you. Colleagues, thieves, the clock and every deadline crawl, while you move just a little faster and earn 30% more reputation. But every second in the mask raises suspicion, and the Shark gets hungry fast. Starving? No Shark until you eat.
Let go, and you are the quiet clerk again.
Shift is the whole game: from nerd to businessman, from day shift to the night street, from the clerk you are to the Shark you are becoming.

HOW TO PLAY
- Take tasks from colleagues marked "!" and finish them before the deadline: sort papers, copy, file, type reports, answer phones, sign contracts, run meetings.
- Meet the daily quota. Miss it and you get a warning; the third one means a demotion.
- Reputation earns promotions, but only with the right suit, watch and business cards. Buy them on the evening street.
- Eat on time, get a haircut, catch the work thieves (a blinking red "!").
- From the manager's floor on, hire an assistant and hand him your work (Q).
- At night the street offers a bar, shops, a diner, a pharmacy... and the alley.
- Five floors, four difficulties, a new office layout every run. Saves every morning. Getting fired sends you back to the basement.

CONTROLS
WASD / arrows - move
E / Space / Enter - act, talk, take
Left Shift (hold) or K - the Shark
Q - hand work to your assistant
Esc - pause, end the working day
M - mute
"How to play" in the main menu and in the pause menu explains every mechanic with a small live picture.

FIRST TEN MINUTES
The first floor teaches the basics. Try the Shark as soon as you have a task with a short deadline. Eat dinner on the evening street, or tomorrow you start hungry.

GOOD TO KNOW
- Play in the browser right on this page, or download the Windows build (64-bit): unzip and run Clerk.exe. Windows SmartScreen may warn about an unknown publisher: More info -> Run anyway.
- In the browser, click the game once to turn the sound on.
- The Shark listens to the LEFT Shift only: holding the right Shift for 8 seconds opens Windows Filter Keys. If tapping Shift five times opens Sticky Keys, use K instead.
- English and Russian. The browser version starts in English, the Windows build follows your system language; switch it in Settings in the main menu.
- Settings: screen shake and bright effects can be switched off; graphics quality; blood in the alley scene.

CONTENT NOTE
Stylised violence: a short cinematic scene with an axe, shown as shadows on a wall (blood can be turned off in Settings), and the ending. No gore.

MADE WITH
Godot 4.7 (GDScript). Every sprite is drawn by Aseprite scripts in the repository, every sound and both music themes are synthesized by code, the pixel font is described pixel by pixel in a text file. No third-party assets.
Built with the help of AI (Claude Code) - see the AI disclosure.

SOURCE
https://github.com/AssakamiDatenshi/clerk-shift-yourself

Made for GitHub Game Off 2026 - theme: SHIFT.
```

## 3. Раскрытие ИИ (если itch спросит подробнее)
```
The game was made with Claude Code (AI). AI wrote the code, the scripts that draw every sprite in Aseprite, the sound and music synthesis, and the texts; the author directed the design, playtested and chose what stays.
```

## 4. Проверить страницу
- Открыть черновик по ссылке, скачать архив, запустить `Clerk.exe`.
- Проверить, что обложка и 8 скриншотов на месте, описание читается.
- Перевести страницу в **Public**.

## 5. Подать в джем
https://itch.io/jam/game-off-2026 → **Submit your project** → выбрать `Clerk (Shift Yourself)`.
Если форма спросит репозиторий — https://github.com/AssakamiDatenshi/clerk-shift-yourself
После подачи страница появится в списке работ джема; её можно обновлять до конца приёма.

## 6. Версия для браузера (добавить к уже поданной странице)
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
