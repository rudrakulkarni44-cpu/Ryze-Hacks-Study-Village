extends Node2D

@export var world_timer: CanvasLayer
@export var dialogue_resource: DialogueResource
@export var start_break_title: String = "start_break"
@export var break_ended_title: String = "break_ended"
@onready var sfx: AudioStreamPlayer = get_node_or_null("AudioStreamPlayer") as AudioStreamPlayer


func _get_state() -> Node:
	return get_node_or_null("/root/BreakState")


func _get_world_timer() -> CanvasLayer:
	if world_timer != null:
		return world_timer
	return get_node_or_null("world_timer") as CanvasLayer


func _ready() -> void:
	call_deferred("_handle_spawn_arrival_dialogue")


func _is_world_clock_zero() -> bool:
	var state := _get_state()
	if state == null:
		return false

	var had_break := false
	if "break_end_unix" in state:
		had_break = float(state.break_end_unix) > 0.0
	if not had_break:
		return false

	var remaining := 0
	if state.has_method("get_break_remaining_seconds"):
		remaining = int(state.get_break_remaining_seconds())
	return remaining <= 0


func _handle_spawn_arrival_dialogue() -> void:
	var state := _get_state()
	if state == null:
		push_warning("Spawn: BreakState autoload not found.")
		return

	print(
		"Spawn arrival -> study:",
		state.pending_study_finished_dialogue if "pending_study_finished_dialogue" in state else false,
		" break_pending:",
		state.pending_break_finished_dialogue if "pending_break_finished_dialogue" in state else false,
		" shown:",
		state.break_finished_dialogue_shown if "break_finished_dialogue_shown" in state else false,
		" unix:",
		state.break_end_unix if "break_end_unix" in state else 0.0
	)

	# 1. Coming out of StudyLock -> show the start-break prompt FIRST
	if "pending_study_finished_dialogue" in state and bool(state.pending_study_finished_dialogue):
		state.pending_study_finished_dialogue = false
		if "pending_break_finished_dialogue" in state:
			state.pending_break_finished_dialogue = false
		if _show_dialogue(dialogue_resource, start_break_title) and sfx != null:
			sfx.play()
		return

	# 2. Break actually finished while away -> show the break-ended prompt
	var pending_break_end := "pending_break_finished_dialogue" in state and bool(state.pending_break_finished_dialogue)
	var already_shown := "break_finished_dialogue_shown" in state and bool(state.break_finished_dialogue_shown)

	if pending_break_end and _is_world_clock_zero() and not already_shown:
		state.break_finished_dialogue_shown = true
		state.pending_break_finished_dialogue = false

		var timer := _get_world_timer()
		if timer != null and timer.has_method("_show_spawn_finish_dialogue"):
			timer._dialogue_shown_for_finish = false
			timer._show_spawn_finish_dialogue()
			if sfx != null:
				sfx.play()
			return

		if _show_dialogue(dialogue_resource, break_ended_title) and sfx != null:
			sfx.play()


func _show_dialogue(resource: DialogueResource, title: String) -> bool:
	if resource == null:
		push_warning("Spawn: dialogue_resource is not assigned in the Inspector.")
		return false

	var dm := get_node_or_null("/root/DialogueManager")
	if dm != null and dm.has_method("show_dialogue_balloon"):
		dm.show_dialogue_balloon(resource, title)
		return true

	if Engine.has_singleton("DialogueManager"):
		var singleton_dm := Engine.get_singleton("DialogueManager")
		if singleton_dm.has_method("show_dialogue_balloon"):
			singleton_dm.show_dialogue_balloon(resource, title)
			return true

	push_warning("Spawn: DialogueManager autoload not found.")
	return false


func start_world_timer(minutes: float = -1.0) -> void:
	var timer := _get_world_timer()
	if timer != null and timer.has_method("start_lock"):
		timer.start_lock(minutes)
		return

	var state := _get_state()
	if state != null and state.has_method("start_break_timer"):
		state.start_break_timer(minutes)
