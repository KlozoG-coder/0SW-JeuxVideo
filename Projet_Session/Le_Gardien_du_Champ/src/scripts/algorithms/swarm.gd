class_name Swarm
extends RefCounted

static func steer(self_pos: Vector2, neighbors: Array, separation_radius: float, cohesion_radius: float, cohesion_weight: float = 0.35) -> Vector2:
    var push: Vector2 = Vector2.ZERO
    var center: Vector2 = Vector2.ZERO
    var group_count: int = 0
    for n in neighbors:
        var offset: Vector2 = self_pos - (n as Vector2)
        var dist: float = offset.length()
        if dist < 0.001:
            push += Vector2(1.0, 0.0)
        elif dist < separation_radius:
            push += offset / dist * (1.0 - dist / separation_radius)
        if dist < cohesion_radius:
            center += n as Vector2
            group_count += 1
    var pull: Vector2 = Vector2.ZERO
    if group_count > 0:
        center /= float(group_count)
        pull = (center - self_pos).normalized() * cohesion_weight
    var result: Vector2 = push + pull
    return result.limit_length(1.0)
