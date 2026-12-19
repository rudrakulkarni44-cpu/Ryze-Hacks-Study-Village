extends CanvasLayer

@export var leaf_texture: Texture2D
@export var leaf_count: int = 24
@export var wind_speed: float = 140.0
@export var fall_speed: float = 55.0
@export var gust_strength: float = 45.0
@export var spin_speed: float = 2.2
@export var min_scale: float = 0.75
@export var max_scale: float = 1.4

var _leaves: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	# Scoped to this scene instance; set higher than StudyLock if needed
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_spawn_leaves()

func _spawn_leaves() -> void:
	_clear_leaves()
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)

	for i in range(leaf_count):
		var sprite := Sprite2D.new()
		if leaf_texture != null:
			sprite.texture = leaf_texture
		else:
			# Fallback placeholder square if no texture is assigned yet
			var img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.82, 0.45, 0.16, 0.9))
			sprite.texture = ImageTexture.create_from_image(img)

		var s := randf_range(min_scale, max_scale)
		sprite.scale = Vector2(s, s)
		sprite.position = Vector2(
			randf_range(-100.0, vp_size.x + 100.0),
			randf_range(-100.0, vp_size.y + 100.0)
		)
		sprite.rotation = randf_range(0.0, TAU)
		add_child(sprite)

		_leaves.append({
			"node": sprite,
			"phase": randf_range(0.0, TAU),
			"speed_mult": randf_range(0.75, 1.35),
			"spin_dir": -1.0 if randf() < 0.5 else 1.0
		})

func _process(delta: float) -> void:
	if not is_inside_tree():
		return

	_time += delta
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var margin := 80.0

	for leaf in _leaves:
		var node: Sprite2D = leaf["node"]
		if not is_instance_valid(node):
			continue

		var phase: float = leaf["phase"]
		var mult: float = leaf["speed_mult"]
		var spin_dir: float = leaf["spin_dir"]

		var gust := sin(_time * 2.1 + phase) * gust_strength
		var vx := (wind_speed + gust) * mult
		var vy := (fall_speed + cos(_time * 3.0 + phase) * 14.0) * mult

		node.position.x += vx * delta
		node.position.y += vy * delta
		node.rotation += spin_speed * spin_dir * delta

		# Wrap around screen edges so the effect loops continuously
		if node.position.x > vp_size.x + margin:
			node.position.x = -margin
			node.position.y = randf_range(-margin, vp_size.y)
		elif node.position.x < -margin:
			node.position.x = vp_size.x + margin
			node.position.y = randf_range(-margin, vp_size.y)

		if node.position.y > vp_size.y + margin:
			node.position.y = -margin
			node.position.x = randf_range(-margin, vp_size.x + margin * 0.5)

func _clear_leaves() -> void:
	for leaf in _leaves:
		var node: Sprite2D = leaf["node"]
		if is_instance_valid(node):
			node.queue_free()
	_leaves.clear()

func _exit_tree() -> void:
	_clear_leaves()
