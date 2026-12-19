extends Button

@export var target_scene: PackedScene


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	if target_scene == null:
		push_warning("Target Scene is not assigned on button: " + name)
		return

	get_tree().change_scene_to_packed(target_scene)
