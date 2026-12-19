extends CanvasLayer

signal unlocked

@export var study_minutes: float = 25.0
@export var target_scene: PackedScene
@export var pause_menu_path: NodePath
@export var pause_panel: PanelContainer
@export var volume_line_edit: LineEdit
@export var lock_menu: Control

@onready var backdrop: ColorRect = get_node_or_null("Backdrop2") as ColorRect
@onready var min_tens_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/MinTens/TextureRect/DigitLabel") as Label
@onready var min_units_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/MinUnits/TextureRect/DigitLabel") as Label
@onready var colon_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/ColonLabel") as Label
@onready var sec_tens_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/SecondTens/TextureRect/DigitLabel") as Label
@onready var sec_units_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/ClockRow/SecondUnits/TextureRect/DigitLabel") as Label
@onready var status_label: Label = get_node_or_null("Backdrop2/CenterContainer/VBoxContainer/StatusLabel") as Label

var _end_unix: float = 0.0
var _active: bool = false
var _transitioning: bool = false


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true

	study_minutes = _get_study_minutes_fallback()
	_configure_menu_nodes()

	if _is_valid_control(backdrop):
		backdrop.process_mode = Node.PROCESS_MODE_ALWAYS
		backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		backdrop.visibility_changed.connect(_on_backdrop_visibility_changed)

	if _is_valid_control(lock_menu):
		lock_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		lock_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_menu.visible = false

	if colon_label != null:
		colon_label.text = ":"

	call_deferred("start_lock", study_minutes)


func _is_valid_node(node: Node) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree()


func _is_valid_control(ctrl: Control) -> bool:
	return ctrl != null and is_instance_valid(ctrl) and ctrl.is_inside_tree()


func _get_state() -> Node:
	return get_node_or_null("/root/BreakState")


func _get_study_minutes_fallback() -> float:
	var state := _get_state()
	if state != null and "study_minutes" in state and float(state.study_minutes) > 0.0:
		return float(state.study_minutes)
	return study_minutes if study_minutes > 0.0 else 25.0


func _configure_menu_nodes() -> void:
	if _is_valid_control(pause_panel):
		pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if _is_valid_control(volume_line_edit):
		volume_line_edit.process_mode = Node.PROCESS_MODE_ALWAYS
		volume_line_edit.editable = true
		volume_line_edit.focus_mode = Control.FOCUS_ALL
		var normal_color: Color = volume_line_edit.get_theme_color("font_color")
		volume_line_edit.add_theme_color_override("font_uneditable_color", normal_color)


func assign_menu_refs(panel: PanelContainer, line_edit: LineEdit) -> void:
	if _is_valid_control(panel):
		pause_panel = panel
	if _is_valid_control(line_edit):
		volume_line_edit = line_edit
	_configure_menu_nodes()


func _on_backdrop_visibility_changed() -> void:
	if not _is_valid_control(backdrop):
		return
	if not backdrop.visible and _active and not _transitioning:
		backdrop.visible = true
		backdrop.modulate.a = 1.0


func start_lock(minutes: float = -1.0) -> void:
	var chosen_minutes := minutes
	if chosen_minutes <= 0.0:
		chosen_minutes = _get_study_minutes_fallback()
	if chosen_minutes <= 0.0:
		chosen_minutes = 25.0

	study_minutes = chosen_minutes
	_end_unix = Time.get_unix_time_from_system() + (chosen_minutes * 60.0)
	_active = true
	_transitioning = false
	visible = true
	get_tree().paused = true

	if _is_valid_control(backdrop):
		backdrop.visible = true
		backdrop.modulate.a = 1.0
	if status_label != null:
		status_label.text = "Study session in progress"

	_update_clock()


func _process(_delta: float) -> void:
	if not _active or _transitioning:
		return

	if _is_valid_control(backdrop) and not backdrop.visible:
		backdrop.visible = true
		backdrop.modulate.a = 1.0

	_update_clock()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _transitioning or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		toggle_lock_menu()
		get_viewport().set_input_as_handled()


func toggle_lock_menu() -> void:
	if _is_valid_control(lock_menu):
		if lock_menu.visible:
			close_lock_menu()
		else:
			open_lock_menu()
		return
	open_pause_menu()


func open_lock_menu() -> void:
	_configure_menu_nodes()
	if _is_valid_control(lock_menu):
		lock_menu.visible = true
		lock_menu.move_to_front()
	if _is_valid_control(pause_panel):
		pause_panel.visible = true
		pause_panel.modulate.a = 1.0
		if pause_panel.get_parent() is Control:
			pause_panel.move_to_front()
	if _is_valid_control(volume_line_edit):
		volume_line_edit.visible = true
		volume_line_edit.editable = true
		volume_line_edit.grab_focus()
	get_tree().paused = true


func close_lock_menu() -> void:
	if _is_valid_control(volume_line_edit):
		volume_line_edit.release_focus()
	if _is_valid_control(lock_menu):
		lock_menu.visible = false
	if _is_valid_control(pause_panel):
		pause_panel.visible = false


func _get_pause_menu() -> Node:
	var menu := get_node_or_null(pause_menu_path) if not pause_menu_path.is_empty() else null
	if menu == null:
		menu = get_tree().root.find_child("PauseMenu", true, false)
	return menu if _is_valid_node(menu) else null


func _is_menu_open() -> bool:
	if _is_valid_control(lock_menu):
		return lock_menu.visible
	if _is_valid_control(pause_panel):
		return pause_panel.visible
	var menu := _get_pause_menu()
	if menu == null:
		return false
	if "visible" in menu and not menu.visible:
		return false
	for child in menu.get_children():
		if child is CanvasItem and child.visible:
			return true
	return "visible" in menu and menu.visible


func open_pause_menu() -> void:
	_configure_menu_nodes()

	var menu := _get_pause_menu()
	if menu != null:
		if menu is CanvasLayer:
			menu.layer = max(menu.layer, layer + 1)
		if "process_mode" in menu:
			menu.process_mode = Node.PROCESS_MODE_ALWAYS
		if "visible" in menu:
			menu.visible = true
		if menu.has_method("open_menu"):
			menu.open_menu()

	if _is_valid_control(pause_panel):
		pause_panel.visible = true
		pause_panel.modulate.a = 1.0
		if pause_panel.get_parent() is Control:
			pause_panel.move_to_front()

	if _is_valid_control(volume_line_edit):
		volume_line_edit.visible = true
		volume_line_edit.editable = true
		volume_line_edit.grab_focus()

	get_tree().paused = true


func is_lock_active() -> bool:
	return _active and not _transitioning


func _update_clock() -> void:
	var remaining: int = maxi(0, int(ceil(_end_unix - Time.get_unix_time_from_system())))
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

	if remaining <= 0:
		_unlock()


func _unlock() -> void:
	if _transitioning:
		return
	_transitioning = true
	_active = false
	close_lock_menu()

	if _is_valid_control(backdrop):
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(backdrop, "modulate:a", 0.0, 0.35)
		await tween.finished
		backdrop.visible = false
		backdrop.modulate.a = 1.0

	var state := _get_state()
	if state != null:
		if "pending_break_finished_dialogue" in state:
			state.pending_break_finished_dialogue = false
		if "pending_break_dialogue" in state:
			state.pending_break_dialogue = false
		if "pending_study_finished_dialogue" in state:
			state.pending_study_finished_dialogue = true

	unlocked.emit()

	if target_scene != null:
		var transition := get_node_or_null("/root/SceneTransition")
		if transition != null and transition.has_method("goto_scene"):
			await transition.goto_scene(target_scene)
		else:
			get_tree().paused = false
			get_tree().change_scene_to_packed(target_scene)
	else:
		get_tree().paused = false
		push_warning("Target Scene is not assigned in the Inspector.")
