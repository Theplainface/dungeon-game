# D03 — Stats, equipment and bounded inventory

Status: proposed (branch `d03/inventory`), waiting for Josh's manual check. Decisions D-063–D-071 are proposed, except that D-071's "Flee should not always work" is Josh's direction.
Scope: logic plus the inventory debug scene. All numbers, names and formulas are placeholders. There is no full item catalog, crafting, economy or repair here.

## How it fits together

| Piece | File | Job |
| --- | --- | --- |
| Derived stats | scripts/stats/derived_stats.gd | Endurance/Agility/Luck → max HP, speed, crit, flee chance (placeholder formulas). |
| Equipment data | scripts/data/equipment_data.gd, content/equipment/*.tres | Rectangle size, attribute bonuses, max durability. |
| Loadout | scripts/inventory/loadout.gd | Grid and strip edits with reasons, stats, tooltips, and the combat hand-off. It wraps the D01 records and does not copy them. |
| Starter kit | scripts/inventory/starter_kit.gd | The Tower's starting gear (4 items, 3 consumables). |
| Debug scene | scenes/debug/inventory_debug.tscn | Mouse test bench: drag, rotate, break, test fight. |
| Test | scripts/debug/md03_inventory_test.gd | Headless checks for every rule below. |

## Stats (placeholders)

Base attributes are 5 / 5 / 5 for Endurance / Agility / Luck. There are no attribute upgrades in the demo. Equipment adds or removes points, and a total below 0 counts as 0.

| Derived stat | Formula | At base (5/5/5) | Used in combat |
| --- | --- | --- | --- |
| Max HP | 40 + 4 × Endurance | 60 | Yes |
| Speed (turn order) | 3 + Agility | 8 | Yes. Faster acts first, and ties go to the Warden |
| Crit chance | 1% × Luck | 5% | Not yet. It is carried into combat but no rule uses it |
| Flee chance | 50% + 3% per Agility above 5, kept within 10–90% | 50% | Yes (Tower only, never against bosses) |

The base values reproduce the old fixed Warden (60 HP, speed 8). Stats are recomputed from scratch every time from what is in the grid, so moving, rotating and removing items can never leave a stale bonus.

Combat reads stats through one narrow call, `Loadout.make_combatant()`, which returns a fresh CombatantState built from the derived values. Combat never sees attributes or items. Flee works its chance out from the combatant's speed.

## Grid and equipment

- The grid is 8 columns by 9 rows (D01). Every item is a rectangle (`size`). Rotating swaps width and height.
- Putting an item in the grid equips it. Taking it out removes its bonus.
- Every edit returns `ok`, a `reason` and a plain message. A rejected edit changes nothing.

| Reason | Message |
| --- | --- |
| out_of_bounds | It does not fit: part of it would be outside the 8 x 9 grid. |
| overlap | That space is taken by <item>. (Reports the blocking item.) |
| not_equipment | Only equipment goes in the grid. Consumables go in the 3-slot strip. |
| not_consumable | Only consumables go in the strip. |
| aquarium_inert | The Aquarium slot has no function in this demo. |
| duplicate_id, not_found, unknown_item, bad_slot, slot_occupied, slot_empty | (see loadout.gd) |

- Durability (D01): an item at 0 durability stays equipped and keeps its space but gives no bonus. The demo has no repair system. The debug scene's B key breaks or repairs an item for testing.
- The Aquarium slot is drawn, but it rejects everything and stores no data.

## Placeholder items

| Item | Size | Bonus | Where |
| --- | --- | --- | --- |
| Rusted Blade | 1×3 | Agility +1 | Starter |
| Grave Shield | 2×2 | Endurance +2 | Starter |
| Bone Charm | 1×1 | Luck +3 | Starter |
| Warden Lantern | 1×2 | Endurance +1 | Starter |
| Heavy Coat | 2×3 | Endurance +3, Agility −4 | Debug pickup (makes the enemy act first) |
| Swift Boots | 2×1 | Agility +2 | Debug pickup |

Starter totals: Endurance 8, Agility 6, Luck 8, which gives 72 HP, speed 9, 8% crit and 53% flee. The strip starts with Minor Tonic ×2 and Smoke Vial. The test checks that this kit beats the demo floor enemy using only Strike and Guard, with no drops.

## Consumable strip

The strip has 3 slots, shown at the bottom left (D01), separate from the grid. In combat, D02's Item action uses the loadout's own strip, so a consumable used in a fight is gone afterwards. You can drag consumables between slots (they swap), but not into the grid.

## Flee chance (D-071)

- Each attempt rolls once, using a random number generator seeded from the fight seed. The same seed with the same choices always gives the same result.
- On success, the fight ends as `fled` and the encounter's rewards are forfeited (as in D02). The log shows "Warden flees (53%)."
- On failure, the attempt uses the Warden's turn, so the enemies act. The log shows "Flee failed (53%)." The fight continues and nothing is forfeited.
- The wheel shows the chance, for example "6 Flee (53%)". Flee stays Tower-only and is never allowed against a boss.
- With Agility clamped at 0, the lowest possible chance is 35%. The 10% floor only matters if the numbers change later.

## Mode boundaries (D01)

- Tower: the loadout writes straight into TowerState.inventory and TowerState.consumables. The starter kit is Tower-only. The death rule drops pickups from the current run, applies the durability penalty and recomputes stats.
- Crypt: each run starts with an empty grid and strip (D-050), and nothing carries over to or from the Tower.
- Not wired yet: the Spire run still uses the fixed Warden, so its save format and tests stay unchanged. The Tower/Spire hookup comes with D08.

## Debug scene controls

Open scenes/debug/inventory_debug.tscn and press F6.

| Input | Does |
| --- | --- |
| Left-drag | Move an item: grid ↔ stash, strip slot ↔ strip slot, stash → grid or strip |
| R | Rotate the dragged item, or the hovered one |
| B | Break or repair the hovered item (debug only) |
| Right-click / Esc | Cancel a drag |
| Hover | Shows the tooltip (all fields are data in `Loadout.tooltip()`) |
| Buttons | Tower reset, Crypt new run, Refill stash, Test fight with this loadout |

The stash is a debug-only holding area and is not saved. In the demo, dropping an item outside the grid snaps it back, and there is no discard.
