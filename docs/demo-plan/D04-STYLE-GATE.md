# D04 style gate: Moonlit Pixel chosen

Prepared 2026-12-14 on branch `d04/style-gate`. This was the first D04 batch: Josh picked one style (see Decision) before any full asset set is made.

These are **concept stills, not game-ready assets**. A still cannot be animated, sliced or dropped into Godot as-is. Next, D04 rebuilds the chosen look as real sprites/models, an in-engine benchmark scene, and an export pipeline (roadmap D04 exit evidence).

## Decision (D-055, 2026-12-14)

Josh chose **Direction A, "Moonlit Pixel"**: moody pixel art focused on luminescence. He likes the pixel texture of `a-benchmark.jpg` and liked `a-menu.jpg`. His refinements:

- **Menu composition:** use the tower layout from `b-menu.jpg` (a tiered tower on a hill, stairs up to the arched door, a broken arch at the left, the crypt mausoleum at the lower right), drawn in A's pixel texture, with **darker castle stone** (B's stone read too white).
- **Luminescence:** particles and glows use **all three accents: green, purple and orange**.
- **Current menu target:** `media/d04/a2-menu.jpg`, made from Josh's input. `a-menu.jpg` and `b-menu.jpg` stay in the repo as history.
- **Accepted:** Josh called `a2-menu.jpg` "perfect" (2026-12-14). Post-demo follow-up: increase the tower's apparent scale; it should read larger than it does now.
- **B and C are retired.** Their sections below are kept as a record only.

ID note: D-055 is used on purpose. The D01 PR takes D-052 onward, so this skips ahead to avoid a clash.

![A2 menu target](media/d04/a2-menu.jpg)

**Status 2026-12-14:** the in-engine benchmark exists. See [D04-BENCHMARK.md](D04-BENCHMARK.md) for the scene, the pipeline commands and the manual Q13 check.

### Josh's mood references (described only)

These live in Josh's Google Drive. They are **not committed**, because this repo is public. They are inspiration only; nothing is copied from them.

1. **Key mood:** a moonlit pixel-art night village with a stepped pyramid tower and a dithered moon. Near-black indigo with warm orange windows.
2. A dithered pixel aurora cave in purple and blue.
3. **Luminescence/particle reference:** a looping portal of glowing magenta and cyan particles.
4. **Colour reference:** a purple-lit fantasy castle with a green mossy path and warm windows (purple + green + warm).
5. **Interior lighting reference:** a candle-lit gothic corridor with purple haze.

### Next D04 step

Build an **in-engine pixel benchmark** in Godot. Contents: one crypt room, the Gravewarden idle animation, one enemy, the card frame, and the menu with layered green/purple/orange particles. It renders at the **640×360 base**, integer-scaled (nearest filter), and is measured against the Q13 target (≥100 FPS average at 1080p high on Josh's rig, checked at 720p/1080p/1440p/4K, windowed and fullscreen). Before any generated still becomes a sprite, it goes through a **hand-cleanup and palette-quantization pass** onto a true pixel grid.

## What each sheet shows

Each direction has two images in `docs/demo-plan/media/d04/`:

- **Benchmark** (16:9): a crypt room in combat. The Gravewarden (over-the-shoulder, tombstone shield, lantern spade), one enemy (a mana-mutated beetle, per manuscript §13), one card frame and a slim health bar.
- **Menu trial** (16:9): black background, the Tower selected under moonlight, the Crypt peeking in at the right edge. The circle/triangle guides are hidden, as D-041/D-043 require.

The card title "BULWARK" is a placeholder word for the frame test, not an approved card (manuscript §10: no card designs are approved yet). The images were generated from text prompts only. The three reference screenshots were read for layout and mood, not fed to the generator and not copied.

## Direction A: Moonlit Pixel (chosen)

![A benchmark](media/d04/a-benchmark.jpg)
![A menu](media/d04/a-menu.jpg)

- **Palette (updated by D-055):**
  - Base: near-black indigo `#0B0A1A`, midnight navy `#0B1020`, dark castle stone `#1F1A3C`, slate `#3A4660`, moon silver `#C8D3E0`, bone `#E8DFC8`.
  - Luminescent accents (particles, glows, windows): **moss green `#4CE08A`**, **mana purple `#A24DFF`** and **ember orange `#F08A3A`**, plus mana cyan `#5CE1E6` for small highlights only.
  - The hexes were sampled from the stills and rounded. They are starting values, locked during the quantization pass.
- **Line/shading:** hard pixels with no anti-aliasing, 1-pixel dark outlines on characters, 3-step cel shading, ordered dithering in shadows and light shafts.
- **UI framing:** chunky carved-stone panels with a pixel bevel; cards on bone parchment with a stone rim.
- **Godot mapping:** 2D sprites on a 640×360 base viewport (scales by whole numbers: ×2 at 720p, ×3 at 1080p, ×4 at 1440p, ×6 at 4K). Use `canvas_items` stretch with integer scaling and nearest filtering. Animation is frame-by-frame sprite sheets (AnimatedSprite2D). First-person grid exploration needs pre-drawn wall/depth layers, or a low-res 3D view rendered into the same 360p viewport. The 3D menu objects (D-041) would be pre-rendered sprites.
- **Performance (Q13: ≥100 FPS at 1080p high):** the lightest of the three. Tiny textures, so the target is easy on Josh's rig.
- **Production risk:** medium-high. The generator fakes pixel art: its "pixels" are not on a real grid and colours drift. Every asset needs manual cleanup to a true grid and palette, and every animation frame must be hand-made or heavily fixed. It's also the closest to the reference games' look, so it needs care to stay original.

## Direction B: Ink and Moonlight (retired)

![B benchmark](media/d04/b-benchmark.jpg)
![B menu](media/d04/b-menu.jpg)

- **Palette:** ink black `#0A0A0C`, charcoal `#23232A`, bone white `#EDE6D6`, moonlight blue `#9FB8D9`, verdigris mana `#3FA796`, blood-rust accent `#9C2F2A`.
- **Line/shading:** bold black ink contours with varied weight, flat two-tone cel shading with sharp shadow shapes, light paper grain.
- **UI framing:** angular, slanted bone-white slashes and torn parchment with ink borders. This is a high-contrast, diagonal combat hierarchy that echoes the energy of the Persona reference without copying its shapes or colours.
- **Godot mapping:** 2D painted sprites authored at 2× (4K-ready) and shown at 1080p with linear filtering and mipmaps. Animation uses cut-out rigs (Skeleton2D/Polygon2D or AnimationPlayer transforms) plus a few hand-drawn effect frames. Exploration would be 3D geometry with painted textures and an ink-outline shader, or 2D layered walls. Menu objects are painted sprites with parallax.
- **Performance:** light to moderate. The main cost is large textures (VRAM), not draw time. 100 FPS at 1080p is very likely.
- **Production risk:** medium. This is the most natural fit for AI image generation, but keeping the Gravewarden consistent across poses is hard. Each character needs a locked model sheet and its parts split for rigging. The ink-shader exploration view needs a small spike.

## Direction C: Lantern Low-Poly 3D (retired)

![C benchmark](media/d04/c-benchmark.jpg)
![C menu](media/d04/c-menu.jpg)

- **Palette:** blue-black `#0D1118`, mossy stone `#4A5250`, moon white-blue `#D6E4F0`, candle amber `#F2A541`, mana violet `#9B6BFF`, banner red `#8E2A2A`.
- **Line/shading:** no outlines. Chunky low-poly forms with hand-painted textures, real-time moonlight and candle lights, soft ambient occlusion and a little bloom. Not photoreal and no film grain.
- **UI framing:** thin tarnished-brass gothic filigree over dark velvet panels; cards with brass corners and a ribbon title.
- **Godot mapping:** a true 3D scene (Forward+ renderer) for exploration, combat and the menu. This matches the first-person grid view and D-041's 3D Tower/Crypt directly. Animation uses skeletal rigs with AnimationPlayer/AnimationTree, and the UI is Control nodes over a 3D viewport. Assets: low-poly meshes (roughly 3–10k triangles per character), 1–2k painted textures.
- **Performance:** moderate. Volumetric fog, shadows and bloom cost the most. To hold 100 FPS at 1080p high and still scale to 4K, budget per room: about 4–6 shadowed lights, baked lightmaps or SDFGI off, volumetric fog at low resolution, and checks at all four Q13 resolutions.
- **Production risk:** highest pipeline risk. AI image tools only make concept art here. Meshes, rigs and animation need a separate 3D tool chain (AI image-to-3D or manual modelling, auto-rigging, retopology), and each tool's terms need checking. A one-character pipeline spike should come first.

## Shared notes

- **Provenance:** the first six images were generated on 2026-12-14 by Perplexity Computer's image generation tool, using the default image model (the tool did not report the exact model name) and text prompts only. They are AI-generated with no human-drawn source, and **they need a rights and terms review before any release use (D12)**. They are planning stills: don't ship them. `a2-menu.jpg` was generated afterwards in the same project session from Josh's direction, with the same tool and the same rights caveat. The originals are 1672×941 PNG; the repo copies are JPEG at quality 85, each under 500 KB.
- **Godot import:** `media/d04/.gdignore` keeps Godot from importing these stills, so they add no `.import` files or project load cost.
- **Accessibility (Q14):** every direction must keep 13 px minimum text at 1080p and support the 80–150% UI scale. The thin filigree in C and the small pixel fonts in A need the most care.
- **Not cut (Q22):** visual fidelity stays at the chosen bar, whichever you pick.

## Reply (closed)

Josh replied on 2026-12-14: **A, with the refinements recorded under Decision (D-055).**
