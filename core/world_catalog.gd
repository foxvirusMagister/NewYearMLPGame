class_name WorldCatalog
extends RefCounted
## Stable IDs shared by maps, activities and saved progress.

const MAPS := {
	&"ponyville": "Понивилль",
	&"orchard": "Сады Эпплов",
	&"school": "Школьный холм",
	&"forest": "Вечнодикая опушка",
	&"clouds": "Клаудсдейл",
	&"hope": "Хоуп Холлоу",
	&"crystal": "Кристальная Империя",
}

const HOSTS := {
	&"ponyville": [&"twilight_sparkle", &"spike", &"pinkie_pie", &"rarity", &"mayor_mare"],
	&"orchard": [&"applejack", &"big_macintosh", &"granny_smith", &"babs_seed"],
	&"school": [&"starlight_glimmer", &"apple_bloom", &"sweetie_belle", &"diamond_tiara", &"snails"],
	&"forest": [&"fluttershy", &"zecora", &"maud_pie", &"discord"],
	&"clouds": [&"rainbow_dash", &"spitfire", &"soarin", &"fleetfoot"],
	&"hope": [&"petunia_petals", &"derpy", &"daisy", &"daring_do", &"sunset_shimmer"],
	&"crystal": [&"flash_sentry", &"sombra", &"nightmare_moon", &"chrysalis"],
}

const FOOD := {
	&"bun": "Булочка", &"cupcake": "Кекс", &"apple": "Яблоко",
	&"jam": "Баночка варенья", &"tea": "Лесной чай", &"pie": "Ломтик пирога",
}

const ITEMS := {
	&"ribbon": "Лента с узором", &"bow": "Плетёный бант",
	&"birdhouse": "Скворечник", &"flags": "Гирлянда вымпелов",
	&"kite": "Воздушный змей", &"stone": "Полированный камень",
	&"bouquet": "Букет", &"glass": "Расписной витраж",
	&"lantern": "Кристальный фонарь", &"pendant": "Зеркальная подвеска",
}

# Workshop choices are ordered. Saves use the stable item IDs, not the button index.
const RIBBONS := {
	&"ribbon_dots": "Горошек",
	&"ribbon_stars": "Звёзды",
	&"ribbon_hearts": "Сердца",
}

const REWARDS := {
	&"twilight_sparkle": [&"memory", 2],
	&"spike": [&"friendship", 10],
	&"pinkie_pie": [&"cupcake", 2],
	&"rarity": [&"ribbon", 1],
	&"mayor_mare": [&"friendship", 10],
	&"applejack": [&"apple", 2],
	&"big_macintosh": [&"friendship", 10],
	&"granny_smith": [&"jam", 2],
	&"babs_seed": [&"bow", 1],
	&"starlight_glimmer": [&"memory", 2],
	&"apple_bloom": [&"birdhouse", 1],
	&"sweetie_belle": [&"memory", 2],
	&"diamond_tiara": [&"flags", 1],
	&"snails": [&"friendship", 10],
	&"fluttershy": [&"memory", 2],
	&"zecora": [&"tea", 2],
	&"maud_pie": [&"stone", 1],
	&"discord": [&"friendship", 10],
	&"rainbow_dash": [&"friendship", 10],
	&"spitfire": [&"memory", 2],
	&"soarin": [&"pie", 2],
	&"fleetfoot": [&"kite", 1],
	&"petunia_petals": [&"memory", 2],
	&"derpy": [&"cupcake", 2],
	&"daisy": [&"bouquet", 1],
	&"daring_do": [&"friendship", 10],
	&"sunset_shimmer": [&"glass", 1],
	&"flash_sentry": [&"friendship", 10],
	&"sombra": [&"lantern", 1],
	&"nightmare_moon": [&"memory", 2],
	&"chrysalis": [&"pendant", 1],
	&"table": [&"bun", 1],
}


static func ribbon_for(pattern: int) -> StringName:
	if pattern < 0 or pattern >= RIBBONS.size():
		return &""
	return RIBBONS.keys()[pattern]


static func region(id: StringName) -> StringName:
	if id == &"table":
		return &"ponyville"
	for area: StringName in HOSTS:
		if id in HOSTS[area]:
			return area
	return &""
