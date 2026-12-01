# Le Gardien du Champ

**Créateur : Jean-Louis** — Cégep de Shawinigan, programmation de jeux vidéo (Godot 4, GDScript)

Un cultivateur protège les cultures de son village contre des vagues d'insectes en leur tirant des graines. Le niveau 1 (village) oppose des insectes terrestres ; le niveau 2 (jungle) ajoute des frelons volants. La partie se termine par un écran de victoire ou de défaite avec un menu pour rejouer.

**Lancer :** ouvrir `src/` dans Godot 4.x puis F5. **Aide intégrée :** menu *Options → onglet « Aide : touches du jeu »* (aussi depuis la pause, Échap), jamais dans le menu principal. **Débogage :** petit affichage en coin pendant un niveau (FPS, mémoire, nœuds) ; F3, F4 ou ` ouvre le mode complet.

## Concepts utilisés

### Machine à états finis (joueur)
<table><tr><td valign="top">Chaque comportement du fermier (immobile, course, saut, chute) est une classe ; un seul est actif et il choisit le suivant. Fichiers : <code>src/scripts/state_machine.gd</code>, <code>states/player_*.gd</code>, <code>player.gd</code>.<br><b>Source :</b> R. Nystrom, <i>Game Programming Patterns</i>, « State » — <a href="https://gameprogrammingpatterns.com/state.html">gameprogrammingpatterns.com/state.html</a></td><td><img src="docs/fsm_joueur.png" width="230"></td></tr></table>

### Décision des ennemis (algorithme 1)
<table><tr><td valign="top">Un insecte patrouille, poursuit le joueur qu'il voit (mémoire de 1,6 s) ou fuit s'il est presque mort et trop près. Fichier : <code>src/scripts/algorithms/enemy_decision.gd</code>.<br><b>Source :</b> même principe d'états que Nystrom (lien ci-dessus), appliqué à l'IA.</td><td><img src="docs/ai_decision.png" width="230"></td></tr></table>

### Vagues adaptatives (algorithme 2)
<table><tr><td valign="top">Après chaque vague, la performance du joueur (vies, cultures, rapidité) règle le nombre, la vitesse et le rythme des ennemis, avec des bornes ; chaque niveau a son bonus de difficulté. Fichier : <code>algorithms/wave_director.gd</code>.<br><b>Source :</b> algorithme de mon cru (difficulté dynamique), réglé par essais.</td><td><img src="docs/vagues.png" width="230"></td></tr></table>

### Frelons : essaim et plongeon (algorithmes 3 et 4)
<table><tr><td valign="top"><b>Essaim :</b> chaque frelon s'éloigne des voisins trop proches et se rapproche du centre du groupe (<code>algorithms/swarm.gd</code>). <b>Plongeon :</b> après une alerte de 0,3 s, le frelon plonge selon une courbe de Bézier quadratique <code>B(t)=(1-t)²P0+2(1-t)tP1+t²P2</code> puis remonte ; un plongeon sur le champ retire 8 % aux cultures (<code>dive_path.gd</code>, <code>insect.gd</code>, <code>crop_zone.gd</code>).<br><b>Sources :</b> C. Reynolds, « Flocks, Herds, and Schools », 1987 (<a href="https://www.cs.princeton.edu/courses/archive/spr01/cs598b/papers/reynolds87.pdf">PDF</a>, 2 règles sur 3) ; Godot, <a href="https://docs.godotengine.org/en/4.7/tutorials/math/beziers_and_curves.html">Beziers, curves and paths</a>.</td><td><img src="docs/essaim.png" width="230"><br><img src="docs/bezier_plongeon.png" width="230"></td></tr></table>

### Combo et classement (algorithmes 5 et 6)
<table><tr><td valign="top"><b>Combo :</b> un ennemi éliminé moins de 3 s après le précédent prolonge la chaîne ; multiplicateur +1 tous les 3 ennemis, max x5 (<code>algorithms/combo_tracker.gd</code>). <b>Classement :</b> insertion dans une liste triée de 5 scores sauvegardée dans <code>user://</code> ; le rang s'affiche sur l'écran de fin (<code>leaderboard.gd</code>, <code>end_screen.gd</code>).<br><b>Sources :</b> combo inspiré des jeux d'arcade (algorithme de mon cru) ; Godot, <a href="https://docs.godotengine.org/en/stable/classes/class_fileaccess.html">FileAccess</a>.</td><td><img src="docs/combo.png" width="230"><br><img src="docs/classement.png" width="230"></td></tr></table>

### Shaders (cultures et contacts)
<table><tr><td valign="top">Les cultures rougissent à mesure qu'elles sont détruites (saines à gauche, détruites à droite) ; un autre shader fait clignoter le fermier ou l'insecte touché. Fichiers : <code>src/assets/crop_damage.gdshader</code>, <code>hit_flash.gdshader</code>.<br><b>Source :</b> Godot, <a href="https://docs.godotengine.org/en/stable/tutorials/shaders/your_first_shader/your_first_2d_shader.html">Your first 2D shader</a>.</td><td><img src="docs/shader_cultures.png" width="230"></td></tr></table>

### Données de débogage
<table><tr><td valign="top">Mode réduit : FPS, mémoire, nœuds. Mode complet (F3, F4 ou `) : mémoire, joueur, vague, combo, ennemis. Fichier : <code>src/scripts/debug_overlay.gd</code>.<br><b>Source :</b> classe Godot <a href="https://docs.godotengine.org/en/stable/classes/class_performance.html">Performance</a>.</td><td><img src="docs/debogage_f3.png" width="230"></td></tr></table>

## Points saillants du développement

1. **Logique séparée de la scène.** Les algorithmes 1 à 6 sont des classes sans nœuds : testables sans lancer le jeu (21 vérifications automatiques).
2. **Bogue des plongeons.** Un frelon déjà au-dessus du champ ne redéclenchait pas `area_entered` et n'abîmait pas les cultures. `CropZone` vérifie maintenant chaque image s'il plonge (dégâts une fois par plongeon).
3. **Frelons hors de portée.** Un plafond d'altitude (50–125 px) les gardait au-dessus des tirs (y ≈ 153) ; remplacé par l'altitude de croisière ± 12 px.

## Sons
Sons et musiques libres de droit (CC0), synthétisés par `tools/generate_audio.py` (numpy). Les sons plus anciens du projet (`click`, `hit`, `jump`, `shoot`, `enemy`, `music_loop`) viennent de ma version précédente.
