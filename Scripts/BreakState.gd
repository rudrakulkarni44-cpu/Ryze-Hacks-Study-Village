extends Node

signal break_timer_finished

var pending_break_dialogue: bool = false
var pending_study_finished_dialogue: bool = false
var pending_break_finished_dialogue: bool = false
var break_finished_dialogue_shown: bool = false

var study_minutes: float = 25.0
var break_minutes: float = 5.0

var break_end_unix: float = 0.0
var break_active: bool = false
var _break_finished_emitted: bool = false
var spawn_point_name: String = ""


func _process(_delta: float) -> void:
	if not break_active:
		return

	if get_break_remaining_seconds() <= 0:
		break_active = false
		pending_break_finished_dialogue = true
		if not _break_finished_emitted:
			_break_finished_emitted = true
			break_timer_finished.emit()


func start_break_timer(minutes: float = -1.0) -> void:
	var chosen := minutes if minutes > 0.0 else break_minutes
	if chosen <= 0.0:
		chosen = 5.0
	break_minutes = chosen
	break_end_unix = Time.get_unix_time_from_system() + (chosen * 60.0)
	break_active = true
	_break_finished_emitted = false
	pending_break_finished_dialogue = false
	break_finished_dialogue_shown = false


func get_break_remaining_seconds() -> int:
	if not break_active and break_end_unix <= 0.0:
		return 0
	return maxi(0, int(ceil(break_end_unix - Time.get_unix_time_from_system())))


func teleport_to(scene_path: String, target_spawn_name: String = "") -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("Teleport failed: scene does not exist -> " + scene_path)
		return
	spawn_point_name = target_spawn_name
	get_tree().paused = false

	var transition := get_node_or_null("/root/SceneTransition")
	if transition != null and transition.has_method("goto_scene"):
		await transition.goto_scene(scene_path)
	else:
		get_tree().change_scene_to_file(scene_path)
