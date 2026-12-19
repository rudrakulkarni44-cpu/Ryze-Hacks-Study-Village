extends Node2D

const SAVE_PATH: String = "user://target_highscore.cfg"

@export var spawn_scene: PackedScene
@export var object_to_spawn: PackedScene
@export var anim_name: StringName = &"default"
@export var fallback_lifetime: float = 0.0 # > 0 to force expiration if anim doesn't finish
@export var hud_margin_fraction: float = 0.125 # 1/8 of the screen
@export_enum("top", "bottom", "left", "right") var hud_side: String = "top"
@export var target_z_index: int = 20
@export var fade_in_on_ready: bool = true
@export var transition_fade_duration: float = 0.35

@export var score_label: Label
@export var high_label: Label
@export var status_label: Label # Drag HighLabel2 here

var _markers: Array[Node2D] = []
var _order: Array[int] = []
var _step_index: int = 0
var _active_instance: Node = null
var _round_token: int = 0
var _score: int = 0
var _highscore: int = 0
var _game_running: bool = false
var _game_over_state: bool = false
var _transitioning: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_collect_markers()
	_load_highscore()
	_new_game(false)

	if fade_in_on_ready:
		var transition := _get_transition()
		if transition != null and transition.has_method("play_fade_out"):
			await transition.play_fade_out(transition_fade_duration)


func _get_transition() -> Node:
	return get_node_or_null("/root/SceneTransition")


func _new_game(auto_start: bool) -> void:
	_clear_active_instance()
	_score = 0
	_game_over_state = false
	_show_score()

	if auto_start:
		_game_running = true
		if status_label != null:
			status_label.hide()
		_start_new_sequence()
		_spawn_current_step()
	else:
		_game_running = false
		if status_label != null:
			status_label.text = "PRESS SPACE TO START"
			status_label.show()


func _unhandled_input(event: InputEvent) -> void:
	if _game_running or _transitioning:
		return

	if event.is_action_pressed("ui_accept", false):
		get_viewport().set_input_as_handled()
		_new_game(true)
		return

	if _game_over_state and not GlobalMenu.is_menu_open() and (
		event.is_action_pressed("ui_cancel", false)
		or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q)
	):
		get_viewport().set_input_as_handled()
		quit_to_spawn()


func quit_to_spawn() -> void:
	if _transitioning:
		return
	_transitioning = true
	_game_running = false
	_clear_active_instance()
	_save_highscore()

	if spawn_scene == null:
		_transitioning = false
		push_warning("Assign Spawn Scene in the Inspector on the main node.")
		return

	var transition := _get_transition()
	if transition != null and transition.has_method("goto_scene"):
		await transition.goto_scene(spawn_scene)
	else:
		get_tree().paused = false
		get_tree().change_scene_to_packed(spawn_scene)


func hit_target(target: Node = null) -> void:
	if not _game_running or _active_instance == null or not is_instance_valid(_active_instance):
		return
	if target != null and target != _active_instance and not _active_instance.is_ancestor_of(target):
		return

	_round_token += 1
	var to_remove := _active_instance
	_active_instance = null
	if is_instance_valid(to_remove):
		to_remove.queue_free()

	_score += 1
	_update_highscore()
	_show_score()

	_step_index += 1
	if _step_index >= _order.size():
		_start_new_sequence()

	_spawn_current_step()


func _clear_active_instance() -> void:
	_round_token += 1
	if _active_instance != null and is_instance_valid(_active_instance):
		_active_instance.queue_free()
	_active_instance = null


func _on_target_expired(instance: Node, token: int) -> void:
	if not _game_running or token != _round_token or instance == null or instance != _active_instance:
		return

	_game_running = false
	_game_over_state = true
	_active_instance = null
	if is_instance_valid(instance):
		instance.queue_free()

	_update_highscore()
	_save_highscore()
	_show_score()

	if status_label != null:
		status_label.text = "GAME OVER\nSPACE: RESTART | ESC: QUIT"
		status_label.show()


func _update_highscore() -> void:
	if _score > _highscore:
		_highscore = _score


func _load_highscore() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		_highscore = int(cfg.get_value("stats", "highscore", 0))


func _save_highscore() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "highscore", _highscore)
	cfg.save(SAVE_PATH)


func _show_score() -> void:
	if score_label != null:
		score_label.text = "SCORE: " + str(_score)
	if high_label != null:
		high_label.text = "HIGH SCORE: " + str(_highscore)


func _collect_markers() -> void:
	_markers.clear()
	for child in get_children():
		if child is Marker2D:
			_markers.append(child)
	if _markers.is_empty():
		for child in get_children():
			if child is Node2D:
				_markers.append(child)


func _start_new_sequence() -> void:
	_order.clear()
	if _markers.is_empty():
		return
	var count := _markers.size()
	var start_idx := _rng.randi_range(0, count - 1)
	for offset in range(count):
		_order.append((start_idx + offset) % count)
	_step_index = 0


func _apply_hud_buffer(instance: Node, marker: Marker2D) -> void:
	if not (instance is Node2D):
		return

	var target_2d := instance as Node2D
	var view_size := get_viewport().get_visible_rect().size
	var buffer_x := view_size.x * clampf(hud_margin_fraction, 0.0, 0.5)
	var buffer_y := view_size.y * clampf(hud_margin_fraction, 0.0, 0.5)

	var desired_global := marker.global_position
	match hud_side:
		"top":
			desired_global.y = maxf(desired_global.y, buffer_y)
		"bottom":
			desired_global.y = minf(desired_global.y, view_size.y - buffer_y)
		"left":
			desired_global.x = maxf(desired_global.x, buffer_x)
		"right":
			desired_global.x = minf(desired_global.x, view_size.x - buffer_x)

	target_2d.position = marker.to_local(desired_global)


func _apply_target_z_index(instance: Node) -> void:
	if instance is CanvasItem:
		(instance as CanvasItem).z_index = target_z_index


func _hook_target_button(instance: Node, token: int) -> void:
	var btn := _find_node_of_type(instance, "Button") as Button
	if btn != null:
		btn.pressed.connect(
			func() -> void:
				if token == _round_token:
					hit_target(instance),
			CONNECT_ONE_SHOT
		)


func _play_animation_player(player: AnimationPlayer, instance: Node, token: int) -> bool:
	if player == null:
		return false

	var anim_to_play: StringName = &""
	if anim_name != &"" and player.has_animation(anim_name):
		anim_to_play = anim_name
	elif player.current_animation != "":
		anim_to_play = StringName(player.current_animation)
	else:
		var anim_list := player.get_animation_list()
		if not anim_list.is_empty():
			anim_to_play = StringName(anim_list[0])

	if anim_to_play == &"":
		return false

	player.animation_finished.connect(
		func(_finished_anim: StringName) -> void:
			_on_target_expired(instance, token),
		CONNECT_ONE_SHOT
	)
	player.play(anim_to_play)
	return true


func _spawn_current_step() -> void:
	if not _game_running or _markers.is_empty() or object_to_spawn == null:
		return

	var marker := _markers[_order[_step_index]]
	var instance := object_to_spawn.instantiate()
	marker.add_child(instance)
	_apply_hud_buffer(instance, marker)
	_apply_target_z_index(instance)
	_active_instance = instance
	_round_token += 1
	var token := _round_token

	_hook_target_button(instance, token)

	var hooked_anim := false

	var player := _find_node_of_type(instance, "AnimationPlayer") as AnimationPlayer
	if player != null:
		hooked_anim = _play_animation_player(player, instance, token)

	if not hooked_anim:
		var sprite := _find_node_of_type(instance, "AnimatedSprite2D") as AnimatedSprite2D
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim_name):
			sprite.animation_finished.connect(
				func() -> void:
					_on_target_expired(instance, token),
				CONNECT_ONE_SHOT
			)
			sprite.play(anim_name)
			hooked_anim = true

	if fallback_lifetime > 0.0:
		var timer := get_tree().create_timer(fallback_lifetime)
		timer.timeout.connect(
			func() -> void:
				_on_target_expired(instance, token),
			CONNECT_ONE_SHOT
		)


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.find_children("*", type_name, true, false):
		return child
	return null
