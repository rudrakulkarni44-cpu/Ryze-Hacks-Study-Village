extends CharacterBody2D

const SPEED := 70.0
var current_dir := "none"

@export var interact_range: float = 120.0

var _nearby_actionables: Array[DialogueActionable2D] = []
var _dialogue_busy: bool = false


func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

	for node in get_tree().get_nodes_in_group("dialogue_actionables"):
		if node is DialogueActionable2D:
			_connect_actionable(node)

	get_tree().node_added.connect(_on_tree_node_added)

	var dm := _get_dialogue_manager()
	if dm != null:
		if dm.has_signal("dialogue_started") and not dm.dialogue_started.is_connected(_on_dialogue_started):
			dm.dialogue_started.connect(_on_dialogue_started)
		if dm.has_signal("dialogue_ended") and not dm.dialogue_ended.is_connected(_on_dialogue_ended):
			dm.dialogue_ended.connect(_on_dialogue_ended)


func _get_dialogue_manager() -> Node:
	var autoload := get_node_or_null("/root/DialogueManager")
	if autoload != null:
		return autoload
	var singleton := Engine.get_singleton("DialogueManager")
	return singleton as Node


func _physics_process(delta: float) -> void:
	player_movement(delta)


func _is_dialogue_active() -> bool:
	if _dialogue_busy:
		return true

	var dm := _get_dialogue_manager()
	if dm != null:
		if dm.has_method("get_current_dialogue_balloon") and dm.get_current_dialogue_balloon() != null:
			return true
		if "is_dialogue_running" in dm and dm.is_dialogue_running:
			return true

	for node in get_tree().get_nodes_in_group("dialogue_ui"):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			return true

	for child in get_tree().root.get_children():
		var n := child.name.to_lower()
		if ("balloon" in n or "dialogue" in n) and child is CanvasItem and (child as CanvasItem).is_visible_in_tree():
			return true

	return false


func player_movement(_delta: float) -> void:
	if _is_dialogue_active():
		velocity = Vector2.ZERO
		play_anim(0)
		move_and_slide()
		return

	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("ui_right"):
		current_dir = "right"
		input_dir = Vector2.RIGHT
	elif Input.is_action_pressed("ui_left"):
		current_dir = "left"
		input_dir = Vector2.LEFT
	elif Input.is_action_pressed("ui_down"):
		current_dir = "down"
		input_dir = Vector2.DOWN
	elif Input.is_action_pressed("ui_up"):
		current_dir = "up"
		input_dir = Vector2.UP

	if input_dir != Vector2.ZERO:
		velocity = input_dir * SPEED
		play_anim(1)
	else:
		velocity = Vector2.ZERO
		play_anim(0)

	move_and_slide()


func play_anim(movement: int) -> void:
	var anim := $AnimatedSprite2D
	if movement == 0:
		anim.play("front_idle")
		return

	match current_dir:
		"right":
			anim.flip_h = false
			anim.play("side_walk")
		"left":
			anim.flip_h = true
			anim.play("side_walk")
		"up":
			anim.flip_h = true
			anim.play("back_walk")
		"down":
			anim.flip_h = true
			anim.play("forward_walk")
		_:
			anim.play("front_idle")


func _on_tree_node_added(node: Node) -> void:
	if node is DialogueActionable2D:
		_connect_actionable(node)


func _connect_actionable(actionable: DialogueActionable2D) -> void:
	if not actionable.area_entered.is_connected(_on_actionable_area_entered):
		actionable.area_entered.connect(_on_actionable_area_entered.bind(actionable))
	if not actionable.area_exited.is_connected(_on_actionable_area_exited):
		actionable.area_exited.connect(_on_actionable_area_exited.bind(actionable))
	if not actionable.body_entered.is_connected(_on_actionable_body_entered):
		actionable.body_entered.connect(_on_actionable_body_entered.bind(actionable))
	if not actionable.body_exited.is_connected(_on_actionable_body_exited):
		actionable.body_exited.connect(_on_actionable_body_exited.bind(actionable))


func _on_actionable_area_entered(area: Area2D, actionable: DialogueActionable2D) -> void:
	if area == self or area.get_parent() == self:
		if actionable not in _nearby_actionables:
			_nearby_actionables.append(actionable)


func _on_actionable_area_exited(area: Area2D, actionable: DialogueActionable2D) -> void:
	if area == self or area.get_parent() == self:
		_nearby_actionables.erase(actionable)


func _on_actionable_body_entered(body: Node2D, actionable: DialogueActionable2D) -> void:
	if body == self:
		if actionable not in _nearby_actionables:
			_nearby_actionables.append(actionable)


func _on_actionable_body_exited(body: Node2D, actionable: DialogueActionable2D) -> void:
	if body == self:
		_nearby_actionables.erase(actionable)


func _unhandled_input(event: InputEvent) -> void:
	if _is_dialogue_active():
		return

	if event.is_action_pressed(&"ui_accept"):
		var target := _get_active_actionable()
		if target != null:
			get_viewport().set_input_as_handled()
			_dialogue_busy = true
			target.action()


func _get_active_actionable() -> DialogueActionable2D:
	_nearby_actionables = _nearby_actionables.filter(func(a: DialogueActionable2D) -> bool:
		return is_instance_valid(a)
	)

	if _nearby_actionables.is_empty():
		return null

	var nearest := DialogueActionable2D.get_nearest_actionable_to(global_position)
	if nearest != null and nearest in _nearby_actionables:
		if global_position.distance_to(nearest.global_position) <= interact_range:
			return nearest

	return _nearby_actionables[0]


func _on_dialogue_started(_resource: Variant = null) -> void:
	_dialogue_busy = true


func _on_dialogue_ended(_resource: Variant = null) -> void:
	_dialogue_busy = false
