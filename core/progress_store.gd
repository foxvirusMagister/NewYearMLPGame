extends RefCounted
## One complete save per transaction, including both sides of a reward or purchase.

const VERSION := 2

var _path: String
var _writable := true


func _init(path: String) -> void:
	_path = path


func read() -> Dictionary:
	if not FileAccess.file_exists(_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) == OK and json.data is Dictionary:
		var data: Dictionary = json.data
		var version: Variant = data.get("version")
		if (version == 1 or version == VERSION) and _has_required_fields(data):
			if data.version == 1:
				_migrate_ribbons(data)
			return data
	# Do not overwrite an unreadable save or a newer format with an empty album.
	_writable = false
	push_warning("Не удалось прочитать сохранение. Файл оставлен без изменений.")
	return {}


func _has_required_fields(data: Dictionary) -> bool:
	for field in ["levels", "favorites", "bag", "placements", "routes", "pending", "outfits"]:
		if not data.get(field) is Dictionary:
			return false
	var numbers := ["friendship", "memory", "trip_number"]
	if data.version == 1:
		numbers.append("ribbon_pattern")
	for field in numbers:
		if not (data.get(field) is float or data.get(field) is int) or data[field] < 0:
			return false
	return data.get("photos") is Array


func _migrate_ribbons(data: Dictionary) -> void:
	# Version 1 displayed the last workshop pattern on every copy, including the tied one.
	var patterns := ["ribbon_dots", "ribbon_stars", "ribbon_hearts"]
	var ribbon: String = patterns[clampi(int(data.ribbon_pattern), 0, patterns.size() - 1)]
	if data.bag.has("ribbon"):
		data.bag[ribbon] = data.bag["ribbon"]
		data.bag.erase("ribbon")
	var basket: Variant = data.placements.get("basket")
	if basket is Array and "ribbon" in basket:
		basket[basket.find("ribbon")] = ribbon
	data.erase("ribbon_pattern")
	data.version = VERSION


func write(state: Dictionary) -> bool:
	if not _writable:
		return false
	var temp := _path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	state.version = VERSION
	file.store_string(JSON.stringify(state))
	file.flush()
	var error := file.get_error()
	file.close()
	# The previous snapshot remains valid if writing or renaming is interrupted.
	return error == OK and DirAccess.rename_absolute(temp, _path) == OK
