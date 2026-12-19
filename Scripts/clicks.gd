extends Node2D

@onready var _area: Area2D = _find_area_2d(self)

func _ready() -> void:
	print(name, " ready | _area found: ", _area != null)
	if _area and not _area.input_event.is_connected(_on_area_2d_input_event):
		_area.input_event.connect(_on_area_2d_input_event)

func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("Clicked target: ", name, " at ", global_position)
		var spawner := _find_spawner()
		if spawner and spawner.has_method("hit_target"):
			spawner.hit_target(self)
		else:
			queue_free()

func _find_spawner() -> Node:
	var current := get_parent()
	while current != null:
		if current.has_method("hit_target"):
			return current
		current = current.get_parent()
	return null

func _find_area_2d(root: Node) -> Area2D:
	if root is Area2D:
		return root
	for child in root.find_children("*", "Area2D", true, false):
		return child as Area2D
	return null
