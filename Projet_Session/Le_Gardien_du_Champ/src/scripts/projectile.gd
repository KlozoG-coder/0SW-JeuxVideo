extends Area2D

# Graine tirée comme une vraie balle : trajectoire en ligne droite dans la
# direction visée (360°), traînée lumineuse, impact avec particules.
const SPEED: float = 640.0
const TRAIL_POINTS: int = 8

var direction: Vector2 = Vector2.RIGHT
var life_time: float = 1.2
var consumed: bool = false
var trail: Line2D

func _ready() -> void:
    area_entered.connect(_on_area_entered)
    body_entered.connect(_on_body_entered)
    direction = direction.normalized()
    rotation = direction.angle()
    trail = Line2D.new()
    trail.top_level = true
    trail.width = 4.0
    trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
    var gradient := Gradient.new()
    gradient.set_color(0, Color(1.0, 0.95, 0.45, 0.0))
    gradient.set_color(1, Color(1.0, 0.95, 0.45, 0.85))
    trail.gradient = gradient
    add_child(trail)
    trail.global_position = Vector2.ZERO
    trail.add_point(global_position)

func _physics_process(delta: float) -> void:
    global_position += direction * SPEED * delta
    trail.add_point(global_position)
    if trail.get_point_count() > TRAIL_POINTS:
        trail.remove_point(0)
    life_time -= delta
    if life_time <= 0.0:
        queue_free()

func _on_area_entered(area: Area2D) -> void:
    if consumed:
        return
    if area.is_in_group("insects"):
        consumed = true
        Effects.burst(get_tree().current_scene, global_position, Color(0.55, 0.9, 0.3), 12, 140.0, 0.35, -direction, 140.0)
        Effects.burst(get_tree().current_scene, global_position, Color(1.0, 0.95, 0.5), 5, 90.0, 0.2, -direction, 90.0)
        if area.has_method("take_damage"):
            area.take_damage(1)
        else:
            area.queue_free()
        queue_free()

func _on_body_entered(body: Node2D) -> void:
    if consumed:
        return
    if body is StaticBody2D:
        consumed = true
        Effects.burst(get_tree().current_scene, global_position, Color(0.72, 0.5, 0.32), 8, 100.0, 0.3, -direction, 100.0)
        queue_free()
