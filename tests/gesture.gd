extends RefCounted
## Viewport.push_input bypasses platform emulation. Send both the touch and its mouse events.
## ScrollContainer consumes the mouse motion in 4.7 and the screen drag in 4.8.

static func swipe(viewport: Viewport, start: Vector2, delta: Vector2, steps := 1) -> void:
	var emulate := Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true
	_press(viewport, start, true)
	for i in steps:
		var touch := InputEventScreenDrag.new()
		touch.relative = delta / steps
		touch.screen_relative = touch.relative
		touch.position = start + touch.relative * (i + 1)
		var mouse := InputEventMouseMotion.new()
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
		mouse.relative = touch.relative
		mouse.screen_relative = touch.screen_relative
		mouse.position = touch.position
		viewport.push_input(mouse, true)
		viewport.push_input(touch, true)
	_press(viewport, start + delta, false)
	Input.emulate_touch_from_mouse = emulate


static func _press(viewport: Viewport, point: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = point
	touch.pressed = down
	# Deliver the focus-changing mouse press before the scroll container starts tracking the finger.
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	mouse.position = point
	mouse.pressed = down
	viewport.push_input(mouse, true)
	viewport.push_input(touch, true)
