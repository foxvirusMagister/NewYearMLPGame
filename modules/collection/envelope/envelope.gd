extends Control
## The album swaps to its new card while Whiteout covers the entire screen.

signal reveal
signal closed

enum Phase { FLIGHT, OPENING, FADE }

const WHITE_AT := 2.0
const HOLD := 0.14
const FADE_TIME := 0.52

var _phase := Phase.FLIGHT
var _travel := 0.0
var _elapsed := 0.0

@onready var _letter: TextureButton = %Letter
@onready var _seal: TextureRect = %Bunny
@onready var _seal_origin := _seal.position


func _ready() -> void:
	set_process(false)
	_letter.pressed.connect(_unseal)
	%Return.pressed.connect(cancel)


func present() -> void:
	_phase = Phase.FLIGHT
	_travel = 0.0
	_elapsed = 0.0
	$Whiteout.color.a = 0.0
	%Light.hide()
	%Sparks.hide()
	%Return.show()
	_letter.disabled = false
	$Flight.show()
	show()
	_letter.grab_focus()
	set_process(true)
	_update_flight()


func cancel() -> void:
	if visible and _phase == Phase.FLIGHT:
		_close()


func _close() -> void:
	set_process(false)
	hide()
	closed.emit()


func _unseal() -> void:
	if not visible or _phase != Phase.FLIGHT:
		return
	_phase = Phase.OPENING
	_letter.disabled = true
	%Return.hide()


func _process(delta: float) -> void:
	if _phase == Phase.FADE:
		_elapsed += delta
		$Whiteout.color.a = 1.0 - smoothstep(HOLD, HOLD + FADE_TIME, _elapsed)
		if _elapsed >= HOLD + FADE_TIME:
			_close()
		return

	_travel += delta
	if _phase == Phase.OPENING:
		_elapsed += delta
		if _elapsed >= WHITE_AT:
			_phase = Phase.FADE
			_elapsed = 0.0
			$Whiteout.color.a = 1.0
			$Flight.hide()
			reveal.emit()
			return
	_update_flight()


func _update_flight() -> void:
	%Sky.material.set_shader_parameter("travel", _travel)
	%Stars.travel = _travel
	%Stars.queue_redraw()

	# Fly in from below, settle into a slow bob, then dip as the flap unfolds.
	var t := _elapsed
	var approach := 1.0 - clampf(_travel / 0.78, 0.0, 1.0)
	var unfold := smoothstep(0.23, 0.90, t)
	var dip := smoothstep(0.0, 0.14, t) - smoothstep(0.14, 0.36, t)
	var bob := 8.0 * sin(_travel * 2.8) * (1.0 - unfold)
	var altitude := approach ** 2 * (920.0 * approach - 340.0) + bob + 56.0 * unfold
	_letter.position = size * Vector2(0.5, 0.47) - _letter.pivot_offset + Vector2(0, altitude)
	_letter.rotation = (-0.075 + 0.055 * sin(_travel * 1.8) - 0.34 * approach) * (1.0 - unfold)
	_letter.scale = Vector2.ONE * (1.0 - 0.30 * approach - 0.08 * dip + 0.08 * unfold)
	var hint := smoothstep(0.48, 0.92, _travel) * (1.0 - smoothstep(0.0, 0.2, t))
	%Hint.modulate.a = hint * (0.94 + 0.06 * sin(_travel * 3.0))

	var peel := smoothstep(0.08, 0.52, t)
	_seal.position = _seal_origin + Vector2(26.0 * peel, -142.0 * peel)
	_seal.rotation = -0.07 + peel * 0.42
	_seal.scale = Vector2.ONE * (1.0 + 0.25 * sin(peel * PI))
	_seal.modulate.a = 1.0 - smoothstep(0.23, 0.51, t)
	%Flap.material.set_shader_parameter("angle", 2.86 * unfold)

	if t >= 0.46:
		var source := _letter.get_transform() * Vector2(165, 69)
		if not %Light.visible:
			%Sparks.position = source
			%Sparks.show()
			%Sparks.restart()
			%Light.show()
		%Light.material.set_shader_parameter("source", source / size)
		%Light.material.set_shader_parameter("power", smoothstep(0.46, 1.87, t))
		$Whiteout.color.a = smoothstep(1.40, WHITE_AT, t)
