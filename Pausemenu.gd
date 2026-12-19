extends CanvasLayer

@onready var menu_root: Control = get_child(0) as Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 300
	if menu_root != null:
		menu_root.visible = false
	visible = false


func is_menu_open() -> bool:
	return visible


func open_menu() -> void:
	visible = true
	if menu_root != null:
		menu_root.visible = true


func close_menu() -> void:
	visible = false
	if menu_root != null:
		menu_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel", false):
		return

	# If the global menu is already open, Esc closes it and consumes the input
	# so underlying HUDs/scenes don't also react to this Esc press.
	if is_menu_open():
		close_menu()
		get_viewport().set_input_as_handled()
		return

	# Do not open the global menu if a LineEdit or other text control currently has focus
	# and is using Esc/cancel behavior, or if a scene already handled ui_cancel.
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	open_menu()
	get_viewport().set_input_as_handled()
