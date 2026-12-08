# M3 Design Summary

Status: planning. Items marked "later" are parked until the demo works.

## Modes and demo scope
- Modes: Ascension Spire, The Crypt, Adventure.
- Demo: menu, one area per mode, two characters. Demo cards cover only the Gravewarden.

## Resource triangle (full loop is later)
- Fish come from some Spire floors and Adventure, never the Crypt.
- Runes: permanent character modifiers earned in the Crypt. They can raise stat caps or add multipliers.
- Relics: picked in the Crypt, last only for that run, unlimited stacking. Demo pick triggers on a glowing blue magic circle on one tile. Hexes are reserved for stronger relics that carry curses.
- Stat allocation applies in Spire and Adventure. The Crypt levels automatically and faster.

## Vocabulary (locked)
Card, Augment (permanent on a card), Rune, Relic, Item (puzzle inventory).

## Cards
- Each character unlocks its own cards. The Crypt does not unlock cards.
- Unlock ideas (later, except three Gravewarden deeds, one hidden): playstyle deeds, bestiary pages, lore fragments, restricted boss tributes, merge recipes, Dread dares.
- Locked cards show character-themed art.

## Combat (perspective B)
- Wheel: Strike, Guard, Item, Order, Hand, Flee (Flee from perspective A fights).
- Parties up to 4 per side, 8 total. Enemies can join mid-fight.
- Tiles follow the speed queue. Conditions and effects can add, skip or reorder tiles.
- Tile hit = per-action bonus. A half-match (right action, wrong character) is nerfed to a single-digit bonus.
- Matching only, no real-time timing. Timing mechanics may appear on select bosses later.
- M4 combat test bed: The Crypt.
- Misses cost nothing unless a debuff or card says so. A per-biome Strictness dial tunes this.
- Hand of three, auto-refill. Cycling costs a tile. Forced discards and a card-disable debuff exist.

## Data pattern
- Every card, relic, fish, rune and item uses optional Effect, Condition and Trigger parts.
- Queue changes are data. Stats have caps stored as data, modified by runes and fish.
- Debuffs can also restrict items and cards.

## Drops (MVP)
- A table is a list of IDs with weights plus a seeded roll function.
- Reserved but unused: rarity, pity, fallback.
- Content is small files with text IDs, loaded through a registry.

## Later
3D aquarium and fish as puzzle items, seeded floor generators, full drop tables, Fisherman character, perspective D, remaining modes.