class_name Effects
extends RefCounted

# Petites explosions de particules en pixels (flash de bouche, impacts, poussière).
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 10, speed: float = 120.0, life: float = 0.35, direction: Vector2 = Vector2.UP, spread: float = 180.0) -> void:
    if parent == null or not parent.is_inside_tree():
        return
    var p := CPUParticles2D.new()
    p.one_shot = true
    p.amount = amount
    p.lifetime = life
    p.explosiveness = 1.0
    p.direction = direction
    p.spread = spread
    p.initial_velocity_min = speed * 0.4
    p.initial_velocity_max = speed
    p.gravity = Vector2(0, 380)
    p.scale_amount_min = 1.5
    p.scale_amount_max = 3.2
    p.color = color
    p.z_index = 10
    parent.add_child(p)
    p.global_position = pos
    p.emitting = true
    parent.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)
