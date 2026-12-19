extends Node2D

@export var spawn_scene: PackedScene
@export var fade_in_on_ready: bool = true
@export var transition_fade_duration: float = 0.35

@export var hud_layer: CanvasLayer
@export var status_label_2: Label

@onready var tile_map: TileMapLayer = $game_map/buldings
@onready var letters_container: Node2D = $LettersContainer
@onready var input_box: LineEdit = $CanvasLayer/LineEdit

# 1. Top-left tile coordinate of your very first house
const START_CELL := Vector2i(23, 11)

# 2. How many tiles apart each house is (House Width + Gap, House Height + Gap)
const HOUSE_STEP := Vector2i(5, 4)

# 3. Pattern indices from your TileSet's Patterns tab
const GREEN_PATTERN := 0
const YELLOW_PATTERN := 2
const RED_PATTERN := 1

const PIXEL_FONT := preload("res://Art/m5x7 (1).ttf")

const WORD_POOL: Array[String] = [
	"HOUSE", "PLANT", "STONE", "RIVER", "FLAME", "LIGHT", "CLOUD", "BRICK", "STORM", "FIELD",
	"BEACH", "TRAIL", "QUEST", "SWORD", "SHIELD", "TOWER", "CROWN", "GHOST", "MAGIC", "SPARK",
	"BREAD", "WATER", "EARTH", "HEART", "DREAM", "NIGHT", "SOLAR",
	"TIGER", "EAGLE", "SHARK", "HORSE", "SNAKE", "WOLF", "FROST",
	"BLADE", "ARROW", "EMBER", "ASHEN", "VAULT", "CRYPT", "MANOR", "CABIN", "DOCKS", "HARBOR",
	"ISLAND", "CANYON", "PEAKS", "DUNES", "FOREST", "GROVE", "MEADOW",
	"BRIDGE", "TUNNEL", "GATE", "ALTAR", "RELIC", "TOTEM", "RUNES", "SCROLL"
]

var secret_word := ""
var current_row := 0
var game_over := false
var _transitioning: bool = false
var _space_prev_pressed: bool = false
var _q_prev_pressed: bool = false
const MAX_ROWS := 5


func _ready() -> void:
	randomize()
	_bind_hud()
	_apply_high_label_2_color()

	input_box.max_length = 5
	input_box.text_submitted.connect(_on_guess_submitted)

	start_new_round()

	if fade_in_on_ready:
		var transition := _get_transition()
		if transition != null and transition.has_method("play_fade_out"):
			await transition.play_fade_out(transition_fade_duration)


func _bind_hud() -> void:
	if hud_layer == null:
		hud_layer = get_node_or_null("HudLayer") as CanvasLayer
	if status_label_2 == null:
		status_label_2 = get_node_or_null("CanvasLayer/HighLabel2") as Label
	if status_label_2 == null:
		status_label_2 = get_node_or_null("CanvasLayer/StatusLabel2") as Label


func _get_high_label_2() -> Label:
	if status_label_2 != null:
		return status_label_2
	var by_name := get_node_or_null("CanvasLayer/HighLabel2") as Label
	if by_name != null:
		return by_name
	if hud_layer != null:
		return hud_layer.get_node_or_null("HighLabel2") as Label
	return null


func _apply_high_label_2_color() -> void:
	var label := _get_high_label_2()
	if label != null:
		label.add_theme_color_override("font_color", Color.BLACK)


func _set_hud_visible(is_visible: bool) -> void:
	if hud_layer != null:
		hud_layer.visible = is_visible


func _clear_board() -> void:
	for child in letters_container.get_children():
		child.queue_free()

	for row in range(MAX_ROWS):
		for col in range(5):
			var top_left_cell := Vector2i(
				START_CELL.x + (col * HOUSE_STEP.x),
				START_CELL.y + (row * HOUSE_STEP.y)
			)
			for dy in range(HOUSE_STEP.y):
				for dx in range(HOUSE_STEP.x):
					tile_map.erase_cell(top_left_cell + Vector2i(dx, dy))


func start_new_round() -> void:
	if _transitioning:
		return

	game_over = false
	current_row = 0
	pick_new_secret_word()
	_clear_board()

	var label := _get_high_label_2()
	if label != null:
		label.text = ""
		label.hide()

	_set_hud_visible(true)
	input_box.clear()
	input_box.editable = true
	input_box.grab_focus()


func _get_transition() -> Node:
	return get_node_or_null("/root/SceneTransition")


func quit_to_spawn() -> void:
	if _transitioning:
		return
	_transitioning = true
	input_box.editable = false
	_set_hud_visible(false)

	if spawn_scene == null:
		_transitioning = false
		input_box.editable = not game_over
		_set_hud_visible(true)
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


func pick_new_secret_word() -> void:
	var valid_words: Array[String] = []
	for word in WORD_POOL:
		var cleaned := word.strip_edges().to_upper()
		if cleaned.length() == 5:
			valid_words.append(cleaned)

	if valid_words.is_empty():
		secret_word = "HOUSE"
	else:
		secret_word = valid_words.pick_random()


func _on_guess_submitted(raw_text: String) -> void:
	if _transitioning or game_over:
		return

	var guess := raw_text.strip_edges().to_upper()
	if guess.length() != 5 or current_row >= MAX_ROWS:
		return

	input_box.clear()
	var all_green := check_and_display_guess(guess)
	current_row += 1

	if all_green:
		_finish_round(true)
	elif current_row >= MAX_ROWS:
		_finish_round(false)


func _finish_round(won: bool) -> void:
	game_over = true
	input_box.editable = false
	input_box.release_focus()

	var label := _get_high_label_2()
	if label != null:
		_apply_high_label_2_color()
		if won:
			label.text = "YOU SOLVED IT! (%d/%d)\nSPACE: RESTART | Q: QUIT" % [current_row, MAX_ROWS]
		else:
			label.text = "OUT OF GUESSES! WORD: %s\nSPACE: RESTART | Q: QUIT" % secret_word
		label.show()

	_set_hud_visible(true)


func _is_key_just_pressed(keycode: Key, prev_state: bool) -> Array:
	var pressed := Input.is_key_pressed(keycode)
	var just_pressed := pressed and not prev_state
	return [just_pressed, pressed]


func _process(_delta: float) -> void:
	var space_check := _is_key_just_pressed(KEY_SPACE, _space_prev_pressed)
	var space_pressed: bool = space_check[0]
	_space_prev_pressed = space_check[1]

	var q_check := _is_key_just_pressed(KEY_Q, _q_prev_pressed)
	var q_pressed: bool = q_check[0]
	_q_prev_pressed = q_check[1]

	if _transitioning:
		return

	if q_pressed:
		quit_to_spawn()
		return

	if game_over and space_pressed:
		start_new_round()


func check_and_display_guess(guess: String) -> bool:
	var results := [RED_PATTERN, RED_PATTERN, RED_PATTERN, RED_PATTERN, RED_PATTERN]
	var secret_used := [false, false, false, false, false]
	var guess_used := [false, false, false, false, false]

	# Pass 1: Exact GREEN matches
	for i in range(5):
		if guess[i] == secret_word[i]:
			results[i] = GREEN_PATTERN
			secret_used[i] = true
			guess_used[i] = true

	# Pass 2: YELLOW matches
	for i in range(5):
		if guess_used[i]:
			continue
		for j in range(5):
			if not secret_used[j] and guess[i] == secret_word[j]:
				results[i] = YELLOW_PATTERN
				secret_used[j] = true
				break

	# Stamp the multi-tile house patterns & spawn letters
	for col in range(5):
		var top_left_cell := Vector2i(
			START_CELL.x + (col * HOUSE_STEP.x),
			START_CELL.y + (current_row * HOUSE_STEP.y)
		)

		var pattern: TileMapPattern = tile_map.tile_set.get_pattern(results[col])
		tile_map.set_pattern(top_left_cell, pattern)

		spawn_letter_on_house(top_left_cell, guess[col])

	for r in results:
		if r != GREEN_PATTERN:
			return false
	return true


func spawn_letter_on_house(top_left_cell: Vector2i, letter: String) -> void:
	var label := Label.new()
	label.text = letter
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)

	var top_left_pos := tile_map.to_global(tile_map.map_to_local(top_left_cell))

	label.position = (top_left_pos + Vector2(16, 16)).round()
	label.size = Vector2(40, 40)

	letters_container.add_child(label)
