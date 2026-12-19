extends CanvasLayer

signal transition_midway
signal transition_finished

@export var transition_shader: Shader = preload("res://scene_transition.gdshader")
@export var duration: float = 0.35
@export var transition_color: Color = Color(0.04, 0.06, 0.05, 1.0)
@export var use_iris_wipe: bool = true

var _rect: ColorRect
var _material: ShaderMaterial
var _is_transitioning: bool = false


func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rect = ColorRect.new()
	_rect.name = "TransitionRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.process_mode = Node.PROCESS_MODE_ALWAYS
	_rect.visible = false

	_material = ShaderMaterial.new()
	_material.shader = transition_shader
	_material.set_shader_parameter("progress", 0.0)
	_material.set_shader_parameter("transition_color", transition_color)
	_material.set_shader_parameter("use_iris_wipe", use_iris_wipe)
	_rect.material = _material

	add_child(_rect)


func goto_scene(target: Variant) -> void:
	if _is_transitioning or target == null:
		return

	if target is PackedScene:
		await _run_transition(func() -> void:
			get_tree().change_scene_to_packed(target)
		)
	elif target is String and not target.is_empty():
		await _run_transition(func() -> void:
			get_tree().change_scene_to_file(target)
		)
	else:
		push_warning("SceneTransition.goto_scene expected a PackedScene or non-empty String path.")


func _run_transition(swap_callable: Callable) -> void:
	_is_transitioning = true
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_material.set_shader_parameter("transition_color", transition_color)
	_material.set_shader_parameter("use_iris_wipe", use_iris_wipe)

	# Wipe / fade IN
	var tween_in := create_tween()
	tween_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_in.tween_method(_set_progress, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween_in.finished

	# Swap scene while screen is fully covered
	get_tree().paused = false
	swap_callable.call()
	transition_midway.emit()

	# Let the new scene enter the tree and run _ready()
	await get_tree().process_frame

	# Wipe / fade OUT
	var tween_out := create_tween()
	tween_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_out.tween_method(_set_progress, 1.0, 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween_out.finished

	_rect.visible = false
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
	transition_finished.emit()


func _set_progress(value: float) -> void:
	_material.set_shader_parameter("progress", value)
