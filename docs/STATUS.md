# STATUS

Snapshot: 2026-12-09, after M8 verification, before documentation staging/commit/push. Git history/status supersedes snapshots.

## Current state

- M0-M7 are committed. Startup verified clean main and fresh GitHub main at 7ae3da72a42123884a983a67d98ff342560d068f.
- M8 is implemented and verified within its revised introduction-only scope; closeout is pending. Do not mark it fully closed until commit/push and final local/remote verification. M9 has not started.
- M8 entry: res://scenes/adventure/adventure_introduction.tscn. Controller and layout: scripts/adventure/adventure_introduction.gd and adventure_introduction_layout.gd. Test: scripts/debug/m8_1_test.gd. Include all three generated .gd.uid files in the approved commit.
- Reuses existing first-person GridPlayer/camera. Water, boundaries and character cell block movement. The approach is reachable. Fishing character, pier, rod, line and bobbing float are placeholder geometry. No combat, player fishing, dialogue, rewards or persistence. Main scene remains res://scenes/m1/playground.tscn.
- Revised scope: Adventure gameplay is post-demo (D-032). M9 uses a conventional mode-selection menu; walkable hub and menu-style switching are post-demo (D-033). M8 presentation limits: D-034.

## Verification (2026-12-09)

- All 21 milestone regression scripts ran. Every exposed failure counter was zero. M4 printed 129 passing checks; M5: 81; M6: 72; M7: 116; M8: 22. Total M4-M8: 420 checks. M3 is print-based, outside this assertion total: 16 items, 4 stats, 3 tables, content validation OK and repeatability checks true.
- Connector output omitted 31 individual regression log lines at its limit; all returned per-script counters were retained.
- Full GDScript scan: 73 files, zero errors/warnings, not truncated.
- Adventure standalone startup: 3 seconds windowless, exit 0, zero errors/warnings. Josh separately confirmed the expected manual behavior: shoreline display, walking/turning, water/character/boundary blocking and visible rod/line/bobbing float. No screenshot was supplied.

## Environment and workflow

- Confirmed Godot 4.7.2 stable official; .NET editor for the MCP addon; game code remains statically typed GDScript. Do not upgrade without approval.
- Project: E:/Documents/GodotProjects/dungeon-game; GitHub: Theplainface/dungeon-game; main.
- Startup: read current status, last eight commits/Git status, decisions open/later lists; confirm engine and run every scripts/debug/m*_test.gd. Repository takes precedence over chat.
- Read-only project checks are allowed, but connector gates may require approval. Each write, launch, commit and push needs its own stated approval. EditorScript tests are RefCounted: do not call Free(); inspect for await before synchronous execution.
- MCP discovery issue: Godot showed tools enabled while Perplexity exposed only three engine-management tools. Josh reported refreshing the tools fixed discovery; project tools subsequently executed successfully. Underlying cause was not established.

## Open items and next steps

- Review documentation diff and all seven new M8 files, stage only explicitly approved paths, then inspect staged diff and run git diff --cached --check. Earlier tracked diff --check passed but did not cover untracked M8 files.
- Obtain separate commit and push approvals. Suggested message: M8: add walkable Adventure fishing introduction. Verify final clean status and fresh local/remote agreement.
- Next milestone after M8 closes: M9 menus/transitions/pause/settings/save-load. First step: inspect existing mode entry scenes and agree the smallest menu and save-data scope. No M9 implementation is approved by this handoff.
- Next decision ID: D-035. Existing deferred combat/inventory/Crypt/Spire features remain deferred. D-013 wheel-after-enemy-action assumption remains unconfirmed.
- docs/M3-design-summary.md still needs a separately approved refresh. ERRORLOG E-009 lacks exact evidence; inspect the log before choosing another error ID. No ERRORLOG entry was added in M8.
- M8 development had static-through-instance warnings in the new test (corrected, revalidated clean) and two C# wrapper compilation mistakes (scene string quoting and helper return type). Failed wrappers did not execute; corrected calls succeeded.

---

## Historical snapshot below (superseded where it conflicts with the current snapshot and Git)

# STATUS

Snapshot: 2026-12-08, after M7 verification and before M7 commit/push. Git history/status supersedes this snapshot.

## Where we are

- M0-M7 are implemented and verified within their approved prototype scopes (8 of 12 milestones). M7 documentation/commit closeout is in progress.
- Last verified local commit: cb8b769 (M6) on main. Local status reports no ahead/behind difference from the locally recorded origin/main; no fresh remote check was performed. M7 changes are uncommitted and nothing was staged at inspection.
- Next milestone: M8 Adventure first area, auto-battler and fishing. Inspect the roadmap and agree the smallest scope with Josh before starting; this handoff is not approval to begin.

## Environment and workflow

- Project: E:/Documents/GodotProjects/dungeon-game. GitHub: Theplainface/dungeon-game, main. Windows 10 LTSC.
- Last reported engine: Godot 4.7.2 stable official, .NET editor for the C# MCP addon; game code is statically typed GDScript. Forward+ renderer. Do not upgrade without approval.
- Main scene remains res://scenes/m1/playground.tscn. Run standalone prototypes with F6. M7 entry: res://scenes/spire/spire_prototype.tscn. Other debug scenes remain under scenes/debug/.
- At session start read this file, the last eight Git commits/status and DECISIONS.md open/later lists; confirm the engine and rerun every scripts/debug/m*_test.gd. Repository state supersedes chat memory.
- Read-only checks need no project-level approval, but connector gates may require explicit confirmation. Every project write, launch, commit and push needs its own stated approval. Follow the external master prompt v2.0 startup/error/closeout procedures.
- EditorScript tests: load GDScript, instantiate with New(), call _run, inspect available counters and printed output. Do not Free() EditorScripts: they are RefCounted. Check for await before using a synchronous runner.

## Latest verification (2026-12-08)

- All 20 milestone regression scripts ran. All exposed failure counters were zero. M4 printed 129 passing checks; M5 passed 81; M6 passed 72; M7 passed 116 (24 definition, 35 generation/validation, 24 registration/loot, 33 progression). Total M4-M7: 398 checks. M3 is print-only, not included in that assertion total.
- M3 output reviewed: 16 items, 4 stats, 3 tables; validation OK; repeatability checks true. The connector omitted 14 individual log lines at its output limit, but retained every per-script result/counter. No RefCounted cleanup error recurred in the full run.
- Full GDScript scan: 70 files, zero errors/warnings, not truncated.
- Spire standalone startup: 3 seconds windowless, exit 0, zero errors/warnings. This does not verify rendering.
- Josh confirmed all planned manual groups: dungeon/HUD and movement; encounter entry/exploration pause/Continue gating; victory and one-time rewards; cleared-cell revisits; HP carryover/block reset; checkpoint activation and return; return during movement/turn; seeded restart; defeat restrictions and restart recovery.

## M7 handoff

- Floor definition: scripts/data/spire_floor_definition.gd and content/floors/spire_floor_1.tres. Defaults use six rooms and three encounters. ContentRegistry registers floors separately from collectible items and validates content references. Dedicated loot table: content/drop_tables/table_spire_floor_1.tres.
- Generator/validator: scripts/spire/spire_floor_generator.gd and spire_floor_validator.gd. Seeded generation produces data-driven geometry; independent validation checks map structure/connectivity and marker validity. Reproducibility requires unchanged settings, content and engine behavior.
- Room: scripts/spire/spire_dungeon_room.gd and scenes/spire/spire_dungeon_room.tscn reuse M2 grid exploration and add encounter/checkpoint markers. Entry scene: scenes/spire/spire_prototype.tscn.
- Run model: scripts/spire/spire_run.gd owns the generated floor, exploration position, persistent player HP, real CombatSession, cleared encounters, loot IDs and in-memory checkpoint. Victory clears/rewards once; defeat awards neither and blocks exploration/checkpoint return until restart. Temporary block resets on encounter entry.
- Controller/UI: scripts/spire/spire_controller.gd and spire_combat_panel.gd reuse the combat debug interface, gate Continue on outcomes, synchronize movement, update markers/HUD and support same-seed restart. Checkpoint return pauses new input and waits for existing step/turn timing before relocation.
- Tests: scripts/debug/m7_1_test.gd through m7_4_test.gd. Fixture-only healing in progression tests permits traversal independently of balance; it is not a gameplay feature.
- Limits: one floor, one placeholder enemy type, placeholder 60-HP Warden and deck assembled from registered cards. Loot results are recorded IDs, not inventory placement/equipping. Checkpoint state is in memory only, not disk persistence or cross-mode transfer. No multi-floor progression, finalized floor structure, balance pass or implemented Flee action. Existing deferred combat features remain deferred. Main scene unchanged.

## Retained M5/M6 handoff

- M5 inventory: configurable cell grid/shapes, rotation, independent instance IDs and bounds/overlap rejection preserving state. Debug grid is 6 x 4. Stacking, bonuses, merging, combat use, persistence and cross-mode transfer remain deferred.
- M6 Crypt: progressively revealed non-reconnecting three-option forks; selected choices lock until simulated completion. Seed/route/rules determine choices. Configurable segments default to ten completed rooms and do not end a run. Full history stays in memory; UI shows the latest 30 entries. Unlimited history/key growth is not stress-tested.
- Crypt room gameplay/rewards/death integration/perspective transitions/persistence remain deferred. Floor-structure review is deferred until after the demo. M6 is committed at cb8b769; its earlier pre-commit documentation snapshot is historical.

## Open items

- docs/M3-design-summary.md still says planning and needs a separately approved refresh.
- D-013 (wheel advances after enemy actions) remains an unconfirmed design assumption. Deferred M4/M5 work remains in DECISIONS.md.
- ERRORLOG E-009 lacks exact error text/screenshot. Last recorded next free error ID: E-013; verify before appending. No ERRORLOG entries were added in M7 closeout. The earlier test-runner Free() error was analyzed in chat and avoided on rerun.
- Next decision ID after this update: D-032. Do not treat Crypt segments, M2 dimensions or M7 prototype rooms as final floor structure.

## Closeout remaining

- Review all M7 additions and the content_registry.gd diff; stage only approved M7 files, generated .gd.uid identities and these three docs after explicit approval. Current tracked git diff --check passed; that check did not cover untracked files.
- Inspect staged diff and run git diff --cached --check. Obtain separate commit and push approvals. Verify final clean status and local/remote agreement. This pre-commit snapshot claims neither M7 commit nor push.

## Latest update: M8 closed; M9 design planning (2026-12-09)

This dated update supersedes conflicting earlier snapshots above. M8 was committed and pushed as 6bbdc63d133d8cb45829a42dd767e65f3ae64973 (M8: add walkable Adventure fishing introduction). Fresh live remote verification matched local main; working tree was clean at that verification. M8 is closed within D-032/D-034 scope. Documentation edits after that verification are not part of that commit.

M9 planning has begun; no M9 gameplay/UI implementation or launch has occurred. Josh replaced the basic-button proposal with a polished mode wheel, living scenery, shared-composition mode music and unfurling secondary scroll. Mods means player-installed game modifications. Requirements, proposals, open scope and checkpoints: docs/M9-menu-design.md; decisions D-035 through D-039.

Next: inspect available art/audio and Adventure scene/controller, then propose a precise visual-layout implementation slice. Do not silently build a mod loader, quest system or full run persistence from menu-entry requirements. Final save/load and panel behavior remain open. Main scene is still playground. Next decision ID: D-040. No commit/push is authorized for these M9 docs yet.

## M9.1 visual preview written (2026-12-09)

Standalone entry: res://scenes/menu/menu_preview.tscn. Static three-position wheel with Adventure focused; shoreline background, original placeholder Tower/Crypt silhouettes, static scroll layout with seven inactive entries. Preview headings are temporary UI copy, not game-title/lore decisions. Adventure background_preview defaults false; opt-in suppresses player/HUD creation only. Main scene unchanged. No rotation, blur, transitions, music, panel functions, pause, persistence or mod loading implemented. Files written; validation, launch and visual acceptance are pending. No commit/push.

## Latest M9 update: corrected composition (2026-12-09)

Supersedes conflicting earlier M9 layout descriptions. M9.1 files were written; after editor filesystem refresh imported SVGs, all 74 scripts validated with zero errors/warnings, not truncated. Three-second windowless preview startup passed: exit 0, zero errors/warnings. User manually confirmed the preview displayed as described, then clarified composition (D-040 through D-042). No screenshot was supplied.

Target: handle-only closed scroll, rightward pull, writing reveal and hover glow; invisible ground-plane three-position carousel with 3D Tower/Crypt; Adventure as the wider-world backdrop. Existing visible ring/flat sprites/expanded scroll are obsolete layout placeholders, not approved final composition. Fishing shoreline remains acceptable temporarily. Spatial rotation mechanism and story/setting remain open.

Next: exact proposal for spatial-motion and scroll study; no new implementation authorized by this documentation update. Main scene unchanged. No commit/push performed in M9. Next decision ID: D-043.

## M9 spatial/scroll study written (2026-12-09)

menu_preview.gd now uses an invisible three-point orbit, temporary box-built 3D Tower/Crypt, fixed camera/shoreline, and Left/Right 120-degree object rotation. Adventure has no standalone object. Closed scroll shows its handle; drag right/left opens/closes clipped paper, progressive character reveal approximates writing, and revealed labels have hover highlighting/shadow glow. Labels remain inactive; rotation blocked while scroll open/dragging and repeat rotation blocked during tween. Fixed-camera object rotation is an experiment, not final design. Old SVGs remain unused. No music, entry, persistence or final assets. New revision validation/runtime/manual review pending; previous revision checks do not cover this revision. Main scene unchanged; no launch/commit/push in this write.

## M9 centered-view correction written (2026-12-09)

User confirmed previous study controls/scroll behaved as expected, but rejected its outside-looking-in spatial composition. Clarified viewer at circle center, selected mode dominant, neighboring representation fragments at edges (D-043). Camera now sits above orbit center at (8,1.8,6), looking toward the empty Adventure slot at positive Z. Scroll/rotation code unchanged. This corrects viewpoint only; neighboring-edge hints remain pending and must not be reported complete. Validation/runtime/manual review of this revision pending. No launch, commit or push. Next decision ID: D-044.

## M9 edge-hint study written (2026-12-09)

Centered-camera revision passed 74-script validation (zero errors/warnings, not truncated) and three-second windowless startup (exit 0, zero errors/warnings). User explicitly accepted viewpoint as matching perfectly. New revision adds angle-driven presentation-copy hints of Tower/Crypt at edges, separate from unchanged true 120-degree orbit. Scroll unchanged; no Adventure object added. New hint revision validation/runtime/visual review pending. No launch, commit or push in this write.


## M9 panorama-preview handoff (2026-12-09, 20:10 local)

Supersedes earlier object-orbit and edge-hint descriptions for the current working preview, not every final-design requirement. Standalone entry remains res://scenes/menu/menu_preview.tscn; main scene is unchanged. Current menu_preview.gd uses PanoramaSkyMaterial and a turning Camera3D rather than moving separate Tower/Crypt objects.

Working settings: vertical FOV 70 degrees; horizontal headings in Adventure/Tower/Crypt order [-64.5206527709961, 145.134994506836, 36.2613639831543]. Tower adds a provisional 5-degree upward tilt; Adventure/Crypt return to level. Josh accepted Tower framing as good enough for now. Mode heading restored at canvas position (430,580), above bottom controls; calibration instruction hidden. Right-click horizontal calibration remains available; changes during a run are session-only. Latest heading placement has not been separately visually accepted.

Existing Left/Right selection and draggable scroll remain. Scroll labels are inactive; no mode entry, music, functional supporting panels, pause or persistence is implemented by this study. Keyboard scroll access, focus behavior and explicit entry/return rules remain to be designed and approved. Do not equate windowless startup with interaction or rendering verification.

Latest verification: menu_preview.gd validates with zero errors/warnings. Three-second windowless startup after the heading and Tower-framing changes returned exit 0, zero errors/warnings. User screenshots reviewed for framing; automated startup did not exercise camera turns or scroll input.

Panorama source assets/menu/main_menu_panorama_01.png is 1774x887, imported at the same dimensions, with no import size limit. Resolution is a known limitation; stretching/softness has not been fully diagnosed. Tower lacks a clearly readable foreground-to-hillside access route; Crypt approach alignment remains a minor unresolved composition issue. Artwork is a working backdrop, not accepted final-quality art. No replacement artwork or import-setting changes were made in this review.

Post-demo direction from Josh: expand the settlement into a city; Tower should rise through and beyond clouds, with a look-up moment before entering it in the future walkable menu. This does not expand current demo implementation scope.

Read-only Git check: latest local commit 6bbdc63 (M8); existing closeout records fresh remote agreement and M8 closure at that earlier verification. No fresh remote check was performed here. Working tree contains modified docs/ASSETS.md, docs/DECISIONS.md, docs/GLOSSARY.md, docs/STATUS.md, scripts/adventure/adventure_introduction.gd and untracked assets/, docs/M9-menu-design.md, scenes/menu/, scripts/menu/. No staging, commit or push in this review.

Next: propose the smallest keyboard-scroll and explicit-confirmation slice, agreeing exact bindings, focus and entry/return behavior before edits. Living presentation, coordinated music, supporting panels, pause, settings and agreed save/load remain unfinished M9 work.


## M9 prototype entry and return verified (2026-12-09, 20:32 local)

This update supersedes earlier statements that keyboard scroll access and prototype mode entry/return are not implemented. M9 remains open. Standalone preview: res://scenes/menu/menu_preview.tscn; project main scene remains unchanged.

Current menu supports Left/Right selection, Tab to animate the scroll open/closed, dragging the scroll, Escape to close it or dismiss the entry prompt, and Enter/keypad Enter to request explicit entry. Rotation and entry are blocked while the scroll is open/dragging or the camera is turning. Scroll destinations remain inactive.

menu_mode_host.gd hosts a fresh Adventure introduction, Tower/Spire prototype or Crypt route-debug prototype in an isolated SubViewport. Return to menu button/F10 opens a discard confirmation and disables processing/input for the hosted viewport. Resume restores it; Discard and return frees the hosted session, restores the same selected menu camera view, and leaves the scroll closed. This is a return-confirmation pause, not a complete pause/settings system. No session progress is saved. Standalone mode scene files remain unchanged by the integration.

Verification after integration: all 75 GDScript files validated with zero errors/warnings, not truncated. Three-second windowless menu startup returned exit 0, zero errors/warnings; it did not exercise interaction paths. Josh manually confirmed Adventure, Tower and Crypt entry, Resume, discard/return, preserved menu framing and fresh re-entry. Adventure entry Cancel was also confirmed. These manual checks do not constitute full regression, resize, accessibility or rapid-input testing.

Read-only Git review: local main at 6bbdc63 (M8), staging area empty, five tracked modified files and fourteen untracked files. No fresh remote check was performed. The tracked diff does not include untracked menu file contents; both menu scripts were subsequently read, but the broader review remains incomplete. The batched scene/documentation/Adventure-diff inspection was truncated before the Adventure diff was visible. No staging, commit or push occurred in this slice.

Remaining M9 work includes living presentation, coordinated music, functional supporting panels, basic settings and agreed save/load. Panorama quality/access-route issues remain. Next: finish the outstanding diff review and agree the next narrowly scoped implementation slice; do not mark M9 complete or promote the preview to the project main scene without approval.


## M9 supporting panels and batched-workflow handoff (2026-12-10)

This entry supersedes conflicting earlier M9 progress statements, not accepted design requirements. M9 remains open.

- Settings/reduced-motion work and run-save/Continue work are already committed. Latest inspected local main: 705bf1f (Implement M9 run saves and menu Continue flow), preceded by 58b57a3 (persistent menu settings and reduced motion). User previously confirmed save/data-control behavior and push. This inspection did not freshly verify the remote.
- Scroll Up/Down selection, Enter/click activation for Settings/Exit, and Cancel-default Exit confirmation were implemented and manually accepted by Josh. That earlier revision passed 91-script validation and a three-second windowless startup with exit 0 and zero errors/warnings.
- Current additional slice: Folio reads the project glossary as an explicitly labeled development reference, not finalized world lore. Quests and Mods display truthful unavailable states; no quest system, folder scanning or mod execution was added. Stats and Inventory remain inactive and outside this slice pending data-source decisions.
- Supporting panels block mode entry, Continue, Settings and Exit behind the modal; closing restores scroll-entry focus. Settings/Exit return-focus handling was also integrated. Main scene remains unchanged.
- Independent verification of current revision: all 92 scripts validated with zero errors/warnings, not truncated. scenes/debug/m9_menu_panels_test.tscn ran windowless for five seconds: exit 0, zero errors/warnings; printed 30 checks, zero failures. These are targeted programmatic interaction checks, not full regression, end-to-end mouse/Escape testing, visual/rendering acceptance, or export verification.
- Still pending for this slice: visual readability, glossary scrolling, mouse interaction, resize behavior, and relevant wider regression. Do not mark the panels manually accepted based on the earlier scroll/Exit acceptance. Folio currently reads docs/GLOSSARY.md at runtime; exported-build inclusion is not verified.
- New workflow preference: complete coherent approved batches and independently test before one consolidated manual handoff; preserve exact connector approvals and protect real saves/settings. docs/AI-WORKFLOW.md records this. User supplied the external master prompt; revised v2.1 Word document was delivered in chat.
- Latest read-only Git inspection: tracked diff --check passed (does not cover untracked contents). menu_preview.gd modified; workflow doc, panel test scene/script and several Godot .uid files untracked. No staging, commit, push or UID deletion performed. Do not assume all untracked UIDs belong to this slice.
- Next: independently review/run applicable regression tests with isolated fixtures and required launch approval; finish this slice's review before requesting one consolidated visual pass. Preserve unsettled Stats/Inventory choices separately. Living presentation, coordinated music and unresolved presentation-quality/integration requirements are not closed by this handoff. No M9 completion/checklist closure or main-scene promotion is authorized.


## M9 explicit supporting-panel Escape verification (2026-12-10)

Supersedes earlier pending/failed synthetic Escape-test results for the current scripted supporting-panel implementation, not claims about physical OS keyboard delivery.

- Earlier expanded harness runs produced 6 failures: synthetic Escape dismissal/focus restoration for each supporting panel. Both viewport injection into the native dialog and manual window_input signal emission failed. Installed-engine inspection found close-on-Escape enabled and no window_input signal connections on an unattached native AcceptDialog; emitting that signal was not a valid test of its internal native input handler. No physical-keyboard defect in the original native dialog was established.
- Added scripts/menu/menu_support_panel.gd with explicit viewport-input Escape handling analogous to existing Settings behavior; native close behavior remains enabled. menu_preview.gd uses that subclass. The test now injects Escape with push_input and checks its ui_close_dialog mapping. Assertion failures now cause a nonzero process exit.
- Full current-script validation before runtime: 93 scripts, zero errors/warnings, not truncated. Current runtime batch: panel tests 53 checks/zero failures; Continue regression 116 checks/zero failures. Both separate headless processes exited 0 with empty stderr and no reported timeout. Total: 169 checks. This is targeted menu regression, not a full-project regression run.
- SHA-256/existence comparisons confirmed real user://run_save.json and user://settings.cfg unchanged across the runtime batch. Continue uses isolated fixtures; startup reads/applies existing preferences without saving changed settings.
- Still pending: visual readability, mouse interaction, physical OS Escape delivery, resize/layout, glossary scrolling and exported glossary inclusion. Stats/Inventory scope remains unresolved. Main scene unchanged; M9 open. No staging, commit or push in this batch.


## M9 panel scrolling verification and stopping point (2026-12-10)

Read docs/AI-WORKFLOW.md alongside this status at session startup; the user prefers coherent implementation/test batches and a single consolidated manual acceptance pass after independent checks, subject to exact connector approvals.

- Latest patch shortens the paper help line, explicitly enables supporting-text scrolling and resets scroll position to the top on panel opening. Four additional assertions check help-text width at design scale, overflow/scrollability, downward scroll and reset on reopening.
- Current full validation: 93 scripts, zero errors/warnings, not truncated. Latest panel-test scene run: 57 checks, zero failures; exit 0, zero runtime errors/warnings. This includes the prior scripted Escape/focus and modal-blocking checks.
- Continue regression last passed 116 checks before this final help-text/scroll-reset patch. Do not describe the 57+116 checks as a single latest batch; the final patch has not had Continue rerun. Earlier combined batch confirmed real run_save.json and settings.cfg unchanged by SHA-256/existence comparison. No fresh hash comparison was made in the latest game-run call.
- Inspection found no export_presets.cfg. Folio reads res://docs/GLOSSARY.md at runtime; exported-build inclusion is unresolved. No export preset or export build was created. Project main scene remains scenes/m1/playground.tscn.
- Remaining acceptance gaps: visual readability, mouse/click/wheel behavior, physical OS keyboard delivery and resize layout. Source inspection and headless geometry/scroll checks do not establish visual acceptance. No manual acceptance of the new supporting panels has been supplied.
- Stop adding incidental scope. Next session should review the current slice, resolve its remaining independently testable gaps, and present one consolidated manual checklist only when appropriate. Keep Stats/Inventory data-source decisions, living presentation, music, asset quality and main-scene promotion separate. M9 remains open; roadmap completion checklist unchanged.
- Changes remain uncommitted. Several generated .uid files were already untracked during inspection; do not delete or stage them indiscriminately. No staging, commit, push or fresh remote verification in this record.


## Cloud CI, M9 commit and demo-plan handoff (2026-12-14, 00:15 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh committed and pushed the local M9 work as 602f7d1. It covers pause-to-Settings, panel resize/recenter, the glossary export plugin, expanded tests and the missing .uid files. GitHub main is now the source of truth: fb92842.
- PR #1 (7b749e6) added `.ci/run_tests.sh`, `.ci/run_editor_tests.gd` and `.github/workflows/godot-tests.yml`. Every push to main and every PR runs the full regression suite headless on official Godot 4.7.2 (standard Linux build), with no local approvals.
- CI result on fb92842:
  - M3: 5 print-based scripts ran.
  - M4: 7 scripts, 0 failures.
  - M5–M8: 291 checks, 0 failures.
  - M9: 12 SceneTree scripts plus the panel scene, 1,839 checks, 0 failures. This includes pause/Settings (422) and panels (150).
  - Expected and harmless: the C# MCP addon doesn't load in the non-.NET build.
- PR #2 (fb92842) added the rev 0.3 plan under docs/demo-plan/: MILESTONE-ROADMAP.md and GAME-DESIGN-MANUSCRIPT.md. The Word sources are in Drive › Game Creation.
  - Precedence: rev 0.3 overrides Game.docx (the questionnaire), which now carries a superseded banner.
  - Old master-prompt copies and Godot_Roadmap_Checklist were moved to Drive › Game Creation/Archive. Godot_Master_Prompt_v2.0 stays active.
- New this batch: docs/demo-plan/C0-EVIDENCE-MATRIX.md (M9 closes with carries, M10 is retired into the D-track) and D00-DEMO-CONTRACT-DRAFT.md (proposed defaults for Q03a–Q22). Both await Josh's approval.
- C0 manual pass still outstanding: supporting panels (readability, mouse/wheel, physical Escape), resize, and pause→Settings→Resume. The exported-package panel test is carried to D10.
- Workflow change: cloud agents work on branches and PRs, and CI is the automated gate. Josh does one manual pass per milestone. Local Godot MCP remains for visual/feel checks and editor-only tooling.
- Next decision ID: D-044 unless DECISIONS.md shows otherwise. Main scene unchanged. M9 remains open until C0 is approved.

## C0 closed, D00 approved (2026-12-14, 00:20 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh replied "approve all" to D00 and "pass" for all three C0 manual checks.
- D-044: D00 approved. The file is now docs/demo-plan/D00-DEMO-CONTRACT.md (renamed from the draft). All Q03a–Q22 defaults are adopted.
- D-045: C0 closed. **M9 closed with carries**; **M10 retired into the D-track**. Carries: exported glossary and exported-panel test → D10; dwell/living presentation and music → D07; Stats/Inventory → D03; main-scene promotion → D09/D10.
- Next: D01 (state/data and persistence contracts) and D04 (visual benchmark) run in parallel on separate branches. D04 needs one style approval from Josh before it scales up.
- Next decision ID: D-046.

## D01 state contracts on a branch (2026-12-14, 01:00 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d01/state-contracts` (from a9cfce5) adds docs/demo-plan/D01-STATE-CONTRACTS.md and a reference implementation in scripts/state/ (envelope, atomic store, profile, 8 × 9 inventory, Tower state, Tower recovery snapshot, Crypt run, save coordinator).
- New test scripts/debug/md01_state_contracts_test.gd: 117 checks, 0 failures locally. It covers the Crypt round trip, the Tower post-boss backup and exact crash restore, the shuffle for quit/death/abandon, new-run reset, corrupt-file fallback without deletion, and schema checks. It uses isolated user://test_fixtures/d01 paths and hashes the real run_save.json/settings.cfg before and after.
- Full local suite on Godot 4.7.2 headless: ALL TESTS PASSED (EditorScript batch 0 failures, every M9 SceneTree script 0 failures, panels 150/0, D01 117/0).
- Decisions D-046–D-051 are proposed, pending Josh's D01 acceptance. Nothing is wired into the menu or modes; M9 saves are unchanged. menu_preview.gd and the main scene are untouched.
- Open questions for Josh: are the consumable slots inside or beside the grid; is "death keeps all items" intended; does a Crypt run start with an empty inventory; is there one Crypt run at a time.
- Next decision ID: D-052.

## D01 updated with Josh's answers (2026-12-14, 01:30 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh answered the four D01 questions. PR #5 (branch `d01/state-contracts`) is updated, not merged.
- D-053 (Josh-directed): consumables are a separate 3-slot record (scripts/state/consumable_strip_state.gd), shown as a bottom-left HUD strip. They are no longer part of the 8 × 9 grid record.
- D-052: on Tower death, run pickups are dropped from the grid and strip, and entered-with items lose durability (placeholder 50% of max, balance TBD). This amends D00 Q04a for death (Josh-directed). Items now carry an origin `{run_id, floor_index}` and live durability. Proposed defaults: abandon = death; save and quit keeps everything; a 0-durability item stays equipped with its bonus disabled.
- Confirmed: a Crypt run starts with an empty inventory and strip (cards/relics only), and there is one Crypt run at a time. D-050 and D-051 wording updated to match (both still proposed entries in this PR).
- The D01 test now has 148 checks, 0 failures locally. It adds coverage for the death rule and the separate strip.
- Still open for Josh: whether quitting mid-floor should also drop pickups; whether the 0-durability rule is right; the penalty value is tuned in D05.
- Next decision ID: D-054.

## D01 accepted (2026-12-14, 00:50 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh accepted D01 (D-046–D-053). He confirmed: "save and quit" keeps everything wherever you quit; a 0-durability item stays equipped with its bonus disabled until repaired after the demo. Abandon follows the death rule. The 50% death penalty is tuned in D05.
- D04: Moonlit Pixel accepted; Josh called a2-menu "perfect" and asked to revisit the tower's scale after the demo (it should read larger). Recorded in PR #4.
- Next decision ID: D-056 (D-054 unused; D-055 is the D04 style decision).

## D04 style gate opened (2026-12-14, 00:45 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d04/style-gate` adds docs/demo-plan/D04-STYLE-GATE.md and six AI-generated concept stills in docs/demo-plan/media/d04/ (`.gdignore`d, so they are not imported).
- Three directions: A Moonlit Pixel (2D pixel sprites), B Ink and Moonlight (painted 2D with ink lines), C Lantern Low-Poly 3D (stylized real-time 3D). Each has a combat benchmark and a black-background menu trial.
- Waiting on Josh: pick A, B or C. No full asset set and no in-engine benchmark until then. The stills are not game-ready and need a D12 rights review.
- No scripts/ or scenes/ changes. Next decision ID: D-046 (to record the style pick).

## D04 style chosen: Moonlit Pixel (2026-12-14, 00:50 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- D-055: Josh picked Direction A, "Moonlit Pixel", with refinements: b-menu's tower composition drawn in A's pixel texture with darker stone, and green, purple and orange luminescent particles. a2-menu.jpg is the current menu target. B and C are retired. This ID skips ahead because D01 uses D-052+.
- Josh's mood references stay in his Drive. The public repo describes them in words only.
- Next D04 step: an in-engine pixel benchmark (one room, Gravewarden idle, one enemy, card frame, particle menu) at the 640×360 integer-scaled base, measured against Q13. AI stills need a hand-cleanup/palette-quantization pass first.
- No scripts/ or scenes/ changes. Next free decision ID after this branch: D-056 (once D01's IDs are confirmed).

## D04 in-engine pixel benchmark (2026-12-14, 01:10 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d04/engine-benchmark` adds scenes/d04/d04_pixel_benchmark.tscn. It renders at a 640×360 stage with nearest filtering and whole-number scaling (×2/×3/×4/×6), and has combat and menu views (Tab), an FPS/frame-time readout, and vsync off while the scene is open.
- Pipeline: 4 new AI source stills, plus a2-menu reused. tools/d04/pixelize.py downscales them and snaps them to the 36-colour palette in assets/d04/moonlit_palette.hex. The scene is rebuilt with scripts/d04/build_d04_benchmark.gd. Details are in docs/demo-plan/D04-BENCHMARK.md.
- New CI test scripts/debug/md04_pixel_benchmark_test.gd: 88 checks, 0 failures locally. The full suite passes locally on Godot 4.7.2.
- No changes to project.godot, the main scene, menu_preview.gd, scripts/combat or scripts/state.
- Waiting on Josh: the manual Q13 FPS check on his rig (steps in D04-BENCHMARK.md). Headless can't measure GPU FPS.
- No new decision IDs used. D02 holds D-056+, and the next D04 decision would start at D-060.
## D02 combat wheel (2026-12-14, 01:00 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d02/combat-wheel` from main 07c93af. New CombatWheelController adds the full wheel (Strike, Guard, Item, Order, Hand, Flee), card/item/target selection, clear rejection reasons, pause and animation handoff, and enemy intents as data. Combat stays untimed.
- Item consumes from the D01 3-slot strip. Order is disabled ("No companions."). Flee works in the Tower, forfeits rewards and is rejected in the Crypt and against bosses. The Spire panel gets the same wheel; fleeing there keeps the encounter and gives no loot.
- All six placeholder Gravewarden cards play through the wheel (Grave Dirt's disable_card is still unsupported, D-018).
- Test: scripts/debug/md02_combat_wheel_test.gd. Proposed decisions D-056–D-062, pending Josh's D02 acceptance. Next decision ID: D-063.
- Not done here: mid-fight saving (D08 hook: `turn_resolved`), real consumable content (D03), visuals (D04/D07).

## D02 accepted (2026-12-14, 01:20 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh ran the D02 manual check on branch d02/combat-wheel: all behavior as expected. (His first attempt was on main, which still had the old debug UI; PR bodies now include branch-switch steps.)
- Accepted: D-056–D-062. Placeholder consumables OK for now; Grave Dirt's disable_card deferred. Other open-question defaults stand: Flee always succeeds, no fleeing from bosses, fled encounters restart fresh, overflow discard at the start of the next turn.
- Outstanding: D04 benchmark FPS numbers from Josh's rig (Q13). Next decision ID: D-063.

## D03 stats, equipment and bounded inventory (2026-12-14, 01:45 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d03/inventory` from main 45171df. Adds placeholder derived stats (Endurance → HP, Agility → speed and flee chance, Luck → crit, which is unused), an 8×9 rectangle-item grid with move/rotate and named rejection reasons, placement-as-equipping, no bonus at 0 durability, the 3-slot strip wired to D02's Item action, tooltips as data, an inert Aquarium slot and a Tower-only starter kit. A Crypt run starts empty.
- Combat reads stats only through `Loadout.make_combatant()`. The Spire run still uses the fixed Warden, and D08 wires it in.
- Josh-directed change: Flee is now a seeded chance (50% + 3% per Agility above 5, 10–90%). A failure uses the turn and logs "Flee failed (NN%)". D02 doc updated.
- Inventory debug scene rewritten for mouse testing (drag, R rotate, B break, stash, test fight). New test scripts/debug/md03_inventory_test.gd: 215 checks. md02 updated for the Flee roll. Full suite passes locally on Godot 4.7.2.
- Proposed decisions D-063–D-071, pending Josh's D03 manual check. Next decision ID: D-072.

## D03 accepted (2026-12-14, 02:15 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh ran the D03 manual check on branch d03/inventory: all functions work. D-063–D-071 are decided; the seven open-question defaults stand unless he overrides them.
- D04 (PR #8): Q13 passes for combat on Josh's rig (2560×1440 monitor, 100% scale). Blur traced to Windows fullscreen 1-px gap and an unfittable 1440p window; fixed with exclusive fullscreen. Crisp art variant awaiting Josh's comparison; menu-view FPS still to collect.
- Next decision ID: D-072. Next milestones: D05 (Tower loop) and D06 (Crypt gauntlet) once D04 representative assets settle.
## D04 benchmark fixes (2026-12-14, 01:35 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh's first run of the PR #7 benchmark: 1510 FPS average at 1152×648 ×1 (embedded in the editor's Game tab, D3D12 Forward+, RTX 4070). The 141 ms worst was the startup hitch. F11 failed because embedded games can only be windowed.
- Branch `d04/benchmark-fixes`: the benchmark now detects embedding (`Engine.is_embedded_in_editor()`) and shows how to untick "Embed Game on Next Play" instead of trying fullscreen. It adds a 2 s warm-up, a Backspace reset, a 1% low, keys 1–4 for the 720p/1080p/1440p/4K window presets, and P to print and copy a one-line result.
- D04-BENCHMARK.md manual check rewritten: branch-switch steps, turning embedding off, the preset matrix, then back to main.
- Test md04_pixel_benchmark_test.gd: 116 checks, 0 failures. The full suite passes locally on Godot 4.7.2. No project settings, main scene, menu, combat or state changes. No new decision IDs.
- Waiting on Josh: the Q13 result lines from his rig.

## D04 benchmark: Q13 combat pass and blur fixes (2026-12-14, 02:20 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Q13 passes for combat on Josh's rig (RTX 4070, windowed, original art):
  - 720p ×2: 2791 avg / 902 1% low / 1.39 ms worst
  - 1080p ×3: 784 / 159 / 13.4 ms (worth one re-run)
  - 1440p ×4: 3050 / 928 / 1.55 ms
  - Menu-view numbers are still to collect.
- Blur: the new verify_d04_pixels.gd proves that the Godot path is a pixel-exact nearest upscale at every preset and at odd letterbox offsets.
  - Display cause: on Josh's 2560×1440 monitor (100% scale), a 2560×1440 window can't fit with its title bar, and Windows' plain Fullscreen is 1 px short. Both drop the scene to ×3. Preset 3 now uses exclusive fullscreen there, and F11 does too.
  - The readout shows the real client size, "(asked …)", DPI, scale % and 1:1.
- Art cause: the AI-derived tones look anti-aliased. The new crisp variant (tools/d04/pixelize.py --crisp → assets/d04/crisp/) uses 20 colours, removes noise, adds a 1 px selective outline on the sprites and stamps the card title on a flat plate. Press C in the benchmark to compare.
- md04 test: 237 checks, 0 failures. No project settings, main scene, menu, combat or state changes. No new decision IDs.
- Waiting on Josh: menu-view numbers, a 1440p exclusive fullscreen re-check, original vs crisp preference, and his monitor resolution and Windows scale % confirmed in the readout.

## D04 benchmark accepted (2026-12-14, 20:30 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Josh re-tested PR #8 at 2560×1440 exclusive fullscreen ×4: avg 3178 fps, 1% low 868, worst 4.03 ms, 1:1 yes. Blur fixed. He prefers the original art over the crisp variant (D-072).
- D04 benchmark gate is passed for the representative slice; production asset cleanup and attack/hurt/guard frames continue alongside D05–D07. Menu-view FPS still uncollected (low risk).
- Next decision ID: D-073. Next: D05 (10-floor Tower loop) and D06 (10-floor Crypt gauntlet).

## D06 Crypt gauntlet (2026-12-14, 21:30 local)

This entry is appended; earlier snapshots are retained as working memory and must not be trimmed.

- Branch `d06/crypt-gauntlet` (from main 56a0097): ten-floor multi-path Crypt gauntlet logic with a functional debug scene (`scenes/debug/crypt_gauntlet_debug.tscn`). Details in docs/demo-plan/D06-CRYPT-GAUNTLET.md.
- Content matrix: 4 enemy types, 1 boss, 5 events, 5 mysteries and 1 closed shop. All are placeholders.
- Josh directed that the shop stays closed ("Coming later", no stock): D-091, which amends D00 Q09.
- Seed set (12 seeds × 5 route policies): 47/60 auto-play wins. Every seed is completable from an empty start and every seed gives 5 distinct routes. Reloading at every room entry gives the same run.
- md06_crypt_gauntlet_test.gd: 426 checks, 0 failures. Full suite green on Godot 4.7.2.
- Shared files changed: none in scripts/combat, scripts/state or scripts/inventory. The docs change is additive only (one line added to D00 Q09). Menu, main scene, project settings and spire are untouched. The old M9 Crypt debug route is unchanged.
- Decisions D-090–D-097 are proposed (D-091 is Josh's). Next free ID after D05's range: D-098.
- Waiting on Josh: the D06 manual check and the 7 open questions (run length first).
