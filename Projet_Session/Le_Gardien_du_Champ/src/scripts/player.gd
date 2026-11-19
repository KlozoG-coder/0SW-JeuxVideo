class_name Player
extends CharacterBody2D

signal health_changed(remaining: int)
signal player_defeated()

var health: int = 3
var invulnerability: float = 0.0
var shoot_cooldown: float = 0.0
var shake: float = 0.0
var hit_flash: float = 0.0
var flash_material: ShaderMaterial
var aim_direction: Vector2 = Vector2.RIGHT
var mouse_aiming: bool = false

const SPEED: float = 220.0
const JUMP_FORCE: float = -520.0
const GRAVITY: float = 1050.0
const MAX_FALL_SPEED: float = 750.0
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/Projectile.tscn")
const FIRE_RATE: float = 0.2          # secondes entre deux tirs (tir maintenu = rafale)
const MUZZLE_OFFSET: Vector2 = Vector2(0.0, -14.0)
const SPREAD_DEGREES: float = 1.5

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
    add_to_group("player")
    flash_material = ShaderMaterial.new()
    flash_material.shader = load("res://assets/hit_flash.gdshader")
    flash_material.set_shader_parameter("flash_color", Color(1.0, 0.25, 0.2))
    sprite.material = flash_material
    _create_animations()

func _physics_process(delta: float) -> void:
    _update_aim()
    shoot_cooldown = maxf(0.0, shoot_cooldown - delta)
    if Input.is_action_pressed("attack") and shoot_cooldown <= 0.0 and not get_tree().paused:
        fire_projectile()
    shake = move_toward(shake, 0.0, 28.0 * delta)
    hit_flash = move_toward(hit_flash, 0.0, delta * 2.8)
    flash_material.set_shader_parameter("flash", hit_flash)
    camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
    queue_redraw()
    if invulnerability > 0.0:
        invulnerability = maxf(0.0, invulnerability - delta)
        sprite.modulate.a = 0.5 if int(Time.get_ticks_msec() / 100) % 2 == 0 else 1.0
    else:
        sprite.modulate.a = 1.0

func take_damage() -> void:
    if invulnerability > 0.0 or health <= 0:
        return
    health -= 1
    AudioManager.play_sfx("hit")
    invulnerability = 1.2
    shake = 4.0
    hit_flash = 1.0
    health_changed.emit(health)
    if health <= 0:
        player_defeated.emit()


func apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

func horizontal_motion(delta: float) -> void:
    var direction: float = Input.get_axis("left", "right")
    velocity.x = move_toward(velocity.x, direction * SPEED, 1200.0 * delta)
    if direction != 0.0:
        sprite.flip_h = direction < 0.0

# Visée : clic gauche = vers le curseur (360°, pour les ennemis volants) ;
# touche J = devant le fermier.
func _update_aim() -> void:
    var muzzle: Vector2 = global_position + MUZZLE_OFFSET
    mouse_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
    if mouse_aiming:
        var to_mouse: Vector2 = get_global_mouse_position() - muzzle
        if to_mouse.length() > 4.0:
            aim_direction = to_mouse.normalized()
            sprite.flip_h = aim_direction.x < 0.0
    else:
        aim_direction = Vector2(-1.0 if sprite.flip_h else 1.0, 0.0)

func fire_projectile() -> void:
    shoot_cooldown = FIRE_RATE
    var spread: float = deg_to_rad(randf_range(-SPREAD_DEGREES, SPREAD_DEGREES))
    var shot_direction: Vector2 = aim_direction.rotated(spread)
    var muzzle: Vector2 = global_position + MUZZLE_OFFSET + aim_direction * 24.0
    var projectile := PROJECTILE_SCENE.instantiate()
    projectile.direction = shot_direction
    projectile.global_position = muzzle
    get_tree().current_scene.add_child(projectile)
    projectile.global_position = muzzle
    # Flash de bouche + léger recul de caméra
    Effects.burst(get_tree().current_scene, muzzle, Color(1.0, 0.92, 0.45), 6, 110.0, 0.18, aim_direction, 40.0)
    shake = maxf(shake, 1.2)
    AudioManager.play_sfx("shoot")

# Viseur et ligne de tir en pointillés quand on vise à la souris.
func _draw() -> void:
    if not mouse_aiming:
        return
    var origin: Vector2 = MUZZLE_OFFSET
    var tip: Vector2 = to_local(get_global_mouse_position())
    var dir: Vector2 = (tip - origin).normalized()
    for k in range(1, 6):
        draw_circle(origin + dir * (20.0 + k * 9.0), 1.2, Color(1.0, 1.0, 1.0, 0.5 - k * 0.07))
    draw_arc(tip, 6.0, 0.0, TAU, 16, Color(1.0, 0.9, 0.3, 0.9), 1.5)
    draw_line(tip + Vector2(-9, 0), tip + Vector2(-3, 0), Color(1.0, 0.9, 0.3, 0.9), 1.5)
    draw_line(tip + Vector2(3, 0), tip + Vector2(9, 0), Color(1.0, 0.9, 0.3, 0.9), 1.5)
    draw_line(tip + Vector2(0, -9), tip + Vector2(0, -3), Color(1.0, 0.9, 0.3, 0.9), 1.5)
    draw_line(tip + Vector2(0, 3), tip + Vector2(0, 9), Color(1.0, 0.9, 0.3, 0.9), 1.5)

func play_animation(name: String) -> void:
    if anim.current_animation != name or not anim.is_playing():
        anim.play(name)

func _create_animations() -> void:
    # 8 colonnes x 5 lignes: Idle, Run, Jump, Fall, attack.
    var library := AnimationLibrary.new()
    var definitions := {"Idle": [0, 8, 0.14, true], "Run": [8, 8, 0.09, true], "Jump": [16, 1, 0.12, false], "Fall": [24, 1, 0.12, false], "attack": [32, 8, 0.07, false]}
    for animation_name in definitions:
        var values: Array = definitions[animation_name]
        var animation := Animation.new()
        var frame_count: int = values[1]
        var step: float = values[2]
        animation.length = maxf(frame_count * step, 0.12)
        animation.loop_mode = Animation.LOOP_LINEAR if values[3] else Animation.LOOP_NONE
        var track: int = animation.add_track(Animation.TYPE_VALUE)
        animation.track_set_path(track, NodePath("Sprite2D:frame"))
        animation.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
        for i in range(frame_count):
            animation.track_insert_key(track, i * step, values[0] + i)
        library.add_animation(animation_name, animation)
    anim.add_animation_library("", library)
