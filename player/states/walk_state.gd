extends GroundState

func enter() -> void:
	player.SPEED = player.WALK_SPEED
	if sprite:
		sprite.play("walk")
		sprite.speed_scale = 3.0
	LoadSFX.grass_walk_start()

func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if changed(): return
	idle_check(delta)
	
	if direction != 0 and Input.is_action_pressed("sprint"):
		pass
		#state_machine.change_state(state_machine.sprint_state)
