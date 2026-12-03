class_name ComboTracker
extends RefCounted

const WINDOW: float = 3.0
const STEP: int = 3
const MAX_MULTIPLIER: int = 5

var chain: int = 0
var time_left: float = 0.0
var best_multiplier: int = 1

func multiplier() -> int:
    return mini(1 + chain / STEP, MAX_MULTIPLIER)

func update(delta: float) -> bool:
    if chain == 0:
        return false
    time_left -= delta
    if time_left <= 0.0:
        chain = 0
        time_left = 0.0
        return true
    return false

func register_kill() -> int:
    var applied: int = multiplier()
    chain += 1
    time_left = WINDOW
    best_multiplier = maxi(best_multiplier, multiplier())
    return applied

func remaining_ratio() -> float:
    return clampf(time_left / WINDOW, 0.0, 1.0) if chain > 0 else 0.0
