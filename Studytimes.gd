extends Node2D

@export var hover_scale := Vector2(1.08, 1.08)
@export var duration := 0.12

func _ready() -> void:
	# Wait one frame so containers finish sizing all buttons first
	await get_tree().process_frame
	_setup_buttons(self)

func _setup_buttons(node: Node) -> void:
	for child in node.get_children():
		# BaseButton covers Button, TextureButton, CheckBox, etc.
		if child is BaseButton:
			child.pivot_offset = child.size / 2.0
			child.resized.connect(func(): child.pivot_offset = child.size / 2.0)
			child.mouse_entered.connect(_animate_button.bind(child, hover_scale))
			child.mouse_exited.connect(_animate_button.bind(child, Vector2.ONE))
		
		# Keep searching deeper into containers
		_setup_buttons(child)

func _animate_button(btn: BaseButton, target_scale: Vector2) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "scale", target_scale, duration)
