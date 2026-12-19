extends Node2D

@export var menu_music: AudioStream
@onready var click_sfx: AudioStreamPlayer = get_node_or_null("ClickSFX") as AudioStreamPlayer


func _ready() -> void:
	var music := get_node_or_null("/root/MusicManager")
	if menu_music != null and music != null and music.has_method("play_track"):
		music.play_track(menu_music)


func _on_play_button_pressed() -> void:
	if click_sfx != null:
		click_sfx.play()
	# SceneTransition.goto_scene(...) keeps MusicManager playing across the swap
