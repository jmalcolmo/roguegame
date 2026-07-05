class_name CameraRig
extends Camera2D

## Speed-reactive follow camera: as the player's move speed scales up, the
## camera zooms OUT so there is time to react at high velocity. The curve is a
## placeholder to be adjusted after playtesting: normalize speed between
## SPEED_LOW and SPEED_HIGH, ease with sqrt (zooms out early, flattens late),
## then lerp between ZOOM_AT_LOW_SPEED and ZOOM_AT_HIGH_SPEED.
## The mouse wheel applies a small manual bias on top for player comfort.

const SPEED_LOW := 120.0 # at or below: fully zoomed in
const SPEED_HIGH := 900.0 # at or above: fully zoomed out
const ZOOM_AT_LOW_SPEED := 1.15
const ZOOM_AT_HIGH_SPEED := 0.42

## How quickly the current zoom eases toward the target (higher = snappier).
@export var zoom_speed := 6.0
## Manual zoom bias adjusted with the mouse wheel.
@export var bias_step := 0.08
@export var bias_min := 0.75
@export var bias_max := 1.5

var _bias := 1.0
## Live reference to the player's stats; set via track_stats().
var _stats: PlayerStats


## Called by the player so the camera can read move speed live.
func track_stats(stats: PlayerStats) -> void:
	_stats = stats


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_bias = clampf(_bias + bias_step, bias_min, bias_max)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_bias = clampf(_bias - bias_step, bias_min, bias_max)


func target_zoom() -> float:
	var speed := SPEED_LOW if _stats == null else _stats.move_speed
	var t := clampf((speed - SPEED_LOW) / (SPEED_HIGH - SPEED_LOW), 0.0, 1.0)
	t = sqrt(t)
	return lerpf(ZOOM_AT_LOW_SPEED, ZOOM_AT_HIGH_SPEED, t) * _bias


func _process(delta: float) -> void:
	var t := clampf(zoom_speed * delta, 0.0, 1.0)
	var z := lerpf(zoom.x, target_zoom(), t)
	zoom = Vector2(z, z)
