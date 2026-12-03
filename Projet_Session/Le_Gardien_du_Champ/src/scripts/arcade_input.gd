extends Node

func is_on_arcade() -> bool:
    return OS.get_executable_path().to_lower().contains("/home/prof/")

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if is_on_arcade():
        Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _process(_delta: float) -> void:
    manage_end_game()

func manage_end_game() -> void:
    if is_on_arcade():
        if Input.is_action_pressed("hotkey") and Input.is_action_pressed("quit"):
            get_tree().quit()
    else:
        if Input.is_action_just_pressed("quit"):
            get_tree().quit()

func focus_first(root: Node) -> void:
    _focus_first.call_deferred(root)

func _focus_first(root: Node) -> void:
    if root == null or not root.is_inside_tree():
        return
    var target := _find_focusable(root)
    if target != null:
        target.grab_focus()

func _find_focusable(node: Node) -> Control:
    if node is Control and not (node as Control).is_visible_in_tree():
        return null
    if node is BaseButton or node is Slider:
        return node as Control
    for child in node.get_children():
        var found := _find_focusable(child)
        if found != null:
            return found
    return null
