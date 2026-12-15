# Mutation — notes pour Claude

Souls-like mobile en HD-2D (façon Octopath Traveler) : monde labyrinthique et exigence de Dark Souls, look de Diablo.
Un monde ravagé par une catastrophe génétique ; le héros, mutant, se bat avec une arme et des mutations à synergies.
Godot 4.8 (vérifiée le 2026-12-15), GDScript, rendu Mobile, cible Galaxy S25 Ultra. Le joueur parle français : réponses, commentaires et docs en français.

## Façon de travailler
- Applique la skill `ponytail` sur toute tâche de code : plus petit changement qui règle le problème.
- Aucun code sans cahier d'étape (`docs/ETAPEx.md`) validé par le joueur. Les idées hors étape vont dans `docs/CONCEPTION.md`, section « Plus tard ».
- Le joueur a tendance à passer d'une étape à l'autre sans finir la précédente : le lui signaler.
- Ne lis que les fichiers utiles à la tâche. Commence par ce plan, pas par une exploration du dépôt.
- Réponses courtes : ce qui a changé et comment le tester.
- Mets à jour `docs/A_CORRIGER.md` quand un défaut connu est corrigé ou découvert.
- Graphismes : PixelLab. Clé lue dans la variable d'environnement `PIXELLAB_API_KEY`, jamais dans le dépôt.

## Architecture
- Simulation (combat, stats, IA) séparée de l'affichage (sprites, effets, interface).
- Valeurs de jeu dans des fichiers de données (`data/*.tres` ou `.json`), pas en dur dans le code.
- Monde en 3D simple (GridMap de blocs modulaires) habillé de textures pixel art ; personnages en `Sprite3D` (8 directions).

## Plan du code
- `scripts/combattant.gd` (`Combattant`) : simulation pure d'un combattant (vie, endurance, états libre/attaque/esquive/choc/mort/garde, phases d'attaque, invincibilité, armure, parade et déséquilibre).
- `scripts/personnage.gd` (`Personnage`) : corps dans le monde (déplacement, test des coups en arc, recul, sprite incliné face caméra, traînée `Trail3D`). `heros.gd` (`Heros`, joystick + tampon d'actions) et `ennemi.gd` (`Ennemi`, errance/poursuite/attaque, lueur) en héritent.
- `scripts/hud.gd` (`Hud`) : joystick et boutons multi-doigts dessinés, barres, messages.
- `scripts/main.gd` : construit la salle depuis `data/salle.txt` (GridMap, néons, cuves, particules), environnement (glow, brouillard, flou de profondeur), caméra, arrêt sur image, mort et réapparition. Scène : `scenes/main.tscn`.
- `data/combat.json` : toutes les valeurs de combat. `data/salle.txt` : `#` mur, `b` muret, `N` mur à néon, `C` caisse, `T` cuve, `H` héros, `M` mutant.
- `sprites/<nom>/<direction>.png` (images fixes) et `sprites/<nom>/<anim>/<direction>_NNN.png` (animations) : personnages PixelLab (8 directions), via `tools/pixellab_perso.py` ; suivi dans `docs/SPRITES.md`.
- `tools/assets.py` : textures provisoires du décor (+ normal maps, `.import` sans perte). `tools/test_combat.gd` : robot de test. `tools/capture.gd` : capture (xvfb, rendu compatibilité).

## Ailleurs
- `docs/CONCEPTION.md` : concept, direction artistique, outils. `docs/ETAPEx.md` : cahiers d'étape (lire seulement celui en cours).

## Vérification
`godot --headless --import --path .` puis `godot --headless --path . -s res://tools/verif.gd` (charge chaque script, compte les erreurs) et `-s res://tools/test_combat.gd` (règles + 20 s de partie par un robot). Même chose dans `.github/workflows/verif.yml` à chaque push.
Le joueur teste sur téléphone : `jeu mutation` dans Termux, puis l'éditeur Godot Android.
