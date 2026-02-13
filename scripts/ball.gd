extends RigidBody2D

@export var collision_shape_path: NodePath = NodePath("CollisionShape2D")
@export var visual_path: NodePath = NodePath("BallVisual")
@export var highlight_path: NodePath = NodePath("BallHighlight")

@export var min_diameter_factor: float = 0.5
@export var max_diameter_factor: float = 2.0

var _base_radius: float = 0.0
var _target_factor: float = 1.0

@onready var _collision_shape: CollisionShape2D = get_node(collision_shape_path) as CollisionShape2D
@onready var _shape: CircleShape2D = _collision_shape.shape as CircleShape2D
@onready var _visual: Node2D = get_node(visual_path) as Node2D
@onready var _highlight: Node2D = get_node(highlight_path) as Node2D

func _ready() -> void:
	_base_radius = _shape.radius
	_apply_factor(_target_factor)

func set_diameter_factor(factor: float) -> void:
	_target_factor = clampf(factor, min_diameter_factor, max_diameter_factor)

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var desired_radius: float = _base_radius * _target_factor
	var current_radius: float = _shape.radius
	var delta_radius: float = desired_radius - current_radius
	if absf(delta_radius) <= 0.0001:
		return

	_shape.radius = desired_radius
	_visual.scale = Vector2.ONE * _target_factor
	_highlight.scale = Vector2.ONE * _target_factor

	if _is_grounded(state, current_radius):
		var xf: Transform2D = state.transform
		xf.origin.y -= delta_radius
		state.transform = xf

func _is_grounded(state: PhysicsDirectBodyState2D, radius_before_resize: float) -> bool:
	var contact_count: int = state.get_contact_count()
	for i in contact_count:
		var contact_local: Vector2 = state.get_contact_local_position(i)
		var contact_world: Vector2 = state.transform * contact_local
		var from_center: Vector2 = contact_world - state.transform.origin
		if from_center.y >= radius_before_resize * 0.2:
			return true
	return false

func _apply_factor(factor: float) -> void:
	_target_factor = clampf(factor, min_diameter_factor, max_diameter_factor)
	_shape.radius = _base_radius * _target_factor
	_visual.scale = Vector2.ONE * _target_factor
	_highlight.scale = Vector2.ONE * _target_factor
