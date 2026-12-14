# D02 — Untimed combat and the action wheel

Status: accepted by Josh 2026-12-14 (manual check passed); decisions D-056–D-062 are decided. Grave Dirt's disable_card stays deferred; placeholder consumable values are OK for now.
Scope: logic plus the debug scene. Final combat art and animation belong to D04/D07. All numbers are placeholders.

## How it fits together

| Piece | File | Job |
| --- | --- | --- |
| CombatSession | scripts/combat/combat_session.gd | The fight itself: party, enemies, deck, wheel tiles, speed queue, outcome. |
| CombatWheelController | scripts/combat/combat_wheel_controller.gd | What the player may do right now, with a reason when they can't. |
| Consumable catalog | scripts/combat/consumable_catalog.gd | Placeholder effects for items in the D01 3-slot strip. |
| Debug UI | scripts/debug/combat_debug.gd (scenes/debug/combat_debug.tscn) | Buttons and keys for every wheel state. The Spire combat panel reuses it. |
| Test | scripts/debug/md02_combat_wheel_test.gd | Headless checks for every rule below. |

Older callers (Spire run, M4/M7/M9 tests) keep the original session API. New behaviour is opt-in.

## Wheel actions

| Action | What it does | When it is unavailable (reason shown) |
| --- | --- | --- |
| Strike | 5 damage to the chosen enemy | — |
| Guard | 4 block on yourself | — |
| Item | Opens the 3-slot strip; the used item is removed | "No consumables in your strip." / "That consumable slot is empty." / "This item cannot be used in combat." |
| Order | Nothing yet | Always disabled: "No companions." |
| Hand | Opens the hand: play a card or cycle one (cycling costs the turn) | "Your hand is empty." / "That card is disabled for this fight." / "There is no card to cycle into." |
| Flee | Rolls the flee chance (D03, D-071: 50% + 3% per Agility above 5, 10–90%, seeded by the fight). Success ends the fight as `fled` with rewards forfeited. Failure logs "Flee failed (NN%)" and uses the turn | Crypt: "You cannot flee in the Crypt." Boss: "You cannot flee from a boss." |

An action whose tag matches the highlighted wheel tile still gets x1.5. Item actions match the ITEM tile.

## States

```
CHOOSE_ACTION --Hand--> CHOOSE_CARD --damage card, 2+ enemies--> CHOOSE_TARGET
              --Item--> CHOOSE_ITEM --damage item, 2+ enemies--> CHOOSE_TARGET
              --Strike, 2+ enemies--> CHOOSE_TARGET
any commit --> RESOLVING --finish_resolving()--> (enemy turn) RESOLVING --> ... --> CHOOSE_ACTION
draw into a full hand --> DISCARD_OVERFLOW (at the start of your next turn)
outcome set --> ENDED
```

- Back/cancel steps up one level. A consumable is only removed once the action commits.
- With a single living enemy the target step is skipped.
- Paused is a flag on top of the state. While paused every input returns "paused" and the state is kept, so Resume lands exactly where you were. The menu host already disables the gameplay viewport when Settings/pause is open; the panel turns that into `set_paused`.
- RESOLVING is the animation handoff. The presentation calls `finish_resolving()` when its animation ends. In debug scenes each enemy acts as its own resolution, so you see one action at a time.

## Untimed

There is no decision timer, countdown or timeout. Nothing changes until the player or the presentation calls the controller. The debug scene's 0.45 s "animation" is only a stand-in for D07 animations. The test checks that the combat scripts contain no timers.

## Telegraphs as data

`enemy_intents()` returns one entry per enemy: `enemy_index, enemy_id, name, alive, action_id, action_name, kind, amount, target ("opponent"/"self"), text`. D07 draws icons from this. `amount` is the base value before block.

## Gravewarden cards

Six placeholder cards are registered and all play through the wheel: gw_strike (damage 6), gw_guard (block 6), gw_requiem (heal 4), gw_headstone (block 10), gw_grave_dirt (damage 4), gw_exhume (draw 1). Grave Dirt's second effect, disable_card, is still unsupported per D-018 because enemies have no cards to disable. Names and values are placeholders, not approved designs.

## Spire prototype

The Spire combat panel now has the full wheel. Flee works there (Tower), and since D03 it can fail (D-071). Fleeing returns you to the map with no loot; the encounter stays and restarts if you step on it again. The run has no consumable strip yet, so Item says "No consumables".

## Not in D02

- Saving mid-fight (the D01 recovery `combat` field). The controller emits `turn_resolved` after every resolution as the hook; D08 decides what to save.
- Real consumable content (D03), final visuals and animations (D04/D07), balance (D05).

## Update from D03 (2026-12-14)

Josh decided that Flee should not always work. This replaces the D02 default "Flee always succeeds". Flee is now a seeded roll (D-071, details in D03-INVENTORY.md):

- The chance is 50% at baseline Agility, plus 3% per point above it, kept within 10–90%. The wheel shows it, for example "6 Flee (53%)".
- A failed attempt uses the turn, so the enemies act, and the log says "Flee failed (NN%)." Success works as before.
- Flee is still Tower-only and never allowed against bosses.
- The Warden's HP and speed in the inventory test fight now come from the D03 loadout.
