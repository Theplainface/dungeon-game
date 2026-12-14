# D04 in-engine pixel benchmark (Moonlit Pixel)

Prepared 2026-12-14 on branch `d04/engine-benchmark`. This is the next step after the style decision (D-055, see [D04-STYLE-GATE.md](D04-STYLE-GATE.md)). It's a standalone test scene, not game content. It doesn't change the main scene, the menu, combat or state code, or any project settings.

## What it is

- **Scene:** `res://scenes/d04/d04_pixel_benchmark.tscn`. Open it in Godot and press **F6** (Run Current Scene).
- **Combat view:** a crypt room, the Gravewarden with a 4-frame idle, a crystal beetle with a 4-frame idle, the BULWARK card frame and a health bar. Faint particles add moon-shaft dust, crystal sparks and lantern embers.
- **Menu view** (press **Tab**): the a2 menu as the backdrop. Over it are two particle layers per colour (far: small, slow, dim; near: brighter crosses) in green `#4CE08A`, purple `#A24DFF` and orange `#F08A3A`, all additive, plus a purple plume at the crypt door.
- **Pixel grid:** everything draws into a 640×360 SubViewport with nearest filtering and pixel snapping. It's shown at the largest whole-number scale that fits: ×2 at 720p, ×3 at 1080p, ×4 at 1440p, ×6 at 4K, with black bars otherwise.
  - The project's own `canvas_items` stretch would rescale by a non-whole factor, so while this scene is open it switches the window's content scaling off. It restores the old setting when the scene exits. `project.godot` is untouched.
- **Readout (top-right):** current FPS; average FPS, 1% low and worst frame time since the last reset; window size, scale, vsync and view.
  - Keys: **Tab** view, **1–4** resolution preset (1280×720, 1920×1080, 2560×1440, 3840×2160), **F11** fullscreen, **V** vsync, **Backspace** reset stats, **P** print a result line, **Esc** quit.
  - **Warm-up:** the first 2 seconds after start, and after any view, size, vsync or fullscreen change or reset, aren't counted. That keeps the startup/shader-compile hitch out of "worst".
  - **1% low** is the average FPS of the slowest 1% of frames. It shows stutter better than the average does.
  - **P** prints one line to Godot's Output panel and copies it to the clipboard, for example: `D04 bench | view combat | 1920x1080 fullscreen | scale x3 | vsync off | avg 1480 fps | 1% low 900 fps | worst 3.10 ms | 20 s, 29600 frames`.
  - Vsync is switched off while the scene runs, so the FPS isn't capped at your monitor's refresh rate. It's restored on exit.
- **Embedded in the editor:** since Godot 4.4, F6 runs the game inside the editor's **Game** tab by default. An embedded game can only be windowed, so F11 and the 1–4 keys can't work there. The scene detects this (`Engine.is_embedded_in_editor()`) and shows how to turn embedding off instead of trying (no error spam).

![Combat view, 1920×1080 (×3)](media/d04/engine-combat-1080p.jpg)
![Menu view, 1920×1080 (×3)](media/d04/engine-menu-1080p.jpg)

These screenshots were rendered by the scene itself (software OpenGL in a cloud sandbox). The FPS numbers in them are from a CPU renderer and mean nothing for performance.

## Manual check for Josh (Q13, about 10 minutes)

Headless CI can't measure GPU frame rate, so this needs your rig.

First result (PR #7, 2026-12-14): it runs. **1510 FPS average** at 1152×648 ×1 (embedded in the Game tab), D3D12 Forward+, RTX 4070. The 141 ms worst was the one-off startup/shader-compile hitch, which the warm-up now excludes. F11 failed with "Embedded window only supports Windowed mode", which this update fixes.

1. Get this branch (PowerShell):
   ```
   cd E:\Documents\GodotProjects\dungeon-game
   git status
   git fetch origin
   git switch d04/benchmark-fixes
   git pull
   ```
   `git status` should say "nothing to commit" first. If it doesn't, tell me before switching. Then in Godot: **Project → Reload Current Project**.
2. **Turn off game embedding** (one-time; it's remembered per project): click the **Game** tab at the top of the editor, open the **⋮** menu at the top-right of the Game bar, and untick **Embed Game on Next Play**. The game then opens in its own window, like an exported game.
   - If you forget, the readout says "Embedded in editor: F11 and resolution keys unavailable" with the same steps.
   - Optional: **Editor → Editor Settings → Run → Window Placement** controls the separate window. **Screen** picks the monitor, and **Rect** sets the start mode. Leave Rect on the default; "Force Fullscreen" also works but disables embedding for everything.
3. Open `scenes/d04/d04_pixel_benchmark.tscn` and press **F6**.
4. For each size, press the key, wait about 15 seconds, then press **P**:
   - **1** = 1280×720 (scale x2), **2** = 1920×1080 (x3), **3** = 2560×1440 (x4), **4** = 3840×2160 (x6).
   - A size that fits your screen opens as a centred window. A size equal to your monitor's resolution switches to fullscreen. A larger one shows "does not fit this monitor"; skip it.
   - Also press **F11** once at your monitor's own resolution for a fullscreen run, then **P**.
   - Press **Tab** and repeat the sizes for the menu view (the particles are the main extra cost).
   - **Backspace** restarts the measurement any time (for example, after alt-tabbing).
5. Copy the `D04 bench | ...` lines from the **Output** panel at the bottom of the editor and send them over. The target is **avg ≥ 100 FPS** (D00 Q13). Also mention anything blurry, i.e. pixels that aren't sharp squares.
6. When you're done, go back to main:
   ```
   git switch main
   ```
   Then **Project → Reload Current Project** again.

Expected result: the scene draws 2 backdrops, 3 sprites and about 90 particles into a tiny 640×360 target, so it should run far above 100 FPS on an RTX 4070. The test is mainly about sharp scaling and the particle look.

## Asset pipeline (reproducible)

1. **Generate** source stills with Perplexity Computer's image tool (default model). These are text prompts only, with no reference images passed in.
   - New this batch: `tools/d04/source/room.webp`, `gravewarden.webp`, `beetle.webp` and `card.webp`. The three sprites have transparent backgrounds. 4 of the 8-image budget were used, with no rerolls.
   - The menu reuses `docs/demo-plan/media/d04/a2-menu.jpg`.
2. **Pixelize** with Python 3 and Pillow, from the repo root:
   ```
   python3 tools/d04/pixelize.py
   ```
   For each asset, the script:
   - crops sprites to their opaque area;
   - box-downscales to the target size on the 640×360 grid;
   - thresholds alpha at 50% (fully opaque or fully transparent);
   - snaps every pixel to the nearest palette colour, with no dithering;
   - builds the idle frames from whole-pixel shifts and palette swaps, so frames stay on-palette;
   - stamps "BULWARK" with a 5×7 bitmap font for crisp text.
3. **Build the scene** from the assets (re-run after any asset change):
   ```
   godot --headless --path . --script res://scripts/d04/build_d04_benchmark.gd
   ```
4. **Capture screenshots** (optional; needs a real renderer, not `--headless`):
   ```
   xvfb-run -a -s "-screen 0 2600x1500x24" godot --rendering-driver opengl3 --path . --script res://scripts/d04/capture_d04_benchmark.gd -- --size=1920x1080
   ```
   The files land in `user://d04_capture/`.
5. **Test:** `scripts/debug/md04_pixel_benchmark_test.gd` runs in CI with the rest of the suite (116 checks). It checks:
   - the scene loads;
   - the stage is 640×360 with nearest filtering and pixel snapping;
   - the scale is a whole number for each Q13 resolution;
   - the window scaling is switched off and then restored;
   - every pixel of every `assets/d04/*.png` is in the palette, with no semi-transparent pixels;
   - both idles have 4 frames and are playing;
   - the card, room and readout exist;
   - the menu has at least 6 additive emitters covering all three accent colours;
   - the stats on synthetic frame times (average, 1% low, worst), the warm-up exclusion and the Backspace reset;
   - the preset table and what each preset does (windowed, fullscreen, too big, embedded);
   - when embedded, F11 and the 1–4 keys show the notice and leave the window mode alone;
   - the format of the P result line.

Godot import settings for these textures are the defaults: lossless, no mipmaps. The `.import` files are committed.

## Palette

The A palette lives in `assets/d04/moonlit_palette.hex`: 36 colours, one hex value per line, in Lospec .hex format. The pixelize script and the test both read this one file.

- Indigo/black ramp: `000000 07060f 0b0a1a 141228 1f1a3c 2b2550 3a3366 4b4580`
- Slate/moon ramp: `0b1020 1a2236 2a3450 3a4660 56637e 7a87a0 a3afc2 c8d3e0 ffffff`
- Bone/earth: `e8dfc8 b8a888 7d6e56 4a3f33`
- Ember (orange accent): `5a2a12 a04a1e f08a3a ffc870`
- Mana purple (purple accent): `3d1670 6a2ab8 a24dff d4a8ff`
- Moss green (green accent): `13402a 24804e 4ce08a b0ffd0`
- Cyan highlight `5ce1e6`; health reds `9c2f2a d9504a`

## Assets

| File (assets/d04/) | Size (px) | File size |
|---|---|---|
| `beetle_idle_0.png` | 127×101 | 10 KB |
| `beetle_idle_1.png` | 127×101 | 10 KB |
| `beetle_idle_2.png` | 127×101 | 9 KB |
| `beetle_idle_3.png` | 127×101 | 9 KB |
| `card_bulwark.png` | 62×104 | 6 KB |
| `gravewarden_idle_0.png` | 136×191 | 16 KB |
| `gravewarden_idle_1.png` | 136×191 | 16 KB |
| `gravewarden_idle_2.png` | 136×191 | 16 KB |
| `gravewarden_idle_3.png` | 136×191 | 16 KB |
| `menu_a2.png` | 640×360 | 105 KB |
| `room_crypt.png` | 640×360 | 120 KB |
| `spark_3.png` | 3×3 | 1 KB |
| `spark_5.png` | 5×5 | 1 KB |

Sources in `tools/d04/source/` total about 2.4 MB. `tools/` has a `.gdignore`, so Godot never imports them.

## Animation list

| Sprite | Frames | Speed | How the frames differ |
|---|---|---|---|
| Gravewarden idle | 4 | 3 fps | Frame 0 is the base pose. Frame 1 lowers the torso 1 px (breath). Frame 2 keeps the breath with a brighter lantern. Frame 3 is the base pose with a dimmer lantern. |
| Beetle idle | 4 | 4 fps | Frame 0 is the base. Frame 1 lowers the carapace 1 px. Frame 2 keeps that with brighter crystals. Frame 3 is the base with brighter crystals. |
| Particles | continuous | | Menu: 3 colours × 2 layers plus the crypt plume. Combat: moon dust, crystal sparks, lantern embers. |

These are benchmark idles made from one still each, not production animation. Real attack, hurt and guard states need hand-drawn or carefully edited frames. That's the main open D04 production cost.

## Provenance and rights

- All four new sources and a2-menu were AI-generated for this project on 2026-12-14 with Perplexity Computer's image tool. The tool did not report the exact model name. Everything in `assets/d04/` is derived from them by `tools/d04/pixelize.py`, or drawn by that script (sparks, title text).
- No third-party assets, fonts or characters are used. Josh's mood references aren't in the repo and weren't given to the generator.
- AI-generated art **needs the D12 rights and terms review** before any release use. See also docs/ASSETS.md.

## Known limits and next steps

- The pixel art is "AI pixel art made truthful": every asset is on a real grid and the palette, but some areas are mushy where the source's fake pixels didn't line up with the 640×360 grid. That's most visible in the card title and small details. A hand cleanup pass in a pixel editor (Aseprite, LibreSprite or similar) is still needed for final assets.
- The menu here is a flat backdrop plus particles. The live menu still uses the separate D-041/D-043 3D rotation study. How the pixel menu and the hidden-circle rotation join up belongs to D07.
- Re-run the Q13 check once more content is in the scene.
