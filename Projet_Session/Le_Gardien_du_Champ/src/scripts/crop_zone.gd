extends Area2D

signal crop_damaged(amount: int)
signal insect_touched()

@export var damage_interval: float = 3.0
var elapsed: float = 0.0

func _ready() -> void:
    area_entered.connect(_on_area_entered)

# Réaction immédiate (cultures qui rougissent) dès qu'un insecte touche le champ.
func _on_area_entered(area: Area2D) -> void:
    if area.is_in_group("insects"):
        insect_touched.emit()
        # Un frelon qui pique sur les cultures les abîme tout de suite.
        if area.get("diving") == true and not area.has_meta("dive_hit"):
            area.set_meta("dive_hit", true)
            crop_damaged.emit(8)

func _physics_process(delta: float) -> void:
    # Un frelon déjà au-dessus du champ ne redéclenche pas area_entered :
    # on vérifie donc chaque image s'il pique (une seule fois par plongeon).
    for a in get_overlapping_areas():
        if a.is_in_group("insects") and a.get("diving") == true and not a.has_meta("dive_hit"):
            a.set_meta("dive_hit", true)
            crop_damaged.emit(8)
        elif a.has_meta("dive_hit") and a.get("diving") != true:
            a.remove_meta("dive_hit")
    elapsed += delta
    if elapsed < damage_interval:
        return
    elapsed = 0.0
    for body in get_overlapping_areas():
        if body.is_in_group("insects"):
            crop_damaged.emit(10)
            return
