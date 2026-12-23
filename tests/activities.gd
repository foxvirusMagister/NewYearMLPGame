extends SceneTree

const ACTIVITY := preload("res://modules/ponyville/activities/activity.tscn")
const GAME := preload("res://modules/ponyville/activities/activity.gd")
const CATALOG := preload("res://core/world_catalog.gd")

var count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: StringName in CATALOG.REWARDS:
		var scene := ACTIVITY.instantiate()
		scene.size = Vector2(396, 490)
		scene.setup(id)
		scene.completed.connect(func() -> void: count += 1)
		root.add_child(scene)
		await process_frame
		var board := scene.get_node("%Stage").get_child(0)
		if GAME.goal(id).is_empty() or board._buttons.is_empty():
			printerr("Missing actions for ", id)
			quit(1)
			return
		var moves := []
		match id:
			&"table":
				board.set_table(0, 0)
				board.refresh()
				moves = [10, 12, 22, 20]
			&"pinkie_pie": moves = [0, 2, 1, 3, 5, 5]
			&"rarity": moves = [0, 1, 2, 0, 10, 10]
			&"derpy": moves = [8, 4, 0, 1, 2, 3, 7, 11, 15]
			&"big_macintosh": moves = [5, 1, 6, 2, 7, 3, 21]
			&"mayor_mare": moves = [6, 10, 14]
			&"twilight_sparkle": moves = [0, 3, 1, 3, 2, 4, 3, 4]
		var before := count
		for i: int in moves:
			board.act(i)
			while board.busy and not board.done:
				await process_frame
		if count != before + int(not moves.is_empty()):
			printerr("Unexpected completion count for ", id)
			quit(1)
			return
		await process_frame
		scene.free()
	print("Activity checks passed.")
	quit()
