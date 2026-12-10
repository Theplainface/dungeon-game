# M9 polished menu design

Design brief: 2026-12-09. Planning only; implementation has not started.

## User requirements

- M9 is a polished presentation milestone, replacing the assistant's plain-button menu proposal. Remains a non-walkable menu; walkable hub and menu-style switching remain post-demo.
- Three modes sit on a rotatable wheel: Tower (existing code calls this Spire), Crypt and Adventure. Tower and Crypt use sprites. Final player-facing Tower/Spire naming remains to be confirmed.
- Adventure supplies the underlying background scene. Selecting Adventure unblurs and lands in the walkable introduction. Exact camera/scene handoff requires inspection.
- Lingering on a mode makes its sprite and background come alive, with dynamic events. Each focused mode has its own musical identity; all three are parts of one composition.
- Tower: angelic, opera-like vocals with a little violin. Crypt: piano with violin plucks. Adventure: drums.
- A separate panel unfurls as a scroll from the left edge toward the right. It contains Settings, Exit, codex/glossary, Stats, Mods, Quests and Inventory.
- Mods explicitly means player-installed game modifications, not equipment/card modifiers.

## Assistant proposals, not finalized requirements

- States: browsing responds immediately; lingering activates richer ambient animation after a tunable dwell; explicit confirmation enters the mode. No automatic entry from lingering.
- Mouse and keyboard focus should share presentation rules. Controller support requires an explicit scope decision; existing gameplay gamepad bindings remain deferred.
- Possible ambient events: Tower windows illuminate/clouds shift/light rises; Crypt doorway mist/lights/shadows stir; Adventure ripples and fishing-float movement. These are art suggestions, not established lore.
- Match Adventure menu composition to the playable camera; do not promise a seamless camera move before validation.
- Keep three synchronized music layers on one timeline; blend focus-dependent gains instead of restarting songs. Godot AudioStreamSynchronized is a candidate, not an implemented solution. Composition must support isolated prominence and overlapping layers.
- Suggested codex/glossary title: The Wayfarer's Folio. Working fictional title only, not a historical-material claim or final naming decision.
- Open/close scroll through a click/button, not mandatory dragging. Offer reduced-motion presentation. Keep labels readable.
- Preserve standalone mode scenes for tests. Return-to-menu/session-reset rules, final main-scene change and exact input bindings still need approval.

## Functionality boundaries and open decisions

Menu entries are not proof that their underlying systems exist. Define each panel's demo behavior before implementing it. Existing data, truthful empty states or clearly unavailable entries are options, not settled decisions.

- Mods panel is required; executable mod loading, package format, discovery, enable/disable behavior, compatibility, security, restart rules and Steam Workshop integration are not yet designed or authorized. Do not execute arbitrary third-party code as a side effect of menu work.
- Stats: decide character stats versus lifetime records.
- Folio: decide initial entries and discovery rules.
- Inventory: decide how the existing storage prototype is exposed; equipment bonuses/cross-mode transfer remain deferred unless separately approved.
- Quests: define panel content; no full quest system is implicitly authorized.
- Settings: define audio/display/reduced-motion controls and persistence.
- Pause and save/load remain M9 goals. Specify save data, safe save points, restoration, validation/versioning and failure behavior before implementation. Settings persistence alone is not run saving.
- Crypt currently enters a route-debug prototype, not a complete dungeon. Label honestly.

## Proposed checkpoints

1. Visual layout: wheel, Adventure backdrop, scroll, typography.
2. Interaction: rotation, focus, dwell, scroll navigation.
3. Living presentation: ambient events, blur, entry transitions.
4. Music: synchronized layers and focus-driven mix.
5. Supporting panels: separately agreed functionality.
6. Integration/polish: pause, settings persistence, agreed save/load, input, regression/manual checks.

Each checkpoint requires an exact implementation proposal and approval before edits. Approve launches, commits and pushes separately. Next step after documentation: inspect Adventure scene/controller and available assets, then propose the smallest visual-layout slice.

## Previously inspected integration points

- Main scene remains res://scenes/m1/playground.tscn.
- Spire entry: res://scenes/spire/spire_prototype.tscn.
- Crypt entry: res://scenes/debug/crypt_route_debug.tscn.
- Adventure entry: res://scenes/adventure/adventure_introduction.tscn.
- Inspected Spire/Crypt interfaces expose no explicit save-restoration API. Only Master audio bus was present.

## Asset and acceptance needs

Tower/Crypt sprite art, wheel/selection treatment, scroll artwork, typography, ambient animation assets and one coordinated three-layer composition require an asset audit. Do not claim final assets exist. Track provenance and licenses; placeholders must be identified.

Proposed acceptance: no accidental mode entry; stable rapid selection/scroll toggles; music remains aligned without restart jumps or clipping; panel focus does not activate the wheel behind it; reduced-motion behavior; clean transitions and restored pause/input state; resize/readability checks; regression tests and user visual/audio review. Exact targets/timings remain open.

## Composition correction (2026-12-09; supersedes conflicting proposals above)

- Closed scroll shows only its handle at the left edge. Pulling it right unfurls the paper across the screen and reveals its options. Options appear as though being written onto the exposed paper; hover produces a soft glow. Expanded scroll in M9.1 was only a layout study, not its default state. An accessible keyboard equivalent remains to be designed without replacing the pull interaction.
- Mode wheel is invisible: imagine a horizontal ground-plane circle with an inscribed triangle touching it at three equally spaced endpoints. These are spatial construction guides, not visible chalk, ring or triangle artwork. Tower and Crypt are 3D representations at two endpoints. Adventure is the third selection position, represented by the surrounding world/background rather than another standalone object. The flat visible ellipse and flat silhouettes in M9.1 are not the target composition.
- Selection should be studied as a perspective-based spatial arrangement with depth, scale and occlusion. Whether objects rotate, the camera turns, or both remains open; do not silently settle that detail.
- Background represents the larger world. Current fishing shoreline is acceptable temporarily, not the final world setting or a required final Adventure entry location. Earlier direct matched-camera transition to the fishing introduction is superseded as a design assumption. Story, setting, final backdrop and entry handoff need design.
- Living mode presentation, coordinated music and seven scroll destinations remain required. Mods continues to mean player-installed modifications.
- User confirmed the initial static preview matched the described output, then clarified the intended composition. That confirms the preview display, not approval of the visible-ring design as final.
- Next: propose a small spatial-motion/scroll study with exact file changes. Do not polish the obsolete visible ring.

## Centered viewer and neighboring hints (2026-12-09; supersedes outside-view composition)

User explicitly confirms the viewer is at the ground-plane circle's center, with the three mode positions surrounding them at the inscribed triangle vertices, 120 degrees apart. Eye height is above the ground-plane center. Look outward at the selected position, not down at all three modes. Camera remains fixed for the approved object-rotation experiment; representations move along circular arcs, not triangle edges. Background stays fixed. Selected mode dominates; partial neighboring representations should peek at view edges to suggest rotation. Do not frame all three modes fully at once. Edge-hint framing remains to be implemented/visually verified after camera correction; do not claim a centered camera alone achieves it.

## Edge-hint framing experiment (2026-12-09)

User accepted centered viewpoint as matching perfectly. Preserve camera and true three-point orbit. This study uses explicitly separate presentation copies of temporary Tower/Crypt forms near view edges; these copies are not additional modes or changes to triangle spacing. Copies respond to actual orbit angle, recede/scale down toward the real form's forward view, and disappear toward the rear. Adventure has no copy or standalone object. This is a framing approximation, not a proven seamless handoff or final art solution. Visual acceptance pending; adjust or remove proxies if distracting.


## Current panorama study and later direction (2026-12-09)

For the current working preview, this supersedes the earlier object-orbit/edge-copy mechanism descriptions. Separate representations were replaced with a PanoramaSkyMaterial background and camera turns. This is a presentation study, not proof of final 3D geometry, accessible routes, seamless mode entry or settled world design.

Current working framing: FOV 70 degrees; Adventure/Tower/Crypt headings [-64.5206527709961,145.134994506836,36.2613639831543]; Tower-only upward pitch 5 degrees, returning to level for other modes. Josh accepted Tower headroom as sufficient for now. Heading moved to lower foreground; placement remains flexible. Calibration instruction hidden, right-click calibration retained. Existing scroll still exposes inactive destinations.

Quality debt: panorama is 1774x887 and imports without resolution reduction. Higher-quality source art is needed; no claim that resolution alone explains all apparent stretching. Tower crossing/access readability and minor Crypt approach alignment remain unresolved. Keep these separate from camera framing. No new artwork approved by this note.

Post-demo visual direction: settlement should become a city rather than a village; Tower should reach through and beyond clouds. Future walkable-menu entry should include looking upward to reveal that scale before entering. Walkable menu and this larger-world redesign remain post-demo.

Proposed next slice, not implementation authorization: keyboard access to the scroll and explicit mode confirmation. Agree bindings, focus ownership, unavailable destinations and mode-entry/return behavior before coding. Do not silently add panel systems, run persistence or mod loading.


## Implemented prototype entry/return slice (2026-12-09)

This dated implementation record supersedes conflicting planning-only, keyboard-scroll-pending and entry/return-pending statements above; it does not settle remaining presentation, panel or persistence requirements.

- Tab animates scroll opening/closing; dragging remains supported. Escape closes the scroll or dismisses the entry prompt. Scroll destinations remain inactive.
- Enter/keypad Enter requests entry to the selected mode through an explicit Enter/Cancel confirmation. Entry starts a fresh prototype session with no saved progress.
- The menu-owned menu_mode_host.gd uses an isolated SubViewport for the existing Adventure introduction, Tower/Spire prototype or Crypt route-debug scene. Standalone mode scene files remain unchanged by this integration; the project main scene is not changed.
- Return to menu button/F10 opens a discard confirmation while hosted viewport processing/input is disabled. Resume restores the session. Discard and return frees it and restores the same menu selection/camera framing with the scroll closed. This limited pause is not the complete M9 pause/settings feature.
- Josh manually confirmed the entry/Resume/discard-return/fresh-reentry round trip for all three modes; Adventure entry Cancel also passed. All 75 scripts validated cleanly and the three-second windowless menu startup passed with exit 0 and zero errors/warnings. Startup alone did not test these interactions.

M9 remains in progress. Living artwork, coordinated music, functional scroll destinations, basic settings and agreed save/load remain unfinished. No run persistence, mod loading, final-art acceptance or final main-scene promotion is implied.
