class_name ComboTracker
extends RefCounted

# Algorithme 5 : multiplicateur de score en combo.
# Chaque ennemi éliminé prolonge la chaîne si le précédent est tombé il y a moins
# de WINDOW secondes. Le multiplicateur augmente tous les STEP ennemis de la chaîne
# (x1, x2, x3 ...) jusqu'à MAX_MULTIPLIER. Si le temps expire, la chaîne retombe à 0.
const WINDOW: float = 3.0
const STEP: int = 3
const MAX_MULTIPLIER: int = 5

var chain: int = 0
var time_left: float = 0.0
var best_multiplier: int = 1

func multiplier() -> int:
    return mini(1 + chain / STEP, MAX_MULTIPLIER)

# À appeler à chaque image. Retourne true si la chaîne vient d'expirer.
func update(delta: float) -> bool:
    if chain == 0:
        return false
    time_left -= delta
    if time_left <= 0.0:
        chain = 0
        time_left = 0.0
        return true
    return false

# Enregistre une élimination. Retourne le multiplicateur à appliquer à ses points.
func register_kill() -> int:
    var applied: int = multiplier()
    chain += 1
    time_left = WINDOW
    best_multiplier = maxi(best_multiplier, multiplier())
    return applied

# Part du temps restant avant l'expiration (0 à 1), pour une barre de combo.
func remaining_ratio() -> float:
    return clampf(time_left / WINDOW, 0.0, 1.0) if chain > 0 else 0.0
