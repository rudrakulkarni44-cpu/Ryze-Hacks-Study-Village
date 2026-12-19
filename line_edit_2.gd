extends LineEdit

@export var min_value: float = 0.1
@export var max_value: float = 60.0
@export var default_value: float = 1.0

var value: float = 1.0


func _ready() -> void:
	set_value(default_value)
	text_submitted.connect(func(_t: String) -> void: set_value(text.to_float()))
	focus_exited.connect(func() -> void: set_value(text.to_float()))


func set_value(new_val: float) -> void:
	value = clampf(new_val, min_value, max_value)
	text = str(snappedf(value, 0.01))

func set_menu_open(open: bool) -> void:
	visible = open
	get_tree().paused = open
