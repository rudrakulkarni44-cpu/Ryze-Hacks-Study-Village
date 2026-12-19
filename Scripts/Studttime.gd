extends Node2D

@export var study_input: LineEdit
@export var break_input: LineEdit
@export var start_button: Button
@export var study_scene: PackedScene
@export var menu_music: AudioStream
@export var start_fade_duration: float = 0.6

@onready var click_sfx: AudioStreamPlayer = get_node_or_null("ClickSFX") as AudioStreamPlayer


func _ready() -> void:
	var music := get_node_or_null("/root/MusicManager")
	if menu_music != null and music != null and music.has_method("play_track"):
		music.play_track(menu_music)

	if study_input != null:
		study_input.text = str(BreakState.study_minutes)
	if break_input != null:
		break_input.text = str(BreakState.break_minutes)
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	if click_sfx != null:
		click_sfx.play()

	if study_input != null and study_input.text.strip_edges().is_valid_float():
		var parsed_study := study_input.text.strip_edges().to_float()
		if parsed_study > 0.0:
			BreakState.study_minutes = parsed_study

	if break_input != null and break_input.text.strip_edges().is_valid_float():
		var parsed_break := break_input.text.strip_edges().to_float()
		if parsed_break > 0.0:
			BreakState.break_minutes = parsed_break

	var music := get_node_or_null("/root/MusicManager")
	if music != null:
		var player := music.get("_player") as AudioStreamPlayer
		if player != null and player.playing:
			var target_db := player.volume_db - 13.0
			var tween := music.create_tween()
			tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tween.tween_property(player, "volume_db", target_db, start_fade_duration * 0.4)
			tween.tween_property(player, "volume_db", -48.0, start_fade_duration * 0.6)
			tween.tween_callback(func() -> void:
				player.stop()
				player.volume_db = 0.0
			)
		elif music.has_method("stop_music"):
			music.stop_music(true)

	if study_scene != null:
		var transition := get_node_or_null("/root/SceneTransition")
		if transition != null and transition.has_method("goto_scene"):
			await transition.goto_scene(study_scene)
		else:
			get_tree().change_scene_to_packed(study_scene)
