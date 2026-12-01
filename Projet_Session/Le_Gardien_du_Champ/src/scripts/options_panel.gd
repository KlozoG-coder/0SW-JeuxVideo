class_name OptionsPanel
extends VBoxContainer

# Menu Options partagé par le menu principal et le menu pause.
# Deux onglets : « Son » (volumes) et « Aide » (objectif et toutes les touches du jeu).
signal back_requested

const KEYS := [
    ["A  ou  ←", "Se déplacer vers la gauche"],
    ["D  ou  →", "Se déplacer vers la droite"],
    ["Espace, W ou ↑", "Sauter"],
    ["J", "Tirer des graines devant le fermier"],
    ["Clic gauche (maintenu)", "Viser avec la souris (360°) et tirer en rafale"],
    ["Échap", "Pause / reprendre la partie"],
    ["R", "Rejouer (écran de victoire ou de défaite)"],
    ["Entrée", "Niveau suivant (écran de fin de niveau)"],
    ["Ctrl + M", "Couper / remettre le son"],
    ["F3, F4 ou `", "Débogage complet (sinon FPS, mémoire, nœuds en coin)"],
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
    tabs.set_tab_title(0, "Son")
    tabs.set_tab_title(1, "Aide : touches du jeu")
    var back := Button.new()
    back.text = "Retour"
    back.custom_minimum_size = Vector2(300, 44)
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.pressed.connect(func(): AudioManager.play_sfx("click"); back_requested.emit())
    add_child(back)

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
    # Case à cocher : fonctionne même si F3 est une touche multimédia sur ton clavier.
    var dbg := CheckButton.new()
    dbg.text = "Débogage complet (toutes les données)"
    var overlay = get_tree().root.get_node_or_null("DebugOverlay")
    dbg.button_pressed = overlay != null and overlay.shown
    dbg.toggled.connect(func(on: bool):
        var o = get_tree().root.get_node_or_null("DebugOverlay")
        if o != null: o._set_shown(on))
    tab.add_child(dbg)
    return tab

func _help_tab() -> Control:
    var tab := VBoxContainer.new()
    tab.name = "Aide"
    tab.add_theme_constant_override("separation", 4)
    _heading(tab, "Touches")
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 30)
    grid.add_theme_constant_override("v_separation", 1)
    tab.add_child(grid)
    for row in KEYS:
        var key := Label.new()
        key.text = row[0]
        key.custom_minimum_size = Vector2(190, 0)
        key.add_theme_font_size_override("font_size", 14)
        key.add_theme_color_override("font_color", Color("f2c94c"))
        grid.add_child(key)
        var action := Label.new()
        action.text = row[1]
        action.add_theme_font_size_override("font_size", 14)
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
