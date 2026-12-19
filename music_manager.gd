extends Node

@export var fade_duration: float = 0.4
@export var target_volume_db: float = -10.0

var _player: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_player.volume_db = target_volume_db
	add_child(_player)


func play_track(stream: AudioStream, restart_if_same: bool = false, crossfade: bool = true) -> void:
	if stream == null:
		return

	# Same track already playing: do nothing so button clicks / scene changes don't restart it
	if _player.stream == stream and _player.playing and not restart_if_same:
		return

	if _tween != null and _tween.is_valid():
		_tween.kill()

	if not crossfade or not _player.playing:
		_player.stream = stream
		_player.volume_db = target_volume_db
		_player.play()
		return

	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_player, "volume_db", -40.0, fade_duration * 0.5)
	_tween.tween_callback(func() -> void:
		_player.stream = stream
		_player.play()
	)
	_tween.tween_property(_player, "volume_db", target_volume_db, fade_duration * 0.5)


func stop_music(fade: bool = true) -> void:
	if not _player.playing:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not fade:
		_player.stop()
		return
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_player, "volume_db", -40.0, fade_duration)
	_tween.tween_callback(_player.stop)
