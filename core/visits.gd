extends RefCounted
## A visit only exists while the game is running. Positions use the same path
## fraction on the outbound and return leg, including a call halfway through.

signal changed

const WALK := 7.0
const STAY := 15.0
const REST := 60.0

var _visits: Dictionary[StringName, Dictionary] = {}
var _wait: Dictionary[StringName, float] = {}
var _rng := RandomNumberGenerator.new()


func visit(region: StringName) -> Dictionary:
	return _visits.get(region, {}).duplicate()


func is_away(id: StringName) -> bool:
	return _visits.get(WorldCatalog.region(id), {}).get("guest") == id


func begin(region: StringName, guest: StringName, host: StringName) -> bool:
	if _visits.has(region):
		return false
	_visits[region] = {
		"guest": guest, "host": host, "state": &"going", "progress": 0.0, "time_left": STAY,
	}
	changed.emit()
	return true


func call_home(id: StringName) -> bool:
	if not is_away(id):
		return false
	var current := _visits[WorldCatalog.region(id)]
	if current.state == &"returning":
		return false
	current.state = &"returning"
	changed.emit()
	return true


func stay_home(id: StringName) -> void:
	var region := WorldCatalog.region(id)
	if _visits.has(region):
		var current := _visits[region]
		if current.host == id:
			call_home(current.guest)
	_wait[region] = REST


func tick(delta: float, session: GameSession) -> void:
	for region: StringName in WorldCatalog.MAPS:
		if not session.is_unlocked(region):
			continue
		if _visits.has(region):
			_advance(region, delta)
			continue
		_wait[region] = _wait.get(region, 15.0) - delta
		if _wait[region] <= 0.0:
			_wait[region] = 10.0
			var residents: Array[StringName] = []
			for id: StringName in WorldCatalog.HOSTS[region]:
				if session.can_enter(id):
					residents.append(id)
			if residents.size() >= 2:
				var guest: StringName = residents.pop_at(_rng.randi_range(0, residents.size() - 1))
				session.begin_visit(guest, residents[_rng.randi_range(0, residents.size() - 1)])


func _advance(region: StringName, delta: float) -> void:
	var current := _visits[region]
	match current.state:
		&"going":
			current.progress = minf(current.progress + delta / WALK, 1.0)
			if current.progress >= 1.0:
				current.state = &"visiting"
				changed.emit()
		&"visiting":
			current.time_left -= delta
			if current.time_left <= 0.0:
				call_home(current.guest)
		&"returning":
			current.progress = maxf(current.progress - delta / WALK, 0.0)
			if current.progress <= 0.0:
				_visits.erase(region)
				_wait[region] = REST
				changed.emit()
