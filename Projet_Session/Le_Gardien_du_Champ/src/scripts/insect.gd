extends Area2D

signal defeated(points: int)

@export var patrol_distance: float = 90.0
@export var patrol_speed: float = 42.0
@export var chase_speed: float = 72.0
@export var detection_distance: float = 165.0
@export var max_health: int = 2
@export var speed_multiplier: float = 1.0
@export var points: int = 100
@export var hover_amplitude: float = 4.0
@export var show_health_bar: bool = false
@export var anim_fps: float = 8.0   # vitesse de l'animation (feuille de sprites)

var health: int = 2
var start_position: Vector2
var patrol_direction: float = 1.0
var elapsed: float = 0.0
var anim_time: float = 0.0
var hit_flash: float = 0.0
var flash_material: ShaderMaterial
var target: CharacterBody2D
var brain: EnemyDecision = EnemyDecision.new()

func _ready() -> void:
    add_to_group("insects")
    health = max_health
    flash_material = ShaderMaterial.new()
    flash_material.shader = load("res://assets/hit_flash.gdshader")
    $Sprite2D.material = flash_material
    # Décalage aléatoire : les insectes d'une même vague ne battent pas des ailes en même temps
    anim_time = randf() * float($Sprite2D.hframes)
    start_position = global_position
    target = get_tree().get_first_node_in_group("player") as CharacterBody2D
    body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
    elapsed += delta
    anim_time += delta * anim_fps
    $Sprite2D.frame = int(anim_time) % $Sprite2D.hframes
    hit_flash = move_toward(hit_flash, 0.0, delta * 3.5)
    flash_material.set_shader_parameter("flash", hit_flash)
    if not is_instance_valid(target):
        target = get_tree().get_first_node_in_group("player") as CharacterBody2D
    var target_x: float = global_position.x + 10000.0
    var target_y: float = global_position.y + 10000.0
    if is_instance_valid(target):
        target_x = target.global_position.x
        target_y = target.global_position.y
    var choice: float = brain.decide(delta, global_position.x, start_position.x, target_x, target_y, global_position.y, detection_distance, patrol_distance, float(health) / float(maxi(max_health, 1)))
    if brain.mode == EnemyDecision.Mode.PATROL:
        if choice != 0.0:
            patrol_direction = choice
    else:
        patrol_direction = choice
    var speed: float = chase_speed if brain.mode != EnemyDecision.Mode.PATROL else patrol_speed
    position.x += patrol_direction * speed * speed_multiplier * delta
    position.y = start_position.y + sin(elapsed * 3.0) * hover_amplitude
    if patrol_direction != 0.0:
        $Sprite2D.flip_h = patrol_direction < 0.0

func take_damage(amount: int = 1) -> void:
    health -= amount
    flash(Color(1.0, 1.0, 1.0))
    queue_redraw()
    if health <= 0:
        defeated.emit(points)
        queue_free()

# Flash de shader : blanc quand une graine touche, rouge au contact du fermier.
func flash(color: Color) -> void:
    hit_flash = 1.0
    flash_material.set_shader_parameter("flash_color", color)

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player") and body.has_method("take_damage"):
        flash(Color(1.0, 0.25, 0.2))
        body.take_damage()

# Barre de vie au-dessus des gros insectes (niveau 2).
func _draw() -> void:
    if not show_health_bar or health >= max_health or health <= 0:
        return
    var width: float = 30.0
    var ratio: float = float(health) / float(maxi(max_health, 1))
    draw_rect(Rect2(-width / 2.0 - 1.0, -29.0, width + 2.0, 6.0), Color(0.08, 0.08, 0.1, 0.85))
    draw_rect(Rect2(-width / 2.0, -28.0, width * ratio, 4.0), Color(0.9, 0.2, 0.2) if ratio < 0.4 else Color(0.95, 0.75, 0.2))
