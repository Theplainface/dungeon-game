# D04 in-engine pixel benchmark (Moonlit Pixel)

Prepared 2026-12-14 on branch `d04/engine-benchmark`. This is the next step after the style decision (D-055, see [D04-STYLE-GATE.md](D04-STYLE-GATE.md)). It's a standalone test scene, not game content. It doesn't change the main scene, the menu, combat or state code, or any project settings.

## What it is

- **Scene:** `res://scenes/d04/d04_pixel_benchmark.tscn`. Open it in Godot and press **F6** (Run Current Scene).
- **Combat view:** a crypt room, the Gravewarden with a 4-frame idle, a crystal beetle with a 4-frame idle, the BULWARK card frame and a health bar. Faint particles add moon-shaft dust, crystal sparks and lantern embers.
- **Menu view** (press **Tab**): the a2 menu as the backdrop. Over it are two particle layers per colour (far: small, slow, dim; near: brighter crosses) in green `#4CE08A`, purple `#A24DFF` and orange `#F08A3A`, all additive, plus a purple plume at the crypt door.
- **Pixel grid:** everything draws into a 640×360 SubViewport with nearest filtering and pixel snapping. It's shown at the largest whole-number scale that fits: ×2 at 720p, ×3 at 1080p, ×4 at 1440p, ×6 at 4K, with black bars otherwise.
  - The project's own `canvas_items` stretch would rescale by a non-whole factor, so while this scene is open it switches the window's content scaling off. It restores the old setting when the scene exits. `project.godot` is untouched.
- **Readout (top-right):** current FPS; average FPS, 1% low and worst frame time since the last reset; the actual client size (plus the requested size if the OS gave a different one), window mode, scale, vsync, view and art set; and the monitor size, DPI with the matching Windows scale %, and whether the stage is drawn **1:1**.
  - Keys: **Tab** view, **C** original/crisp art, **1–4** resolution preset (1280×720, 1920×1080, 2560×1440, 3840×2160), **F11** fullscreen, **V** vsync, **Backspace** reset stats, **P** print a result line, **Esc** quit.
  - Fullscreen (F11, or a preset equal to the monitor size) uses **exclusive fullscreen**. Windows' plain "Fullscreen" mode leaves a 1-pixel line at the bottom ([Godot docs](https://docs.godotengine.org/en/latest/tutorials/rendering/multiple_resolutions.html)), so a 1440p monitor would get a 2560×1439 client and only ×3.
  - **Warm-up:** the first 2 seconds after start, and after any view, size, vsync or fullscreen change or reset, aren't counted. That keeps the startup/shader-compile hitch out of "worst".
  - **1% low** is the average FPS of the slowest 1% of frames. It shows stutter better than the average does.
  - **P** prints one line to Godot's Output panel and copies it to the clipboard, for example: `D04 bench | view combat | art original | 2560x1440 exclusive fullscreen | scale x4 | vsync off | avg 3050 fps | 1% low 928 fps | worst 1.55 ms | 20 s, 61000 frames | screen 2560x1440, 96 dpi (~100%), 1:1 yes`.
  - Vsync is switched off while the scene runs, so the FPS isn't capped at your monitor's refresh rate. It's restored on exit.
- **Embedded in the editor:** since Godot 4.4, F6 runs the game inside the editor's **Game** tab by default. An embedded game can only be windowed, so F11 and the 1–4 keys can't work there. The scene detects this (`Engine.is_embedded_in_editor()`) and shows how to turn embedding off instead of trying (no error spam).

![Combat view, 1920×1080 (×3)](media/d04/engine-combat-1080p.jpg)
![Menu view, 1920×1080 (×3)](media/d04/engine-menu-1080p.jpg)

These screenshots were rendered by the scene itself (software OpenGL in a cloud sandbox). The FPS numbers in them are from a CPU renderer and mean nothing for performance.

## Q13 result and blur investigation (2026-12-14)

**Re-test after the fix (2026-12-14):** `D04 bench | view combat | art original | 2560x1440 exclusive fullscreen | scale x4 | vsync off | avg 3178 fps | 1% low 868 fps | worst 4.03 ms | 30 s, 94950 frames | screen 2560x1440, 96 dpi (~100%), 1:1 yes`. The 1440p path is now exact 1:1 at ×4. Josh prefers the **original** art over the crisp variant (D-072); the crisp pipeline stays available as an option only. Menu-view numbers are still to collect, but the menu has fewer sprites than combat and is not expected to be the bottleneck.

**Q13 passes for the combat view** on Josh's rig: RTX 4070, Windows, D3D12 Forward+, windowed, original art, PR #8 build.

| Preset | Scale | Avg FPS | 1% low | Worst |
|---|---|---|---|---|
| 1280×720 | ×2 | 2791 | 902 | 1.39 ms |
| 1920×1080 | ×3 | 784 | 159 | 13.4 ms |
| 2560×1440 | ×4 | 3050 | 928 | 1.55 ms |

Every run is far above the 100 FPS target. The 1080p row is oddly lower than 1440p; it was probably disturbed by something else running (for example, measured right after a resize, or the editor redrawing). It's worth one re-run with Backspace. **Menu-view numbers are still to collect.**

Josh's display: a 2560×1440 monitor at 100% Windows scale. His comment: "still looks a little blurry, especially at 1440p". Findings:

- **The Godot path is pixel-exact.** `scripts/d04/verify_d04_pixels.gd` renders the scene at all four presets, plus 1366×768 and 2560×1377 (odd letterbox offsets), for both art sets. At every size, the window's pixels equal the 640×360 stage upscaled by nearest-neighbour at the whole-number scale, byte for byte. Every stage pixel is a palette colour. So there's no filtering, mipmapping, half-pixel offset or seam anywhere from the sprites to the window. (Sandbox, OpenGL; the D3D12 path uses the same nearest filtering.)
- **Settings checked (now in the CI test):**
  - window content scaling is off, with scale factor 1;
  - the stage offset is whole pixels at every size;
  - the container scale is a whole number;
  - nearest filtering, with 2D transforms and vertices snapped;
  - no MSAA, FXAA or HDR 2D on the stage or the window;
  - the textures import lossless with no mipmaps;
  - `allow_hidpi` is on (the default), so Windows treats the game as DPI-aware and won't bitmap-stretch the window. At 125% or 150% scaling, it would otherwise blur everything. Josh is at 100%, so this doesn't apply to him, but the readout now shows the DPI and scale %.
- **The likely display cause at 1440p:** a 2560×1440 window can't fit on a 2560×1440 monitor once the title bar and taskbar are added. Windows then shrinks the client area. Godot's plain "Fullscreen" is also 1 px short on Windows. Either way, the client ends up below 1440 px tall, so the scene drops to ×3 with black bars. That's smaller, not blurry, but it isn't the intended ×4.
  - **Fix:** preset **3** on a 1440p monitor now goes to exclusive fullscreen (a full 2560×1440 client, ×4, offset 0,0). A preset only opens windowed if it fits the usable screen area with 48 px to spare for the title bar. F11 also uses exclusive fullscreen.
  - The readout shows the real client size, "(asked …)" when the OS gave a different one, and **1:1 yes/NO**.
- **The likely main cause is the art itself.** The AI-derived sprites use many in-between ramp tones and single-pixel noise, which read like anti-aliasing even when every pixel is a sharp square. The bigger the scale, the more visible that is. The new **crisp** art set (below; press **C** to compare in place) addresses it.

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
3. Open `scenes/d04/d04_pixel_benchmark.tscn` and press **F6**. Check the third readout line: it should show your monitor size, your Windows scale % and **1:1 yes**. Please also tell me your monitor resolution and your Windows display scale % (Settings → System → Display → Scale), even if the readout shows them.
4. For each size, press the key, wait about 15 seconds, then press **P**:
   - **1** = 1280×720 (scale x2), **2** = 1920×1080 (x3), **3** = 2560×1440 (x4), **4** = 3840×2160 (x6).
   - A size that fits your screen with room for the title bar opens as a centred window. A size equal to your monitor's resolution switches to exclusive fullscreen (on your 1440p monitor, that's **3**). A larger one shows "does not fit this monitor"; skip it.
   - Check that the readout says the scale you expect. If it says "(asked …)", the OS gave a smaller window.
   - Also press **F11** once at your monitor's own resolution for a fullscreen run, then **P**.
   - Press **Tab** and repeat the sizes for the menu view (the particles are the main extra cost). **Menu numbers are the missing part of Q13.**
   - At **3** (1440p), press **C** a few times to compare the original and crisp art. Say which one looks sharper, and whether the crisp outline and the flatter tones are acceptable.
   - **Backspace** restarts the measurement any time (for example, after alt-tabbing).
5. Copy the `D04 bench | ...` lines from the **Output** panel at the bottom of the editor and send them over. The target is **avg ≥ 100 FPS** (D00 Q13). Also mention anything blurry, i.e. pixels that aren't sharp squares.
6. When you're done, go back to main:
   ```
   git switch main
   ```
   Then **Project → Reload Current Project** again.

Expected result: the 1440p preset now shows "exclusive fullscreen", scale x4 and 1:1 yes. The scene draws 2 backdrops, 3 sprites and about 90 particles into a tiny 640×360 target, so it should run far above 100 FPS on an RTX 4070. The test is mainly about sharp scaling and the particle look.

## Asset pipeline (reproducible)

1. **Generate** source stills with Perplexity Computer's image tool (default model). These are text prompts only, with no reference images passed in.
   - New this batch: `tools/d04/source/room.webp`, `gravewarden.webp`, `beetle.webp` and `card.webp`. The three sprites have transparent backgrounds. 4 of the 8-image budget were used, with no rerolls.
   - The menu reuses `docs/demo-plan/media/d04/a2-menu.jpg`.
2. **Pixelize** with Python 3 and Pillow, from the repo root:
   ```
   python3 tools/d04/pixelize.py            # original set -> assets/d04/
   python3 tools/d04/pixelize.py --crisp    # crisp set    -> assets/d04/crisp/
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
4. **Verify pixel-exactness and capture both art sets** (needs a real renderer, not `--headless`). On Linux without a GPU, a window manager is needed so the window can resize (for example, run `openbox &` inside the xvfb session):
   ```
   xvfb-run -a -s "-screen 0 3900x2300x24" godot --rendering-driver opengl3 --path . --script res://scripts/d04/verify_d04_pixels.gd
   ```
   It prints one OK/FAIL line per size and art set, and saves screenshots to `user://d04_capture/`.

   **Capture screenshots** (optional; needs a real renderer, not `--headless`):
   ```
   xvfb-run -a -s "-screen 0 2600x1500x24" godot --rendering-driver opengl3 --path . --script res://scripts/d04/capture_d04_benchmark.gd -- --size=1920x1080
   ```
   The files land in `user://d04_capture/`.
5. **Test:** `scripts/debug/md04_pixel_benchmark_test.gd` runs in CI with the rest of the suite (237 checks). It checks:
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
   - the format of the P result line;
   - the display path: whole-pixel stage offsets at 10 window sizes (including odd ones), no MSAA/FXAA/HDR, content scale factor 1, `allow_hidpi` on, exclusive fullscreen, and lossless no-mipmap imports for every texture;
   - that the 1440p preset goes fullscreen on a 1440p monitor (even with an auto-hidden taskbar);
   - the crisp set: palette-only, 16–20 colours, original size (+2 px for outlined sprites), and C swaps all 5 art nodes and back, with the (-1, -1) offset.

Godot import settings for these textures are the defaults: lossless, no mipmaps. The `.import` files are committed.

## Crisp art variant

`assets/d04/crisp/` holds the same 11 sprites and backdrops (the sparks are shared), made by `pixelize.py --crisp` from the same sources:

- **20 colours instead of 36.** The tones per ramp drop to indigo 4, slate 6, bone 2, ember 3, purple 3 and green 2, so fewer in-between tones read like anti-aliasing. Every crisp colour is still from `moonlit_palette.hex`.
- **Noise removal:** a pixel that matches none of its 8 neighbours takes the most common neighbour colour, over two passes. This also clears stray specks and pinholes in sprite edges.
- **1 px selective outline** on the Gravewarden, the beetle and the card. Each outline pixel is the darkest tone of the ramp it touches, so it reads dark without being flat black. These sprites grow by 1 px per side, and the benchmark shifts them (-1, -1) when crisp is on, so nothing moves.
- **Card title:** "BULWARK" is stamped on a flat bone plate in the darkest indigo, with no textured pixels behind the letters.
- **Trade-off:** the backdrops lose some soft gradients (moon shaft, candle glow), and the candle halos turn into hard dither blobs. That's a judgement call for Josh. A hand cleanup pass in a pixel editor is still the real fix for final art.

Comparison screenshots (native 640×360 and 2560×1440, both art sets, combat and menu) were made with `verify_d04_pixels.gd` and sent with the PR rather than committed.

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
