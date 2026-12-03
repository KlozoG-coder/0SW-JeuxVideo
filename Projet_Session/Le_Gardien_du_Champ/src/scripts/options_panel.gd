class_name OptionsPanel
extends VBoxContainer

signal back_requested

var tabs_ref: TabContainer
var back_ref: Button

const KEYS := [
    ["A / D ou ← / →", "Joystick gauche / droite", "Se déplacer"],
    ["Espace, W ou ↑", "Bouton A ou joystick haut", "Sauter"],
    ["J", "Bouton B ou X", "Tirer devant le fermier"],
    ["Clic gauche (maintenu)", "—", "Viser à la souris et tirer"],
    ["Échap", "Start", "Pause / reprendre"],
    ["R", "Bouton Y", "Rejouer (écran de fin)"],
    ["Entrée", "Bouton A ou X", "Valider / niveau suivant"],
    ["Ctrl + M", "—", "Couper / remettre le son"],
    ["F3, F4 ou `", "—", "Débogage : caché / réduit / complet"],
    ["—", "Start + Select", "Quitter le jeu (arcade)"],
]
const GOALS := [
    "Protégez vos cultures : éliminez les insectes avant qu'ils les détruisent.",
    "3 vagues par niveau. Défaite si les cultures sont détruites ou plus de vies.",
    "Éliminez des ennemis en série pour un combo qui multiplie le score.",
]

func _ready() -> void:
    add_theme_constant_override("separation", 8)
    var title := Label.new()
    title.text = "OPTIONS"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", Color("f9e3a4"))
    add_child(title)
    var tabs := TabContainer.new()
    tabs.custom_minimum_size = Vector2(640, 320)
    tabs.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    add_child(tabs)
    tabs.add_child(_sound_tab())
    tabs.add_child(_help_tab())
    tabs_ref = tabs
    tabs.tab_changed.connect(func(_i: int): _focus_current_tab())
    tabs.set_tab_title(0, "Son")
    tabs.set_tab_title(1, "Aide : touches du jeu")
    var back := Button.new()
    back.text = "Retour"
    back.custom_minimum_size = Vector2(300, 44)
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.pressed.connect(func(): AudioManager.play_sfx("click"); back_requested.emit())
    add_child(back)
    back_ref = back
    var hint := Label.new()
    hint.text = "Arcade : L1 / R1 changent d'onglet"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 12)
    hint.add_theme_color_override("font_color", Color("b8c7c2"))
    add_child(hint)

func _unhandled_input(event: InputEvent) -> void:
    if not is_visible_in_tree() or tabs_ref == null:
        return
    if event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
        var step: int = -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1
        tabs_ref.current_tab = clampi(tabs_ref.current_tab + step, 0, tabs_ref.get_tab_count() - 1)
        get_viewport().set_input_as_handled()

func _focus_current_tab() -> void:
    if tabs_ref.current_tab == 0:
        ArcadeInput.focus_first(tabs_ref.get_current_tab_control())
    elif back_ref != null:
        back_ref.grab_focus.call_deferred()

func _sound_tab() -> Control:
    var tab := VBoxContainer.new()
    tab.name = "Son"
    tab.add_theme_constant_override("separation", 10)
    _heading(tab, "Volume de la musique")
    _slider(tab, "Music")
    _heading(tab, "Volume des effets sonores")
    _slider(tab, "SFX")
    var note := Label.new()
    note.text = "Ctrl + M coupe ou remet tout le son."
    note.add_theme_color_override("font_color", Color("b8c7c2"))
    tab.add_child(note)
    var dbg := CheckButton.new()
    dbg.text = "Afficher les données de débogage"
    var overlay = get_tree().root.get_node_or_null("DebugOverlay")
    dbg.button_pressed = overlay != null and overlay.shown
    dbg.toggled.connect(func(on: bool):
        var o = get_tree().root.get_node_or_null("DebugOverlay")
        if o != null:
            o.mini_on = false
            o._set_shown(on))
    tab.add_child(dbg)
    return tab

func _help_tab() -> Control:
    var tab := VBoxContainer.new()
    tab.name = "Aide"
    tab.add_theme_constant_override("separation", 4)
    _heading(tab, "Touches        (clavier — arcade)")
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 18)
    grid.add_theme_constant_override("v_separation", 1)
    tab.add_child(grid)
    for row in KEYS:
        var key := Label.new()
        key.text = row[0]
        key.custom_minimum_size = Vector2(170, 0)
        key.add_theme_font_size_override("font_size", 13)
        key.add_theme_color_override("font_color", Color("f2c94c"))
        grid.add_child(key)
        var arcade := Label.new()
        arcade.text = row[1]
        arcade.custom_minimum_size = Vector2(190, 0)
        arcade.add_theme_font_size_override("font_size", 13)
        arcade.add_theme_color_override("font_color", Color("8fd3ff"))
        grid.add_child(arcade)
        var action := Label.new()
        action.text = row[2]
        action.add_theme_font_size_override("font_size", 13)
        grid.add_child(action)
    return tab

func _heading(parent: Node, text: String) -> void:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", 17)
    label.add_theme_color_override("font_color", Color("f9e3a4"))
    parent.add_child(label)

func _slider(parent: Node, bus: String) -> void:
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.01
    slider.value = AudioManager.get_volume(bus)
    slider.custom_minimum_size = Vector2(400, 24)
    slider.value_changed.connect(func(v: float): AudioManager.set_volume(bus, v))
    parent.add_child(slider)
