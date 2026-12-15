# ASSETS

Log every outside asset here: name, source URL, author, license, date added, where it is used.

| Asset | Source URL | Author | License | Date added | Used in |
|---|---|---|---|---|---|
| (none yet. M1 uses only built-in Godot shapes.) | | | | | |
## M9 menu asset requirements (2026-12-09; planning, not an asset inventory)

See docs/M9-menu-design.md. Required or to audit: Tower/Spire and Crypt sprites; Adventure shoreline backdrop/camera composition; wheel and focus graphics; left-to-right unfurling scroll artwork; readable typography; ambient animation resources. No final assets are asserted to exist by this list.

Music brief: one coordinated composition with Tower angelic operatic vocals plus some violin, Crypt piano plus violin plucks, and Adventure drums. Proposed deliverables are synchronized layers with matching tempo, duration, start alignment and loop boundaries; each must work when prominent and in overlapping mixes. AudioStreamSynchronized is a technical candidate. Temporary audio is not final music.

Record source, creator, license, permitted redistribution/modification and attribution for every imported art/font/audio asset. Do not download or use unlicensed assets. Audit existing assets before commissions/imports; those actions require separate approval. Final art/audio availability and ownership remain unverified.

## M9.1 original placeholders

- assets/menu/tower_placeholder.svg and crypt_placeholder.svg: original simple SVG silhouettes authored by the assistant for this project on 2026-12-09; no external source or third-party asset incorporated. Temporary composition art, not final approved art. Uses Godot's default font; no font imported.

## Corrected M9 presentation needs (2026-12-09)

Tower/Crypt require 3D representations, superseding flat sprite assets as final targets; existing SVGs remain temporary obsolete-composition studies. Final 3D form/style and asset sources are undecided. Need handle-only closed scroll presentation, unfurling paper, writing-like option reveal and soft hover glow. Background depicts wider world; current shoreline is temporary, not a finalized setting. No final models, backdrop or effects are claimed available.

## M9 spatial study placeholders (2026-12-09)

Tower/Crypt are now original runtime BoxMesh forms in menu_preview.gd, not imported models or final art. Previous SVG studies remain on disk but are unused by the revised preview. Scroll paper/handle/glow are temporary built-in UI shapes and font effects; progressive characters approximate writing, not final calligraphy. No outside assets added.

## M9 edge-hint presentation copies (2026-12-09)

Edge hints duplicate existing original runtime BoxMesh forms; no imported assets. They are separate framing proxies, not literal extra orbit vertices or additional game modes. Final geometry, silhouette scale and proxy-to-real handoff remain subject to visual review.


## Generated M9 background artwork (2026-12-09)

User confirmed both PNG backgrounds were generated for this project. They are working artwork, not final approved art.

| Asset | Origin | Current use | Generator and terms |
|---|---|---|---|
| assets/menu/main_menu_background_01.png | Generated for this project; user-confirmed | Earlier background study; not referenced by the current menu_preview.gd | Generator/model, generation date, authorship and applicable usage/redistribution terms not recorded or verified |
| assets/menu/main_menu_panorama_01.png | Generated for this project; user-confirmed | Current menu_preview.gd panorama background | Generator/model, generation date, authorship and applicable usage/redistribution terms not recorded or verified |

No external source URL was supplied. Generated origin alone does not establish a specific license. This record makes no public-domain, exclusive-ownership, commercial-use or redistribution claim. Confirm applicable terms before release or redistribution. Earlier SVG/BoxMesh notes describe historical studies, not the current panorama implementation.

## D04 pixel benchmark assets (2026-12-14)

| Asset | Origin | Used in | Generator and terms |
|---|---|---|---|
| tools/d04/source/{room,gravewarden,beetle,card}.webp | AI-generated for this project from text prompts, 2026-12-14 | Sources for assets/d04/ | Perplexity Computer image tool, default model (name not reported). Terms not yet reviewed (D12). |
| docs/demo-plan/media/d04/a2-menu.jpg | AI-generated for this project, 2026-12-14, from Josh's direction | Source for assets/d04/menu_a2.png | Same as above |
| assets/d04/*.png | Derived by tools/d04/pixelize.py (downscale, palette quantization, idle frames); sparks and BULWARK text drawn by the script | scenes/d04/d04_pixel_benchmark.tscn | Inherits the source terms. No third-party assets or fonts. |
| assets/d04/crisp/*.png | Derived by tools/d04/pixelize.py --crisp (20-colour subset, despeckle, selective outline, title plate) from the same sources | D04 benchmark C toggle | Same as above |

Planning/benchmark art only, not approved release art. Josh's mood references are not stored in the repo.
