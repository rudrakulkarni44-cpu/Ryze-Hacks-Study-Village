extends Camera2D

@export var target: Node2D
@export var follow_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	if target == null:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Node2D:
			target = players[0]

	position_smoothing_enabled = false

	if is_instance_valid(target):
		global_position = (target.global_position + follow_offset).round()


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return

	global_position = (target.global_position + follow_offset).round()
