extends Area2D

signal defeated(points: int)

@export var patrol_distance: float = 90.0
@export var patrol_speed: float = 52.0
@export var chase_speed: float = 100.0
@export var detection_distance: float = 165.0
@export var max_health: int = 2
@export var speed_multiplier: float = 1.0
@export var points: int = 100
@export var hover_amplitude: float = 4.0
@export var show_health_bar: bool = false
@export var anim_fps: float = 8.0   # vitesse de l'animation (feuille de sprites)
# --- Ennemis volants (frelon) ---
@export var flying: bool = false            # vole à une altitude de croisière au lieu de marcher
@export var cruise_altitude: float = 150.0   # hauteur (y) de croisière
@export var can_dive: bool = false          # peut plonger en courbe de Bézier (algorithme 4)
@export var dive_cooldown: float = 4.5      # délai moyen entre deux plongeons
@export var swarm_strength: float = 0.0     # force de l'essaim (algorithme 3)

const CROP_TARGET_X: float = 1960.0         # centre du champ à défendre (CropZone)
const CROP_TARGET_Y: float = 150.0
const WINDUP_TIME: float = 0.3              # alerte avant le plongeon
const DIVE_TIME: float = 0.6
const CLIMB_TIME: float = 0.7

var health: int = 2
var start_position: Vector2
var patrol_direction: float = 1.0
var elapsed: float = 0.0
var anim_time: float = 0.0
var hit_flash: float = 0.0
var flash_material: ShaderMaterial
var target: CharacterBody2D
var brain: EnemyDecision = EnemyDecision.new()
# État du plongeon : "" (aucun), "windup", "dive", "climb"
var dive_state: String = ""
var diving: bool = false                    # lu par CropZone : vrai pendant la descente
var dive_t: float = 0.0
var dive_timer: float = 0.0
var dive_p0: Vector2
var dive_p1: Vector2
var dive_p2: Vector2
var dive_target_is_crop: bool = false
var swarm_push: Vector2 = Vector2.ZERO

func _ready() -> void:
    add_to_group("insects")
    health = max_health
    flash_material = ShaderMaterial.new()
    flash_material.shader = load("res://assets/hit_flash.gdshader")
    $Sprite2D.material = flash_material
    # Décalage aléatoire : les insectes d'une même vague ne battent pas des ailes en même temps
    anim_time = randf() * float($Sprite2D.hframes)
    start_position = global_position
    if flying:
        # Les frelons évoluent en altitude (et non au niveau du sol).
        start_position.y = cruise_altitude + randf_range(-10.0, 10.0)
        position.y = start_position.y
        add_to_group("swarm")
        dive_timer = randf_range(1.5, dive_cooldown)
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
    if dive_state != "":
        _update_dive(delta)
        return
    position.x += patrol_direction * speed * speed_multiplier * delta
    position.y = start_position.y + sin(elapsed * 3.0) * hover_amplitude
    if flying:
        _apply_swarm(delta)
        if can_dive:
            _try_start_dive(delta, target_x)
    if patrol_direction != 0.0:
        $Sprite2D.flip_h = patrol_direction < 0.0

# Algorithme 3 : l'essaim écarte les frelons les uns des autres.
func _apply_swarm(delta: float) -> void:
    if swarm_strength <= 0.0:
        return
    var neighbors: Array = []
    for other in get_tree().get_nodes_in_group("swarm"):
        if other != self and is_instance_valid(other) and other.dive_state == "":
            neighbors.append(other.global_position)
    swarm_push = swarm_push.lerp(Swarm.steer(global_position, neighbors, 46.0, 220.0), 0.15)
    position.x = clampf(position.x + swarm_push.x * swarm_strength * delta, 40.0, 2360.0)
    start_position.y = clampf(start_position.y + swarm_push.y * swarm_strength * 0.5 * delta, cruise_altitude - 12.0, cruise_altitude + 12.0)

# Choisit une cible (le fermier ou les cultures) et lance l'alerte de plongeon.
func _try_start_dive(delta: float, target_x: float) -> void:
    dive_timer -= delta
    if dive_timer > 0.0 or brain.mode == EnemyDecision.Mode.RETREAT:
        return
    var near_crops: bool = absf(global_position.x - CROP_TARGET_X) < 380.0
    var near_player: bool = is_instance_valid(target) and absf(target_x - global_position.x) < 220.0
    if not near_crops and not near_player:
        dive_timer = 0.5
        return
    dive_target_is_crop = near_crops and (not near_player or randf() < 0.5)
    dive_state = "windup"
    dive_t = 0.0
    diving = false
    flash(Color(1.0, 0.85, 0.15))
    AudioManager.play_sfx("dive")

func _update_dive(delta: float) -> void:
    match dive_state:
        "windup":
            # L'insecte vibre sur place : le joueur a le temps de réagir.
            dive_t += delta / WINDUP_TIME
            position.x += sin(elapsed * 60.0) * 0.6
            if dive_t >= 1.0:
                dive_p0 = position
                if dive_target_is_crop:
                    dive_p2 = Vector2(clampf(CROP_TARGET_X + randf_range(-140.0, 140.0), 40.0, 2360.0), CROP_TARGET_Y)
                else:
                    dive_p2 = target.global_position + Vector2(0.0, -8.0) if is_instance_valid(target) else dive_p0 + Vector2(0.0, 60.0)
                dive_p1 = DivePath.dive_control(dive_p0, dive_p2)
                dive_state = "dive"
                dive_t = 0.0
                diving = true
        "dive":
            dive_t = minf(dive_t + delta / DIVE_TIME, 1.0)
            global_position = DivePath.bezier(dive_p0, dive_p1, dive_p2, DivePath.ease_in(dive_t))
            $Sprite2D.flip_h = dive_p2.x < dive_p0.x
            if dive_t >= 1.0:
                # Après l'impact, le frelon continue dans le même sens et reprend de l'altitude.
                var heading: float = 1.0 if dive_p2.x >= dive_p0.x else -1.0
                dive_p0 = global_position
                dive_p2 = Vector2(clampf(dive_p0.x + heading * 110.0, 40.0, 2360.0), cruise_altitude)
                dive_p1 = DivePath.climb_control(dive_p0, dive_p2)
                dive_state = "climb"
                dive_t = 0.0
                diving = false
        "climb":
            dive_t = minf(dive_t + delta / CLIMB_TIME, 1.0)
            global_position = DivePath.bezier(dive_p0, dive_p1, dive_p2, DivePath.ease_out(dive_t))
            if dive_t >= 1.0:
                dive_state = ""
                start_position = Vector2(global_position.x, cruise_altitude + randf_range(-10.0, 10.0))
                dive_timer = randf_range(dive_cooldown * 0.7, dive_cooldown * 1.3)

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
