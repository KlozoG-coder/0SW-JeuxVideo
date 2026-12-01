class_name Swarm
extends RefCounted

# Algorithme 3 : comportement d'essaim (« boids » de Craig Reynolds).
# Chaque frelon calcule une direction de pilotage à partir de ses voisins avec
# deux règles :
#   1. Séparation : s'éloigner des voisins trop proches (évite les superpositions).
#   2. Cohésion   : se rapprocher doucement du centre du groupe (reste en essaim).
# La fonction est pure (aucune dépendance à la scène) : elle est donc facile à tester.

# neighbors : positions des autres membres de l'essaim.
# Retourne un vecteur de longueur <= 1 à multiplier par la force voulue.
static func steer(self_pos: Vector2, neighbors: Array, separation_radius: float, cohesion_radius: float, cohesion_weight: float = 0.35) -> Vector2:
    var push: Vector2 = Vector2.ZERO
    var center: Vector2 = Vector2.ZERO
    var group_count: int = 0
    for n in neighbors:
        var offset: Vector2 = self_pos - (n as Vector2)
        var dist: float = offset.length()
        if dist < 0.001:
            # Même position exacte : direction arbitraire mais stable.
            push += Vector2(1.0, 0.0)
        elif dist < separation_radius:
            # Plus le voisin est proche, plus la poussée est forte (0 -> 1).
            push += offset / dist * (1.0 - dist / separation_radius)
        if dist < cohesion_radius:
            center += n as Vector2
            group_count += 1
    var pull: Vector2 = Vector2.ZERO
    if group_count > 0:
        center /= float(group_count)
        pull = (center - self_pos).normalized() * cohesion_weight
    var result: Vector2 = push + pull
    return result.limit_length(1.0)
