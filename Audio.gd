extends LineEdit

const MIN_VOLUME: int = 0
const MAX_VOLUME: int = 100


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text = _format_volume(AudioSettings.volume_percent)

	text_submitted.connect(_on_text_submitted)
	focus_exited.connect(_on_focus_exited)


func _on_text_submitted(new_text: String) -> void:
	_apply_input(new_text)
	release_focus()


func _on_focus_exited() -> void:
	_apply_input(text)


func _apply_input(raw_text: String) -> void:
	var cleaned := raw_text.strip_edges().rstrip("%")
	if not cleaned.is_valid_int():
		text = _format_volume(AudioSettings.volume_percent)
		return

	var value := clampi(cleaned.to_int(), MIN_VOLUME, MAX_VOLUME)
	if AudioSettings.has_method("set_volume_percent"):
		AudioSettings.set_volume_percent(float(value))
	else:
		AudioSettings.volume_percent = float(value)

	text = str(value)


func _format_volume(raw_value: float) -> String:
	var clamped := clampi(roundi(raw_value), MIN_VOLUME, MAX_VOLUME)
	return str(clamped)
