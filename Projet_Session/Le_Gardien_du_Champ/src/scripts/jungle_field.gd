extends "res://scripts/field.gd"

# Niveau 2 : même système de cultures que le village, sur un sol de jungle.
func _draw_ground() -> void:
    draw_rect(Rect2(0, GROUND_Y, FIELD_LENGTH, 170), Color("#4e3b2e"))
    draw_rect(Rect2(0, GROUND_Y + 22, FIELD_LENGTH, 150), Color("#3f2f25"))
    draw_rect(Rect2(0, GROUND_Y - 2, FIELD_LENGTH, 10), Color("#2f8a4a"))
    draw_rect(Rect2(0, GROUND_Y - 2, FIELD_LENGTH, 3), Color("#52b866"))
    for x in range(0, FIELD_LENGTH, 9):
        var h: float = 5.0 + float((x * 7) % 7)
        var sway: float = sin(time_passed * 2.0 + x * 0.05) * 2.0
        draw_line(Vector2(x, GROUND_Y - 1), Vector2(x + sway, GROUND_Y - 1 - h), Color("#3f9a52") if x % 18 == 0 else Color("#2f7a42"), 2.0)
    for x in range(10, FIELD_LENGTH, 57):
        var y: float = GROUND_Y + 20.0 + float((x * 11) % 40)
        draw_rect(Rect2(x, y, 10, 4), Color("#5a4636"))
