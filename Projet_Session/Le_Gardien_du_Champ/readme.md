# Le Gardien du Champ

**Créateur : Jean-Louis**

Un cultivateur protège les cultures de son village contre des vagues d'insectes en leur tirant des graines. Le niveau 1 se passe au village et le niveau 2 dans la jungle, où des frelons volants s'ajoutent. L'aide pour les touches se trouve dans le menu Options.

## Concepts utilisés

### Machine à états finis
Chaque comportement du joueur (immobile, course, saut, chute) est une classe séparée. Un seul état est actif à la fois et il décide du suivant. Le code est dans `src/scripts/states/` et `src/scripts/state_machine.gd`.

**Source :** R. Nystrom, *Game Programming Patterns*, chapitre « State » — https://gameprogrammingpatterns.com/state.html

![Machine à états du joueur](docs/fsm_joueur.png)

### Comportement des ennemis
Un insecte patrouille, poursuit le joueur qu'il voit ou fuit quand il est presque mort. Les frelons forment un essaim et plongent sur les cultures en suivant une courbe de Bézier. Le code est dans `src/scripts/algorithms/` (`enemy_decision.gd`, `swarm.gd`, `dive_path.gd`).

**Source :** documentation Godot, « Beziers, curves and paths » — https://docs.godotengine.org/en/4.7/tutorials/math/beziers_and_curves.html

![Décision d'un insecte](docs/ai_decision.png)

### Vagues adaptatives
Après chaque vague, le jeu mesure la performance du joueur (vies, cultures, rapidité) et ajuste le nombre et la vitesse des ennemis suivants. Le code est dans `src/scripts/algorithms/wave_director.gd`.

**Source :** algorithme conçu pour ce projet (principe de difficulté dynamique).

![Taille des vagues](docs/vagues.png)

### Shaders
Les cultures rougissent à mesure que les insectes les détruisent. Les shaders sont dans `src/assets/crop_damage.gdshader` et `hit_flash.gdshader`.

**Source :** documentation Godot, « Your first 2D shader » — https://docs.godotengine.org/en/stable/tutorials/shaders/your_first_shader/your_first_2d_shader.html

![Cultures saines et détruites](docs/shader_cultures.png)

## Points saillants du développement

1. **Séparer la logique du jeu et des scènes.** Les algorithmes des ennemis, des vagues, du combo et du classement sont des classes sans nœuds. On peut les tester sans lancer le jeu.
2. **Corriger les plongeons des frelons.** Un frelon déjà au-dessus du champ ne déclenchait pas le signal `area_entered`, donc il n'abîmait pas les cultures. Le champ vérifie maintenant chaque image si un frelon plonge.
