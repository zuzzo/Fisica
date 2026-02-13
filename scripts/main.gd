extends Node2D

@onready var _bar_widget: Control = $UiLayer/HUD/BarWidget
@onready var _ball: RigidBody2D = $World/Ball

func _ready() -> void:
	_bar_widget.value_changed.connect(_on_bar_value_changed)
	_on_bar_value_changed(_bar_widget.get_value())

func _on_bar_value_changed(indicator_value: float) -> void:
	var t: float = clampf(indicator_value, -1.0, 1.0)
	var diameter_factor: float = pow(2.0, t) # -1 -> 0.5x, 0 -> 1x, +1 -> 2x
	if _ball.has_method("set_diameter_factor"):
		_ball.call("set_diameter_factor", diameter_factor)
