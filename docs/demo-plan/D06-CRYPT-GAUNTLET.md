# D06 — Ten-floor multi-path Crypt gauntlet

Status: proposed (decisions D-090–D-097; D-091 is Josh-directed). Gameplay logic plus a functional debug presentation. The animated corridor and three-mouth art are D07; this milestone leaves a hook for them.

## How it fits together

| File | Job |
|---|---|
| `scripts/crypt/crypt_gauntlet_content.gd` | The placeholder content matrix (enemies, boss, events, mysteries, closed shop) |
| `scripts/crypt/crypt_floor_generator.gd` | Seeded, bounded floor layouts, the omens shown at forks, and a validator |
| `scripts/crypt/crypt_gauntlet_run.gd` | The run controller: route, rooms, combat, autosave, resume, debug jumps |
| `scripts/crypt/crypt_autopilot.gd` | A simple auto-player used by the tests and the debug "Auto" buttons |
| `scripts/crypt/crypt_fork_presenter.gd` | Debug three-mouth presentation (the D07 hook) |
| `scripts/crypt/crypt_combat_panel.gd` | The D02 combat UI wired to a gauntlet fight (Crypt mode) |
| `scenes/debug/crypt_gauntlet_debug.tscn` | The debug scene Josh runs |
| `scripts/debug/md06_crypt_gauntlet_test.gd` | Tests and seed-set evidence |

The older M9 debug route (`CryptRouteSession`, `CryptRouteRules`, `crypt_route_debug.tscn`) is unchanged and is still what the main menu opens. Switching the menu's Crypt entry to the gauntlet is a one-line change in `menu_preview.gd`, left to the menu owner (D-090).

## Floors (D-094)

- There are 10 floors. Each floor has 3 lanes and 3 rooms per lane (floors 1–4) or 4 rooms per lane (floors 5–10).
- Every room leads straight ahead. Some rooms also lead diagonally into a neighbouring lane, and every floor has at least 2 diagonals, so there are always at least 3 different paths through it.
- The last room of every lane leads to the floor's terminal room. On floors 1–9 that's a three-mouth fork, and each mouth enters one lane of the next floor. On floor 10 it's the Crypt boss.
- Floor 1 starts at the Crypt gate, which is also a three-mouth choice.
- Rooms per floor: combat 4 (floors 1–4) or 5 (floors 5–10); mysteries 2; one closed shop on floors 3, 6 and 9; events fill the rest. The same event never appears twice on one floor, and no depth is all combat.
- Packs: from floor 8, a non-brute fight has a 25% chance to add a Grave Bat. Brutes appear from floor 3.
- A floor depends only on run seed + floor number + generation version (1). It never depends on the route, so a resumed run regenerates the same floors.
- Respite: passing a terminal fork heals 30% of max HP. This is a placeholder, not balance.

## Hidden information (D-093)

1. H1, forks: each mouth shows only an omen for the first room behind it. Omens are truthful but ambiguous, because each one fits at least two kinds:
   - Scratching: combat or mystery
   - Whispers: event or mystery
   - Cold draft: combat or event
   - Small bell: shop or event
2. H2, inside a floor: each exit shows the next room's kind (Combat, Event, ?, Shop (closed)), never what is inside. You only learn what's inside when you enter.
3. H3, mysteries: what's behind a "?" stays hidden until you enter, and the outcome of its risky choice stays hidden until you pick it. Outcomes are fixed per run seed + room, so reloading never rerolls them.
4. H4: the boss is always shown as the boss.
5. Bell Rope (mystery): one outcome reveals the real kinds behind this floor's three mouths. The reveal is rebuilt from the route on resume and clears on the next floor.
6. The debug "Reveal map (M)" breaks these rules on purpose and is labelled as debug.

## Content matrix (D00 Q09, shop amended by D-091)

| Category | Count | Items (all placeholder) |
|---|---|---|
| Normal enemy types | 4 | Ghoul, Grave Bat, Shade, Bone Brute |
| Crypt boss | 1 | Crypt Lich (floor 10 only, boss tier) |
| Events | 5 | Bone Shrine, Forgotten Satchel, Weeping Statue, Armory Niche, Gravedigger |
| Mysteries | 5 | Whispering Coffin, Fog Pool, Cracked Mirror, Bell Rope, Hanging Cage |
| Shop | 1, closed | Shopkeeper's Stall: "Coming later." No stock, no transactions, grants nothing |

- Event choices have materially different effects: heal, trade HP for a consumable, pick one of two consumables, or pick one of two pieces of equipment.
- Mysteries have a risky choice with two hidden outcomes (an ambush fight, a reward, or HP loss) and a safe choice.
- Enemy HP grows 4% per floor, and enemy damage is +1 on floors 7–10. The boss doesn't scale.
- Events never kill: event damage leaves at least 1 HP.

## Shop (D-091, Josh)

The shop room is visible (it shows the "Bell" omen and an exit labelled "Shop (closed)") but stays shut. It has no stock, no prices, no currency and grants no items. It hints that commerce arrives after the demo. The narrow hook is the room kind `shop` plus `Content.SHOP_ID`; a post-demo shop can add a shop interface behind that room without touching routing or saves.

## Combat, deck and loadout (D-092)

- Fights use the D02 `CombatSession` and `CombatWheelController` in Crypt mode, so Flee shows "You cannot flee in the Crypt."
- The player comes from the D03 `Loadout` over the run's own inventory and strip (empty at start), so equipment found in the Armory Niche changes stats for this run only.
- Deck: the Gravewarden character deck (6 cards × 2) plus one copy of each carried-in profile card that exists in the content registry. Carried-in relics are recorded but have no effect yet.
- Run HP persists between rooms. Using a consumable in a fight removes it from the run strip.

## Saves, resume and reset (D-095, D-096)

- `CryptRunState` is unchanged. Its `route` is the full decision log (mouth picks, exit picks and event/mystery choices), replayed over the seeded floors on resume. If the replay doesn't land on `room_id`, the save is rejected like a corrupt save, and nothing is deleted.
- Autosave runs on every room entry. Save and quit writes the snapshot taken at room entry, so resuming restarts the current room (including a fight) exactly at entry.
- Q21: a damaged save opens recovery with "Restore last checkpoint" (the `.bak` copy) or "Start new run".
- One run at a time: a new run replaces the single Crypt save.
- Death, abandon or the boss victory end the run (status `ended`, file kept). A new run starts with a full-HP Gravewarden, an empty pack and strip, floor 1 and an empty route. Only the pre-entry cards/relics carry in. The Crypt never writes the profile and unlocks nothing.

## Debug scene controls (D-097)

Open `scenes/debug/crypt_gauntlet_debug.tscn` and press F6. Debug saves go to `user://saves_d06_debug`, never the real saves. The profile is read, never written.

| Control | Does |
|---|---|
| New run / Continue saved run / Save and quit / Abandon | Normal run lifecycle |
| 1 / 2 / 3 | Pick a mouth, a choice or an exit |
| Debug: floor + Jump to floor | Fresh run at that floor's entry (first choices filled in), full HP, empty strip |
| Jump to boss | Fresh run straight into the floor-10 boss fight |
| Auto room (F5) / Auto floor | Let the auto-player resolve the room or the whole floor |
| Reveal map (M) | Show every room and link on this floor (breaks hidden info, debug only) |
| In combat | D02 keys (1–6 wheel, Q/W/E/R options, Backspace back), plus "Debug: auto-finish fight" |

## Seed-set evidence

`md06_crypt_gauntlet_test.gd` plays each seed from an empty start (fresh profile, empty pack and strip) with 5 route policies: `first`, `last`, `random`, `fight` (seeks combat) and `safe` (avoids combat). The auto-player only presses buttons a player could press.

| Seed | Wins / 5 | Policies that won | Distinct routes | Fights (`first`) | HP left (`first`) |
|---|---|---|---|---|---|
| 1 | 2 | first, safe | 5 | 15 | 39 |
| 7 | 3 | first, last, safe | 5 | 21 | 12 |
| 42 | 5 | all | 5 | 20 | 35 |
| 1234 | 5 | all | 5 | 19 | 38 |
| 2026 | 3 | first, last, safe | 5 | 21 | 23 |
| 31337 | 4 | all but fight | 5 | 17 | 38 |
| 65535 | 5 | all | 5 | 16 | 33 |
| 99991 | 3 | first, fight, safe | 5 | 15 | 31 |
| 123456 | 4 | all but last | 5 | 19 | 21 |
| 424242 | 5 | all | 5 | 16 | 28 |
| 777777 | 3 | first, fight, safe | 5 | 14 | 36 |
| 987654321 | 5 | all | 5 | 8 | 38 |

- Total: 47/60 auto-play wins. Every seed is completable from an empty start, and every seed gives 5 different routes.
- All 12 seeds produce different gauntlets. Every floor validates, and the seed set uses all 5 events, all 5 mysteries and all 4 enemy types.
- A route through the gauntlet visits 47 rooms (gate, 36 lane rooms, 9 forks and the boss) with 8–21 fights. The route matters: the combat-seeking policy loses most often.
- Resume equivalence: reloading from disk at every room entry plays out exactly like an uninterrupted run.

## Open questions (each with a default)

1. Run length. A run visits 47 rooms with about 15–20 fights, which we estimate at 35–50 minutes by hand. That likely exceeds the share of the 30–60 minute demo budget. Default: keep 10 floors and set every floor to 3 rooms per lane if Josh's playthrough runs over 30 minutes.
2. Fork respite (30% heal). Default: keep it until real balance work.
3. Deck in the Crypt. Default: character deck plus carried-in profile cards (D-092).
4. Relics carried in have no effect yet. Default: no effect in the demo until relics get a system.
5. When the main menu's Crypt entry switches from the old debug route to the gauntlet. Default: in D07, together with the corridor art, done by the menu owner.
6. There's no pack/inventory view inside the gauntlet; found equipment auto-places and is listed as "Gear". Default: reuse the D03 inventory panel in D07/D08.
7. The shop appears on floors 3, 6 and 9 only. Default: keep it as a hint.
