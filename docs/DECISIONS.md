# DECISIONS

Running log of project decisions. Newest at the bottom of each section.

## Drift from the Master Prompt (v1.0)

| ID | Master prompt said | What we did instead | Why | Date |
|---|---|---|---|---|
| D-001 | Section 7: Godot standard build, NOT .NET, GDScript only | Godot .NET (Mono) build installed. SDKs 8.0.428 and 10.0.401. Game code stays statically typed GDScript. | The Godot-MCP addon is written in C#, so the editor must be the .NET build. | 2026-12-07 |
| D-002 | Not covered | Godot-MCP addon 0.45.1 installed in addons/godot_mcp and committed (5e5a507). The AI assistant connects over HTTPS and can read and edit the project. | Lets the mentor inspect scenes, validate scripts, and run the game for error logs. | 2026-12-07 |
| D-003 | Section 7: .gitignore ignores .godot only | Also ignore MCP client config files, .ai-game-dev/ and .claude/ (commits d92e5fc, 2ebdf81). | These folders are written by the addon (for example code snippets and agent skill files) and may hold local settings or credentials. Not game content. | 2026-12-07 |

## Working rules

- D-004: The AI mentor makes NO write to the project (scenes, scripts, settings, files) without an explicit "yes" to a stated change. Read-only checks are allowed.
- D-005: A legacy "godot-ai" plugin (v4.5.2) was tried and removed (commit 002f03a reverted). Only godot_mcp is enabled in Project Settings > Plugins.
- D-006: Blank scene node_3d.tscn deleted. Main scene is res://scenes/m1/playground.tscn.
- D-007: Movement input actions: move_forward (W, Up), move_back (S, Down), move_left (A, Left), move_right (D, Right). Gamepad bindings come later.
- D-008: The M2 test room is a 5x5 grid. The roughly 8x8 corridor/room size is revisited when we map the actual floors for each mode.
- D-009: The dungeon map is data, not scene nodes. A text layout in scripts/m2/dungeon_layout.gd is turned into floor, ceiling and walls at runtime by dungeon_room.gd.
- D-010: Added input actions turn_left (Q) and turn_right (E). Movement is one cell per step with a tween, and input is ignored while a move is playing. Gamepad bindings come later.
- D-011: The M2 HUD (scripts/m2/dungeon_hud.gd) is built in code, not as a scene, for now. It can become a scene when it grows.

- D-012: Combat rhythm is matching-only. The wheel highlights one action tile, and playing the matching action gives a bonus. There is no real-time timing, except possibly for select bosses.
- D-013: The Crypt wheel tiles are Strike, Guard, Item, Order and Hand. Flee exists only in the Spire. The wheel advances after every action, including enemy actions (assumed, not yet confirmed).
- D-014: The match bonus is a flat 1.5 multiplier on damage, block and heal. It is a configurable placeholder. Basic actions are Strike = 5 damage and Guard = 4 block, also placeholders.
- D-015: Deck rules. Hand maximum and starting size is 3, and there is no exhaust. A played card goes to the discard pile and the hand refills automatically. If the hand overflows, the player must discard either the new card or a card from the hand. Cycling a card costs a tile. A disabled card stays in the deck and cannot be played for the rest of the battle.
- D-016: Turn order. Each living unit gets one tile per round, sorted by speed (highest first). Ties are broken by roster order. Speed changes apply from the next round. Dead units are skipped.
- D-017: Enemy actions are telegraphed. For now an enemy cycles through its actions in order. Smarter enemy decisions are deferred. There is one placeholder enemy, tier "light" (24 HP, speed 6, Claw 6 damage, Brace 5 block).
- D-018: Card triggers and conditions are ignored for now. The effects draw, disable_card and add_curse report "unsupported" until they are built.
- D-019: All combat randomness (shuffles, drops) comes from a seed, so a fight can be replayed exactly. The debug scene lets you type the seed.

## Later ideas

- Camera shake and a sound effect when the player bumps into a wall. Needs a bumped signal on GridPlayer, since a blocked step is currently silent.
- A map check that every row of a DungeonLayout has the same length, so a hand-edited map cannot cause an index error.
- Deferred from M4: card triggers and conditions (the effect runner ignores them).
- Deferred from M4: the draw, disable_card and add_curse effects, which currently report unsupported.
- Deferred from M4: how long a disabled card stays disabled (counter or duration, configurable).
- Deferred from M4: smarter enemy decisions. Enemies cycle through their actions in order for now.
- Deferred from M4: the Item, Order, Hand and Flee wheel actions. Only Strike and Guard have buttons in the debug scene.
- Deferred from M4: tile tags and match bonuses for enemy actions, so enemies can also match the wheel.
- Deferred from M4: more than one enemy and more than one party member in the debug scene. The session already accepts lists.
- Deferred from M4: after a forced discard the hand stays short until the next play. Decide whether it should refill at once.
- To confirm: the wheel advancing after enemy actions (D-013) was assumed and has not been confirmed by the design.
- Character ideas (working list, names not final): Heavy Knight, Samurai, Saint, Lovestruck Prince and Noble King. They would sit alongside the Gravewarden (demo character) and the planned Fisherman. Playstyles, cards and stats are not designed yet.
- Inspiration: Let It Die, for how its floors are structured and made. Which parts we borrow is undecided. Study it before the seeded floor generator work.

## Open decisions (from Master Prompt section 10)

- Triggers for switching perspectives, and exact Crypt rules for entering Perspective A.
- Shared systems: inventory, currency, stats, which items transfer between modes.
- Combat layout: Persona-style wheel vs simpler list layout (Perspective B).
- Game title, final character names, pet-fish system details.
- Multiplayer design (co-op vs PvP) and Steam Workshop approach.
## M5 inventory decisions (2026-12-08)

- D-020: Inventory grid dimensions are configurable; the debug prototype uses 6 x 4 cells. Item definitions extend ContentData and describe occupied cells. Rectangles and L-shapes are supported, with 90-degree rotation.
- D-021: Every placed copy has a unique instance ID and separate origin/rotation; copies may share a definition. All occupied cells must be in bounds and may not overlap other items. Invalid adds/moves/rotations preserve existing state. Full inventory rejects a new placement without deleting stored items.
- D-022: M5 interface is a standalone debug scene. Left mouse drags; R rotates the preview, snapping its bounding-box anchor to the cursor; Escape cancels. Green/red previews show validity. Original placement is committed only on a valid drop. Reset and Add 1-cell item are debug controls.
- D-023: M5 scope is storage and placement. Stacking, item bonuses, merging and combat use are deferred. Save/load and cross-mode transfer are not implemented. Debug definitions are in-memory placeholders, not new registry content.

## M6 Crypt route decisions (2026-12-08)

- D-024: M6 uses progressively revealed, non-reconnecting three-option forks. Selecting a room closes the other options; completing it reveals only the selected path's next fork. No backtracking or full future-tree display.
- D-025: Seed and chosen route key determine forks for unchanged generation rules and engine behavior. Room types and nonnegative weights are configurable; defaults are monster, trap, mystery, shop and event with equal placeholder weights. Repeated types within a fork are allowed. Active runs privately copy their rules.
- D-026: A segment defaults to ten completed rooms, then its counter advances without ending the run. Segment length is configurable. This is prototype progression, not finalized floor structure; Josh explicitly chose to revisit floor structure after the demo. This defers the earlier floor-inspiration study for structural design until that review.
- D-027: M6 delivers standalone map generation/navigation with debug room completion only. Combat/shop/event/trap effects, rewards, run-loss handling, perspective switching, persistence and cross-mode transfer remain deferred. The UI shows the current fork and latest 30 completed rooms; full route history stays in memory. Long-run history/key growth is not stress-tested. No new registry content or main-scene changes.

## M7 Spire prototype decisions (2026-12-08)

- D-028: M7 delivers a seeded, data-driven single-floor prototype with configurable floor definitions, a generator and independent validator. Defaults use six rooms and three encounters. Floor resources are registered separately from collectible items; enemy and dedicated loot-table references are validated. Prototype geometry is not final floor structure; the post-demo structure review remains deferred.
- D-029: Entering an uncleared encounter starts a real Spire CombatSession and pauses exploration. The same player instance carries HP between encounters; temporary block resets on encounter entry. Victory clears the encounter and records one seeded loot ID once. Cleared-cell revisits do not restart combat or award duplicate loot. Defeat awards no clear/reward and blocks exploration until restart.
- D-030: The blue marker activates an in-memory checkpoint. Return preserves the generated floor, HP, cleared encounters and recorded loot; it is unavailable in combat or after defeat. Relocation waits for an existing movement/turn tween to finish. Same-seed restart resets progress and HP. No disk save/load, cross-mode transfer or multi-floor progression is included.
- D-031: The standalone Spire scene reuses M2 exploration and the existing combat debug UI through an adapter. Continue is outcome-gated; the main scene remains unchanged. The 60-HP Warden, registered-card deck and enemy/loot choices are placeholders. Loot IDs are results only, not inventory placement or bonuses. Flee and other previously deferred combat actions/features remain unimplemented; manual test success does not finalize balance or those design decisions.

## M8 Adventure introduction and demo scope (2026-12-09)

- D-032: Josh replaced the playable Adventure demo requirement with a small walkable fishing introduction. The player can enter and approach a fishing character, but cannot fish or play Adventure combat. Auto-battler, clear-area gate, equipment/gem gameplay, playable fishing, crafting and pet buffs move to post-demo. This intentionally supersedes the original M8 roadmap requirement.
- D-033: The demo uses only a conventional non-walkable mode-selection main menu. Selecting Adventure will lead to its walkable introduction area. A walkable menu hub and menu-style switching are post-demo. M9 retains transitions, pause, basic settings and save/load; detailed scope remains to be approved after M8 closes.
- D-034: M8 uses a standalone first-person grid shoreline, reusing the existing GridPlayer/camera without modifying M2 or the main scene. The placeholder character, rod, line and bobbing float introduce fishing visually. No dialogue, catches, rewards, persistence or character identity is established. Geometry and presentation are placeholders.

## M9 polished menu direction (2026-12-09)

- D-035: Josh requests a polished non-walkable three-mode wheel, superseding the assistant's basic-button M9.1 proposal. Tower/Spire and Crypt use sprites; Adventure supplies the background that unblurs into its introduction. Lingering activates dynamic mode artwork/background events. Exact implementation and Tower/Spire display naming remain open.
- D-036: Mode music forms one composition: Tower angelic operatic vocals and some violin; Crypt piano and violin plucks; Adventure drums. Synchronized-layer blending is the proposed technical approach, not yet implemented.
- D-037: A secondary scroll panel unfurls left-to-right from the left screen edge and contains Settings, Exit, codex/glossary, Stats, Mods, Quests and Inventory. The Wayfarer's Folio is a proposed codex name, not finalized.
- D-038: Mods means player-installed game modifications. A menu destination does not authorize or implement executable mod loading, Workshop integration or a complete mod ecosystem. Define demo functionality and safety boundaries separately.
- D-039: docs/M9-menu-design.md records requirements separately from assistant proposals/open decisions. Pause/settings/save-load remain M9 goals; underlying quest/progression/inventory/mod systems are not implicitly expanded by adding panels. Exact implementation edits, launches, commits and pushes require separate approval.

## M9 composition clarification (2026-12-09)

- D-040: Closed scroll exposes only its left-edge handle; pulling right unfurls paper and reveals options with a writing-like effect. Revealed options glow softly on hover. This supersedes click-only opening as the assumed interaction and the expanded-panel default. Keyboard equivalent remains open.
- D-041: Mode carousel has no visible wheel. A horizontal circle and inscribed equilateral triangle define three spatial positions only. Tower/Crypt are 3D representations; Adventure occupies the third selection position as the world backdrop. Camera-versus-object rotation remains open. Supersedes the flat visible-ring composition.
- D-042: Adventure backdrop represents the wider world, not necessarily M8's fishing introduction. Shoreline may remain temporary. Final story/setting/backdrop and mode-entry handoff remain open; a matched transition into the fishing scene is not a requirement.

- D-043 (2026-12-09): User confirms camera/viewer at circle center, modes surrounding them at three 120-degree triangle vertices. Selected mode dominates outward view; partial neighboring representations at screen edges hint rotation. No visible circle/triangle and no attempt to show all three fully. Camera-center correction precedes edge-hint framing; current fixed-camera object rotation remains a study.

## Demo contract and legacy closeout (2026-12-14)

- D-044: Josh approved D00 (docs/demo-plan/D00-DEMO-CONTRACT.md) with "approve all". Every proposed default for Q03a, Q04a, Q06a and Q09–Q22 is adopted without override. Highlights: Tower crash recovery autosaves at each room entry and after each combat turn; a Tower shuffle regenerates floors but keeps owned cards, relics and items, with HP reset to full; 3 one-cell consumable slots used via Item; Crypt content is 5 events, 5 mysteries, 1 shop (5 stock variants), 4 enemy types and 1 boss; no cutscene; invite-only Steam Playtest first; 1080p high at ≥100 FPS average on Josh's rig; Order greyed out, Flee in Tower only; corrupt saves keep the last valid checkpoint. Later changes need a new decision ID.
- D-045: C0 closed. Josh passed the consolidated manual check (supporting panels readability/mouse/wheel/physical Escape/Close, resize and recenter, Tower pause → Settings → Escape → Resume). M9 is closed with carries as listed in docs/demo-plan/C0-EVIDENCE-MATRIX.md; M10 is retired into D04/D07/D10/D11. Validation model going forward: CI is the automated gate and Josh runs one manual pass per milestone (D00 Q20).

## D01 state and persistence contracts (2026-12-14)

Josh accepted D01 on 2026-12-14; the entries below are decided. Details: docs/demo-plan/D01-STATE-CONTRACTS.md.

- D-046: Each run-related record is its own file under user://saves (profile, tower, tower_checkpoint, tower_recovery, crypt_run). All use one envelope (`resolut-save`, schema 1, kind, revision, payload) and share an atomic write: stage to .tmp, verify, rotate the previous valid file to .bak, rename. Newer schemas are never read or overwritten. Invalid files are renamed to `.invalid-N` only when the player picks a recovery-screen option; saves are never deleted. settings.cfg stays separate and unchanged.
- D-047: Tower uses a `commit` counter raised on every tower.json write (new run, checkpoint, clean end, restore). "Resume interrupted run" is offered only when the recovery snapshot's seed and commit match tower.json, so a recovery snapshot can never bypass a shuffle. Clean exit, death and abandon each commit in one atomic write; on death this happens before the defeat screen.
- D-048: tower_checkpoint.json holds the home-base state at run start and the post-boss teleporter state once activated. When tower.json is invalid, the recovery screen offers the newer of tower.json.bak and the checkpoint.
- D-049: Crypt autosaves its active run at every room entry and on Save and quit, so a crash resumes like a normal Continue; Crypt has no separate recovery record. A finished, failed or abandoned run is marked `ended` rather than deleted.
- D-050: The Tower inventory belongs to the continuing Tower state, not the profile. A Crypt run starts with an empty inventory and consumable strip and only the profile's cards and relics, frozen at entry (confirmed by Josh 2026-12-14, as is one active Crypt run at a time). All 10 Tower floor identities (seed + floor index + shuffle epoch → layout seed) are assigned at run start, so map fragments never reveal geometry that can change without a shuffle.
- D-051: The M9 prototype user://run_save.json is not migrated. D08 leaves it untouched and stops writing it. settings.cfg v1 is migrated key by key when D07 adds settings. Economy, upgrade and repair hooks are reserved fields that schema 1 requires to be null. Durability became live data under D-052.
- D-052 (Josh-directed 2026-12-14): This amends D00 Q04a for death. On Tower death the player loses every item picked up during the current run, in both the grid and the consumable strip. Items the player entered the run with are kept, but each loses durability: `DEATH_DURABILITY_PENALTY_FRACTION`, a placeholder 50% of max (balance TBD), with a minimum of 0. Each item records an origin `{run_id, floor_index}`, and the Tower run id changes at every shuffle. Durability is real data in schema 1, no longer a null hook. Abandon follows the death rule. "Save and quit" keeps everything wherever you quit (confirmed), and its pickups become entered-with items for the next climb. Confirmed: since repairs stay deferred, durability only goes down in the demo; an item at 0 durability stays equipped but its stat bonus is disabled until repaired after the demo. Profile cards and relics are untouched by every end path.
- D-053 (Josh-directed 2026-12-14): The 3 consumable slots are a separate 3-slot record, not cells of the 8 × 9 inventory. The HUD shows them as a strip at the bottom-left of the screen (D03 data, D07 presentation). Grid and strip share one item instance-id space.

## D04 style decision (2026-12-14)

- D-055 (D-054 is unused; this ID skipped ahead to avoid a clash with D01): Josh chose D04 Direction A, "Moonlit Pixel": moody pixel art focused on luminescence, keeping the pixel texture of a-benchmark.jpg. The menu uses b-menu.jpg's composition (tiered tower on a hill, stairs to the arched door, broken arch at left, crypt mausoleum at lower right) in A's pixel texture with darker stone. Particles and glows use green, purple and orange. docs/demo-plan/media/d04/a2-menu.jpg is the current menu target; a-menu/b-menu are history. B and C are retired. Mood references stay in Drive and are described in words only (public repo). Next: an in-engine pixel benchmark at the 640×360 integer-scaled base, measured against Q13, with a hand-cleanup/palette-quantization pass before any still becomes a sprite. See docs/demo-plan/D04-STYLE-GATE.md. Josh accepted a2-menu as "perfect"; revisit the tower's scale after the demo so it reads larger.

## D02 untimed combat and action wheel (2026-12-14)

Josh accepted D02 on 2026-12-14 after a passing manual check. Details: docs/demo-plan/D02-COMBAT-WHEEL.md. He confirmed the placeholder consumable values for now and deferring Grave Dirt's disable_card. The other defaults (Flee always succeeds, no fleeing from bosses, a fled encounter restarts fresh, overflow discard at the start of the next turn) stand unless he overrides them.

- D-056: Player input goes through CombatWheelController. Each input returns ok or a named reason with a plain-language message. Disabled actions stay visible and show why.
- D-057: Combat is untimed. Nothing advances until the player acts or the presentation finishes an animation. Input is blocked while an action resolves and while paused (Settings open); pausing keeps the current menu or target step.
- D-058: Wheel actions are Strike, Guard, Item, Order, Hand and Flee. Order is always disabled with "No companions." Cycling a card lives in the Hand menu and costs the turn.
- D-059: Flee is Tower-only and ends the fight as `fled` with the encounter's rewards forfeited. The encounter stays uncleared and the run continues. Flee is rejected in the Crypt and against bosses.
- D-060: Item uses one consumable from the D01 3-slot strip and removes it when the action commits (not when the menu opens). Effects come from a placeholder catalog (Minor Tonic heal 12, Smoke Vial block 8, Ember Flask damage 8) until D03 adds item content. Item actions match the ITEM tile.
- D-061: Damage from Strike, cards and items asks for a target when two or more enemies are alive; with one, it is chosen automatically. Block and heal always target the user.
- D-062: Enemy telegraphs are exposed as data (`enemy_intents()`). Enemies act one at a time, each as its own resolution step, so the player can follow what happened.

## D03 stats, equipment and bounded inventory (2026-12-14)

Josh accepted D03 on 2026-12-14 after a passing manual check (all 12 steps). Details are in docs/demo-plan/D03-INVENTORY.md. The proposed defaults for the seven open questions stand (rectangles only; placeholder formulas and 5/5/5 base, balanced in D05; Luck feeds only the unused crit; attributes floor at 0; out-of-grid drops snap back; starter kit tuned in D05; Flee 50% + 3%/Agility above 5, clamped 10–90%, no extra failure cost) unless he overrides them.

- D-063: Demo items are rectangles (`size`), which matches the D01 record (`cell` + `size`) with no schema change. Rotating swaps width and height. Other shapes (L, T and so on) are deferred.
- D-064: Base attributes are fixed at 5/5/5 in the demo (no upgrades). Placeholder formulas: max HP = 40 + 4×Endurance, speed = 3 + Agility, crit = 1%×Luck. Totals below 0 count as 0. Base values reproduce the old 60 HP / speed 8.
- D-065: Luck's crit chance is carried into combat but unused until a later milestone adds crits.
- D-066: Stats are recomputed from the grid on every read. Placing an item equips it and removing it unequips it. An item at 0 durability stays equipped but gives no bonus.
- D-067: Combat reads stats only through `Loadout.make_combatant()` (derived values). It never sees attributes or items.
- D-068: The Aquarium slot is UI-only. It rejects everything with "The Aquarium slot has no function in this demo." and stores no data.
- D-069: The Tower state owns the loadout, and the starter kit (4 items, 3 consumables) is Tower-only. A Crypt run starts empty. The death rule recomputes stats. The Spire run is wired to the loadout in D08, not here.
- D-070: Edits return a named reason and change nothing when rejected. In the demo, dropping an item outside the grid snaps it back, and there is no discard.
- D-071: Flee is a chance, not a guarantee (Josh). Numbers (default, accepted with D03): 50% + 3% per Agility above 5, clamped to 10–90%, rolled with an RNG seeded from the fight seed. A failure uses the turn (enemies act) and logs "Flee failed (NN%)". Success is unchanged from D-059. It stays Tower-only and is never allowed against bosses. The wheel shows the chance.

## D04 benchmark acceptance (2026-12-14)

- D-072 (Josh, 2026-12-14): The original quantized Moonlit Pixel art set is kept as the benchmark look; the crisp variant (`pixelize.py --crisp`) is retained only as a pipeline option, not the default. Q13 passes for combat on Josh's rig: 2560×1440 exclusive fullscreen ×4, avg 3178 fps, 1% low 868 fps, worst 4.03 ms, exact 1:1. F11 and the monitor-sized preset use exclusive fullscreen, because Windows' plain fullscreen leaves a 1-px gap that breaks integer scaling.

## D05 ten-floor Turris Deorum loop (proposed 2026-12-14)

Proposed in PR `d05/tower-loop`; waiting on Josh's manual check. Details: docs/demo-plan/D05-TOWER-LOOP.md.

- D-073: The Tower loop runs in its own placeholder preview scene (scenes/tower/tower_loop.tscn). It is a top-down grid map with a side panel and the D02 combat panel as an overlay. It saves to `user://d05_tower_preview/` until D08 wires it into the menu and `user://saves/`. D07 replaces the visuals. The main scene, menu, Spire and Crypt code are untouched.
- D-074: Floors are generated from `(floor index, layout seed)`. The layout seed is the D-050 floor identity from TowerState. The map is a region grid with one room per region, a random spanning tree plus 1–2 loops, and L-shaped corridors. Hard bounds: 33×25 cells, 6–12 rooms, 5 insects, 3 hazards, 2 events, 1 secret. A validator checks every floor and the generator retries up to 8 times. The 200-floor seed set needed 0 retries.
- D-075: Every walkable cell belongs to one area (room, corridor or secret alcove). Entering an area reveals it and is the Q03a "room entry". Reveals live in TowerState `revealed_rooms` and are dropped on shuffle.
- D-076: On floors 1–9 a lever turns the slope into stairs, and the stairs heal 35% of max HP. Floor 10 has no stairs: you arrive at full HP, the boss sits in the farthest room, and beating her opens the portal on her cell. Stepping in sets checkpoint 10 (D-048).
- D-077: The counted features are 2 hazards (spikes −3 HP; ember vent −5 HP on alternate steps), 3 events (shrine +20 HP, supply cache Minor Tonic, map fragment that reveals the next floor) and 1 secret (a cracked wall opened with Search/F, hiding an alcove with an Ember Flask). Every hazard has a hazard-free bypass. Pickups are tagged with the current climb (D-052).
- D-078: There are 3 insects (Mana Mite, Shell Beetle, Glass Wasp) plus the Brood Matron boss. They are defined in code (no content .tres) with placeholder stats. Their only states are idle, patrol, chase and return. Chase ends at sense + 3 distance or 8 cells from home. There is no stalking or calling for help, and insects never flee. A fled insect returns home and ignores the player for 4 steps. Insects never use stairs or the lever.
- D-079: A Tower fight is recovered by replaying its journal: seed, starting HP and strip, and every accepted input, checked against the log hash. Snapshots are taken only at turn boundaries. Cards are ordered by text id, because Godot's StringName sort is by memory address and could reorder the deck between launches.
- D-080: D01 recovery snapshots gain `floor` (null or the floor runtime object). `SaveCoordinator.start_new_tower` takes a `prepare` callback so the starter kit is in the first tower.json. `autosave_tower` takes `floor_state`, and `tower_launch_choice` returns `floor`. The schema version stays 1 because no release saves exist.
- D-081: Autosaves happen on entering a new area (including floor arrival), at every combat turn boundary, and after each fight. Steps inside an area are not saved, so a crash resumes at the last of those points. Closing the window or killing the process counts as a crash. Only Quit to menu is a clean exit. Death and abandon are committed before the defeat text shows.
- D-082: Placeholder balance: starter kit 72 HP, Mite 14 HP, Beetle 24 HP, Wasp 12 HP, Matron 46 HP (Lash 6 / Carapace 6 / Rend 9), and 2/3/1 insects on floors 1–4 / 5–9 / 10. Flee is allowed except against the boss.
- D-083: "Completable from the starter kit" means the md05 bot finishes all 10 floors, the boss and the portal on every seed in 1001–1020. Pickups are switched off, events and secrets are ignored, and the bot never flees.
