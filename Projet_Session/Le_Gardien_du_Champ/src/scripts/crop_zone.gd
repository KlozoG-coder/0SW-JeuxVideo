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

func _physics_process(delta: float) -> void:
    elapsed += delta
    if elapsed < damage_interval:
        return
    elapsed = 0.0
    for body in get_overlapping_areas():
        if body.is_in_group("insects"):
            crop_damaged.emit(10)
            return
