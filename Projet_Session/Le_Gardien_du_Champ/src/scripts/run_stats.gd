class_name RunStats
extends RefCounted

static var carried_score: int = 0
static var kills: int = 0
static var best_multiplier: int = 1

static func reset() -> void:
    carried_score = 0
    kills = 0
    best_multiplier = 1
