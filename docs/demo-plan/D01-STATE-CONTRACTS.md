# D01: State and persistence contracts

Prepared 2026-12-14 on branch `d01/state-contracts`. Status: accepted by Josh 2026-12-14. It implements D00 (D-044) rules Q03a, Q04a, Q06a and Q21, plus Josh's D01 answers of 2026-12-14. Those answers amend Q04a for death, make durability real data, and move consumables into a separate strip. New choices are logged as D-046–D-053 in docs/DECISIONS.md.

D01 is design plus a small reference implementation (`scripts/state/`) with tests. Nothing here is wired into the menu or the modes yet. The player-facing save flow is D08.

## Records at a glance

Every run-related record is its own file. Production root: `user://saves/`. Tests use `user://test_fixtures/d01/...`.

| Record | File | Holds | Written when | Reset by |
|---|---|---|---|---|
| Profile | `profile.json` | Owned cards and relics, unlock flags, reserved hooks | A Tower card or relic is granted | Nothing in the demo |
| Tower state | `tower.json` | Continuing Tower: seed, commit, floor identities, location, HP, inventory, consumable strip | New run, teleporter checkpoint, clean exit/death/abandon, restore | New Tower run |
| Tower checkpoint | `tower_checkpoint.json` | Copy of the Tower state at the last checkpoint: home base at run start, then the post-boss teleporter | New run, teleporter activation | New Tower run |
| Tower recovery | `tower_recovery.json` | Exact interruption snapshot: Tower state plus combat state | Every room entry and after every combat turn | Goes stale at the next Tower commit |
| Crypt run | `crypt_run.json` | One active Crypt run: seed, floor, route, entry collection, HP, inventory, consumable strip, status | Every room entry, Save and quit, run end | New Crypt run |
| Settings | `user://settings.cfg` (unchanged) | Volume, mute, fullscreen, reduced motion | Apply in Settings | Never by a run |

Adventure has no save in the demo.

## Envelope and schema versioning

Each JSON file is one envelope:

```json
{"format": "resolut-save", "schema": 1, "kind": "tower", "revision": 7, "payload": { ... }}
```

- `kind` is one of: profile, tower, tower_checkpoint, tower_recovery, crypt_run.
- `revision` goes up by 1 on every write of that file.
- A newer `schema` is never read or overwritten; the player sees "made by a newer version". An older `schema` runs through a migration table (none exist yet). If no migration exists, the file is treated as invalid.
- Numbers come back from JSON as floats, so integer fields are checked as whole numbers. 64-bit seeds are stored as decimal strings.
- Each record class checks its own payload exactly: no missing or extra keys, ranges enforced. A file that is valid JSON but has a bad payload counts as corrupt.
- Content ids (cards, items) are checked against ContentRegistry by the mode adapter during restore (D03/D08), not by the record classes.

## Atomic write and backup

Every file has three paths: `X`, `X.bak` (the previous valid write) and `X.tmp` (staging).

1. Write `X.tmp`, flush, read it back and compare.
2. If `X` is valid, it becomes `X.bak` (the old `.bak` is replaced).
3. Rename `X.tmp` to `X`.

A crash at any step leaves `X` or `X.bak` valid. A leftover `.tmp` is never trusted; the next write overwrites it. A write is refused while `X` exists but is invalid, so a bad file is never overwritten without the player choosing.

## Profile

- `owned_cards`, `owned_relics`: id lists. Only Tower grants them (`grant_card(id, "tower")`); any other source is refused.
- `unlocks`: `{"adventure": false}`. Adventure unlocks at level 20, outside the demo.
- `reserved`: `{"economy": null, "upgrades": null, "repairs": null}`. See Reserved hooks.
- Never changed by a shuffle, death, new run or Crypt run.

## Tower state and floor identity

- Floor identity = `tower_seed` + `floor_index` (1–10) + `shuffle_epoch`, which produce `layout_seed`. `generation_version` is stored so a generator change can be detected rather than silently producing a different floor.
- All 10 floor identities exist from the start of a run. A map fragment can then reveal a higher floor that won't change unless a shuffle rerolls it.
- Per floor: `revealed_rooms` and `cleared_encounters`.
- `location`: floor (0 = home base), room id, cell, facing.
- `checkpoint_floor`: 0 (home base) until the post-boss teleporter is activated, then 10.
- `inventory` and `consumables`: the Tower inventory and consumable strip belong to the continuing Tower state, not the profile.
- Run id: `tower:<seed>:<shuffle_epoch>`, which changes at every shuffle. Every item records the run that picked it up (see Inventory). After a clean end, the previous climb's pickups count as items the player entered with.
- `commit`: a counter raised on every `tower.json` write. It decides whether a recovery snapshot is current (see below).

## Two end paths

| | Clean exit, death or abandon | Unclean exit: crash or forced kill (Q03a) |
|---|---|---|
| Trigger | Player quits to menu, dies, or abandons | Process ends without a clean exit |
| What happens | Shuffle: floors above `checkpoint_floor` get new layout seeds and lose reveal/clear progress. Player returns to the checkpoint (home base or teleporter). HP is set to full. Items follow the table below. | Nothing is written at exit |
| Kept | Profile cards and relics, floors at or below the checkpoint, items per the table below | Everything, exactly as of the last autosave |
| Commit | `commit` + 1, then one atomic write of `tower.json` | None |
| Next launch | "Continue" from the shuffled state | "Resume interrupted run" from `tower_recovery.json` |

Items by end reason (`TowerState.END_RULES`, D-052):

| End reason | Run pickups (grid and strip) | Items entered with | Status |
|---|---|---|---|
| Death | Dropped | Kept; each loses `DEATH_DURABILITY_PENALTY_FRACTION` × max durability (placeholder 50%, balance TBD), minimum 0 | Josh-directed; amends D00 Q04a |
| Abandon | Dropped | Kept with the same durability loss | Default (same as death), accepted with D01 |
| Quit (save and quit) | Kept; they become entered-with items for the next climb | Kept, no durability loss | Confirmed by Josh 2026-12-14 |
| Crash | Restored exactly | Restored exactly | Q03a |

"Run pickup" means any grid item or consumable whose `origin.run_id` equals the current run id. Profile cards and relics are never touched by any end path.

Rules:

- A recovery snapshot is offered only if its `tower_seed` and `commit` match `tower.json`. Every clean end, checkpoint, new run and restore raises `commit`, so an old snapshot can never bypass a shuffle.
- On death, the shuffle commit is written before the defeat screen appears. Killing the game at the defeat screen therefore can't undo the death.
- Resuming an interrupted run keeps the same session id and keeps autosaving to the same file.
- Recovery is tested against forced process kills. Power loss is best-effort: it depends on the OS honoring flush and rename.
- If the game crashed between steps 2 and 3 of an autosave (`tower_recovery.json` missing, `.bak` valid and current), the `.bak` is resumed. It is the previous exact snapshot.

## Tower checkpoint (post-boss teleporter)

- The teleporter can only be activated after the floor-10 boss is defeated. Activation sets `checkpoint_floor = 10` and writes `tower_checkpoint.json`, then `tower.json`.
- A new run writes the home-base state as its floor-0 checkpoint, so the checkpoint file always belongs to the current run.
- The checkpoint is a backup. It is used only on the recovery screen (see Corrupt or invalid saves). Crash recovery uses the exact snapshot, not the checkpoint.

## Crypt active run

- One active run at a time (confirmed by Josh). Starting a new one replaces it after a confirm (D08). Fields: `run_seed`, `generation_version`, `status` (`active` or `ended`), `floor_index` (1–10), `room_id`, `route` (one `{floor_index, choice_index}` per fork choice), `entry_collection`, `player` HP, `inventory`, `consumables`.
- Floor identity = `run_seed` + `floor_index`. The route so far tells the D06 generator which forks come next.
- `entry_collection` is copied from the profile when the run starts. Cards unlocked in Tower while a Crypt run is saved don't join that run, and nothing found in Crypt is written to the profile.
- Autosaves at every room entry and on Save and quit. A crash therefore resumes like a normal Continue; Crypt needs no separate recovery file.
- Death, abandon or victory sets `status = "ended"`. The file is kept, and the menu then offers only a new run.
- A new Crypt run starts with the current profile collection, an empty inventory, an empty consumable strip and full HP (confirmed by Josh). No Tower items come along.

## Inventory (8 × 9)

```json
{"columns": 8, "rows": 9,
 "grid": [{"instance_id": "i1", "item_id": "rusted_blade", "cell": [0, 0], "size": [1, 3],
           "durability": 100, "max_durability": 100,
           "origin": {"run_id": "tower:4242:0", "floor_index": 3},
           "upgrade_level": null}]}
```

- Placing an item in the grid equips it. Placements must stay inside 8 × 9, can't overlap, and need unique instance ids.
- `origin` records the run (`run_id`) and floor that picked the item up. The starting kit uses `"starter"`. This tag drives the death rule.
- `durability` (0 to `max_durability`) is real data in schema 1 (D-052). In the demo it only goes down, because repairs are deferred (D00).
- At 0 durability the item stays in the grid but its stat bonus is disabled until it is repaired after the demo (confirmed, D-052). `bonus_item_ids()` lists only items whose bonus applies. D03 reads it.
- The Aquarium slot has no function, so it has no data.

## Consumable strip (3 slots, Q06a)

```json
{"slots": [{"instance_id": "c1", "item_id": "minor_tonic", "origin": {"run_id": "starter", "floor_index": 0}}, null, null]}
```

- This is a separate record from the 8 × 9 grid (Josh, D-053). The HUD shows it as a strip of 3 one-item slots at the bottom-left of the screen (`HUD_ANCHOR = "bottom_left"`; D03 data, D07 presentation).
- Using a consumable from the Item wheel action returns its item id and empties the slot. Consumables have no durability.
- Grid and strip share one instance-id space; a saved clash is rejected.

## Corrupt or invalid saves (Q21)

1. Reading never changes files. A file that is missing beside a valid `.bak`, unreadable, malformed, wrong kind, from a newer schema or has a bad payload produces `recovery_needed` plus the last valid fallback.
2. The recovery screen offers "Restore last checkpoint" (when a fallback exists) and "Start new run".
3. Either choice first renames the bad file to `X.invalid-N` (keeping its bytes for bug reports), then writes. Saves are never deleted.

Fallback choice:

- Tower: the newer of `tower.json.bak` and `tower_checkpoint.json` (higher `commit`; ties go to the checkpoint). If `tower_recovery.json` is the damaged file, the previous autosave is offered when it is still current, otherwise `tower.json`.
- Crypt: `crypt_run.json.bak`, which is the previous room's autosave.
- Profile (D08 detail): `profile.json.bak`. Without a valid profile, no run may grant cards until the player resolves the screen.

## Per-mode adapters and session ownership

- The mode host (`menu_mode_host.gd` today) owns the single active session: its mode, session id and pause state. Only one session runs at a time. Leaving Tower for the menu is a clean exit, so it shuffles.
- Each mode has one save adapter that keeps the existing M9 method names: `can_save_run()`, `export_run_state()`, `validate_run_state()`, `restore_run_state()`. D08 adds a Tower adapter (tower and recovery records) and a Crypt adapter (crypt_run record). Adventure has none.
- Autosaves are triggered only by the adapter at the defined points: room entry, after a combat turn resolves, or a Crypt room entry. They run only once the state is settled (no movement or animation mid-flight). Pausing or opening Settings never triggers one and never writes run files.
- Combat state in a snapshot is an opaque object owned by the D02 combat session, with its own export, validate and restore functions.
- D05 (D-080, proposed): a snapshot also has `floor`, which is null or the floor runtime object (step count, lever, used events, opened secrets, looted chests, insect positions and states). It is owned by the Tower run (`TowerRun.runtime_to_dict` / `validate_floor_runtime`). Combat in a Tower snapshot is the D05 fight journal: seed, inputs and log hash, replayed on resume.
- Grants go through the profile, saved right away (`save_profile`), so a card picked up just before a crash is kept.

## Reserved hooks (not implemented)

- Profile `reserved.economy`, `reserved.upgrades`, `reserved.repairs`.
- Item placement `upgrade_level`.

Durability is no longer a hook; it is live data (D-052). Repairs stay deferred. Schema 1 accepts only `null` for the hooks above, so no demo feature can depend on them. A later system enables them with a schema bump and a migration.

## M9 saves (migration plan for D08)

- `user://run_save.json` (format `dungeon-game-run` v1, prototype payloads) is not converted. The M6/M7 prototype states don't match the 10-floor modes. D08 leaves the file untouched and never writes it again. D01 code never reads or writes it, and the D01 envelope check rejects that format.
- `user://settings.cfg` (MenuSettings v1) stays where it is. New settings from D07 bump it to v2 with a key-by-key migration that keeps the four existing values.
- The M9 "Save and return" prompt and Continue button are replaced in D08 by Continue / Resume interrupted run / recovery screen choices driven by `SaveCoordinator`.

## Code and tests

| File | Role |
|---|---|
| `scripts/state/state_envelope.gd` | Envelope, schema check, JSON number helpers |
| `scripts/state/state_store.gd` | Atomic write, `.bak`, read with fallback, keep invalid files aside |
| `scripts/state/profile_state.gd` | Profile record, Tower-only grants |
| `scripts/state/inventory_state.gd` | 8 × 9 grid, item origin, durability and the death-rule helpers |
| `scripts/state/consumable_strip_state.gd` | Separate 3-slot consumable strip (bottom-left HUD) |
| `scripts/state/tower_state.gd` | Tower state, floor identity, run id, end rules, shuffle, commit match |
| `scripts/state/tower_recovery.gd` | Recovery snapshot record |
| `scripts/state/crypt_run_state.gd` | Crypt active-run record |
| `scripts/state/save_coordinator.gd` | File layout, launch decisions, end paths, recovery-screen actions |
| `scripts/debug/md01_state_contracts_test.gd` | 148 checks in isolated fixtures |

The test covers: Crypt save/resume round trip; Tower post-boss backup and exact crash restore, including mid-combat and mid-write; the shuffle for quit, death and abandon (floors and HP reset, profile kept; quit keeps pickups, death and abandon drop them); the death rule (pickups dropped from grid and strip, entered-with items kept with a 50% durability loss, 0-durability items kept but with no bonus, profile untouched); the separate consumable strip; shuffle after the checkpoint; new-run reset; corrupt and invalid-payload files falling back to the last valid checkpoint without deletion; schema version checks; and a SHA-256 check that real `user://run_save.json`, `user://settings.cfg` and `user://saves/*` are unchanged.

## Remaining open item

- Balance: the death penalty is a placeholder 50% of max durability (`DEATH_DURABILITY_PENALTY_FRACTION`). It gets tuned in D05.

Answered 2026-12-14: the consumable strip is separate from the grid at the bottom-left of the screen; death drops run pickups and costs entered-with items durability; a Crypt run starts with an empty inventory; there is one Crypt run at a time. Also answered 2026-12-14: "save and quit" keeps everything wherever you quit, and a 0-durability item stays equipped with its bonus disabled until repaired after the demo.
