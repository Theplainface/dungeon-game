# Milestone Roadmap: MVP to Polished Demo

> Converted from `Polished_Demo_Milestone_Roadmap_v0_3.docx` (Google Drive › Game Creation). The Word file is the editable source; regenerate this copy when the Word file changes.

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

# Brief summary

Build a finished-looking Windows technical demo with one Gravewarden, ten Tower gameplay floors above a separate home base, ten multi-path Crypt floors, and a non-interactable Adventure scene. Combat remains untimed. Inventory is 8×9 cells; Aquarium is inactive. Tower crashes restore the exact interruption; deliberate quit/death/abandonment shuffles the Tower. Crypt run saving remains distinct. Preserve future economy/upgrade/repair integration hooks without implementing those future systems. Private validation and a separately approved public Steam demo remain the release sequence proposal. \[S1; S9\]

This document does not close M9/M10, resume implementation, approve purchases/assets/plugins, alter the repository, authorize a commit/push, or publish anything. It replaces the old calendar as a planning draft only. The original milestone history remains intact. \[S1: T4; S3; S4\]

# 1. What changed from the old roadmap

| Old assumption | New planning basis |
|----|----|
| One floor/area and two characters | Ten Tower gameplay floors above the home base; ten multi-path Crypt floors; one starter character with at least five cards. Adventure exists without interactive gameplay. |
| Placeholder art/audio, improve later | Finished-looking presentation is part of this demo; all existing assets are candidates for rework in a dedicated workshop. |
| Untimed tag-matching prototype | Retain untimed combat for the demo; the five-second timer is deferred. Matching/balance tuning can be scoped independently. |
| One shared run slot | Separate mode policies: Crypt active-run saving; Tower backup-only saves at the post-boss teleporter. No active Adventure progress save is required by the clarified non-interactable vignette; any slot can remain inactive. |
| Public demo as one event | Invite-only testing first is proposed; public page and Steam demo remain separate deliverables. |
| Five hours/week and December 2027 calendar | Latest answers give 10+ and potentially 18 hours/week; no current fixed deadline is confirmed. |

# 2. Last verified technical baseline—not a fresh repository audit

- As of the December 11 session: Godot 4.7.2 stable Mono; statically typed GDScript game code. The .NET tooling does not imply the gameplay requires a C# rewrite. \[S2; S4\]

- 96 scripts validated with zero errors/warnings. The broad regression ran 21 editor scripts and 12 M9 SceneTree scripts; the latter passed 1,689 checks. M3 diagnostics and M4–M8 counters are distinct categories. \[S4\]

- Pause/Settings tests passed 422 checks including failed Apply/Cancel/retry and gameplay/input blocking. This is not visual/audio or physical-keyboard acceptance. \[S4\]

- Real save remained absent and settings/configuration/glossary hashes were unchanged during reported protected batches. These are historical comparisons, not a December 13 filesystem inspection. \[S4\]

- M9/M10 remain open; main-scene promotion and Git actions remain unapproved. The packaged runtime panel test and manual acceptance were deferred. No verified standalone player executable was reported. \[S1: T4; S4\]

# 3. Scope buckets

| Bucket | Included or held |
|----|----|
| Demo intent | One Gravewarden; at least five cards; untimed Tower/Crypt combat; ten Tower gameplay floors above home base; ten multi-path Crypt floors; 8×9 Inventory; Stats; procedural variation; polished art/animation/audio; Windows, English, keyboard/mouse. |
| Atmosphere / visual-only | Non-interactable Adventure/fisherman scene; inactive Aquarium slot; optional crafting hints and greyed unavailable entries; scenery is not a functional store or economy. |
| Must be resolved before sizing is reliable | Remaining partials: Q02 duration/Crypt floor unit; Q03 crash/quit restoration; Q04 death/carryover edges; Q06 remaining consumable semantics. Q01/Q07 resolved; Q05/Q08 deferred. |
| Later full vision | Floor 20 fishing/rod interaction; remaining Tower floors toward historical 111; later Adventure locations; actual fishing/Aquarium puzzle/crafting/pets; expanded roster/cards/items; robust equipment; real Tower shops; quests/mods/Workshop; multiplayer/PvP/leaderboards. |
| Not promised | Cloud, demo-to-full-game save transfer, controller/Deck/Linux/ARM/touch, telemetry services, extra languages, an automatically fixed date, or access to every listed future feature. |

# 4. Sequenced milestones and evidence gates

Use D00–D12 as a new demo-production track to avoid pretending historical M11 has already been accepted. C0 explicitly closes or carries M9/M10. Effort bands below are speculative planning allowances, not measured productivity or delivery commitments. A reference image, passing unit tests, and an approved player experience are different kinds of evidence.

| ID | Deliverable | Depends on | Effort band |
|----|----|----|----|
| C0 | Close/rebaseline legacy M9 and M10 | Before new production | 8–16 h |
| D00 | Freeze the demo contract | C0 may remain open with explicit carries | 12–24 h |
| D01 | State/data and persistence design | D00 | 24–56 h |
| D02 | Untimed combat and complete action wheel | D00; D01 contracts | 32–72 h |
| D03 | Stats, equipment and bounded inventory | D01; D02 interfaces | 32–80 h |
| D04 | Visual benchmark and asset workshop | D00; can parallel contract work after scope settles | 48–104 h |
| D05 | Ten-floor Turris Deorum loop | D01–D04 representative interfaces/assets | 40–88 h |
| D06 | Ten-floor multi-path Crypt gauntlet | D01–D04; independent of Tower content once shared systems stable | 40–88 h |
| D07 | Production UI, menu, animation and audio | D04 benchmark; D02/D03 state contracts | 40–96 h |
| D08 | Mode saves and recovery integration | D01; D05/D06 contracts | 24–56 h |
| D09 | First-time flow and Adventure vignette | D02–D08 sufficient integration | 16–40 h |
| D10 | Windows release candidate and QA | D05–D09 | 40–88 h |
| D11 | Invite-only feedback and iteration | D10; testers recruited earlier | 16–40 h |
| D12 | Steam-ready public demo and page | D10; D11 recommended; Steam onboarding may begin earlier with approval | 16–40 h |

# C0. Close/rebaseline legacy M9 and M10

Entry/dependencies: Before new production. Source trace: S1 T4; S3; S4. Provisional effort: 8–16 hours.

## Deliverables

Reconcile legacy scope with one-character polished-demo direction; inspect actual repo/Git state later; preserve open acceptance and deferred package test; identify authorized docs/commit work.

## Exit evidence

An evidence matrix states implemented/tested/accepted/committed separately. M9/M10 close only with explicit acceptance, or remain open with named carries.

## Boundary

No forced second character; no implied commit, push, promotion, or retesting of deferred work.

# D00. Freeze the demo contract

Entry/dependencies: C0 may remain open with explicit carries. Source trace: A–C, R–T. Provisional effort: 12–24 hours.

## Deliverables

Apply confirmed Q01–Q08 decisions. Resolve remaining recovery/reset contracts and consumable semantics, bounded Crypt pathway budgets and whole-demo pacing, private/public sequence, and a countable must-have/cut list. Do not reopen the deferred timer or economy.

## Exit evidence

A stranger-facing scope, mode matrix, item-transfer table, target experience, and dependency map are approved; blocking questions resolved or affected work parked.

## Boundary

No invented economy, lore, release date, or full-game feature expansion.

# D01. State/data and persistence design

Entry/dependencies: D00. Source trace: D, H–I, O; S4. Provisional effort: 24–56 hours.

## Deliverables

Separate profile, continuing Tower state, Crypt active-run snapshots, post-boss checkpoints, settings and exact-interruption recovery data. Define a distinct clean-exit/death shuffle path and emergency-recovery path. Specify per-mode save adapters, session/pause ownership, floor identity and 8×9 inventory data. Reserve narrow future hooks for economy/upgrades/repairs without implementing them.

## Exit evidence

Written contracts and isolated fixtures distinguish Crypt save/resume, Tower post-boss backups/crash restoration and new-run reset. Cards/relics alone carry across Crypt runs. No new active Adventure save is needed unless later justified.

## Boundary

Design and representative implementation only; player-facing save flow completes in D08.

# D02. Untimed combat and complete action wheel

Entry/dependencies: D00; D01 contracts. Source trace: D1–D5, I2. Provisional effort: 32–72 hours.

## Deliverables

Retain untimed decisions; implement complete wheel states, card/target interactions, Item/Order/Flee rules, telegraphs, invalid actions and pause/animation handoffs. Scope matching/balance changes separately from the deferred clock.

## Exit evidence

All authorized actions and at least five Gravewarden cards work; tests cover action/target/pause/animation states. No countdown or timeout penalty exists in this demo; gameplay/input remain blocked while Settings is open.

## Boundary

No decision timer, timeout system, later roster or tactical-puzzle boss expansion; no copied Persona artwork.

# D03. Stats, equipment and bounded inventory

Entry/dependencies: D01; D02 interfaces. Source trace: H–I, L2. Provisional effort: 32–80 hours.

## Deliverables

Define Endurance/Agility/Luck display/derived-data mapping, 8×9 grid and context-appropriate fitting item shapes, rotation/movement, placement-as-equipping, consumable-slot rule and tooltips. Aquarium slot is inactive. Reserve optional future durability/economy/upgrade hooks; do not build their full systems.

## Exit evidence

Placement, bounds, overlap, movement/rotation, agreed use/equip/stat effects and mode boundaries are tested. Crypt new-run carryover is limited to already-owned entry cards/relics, unlocked only in Tower. Grid placement equips equipment; accepted move/remove operations must keep supported stat effects consistent. Tower retains its own state under the agreed reset rules. Aquarium has no gameplay effect. Starter kit supports completion without required drops.

## Boundary

No full crafting, item catalog, fish puzzle system, or unapproved robust equipment ecosystem.

# D04. Visual benchmark and asset workshop

Entry/dependencies: D00; can parallel contract work after scope settles. Source trace: K, N, P2. Provisional effort: 48–104 hours.

## Deliverables

Run a single coherent workshop: palette/style guide, reference-derived original UI, one dungeon room/enemy/card/character treatment, black-menu composition trial, animation and export pipeline.

## Exit evidence

An agreed in-engine benchmark demonstrates the chosen quality; source files, sizes, palettes, animation lists, rights/provenance and performance budget are recorded.

## Boundary

This is a representative benchmark, not a claim that one generated still yields game-ready animated assets. No direct copying of reference games.

# D05. Ten-floor Turris Deorum loop

Entry/dependencies: D01–D04 representative interfaces/assets. Source trace: B2, E, H1, L2. Provisional effort: 40–88 hours.

## Deliverables

Build ten gameplay floors above the separate home base; bounded procedural generation/mapping; selected hazards/events/secrets; mobile insect enemies with agreed states; health, stairs/lever and a gameplay-floor-10 boss/portal. Keep future repair/durability integration optional; no active economy is assumed.

## Exit evidence

Ten gameplay floors above the non-counted base are completable from the starter kit across a documented seed set; connectivity, spawn, exit and reveal invariants pass. Boss unlocks teleporter access; crashes restore the exact interruption, while intentional quit/death/abandonment triggers Tower reshuffling. The recovery mechanism must not be presented as normal Save and return.

## Boundary

Every stalk/flee/call-for-help behavior must be scoped; no full 111-floor campaign, live Tower stores, or crafting.

# D06. Ten-floor multi-path Crypt gauntlet

Entry/dependencies: D01–D04; independent of Tower content once shared systems stable. Source trace: B3, F, H. Provisional effort: 40–88 hours.

## Deliverables

Replace debug routing with animated corridor/three-mouth selection, hidden-information rules, ten multi-path floors ending in terminal forks, bounded multi-path floor layouts/encounters/events/mysteries and a final encounter. A terminal fork follows each completed floor. Keep future shop/economy contracts attachable; functioning commerce waits for the post-demo workshop unless separately approved.

## Exit evidence

A complete ten-floor gauntlet works with the agreed content matrix and reset rules; routes vary while required completion remains possible; no persistent demo rewards promised.

## Boundary

No infinite content requirement, deeper-floor teleport events, leaderboards or cosmetic unlock production.

# D07. Production UI, menu, animation and audio

Entry/dependencies: D04 benchmark; D02/D03 state contracts. Source trace: K–N. Provisional effort: 40–96 hours.

## Deliverables

Produce dynamic mode sprites on black; hidden circular/triangle guides determine sprite arc paths but never appear as graphics. Add weighty focus/movement, fades, gameplay UI, animations, volume buses, eerie/weighty cues, scoped dwell-volume behavior and agreed defeat/pause audio.

## Exit evidence

The approved asset checklist is complete in the playable build; focus is visible/audible, invalid actions are legible, animations do not block state transitions, and sound mixes are reviewed by a human listener.

## Boundary

Keep optional synchronized composition out unless reapproved; no recreated copyrighted audio samples; no hidden unfinished mandatory UI.

# D08. Mode saves and recovery integration

Entry/dependencies: D01; D05/D06 contracts. Source trace: O, E5, H1. Provisional effort: 24–56 hours.

## Deliverables

Replace shared-slot UX with mode-specific policy: Crypt explicit active-run save/resume; Tower post-boss teleporter backup plus a distinct exact-interruption crash-recovery mechanism, not a normal save-and-quit slot. Persist the agreed Tower continuation state and Crypt snapshot; enforce owned-before-entry cards/relics-only Crypt carryover, with no Crypt unlocks. Implement corruption/version recovery and retain settings.

## Exit evidence

Mode policies cannot overwrite one another. Isolated tests cover Crypt resume versus fresh run, Tower crash recovery versus intentional quit/death, post-boss save eligibility and non-destructive failure. Exact interrupted-state restoration is the target; define and test durability granularity and abnormal-termination classification before claiming that target is met. Test crash recovery against deliberate quit/death reshuffling independently.

## Boundary

No Cloud or demo-to-full-game compatibility promise; legacy safe-point save behavior is not presumed correct for the new contract.

# D09. First-time flow and Adventure vignette

Entry/dependencies: D02–D08 sufficient integration. Source trace: C, G, J, H2. Provisional effort: 16–40 hours.

## Deliverables

One-character selection, compact skippable untimed teaching, controls/Folio, a non-interactable Adventure scene with polished fisherman fishing/smoking idle, visible exit/return and coherent Tower/Crypt endings. Interaction unlock remains at level 20 outside this demo.

## Exit evidence

A new player can start, learn, finish Tower/Crypt, retry/switch/quit, and leave the non-interactable Adventure scene. No fishing/Aquarium gameplay, dev glossary, calibration or accidental debug path is exposed.

## Boundary

Full opening cinematic, walkable mode hub and guide-spirit framework remain later unless explicitly brought forward.

# D10. Windows release candidate and QA

Entry/dependencies: D05–D09. Source trace: N–P, S. Provisional effort: 40–88 hours.

## Deliverables

Create real release export, clean-machine package/dependencies, bounded resolution/scale test matrix, actual input/audio/rendering QA, performance measurements, log/repro capture, saves and update/rollback validation.

## Exit evidence

Zero unresolved release-blocking crashes/softlocks/save loss; supported controls/platforms verified in an installed build; desired 100 FPS measured at the agreed rig/settings; claims match evidence.

## Boundary

Headless checks do not certify visual fidelity, audio quality or physical input. The deferred exported-panel check needs an explicit revisit or an accepted replacement test.

# D11. Invite-only feedback and iteration

Entry/dependencies: D10; testers recruited earlier. Source trace: A4/A5, S. Provisional effort: 16–40 hours.

## Deliverables

Deliver the approved private Windows candidate to at least ten people, or use approved Steam Playtest route; gather structured comprehension, completion, defects and replay-interest feedback; fix agreed blockers.

## Exit evidence

At least ten independent feedback responses are collected, severe issues are triaged, mode completion is observed, and one final consolidated candidate is reviewed by Josh.

## Boundary

No unconsented telemetry, public download, automatic Steam submission or demand for many tiny user review steps.

# D12. Steam-ready public demo and page

Entry/dependencies: D10; D11 recommended; Steam onboarding may begin earlier with approval. Source trace: A1, Q, P5. Provisional effort: 16–40 hours.

## Deliverables

After private readiness: onboarding/app setup, base-game page and optional demo page choice, app/depot/build configuration, original marketing art, actual screenshots/trailer, AI/rights disclosures, support and review.

## Exit evidence

Applicable store/build checklists and Valve reviews are complete, clean Steam install works, store claims match the demo, and Josh explicitly approves public release.

## Boundary

No optional Steam feature integrations are presumed required; no generated fake gameplay screenshots; no schedule assumes instant platform approval.

# 5. Dependency and batching plan

C0 + D00 establish the contract. D01 defines shared state/data. D02 and D03 build untimed mechanics and the 8×9 inventory; D04 establishes the representative art pipeline early rather than leaving visual feasibility to the end. D05 and D06 share systems but own separate content. D07 integrates production presentation. D08 implements the final save rules. D09 supplies the coherent player journey. D10 hardens an actual Windows release. D11 gathers private feedback. D12 handles public Steam readiness. Some work overlaps, but dependencies still have to be honored.

- Batch by coherent player outcome, not by individual tool call. Use an exact file/asset manifest and independent checks before one consolidated user handoff.

- Keep code/data, generated source assets, processed runtime assets, save fixtures, build artifacts and release evidence distinct. Version accepted art settings and content schemas.

- Preserve tool-specific confirmation gates. Installs, paid generation, data-sharing services, source writes, launches, commits, pushes and platform releases remain separate actions when required.

- Never treat a connector timeout as a failed game test or as proof of cleanup. Persist a running manifest/result checkpoint and inspect before retrying.

- The previously proposed dwell-only change is not implemented and is not automatically next: its value depends on the redesigned menu contract.

# 6. Provisional effort and calendar—not a promise

The unrecalibrated revision-0.1 milestone allowances total 388–888 effort hours. Adding a separately visible 25% cross-system/rework reserve gives approximately 485–1110 hours. These are low-confidence estimates based on scope decomposition and engineering judgment, not inferred from short sessions, assertion counts, or the assistant’s historical fix rate. Routine implementation/testing is included in individual bands; the reserve covers additional integration and revision.

| Assumed sustained capacity | Arithmetic planning range | Interpretation |
|----|----|----|
| 10 h/week | 49–111 weeks | Excludes waiting for platform review, unavailable services, and any newly added scope. |
| 18 h/week | 27–62 weeks | Excludes waiting for platform review, unavailable services, and any newly added scope. |

This is a months-to-year-scale production effort under the current quality and content goals, not a few more technical menu sessions. AI-assisted implementation may reduce repetitive authoring; it does not eliminate art consistency work, animation cleanup, design iteration, asset rights checks, audio review or first-time playtesting. A low budget and no interim style checkpoint can enlarge the rework band.

Re-estimation gate: finish D00 and one D04 visual benchmark plus one representative combat/encounter slice. Record actual focused hours, integration defects, asset rejection/rework and test time. Then replace these bands. No public date or festival edition should be promised before that calibration.

Revision 0.3 sizing note: exact mid-floor crash recovery is additional work beyond a post-boss checkpoint. Crypt floors contain multiple pathways rather than a single fork/encounter, while the 30–60-minute budget covers the whole demo. Re-estimate recovery and content/pacing work before treating the inherited bands as actionable.

# 7. Tools and resources that can accelerate delivery

| Priority | Approach | Benefit and constraint |
|----|----|----|
| Use first | Existing Godot MCP tools and current regression scripts | Batch known edits, validate typed GDScript, run fixture-isolated checks, keep persistent summaries. Do not migrate a working test suite just for a new plugin. |
| Use first | Godot command-line exports and local test/build scripts | Repeatable player builds and evidence, with pinned engine/templates. An export preset is required; headless is not visual acceptance. \[S8\] |
| Use first | Godot AnimationPlayer and reusable UI/animation/audio scenes | Reuse authored transitions and state feedback rather than write bespoke effects for each screen. \[S8\] |
| Use first | Resource-based content templates and validation | Generate variations from bounded schemas for floors, enemies, cards and rooms; validate IDs, reachability, starter-kit completion and dependency rules. |
| Use first | AI image generation plus asset-processing conventions | Generate approved original sprite/icon/texture studies in batches, then normalize canvas, palette, transparency and frame naming. Asset generation is a later workshop action, not performed here. |
| Evaluate | GitHub-hosted CI or a local one-command release check | Automate repeatable tests, build manifests and artifacts if permitted; never upload user saves, secrets or licensed source assets blindly. No workflow was installed by this task. |
| Evaluate only after measurement | Testing/behavior-tree/editor plugins or external art/audio tools | Select only when a specific bottleneck is shown; verify Godot version compatibility, license, automation interface and maintenance cost before installing. |
| Required process | Human visual/audio/input QA and at least ten testers | Replaces repeated micro-approvals with structured evidence, not with claims that headless tests can judge polish. |

No audio-generation, animation-generation or Blender integration has been verified for this environment. Availability, export rights, API access, cost and review steps must be checked before promising automated sound/music or animated assets. Treat Re:Zero/Persona/Underkeep as descriptive references, not downloadable production assets.

# 8. Risk and release policy

| Risk | Control |
|----|----|
| Procedural variation dominates scope | Fix a finite room/content matrix, seed set and invariants; defer exhaustive robust generation. |
| Action/state and persistence changes invalidate prior tests | Keep legacy evidence distinct; add mode/action/state contracts before altering balance. The demo has no clock. |
| Visual/audio expectations outrun low-budget pipeline | Approve one representative style/pipeline benchmark before producing the full asset set. |
| Save changes destroy real data | Use isolated fixture paths and per-mode schema validation; default to non-destructive recovery and explicit migration approval. |
| Final-only user review hides aesthetic mismatch | Recommend one optional consolidated style benchmark; otherwise recruit early independent viewers and reserve more final revision time. |
| All resolutions/100 FPS are untestable promises | Replace unlimited coverage with an approved finite matrix and measured benchmark. |
| Invite-only/public release conflated | Keep private delivery, platform submission, Coming Soon and public demo as separate gates. |
| Generated assets mistaken for rights clearance | Track tool/model/terms/date/provenance and transformations; audit content and disclosures before shipping. |

Recommended blockers: unresolved reproducible crash/softlock/save-loss, inability to complete a promised mode, missing dependency on a clean Windows install, or a store feature claim not supported by the build. Proposed targets are not proof of quality. Aesthetic/audio acceptance still belongs to human review; Josh’s final public-release approval remains required unless explicitly changed.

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
