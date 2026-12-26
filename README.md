# Magical Memories

A cozy, single-player My Little Pony collection game in Godot 4.8. The Russian-language album contains 31 ponies from the project's portrait library. Open a card to read about its character, uncover memories and unlock joint scenes with other residents. The [game concept](My_Little_Pony_ideya_igry.md) describes the larger game.

## Run the project

Open `project.godot` in Godot 4.8, wait for the first asset import, and press **F6** with `app/main.tscn` open, or **F5** from anywhere in the project. From the repository root, the command-line equivalent is

```sh
godot --headless --path . --import
godot --path .
```

The album opens in the 440 × 956 portrait layout. Select **Любимые** or **Закрытые** to filter the collection. The sliders beside the filters sort by album order, name or stars. Name and star sorting keep undiscovered cards in catalog order after known cards. The back arrow from the grid opens Ponyville. Select **Альбом** on the map to return.

A new album starts with zero owned cards, 780 friendship shards and 86 memory shards. Select **Открыть конверт** to see a sealed letter. Tap the letter to spend 50 friendship shards and meet a random resident of an open district, or use the back arrow or Escape to leave the letter sealed for free. Filtering, sorting, and viewing a locked card have no influence on the draw.

Only Ponyville is open at first. Its five cards appear in the grid. Each undiscovered resident of an open district has an equal chance of appearing in an envelope. The counter tracks all 31 residents. When the local pool is empty, **Найти новый район** leads to travel without spending shards. Older saves keep the levels and favorites of residents beyond the current roads. Opening their district brings those cards back.

Locked detail pages return to the album. A newly acquired card starts at zero stars. Each of four upgrades costs four memory shards, adds one star, changes the frame and reveals one new character trait and one story paragraph. See [episode sources](design/STORY_SOURCES.md) for all 31 biographies. The main scene saves progress in `user://progress.json`. Embedded test scenes use an in-memory session unless given a dedicated save path.

## From a card to a visit

The [current prototype and roadmap](TOTAL.md) cover seven districts. An owned card shows the place and district below the favorite button when the interactive town is enabled. **Показать дом** focuses the right door and shows whether the resident is home. Tap the door to enter or call the resident back. The shortcut is free. Return with **Альбом** to resume reading the same card.

The [atlas](design/previews/exploration/atlas.png) and [roster](design/previews/exploration/known.png) show discovery counts. Only open districts and familiar residents are named. Choose **Найти новый район** to search an unnamed route. A failed search resumes on the same road, even after restarting. The first two attempts each have a one-in-three chance of discovery. The third guarantees it. Opening a district grants one free local card if any are missing and adds the rest to the envelope pool.

With two friends in the same district, open **Жители**, select a [resident](design/previews/walks/resident.png) and tap **Сходить в гости**. Choose a [neighbour](design/previews/walks/choose.png) to start a free walk. Each district supports one visit at a time. Residents also make spontaneous visits. The receiving host stays available. Entering their house sends the visitor home.

The sun-and-moon clock at the top of the map shows local time. Daylight changes continuously over a 24-minute cycle. Tap the clock to accelerate the world by up to 60×, then tap it again to slow down. The clock continues across districts and restores the last saved hour after a restart. Walking, activities and music keep their usual pace. Each district has its own evening lights: lanterns, fireflies, a clubhouse garland, glowing mushrooms, stardust, rainbow lights or crystals. [Night screenshots](design/previews/evenings/). [Day and night examples](TOTAL.md#смена-суток).

The camera follows the guest and frames both friends when they meet. Drag or zoom to take control, or use **Вся карта** to see the trail. **Смотреть** resumes tracking. Tap **К гостю → Позвать домой** to recall the guest at any point, then **Показать на карте** to follow the return. Walking continues in the album. [Watch both walks](design/previews/orchard/visit.mp4).

Zoom in to see residents in their walking poses. In [Сады Эпплов](design/previews/orchard/orchard.png), send Эпплджек to Бэбс Сид to see the [wooden bridge](design/previews/orchard/bridge.png) dip under her hooves. Any two friends here can [catch apples together](design/previews/orchard/catch.png). The encounter runs automatically and leaves the bag unchanged.

The [picnic table](design/previews/exploration/picnic.png) works even with an empty album. Tap an arrow to roll the bun until a cup or the edge stops it. Collect three berries and finish at the basket. Undo a move or ask for a hint at any time between rolls. Two rounds provide two buns. Select two portions, then confirm departure to spend them. A saved trip result reopens on launch until acknowledged. Switching between known districts through **Атлас** is free.

Visit Apple Bloom at the School Hill clubhouse to design a [wooden birdhouse](design/previews/birdhouses/01-blueprints.png). Pick one of six blueprints, fit the body, roof and perch by dragging or two taps, paint the roof and select an ornament. The finished design is one item with a persistent model, palette and decoration. It appears in **Сумка → Вещи** and can be placed, replaced or removed in the current district. Choose **Поставить скворечник** or **Переставить скворечник** to open a live [map preview](design/previews/school-hill/03-preview.png). School Hill offers three sites, the clubhouse tree, flower bed and fence. Other districts retain their path-side site. Confirm the selected site to place or move the house for free, or press Back to cancel. A replacement returns the previous design to the bag.

The [School Hill map](design/previews/school-hill/01-school.png) has two intersecting loops. Friends walk through the chalk sun and draw its rays together when they meet. An installed house has a [daytime robin](design/previews/school-hill/04-day-bird.png) which hops to its roof and settles down to sleep at night. With Apple Bloom known and a house installed at School Hill, tap **История** to read a short story and save a [postcard](design/previews/school-hill/07-postcard.png). **Открытки** on the map reopens the illustrated keepsake and story. The postcard retains the original house, site and time even after removal. Save version 4 reads versions 1–3, migrating generic birdhouses to their original apple design and earlier placements to the default site.

At Rarity’s boutique, choose **Горошек**, **Звёзды** or **Сердца** and finish the dress to keep a matching ribbon. Open **Сумка → Вещи** and tap a pattern to preview it on the basket. Use **Повязать ленту**, **Заменить ленту** or **Снять ленту** to confirm. Back cancels the preview. Matching ribbons stack, and the count in the bag excludes the one on the basket. Saves from version 1 retain the last recorded pattern for all existing ribbons.

Choose **Весенний бал** at the [boutique](design/previews/spring-ball/boutique.png) to start Rarity’s order. Only guests you have met appear. Pick a [fabric colour and pattern](design/previews/spring-ball/pinkie_pie.png) for each guest. A ribbon on the basket suggests the first pattern and stays on the basket. **Сохранить наряд** saves one editable outfit per guest. Back discards the preview. You can finish the order over several visits.

Once all three outfits are ready, choose **Украсить зал → Начать бал**. Talk to a guest during the [dance](design/previews/spring-ball/dance.png) or tap **Сделать снимок**. The event is free. Open **Мои фото** on the map to revisit your [photos](design/previews/spring-ball/photo.png). Each one stores the three outfits, decorations and dance pose in the game save. Later fittings leave earlier photos unchanged. These photos stay separate from the 56 story scenes and the phone’s gallery.

Visit Discord to separate layers of tea. In Cloudsdale, plan a flight with Spitfire, share berry pies with Soarin or untangle two flight paths with Fleetfoot. In the Crystal Empire, guide a beam through Sombra's mirrors or draw constellations from memory with Nightmare Moon. See the [gameplay examples and screenshots](TOTAL.md#подбор-мини-игр) and the [mini-game design guide](design/MINIGAMES.md).

On Android, **Back** closes the current layer. A sealed envelope returns to the grid for free, and leaving the packing screen keeps both portions. From a house, Back returns to the door. From the map it returns to the album. The grid retains the system's default exit behavior. [Watch the transition](design/previews/clouds.mp4) from the atlas to Ponyville and into the bakery.

## Card artwork and stories

The grid and the enlarged detail view use the same [card scene](modules/collection/card_row.tscn). Both center the portrait on a pale pink backdrop and keep its size and position fixed through upgrades. The border sits in front of the portrait, so ornate frames can cover its edges. The album uses bundled Nunito from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/nunito), distributed under the [SIL Open Font License](assets/fonts/OFL.txt). The portrait shader keys out green backdrops and retains existing transparency. A joint scene group appears once every participant’s district is open. The detail page then shows a black silhouette for each undiscovered partner. Those portraits gain color as the corresponding cards join the collection.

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
| [core/game_module.gd](core/game_module.gd) | The feature-screen contract. Each screen supplies a stable ID and a tab title, and receives its session before its nodes enter the scene tree. The shell routes Android Back to the active module's optional `system_back` callback. |
| [core/game_session.gd](core/game_session.gd) | Owns card levels and shard balances. Draws envelopes and validates upgrades, applies the cost and level together, then emits `card_changed(card_id)`. Level zero means the pony has yet to join. |
| [content/ponies](content/ponies) | Inspector-editable [PonyCard resources](core/pony_card.gd). Each defines a stable ID, display name, portrait framing, place, five character details and five story paragraphs. |
| [content/joint_scenes.tres](content/joint_scenes.tres) | Each [JointScene](core/joint_scene.gd) lists the participant IDs once. The session checks their levels with `can_view_scene()`. |
| [modules/collection](modules/collection) | Owns the scrollable card grid, filters, sorting, envelope, detail page and joint scene viewer. |
| [core/progress_store.gd](core/progress_store.gd) | Persists versioned snapshots of the album, inventory, routes and pending trip. |
| [modules/ponyville](modules/ponyville) | Shows the map, doors and visitors. The town prototype also handles activities, inventory, travel and sound controls. |
| [core/visits.gd](core/visits.gd) and [map](modules/ponyville/map/map.gd) | A visit tracks participants, direction, progress and time in memory. The map uses the same path for both directions. All 31 [residents](modules/ponyville/map/walker.gd) animate a continuous portrait mesh. Twenty-seven use dedicated walking artwork, four use album portraits. The [landscape](modules/ponyville/map/landscape.gd) supplies paths and porches. The [encounter](modules/ponyville/map/meeting.gd) follows the visit clock. |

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
	session.region_unlocked.connect(_refresh)
	_refresh()

func _refresh(_id: StringName = &"") -> void:
	var residents := 0
	for card in session.cards():
		if session.level_of(card.id) > 0:
			residents += 1
	%Count.text = "Residents in Ponyville  %d" % residents
```

To add a pony, duplicate a resource in `content/ponies/` and assign a unique ID. Choose the portrait, set **Portrait Region** to the character bounds in source pixels and enable **Green Screen** for chroma-key art. Fill both `character` and `memories` in order from first meeting through four upgrades. Add the resource to **Album → Cards** and assign its ID to a district in [WorldCatalog.HOSTS](core/world_catalog.gd). Set the sheet, crop and motion anchors in [Walker.POSES](modules/ponyville/map/walker.gd), using percentages for the neck, tail, hoof gaps and optional wing. Register each joint scene once in `content/joint_scenes.tres` in ascending star order. Each participant sees it on their own card. Update the title list and episode notes in `design/`.

## Verify the foundation

After the first import, run the integration checks from the repository root.

```sh
godot --headless --path . --script tests/foundation.gd
godot --headless --path . --script tests/world_state.gd
godot --headless --path . --script tests/day_cycle.gd
godot --headless --path . --script tests/town_map.gd
godot --headless --path . --script tests/walks.gd
godot --headless --path . --script tests/card_route.gd
godot --headless --path . --script tests/activities.gd
godot --headless --path . --script tests/birdhouses.gd
godot --headless --path . --script tests/school_hill.gd
godot --headless --path . --script tests/picnic.gd
godot --headless --path . --script tests/atlas_games.gd
godot --headless --path . --script tests/town_flow.gd
godot --headless --path . --script tests/spring_ball.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/day_cycle.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/birdhouses.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/school_hill.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/town_map.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/walks.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/card_route.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/picnic.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/atlas_games.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/town_flow.gd
godot --path . --rendering-method mobile --audio-driver Dummy --script tests/spring_ball.gd
```

The foundation check covers the album, gallery, system Back and module registration. A successful run prints `Foundation checks passed.` The world checks cover saves, rewards, visits, input and trips. The route test checks all 31 addresses, locked and standalone cards, reading position, hidden destinations, cancellation and discovery. Its graphical run also checks separate music and effect volume controls. The activity test starts all 32 activities. The picnic test follows hints from every reachable position in all 40 layouts, earns two buns via touch controls and cancels the next round. The town flow test follows a card to the bakery, checks the reward, cancels packing, travels and returns through the atlas.

The town flow test also finishes four dresses, previews and swaps ribbons, restarts the game and reuses the original ribbon. The atlas game test solves six activities through the on-screen controls, checks the reward and cancels a replay. Append `-- <existing-directory>` to either graphical test command to save PNGs of the intermediate screens.

The [spring ball test](tests/spring_ball.gd) follows a partial order through a restart, cancels a fitting, dresses three guests and checks two different photos after another restart. It also checks duplicate taps, resource balances and leaving during a dance. The [world state test](tests/world_state.gd) covers older photos, hidden guests and failed saves.

The [map test](tests/town_map.gd) samples all 108 directed walks across seven districts and checks the crop, bone weights and motion of every resident. The [walk test](tests/walks.gd) uses the roster, touch controls and the guest note. It checks hidden neighbours, a spontaneous visit during selection, tracking, recall, automatic return and unchanged progress at simulated 30 and 60 steps per second. It also checks all 12 orchard visits, both bridges and a recall mid-crossing.

The day cycle test checks the normal and accelerated clock at 30 and 60 steps per second, mouse and touch controls, legacy saves, uninterrupted visits, daylight in all seven districts and time restoration. Append `-- <existing-directory>` to its graphical command to capture five time-of-day screenshots and seven night views with district-specific lights.

The birdhouse test follows the workshop through mouse and touch input, failed reward storage and retry, all 96 combinations, placement and replacement, and a version-two save migration. Its graphical run accepts an output directory for ten gameplay screenshots and a palette comparison.

The school hill test checks all 20 directed walks, the chalk encounter, map preview input, cancellation, save failure and retry, free movement and replacement, the daytime and sleeping bird, a durable postcard and version-three migration. Append `-- <existing-directory>` to its graphical command to capture eight screenshots.
