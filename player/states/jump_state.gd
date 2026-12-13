extends AirState

const JUMP_VELOCITY = -400.0

func enter() -> void:
	super.enter()
	LoadSFX.jump()
	player.velocity.y = JUMP_VELOCITY
	player.coyote_timer.stop()
	sprite.play("jump")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if changed(): return
	
	if player.velocity.y >= 0:
		state_machine.change_state(state_machine.fall_state)
