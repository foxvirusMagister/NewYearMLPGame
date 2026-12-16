extends RefCounted
## One complete save per transaction, including both sides of a reward or purchase.

const VERSION := 1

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
		if data.get("version") == VERSION and _has_required_fields(data):
			return data
	# Do not overwrite an unreadable save or a newer format with an empty album.
	_writable = false
	push_warning("Не удалось прочитать сохранение. Файл оставлен без изменений.")
	return {}


func _has_required_fields(data: Dictionary) -> bool:
	for field in ["levels", "favorites", "bag", "placements", "routes", "pending", "outfits"]:
		if not data.get(field) is Dictionary:
			return false
	for field in ["friendship", "memory", "trip_number", "ribbon_pattern"]:
		if not (data.get(field) is float or data.get(field) is int) or data[field] < 0:
			return false
	return data.get("photos") is Array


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
