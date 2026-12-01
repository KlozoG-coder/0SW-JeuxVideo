class_name EndScreen
extends CanvasLayer

# Écran de fin : niveau terminé, victoire ou défaite. Construit en code comme les autres menus.
# Propose toujours « Menu principal » et, selon le cas, « Niveau suivant » ou « Rejouer ».
signal primary_pressed   # Niveau suivant (niveau terminé) ou Rejouer (victoire / défaite)
signal menu_pressed

enum Kind { LEVEL_COMPLETE, VICTORY, DEFEAT }

const COLORS := {
    Kind.LEVEL_COMPLETE: Color("f2c94c"),
    Kind.VICTORY: Color("6fd66f"),
    Kind.DEFEAT: Color("ef5350"),
}
const TITLES := {
    Kind.LEVEL_COMPLETE: "NIVEAU TERMINÉ !",
    Kind.VICTORY: "VICTOIRE !",
    Kind.DEFEAT: "DÉFAITE",
}

var kind: Kind = Kind.DEFEAT
var panel: PanelContainer
var primary_button: Button

func _ready() -> void:
    layer = 20
    process_mode = Node.PROCESS_MODE_ALWAYS
    add_to_group("end_screen")

# stats : Dictionary de lignes {libellé: valeur}. scores : top 5 (peut être vide). rank : rang obtenu ou -1.
func show_screen(screen_kind: Kind, message: String, stats: Dictionary, scores: Array, rank: int) -> void:
    kind = screen_kind
    var accent: Color = COLORS[kind]
    var dim := ColorRect.new()
    dim.color = Color(0.02, 0.04, 0.05, 0.78)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    panel = PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.07, 0.15, 0.13, 0.96)
    style.border_color = accent
    style.set_border_width_all(4)
    style.set_corner_radius_all(14)
    style.set_content_margin_all(26)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    panel.add_child(box)

    var title := Label.new()
    title.text = TITLES[kind]
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 46)
    title.add_theme_color_override("font_color", accent)
    title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
    title.add_theme_constant_override("outline_size", 8)
    box.add_child(title)

    var msg := Label.new()
    msg.text = message
    msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    msg.custom_minimum_size = Vector2(560, 0)
    msg.add_theme_font_size_override("font_size", 18)
    msg.add_theme_color_override("font_color", Color("f9e3a4"))
    box.add_child(msg)

    var columns := HBoxContainer.new()
    columns.alignment = BoxContainer.ALIGNMENT_CENTER
    columns.add_theme_constant_override("separation", 48)
    box.add_child(columns)
    columns.add_child(_stats_grid(stats))
    if not scores.is_empty():
        columns.add_child(_scores_grid(scores, rank))

    var buttons := HBoxContainer.new()
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation", 18)
    box.add_child(buttons)
    var primary_text: String = "Niveau suivant" if kind == Kind.LEVEL_COMPLETE else "Rejouer"
    primary_button = _button(buttons, primary_text, func(): primary_pressed.emit())
    _button(buttons, "Menu principal", func(): menu_pressed.emit())
    primary_button.grab_focus()

    _animate_in.call_deferred()
    match kind:
        Kind.VICTORY: AudioManager.play_sfx("victory")
        Kind.DEFEAT: AudioManager.play_sfx("defeat")
        _: AudioManager.play_sfx("level_complete")

# Animation d'apparition du panneau (fondu + léger zoom).
func _animate_in() -> void:
    panel.pivot_offset = panel.size / 2.0
    panel.modulate.a = 0.0
    panel.scale = Vector2(0.85, 0.85)
    var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(panel, "modulate:a", 1.0, 0.35)
    tween.tween_property(panel, "scale", Vector2.ONE, 0.45)

func _stats_grid(stats: Dictionary) -> Control:
    var holder := VBoxContainer.new()
    holder.add_theme_constant_override("separation", 6)
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 28)
    grid.add_theme_constant_override("v_separation", 4)
    holder.add_child(grid)
    for key in stats:
        var k := Label.new()
        k.text = str(key)
        k.add_theme_font_size_override("font_size", 18)
        grid.add_child(k)
        var v := Label.new()
        v.text = str(stats[key])
        v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        v.add_theme_font_size_override("font_size", 18)
        v.add_theme_color_override("font_color", Color("ffffff"))
        grid.add_child(v)
    return holder

func _scores_grid(scores: Array, rank: int) -> Control:
    var holder := VBoxContainer.new()
    holder.add_theme_constant_override("separation", 6)
    holder.add_child(_small_heading("MEILLEURS SCORES"))
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 24)
    grid.add_theme_constant_override("v_separation", 4)
    holder.add_child(grid)
    for i in range(scores.size()):
        var mine: bool = (i + 1) == rank
        var color: Color = Color("f2c94c") if mine else Color("dddddd")
        var k := Label.new()
        k.text = "%d." % (i + 1) + ("  ◄ vous" if mine else "")
        k.add_theme_font_size_override("font_size", 18)
        k.add_theme_color_override("font_color", color)
        grid.add_child(k)
        var v := Label.new()
        v.text = str(scores[i])
        v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        v.add_theme_font_size_override("font_size", 18)
        v.add_theme_color_override("font_color", color)
        grid.add_child(v)
    return holder

func _small_heading(text: String) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color("9ad1c8"))
    return label

func _button(parent: Node, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size = Vector2(250, 46)
    button.pressed.connect(func(): AudioManager.play_sfx("click"); action.call())
    parent.add_child(button)
    return button

# Raccourcis clavier : R = rejouer, Entrée = niveau suivant, Échap sans effet (pas de pause ici).
func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    if kind != Kind.LEVEL_COMPLETE and event.is_action_pressed("restart"):
        primary_pressed.emit()
        get_viewport().set_input_as_handled()
    elif kind == Kind.LEVEL_COMPLETE and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
        primary_pressed.emit()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
