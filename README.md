# Magical Memories

A Godot 4.7 foundation for a cozy, single-player My Little Pony collection game. Invite Twilight Sparkle or Applejack from **Collection**, then open **Ponyville** to see who lives there and which place they bring to town. Back in the collection, unlock a second memory on the same portrait. The [game concept](My_Little_Pony_ideya_igry.md) describes the larger game in Russian.

## Run the project

Open `project.godot` in Godot 4.7, wait for the first asset import, and press **F6** with `app/main.tscn` open, or **F5** from anywhere in the project. From the repository root, the command-line equivalent is

```sh
godot --headless --path . --import
godot --path .
```

Each launch gives you two friendship shards and two memory shards. An invitation costs one friendship shard, and an upgrade costs one memory shard. Invitations are player-selected for this prototype. Progress lasts for the current session.

## Architecture

| Location | Responsibility |
| --- | --- |
| [app/main.tscn](app/main.tscn) | The project entry point. Its root, **Album**, holds the ordered lists of enabled module scenes and pony cards. |
| [app/main.gd](app/main.gd) | Creates one game session, injects it into each enabled module, and makes a tab for each screen. An empty module list displays an empty state. |
| [core/game_module.gd](core/game_module.gd) | The feature-screen contract. Each screen supplies a stable ID and a tab title, and receives its session before its nodes enter the scene tree. |
| [core/game_session.gd](core/game_session.gd) | Owns card levels and shard balances. Validates invitations and upgrades, applies the cost and level together, then emits `card_changed(card_id)`. Level zero means the pony has yet to join. |
| [content/ponies](content/ponies) | Inspector-editable [PonyCard resources](core/pony_card.gd). Each defines a stable ID, display name, portrait, place, and one memory per level. |
| [modules/collection](modules/collection) | Builds a card row per catalog entry, displays balances, and submits actions to the session. |
| [modules/ponyville](modules/ponyville) | Builds a resident list from the same catalog and reveals a pony's place when its card is owned. |

For example, pressing **Invite** calls `session.invite(card.id)`. When that succeeds, Collection refreshes its balance and buttons, and Ponyville reveals the resident, even if its tab is hidden. Each module reads the current state when it starts and subscribes to later changes. Neither screen needs a reference to the other.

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

To add a pony, duplicate a resource in `content/ponies/`, assign a new ID, edit its portrait, place, and memories, then add it to **Album → Cards**. Both screens use the new entry automatically. Keep at least one memory per card.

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

The check drives the sample card button, verifies costs and town updates, rejects repeat invitations and excess upgrades, and boots the shell with each module individually and with both disabled. It uses the two supplied modules and sample cards as its fixture. A successful run prints `Foundation checks passed.`
