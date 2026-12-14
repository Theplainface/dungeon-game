# Game Design Manuscript

> Converted from `Game_Design_Manuscript_v0_3.docx` (Google Drive › Game Creation). The Word file is the editable source; regenerate this copy when the Word file changes.

Prepared December 13, 2026 • Revision 0.3 • incorporates Josh’s December 13, 11:52 PM clarifications

# Revision decision summary

Latest additions (0.3): exact Tower interruption recovery; shuffle on intentional quit/death/abandonment; Tower-only card/relic unlocks; Crypt owned-before-entry collection only; equipment activates through grid placement; eight columns/nine rows; 30–60 minutes for the whole demo; each Crypt floor has multiple pathways and a terminal fork.

Authoritative update: the latest chat answers override conflicting questionnaire statements. These are planning decisions, not claims that code already implements them.

Only Tower and Crypt are gameplay modes. Adventure remains present but non-interactable; its level-20 interaction unlock is outside this demo.

Tower home base does not count: there are ten gameplay floors above it. Tower persistence and Crypt saved-run continuity are separate policies.

Tower saves are crash-recovery backups at a post-boss teleporter. Crypt supports saving an active run. Only cards and relics carry across Crypt runs; other temporary state must not become permanent simply because a run was saved.

Combat stays untimed for the demo. The five-second timer is deferred, not a blocking design question.

Inventory is 8×9 cells, with fitting, context-appropriate variable footprints. Aquarium slot is nonfunctional in this demo.

Menu uses black background and dynamic sprites moving on hidden circle/wheel/triangle guides. The circle and triangle must not be visible artwork.

Economy/upgrade/repair/durability workshop is after this demo version; reserve plug-in contracts/hooks, not speculative complete systems.

Existing effort estimates are inherited, not recalibrated. Timer removal and hook-only future systems narrow work, but remaining persistence and content contracts still prevent a reliable new forecast.

# Brief game summary

Working title candidate: Resolut. This is a dark-fantasy, replay-focused dungeon game combining first-person grid exploration, card-and-action-wheel combat, and spatial inventory decisions. Its modes contrast the claustrophobic ascent of Turris Deorum with a branching Crypt gauntlet and a quieter Adventure world tied to later fishing. Art direction, replayability and sound are the leading differentiators. \[S1: A2–A3, E1–E2, F1, G; S2\]

The confirmed playable demo modes are Tower and Crypt, with one Gravewarden and at least five cards. Tower has ten gameplay floors above a separate home base; Crypt has ten multi-path floors, each ending at a fork. Adventure remains visible/present but non-interactable, with its level-20 unlock outside the demo. Combat stays untimed; Inventory is 8×9 cells and Aquarium is inactive. Windows, English and keyboard/mouse remain the current target. \[S1; S9\]

The full vision extends beyond the demo: a shifting 111-floor Tower in the historical plan, more characters and cards/items, later fishing and an Aquarium puzzle, expanded Adventure, crafting, richer stores/events and optional future online/mod systems. Those ideas are preserved below, not silently added to the demo. \[S1: T; S2; Q17\]

# 1. How to read this manuscript

- Requested: a direct current questionnaire answer. It is design intent, not proof of implementation.

- Prototype: behavior evidenced by the prior session. It may now be superseded as a design target.

- Proposed: a practical default chosen for this draft where delegated or necessary; requires the relevant approval before implementation.

- Open: missing or conflicting rules. Shared question IDs Q01–Q22 appear in both deliverables.

- Later vision: historical or current future direction deliberately excluded from the bounded demo.

This manuscript describes every aspect recoverable from the supplied answers, historical master/roadmap, and session evidence. It does not invent an unwritten story, invent the remaining equipment/consumable rules, identify every embedded reference image by guesswork, or certify unseen repository changes. No current repository or local engine audit was performed for this planning task.

# 2. Product identity and design pillars

- Visual identity: finished-looking staging, sprites, animation, lighting and interface are required even where a visibly staged interaction is unavailable. Low fidelity is not the intended meaning of technical demo. \[S1: K1–K2, J1\]

- Replay through variation: procedural rooms/routes should make subsequent attempts meaningfully different. The demo need not use unlock rewards or random drops to create that replay value. \[S1: E3, F2, H3–H4\]

- Weight and unease: movement and selection should sound substantial; world ambience should be eerie. Mystery is deliberate, not missing interaction feedback. \[S1: K3, M2–M3\]

- Meaningful decisions: deliberate combat, inventory arrangement and substantial stat commitments should matter. The five-second idea is deferred; the demo will finish with untimed decisions. Future timer discussion must not expand this demo. \[S1: D1–D3, I1; Q05\]

Historical influences are Slay the Spire for loop/deck/map, Underkeep for dungeon view and map, Let It Die for floor structure/crafting inspiration, Persona for combat layout and selection, PostKnight for an earlier Adventure direction, and DungeonBound for art/inventory/stat ideas. The historical retro PS1/CRT and pixel-sprite direction is context, not a resolved rendering specification after the new fidelity brief. Use original implementation and assets, not copied layouts/art/samples. \[S1: K1; S2\]

# 3. Release audience and scope

The immediate validation target is invite-only, with feedback from at least ten people. Both a public Steam page and a public playable demo remain desired later, with lower priority on the page until the demo works. Their sequence needs Q11 rather than a silent assumption that invite-only means public. No account is currently reported onboarded to Steamworks. \[S1: A1/A4/A5, Q1–Q5\]

| Area | Demo target | Later or unresolved |
|----|----|----|
| Character | One starter Gravewarden, at least five cards | Additional roster and full character card catalogs |
| Tower | Ten gameplay floors above the separate base, procedural variation, final boss/portal | Remaining floors, stores/crafting, economy/repair/upgrade workshop after the demo |
| Crypt | Ten multi-path floors, terminal fork at each floor end; fixed pre-entry collection. | Expanded variation and later rewards; no card/relic unlocks in Crypt. |
| Adventure | Non-interactable scene with polished fisherman; level-20 interaction is unavailable | First rod/interaction after floor 20; broader systems Q17 |
| Platform/input | Windows, English, keyboard/mouse | Other OS, controller, touch, localization, Cloud/transfer |
| Progression/rewards | Starter kit must finish; no required demo drops/unlocks | Tower continuing state and Crypt cards/relics-only new-run carryover; death/quit edges still open |

# 4. World, setting and story

The latest visual/world proposal is a continent forsaken to eternal night through the gods’ wrath. Moonlight is a mode-selection emphasis motif. These are user-authored ideas to preserve, while J4 still treats names and world facts as undecided; do not write an entire theology or fixed plot around them yet. \[S1: K3, J1/J4\]

Turris Deorum is the latest Tower name. It should feel immense in the larger world, with the older full vision describing a city-scale Tower extending into/beyond clouds. That ambition need not force a full city build into the demo. A future old man outside the Tower is emaciated, erratic and speaks in tongues; the fishing man is a different described figure, not automatically the same NPC. A spirit guide later anchors Tower first-floor services. Their names, identities and narrative connections remain open. \[S1: C1–C2, E1; S4\]

Tone permits mature themes, but violence/gore should be purposeful rather than an imitation of Mortal Kombat fatalities. The demo may withhold premise and motivation; that does not remove the need for controls, rules, item/card/enemy text, tutorial and ending copy. Limited vocalization rather than full voiced dialogue is requested. \[S1: J1–J5\]

# 5. Perspectives and player journey

Perspective A is first-person grid exploration; B is the encounter/action-wheel view; C is a branching Crypt route screen. The historical Adventure top-down wave-survival/auto-battler perspective is a later concept, not the current demo plan. Exact transitions and full-game perspective switches remain data/state contracts rather than arbitrary scene jumps. \[S2; S1: E2, F2, G\]

Demo journey: startup to the approved mode menu; select a mode; confirm the sole starter character; receive concise skippable teaching; play the bounded mode; see a coherent ending; retry, change mode or return. The target is 30–60 minutes for the whole demo, not each mode. Players may retry/switch/skip teaching; an Adventure scene return remains available. Ten Tower gameplay floors plus ten multi-path Crypt floors must be paced against this total rather than treated as independent hour-long experiences. \[S1; S10\]

The full opening cutscene, 3D walkable hub/two-screen arrangement and guide spirit are described with post-demo qualifiers. They are preserved as later direction pending Q10. A menu redesign does not implicitly authorize the hub now. \[S1: C1–C2, L1\]

# 6. Turris Deorum: Tower experience

The demo ascent uses current-style first-person grid movement, confined/claustrophobic spaces and sparse openings. Enemies wander; temperament/stats may influence speed and whether they stalk, flee or call for support. Which behaviors actually ship must be bounded and tested. \[S1: E2, B5\]

Procedural floors and progressive mapping are required. The player reveals geometry while exploring. Hazards, secrets, events, navigation discoveries and map finds provide interest beyond combat. A map fragment may reveal part of a floor higher than the highest checkpointed floor, not necessarily the current floor. How future-floor generation is fixed before a fragment reveals it is a state/seed decision; maps cannot promise nonexistent geometry. \[S1: E3–E4; proposed integrity constraint\]

The home-base/dashboard floor is separate and does not count among the ten gameplay floors. The demo ascends through ten gameplay floors above it. Live stores, economy, upgrade/repair loops and crafting are workshop items after this demo version; technical contracts should leave clean attachment points without building those systems now. Some later floors may be hand-authored. \[S1; S9: Q02/Q08\]

A proposed stairs transition uses an activation lever that changes a smooth/sloped surface into usable stairs. The demo ends at a gameplay-floor-10 boss and a black-void portal. Tower teleporter access is unlocked only after the boss is defeated, and Tower saving is backup-only for crashes. Whether a crash restores the exact interruption or the last boss/teleporter state remains open. The earlier portal GIF must be recovered or resupplied before recreating its specific animation. Health remains part of the loop; a broad durability/repair system is deferred to the workshop, with hooks only for now. \[S1; S9: Q03/Q08\]

Historical full Tower: 111 procedural floors with ancient teleports/checkpoints; a final wish and mythical fishing rod. New rules say floors shift when not checkpointed, rather than automatically staying fixed whenever explored. A checkpoint identity/reroll rule must replace the old persistence assumption explicitly. Normal and permadeath are later Tower difficulty modes; neither supplies an automatic demo death penalty. \[S1: H1, D5; S2; Q04/Q17\]

# 7. Crypt: the branching gauntlet

Crypt is a gauntlet rather than self-paced exploration. A Crypt floor contains multiple pathways; a terminal fork appears at the end of that floor. The earlier three-mouth, hidden-destination brief applies to this ending-fork presentation unless separately changed. The demo has ten such floors, not ten single encounters or bare fork screens. Use finished corridor/route staging, animation, sprites and bounded variation rather than developer debug controls. Internal pathway counts remain a content-budget decision. \[S1: F1–F3; S10\]

Content categories include events, mysteries, shops, combat and bosses. F3 suggests at least five types of each named category except bosses; the count and meaning of shop variants are not settled. Define reusable data-authored situations with materially different choices, not merely recolored identical rooms. That last sentence is an implementation proposal, not an added content quota. \[S1: F3; Q09\]

The latest demo answers remove distinctive persistent Crypt rewards and cross-mode loot exports. Later rewards are skins, emotes, titles, finishers and card augments. Older rune/relic/card-unlock ideas remain historical; they are not current demo rewards. A starter kit must be sufficient without drops, so shops and any gauntlet replenishment need Q08. \[S1: F4–F5, H3\]

Each fresh Crypt run resets its route/world and temporary run state. Only the card/relic collection already owned before entry carries in and persists across runs. Crypt never unlocks cards or relics; those unlocks occur in Tower. Saving/resuming an existing Crypt run must preserve its appropriate temporary state without converting it into new permanent inventory or unlocks. This does not add a demo drop system or require every Tower unlock feature to ship now. \[S9–S10\]

# 8. Adventure, fisherman and Aquarium

Adventure remains present but non-interactable in this demo. The fisherman can be polished in a fishing idle with occasional smoking, but no fishing interaction or related unlock is available. The interaction unlock is level 20, beyond the ten gameplay floors. Player movement/view-only presentation inside the scene is not yet specified; no new gameplay objective is inferred. A menu/exit return remains necessary. \[S1; S9: Q01\]

Future fishing interaction unlocks after Tower floor 20 and the first rod. The older floor-111 mythical rod can be a later upgrade rather than a contradiction, but that reconciliation is proposed, not canon. Seven Adventure locations, an auto-battler, fish for crafting/pet buffs and best-gear objectives remain historical full-vision concepts to revisit before production. \[S1: B4; S2\]

Pocket Aquarium and crafting may be hinted at; the Aquarium slot explicitly has no function in this demo. Historical intent treats Aquarium as a three-dimensional spatial puzzle, not a second 2D inventory. A later fishmonger/legendary-rod gate and fish as puzzle objects are ideas, not implemented services. A single Aquarium inventory slot does not authorize the puzzle subsystem. \[S1: G5/I2; historical design memory, not new approval\]

# 9. Untimed combat architecture and action states

Combat remains the untimed prototype model for this demo. The spur-of-the-moment five-second timer is deferred for reconsideration after the demo is finished. Do not add a countdown, timeout behavior, penalties or timer-specific options/tests. All agreed wheel actions still require actual states, cyclic selection, targets, invalid-action handling, animation sequencing and a theme-appropriate original interface. \[S9: Q05; S1: D2; Q15\]

Historical prototype: one tile per living unit per round ordered by speed, ties by roster order, with speed changes affecting the next round. Actions may manipulate queue order; more turns for faster units and conditional-queue variants are later possibilities. Tile matching supplies tag-based bonuses to card/item/basic actions, while triggers/conditions were initially deferred. These are the existing untimed baseline. Deferring the clock does not automatically settle every separate balance/matching question from D3. \[S2; S4\]

The action wheel and the card hand are distinct. Historical actions are Strike, Guard, Item, Order and Hand, with Flee restricted to Tower. Basic Strike 5, Guard 4 and matching x1.5 damage/block/heal are placeholder values, not the new balance specification. Character-specific tile mismatch, shared tiles and conditional penalties remain older ideas requiring a separate balance decision; they are not justified by a deferred timer. Enemy telegraphs remain a readability requirement. \[S2; Q05/Q15\]

Retain the proven pause invariant: gameplay processing and gameplay input remain disabled while Settings is open; closing Settings returns to the pause dialog; only Resume reactivates the session. Enemy exploration must follow that invariant too. Focus-loss behavior means the window is no longer active, such as Alt-Tab. Proposed default: pause gameplay and attenuate/mute audio until a safe return. This is a draft default, not an already tested feature, and the demo has no combat clock. \[S4; S9: Q05\]

# 10. Cards, decks and character roster

Gravewarden is the only demo character, with at least five cards. The historical identity is a heavy defensive cemetery keeper using block/retaliation, subject to the not-final names/canon statement. At mode start the player still selects the starter character; there is no need to build a second character merely to satisfy the old M10 line. \[S1: D4/H2/J4; S2\]

Historical deck behavior: hand size/start size three; played cards go to discard, refill follows, no exhaust; overflow requires a discard, cycling costs a tile, and disabled cards remain in the deck but are unplayable for the battle. Keep these as the untimed baseline; confirm separately approved action/balance changes before altering them. Card IDs, descriptions, tags, effects, targeting and animation hooks should remain external data. Five card designs/effects are not supplied and should not be invented as approved content. \[S2; S1: D3–D4\]

Later characters/concepts include the fragile mapmaker/Ashen Cartographer, Fisherman, Heavy Knight, Samurai, Saint, Lovestruck Prince and Noble King. Names, kits and stat curves are unfinalized. A historical Cartographer map-reveal bonus is an exploratory balance idea, not a demo requirement. \[S2; historical memory\]

# 11. Endurance, Agility, Luck and backend stats

Endurance, Agility and Luck are the named player-facing upgrade attributes. Commitments should be deliberate and substantial. A richer backend can expose derived health, speed, defense, damage, etc., but exact formulas and upgrade costs/sources remain open. A familiar mapping such as Endurance to survivability and Agility to speed is not canon until approved. \[S1: I1; Q08\]

Historical backend supports caps and modifiers, with Luck having a distinct role and runes potentially raising caps or applying multipliers. These are reusable data/technical ideas, not permission to reintroduce demo drops or robust equipment bonuses. Show only supported current values. The future upgrade earn/spend loop belongs to the post-demo workshop; reserve contracts rather than invent that economy now. \[S2; S1: B5/H3\]

# 12. Inventory, equipment and consumables

Confirmed geometry is eight columns by nine rows (8×9). Placing an equipment item in the inventory grid equips it; a separate equip action/socket is not the intended activation model. Shapes may vary but must fit and make sense for the item, gameplay, theme, design and story. Movement/rotation and removal must keep supported equipment effects consistent. The Aquarium slot has no function in this demo. The earlier three-base-consumables statement still needs a slots/types/uses definition. \[S9–S10\]

The visual brief uses a full-height/right-side character treatment, inventory/equipment storage, and consumables at bottom left, based on the supplied references. The grid is functional equipment space: placement equips an equipment item. Do not invent separate mandatory equip sockets or a second confirmation action. Activation/withdrawal and legal rearrangement must update the supported character data consistently. \[S1: K1; S10\]

Tower owns continuing run state, including items, consumables and cards. Crashes restore the exact interruption; intentional quit, death or abandonment shuffles the Tower. Shuffling does not by itself specify whether an item/stat/profile record is deleted. Across fresh Crypt runs, only cards/relics already owned before entry carry over, and Crypt unlocks neither. An active saved Crypt run may resume temporary state without making it permanent. Future economy/repair/upgrade systems remain workshop items with hooks only. \[S9–S10\]

# 13. Enemies, AI, encounters and difficulty

The initial enemy family is mana-mutated bugs/insects. Difficulty should be approachable without being trivial, scaling through Tower and Crypt. No demo defeat consequence is required, but a reset/retry rule still has to exist; absence of punishment does not define persistence. Later Tower modes are normal and permadeath. \[S1: D5\]

The demo requests enemy AI/bot behavior, with temperament and stats affecting walking speed and possible stalking, fleeing or backup calls in Tower. Build a finite agreed state list and encounter handoff; specify perception, navigation, disengage, collisions, paused behavior and save restoration. This is an engineering checklist, not a demand that every behavior ship. Enemy combat sequencing was deterministic in the prototype; smarter decisions are a separate current design choice. \[S1: B5/E2; S2\]

A floor-10 boss is required as the clear stopping point. Tactical-puzzle bosses and experimentation-focused later bosses are post-demo; this does not remove the need for an interesting but bounded demo boss. Whether each gameplay mode needs its own final boss and how many regular enemy variants exist are open. \[S1: C4/D1/F3; Q16\]

# 14. Rewards, progression and reset matrix

| State category | Known intent | Unresolved rule |
|----|----|----|
| Settings | Remain across sessions/death | Exact options and focus-loss default |
| Cards | Tower-only unlocks. Crypt uses only cards/relics already owned before entry. | Hand/deck reset versus resume details; no Crypt card/relic unlocks. |
| Player stats | Existing/current display and derived-state contracts; future upgrades remain workshop scope. | Tower death/quit reset boundary; no assumption of permanent Crypt run stats. |
| Tower map/floors | Crashes restore exact interrupted state. Intentional quit/death/abandonment shuffles Tower layout. | Shuffle extent, state durability granularity and associated item/stat reset boundaries. |
| Crypt world | An active run may be saved/resumed; a fresh run resets temporary world/state. | Only cards/relics carry across new runs; specify fresh-run versus resume UI. |
| Items | Tower continuing-state ownership; grid placement equips equipment. No general Crypt cross-run item/consumable carryover. | Detailed Tower item/stat reset rules and three-consumable semantics. |
| Demo unlocks/drops | No required new drops/unlocks; Aquarium inactive; starter kit sufficient. | Future shops/upgrades/repair economy is intentionally deferred; hooks only. |
| Future compatibility | No demo-to-full transfer; Cloud later | Whether later demo patches intentionally invalidate saves |

Replay motivation for the demo is variation/alternate routes, not mandatory reward grinding. Character/account records may persist without any unlock economy. Future cosmetics, titles, finishers and augments should be described as later content rather than teaser buttons that imply functional rewards. \[S1: F4–F5/H\]

# 15. Menu composition and living presentation

The panorama is a historical technical study, not the new demo composition. Confirmed presentation is a black background with dynamic mode sprites. A hidden wheel/circle and inscribed triangle define placement and the circular/arc paths the sprites take, returning to the earlier pre-panorama motion concept. Neither guide is drawn, and sprites should not travel along literal triangle edges. Exact prior framing/proxy mechanics must be reviewed rather than guessed. Preserve the requested deceleration, weight, locked-in focus, lighting and audio feedback as separately scoped presentation goals. \[S9: Q07; S1: K3\]

The earlier panorama headings, FOV and Tower pitch are historical study evidence, not binding values for this redesign. Do not show the construction wheel/triangle, assume a new camera viewpoint, or silently reinstate obsolete flat-ring artwork. The 1.5-second dwell-only proposal was never implemented/finalized; any dwell timing now belongs to the approved sprite/audio presentation scope. \[S4; S9: Q07\]

Living presentations can eventually unlock with progression. Ambient events, firefly-like particles, lighting and blur are desired; which fit the black-background demo needs a bounded asset checklist. Selected music fades toward full volume after sufficient hover/dwell; selection itself must never auto-enter a mode unless explicitly changed. Loading/entry transitions are fade-to-black and fade-from-black. \[S1: K4/M2; retained explicit-entry safety proposed\]

# 16. Gameplay UI, Folio and unavailable destinations

Use Underkeep’s view window/map as a reference and Persona-style functional combat hierarchy reinterpreted with original theme, typography and graphics. The supplied images belong in the reference appendix, not in the distributed game. The right-side character panel, inventory/equipment area and lower-left consumables must be drawn as a responsive layout, not assumed directly compatible at every resolution. \[S1: K1\]

Stats should show supported current attributes and relevant records once sources exist; an upgrade economy is not required merely to display them. Folio should provide controls, discovered enemies/items and unlock rules; remove the development glossary from the player release. Quests are not a real demo system. Unsupported destinations, including Mods, remain visible but greyed out; they must not launch arbitrary third-party code or imply installed-mod scanning. The full-game mod ecosystem is later. \[S1: I1/I3–I5\]

Hover/focus and selection need visual/audio feedback. Damage and card play need custom animations. Invalid selections receive a muted/restrained sound. Proposed save feedback is a readable success/error message with a nonintrusive cue, no ambiguous silent failure and no audio-only critical status. Prototype labels, calibration inputs and debug entry routes should be removed or explicitly dev-gated. \[S1: L4–L5; proposed save behavior\]

# 17. Art, animation and technical art

All existing assets are candidates for rework; a workshop will set the new pipeline. AI generation is the preferred authoring route, subject to consistency, editability and rights checks. Finished-looking foreground and background staging is required even for noninteractive vignette content. This does not require unseen rooms or future gameplay systems to be built. \[S1: K1–K5\]

The workshop should produce palette/style rules, environment tiles/materials, original enemy/character sprites, card/item/UI icon templates, motion timing, animation state sheets and export conventions. Store source images, generation tool/model/settings/terms and subsequent edits alongside a runtime asset manifest. Sprite animation, transparency cleanup, frame consistency, layout and effect timing remain production work after generating an image. \[Proposed production policy\]

Do not assume the previous PS1/CRT shader idea is a must-have for the demo; agree the style benchmark first. Keep readable silhouettes and lighting coherent with permanent night. Include portals, stairs/lever motion, moonlight focus and fisherman fishing/smoking states only after their precise visible requirements are scoped. \[S1: E2/E5/K; S2\]

# 18. Music and sound manuscript

A coordinated three-mode composition is no longer required for demo completion. Historical identities were Tower operatic vocals/violin, Crypt piano/violin plucks and Adventure drums. New desired behavior is selection-dependent fades, increasing to full level with sustained focus. An entry/reset sound references the disorienting layered impression of Re:Zero Return by Death; create an original cue, never extract or reconstruct its copyrighted source audio. \[S1: M1–M2; S2\]

The defeat brief requests synchronized tracks forming a minor-key classical piece with intimate solo operatic voice and quiet reflective mood. Whether this requires three combinable mode stems or a single authored defeat cue is Q12. Combat, victory, exploration and resume transitions are not completely specified. Pause should use one sharp glass split/crack, not a shower of shattering fragments. Movement is weighty; world ambience eerie. \[S1: M2–M3\]

Independent volume controls, mute behavior and captions are required. Proposed buses: Master, Music, Effects, Ambience and Vocalization if needed. Critical cues also need visible equivalents. Decide Alt-Tab/focus-loss behavior explicitly. Audio generation/export capability is not verified; a suitable tool/service, license and workflow must be approved before claiming that music/SFX can be produced automatically. \[S1: M4–M5; proposed controls\]

# 19. Teaching, writing and content boundaries

Teaching should be skippable and not require post-demo narrative systems. Propose a short movement/interaction explanation, one safe guided combat situation, untimed action/matching/Inventory rules and a clear save/checkpoint explanation. Full opening/ending dialogue, card/item/enemy text and useful Folio entries need a copy inventory, not an assumption that all lore must be written before the demo. \[S1: C2/C5/J3; Q10\]

Only promise interactions that exist. The unavailable fisherman should still look/sound polished, but there must be a clear way to leave. Later guide spirit, erratic man outside the Tower, future shops and locked features should not be confused with the playable tutorial or active quests. \[S1: C/G/I\]

# 20. Settings, controls and accessibility

Windows, English, mouse and keyboard are the current commitments; controller, Steam Deck verification, touch and additional languages are not. UI scale and minimum text size 13 are requested, with unit/reference scale unresolved. “Every resolution” should become a finite approved window/aspect-ratio matrix with graceful reflow or letterboxing outside it. \[S1: N/P; Q13/Q14\]

Existing preferences cover master volume/mute, fullscreen/windowed and reduced menu motion; pending edits save/apply on Apply, Cancel/Escape discards, and failed saves preserve the session. The new request for relevant Settings and independent audio controls broadens this, but does not mean every conceivable setting. Preserve working reduced motion unless expressly removed; do not infer N3 authorizes deleting it. \[S1: L3/M5/N3; S4\]

Accessibility claims should be limited to features actually tested. Captions are not automatically the same as voiced-dialogue subtitles, and size/scale alone does not establish broad accessibility. No timed-input system is in the demo; Q05 is deliberately deferred. Readable action menus and correct paused subflows remain requirements. \[S1: N5; proposed truthfulness policy\]

# 21. Save/load, data protection and failures

Save policies are mode-specific. Crypt supports saving and resuming its active run. Tower’s post-boss teleporter save remains a backup/checkpoint, while crash recovery must restore the exact interrupted state rather than roll back to that checkpoint. This requires a separate emergency-recovery mechanism, not an ordinary player Save and return flow. Intentional quit, death or abandonment instead triggers Tower reshuffling. Adventure has no active gameplay progression to save in this demo. \[S9–S10\]

Proposed engineering contract: keep accepted simulation state, procedural/RNG identity, floor layout and reveal state, encounters/AI, player resources, cards/relics/inventory and progression position reconstructible for recovery. A durable snapshot plus change journal is one option, not a selected implementation. Define interruption granularity and write/replay ordering before promising zero lost actions. Recovery data must never bypass the intended clean-exit/death shuffle or silently become an ordinary resume slot.

Proposed recovery policy: versioned envelope and mode ID; validate payload before activation; stage writes safely; preserve the last valid save/backup; display an actionable error; do not overwrite corrupt/incompatible data just because reading failed; allow a new run without silently deleting the older file. Missing assets or schema versions should be explained rather than partially restoring a live session. O2 was unanswered, so this is a recommendation rather than a settled contract. \[S1: O2; S4 existing validation patterns\]

Tower and an active Crypt resume may need seed/floor, map identity, player state, encounters and inventory. Serialize only what each restore policy requires. Fresh Crypt runs retain cards/relics only; this differs from restoring a suspended run. Durability/economy integration is a future contract, not mandatory new live state. Settings remain. No unlocks are promised for the demo, no full-game save transfer is promised, and Steam Cloud is later. Analytics/accounts/external crash services are not implicitly enabled by delegated discretion; propose local logs and opt-in issue bundles without personal data as the default. \[S1: O/H; proposed privacy default\]

# 22. Technical architecture and performance

Last verified engine is Godot 4.7.2 stable Mono with typed GDScript gameplay. Use Resources/text IDs and a content registry for cards/items/enemies/stats/floors; separate simulation/state from UI and presentation. Shared combat/inventory should serve mode adapters rather than duplicate entire games. These are continuation standards, not a claim that every target system already exists. \[S2; S4\]

The prototype hosts modes in an isolated SubViewport and protects pause/input ownership. Keep standalone scenes and tests useful during redesign, but confirm the release composition before promotion. Reserve future hooks through stable data/contracts, not speculative full mod/network frameworks. Pin engine/plugins and version content/save schemas; no silent engine upgrade is part of this plan. \[S1: T3; S2; S4\]

Desired performance is 100 FPS average on the developer rig. Historical hardware is Ryzen 7 7700X, RTX 4070, 32 GB RAM and Windows 10 LTSC, requiring current confirmation. This is not a minimum-spec measurement. Establish scenes, graphics preset, resolution, percentile/frame-pacing and load-time budgets; test a real Windows export without Godot or development SDKs. Validate whichever runtime dependencies the actual package needs rather than assuming Mono editor means a player must install the development environment. \[S1: P2–P4; S2; Q13\]

# 23. Testing, acceptance and release readiness

Historical verified baseline: 96 scripts parsed/compiled without errors/warnings; 33 selected scripts ran; the twelve M9 SceneTree scripts passed 1,689 checks; editor-script outcomes were counted separately. The pause/Settings harness passed 422 checks. These numbers must not be added as independent coverage because the suites overlap. \[S4\]

Headless checks cannot certify finished graphical quality, audio quality, actual device input, all resize behavior or Steam install experience. Panel geometry and glossary packaging were tested, but the exported-package runtime panel check remained deferred. No standalone playable export was verified in that record. A release QA matrix must recover those gaps or explicitly replace them with equivalent player-build evidence. \[S4\]

Josh prefers large autonomous batches and final-product review. Recommended testing ownership is automated simulation/regression plus independent people for rendering/audio/input/clean-machine observations before the final consolidated review. Target at least ten feedback responses, with explicit mode completion, comprehension, crashes, pacing and replay-interest questions. No automatic release follows passing tests or “N/A” in the go/no-go field. \[S1: R3/R5, S1–S5, A4; Q20\]

# 24. Steam, distribution and marketing

Use a private Windows package initially unless Steam-based invite testing is selected. Steam Playtest supports controlled access and keys without requiring public signup, including keys before a store page is live; that is an option, not mandatory integration. A public demo is a separate linked app type and a different release gate. \[S5–S6\]

No optional Steam feature integrations are requested now: no implied achievements, Workshop, leaderboards, Cloud or controller API. Steam distribution still requires the appropriate app/build/depot/launch configuration and checklist/review work. Public base-game page and optional dedicated demo page are distinct. Support/feedback mechanisms can follow a working build, but must be ready before public distribution claims depend on them. \[S1: P5/Q; S6–S7\]

AI generation is the preferred pipeline for artwork and proposed marketing assets. Actual gameplay screenshots and gameplay trailer footage should be captured from the shipped candidate, not synthesized to depict mechanics that do not exist. Generated logo/capsule/key-art concepts must be original, consistent and rights-checked. Disclose shipped AI-generated content accurately; do not equate generation with ownership or universal commercial permission. \[S1: Q3–Q4; S7\]

# 25. Full-vision segmentation

| Horizon | Preserved vision / constraint |
|----|----|
| Polished bounded demo | Agreed Tower/Crypt ten-floor loops; one Gravewarden; finite cards/items/rooms; no reward grind required; atmospheric Adventure; finished presentation and reliable Windows delivery. |
| Later demo updates—only if approved | Additional variety, more cards/enemies and usability iterations informed by testers; do not silently turn these into original release blockers. |
| Core full-game expansion | Remaining Tower toward historical 111 floors; advanced floors and authored exceptions; expanded characters/decks/items/equipment; services/stores, crafting and richer events. |
| Adventure/fishing expansion | First rod at 20 pending confirmation; later mythical rod at 111; fisherman interaction, fishing loop, additional locations, Aquarium 3D puzzle, fish crafting/pets, later auto-battler direction. |
| World/presentation expansion | Walkable hub and opening cinematic, city/cloud-scale Tower staging, guide spirit/first-floor services, story/canon, progression-unlocked living menu presentations. |
| Crypt expansion | Deeper-floor teleport events, broader procedural content, cosmetic rewards/titles/finishers/emotes/card augments; leaderboard idea remains later. |
| Platform/social/mod exploration | Multiplayer/PvP, Workshop/mod formats/security, leaderboards, Cloud, controller/touch, Linux/ARM and broader accessibility/localization—no architecture overbuild or timeline promise. |

# 26. Questionnaire coverage index

All 100 question IDs are covered by the section groups below. This is a traceability index, not a statement that all answers are complete. Blank, repeated-question and “at your discretion” answers are interpreted explicitly as open items or proposed defaults, never as invisible requirements.

| Question IDs | Aspect | Manuscript / decision trace |
|----|----|----|
| A1–A5 | Identity/audience/distribution | 2–3, 24; Q11/Q18 |
| B1–B5 | Modes/demo boundary | 3, 6–8, 25; Q01/Q02/Q22 |
| C1–C5 | Opening/teaching/length/end | 5, 19, 23; Q02/Q10 |
| D1–D5 | Combat/actions/cards/enemies | 9–10, 13; Q05/Q15/Q16 |
| E1–E5 | Tower | 4, 6, 21; Q02/Q03/Q17/Q18 |
| F1–F5 | Crypt | 7, 14; Q08/Q09/Q16 |
| G1–G5 | Adventure/Aquarium hints | 8, 25; Q01/Q17 |
| H1–H5 | Persistence/start/replay | 5, 7, 14, 21; Q04/Q08 |
| I1–I5 | Stats/inventory/secondary UI | 11–12, 16; Q04/Q06 |
| J1–J5 | Story/tone/writing | 4, 19; Q10/Q18 |
| K1–K5 | Art/menu/asset workshop | 15–17; Q07 |
| L1–L5 | Menu/feedback/settings | 9, 15–16, 20; Q03/Q07 |
| M1–M5 | Audio | 18, 20; Q12 |
| N1–N5 | Input/accessibility/language | 20; Q14 |
| O1–O5 | Saves/privacy | 14, 21; Q03/Q04/Q21 |
| P1–P5 | Build/platform/performance | 22, 24; Q13/Q20/Q21 |
| Q1–Q5 | Steam/marketing/support | 24; Q11 |
| R1–R5 | Capacity/workflow/tools | Companion roadmap §§5–7; Q19/Q22 |
| S1–S5 | Testing/go-no-go | 23; Q20 |
| T1–T5 | Later vision/legacy close/tools | 25; companion roadmap C0 and §7 |

# Discrepancy and decision register

Revision 0.3 incorporates the December 13, 11:47 PM and 11:52 PM answers. Resolved, partially resolved and deliberately deferred are different statuses. Unchanged questions remain open; historical conflicts are retained only to show what was superseded.

## Q01 — Playable modes \[Resolved\]

Previous discrepancy: Earlier answers conflicted about Adventure as a gameplay mode.

Current decision / working rule: Confirmed December 13 at 11:47 PM: only Tower and Crypt are gameplay modes. Adventure scene remains present but non-interactable; its interaction unlock is at level 20, beyond this demo.

Remaining question / boundary: No scope question remains about the playable pair. Whether the vignette permits movement versus view-only presentation is not specified.

Affected scope / trace: Latest clarification Q01; manuscript §§3/8; D00/D09

## Q02 — Floor count and playtime \[Resolved for Tower count and total time\]

Previous discrepancy: Home-base counting, duration unit and Crypt floor structure were unclear.

Current decision / working rule: Tower has ten gameplay floors above a separate home base. The 30–60-minute target covers the whole demo, not each mode. A Crypt floor contains multiple pathways and ends at a fork; a floor is not merely one fork or encounter. Ten Crypt floors therefore require ten multi-path floor units.

Remaining question / boundary: Define bounded pathway/encounter counts and pacing through production data. This does not reopen the confirmed floor or time units.

Affected scope / trace: \[S9–S10\]; D00/D05/D06/D09; manuscript §§5–7.

## Q03 — Tower crash recovery versus shuffle \[Recovery target resolved; implementation contract needed\]

Previous discrepancy: Backup-only teleporter saving did not specify whether a crash restored a checkpoint or the interruption.

Current decision / working rule: Crash recovery must restore the exact interrupted Tower state. Intentional quit, death or abandonment instead causes the Tower to shuffle. The post-boss teleporter remains the ordinary Tower backup/checkpoint point; exact in-flight recovery requires a separate emergency-recovery mechanism rather than a normal Save and return feature.

Remaining question / boundary: Specify recovery granularity/durability and termination classification before claiming exact recovery. A snapshot/journal is a proposed implementation, not an already authorized code change. Forced process termination and power loss need explicit test policy.

Affected scope / trace: \[S9–S10\]; D01/D08/D10; manuscript §§6/21.

## Q04 — Tower continuity and Crypt collection \[Core policy resolved; reset edges remain\]

Previous discrepancy: Fresh-run collection carryover, active-run saving and unlock origins were mixed.

Current decision / working rule: Tower retains its continuing run state under the approved rules; intentional quit/death/abandonment shuffles the Tower, while a crash restores the interruption. Crypt accepts only cards/relics already owned before entry; cards/relics are unlocked only in Tower, never in Crypt. A saved Crypt run can resume temporary state without making that state permanent across fresh runs.

Remaining question / boundary: Shuffling specifies layout behavior, not an unspoken deletion of Tower items/cards/profile progression. The detailed Tower item/stat reset boundary and the exact scope of reshuffling remain to be specified when implementing death/quit rules. No new demo rewards are implied.

Affected scope / trace: \[S9–S10\]; D01/D03/D08; manuscript §§7/12/14/21.

## Q05 — Combat clock \[Deferred beyond demo\]

Previous discrepancy: The questionnaire proposed a five-second timer on top of the untimed prototype.

Current decision / working rule: Confirmed: finish this demo with untimed combat. The action timer is deferred for later reconsideration; no timer, countdown UI, timeout penalties or timer-specific accessibility/testing work belongs to this demo.

Remaining question / boundary: No timer decision is needed for this demo. Existing non-timer matching/balance redesign is not automatically reverted or finalized; specify it when combat balance is workshopped.

Affected scope / trace: Latest Q05; manuscript §§9/10; D02

## Q06 — Inventory placement and activation \[Geometry and equip behavior resolved; consumables open\]

Previous discrepancy: Grid orientation and equipment activation were unspecified; the consumable rule was ambiguous.

Current decision / working rule: Eight columns by nine rows. Placing an equipment item in the grid equips it; separate equip sockets/confirmation are not implied. Shapes must fit and make sense for the item/context. Aquarium slot has no function in this demo.

Remaining question / boundary: The earlier three-base-consumables statement still needs a slots/types/uses definition. Define removal/rotation/stat recalculation and invalid-placement behavior using the confirmed placement-as-equipping rule, without inventing robust equipment bonuses.

Affected scope / trace: \[S9–S10\]; D03/D04; manuscript §12.

## Q07 — Menu geometry and presentation \[Resolved\]

Previous discrepancy: Previous drafts conflicted about panorama versus black background and visible guides.

Current decision / working rule: Confirmed: black background and dynamic sprites. Wheel/circle and triangle are hidden construction guides, not drawn artwork. Sprites follow the circular/arc paths from the earlier pre-panorama approach; no literal triangle-edge travel is implied.

Remaining question / boundary: No visible wheel or triangle is required. Recover and review the earlier motion/framing evidence before choosing exact camera/proxy mechanics; do not silently revive obsolete implementation details.

Affected scope / trace: Latest Q07; manuscript §15; D04/D07

## Q08 — Economy, upgrades, repairs and durability \[Deferred; interfaces only\]

Previous discrepancy: Shops/upgrades/durability ambitions conflicted with no required demo drops/rewards and post-demo Tower commerce.

Current decision / working rule: Confirmed: workshop these features after the demo version is finished. Preserve narrow data/contracts and attachable hooks for the intended future endpoint. Do not ship a new economy, repair/upgrade loop or broad durability implementation merely to reserve that future.

Remaining question / boundary: No economy formulas are needed now. When D03/D05 are scoped, confirm any minimum durability behavior still wanted in this demo; otherwise leave the future integration inactive.

Affected scope / trace: Latest Q08; manuscript §§6/11/12; D01/D03/D05/D06

## Q09 — Room/event content volume \[High\]

Previous discrepancy: F3 asks for Events, Mysteries, Shop, and Bosses, with at least five types each except bosses. It is unclear whether this means five shops, inventories, or appearances.

Current decision / working rule: Interpretation is not locked; author a countable content matrix before production.

Remaining question / boundary: Do you want five distinct events, five mysteries, and five shop variants, plus one boss? Which normal combat-room/enemy counts are required?

Affected scope / trace: F3; D06

## Q10 — Opening and tutorial \[High\]

Previous discrepancy: C1 requests an opening cutscene and walkable entry but says this is post-demo. C2 puts the guide spirit/first-floor features post-demo, yet J3 requests all writing and C5 requires skippable teaching.

Current decision / working rule: Keep full cinematic/walkable hub and the spirit framework in later vision; propose a concise skippable demo tutorial.

Remaining question / boundary: Does the demo need any opening cutscene or guide spirit now, or may it start at the redesigned mode menu with compact teaching?

Affected scope / trace: C1–C2, C5, J3; D09

## Q11 — Invite-only versus public demo \[High\]

Previous discrepancy: A1 wants both a public page and playable demo, but A5 says invite-only; Steam setup and support come later.

Current decision / working rule: Sequence a private invite-only validation build before a separate public Steam demo.

Remaining question / boundary: Is invite-only only the first test stage, or should this entire demo stay restricted? If testing on Steam, prefer Playtest keys or a later public demo app?

Affected scope / trace: A1/A5, Q1–Q5; D11/D12

## Q12 — Music scope \[High\]

Previous discrepancy: M1 waives a coordinated three-mode composition, while M2 asks for all tracks synchronized at defeat, an operatic minor-key full track, and selection-dependent fades.

Current decision / working rule: Do not make synchronized three-stem production a demo prerequisite; synchronized defeat music needs its own scoped decision.

Remaining question / boundary: Is one complete defeat cue sufficient, or must the three mode tracks combine in sync? What should exploration/combat/victory music do?

Affected scope / trace: M1–M2; D07

## Q13 — Minimum hardware and performance \[High\]

Previous discrepancy: P2 defines the developer rig as minimum, 100 FPS average, and every resolution; benchmark resolution, quality, scenes, pacing, and finite coverage are undefined.

Current decision / working rule: Keep 100 FPS as a desired benchmark on the confirmed rig, not a measured result or a general minimum-spec claim.

Remaining question / boundary: Confirm rig specs, benchmark resolution/quality and supported window/aspect-ratio matrix. What frame-pacing and load-time targets are acceptable?

Affected scope / trace: P1–P3; D04/D10

## Q14 — UI text and accessibility scope \[High\]

Previous discrepancy: N2 says minimum text size 13, with no unit or scaling baseline; N3 adds no new comfort requirements while the prototype already has reduced motion; N5 says test all accessibility promises.

Current decision / working rule: Preserve existing reduced motion unless explicitly removed; make no unverified broad accessibility claims.

Remaining question / boundary: Does 13 mean pixels, points, or a reference UI size? Which advertised accessibility features must be certified by the test matrix?

Affected scope / trace: N2–N5; D04/D10

## Q15 — Order/Flee and action states \[High\]

Previous discrepancy: D2 requires every listed wheel action, but companions/pets are not in demo scope and the older rule restricted Flee to Tower.

Current decision / working rule: Model all wheel states truthfully; never imply an unavailable action has gameplay behind it.

Remaining question / boundary: What does Order command with one character and no companions, and is Flee still restricted to Tower?

Affected scope / trace: D2, B5; D02

## Q16 — Crypt floors and terminal encounters \[Crypt floor unit resolved; boss roster open\]

Previous discrepancy: The ten-floor Crypt target could previously be read as ten forks or single encounters, and boss counts were unclear.

Current decision / working rule: A Crypt floor contains multiple pathways; its terminal fork appears at the end of that floor. Retain the requested ten-floor demo scope, not ten bare route-selection screens. Earlier three-mouth presentation remains a requested terminal-fork treatment unless separately changed.

Remaining question / boundary: Confirm mode-specific final boss roster and whether both modes need distinct boss encounters. Do not invent internal path counts or assume every internal pathway must add another three-mouth floor-ending fork.

Affected scope / trace: \[S10\]; C4, F2–F3; D05/D06.

## Q17 — Fishing unlock and long-term rod \[Medium\]

Previous discrepancy: New answers unlock the first fishing rod at Tower floor 20; the old vision awarded a mythical rod at floor 111.

Current decision / working rule: These may be separate milestones: ordinary first rod at 20, mythical rod at 111.

Remaining question / boundary: Confirm that distinction and whether the demo lets players approach the fisherman but not interact, or blocks physical access to the spot.

Affected scope / trace: B4, S2 full vision; D09/Later

## Q18 — Naming and canon \[Medium\]

Previous discrepancy: A2 says First Thought-Resolut, E1 names Turris Deorum, and J4 says none of the names/world facts are decided.

Current decision / working rule: Resolut is a tentative title candidate; Turris Deorum is the latest requested Tower label, with final naming approval pending.

Remaining question / boundary: Is the working title exactly Resolut, and should Turris Deorum be treated as final or provisional?

Affected scope / trace: A2, E1, J4; D00

## Q19 — Capacity and forecast \[Medium\]

Previous discrepancy: Priority R2 gives two hours per weekday plus four per weekend day, equivalent to 18 hours/week; detailed R2 says 10+; old master said five.

Current decision / working rule: Size work in effort ranges and show 10- and 18-hour scenarios; do not retain the old dated calendar.

Remaining question / boundary: Should we plan on 10 hours/week minimum or 18 hours/week? Is there a hard cost ceiling or launch deadline?

Affected scope / trace: R1–R4; D00

## Q20 — Validation ownership \[High\]

Previous discrepancy: S4 asks for final-product-only review and S5 has no named release authority; independent visual/audio/input and clean-machine QA are still required to substantiate quality.

Current decision / working rule: Batch user review at the final candidate; use automation and recruited tester checks earlier. No platform release is automatic.

Remaining question / boundary: Who can do physical-input/audio/clean-machine testing before your final review, and do you retain final public-release approval?

Affected scope / trace: P3, S2–S5; D10/D11/D12

## Q21 — Unanswered save recovery and tester host \[Medium\]

Previous discrepancy: O2 repeats the question; P3 repeats the clean-install requirement without naming a tester or machine.

Current decision / working rule: Recommend backups and non-destructive recovery; leave clean-machine ownership unassigned.

Remaining question / boundary: Approve preserving the last valid checkpoint plus an actionable recovery screen, and identify an independent Windows test environment.

Affected scope / trace: O2, P3; D08/D10

## Q22 — Feature priority language \[Medium\]

Previous discrepancy: B5 calls many core systems desirable, while S1 requires all core features and high visual fidelity. Robust generation is post-demo but varied procedural generation is mandatory.

Current decision / working rule: Use bounded, validated generation for the demo; defer exhaustive generators/content. Classify must-have versus cuttable explicitly.

Remaining question / boundary: Which features can be cut before reducing fidelity or delaying launch? In particular: enemy social behavior, durability, live upgrades, shop variety, and five-second penalties.

Affected scope / trace: B5, R4, S1; D00

# Reference images supplied in Game.docx

The following images are reproduced solely as user-supplied planning references. Their source-game attribution, ownership and permission to redistribute in a commercial game are not established here. They are not new generated game assets and are not authorized release artwork. Textual layout direction is recorded in section 16. Verify each intended reference before art production.

## Supplied visual reference 1

![Visual reference 1](media/reference-1.jpg)

Source: embedded in Game.docx. Reference only; no identity or rights inference.

## Supplied visual reference 2

![Visual reference 2](media/reference-2.jpg)

Source: embedded in Game.docx. Reference only; no identity or rights inference.

## Supplied visual reference 3

![Visual reference 3](media/reference-3.jpg)

Source: embedded in Game.docx. Reference only; no identity or rights inference.

# Source and evidence ledger

\[S1\] Game.docx — completed discovery questionnaire, supplied by Josh; latest design input. Question IDs A1–T5 are retained for traceability.

\[S2\] Godot_Master_Prompt_v2.0.docx — historical genre, mechanics, architecture, inspirations, hardware, and full-game ideas. Superseded where S1 or later conversation conflicts.

\[S3\] Godot_Roadmap_Checklist.docx — historical M0–M11 roadmap; not a current completion record.

\[S4\] Conversation through December 11, 2026 — implementation/test evidence, approvals, deferrals, and planning pause. Not a fresh repository audit on December 13.

\[S5\] Steamworks: Steam Playtest. https://partner.steamgames.com/doc/features/playtest

\[S6\] Steamworks: Demos. https://partner.steamgames.com/doc/store/application/demos

\[S7\] Steamworks: Review Process and Content Survey. https://partner.steamgames.com/doc/store/review_process ; https://partner.steamgames.com/doc/gettingstarted/contentsurvey

\[S8\] Godot: automated exports and animation playback. https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html ; https://docs.godotengine.org/en/4.7/classes/class_animationplayer.html

\[S9\] Josh’s chat clarifications, December 13, 2026, 11:47 PM EST: Q01–Q08. Highest-precedence design input for the issues resolved in revision 0.2.

\[S10\] Josh’s chat clarifications, December 13, 2026, 11:52 PM EST: exact Tower crash restoration versus Tower shuffle; Tower-only unlocks and owned-entry Crypt collection; eight columns/nine rows and placement-as-equipping; whole-demo 30–60 minutes; multi-path Crypt floors ending in a fork.

Precedence: \[S10\] and then \[S9\] override conflicting \[S1\] answers; explicit current answers beat older planning. Conflicts inside the current questionnaire remain open; the answer located later is not silently treated as a definitive override. Session evidence establishes only what was tested then. Proposed defaults and estimates are not user decisions.
