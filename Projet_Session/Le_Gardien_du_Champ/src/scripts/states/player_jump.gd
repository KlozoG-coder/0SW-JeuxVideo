extends BaseState

func enter() -> void:
    AudioManager.play_sfx("jump")
    player.velocity.y = Player.JUMP_FORCE
    player.play_animation("Jump")

func physics_update(delta: float) -> void:
    player.apply_gravity(delta)
    player.horizontal_motion(delta)
    player.move_and_slide()
    if player.velocity.y >= 0.0:
        change_state("PlayerFall")
