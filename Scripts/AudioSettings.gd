extends Node

var _volume_percent: float = 100.0

var volume_percent: float:
	get:
		return _volume_percent
	set(value):
		_volume_percent = clampf(value, 0.0, 100.0)
		_apply_volume()

@export var bus_name: StringName = &"Master"

func _ready() -> void:
	_apply_volume()

func _apply_volume() -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return

	var linear := _volume_percent / 100.0
	if linear <= 0.0001:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear))
