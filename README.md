# Magical Memories

A cozy, single-player My Little Pony collection game in Godot 4.7. The Russian-language album contains 31 ponies from the project's portrait library. Open a card to read about its character, uncover memories and unlock joint scenes with other residents. The [game concept](My_Little_Pony_ideya_igry.md) describes the larger game.

## Run the project

Open `project.godot` in Godot 4.7, wait for the first asset import, and press **F6** with `app/main.tscn` open, or **F5** from anywhere in the project. From the repository root, the command-line equivalent is

```sh
godot --headless --path . --import
godot --path .
```

The album opens in the 440 × 956 portrait layout. Select **Любимые** or **Закрытые** to filter the collection. The sliders beside the filters sort by album order, name or stars. The back arrow opens Ponyville, where the normal module tabs let you return.

Each session starts with zero owned cards, 780 friendship shards and 86 memory shards. Select **Открыть конверт** to see a sealed letter. Tap the letter to spend 50 friendship shards and reveal a random undiscovered pony, or use the back arrow or Escape to leave the letter sealed for free. Filtering, sorting, and viewing a locked card have no influence on the draw.

Locked detail pages return to the album. A newly acquired card starts at zero stars. Each of four upgrades costs four memory shards, adds one star, changes the frame and reveals one new character trait and one story paragraph. See [episode sources](design/STORY_SOURCES.md) for all 31 biographies. Favorites and progress last for the current session.

## Card artwork and stories

The grid and the enlarged detail view use the same [card scene](modules/collection/card_row.tscn). Both center the portrait on a pale pink backdrop and keep its size and position fixed through upgrades. The border sits in front of the portrait, so ornate frames can cover its edges. The album uses bundled Nunito from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/nunito), distributed under the [SIL Open Font License](assets/fonts/OFL.txt). The portrait shader keys out green backdrops and retains existing transparency. The detail page shows a black silhouette for each undiscovered partner. Those portraits gain color as the corresponding cards join the collection.

The [five-frame texture](modules/collection/art/royal_frames.webp) progresses from a lavender bow through roses, gold, a blue crown and a heart crown. The [frame shader](modules/collection/art/frame.gdshader) selects an equal-sized region for each tier to preserve the proportions of the artwork. Both [pink skies](modules/collection/art/celestial_skies.webp) show stars and constellations. Enable **Moonlit** on a pony resource to switch the sun to a crescent moon. Chrysalis, King Sombra and Nightmare Moon use the moonlit sky.

## Joint scenes

Below **История**, **Совместные сценки** shows each partner’s portrait and current stars. An unknown card shows a silhouette and **Не открыта**. Each pair or group shares one requirement for its next scene. The selected card and **every** partner must reach the indicated number of stars. The main six have scenes at one, three and four stars. The other cards have them at two and four.

Select an unlocked title to open the [landscape viewer](modules/collection/scenes/viewer.tscn) for free. The cloud transition covers the change from 440 × 956 to 956 × 440. The arrows cycle through unlocked scenes for this card in star order. Close or press Escape to return to the same scroll position. Mobile builds request landscape and return to portrait on exit. A standalone desktop window changes size for the same flow.

The [56 titles and casts](design/JOINT_SCENES.md) correspond to the [scene catalog](content/joint_scenes.tres). Tap the photo or camera placeholder to read the full story. **К снимку** or Escape returns to the same photo. Edit the Russian stories in [scene_stories.json](content/scene_stories.json), keyed by the exact scene title. The catalog’s `description` is an optional short caption. Each entry’s `photo_path` points to a [1920 × 1080 PNG](MLPGAMEPictures/togetherScenes/). The viewer loads the selected picture on demand and releases it on close.

## Architecture

| Location | Responsibility |
| --- | --- |
| [app/main.tscn](app/main.tscn) | The project entry point. Its root, **Album**, holds the ordered lists of enabled module scenes and pony cards. |
| [app/main.gd](app/main.gd) | Creates one game session, injects it into each enabled module, and registers each screen. Full-screen modules use their own back control and emit `leave_requested` to navigate out. An empty module list displays an empty state. |
| [core/game_module.gd](core/game_module.gd) | The feature-screen contract. Each screen supplies a stable ID and a tab title, and receives its session before its nodes enter the scene tree. |
| [core/game_session.gd](core/game_session.gd) | Owns card levels and shard balances. Draws envelopes and validates upgrades, applies the cost and level together, then emits `card_changed(card_id)`. Level zero means the pony has yet to join. |
| [content/ponies](content/ponies) | Inspector-editable [PonyCard resources](core/pony_card.gd). Each defines a stable ID, display name, portrait framing, place, five character details and five story paragraphs. |
| [content/joint_scenes.tres](content/joint_scenes.tres) | Each [JointScene](core/joint_scene.gd) lists the participant IDs once. The session checks their levels with `can_view_scene()`. |
| [modules/collection](modules/collection) | Owns the scrollable card grid, filters, sorting, envelope, detail page and joint scene viewer. |
| [modules/ponyville](modules/ponyville) | Builds a resident list from the same catalog and reveals a pony's place when its card is owned. |

The [envelope scene](modules/collection/envelope/envelope.tscn) emits `reveal` once the opening animation fills the screen with white. Collection calls `session.open_envelope()` at that point and opens the returned card under the fade. Ponyville reveals the resident through the same session signal, even if its tab is hidden.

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

To add a pony, duplicate a resource in `content/ponies/` and assign a unique ID. Choose the portrait, set **Portrait Region** to the character bounds in source pixels and enable **Green Screen** for chroma-key art. Fill both `character` and `memories` in order from first meeting through four upgrades. Add the resource to **Album → Cards**. Register each joint scene once in `content/joint_scenes.tres` in ascending star order. Each participant sees it on their own card. Update the title list and episode notes in `design/`.

## Growing toward the first prototype

The collection-to-town link is the first working part of the concept. Future features can use the same boundary between shared rules and removable screens.

| Planned feature | How it fits |
| --- | --- |
| Activities and orders | A mini-game owns its play scene. Completion grants rewards through a session operation so the collection can spend the earned shards. |
| Walking residents and buildings | The town screen can place actors and buildings using the same stable card IDs and ownership checks as the resident list. |
| Rarity's atelier, events, and photos | The atelier can store outfit designs in a wardrobe. An event can reference outfit and pony IDs, dress the participants, and send a captured image to the personal photo album. |
| Save and load | A save layer can persist balances, levels, and future wardrobe or event records by stable ID, then restore the session before modules start. |

## Verify the foundation

After the first import, run the integration checks from the repository root.

```sh
godot --headless --path . --script tests/foundation.gd
```

The check exercises collection filters, sorting, favorites, envelopes, all four upgrades, biography visibility, partner silhouettes, joint scene requirements, gallery navigation, currency costs and town navigation. It also boots the shell with either module removed and with both disabled. A successful run prints `Foundation checks passed.`
