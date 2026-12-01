class_name Leaderboard
extends RefCounted

# Algorithme 6 : classement des 5 meilleurs scores (insertion dans une liste triée
# de taille bornée). Complexité O(n) avec n <= 5. Sauvegarde dans user://scores.cfg.
const MAX_ENTRIES: int = 5
const SAVE_PATH: String = "user://scores.cfg"

# Insère `score` dans `scores` (triée par ordre décroissant) et retourne son rang
# (1 = meilleur) ou -1 s'il n'entre pas dans le top. Fonction pure, sans fichier.
static func insert(scores: Array, score: int) -> int:
    if score <= 0:
        return -1
    var rank: int = scores.size()
    for i in range(scores.size()):
        if score > int(scores[i]):
            rank = i
            break
    if rank >= MAX_ENTRIES:
        return -1
    scores.insert(rank, score)
    while scores.size() > MAX_ENTRIES:
        scores.pop_back()
    return rank + 1

static func load_scores() -> Array:
    var cfg := ConfigFile.new()
    var scores: Array = []
    if cfg.load(SAVE_PATH) == OK:
        for value in cfg.get_value("scores", "top", []):
            scores.append(int(value))
    scores.sort_custom(func(a, b): return a > b)
    return scores.slice(0, MAX_ENTRIES)

# Ajoute le score au classement sauvegardé. Retourne le rang obtenu (ou -1).
static func submit(score: int) -> int:
    var scores: Array = load_scores()
    var rank: int = insert(scores, score)
    if rank != -1:
        var cfg := ConfigFile.new()
        cfg.set_value("scores", "top", scores)
        cfg.save(SAVE_PATH)
    return rank
