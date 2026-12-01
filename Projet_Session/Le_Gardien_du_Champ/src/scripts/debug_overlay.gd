extends CanvasLayer

# Données pour le débogage (touche F3) : performances, état du joueur, des ennemis,
# des vagues, du combo, et zones de détection des insectes dessinées sur la scène.
const MODE_NAMES := ["PATROUILLE", "POURSUITE", "FUITE"]
const MODE_COLORS := [Color(0.4, 0.9, 0.5), Color(1.0, 0.75, 0.2), Color(0.5, 0.7, 1.0)]

var label: Label
var canvas: Control
var shown: bool = false          # mode complet (F3 / F4)
var mini: Label                   # mode réduit : FPS, mémoire, nœuds (toujours visible dans un niveau)

func _ready() -> void:
    layer = 50
    process_mode = Node.PROCESS_MODE_ALWAYS
    canvas = Control.new()
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.draw.connect(_draw_world_markers)
    add_child(canvas)
    var background := ColorRect.new()
    background.color = Color(0, 0, 0, 0.62)
    background.position = Vector2(662, 4)
    background.size = Vector2(292, 240)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    background.name = "Background"
    add_child(background)
    label = Label.new()
    label.position = Vector2(668, 6)
    label.add_theme_font_size_override("font_size", 11)
    label.add_theme_color_override("font_color", Color("b6ffb0"))
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(label)
    mini = Label.new()
    mini.position = Vector2(780, 6)
    mini.add_theme_font_size_override("font_size", 13)
    mini.add_theme_color_override("font_color", Color("b6ffb0"))
    mini.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    mini.add_theme_constant_override("outline_size", 5)
    mini.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    mini.size = Vector2(170, 20)
    mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(mini)
    _set_shown(false)

func _input(event: InputEvent) -> void:
    # F3, F4 ou la touche ` : sur beaucoup de portables, F3 demande Fn (touche multimédia).
    if event is InputEventKey and event.pressed and not event.echo:
        var keys := [KEY_F3, KEY_F4, KEY_QUOTELEFT]
        if event.keycode in keys or event.physical_keycode in keys:
            _set_shown(not shown)
            get_viewport().set_input_as_handled()

func toggle() -> void:
    _set_shown(not shown)

func _set_shown(value: bool) -> void:
    shown = value
    label.visible = value
    canvas.visible = value
    get_node("Background").visible = value

func _mini_text() -> String:
    var mem: float = float(OS.get_static_memory_usage()) / 1048576.0
    return "FPS %d\nMémoire %.1f Mo\nNœuds %d" % [Engine.get_frames_per_second(), mem, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]

func _process(_delta: float) -> void:
    var scene: Node = get_tree().current_scene
    var in_level: bool = scene != null and "wave_number" in scene
    mini.visible = in_level and not shown
    if mini.visible:
        mini.text = _mini_text()
    if not shown:
        return
    label.text = _build_text()
    get_node("Background").size = Vector2(292, label.get_minimum_size().y + 8)
    canvas.queue_redraw()

func _build_text() -> String:
    var lines: PackedStringArray = []
    var fps: int = Engine.get_frames_per_second()
    lines.append("DÉBOGAGE COMPLET  (F3 / F4 : réduire)")
    lines.append("FPS : %d   (%.1f ms)" % [fps, 1000.0 / maxf(float(fps), 1.0)])
    var mem: float = float(OS.get_static_memory_usage()) / 1048576.0
    var mem_peak: float = float(OS.get_static_memory_peak_usage()) / 1048576.0
    var vram: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
    lines.append("Mémoire : %.1f Mo (pic %.1f)" % [mem, mem_peak])
    lines.append("Vidéo : %.1f Mo   Nœuds : %d" % [vram, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
    var scene: Node = get_tree().current_scene
    if scene == null:
        return "\n".join(lines)
    var player = get_tree().get_first_node_in_group("player")   # non typé : évite de compiler Player avant les autoloads
    if player != null:
        var state_name: String = "?"
        var machine = player.get_node_or_null("StateMachine")
        if machine != null and machine.current_state != null:
            state_name = str(machine.current_state.name)
        lines.append("Joueur : %s   vies %d" % [state_name, player.health])
        lines.append("Position : (%d, %d)" % [player.global_position.x, player.global_position.y])
    if "wave_number" in scene:
        lines.append("Vague %d/%d   ennemis %d/%d" % [scene.wave_number, scene.MAX_WAVES, scene.finished_enemies, scene.total_enemies])
        lines.append("Combo x%d   performance %.2f" % [scene.combo.multiplier(), scene.director.performance])
    var insects: Array = get_tree().get_nodes_in_group("insects")
    lines.append("Ennemis en vie : %d" % insects.size())
    var shown_count: int = 0
    for insect in insects:
        if shown_count >= 3:
            lines.append("  ...")
            break
        var extra: String = ""
        if insect.dive_state != "":
            extra = " (" + insect.dive_state + ")"
        lines.append("  %s  PV %d/%d  %s%s" % [insect.name, insect.health, insect.max_health, MODE_NAMES[insect.brain.mode], extra])
        shown_count += 1
    return "\n".join(lines)

# Cercles de détection et mode de chaque insecte (coordonnées monde -> écran).
func _draw_world_markers() -> void:
    var xform: Transform2D = get_viewport().get_canvas_transform()
    var zoom: float = xform.get_scale().x
    for insect in get_tree().get_nodes_in_group("insects"):
        var p: Vector2 = xform * insect.global_position
        var mode: int = insect.brain.mode
        var color: Color = MODE_COLORS[mode]
        canvas.draw_arc(p, insect.detection_distance * zoom, 0.0, TAU, 48, Color(color, 0.35), 1.5)
        canvas.draw_string(ThemeDB.fallback_font, p + Vector2(-26, -34 * zoom * 0.8), MODE_NAMES[mode], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
        if insect.dive_state == "dive" or insect.dive_state == "windup":
            canvas.draw_line(p, xform * insect.dive_p2 if insect.dive_state == "dive" else p, Color(1, 0.4, 0.2, 0.9), 2.0)
