extends Control

signal value_changed(normalized_value: float)

# Expected layout:
# - this script on a Control root
# - bar_track_path: node that represents the horizontal bar
# - icon_path: node that will slide horizontally on the bar
@export var bar_track_path: NodePath
@export var icon_path: NodePath

@export var press_max_speed: float = 2.6
@export var press_min_speed: float = 0.2
@export var press_curve: float = 0.65

@export var return_max_speed: float = 2.2
@export var return_min_speed: float = 0.18
@export var return_curve: float = 0.65

@export var stop_epsilon: float = 0.002

var _x: float = 0.0 # Normalized position: -1 (left end), 0 (center), +1 (right end)
var _peak_on_release: float = 0.0
var _inward_start_abs: float = 0.0
var _press_direction: float = 1.0

var _bar_track: Control
var _icon: Control

enum Phase {
	IDLE,
	PRESSING,
	RETURN_TO_CENTER,
	TO_OPPOSITE_PEAK,
	FINAL_RETURN
}

var _phase: Phase = Phase.IDLE

func _ready() -> void:
	_bar_track = get_node_or_null(bar_track_path) as Control
	_icon = get_node_or_null(icon_path) as Control

	if _bar_track == null or _icon == null:
		push_error("BarOscillator: set valid bar_track_path and icon_path.")
		set_process(false)
		return

	_update_icon()
	emit_signal("value_changed", _x)

func _process(delta: float) -> void:
	var left_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var right_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var has_single_press := left_pressed != right_pressed
	var input_direction: float = 0.0
	if has_single_press:
		input_direction = 1.0 if right_pressed else -1.0

	if has_single_press and (_phase == Phase.IDLE or _phase == Phase.PRESSING):
		_press_direction = input_direction
		_phase = Phase.PRESSING
	elif (not has_single_press) and _phase == Phase.PRESSING:
		_peak_on_release = _x
		if absf(_peak_on_release) <= stop_epsilon:
			_x = 0.0
			_phase = Phase.IDLE
		else:
			_inward_start_abs = maxf(absf(_peak_on_release), stop_epsilon)
			_phase = Phase.RETURN_TO_CENTER

	match _phase:
		Phase.IDLE:
			pass
		Phase.PRESSING:
			_x = _move_outward_from_center(_x, _press_direction, delta, press_max_speed, press_min_speed, press_curve)
		Phase.RETURN_TO_CENTER:
			_x = _move_inward_to_center(_x, delta, _inward_start_abs, return_max_speed, return_min_speed, return_curve)
			if abs(_x) <= stop_epsilon:
				_x = 0.0
				_phase = Phase.TO_OPPOSITE_PEAK
		Phase.TO_OPPOSITE_PEAK:
			var target: float = -_peak_on_release
			_x = _move_outward_from_center(_x, target, delta, return_max_speed, return_min_speed, return_curve)
			if abs(_x - target) <= stop_epsilon:
				_x = target
				_inward_start_abs = maxf(absf(_peak_on_release), stop_epsilon)
				_phase = Phase.FINAL_RETURN
		Phase.FINAL_RETURN:
			_x = _move_inward_to_center(_x, delta, _inward_start_abs, return_max_speed, return_min_speed, return_curve)
			if abs(_x) <= stop_epsilon:
				_x = 0.0
				_peak_on_release = 0.0
				_inward_start_abs = 0.0
				_press_direction = 1.0
				_phase = Phase.IDLE

	_x = clamp(_x, -1.0, 1.0)
	_update_icon()
	emit_signal("value_changed", _x)

func _move_outward_from_center(
	current: float,
	target: float,
	delta: float,
	max_speed: float,
	min_speed: float,
	curve_exp: float
) -> float:
	var distance: float = absf(target - current)
	if distance <= 0.0:
		return target

	var target_abs: float = maxf(absf(target), stop_epsilon)
	var progress: float = clampf(absf(current) / target_abs, 0.0, 1.0)
	var speed: float = lerpf(max_speed, min_speed, pow(progress, curve_exp))
	var step: float = speed * delta
	if step >= distance:
		return target

	return current + signf(target - current) * step

func _move_inward_to_center(
	current: float,
	delta: float,
	start_abs: float,
	max_speed: float,
	min_speed: float,
	curve_exp: float
) -> float:
	var distance: float = absf(current)
	if distance <= 0.0:
		return 0.0

	var base: float = maxf(start_abs, stop_epsilon)
	var progress: float = clampf(1.0 - (distance / base), 0.0, 1.0)
	var speed: float = lerpf(min_speed, max_speed, pow(progress, curve_exp))
	var step: float = speed * delta

	if step >= distance:
		return 0.0

	return current - signf(current) * step

func _update_icon() -> void:
	var half_bar := _bar_track.size.x * 0.5
	var center_x := _bar_track.position.x + half_bar
	var icon_center_x := center_x + (_x * half_bar)
	_icon.position.x = icon_center_x - (_icon.size.x * 0.5)

func get_value() -> float:
	return _x

func reset_to_center() -> void:
	_x = 0.0
	_peak_on_release = 0.0
	_inward_start_abs = 0.0
	_press_direction = 1.0
	_phase = Phase.IDLE
	_update_icon()
	emit_signal("value_changed", _x)
