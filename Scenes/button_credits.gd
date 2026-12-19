extends Button

@export_file("*.tscn") var target_scene_path: String = ""


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	if target_scene_path.is_empty():
		push_warning("Target Scene Path is not set on button: " + name)
		return
	if not ResourceLoader.exists(target_scene_path):
		push_warning("Scene path does not exist: " + target_scene_path)
		return

	get_tree().change_scene_to_file(target_scene_path)
