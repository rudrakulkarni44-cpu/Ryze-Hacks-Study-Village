extends Control

signal menu_closed

@export var volume_line_edit_path: NodePath
@export var resume_button_path: NodePath
@export var close_button_path: NodePath

@onready var volume_line_edit: LineEdit = get_node_or_null(volume_line_edit_path) as LineEdit
@onready var resume_button: BaseButton = get_node_or_null(resume_button_path) as BaseButton
@onready var close_button: BaseButton = get_node_or_null(close_button_path) as BaseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_configure_descendants(self)

	if volume_line_edit != null:
		volume_line_edit.editable = true
		volume_line_edit.focus_mode = Control.FOCUS_ALL
		var normal_color: Color = volume_line_edit.get_theme_color("font_color")
		volume_line_edit.add_theme_color_override("font_uneditable_color", normal_color)

	if resume_button != null and not resume_button.pressed.is_connected(close_menu):
		resume_button.pressed.connect(close_menu)
	if close_button != null and not close_button.pressed.is_connected(close_menu):
		close_button.pressed.connect(close_menu)


func _configure_descendants(node: Node) -> void:
	for child in node.get_children():
		child.process_mode = Node.PROCESS_MODE_ALWAYS
		if child is Control and not (child is BaseButton) and not (child is LineEdit):
			# Keep containers/labels from blocking clicks unless they are a PanelContainer
			if child is PanelContainer:
				child.mouse_filter = Control.MOUSE_FILTER_STOP
			elif child is Label or child is TextureRect or child is ColorRect:
				child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_configure_descendants(child)


func open_menu() -> void:
	visible = true
	move_to_front()
	if volume_line_edit != null:
		volume_line_edit.editable = true
		volume_line_edit.grab_focus()


func close_menu() -> void:
	if volume_line_edit != null:
		volume_line_edit.release_focus()
	visible = false
	menu_closed.emit()


func toggle_menu() -> void:
	if visible:
		close_menu()
	else:
		open_menu()
