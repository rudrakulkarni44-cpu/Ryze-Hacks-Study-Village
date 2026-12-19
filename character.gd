extends CharacterBody2D

const GRAVITY: int = 4200
const JUMP_SPEED: int = -1450


func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta

	var wants_duck := Input.is_action_pressed("ui_down")

	if is_on_floor():
		if not get_parent().game_running:
			$AnimatedSprite2D.play("idle")
			_set_ducking(false)
		elif Input.is_action_just_pressed("ui_accept"):
			velocity.y = JUMP_SPEED
			_set_ducking(false)
			$AnimatedSprite2D.play("jump")
		elif wants_duck:
			$AnimatedSprite2D.play("duck")
			_set_ducking(true)
		else:
			$AnimatedSprite2D.play("run")
			_set_ducking(false)
	else:
		_set_ducking(false)
		$AnimatedSprite2D.play("jump")

	move_and_slide()


func _set_ducking(ducking: bool) -> void:
	$RunCol.set_deferred("disabled", ducking)
	$DuckCol.set_deferred("disabled", not ducking)
	
	
	
	
