extends Area2D

@export var dialogue_resource: DialogueResource
@export var dialogue_title: String = "start"
@export var interact_action: String = "ui_accept"
@export var prompt_sprite: CanvasItem # Assign your Sprite2D or TextureRect here
@export var auto_find_in_group: bool = false

var _player_in_range: bool = false
var _dialogue_open: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if prompt_sprite == null and auto_find_in_group:
		prompt_sprite = get_tree().get_first_node_in_group("interact_prompt") as CanvasItem

	var dm := _get_dialogue_manager()
	if dm != null and dm.has_signal("dialogue_ended"):
		dm.dialogue_ended.connect(_on_dialogue_ended)

	_update_prompt_visibility()


func _get_dialogue_manager() -> Node:
	if Engine.has_singleton("DialogueManager"):
		return DialogueManager
	return get_tree().root.get_node_or_null("DialogueManager")


func _update_prompt_visibility() -> void:
	if prompt_sprite != null:
		prompt_sprite.visible = _player_in_range and not _dialogue_open


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		_update_prompt_visibility()


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		_update_prompt_visibility()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _dialogue_open:
		return
	if event.is_echo():
		return

	var pressed_interact := event.is_action_pressed(interact_action)
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			pressed_interact = true

	if pressed_interact:
		get_viewport().set_input_as_handled()
		_start_dialogue()


func _start_dialogue() -> void:
	if dialogue_resource == null:
		return
	var dm := _get_dialogue_manager()
	if dm == null:
		return

	_dialogue_open = true
	_update_prompt_visibility()
	dm.show_dialogue_balloon(dialogue_resource, dialogue_title)


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	_dialogue_open = false
	_update_prompt_visibility()
