class_name BirdhouseCatalog
extends RefCounted
## Stable IDs identify individual designs in the bag and in a district.

const MODELS := [&"apple", &"garden", &"mushroom", &"moon", &"barn", &"woodland"]
const NAMES := ["Яблочный", "Весенний", "Грибочек", "Лунная башенка", "Фермерский", "Лесное гнёздышко"]
const PALETTES := [&"original", &"rose", &"sky", &"sage"]
const PALETTE_NAMES := [
	["Яблоко", "Розовый", "Небесный", "Мятный"],
	["Роза", "Персик", "Сирень", "Шалфей"],
	["Клюква", "Абрикос", "Черника", "Мох"],
	["Лазурь", "Роза", "Лиловый", "Бирюза"],
	["Орех", "Корица", "Синяя морилка", "Шалфей"],
	["Листва", "Розовый", "Лазурь", "Мята"],
]
const DECORS := [&"carved", &"flower", &"star", &"bow"]
const DECOR_NAMES := ["Резьба", "Цветок", "Звезда", "Бантик"]
const DEFAULT := &"birdhouse_apple_original_carved"
const SCHOOL_SITES := {
	&"tree": "У клубного дерева", &"garden": "У цветочной клумбы", &"fence": "У школьной ограды",
}
const OTHER_SITES := {&"path": "У дорожки"}


static func sites(region: StringName) -> Dictionary:
	return SCHOOL_SITES if region == &"school" else OTHER_SITES


static func default_site(region: StringName) -> StringName:
	return sites(region).keys()[0]


static func encode(model: int, palette: int, decor: int) -> int:
	if model < 0 or model >= MODELS.size() or palette < 0 or palette >= PALETTES.size() or decor < 0 or decor >= DECORS.size():
		return -1
	return (model * PALETTES.size() + palette) * DECORS.size() + decor


static func id_for(pattern: int) -> StringName:
	if pattern < 0 or pattern >= MODELS.size() * PALETTES.size() * DECORS.size():
		return &""
	var model := floori(float(pattern) / (PALETTES.size() * DECORS.size()))
	var palette := floori(float(pattern) / DECORS.size()) % PALETTES.size()
	return StringName("birdhouse_%s_%s_%s" % [MODELS[model], PALETTES[palette], DECORS[pattern % DECORS.size()]])


static func design(item: StringName) -> Vector3i:
	var bits := str(item).split("_")
	if bits.size() != 4 or bits[0] != "birdhouse":
		return Vector3i(-1, -1, -1)
	return Vector3i(MODELS.find(StringName(bits[1])), PALETTES.find(StringName(bits[2])), DECORS.find(StringName(bits[3])))


static func is_design(item: StringName) -> bool:
	var value := design(item)
	return value.x >= 0 and value.y >= 0 and value.z >= 0


static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for i in MODELS.size() * PALETTES.size() * DECORS.size():
		result.append(id_for(i))
	return result


static func title(item: StringName) -> String:
	var value := design(item)
	return NAMES[value.x] if is_design(item) else "Скворечник"


static func subtitle(item: StringName) -> String:
	var value := design(item)
	return "%s · %s" % [PALETTE_NAMES[value.x][value.y], DECOR_NAMES[value.z]] if is_design(item) else ""
