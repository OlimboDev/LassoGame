extends GroundState

func enter() -> void:
	LoadSFX.grass_walk_stop()
	if sprite:
		sprite.play("idle")
		sprite.speed_scale = 1.0

func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if changed(): return
	if Input.get_axis("moveLeft", "moveRight") != 0:
		state_machine.change_state(state_machine.walk_state)
