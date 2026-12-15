# Étape 1 — Prototype de combat et de rendu

**Statut : En cours**

But : valider la sensation du combat et le rendu HD-2D sur le téléphone, avant tout autre système.

## Contenu
- **Salle** : une salle de laboratoire en ruine en `GridMap` (sol, murs, quelques obstacles), blocs provisoires texturés pixel art.
- **Rendu** : caméra inclinée en hauteur qui suit le héros ; 2-3 sources de lumière locales (néon, cuve luminescente) avec ombres ; glow et léger flou de profondeur ; filtrage des textures au plus proche (pixels nets).
- **Héros** : `Sprite3D` en 8 directions (forme provisoire si PixelLab n'est pas prêt). Une arme (épée) : attaque légère, attaque lourde (plus lente, plus de dégâts), esquive avec courte invincibilité. Barres de vie et d'endurance ; attaques et esquive coûtent de l'endurance.
- **Garde et parade** (ajout validé le 2026-12-15) : bouton « Garde » maintenu. De face, la garde bloque les dégâts contre de l'endurance ; garde brisée si l'endurance tombe à zéro (long étourdissement). Appui juste avant l'impact = parade : aucun coût, l'ennemi est déséquilibré et la riposte fait double dégâts. On se déplace lentement en garde.
- **Ennemi** : un mutant (griffes). Erre, repère le héros, s'approche, attaque avec une anticipation lisible, peut mourir. Le héros meurt aussi : retour au départ de la salle.
- **Retour des coups** : gel d'image à l'impact, recul, clignotement, traînée `Trail3D` sur l'arme.
- **Contrôles tactiles** : joystick à gauche, boutons attaque légère, attaque lourde, esquive et garde à droite. Paysage.
- Valeurs (dégâts, endurance, vitesses, fenêtres d'invincibilité) dans un fichier de données.

## Hors étape
Mutations, châsses, loot, plusieurs salles, feu de camp, menus, sauvegarde, sons, musique, mode généré.

## Critères de réussite
- Fluide sur le Galaxy S25 Ultra (60 images/s visées).
- On lit l'attaque de l'ennemi assez tôt pour l'esquiver ou la parer ; l'esquive et la parade réussies se sentent.
- L'ennemi est battable sans dégâts en jouant bien, mais punit le joueur qui attaque sans gérer l'endurance.
- L'éclairage donne déjà l'ambiance (ombres, halos, pixels nets).
- Commandes tactiles confortables à deux pouces.
