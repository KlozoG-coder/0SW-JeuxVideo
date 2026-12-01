extends Node2D

@export var level_number: int = 1
@export var next_level_path: String = "res://scenes/Level2.tscn"
@export var starting_crop_health: int = 100
# Difficulté supplémentaire des vagues de ce niveau (voir WaveDirector). 0 au niveau 1.
@export var difficulty_bonus: float = 0.0
# Intervalle entre deux dégâts « passifs » des insectes présents dans le champ (secondes).
@export var crop_damage_interval: float = 3.0

var score: int = 0
var crop_health: int = 100
var game_over: bool = false
var finished_enemies: int = 0
var total_enemies: int = 0
var checkpoint: Vector2 = Vector2(145, 142)
var saved_best: int = 0
var level_kills: int = 0
var combo: ComboTracker = ComboTracker.new()
var combo_label: Label

# Les insectes initiaux forment la première vague. Deux vagues
# supplémentaires sont générées avant la fin de chaque niveau.
const INSECT_SCENE: PackedScene = preload("res://scenes/Insect.tscn")
# Types d'ennemis des vagues (vide = insecte standard). Niveau 2 : scarabée et frelon.
@export var enemy_scenes: Array[PackedScene] = []
const MAX_WAVES: int = 3
var director: WaveDirector = WaveDirector.new()
var wave_number: int = 1
var wave_started_at: float = 0.0
var spawning: bool = false
var spawn_remaining: int = 0
var spawn_cooldown: float = 0.0
var current_wave_config: Dictionary = {}


@onready var player: Player = $Player
@onready var hud: Label = $Help/Status
@onready var message: Label = $Help/GameMessage
@onready var crop_layer: Node2D = get_node_or_null("CropLayer")

func _ready() -> void:
    crop_health = starting_crop_health
    _ensure_debug_overlay()
    AudioManager.play_music("music_loop" if level_number == 1 else "music_level2")
    if level_number > 1:
        score = RunStats.carried_score   # le score continue d'un niveau à l'autre
    $CropZone.damage_interval = crop_damage_interval
    _create_combo_label()
    player.health_changed.connect(_update_hud)
    player.player_defeated.connect(_on_player_defeated)
    for insect in get_tree().get_nodes_in_group("insects"):
        total_enemies += 1
        insect.defeated.connect(_on_insect_defeated)
    $CropZone.crop_damaged.connect(_on_crop_damaged)
    $CropZone.insect_touched.connect(_on_insect_touched)
    _load_best()
    wave_started_at = Time.get_ticks_msec() / 1000.0
    _update_hud(player.health)

# Filet de sécurité : si l'autoload DebugOverlay manque (project.godot ancien), on l'ajoute ici.
func _ensure_debug_overlay() -> void:
    if get_tree().root.get_node_or_null("DebugOverlay") == null:
        var overlay := CanvasLayer.new()
        overlay.set_script(load("res://scripts/debug_overlay.gd"))
        overlay.name = "DebugOverlay"
        get_tree().root.add_child.call_deferred(overlay)

func _physics_process(delta: float) -> void:
    if game_over:
        return
    if combo.update(delta):
        _update_combo_label()
    else:
        _update_combo_bar()
    if spawning:
        spawn_cooldown -= delta
        if spawn_remaining > 0 and spawn_cooldown <= 0.0:
            _spawn_insect()
            spawn_remaining -= 1
            spawn_cooldown = float(current_wave_config["spawn_interval"])
        if spawn_remaining == 0:
            spawning = false
    if player.global_position.y > 380.0:
        player.take_damage()
        player.global_position = checkpoint
        player.velocity = Vector2.ZERO
    if player.global_position.x > 1200.0:
        checkpoint = Vector2(1180, 142)
    if not spawning and finished_enemies >= total_enemies and total_enemies > 0:
        if wave_number < MAX_WAVES:
            _start_next_wave()
        else:
            _complete_level()


func _start_next_wave() -> void:
    var duration: float = Time.get_ticks_msec() / 1000.0 - wave_started_at
    director.register_wave_result(player.health, crop_health, duration)
    current_wave_config = director.next_wave(level_number, difficulty_bonus)
    wave_number += 1
    spawn_remaining = int(current_wave_config["count"])
    total_enemies += spawn_remaining
    spawn_cooldown = 0.0
    spawning = true
    wave_started_at = Time.get_ticks_msec() / 1000.0
    AudioManager.play_sfx("wave")
    message.text = "VAGUE %d" % wave_number
    message.visible = true
    _update_hud(player.health)

func _spawn_insect() -> void:
    var scene: PackedScene = INSECT_SCENE
    if not enemy_scenes.is_empty():
        scene = enemy_scenes.pick_random()
    var insect := scene.instantiate()
    # Spawn à proximité de la zone visible du joueur, dans les limites du niveau.
    var offset: float = 290.0 if spawn_remaining % 2 == 0 else -290.0
    var spawn_x: float = clampf(player.global_position.x + offset, 280.0, 2180.0)
    insect.position = Vector2(spawn_x, 154.0)   # les frelons reprennent leur altitude dans _ready()
    insect.speed_multiplier = float(current_wave_config["speed_multiplier"])
    add_child(insect)
    insect.defeated.connect(_on_insect_defeated)
    if spawn_remaining == 1:
        message.visible = false

func _on_insect_defeated(points: int) -> void:
    if game_over:
        return
    finished_enemies += 1
    level_kills += 1
    var multiplier: int = combo.register_kill()   # algorithme 5 : combo
    score += points * multiplier
    AudioManager.play_sfx("enemy")
    if multiplier > 1:
        AudioManager.play_sfx("combo")
    _update_combo_label(true)
    _update_hud(player.health)

func _on_crop_damaged(amount: int) -> void:
    if game_over:
        return
    crop_health = maxi(0, crop_health - amount)
    AudioManager.play_sfx("crop_hit")
    _update_crop_visual()
    _update_hud(player.health)
    if crop_health == 0:
        _finish(EndScreen.Kind.DEFEAT, "Vos cultures de cette saison sont détruites.")

# Les cultures rougissent (shader) à mesure qu'elles sont détruites.
func _update_crop_visual() -> void:
    if crop_layer == null:
        return
    var destroyed: float = 1.0 - float(crop_health) / float(maxi(starting_crop_health, 1))
    crop_layer.set_damage(pow(destroyed, 0.7))
    crop_layer.flash_hit()

func _on_insect_touched() -> void:
    if crop_layer != null and not game_over:
        crop_layer.flash_hit()

func _update_hud(remaining: int) -> void:
    hud.text = "Niv. %d  ·  Vague %d/%d  ·  Vies %d  ·  Cultures %d%%  ·  Score %d" % [level_number, wave_number, MAX_WAVES, remaining, crop_health, score]

func _on_player_defeated() -> void:
    _finish(EndScreen.Kind.DEFEAT, "Plus de vies.")

func _complete_level() -> void:
    if level_number == 1:
        # Le score et les statistiques sont conservés pour le niveau 2.
        RunStats.carried_score = score
        RunStats.kills += level_kills
        RunStats.best_multiplier = maxi(RunStats.best_multiplier, combo.best_multiplier)
        _finish(EndScreen.Kind.LEVEL_COMPLETE, "Village sauvé ! Place au niveau 2.")
    else:
        _finish(EndScreen.Kind.VICTORY, "Vous avez sauvé les cultures !")

# Affiche l'écran de fin (niveau terminé, victoire ou défaite) avec ses boutons.
func _finish(kind: int, description: String) -> void:
    game_over = true
    _save_best()
    message.visible = false
    combo_label.visible = false
    player.set_physics_process(false)
    player.get_node("StateMachine").set_physics_process(false)
    # RunStats contient déjà les éliminations du niveau 1 une fois celui-ci terminé.
    var total_kills: int = RunStats.kills + (0 if kind == EndScreen.Kind.LEVEL_COMPLETE else level_kills)
    var rank: int = -1
    if kind != EndScreen.Kind.LEVEL_COMPLETE:
        rank = Leaderboard.submit(score)   # algorithme 6 : top 5 des scores
    # Récapitulatif simple : score, record et rang au classement.
    var stats := {"Score": score, "Record": maxi(saved_best, score)}
    if rank > 0:
        stats["Classement"] = "n° %d sur 5" % rank
    var scores: Array = []
    var screen := EndScreen.new()
    add_child(screen)
    screen.show_screen(kind as EndScreen.Kind, description, stats, scores, rank)
    screen.primary_pressed.connect(_on_primary_pressed.bind(kind))
    screen.menu_pressed.connect(_on_menu_pressed)

func _on_primary_pressed(kind: int) -> void:
    match kind:
        EndScreen.Kind.LEVEL_COMPLETE:
            get_tree().change_scene_to_file(next_level_path)
        EndScreen.Kind.VICTORY:
            RunStats.reset()   # nouvelle partie complète
            get_tree().change_scene_to_file("res://scenes/Main.tscn")
        _:
            get_tree().reload_current_scene()   # on rejoue le niveau perdu

func _on_menu_pressed() -> void:
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")

# ---------- Combo (affichage) ----------
func _create_combo_label() -> void:
    combo_label = Label.new()
    combo_label.visible = false
    combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    combo_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    combo_label.offset_left = -200.0
    combo_label.offset_right = 200.0
    combo_label.offset_top = 86.0
    combo_label.add_theme_font_size_override("font_size", 30)
    combo_label.add_theme_color_override("font_color", Color("ffd84a"))
    combo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    combo_label.add_theme_constant_override("outline_size", 8)
    $Help.add_child(combo_label)

func _update_combo_label(pop: bool = false) -> void:
    var multiplier: int = combo.multiplier()
    combo_label.visible = combo.chain >= 2
    combo_label.text = "COMBO x%d   (%d)" % [multiplier, combo.chain]
    combo_label.modulate = Color(1.0, 1.0 - 0.18 * (multiplier - 1), 1.0 - 0.3 * (multiplier - 1))
    if pop and combo_label.visible:
        combo_label.pivot_offset = combo_label.size / 2.0
        combo_label.scale = Vector2(1.35, 1.35)
        create_tween().tween_property(combo_label, "scale", Vector2.ONE, 0.18)

# La barre de temps du combo : le texte devient plus transparent quand la chaîne va expirer.
func _update_combo_bar() -> void:
    if combo_label != null and combo_label.visible:
        combo_label.modulate.a = 0.45 + 0.55 * combo.remaining_ratio()

func _load_best() -> void:
    if FileAccess.file_exists("user://record.txt"):
        var file := FileAccess.open("user://record.txt", FileAccess.READ)
        if file != null:
            saved_best = int(file.get_as_text().strip_edges())

func _save_best() -> void:
    if score > saved_best:
        saved_best = score
        var file := FileAccess.open("user://record.txt", FileAccess.WRITE)
        if file != null:
            file.store_string(str(saved_best))
    _update_hud(player.health)
