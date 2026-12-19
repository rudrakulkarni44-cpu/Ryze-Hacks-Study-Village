extends Control

@export var study_input: LineEdit
@export var break_input: LineEdit
@export var start_button: Button
@export var study_scene: PackedScene


func _ready() -> void:
	if study_input != null:
		study_input.text = str(BreakState.study_minutes)
	if break_input != null:
		break_input.text = str(BreakState.break_minutes)
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	if study_input != null and study_input.text.strip_edges().is_valid_float():
		var parsed_study := study_input.text.strip_edges().to_float()
		if parsed_study > 0.0:
			BreakState.study_minutes = parsed_study

	if break_input != null and break_input.text.strip_edges().is_valid_float():
		var parsed_break := break_input.text.strip_edges().to_float()
		if parsed_break > 0.0:
			BreakState.break_minutes = parsed_break

	if study_scene != null:
		get_tree().change_scene_to_packed(study_scene)
