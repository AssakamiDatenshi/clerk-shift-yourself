# Credits and licenses

## Clerk (Shift Yourself)
Made for GitHub Game Off 2026 (theme: SHIFT) by AssakamiDatenshi, with the help of Claude Code
(AI). See "Use of AI" in [README.md](README.md).

Everything in this repository was made for this game:
- **Sprites, tiles, interface, cutscenes:** drawn by the Aseprite Lua scripts in `tools/aseprite/`
  into `art_src/`, exported to `assets/sprites/`.
- **Pixel font:** `assets/fonts/pixel_font.txt`, every glyph described in the file itself.
- **Sound effects:** synthesized at start by `scripts/synth.gd` (the browser build carries the
  same sounds rendered ahead of time in `assets/sounds_web/`).
- **Music:** `assets/audio/music/menu_theme.wav`, `work_theme.wav`, `shark_theme.wav`, made by
  `tools/make_music.py`, `tools/make_work_music.py`, `tools/make_shark_music.py`.
- **Texts:** `data/texts_en.json`, `data/texts_ru.json`, `data/text_parts/`.

No third-party art, sound, music or fonts are used. Names of cars, watches and shops are made up;
no real brands appear in the game.

## Godot Engine
The game runs on Godot Engine 4.7.2, available under the MIT license:

```
Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software
and associated documentation files (the "Software"), to deal in the Software without
restriction, including without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or
substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```

The engine includes third-party libraries (FreeType, ENet, mbedTLS and others) under their own
licenses; the full list is at https://godotengine.org/license.

## Tools
Godot 4.7.2, Aseprite (sprite scripts), Python 3 (music and trailer scripts), ffmpeg (trailer),
Claude Code (AI coding assistant).
