extends Node2D

# Décor du champ : herbe, terre labourée, rangées de cultures bien visibles
# (maïs, blé, citrouilles, tournesols, choux), clôtures, fleurs, épouvantail.
# Les plants se balancent légèrement avec le vent.
const FIELD_LENGTH: int = 2400
const GROUND_Y: float = 186.0

# Zone des cultures à défendre (alignée sur CropZone dans Main.tscn)
const CROP_FIELD_START: float = 1770.0
const CROP_FIELD_END: float = 2150.0

# 0 = décor complet sans les cultures à défendre ; 1 = uniquement ces cultures
# (couche avec shader qui devient rouge quand les insectes les attaquent).
@export var crop_layer_only: bool = false

var time_passed: float = 0.0
var damage_level: float = 0.0
var shown_damage: float = 0.0
var hit_level: float = 0.0
var redraw_timer: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 4242
    if crop_layer_only:
        var mat := ShaderMaterial.new()
        mat.shader = load("res://assets/crop_damage.gdshader")
        material = mat

# Appelé par game.gd : ratio = part de cultures détruites (0 à 1).
func set_damage(ratio: float) -> void:
    damage_level = clampf(ratio, 0.0, 1.0)

func flash_hit() -> void:
    hit_level = 1.0

func _process(delta: float) -> void:
    time_passed += delta
    if crop_layer_only and material is ShaderMaterial:
        hit_level = move_toward(hit_level, 0.0, delta * 2.5)
        shown_damage = move_toward(shown_damage, damage_level, delta * 1.2)
        (material as ShaderMaterial).set_shader_parameter("damage", shown_damage)
        (material as ShaderMaterial).set_shader_parameter("hit", hit_level)
    redraw_timer += delta
    if redraw_timer >= 0.05:
        redraw_timer = 0.0
        queue_redraw()

func _draw() -> void:
    if crop_layer_only:
        _draw_crop_plants()
        return
    _draw_ground()
    _draw_village_garden()
    _draw_crop_soil()
    _draw_fences()
    _draw_decorations()

# ---------- Sol ----------
func _draw_ground() -> void:
    draw_rect(Rect2(0, GROUND_Y, FIELD_LENGTH, 170), Color("#8a5232"))
    draw_rect(Rect2(0, GROUND_Y + 22, FIELD_LENGTH, 150), Color("#7a4829"))
    draw_rect(Rect2(0, GROUND_Y - 2, FIELD_LENGTH, 10), Color("#5fae4a"))
    draw_rect(Rect2(0, GROUND_Y - 2, FIELD_LENGTH, 3), Color("#86cf5c"))
    draw_rect(Rect2(0, GROUND_Y + 8, FIELD_LENGTH, 4), Color("#6b3f25"))
    # herbe en brins
    for x in range(0, FIELD_LENGTH, 7):
        var h: float = 4.0 + float((x * 7) % 5)
        var sway: float = sin(time_passed * 2.0 + x * 0.05) * 1.5
        draw_line(Vector2(x, GROUND_Y - 1), Vector2(x + sway, GROUND_Y - 1 - h), Color("#6cbd4f") if x % 14 == 0 else Color("#4f9a3f"), 2.0)
    # cailloux et mottes
    for x in range(10, FIELD_LENGTH, 53):
        var y: float = GROUND_Y + 20.0 + float((x * 13) % 40)
        draw_rect(Rect2(x, y, 9, 4), Color("#6a3c22"))
        draw_rect(Rect2(x + 3, y - 1, 4, 2), Color("#a96c43"))
    # petit sentier de terre clair
    draw_rect(Rect2(0, GROUND_Y + 14, FIELD_LENGTH, 6), Color("#b98a5b"))

# ---------- Potager du village (début du niveau) ----------
func _draw_village_garden() -> void:
    for x in range(60, 1700, 190):
        var kind: int = (x / 190) % 4
        _draw_bed(Rect2(x, GROUND_Y - 6, 120, 12))
        match kind:
            0: _draw_row(x + 14, 4, 24, "cabbage")
            1: _draw_row(x + 12, 4, 26, "tomato")
            2: _draw_row(x + 10, 5, 22, "wheat")
            3: _draw_row(x + 14, 3, 34, "pumpkin")

# ---------- Champ principal à protéger ----------
func _draw_crop_soil() -> void:
    var span: float = CROP_FIELD_END - CROP_FIELD_START
    # terre labourée plus sombre avec sillons
    draw_rect(Rect2(CROP_FIELD_START - 10, GROUND_Y - 4, span + 20, 14), Color("#5a321c"))
    for sx in range(int(CROP_FIELD_START), int(CROP_FIELD_END), 12):
        draw_line(Vector2(sx, GROUND_Y + 2), Vector2(sx + 8, GROUND_Y + 2), Color("#74442a"), 2.0)
    # panneau « CULTURES »
    var px: float = CROP_FIELD_START - 30.0
    draw_line(Vector2(px, GROUND_Y), Vector2(px, GROUND_Y - 38), Color("#6b422b"), 4.0)
    draw_rect(Rect2(px - 22, GROUND_Y - 52, 44, 18), Color("#c99a5b"))
    draw_rect(Rect2(px - 22, GROUND_Y - 52, 44, 3), Color("#e6bf82"))
    draw_circle(Vector2(px - 12, GROUND_Y - 43), 3.5, Color("#e8483a"))
    draw_rect(Rect2(px - 3, GROUND_Y - 50, 2, 10), Color("#4a7a2e"))
    draw_circle(Vector2(px + 8, GROUND_Y - 43), 3.5, Color("#f5c842"))

# Plantes du champ à défendre (couche avec shader rouge).
func _draw_crop_plants() -> void:
    # maïs à l'arrière, tournesols, blé, citrouilles devant
    var x: float = CROP_FIELD_START
    var i: int = 0
    while x < CROP_FIELD_END:
        _draw_plant(Vector2(x + 6.0, GROUND_Y - 2.0), "corn", i)
        x += 24.0
        i += 1
    x = CROP_FIELD_START + 12.0
    while x < CROP_FIELD_END:
        if int(x / 12.0) % 3 == 0:
            _draw_plant(Vector2(x, GROUND_Y + 3.0), "sunflower", i)
        else:
            _draw_plant(Vector2(x, GROUND_Y + 3.0), "wheat", i)
        x += 24.0
        i += 1
    x = CROP_FIELD_START + 6.0
    while x < CROP_FIELD_END:
        _draw_plant(Vector2(x, GROUND_Y + 9.0), "pumpkin", i)
        x += 46.0
        i += 1

func _draw_bed(r: Rect2) -> void:
    draw_rect(Rect2(r.position.x - 4, r.position.y + 2, r.size.x + 8, r.size.y), Color("#4f2c19"))
    draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5), Color("#6a3c22"))
    draw_rect(Rect2(r.position.x - 4, r.position.y + 2, 4, r.size.y), Color("#7d5233"))
    draw_rect(Rect2(r.position.x + r.size.x, r.position.y + 2, 4, r.size.y), Color("#7d5233"))

func _draw_row(start_x: float, count: int, spacing: float, kind: String) -> void:
    for k in range(count):
        _draw_plant(Vector2(start_x + k * spacing, GROUND_Y - 2.0), kind, k + int(start_x))

# ---------- Plants ----------
func _sway(seed_value: int, amount: float) -> float:
    return sin(time_passed * 1.8 + float(seed_value) * 0.7) * amount

func _draw_plant(p: Vector2, kind: String, s: int) -> void:
    match kind:
        "corn": _draw_corn(p, s)
        "wheat": _draw_wheat(p, s)
        "sunflower": _draw_sunflower(p, s)
        "pumpkin": _draw_pumpkin(p, s)
        "cabbage": _draw_cabbage(p, s)
        "tomato": _draw_tomato(p, s)

func _draw_corn(p: Vector2, s: int) -> void:
    var sw: float = _sway(s, 2.5)
    var top: Vector2 = p + Vector2(sw, -58.0)
    draw_line(p, top, Color("#3d8a36"), 4.0)
    # feuilles longues
    for k in range(4):
        var y: float = -12.0 - k * 11.0
        var dir: float = 1.0 if k % 2 == 0 else -1.0
        var base: Vector2 = p + Vector2(sw * (-y / 58.0), y)
        draw_colored_polygon(PackedVector2Array([base, base + Vector2(dir * 22.0, y * 0.0 - 12.0 + sw), base + Vector2(dir * 8.0, 3.0)]), Color("#58b24a") if k % 2 == 0 else Color("#47a03c"))
    # épi doré
    var cob: Vector2 = p + Vector2(sw * 0.6 + 5.0, -34.0)
    draw_rect(Rect2(cob, Vector2(7, 15)), Color("#f2c744"))
    draw_rect(Rect2(cob + Vector2(0, 0), Vector2(7, 3)), Color("#f9e07a"))
    draw_rect(Rect2(cob + Vector2(-1, 9), Vector2(9, 8)), Color("#4f9e3e"))
    # panache
    draw_line(top, top + Vector2(-5, -6), Color("#c9a84a"), 2.0)
    draw_line(top, top + Vector2(5, -7), Color("#c9a84a"), 2.0)

func _draw_wheat(p: Vector2, s: int) -> void:
    var sw: float = _sway(s, 3.0)
    for k in range(3):
        var ox: float = (k - 1) * 5.0
        var tip: Vector2 = p + Vector2(ox + sw, -34.0 + k % 2 * 3.0)
        draw_line(p + Vector2(ox, 0), tip, Color("#c9a23a"), 2.0)
        draw_rect(Rect2(tip + Vector2(-2, -2), Vector2(5, 13)), Color("#f0cf5e"))
        draw_line(tip + Vector2(0, -2), tip + Vector2(0, -8), Color("#e8c24e"), 1.0)
        draw_line(tip + Vector2(-2, 4), tip + Vector2(-4, -1), Color("#e0b946"), 1.0)
        draw_line(tip + Vector2(2, 4), tip + Vector2(4, -1), Color("#e0b946"), 1.0)

func _draw_sunflower(p: Vector2, s: int) -> void:
    var sw: float = _sway(s, 2.0)
    var head: Vector2 = p + Vector2(sw, -46.0)
    draw_line(p, head, Color("#3f8a3a"), 3.0)
    draw_colored_polygon(PackedVector2Array([p + Vector2(0, -18), p + Vector2(-13, -26), p + Vector2(-4, -12)]), Color("#58b24a"))
    for k in range(10):
        var a: float = k * TAU / 10.0
        draw_circle(head + Vector2(cos(a), sin(a)) * 8.0, 4.0, Color("#ffd23a"))
    draw_circle(head, 6.0, Color("#6b3f1f"))
    draw_circle(head + Vector2(-1, -1), 3.0, Color("#8b5a2b"))

func _draw_pumpkin(p: Vector2, s: int) -> void:
    var c: Vector2 = p + Vector2(0, -8)
    draw_circle(c + Vector2(-5, 0), 8.0, Color("#e8731f"))
    draw_circle(c + Vector2(5, 0), 8.0, Color("#e8731f"))
    draw_circle(c, 9.0, Color("#f58a2a"))
    draw_line(c + Vector2(-4, -8), c + Vector2(-4, 8), Color("#c75a12"), 1.0)
    draw_line(c + Vector2(4, -8), c + Vector2(4, 8), Color("#c75a12"), 1.0)
    draw_rect(Rect2(c + Vector2(-1, -13), Vector2(3, 6)), Color("#4f7a2e"))
    draw_circle(c + Vector2(-4, -3), 2.5, Color("#ffb260"))

func _draw_cabbage(p: Vector2, s: int) -> void:
    var c: Vector2 = p + Vector2(0, -8)
    draw_circle(c, 10.0, Color("#3f9a52"))
    draw_circle(c + Vector2(-3, -1), 8.0, Color("#63bf6b"))
    draw_circle(c + Vector2(1, -2), 5.5, Color("#8bd88b"))
    draw_arc(c, 9.0, 0.6, 2.4, 8, Color("#2f7a42"), 1.5)

func _draw_tomato(p: Vector2, s: int) -> void:
    var sw: float = _sway(s, 1.5)
    draw_line(p + Vector2(0, 2), p + Vector2(0, -34), Color("#a07a4a"), 2.0)
    draw_line(p + Vector2(0, -34), p + Vector2(sw, -34), Color("#a07a4a"), 2.0)
    var top: Vector2 = p + Vector2(sw, -26)
    draw_circle(top + Vector2(-5, 0), 7.0, Color("#3f9a3a"))
    draw_circle(top + Vector2(5, -4), 7.0, Color("#4daa44"))
    draw_circle(top + Vector2(-5, 6), 4.0, Color("#e63b3b"))
    draw_circle(top + Vector2(6, 4), 4.0, Color("#e63b3b"))
    draw_circle(top + Vector2(0, -8), 3.5, Color("#ff5a4a"))

# ---------- Clôtures ----------
func _draw_fences() -> void:
    for x in range(30, FIELD_LENGTH, 270):
        _draw_fence(float(x), 4)
    # clôture serrée autour du champ défendu
    _draw_fence(CROP_FIELD_START - 20.0, 2)
    _draw_fence(CROP_FIELD_END - 6.0, 2)

func _draw_fence(x: float, sections: int) -> void:
    var step: float = 26.0
    for k in range(sections + 1):
        var px: float = x + k * step
        draw_rect(Rect2(px - 2, GROUND_Y - 30, 5, 34), Color("#7a4d2b"))
        draw_rect(Rect2(px - 2, GROUND_Y - 30, 5, 3), Color("#c99a62"))
    draw_rect(Rect2(x, GROUND_Y - 24, step * sections, 4), Color("#b17f4d"))
    draw_rect(Rect2(x, GROUND_Y - 14, step * sections, 4), Color("#a06f40"))

# ---------- Décors : fleurs, buissons, meules, épouvantail ----------
func _draw_decorations() -> void:
    for x in range(40, FIELD_LENGTH, 97):
        var c: Color = [Color("#ef5a7a"), Color("#fcd34a"), Color("#ffffff"), Color("#b36be0")][(x / 97) % 4]
        var sw: float = _sway(x, 1.2)
        draw_line(Vector2(x, GROUND_Y), Vector2(x + sw, GROUND_Y - 12), Color("#3f8a3a"), 2.0)
        for k in range(5):
            var a: float = k * TAU / 5.0
            draw_circle(Vector2(x + sw, GROUND_Y - 13) + Vector2(cos(a), sin(a)) * 3.0, 2.2, c)
        draw_circle(Vector2(x + sw, GROUND_Y - 13), 1.6, Color("#fff2a0"))
    for x in range(200, FIELD_LENGTH, 410):
        _draw_bush(Vector2(x, GROUND_Y))
        _draw_haybale(Vector2(x + 90, GROUND_Y))
    _draw_scarecrow(Vector2(CROP_FIELD_START + 190.0, GROUND_Y))

func _draw_bush(p: Vector2) -> void:
    draw_circle(p + Vector2(-9, -8), 10.0, Color("#3f8f45"))
    draw_circle(p + Vector2(8, -9), 11.0, Color("#4aa04d"))
    draw_circle(p + Vector2(0, -14), 10.0, Color("#58b45a"))
    for k in range(5):
        draw_circle(p + Vector2(-10 + k * 5, -9 - (k % 2) * 6), 1.8, Color("#e84a5a"))

func _draw_haybale(p: Vector2) -> void:
    draw_rect(Rect2(p + Vector2(-14, -20), Vector2(28, 20)), Color("#e3b94a"))
    draw_rect(Rect2(p + Vector2(-14, -20), Vector2(28, 4)), Color("#f3d577"))
    draw_line(p + Vector2(-5, -20), p + Vector2(-5, 0), Color("#a67c28"), 1.5)
    draw_line(p + Vector2(6, -20), p + Vector2(6, 0), Color("#a67c28"), 1.5)

func _draw_scarecrow(p: Vector2) -> void:
    var sw: float = _sway(7, 1.5)
    draw_line(p, p + Vector2(0, -50), Color("#6b422b"), 4.0)
    draw_line(p + Vector2(-20, -36), p + Vector2(20, -36), Color("#6b422b"), 3.0)
    draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -38), p + Vector2(9, -38), p + Vector2(6 + sw, -16), p + Vector2(-6 + sw, -16)]), Color("#4a78c4"))
    draw_circle(p + Vector2(0, -50), 8.0, Color("#e8c98f"))
    draw_rect(Rect2(p + Vector2(-11, -60), Vector2(22, 4)), Color("#8b5a2b"))
    draw_rect(Rect2(p + Vector2(-6, -69), Vector2(12, 10)), Color("#a06a35"))
    draw_circle(p + Vector2(-3, -51), 1.2, Color("#222222"))
    draw_circle(p + Vector2(3, -51), 1.2, Color("#222222"))
    draw_line(p + Vector2(-3, -46), p + Vector2(3, -46), Color("#222222"), 1.0)
    for k in range(3):
        draw_line(p + Vector2(-20 + k * 2, -36), p + Vector2(-24 + k * 2 + sw, -28), Color("#e3b94a"), 1.5)
        draw_line(p + Vector2(20 - k * 2, -36), p + Vector2(24 - k * 2 + sw, -28), Color("#e3b94a"), 1.5)
