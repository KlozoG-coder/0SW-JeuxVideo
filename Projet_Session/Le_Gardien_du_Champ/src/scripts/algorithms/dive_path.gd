class_name DivePath
extends RefCounted

# Algorithme 4 : trajectoire de plongeon en courbe de Bézier quadratique.
#   B(t) = (1-t)² · P0 + 2(1-t)t · P1 + t² · P2      avec t de 0 à 1
# P0 = départ, P2 = arrivée, P1 = point de contrôle qui « tire » la courbe.
# Le point de contrôle est placé à la hauteur du départ et au-dessus de la cible :
# le frelon avance d'abord, puis pique presque à la verticale sur sa proie.

static func bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
    var u: float = 1.0 - t
    return p0 * (u * u) + p1 * (2.0 * u * t) + p2 * (t * t)

# Point de contrôle pour une descente.
static func dive_control(p0: Vector2, p2: Vector2) -> Vector2:
    return Vector2(p2.x, p0.y)

# Point de contrôle pour la remontée : on s'élève presque à la verticale, puis on s'aplatit.
static func climb_control(p0: Vector2, p2: Vector2) -> Vector2:
    return Vector2(p0.x, p2.y)

# Accélération progressive : le frelon prend de la vitesse en piquant (t au carré).
static func ease_in(t: float) -> float:
    return t * t

# Décélération en fin de remontée.
static func ease_out(t: float) -> float:
    return 1.0 - (1.0 - t) * (1.0 - t)

# Échantillonne la courbe (utile pour la documentation et les tests).
static func sample(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 20) -> PackedVector2Array:
    var points := PackedVector2Array()
    for i in range(steps + 1):
        points.append(bezier(p0, p1, p2, float(i) / float(steps)))
    return points
