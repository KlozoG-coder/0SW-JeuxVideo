class_name DivePath
extends RefCounted

static func bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
    var u: float = 1.0 - t
    return p0 * (u * u) + p1 * (2.0 * u * t) + p2 * (t * t)

static func dive_control(p0: Vector2, p2: Vector2) -> Vector2:
    return Vector2(p2.x, p0.y)

static func climb_control(p0: Vector2, p2: Vector2) -> Vector2:
    return Vector2(p0.x, p2.y)

static func ease_in(t: float) -> float:
    return t * t

static func ease_out(t: float) -> float:
    return 1.0 - (1.0 - t) * (1.0 - t)

static func sample(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 20) -> PackedVector2Array:
    var points := PackedVector2Array()
    for i in range(steps + 1):
        points.append(bezier(p0, p1, p2, float(i) / float(steps)))
    return points
