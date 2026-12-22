extends Control
## Two banks cover the long axis, including while the photo viewer rotates.


func _ready() -> void:
	get_parent_control().resized.connect(_fit)
	_fit()


func _fit() -> void:
	var frame := get_parent_control().size
	var portrait := frame.y > frame.x
	var bounds := Vector2(size.y, size.x) if portrait else size
	var factor := maxf(frame.x / bounds.x, frame.y / bounds.y)
	rotation = PI / 2.0 if portrait else 0.0
	scale = Vector2.ONE * factor
	position = (frame - bounds * factor) / 2.0
	if portrait:
		position.x += bounds.x * factor


func play(swap: Callable, finish: Callable) -> void:
	_move(0.0)
	show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_move, 0.0, 1.0, 0.42)
	tween.tween_callback(swap)
	tween.tween_interval(0.16)
	tween.tween_method(_move, 1.0, 0.0, 0.5)
	tween.tween_callback(hide)
	tween.tween_callback(finish)


func _move(amount: float) -> void:
	$Left.position.x = (amount - 1.0) * $Left.size.x
	$Right.position.x = size.x - amount * $Right.size.x
