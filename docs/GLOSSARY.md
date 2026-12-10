# GLOSSARY

Plain-language terms, added the first time they appear.

- **Node**: one building block in Godot (a camera, a light, a cube). Nodes sit in a tree.
- **Scene**: a saved tree of nodes (.tscn file). Scenes can be reused inside other scenes.
- **Main scene**: the scene that runs when you press F5.
- **Script**: a text file (.gd) that gives a node behavior.
- **Signal**: a message a node sends when something happens (for example, the cube emits "moved"). Other nodes listen and react.
- **Input action**: a named control such as move_left, mapped to keys or buttons in Project Settings > Input Map.
- **Plugin / addon**: extra tools added to the editor, kept in the addons folder.
- **MCP**: a standard that lets an AI assistant use tools in an app. Godot-MCP lets the assistant inspect and edit your project.
- **NuGet package**: a downloadable C# library listed in the .csproj file.
- **.csproj**: the C# project file. Do not paste other text into it.
- **Commit**: a saved snapshot in Git. Push uploads commits to GitHub.
- **.gitignore**: a list of files and folders Git must not track.
- **Untracked file**: a file Git sees but has not been told to save.
- **Cell**: one square of the dungeon grid. The player always stands on exactly one cell.
- **Facing**: which of the four directions (north, east, south, west) the player looks toward.
- **Tween**: a short animation that moves a value smoothly from A to B over a set time, such as sliding the player one cell.
- **Callable**: a reference to a function that can be stored in a variable and called later. The room hands the player its wall check this way.
- **Data-driven map**: the dungeon is described by text rows in a script, and the game builds the walls from it, instead of placing every wall by hand.
- **HUD**: text or icons drawn on top of the game, such as the cell and facing readout.
- **Tile**: one slot on the combat wheel. It names an action type, such as Strike or Guard.
- **Wheel**: the ring of tiles that sets which action is highlighted. It advances after every action.
- **Match**: playing the action that fits the highlighted tile. A match gives a bonus (currently x1.5).
- **Cycle**: spend a tile to swap a card in your hand for a new one.
- **Overflow**: drawing a card when the hand is already full. You must discard the new card or one from your hand.
- **Telegraph**: the enemy shows its next action ahead of time so you can plan around it.
- **Team**: which side a combatant fights for (player or enemy). Named Team because Godot already has a built-in Side.
- **Turn queue**: the order units act in during a round, by speed, highest first.
- **Block**: temporary protection that absorbs damage before HP is lost.
- **Seed**: a number that fixes the random results, so the same seed replays the same shuffle.
- **Effect runner**: the script that applies a card or action effect (damage, block, heal, stat change) to its target.

- **Item shape**: the grid cells an inventory item occupies; an L-shape leaves an unused cell inside its rectangular bounds.
- **Item definition**: shared content describing an inventory item, including its unrotated shape.
- **Instance ID**: the unique name of one placed copy, separate from the shared definition ID.
- **Placement**: a copy's grid origin and rotation. Invalid moves leave it unchanged.
- **Placement preview**: a temporary ghost showing where a dragged item would fit, without moving the stored item yet.

- **Procedural generation**: building content from rules and randomness rather than placing every result by hand.
- **Fork**: a route point offering alternative next rooms; this prototype offers three choices.
- **Route key**: the recorded sequence of branch choices used with a seed to reproduce a particular fork.
- **Progressive revelation**: showing the next fork only after completing the selected room, instead of building and showing the entire future tree.
- **Generation weight**: a relative chance; zero excludes a room type, and larger positive values make it more likely.
- **Segment**: a configurable group of completed rooms counted for prototype progression, not a finalized floor.
- **State snapshot**: an independent copy of current route information that the interface can read without changing the route.

- **Floor definition**: configurable data describing a generated floor and the enemy/loot content it uses, separate from a collectible item.
- **Floor validator**: an independent check that generated map data satisfies required structure, connectivity and marker rules.
- **Cleared encounter**: a fight location already won in the current run; revisiting it does not start the fight or award its loot again.
- **In-memory checkpoint**: a return location retained only while the current run exists; it preserves run progress but is not a saved game on disk.

- **Static function**: a function called directly on a script class, without creating an instance first.
- **Placeholder geometry**: simple temporary shapes used to verify a scene before final art.
- **Walkable hub**: a menu presented as a space the player walks through to reach game modes; deferred until after this demo.

## M9 planning terms (2026-12-09)

- **Mode wheel**: rotating menu for selecting Tower/Spire, Crypt or Adventure; separate from the combat action wheel.
- **Dwell**: leaving a mode focused long enough to activate richer presentation; duration is not yet fixed.
- **Music stem**: separately controllable layer of a coordinated composition.
- **Crossfade**: gradually lowering one sound or visual while bringing another forward.
- **Mod**: player-installed game modification; not an equipment/card modifier. Support and loading rules are not implemented by a menu label.
- **Folio**: the working fictional codex title The Wayfarer's Folio; name remains proposed.
- **Reduced motion**: an alternative presentation with less animation while retaining menu functionality.

## M9 composition clarification (2026-12-09)

- **Spatial mode carousel**: invisible three-position ground-plane arrangement for mode selection; Tower/Crypt have 3D representations and Adventure is represented by the world backdrop. Not the visible combat wheel.
- **Writing reveal**: menu text appears on exposed scroll paper as though being written while the scroll opens; exact effect remains to be designed.
