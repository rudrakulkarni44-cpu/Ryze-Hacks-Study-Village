extends Button

@export var close_on_press: bool = true

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	if close_on_press:
		close_parent_menu()

func close_parent_menu() -> void:
	var current: Node = get_parent()
	while current != null:
		if current is Window:
			current.hide()
			return
		if current is Control or current is CanvasLayer:
			current.visible = false
			return
		current = current.get_parent()
