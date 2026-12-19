extends Node

@export var spawn_scene: PackedScene
@export var fade_in_on_ready: bool = true
@export var transition_fade_duration: float = 0.35

@export var menu_layer: CanvasLayer
@export var prompt_label: Label
@export var prompt_layer: CanvasLayer
@export var ground_width: float = 0.0

@export var start_speed: float = 6.5
@export var max_speed: float = 16.0
@export var speed_modifier: float = 1800.0

const SAVE_PATH: String = "user://highscore.cfg"

var stump_scene = preload("res://Scenes/stump.tscn")
var rock_scene = preload("res://rock.tscn")
var barrel_scene = preload("res://barrel.tscn")
var bird_scene = preload("res://area_2d.tscn")

var ground_obstacle_types := [stump_scene, rock_scene, barrel_scene]
var obstacles: Array = []
var bird_heights := [200, 390]
var last_obs = null
var next_gap: float = 900.0

var consecutive_birds: int = 0
var consecutive_ground_obs: int = 0
const MAX_CONSECUTIVE_BIRDS: int = 1
const MAX_CONSECUTIVE_GROUND: int = 2

const DINO_START_POS := Vector2i(150, 485)
const CAM_START_POS := Vector2i(576, 324)
const GROUND_OBS_Y: int = 520

const BASE_MIN_GAP: float = 650.0
const SPEED_GAP_FACTOR: float = 210.0
const EXTRA_RANDOM_GAP_MAX: float = 550.0

const SCORE_MODIFIER: int = 10

var speed: float = 6.5
var score: float = 0.0
var highscore: int = 0

var screen_size: Vector2i
var game_running: bool = false
var game_over_state: bool = false
var _transitioning: bool = false
var _ground_start_y: float = 0.0


func _ready() -> void:
	screen_size = get_window().size
	_ground_start_y = $Ground.position.y
	if ground_width <= 0.0:
		ground_width = float(screen_size.x)
	speed = start_speed
	randomize()
	_load_highscore()
	new_game(false)

	if fade_in_on_ready:
		var transition := _get_transition()
		if transition != null and transition.has_method("play_fade_out"):
			await transition.play_fade_out(transition_fade_duration)


func _get_transition() -> Node:
	return get_node_or_null("/root/SceneTransition")


func _get_prompt_label() -> Label:
	if prompt_label != null:
		return prompt_label
	return $hud.get_node_or_null("HighLabel2") as Label


func _set_canvas_layer_visible(layer: CanvasLayer, is_visible: bool) -> void:
	if layer == null:
		return
	layer.visible = is_visible
	for child in layer.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = is_visible


func _sync_hud_states() -> void:
	_set_canvas_layer_visible(menu_layer, false)
	_set_canvas_layer_visible(prompt_layer, true)

	var prompt := _get_prompt_label()
	if prompt == null:
		return

	if game_running:
		prompt.hide()
	elif game_over_state:
		prompt.text = "GAME OVER\nSPACE: RESTART | ESC: QUIT"
		prompt.show()
	else:
		prompt.text = "PRESS SPACE TO START"
		prompt.show()


func new_game(auto_start: bool = false) -> void:
	score = 0.0
	speed = start_speed
	game_over_state = false
	last_obs = null
	consecutive_birds = 0
	consecutive_ground_obs = 0
	next_gap = _roll_next_gap(speed)

	for obs in obstacles:
		if is_instance_valid(obs):
			obs.queue_free()
	obstacles.clear()

	show_score()
	$Character.position = DINO_START_POS
	$Character.velocity = Vector2.ZERO
	$Camera2D.position = CAM_START_POS
	$Ground.position = Vector2(0.0, _ground_start_y)

	game_running = auto_start
	_sync_hud_states()


func _recycle_ground() -> void:
	var step := ground_width if ground_width > 0.0 else float(screen_size.x)
	if step <= 0.0:
		return

	var cam_left: float = $Camera2D.position.x - (screen_size.x * 0.5)
	var safety := 0
	while $Ground.position.x + step < cam_left and safety < 16:
		$Ground.position.x += step
		safety += 1
	$Ground.position.y = _ground_start_y


func _process(delta: float) -> void:
	if _transitioning:
		return

	if Input.is_action_just_pressed("ui_cancel"):
		quit_to_spawn()
		return

	if game_running:
		speed = min(start_speed + (score / speed_modifier), max_speed)

		generate_obs()
		cleanup_obs()

		var frame_step := speed * (delta * 60.0)
		$Character.position.x += frame_step
		$Camera2D.position.x += frame_step

		score += frame_step
		_update_highscore()
		show_score()

		_recycle_ground()
	else:
		if game_over_state:
			if Input.is_action_just_pressed("ui_accept"):
				new_game(true)
			elif Input.is_key_pressed(KEY_Q):
				quit_to_spawn()
		else:
			if Input.is_action_just_pressed("ui_accept"):
				game_running = true
				_sync_hud_states()


func quit_to_spawn() -> void:
	if _transitioning:
		return
	_transitioning = true
	game_running = false
	$Character.velocity = Vector2.ZERO

	_set_canvas_layer_visible(menu_layer, false)
	_set_canvas_layer_visible(prompt_layer, false)
	var prompt := _get_prompt_label()
	if prompt != null:
		prompt.hide()
	if has_node("hud") and $hud is CanvasItem:
		($hud as CanvasItem).hide()

	for obs in obstacles:
		if is_instance_valid(obs):
			obs.queue_free()
	obstacles.clear()
	last_obs = null

	_save_highscore()

	if spawn_scene == null:
		_transitioning = false
		push_warning("Assign Spawn Scene in the Inspector on the main node.")
		return

	var transition := _get_transition()
	if transition != null:
		if transition.has_method("play_fade_in"):
			await transition.play_fade_in(transition_fade_duration)
		if transition.has_method("goto_scene"):
			await transition.goto_scene(spawn_scene)
			return

	get_tree().paused = false
	get_tree().change_scene_to_packed(spawn_scene)


func _roll_next_gap(current_speed: float) -> float:
	var min_gap: float = BASE_MIN_GAP + (current_speed * SPEED_GAP_FACTOR)
	return min_gap + randf_range(0.0, EXTRA_RANDOM_GAP_MAX)


func _should_spawn_bird() -> bool:
	if consecutive_birds >= MAX_CONSECUTIVE_BIRDS:
		return false
	if consecutive_ground_obs >= MAX_CONSECUTIVE_GROUND:
		return true
	return randf() < 0.25


func generate_obs() -> void:
	var spawn_x: float = $Camera2D.position.x + screen_size.x * 0.75

	if last_obs == null or (spawn_x - last_obs.position.x) >= next_gap:
		var obs
		if _should_spawn_bird():
			obs = bird_scene.instantiate()
			var chosen_height: int = bird_heights[randi() % bird_heights.size()]
			obs.position = Vector2(spawn_x, chosen_height)
			consecutive_birds += 1
			consecutive_ground_obs = 0
			_connect_obstacle_hit(obs, true)
		else:
			var obs_type = ground_obstacle_types[randi() % ground_obstacle_types.size()]
			obs = obs_type.instantiate()
			obs.position = Vector2(spawn_x, GROUND_OBS_Y)
			consecutive_ground_obs += 1
			consecutive_birds = 0
			_connect_obstacle_hit(obs, false)

		last_obs = obs
		add_child(obs)
		obstacles.append(obs)
		next_gap = _roll_next_gap(speed)


func _connect_obstacle_hit(obs: Node, is_bird: bool) -> void:
	var handler := _on_bird_body_entered if is_bird else _on_ground_obstacle_body_entered
	var areas: Array[Node] = []

	if obs is Area2D:
		areas.append(obs)
	areas.append_array(obs.find_children("*", "Area2D", true))

	for area in areas:
		var area_2d := area as Area2D
		if area_2d != null and not area_2d.body_entered.is_connected(handler):
			area_2d.body_entered.connect(handler)


func _on_bird_body_entered(body: Node) -> void:
	if body == $Character or body.name == "Character":
		var run_col := $Character.get_node_or_null("RunCol") as CollisionShape2D
		if run_col != null and not run_col.disabled:
			trigger_game_over()


func _on_ground_obstacle_body_entered(body: Node) -> void:
	if body == $Character or body.name == "Character":
		trigger_game_over()


func trigger_game_over() -> void:
	if not game_running:
		return
	game_running = false
	game_over_state = true
	$Character.velocity = Vector2.ZERO
	_update_highscore()
	_save_highscore()
	show_score()
	_sync_hud_states()


func _get_current_score() -> int:
	return int(score / SCORE_MODIFIER)


func _update_highscore() -> void:
	var current := _get_current_score()
	if current > highscore:
		highscore = current


func _load_highscore() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		highscore = int(cfg.get_value("stats", "highscore", 0))


func _save_highscore() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "highscore", highscore)
	cfg.save(SAVE_PATH)


func cleanup_obs() -> void:
	var despawn_x: float = $Camera2D.position.x - screen_size.x
	for i in range(obstacles.size() - 1, -1, -1):
		var obs = obstacles[i]
		if not is_instance_valid(obs):
			obstacles.remove_at(i)
		elif obs.position.x < despawn_x:
			obs.queue_free()
			obstacles.remove_at(i)


func show_score() -> void:
	$hud.get_node("ScoreLabel").text = "SCORE: " + str(_get_current_score())
	var high_label := $hud.get_node_or_null("HighLabel") as Label
	if high_label != null:
		high_label.text = "HIGH SCORE: " + str(highscore)
