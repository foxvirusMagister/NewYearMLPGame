extends RefCounted
## Simulated hours advance independently of visits, activities and the operating system.

const START_HOUR := 10.0
const DAY_SECONDS := 1440.0
const FAST_SPEED := 60.0
const RESPONSE := 0.35

var hour := START_HOUR
var fast := false
var speed := 1.0


func restore(value: Variant) -> void:
	if (value is float or value is int) and is_finite(float(value)):
		hour = fposmod(float(value), 24.0)
	fast = false
	speed = 1.0


func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	var target := FAST_SPEED if fast else 1.0
	# Integrate the exponential ramp, so 30 and 60 FPS give the same daylight.
	var decay := exp(-delta / RESPONSE)
	var elapsed := target * delta + (speed - target) * RESPONSE * (1.0 - decay)
	speed = target + (speed - target) * decay
	hour = fposmod(hour + elapsed * 24.0 / DAY_SECONDS, 24.0)


func caption() -> String:
	var minutes := int(hour * 60.0)
	return "%02d:%02d" % [floori(hour), minutes % 60]
