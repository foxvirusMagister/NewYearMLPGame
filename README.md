# Magical Memories

A cozy, single-player My Little Pony collection game in Godot 4.7. The Russian-language album contains 31 ponies from the project's portrait library. Open a card to read about its character, uncover memories and see its partners for future scenes. The [game concept](My_Little_Pony_ideya_igry.md) describes the larger game.

## Run the project

Open `project.godot` in Godot 4.7, wait for the first asset import, and press **F6** with `app/main.tscn` open, or **F5** from anywhere in the project. From the repository root, the command-line equivalent is

```sh
godot --headless --path . --import
godot --path .
```

The album opens in the 440 × 956 portrait layout. Select **Любимые** or **Закрытые** to filter the collection. The sliders beside the filters sort by album order, name or stars. The back arrow opens Ponyville, where the normal module tabs let you return.

Each session starts with zero owned cards, 240 friendship shards and 86 memory shards. **Открыть конверт** spends 50 friendship shards on one pony drawn uniformly from all undiscovered cards. Filtering, sorting, and viewing a locked card have no influence on the draw. Locked detail pages return to the album. A newly acquired card starts at zero stars. Each of four upgrades costs four memory shards, adds one star, changes the card body and reveals another chapter. Favorites and progress last for the current session.

## Card artwork and stories

The grid and the enlarged detail view use the same [card scene](modules/collection/card_row.tscn). Both fit the entire character inside the illustration, centered horizontally with its feet at the lower edge. The album uses bundled Nunito from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/nunito), distributed under the [SIL Open Font License](assets/fonts/OFL.txt). The portrait shader keys out green backdrops and retains existing transparency. The detail page shows a black silhouette for each undiscovered partner. Those portraits gain color as the corresponding cards join the collection.

The [five-frame texture](modules/collection/art/royal_frames.webp) was created with built-in ImageGen. The art direction was a horizontal strip of five matching vertical card bodies with pastel skies, crescent moons, fine constellations, blank ivory captions and progressively richer princess, gold, king and queen ornament. Godot draws the character, name, stars and stage over each frame.

## Architecture

| Location | Responsibility |
| --- | --- |
| [app/main.tscn](app/main.tscn) | The project entry point. Its root, **Album**, holds the ordered lists of enabled module scenes and pony cards. |
| [app/main.gd](app/main.gd) | Creates one game session, injects it into each enabled module, and registers each screen. Full-screen modules use their own back control and emit `leave_requested` to navigate out. An empty module list displays an empty state. |
| [core/game_module.gd](core/game_module.gd) | The feature-screen contract. Each screen supplies a stable ID and a tab title, and receives its session before its nodes enter the scene tree. |
| [core/game_session.gd](core/game_session.gd) | Owns card levels and shard balances. Draws envelopes and validates upgrades, applies the cost and level together, then emits `card_changed(card_id)`. Level zero means the pony has yet to join. |
| [content/ponies](content/ponies) | Inspector-editable [PonyCard resources](core/pony_card.gd). Each defines a stable ID, display name, portrait framing, place, character, five story entries, and partner IDs. |
| [modules/collection](modules/collection) | Owns the scrollable card grid, filters, sorting, envelope and detail page. |
| [modules/ponyville](modules/ponyville) | Builds a resident list from the same catalog and reveals a pony's place when its card is owned. |

For example, pressing **Открыть конверт** calls `session.open_envelope()`. When that succeeds, Collection refreshes its balance and buttons, and Ponyville reveals the resident, even if its tab is hidden. Each module reads the current state when it starts and subscribes to later changes. Neither screen needs a reference to the other.

## Add, edit, or remove a module

1. Create a scene under `modules/<feature>/` with a `ScrollContainer` root. Attach a script that extends `GameModule`. Add the feature's controls under that root.
2. Select the root in the Inspector and set **Module Id** to a unique value such as `memories`, and **Tab Title** to the label players will see. Read `session` in `_ready()` and connect the signals the feature needs.
3. Open `app/main.tscn`, select **Album**, and drag the feature scene into **Modules**. Array order controls tab order. Press **F5** to run it with the shared session.
4. To edit a feature's layout or behavior, open its own scene or script. To disable it, remove its array entry and save the main scene. To delete it permanently, remove the entry first, then delete its feature folder in the Godot editor.

A new read-only screen can start with this script. Give its root a uniquely named `Label` called `Count` using Godot's **Access as Unique Name** option.

```gdscript
extends GameModule

func _ready() -> void:
	session.card_changed.connect(_refresh)
	_refresh()

func _refresh(_id: StringName = &"") -> void:
	var residents := 0
	for card in session.cards():
		if session.level_of(card.id) > 0:
			residents += 1
	%Count.text = "Residents in Ponyville  %d" % residents
```

To add a pony, duplicate a resource in `content/ponies/` and assign a unique ID. Choose the portrait, set **Portrait Region** to the character bounds in source pixels and enable **Green Screen** for chroma-key art. Write the personality, first meeting and four upgrade chapters. Enter the partner IDs on both cards so the combination appears from either side. Add the resource to **Album → Cards** to register it with both screens.

## Growing toward the first prototype

The collection-to-town link is the first working part of the concept. Future features can use the same boundary between shared rules and removable screens.

| Planned feature | How it fits |
| --- | --- |
| Activities and orders | A mini-game owns its play scene. Completion grants rewards through a session operation so the collection can spend the earned shards. |
| Walking residents and buildings | The town screen can place actors and buildings using the same stable card IDs and ownership checks as the resident list. |
| Joint scenes and illustrated album | Authored resources can list required card IDs and levels. An album module can evaluate those requirements when cards change. |
| Rarity's atelier, events, and photos | The atelier can store outfit designs in a wardrobe. An event can reference outfit and pony IDs, dress the participants, and send a captured image to the personal photo album. |
| Save and load | A save layer can persist balances, levels, and future wardrobe or event records by stable ID, then restore the session before modules start. |

## Verify the foundation

After the first import, run the integration checks from the repository root.

```sh
godot --headless --path . --script tests/foundation.gd
```

The check exercises collection filters, sorting, favorites, envelopes, all four upgrades, history visibility, partner silhouettes, currency costs, and town navigation. It also boots the shell with either module removed and with both disabled. A successful run prints `Foundation checks passed.`
