# D04 style gate: pick one direction

Prepared 2026-12-14 on branch `d04/style-gate`. This is the first D04 batch only. Josh picks one style here; no full asset set is made until then.

These are **concept stills, not game-ready assets**. A still cannot be animated, sliced or dropped into Godot as-is. After you pick, D04 rebuilds the chosen look as real sprites/models, an in-engine benchmark scene, and an export pipeline (roadmap D04 exit evidence).

## What each sheet shows

Each direction has two images in `docs/demo-plan/media/d04/`:

- **Benchmark** (16:9): a crypt room in combat. The Gravewarden (over-the-shoulder, tombstone shield, lantern spade), one enemy (a mana-mutated beetle, per manuscript §13), one card frame and a slim health bar.
- **Menu trial** (16:9): black background, the Tower selected under moonlight, the Crypt peeking in at the right edge. The circle/triangle guides are hidden, as D-041/D-043 require.

The card title "BULWARK" is a placeholder word for the frame test, not an approved card (manuscript §10: no card designs are approved yet). The images were generated from text prompts only. The three reference screenshots were read for layout and mood, not fed to the generator and not copied.

## Direction A: Moonlit Pixel

![A benchmark](media/d04/a-benchmark.jpg)
![A menu](media/d04/a-menu.jpg)

- **Palette:** midnight navy `#0B1020`, slate `#3A4660`, moon silver `#C8D3E0`, bone `#E8DFC8`, ember `#E07A2E`, mana violet `#8A5CF6`, mana cyan `#5CE1E6`.
- **Line/shading:** hard pixels with no anti-aliasing, 1-pixel dark outlines on characters, 3-step cel shading, ordered dithering in shadows and light shafts.
- **UI framing:** chunky carved-stone panels with a pixel bevel; cards on bone parchment with a stone rim.
- **Godot mapping:** 2D sprites on a 640×360 base viewport (scales by whole numbers: ×2 at 720p, ×3 at 1080p, ×4 at 1440p, ×6 at 4K). Use `canvas_items` stretch with integer scaling and nearest filtering. Animation is frame-by-frame sprite sheets (AnimatedSprite2D). First-person grid exploration needs pre-drawn wall/depth layers, or a low-res 3D view rendered into the same 360p viewport. The 3D menu objects (D-041) would be pre-rendered sprites.
- **Performance (Q13: ≥100 FPS at 1080p high):** the lightest of the three. Tiny textures, so the target is easy on Josh's rig.
- **Production risk:** medium-high. The generator fakes pixel art: its "pixels" are not on a real grid and colours drift. Every asset needs manual cleanup to a true grid and palette, and every animation frame must be hand-made or heavily fixed. It's also the closest to the reference games' look, so it needs care to stay original.

## Direction B: Ink and Moonlight

![B benchmark](media/d04/b-benchmark.jpg)
![B menu](media/d04/b-menu.jpg)

- **Palette:** ink black `#0A0A0C`, charcoal `#23232A`, bone white `#EDE6D6`, moonlight blue `#9FB8D9`, verdigris mana `#3FA796`, blood-rust accent `#9C2F2A`.
- **Line/shading:** bold black ink contours with varied weight, flat two-tone cel shading with sharp shadow shapes, light paper grain.
- **UI framing:** angular, slanted bone-white slashes and torn parchment with ink borders. This is a high-contrast, diagonal combat hierarchy that echoes the energy of the Persona reference without copying its shapes or colours.
- **Godot mapping:** 2D painted sprites authored at 2× (4K-ready) and shown at 1080p with linear filtering and mipmaps. Animation uses cut-out rigs (Skeleton2D/Polygon2D or AnimationPlayer transforms) plus a few hand-drawn effect frames. Exploration would be 3D geometry with painted textures and an ink-outline shader, or 2D layered walls. Menu objects are painted sprites with parallax.
- **Performance:** light to moderate. The main cost is large textures (VRAM), not draw time. 100 FPS at 1080p is very likely.
- **Production risk:** medium. This is the most natural fit for AI image generation, but keeping the Gravewarden consistent across poses is hard. Each character needs a locked model sheet and its parts split for rigging. The ink-shader exploration view needs a small spike.

## Direction C: Lantern Low-Poly 3D

![C benchmark](media/d04/c-benchmark.jpg)
![C menu](media/d04/c-menu.jpg)

- **Palette:** blue-black `#0D1118`, mossy stone `#4A5250`, moon white-blue `#D6E4F0`, candle amber `#F2A541`, mana violet `#9B6BFF`, banner red `#8E2A2A`.
- **Line/shading:** no outlines. Chunky low-poly forms with hand-painted textures, real-time moonlight and candle lights, soft ambient occlusion and a little bloom. Not photoreal and no film grain.
- **UI framing:** thin tarnished-brass gothic filigree over dark velvet panels; cards with brass corners and a ribbon title.
- **Godot mapping:** a true 3D scene (Forward+ renderer) for exploration, combat and the menu. This matches the first-person grid view and D-041's 3D Tower/Crypt directly. Animation uses skeletal rigs with AnimationPlayer/AnimationTree, and the UI is Control nodes over a 3D viewport. Assets: low-poly meshes (roughly 3–10k triangles per character), 1–2k painted textures.
- **Performance:** moderate. Volumetric fog, shadows and bloom cost the most. To hold 100 FPS at 1080p high and still scale to 4K, budget per room: about 4–6 shadowed lights, baked lightmaps or SDFGI off, volumetric fog at low resolution, and checks at all four Q13 resolutions.
- **Production risk:** highest pipeline risk. AI image tools only make concept art here. Meshes, rigs and animation need a separate 3D tool chain (AI image-to-3D or manual modelling, auto-rigging, retopology), and each tool's terms need checking. A one-character pipeline spike should come first.

## Shared notes

- **Provenance:** all six images were generated on 2026-12-14 by Perplexity Computer's image generation tool, using the default image model (the tool did not report the exact model name) and text prompts only. They are AI-generated with no human-drawn source, and **they need a rights and terms review before any release use (D12)**. They are planning stills: don't ship them. Originals are 1672×941 PNG; the repo copies are JPEG at quality 85, each under 500 KB.
- **Godot import:** `media/d04/.gdignore` keeps Godot from importing these stills, so they add no `.import` files or project load cost.
- **Accessibility (Q14):** every direction must keep 13 px minimum text at 1080p and support the 80–150% UI scale. The thin filigree in C and the small pixel fonts in A need the most care.
- **Not cut (Q22):** visual fidelity stays at the chosen bar, whichever you pick.

## Reply

**Reply: pick A, B or C (plus any tweaks).** For example: "B, but use C's warmer candle light" or "C, with more of a pixel UI". After you pick, D04 builds the in-engine benchmark in that style.
