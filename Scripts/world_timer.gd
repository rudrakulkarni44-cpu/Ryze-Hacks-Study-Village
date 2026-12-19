extends CanvasLayer

signal unlocked

@export var break_minutes: float = 5.0
@export var auto_start: bool = false
@export_file("*.tscn") var target_scene_path: String = ""
@export var break_finished_dialogue: DialogueResource
@export var dialogue_start_title: String = "break_ended"

@onready var backdrop: ColorRect = get_node_or_null("Backdrop2") as ColorRect
@onready var min_tens_label: Label = get_node_or_null("Backdrop/CenterContainer/VBoxContainer/ClockRow/MinTens/TextureRect1/DigitLabel1") as Label
@onready var min_units_label: Label = get_node_or_null("Backdrop/CenterContainer/VBoxContainer/ClockRow/MinUnits/TextureRect1/DigitLabel1") as Label
@onready var colon_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/ColonLabel") as Label
@onready var sec_tens_label: Label = get_node_or_null("Backdrop/CenterContainer/VBoxContainer/ClockRow/SecTens/TextureRect1/DigitLabel1") as Label
@onready var sec_units_label: Label = get_node_or_null("Backdrop/CenterContainer/VBoxContainer/ClockRow/SecUnits/TextureRect1/DigitLabel1") as Label
@onready var status_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/StatusLabel") as Label

var _transitioning: bool = false
var _dialogue_shown_for_finish: bool = false


func _get_state() -> Node:
	return get_node_or_null("/root/BreakState")


func _get_break_minutes_fallback() -> float:
	var state := _get_state()
	if state != null and "break_minutes" in state and float(state.break_minutes) > 0.0:
		return float(state.break_minutes)
	return break_minutes if break_minutes > 0.0 else 5.0


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true

	break_minutes = _get_break_minutes_fallback()
	_hide_background_only()

	if colon_label != null:
		colon_label.text = ":"

	var state := _get_state()
	if state != null and state.has_signal("break_timer_finished"):
		if not state.break_timer_finished.is_connected(_on_break_timer_finished):
			state.break_timer_finished.connect(_on_break_timer_finished)

	if auto_start:
		call_deferred("start_lock", break_minutes)
	else:
		_update_clock()

	call_deferred("_check_pending_spawn_dialogue")


func _hide_background_only() -> void:
	if backdrop != null:
		backdrop.process_mode = Node.PROCESS_MODE_ALWAYS
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop.visible = true
		backdrop.self_modulate.a = 0.0

	var bg_one := get_node_or_null("Backdrop") as CanvasItem
	if bg_one != null:
		bg_one.visible = true
		bg_one.self_modulate.a = 0.0
		if bg_one is Control:
			(bg_one as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func start_lock(minutes: float = -1.0) -> void:
	var chosen_minutes := minutes
	if chosen_minutes <= 0.0:
		chosen_minutes = _get_break_minutes_fallback()
	if chosen_minutes <= 0.0:
		chosen_minutes = 5.0

	break_minutes = chosen_minutes
	_transitioning = false
	_dialogue_shown_for_finish = false
	visible = true

	var state := _get_state()
	if state != null:
		if "pending_break_dialogue" in state:
			state.pending_break_dialogue = false
		if state.has_method("start_break_timer"):
			state.start_break_timer(chosen_minutes)

	_hide_background_only()

	if status_label != null:
		status_label.text = "Break session in progress"

	_update_clock()


func _process(_delta: float) -> void:
	if _transitioning:
		return
	_update_clock()


func _get_remaining_seconds() -> int:
	var state := _get_state()
	if state != null and state.has_method("get_break_remaining_seconds"):
		return int(state.get_break_remaining_seconds())
	return 0


func _is_in_spawn_scene() -> bool:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return false
	return current_scene.name == "Spawn" or current_scene.scene_file_path.ends_with("/Spawn.tscn")


func _check_pending_spawn_dialogue() -> void:
	if _dialogue_shown_for_finish or not _is_in_spawn_scene():
		return
	if _get_remaining_seconds() > 0:
		return

	var state := _get_state()
	var should_show := false
	if state != null and "pending_break_dialogue" in state:
		should_show = bool(state.pending_break_dialogue)

	if should_show:
		_show_spawn_finish_dialogue()


func _show_spawn_finish_dialogue() -> void:
	if _dialogue_shown_for_finish:
		return
	if not _is_in_spawn_scene():
		var state := _get_state()
		if state != null and "pending_break_dialogue" in state:
			state.pending_break_dialogue = true
		return
	if break_finished_dialogue == null:
		return

	_dialogue_shown_for_finish = true
	var state := _get_state()
	if state != null and "pending_break_dialogue" in state:
		state.pending_break_dialogue = false

	if Engine.has_singleton("DialogueManager"):
		DialogueManager.show_dialogue_balloon(break_finished_dialogue, dialogue_start_title)
	elif get_tree().root.has_node("DialogueManager"):
		get_tree().root.get_node("DialogueManager").show_dialogue_balloon(break_finished_dialogue, dialogue_start_title)


func _on_break_timer_finished() -> void:
	var state := _get_state()
	if _is_in_spawn_scene():
		if state != null and "pending_break_dialogue" in state:
			state.pending_break_dialogue = false
		_show_spawn_finish_dialogue()
	else:
		if state != null and "pending_break_dialogue" in state:
			state.pending_break_dialogue = true


func _update_clock() -> void:
	var remaining: int = _get_remaining_seconds()
	var mins: int = remaining / 60
	var secs: int = remaining % 60

	var min_str: String = "%02d" % mins
	var sec_str: String = "%02d" % secs

	if min_tens_label != null:
		min_tens_label.text = min_str[0]
	if min_units_label != null:
		min_units_label.text = min_str[1]
	if colon_label != null:
		colon_label.text = ":"
	if sec_tens_label != null:
		sec_tens_label.text = sec_str[0]
	if sec_units_label != null:
		sec_units_label.text = sec_str[1]

	if remaining <= 0 and not target_scene_path.is_empty():
		var state := _get_state()
		var was_active := false
		if state != null and "break_active" in state:
			was_active = bool(state.break_active)
		if was_active or auto_start:
			_unlock()


func _unlock() -> void:
	if _transitioning:
		return
	_transitioning = true

	var state := _get_state()
	if state != null and "pending_break_dialogue" in state and not _is_in_spawn_scene():
		state.pending_break_dialogue = true

	unlocked.emit()

	if not target_scene_path.is_empty() and ResourceLoader.exists(target_scene_path):
		if Engine.has_singleton("SceneTransition") or get_tree().root.has_node("SceneTransition"):
			await SceneTransition.goto_scene(target_scene_path)
		else:
			get_tree().change_scene_to_file(target_scene_path)
	else:
		push_warning("Target Scene Path is empty or does not exist.")
