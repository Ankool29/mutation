# Mutation — conception

## Pitch
Un souls-like en HD-2D sur mobile, au look Diablo, dans un monde ravagé par une catastrophe génétique, où le héros se bat avec ses propres mutations.

## Piliers
1. **Combat exigeant** façon Dark Souls : on progresse surtout en jouant mieux.
2. **Monde labyrinthique et interconnecté**, fait à la main, avec raccourcis et points de repos.
3. **Mutations** avec un coût, des synergies et des contre-synergies.
4. **Pixel art détaillé et vivant**, éclairage soigné, animations fluides.

## Lore
Une catastrophe biologique a déréglé la génétique. Humains et animaux ont muté et sont devenus agressifs, utilisant leurs mutations pour faire le mal. Le héros, mutant lui aussi, cherche une solution.
Inspirations : Caves of Qud (mutations), Diablo (loot), Dark Souls (monde et exigence).

## Systèmes
- **Arme** : détermine le style de combat (attaque légère, lourde, spéciale). Pas de stats aléatoires. Quelques familles (dague, épée, masse…).
- **Châsses de l'arme** : on y insère des objets organiques prélevés sur les ennemis (noyaux, kystes, greffons) ; ils modifient les attaques (dégâts, éléments, effets à l'impact).
- **Mutations** : une quinzaine, modifient le corps du héros (pouvoirs, défenses, déplacements). Chacune avec des stats tirées au hasard (force, chance de critique, vitesse d'attaque…), à faibles écarts pour préserver l'exigence. Un coût, des synergies et contre-synergies (entre mutations, et avec l'arme). Emplacements limités (2-3 au départ, ~5 au maximum), débloqués au fil du jeu (boss). Environ un tiers actives, deux tiers passives.
- **Symétrie** : les ennemis suivent les mêmes règles que le héros ; leurs mutations révèlent forces et faiblesses.
- **Mode généré à part** : zone générée au hasard pour farmer et tester des synergies. Le monde principal reste fait à la main. Contenu de production, pas du prototype.

## Contrôles
Tactiles en priorité, peu de boutons : joystick, attaque légère, attaque lourde, esquive, 2-3 mutations actives au maximum.

## Direction artistique
- **Rendu HD-2D** : décor 3D, personnages et ennemis en sprites pixel art (~64 px de haut pour le héros, à ajuster au prototype), caméra inclinée en hauteur façon Diablo.
- **Lieux** : laboratoires et villes modernes en ruine (néons morts, cuves éclatées, rues envahies de chair mutante).
- **Palette** : sombre et désaturée (pierre, rouille, chair), accents vifs pour les mutations (vert acide, violet, cyan bioluminescent), qui servent aussi à lire les ennemis.
- **Éclairage** : peu d'ambiance, sources locales fortes, ombres dynamiques, flou de profondeur, halos ; normal maps sur les textures.
- **Animations** : beaucoup d'images sur attaques et esquives, anticipations lisibles, gel de l'image à l'impact.
- **Visibilité** : mutations et armes visibles. Sprites en couches (corps + arme + mutations de forme) ; mutations de peau par shader.
- **Monde vivant et interactif** : particules (spores, braises, poussière), chairs qui pulsent, ennemis qui vaquent ; objets destructibles, leviers, raccourcis, flaques qui réagissent aux mutations.

## Outils
- **Godot intégré** : `GridMap` + `MeshLibrary` (monde en blocs), `Sprite3D` (personnages), physique Jolt, `AnimationTree`, `GPUParticles3D`, `Trail3D` (nouveau en 4.8, traînées des coups), `WorldEnvironment` (glow, brouillard) et `CameraAttributes` (flou de profondeur), NavigationServer (déplacement des ennemis).
- **Addons envisagés** (GDScript pur) : Virtual Joystick, Phantom Camera, Godot State Charts. Non installés à l'étape 1 : un joystick multi-doigts, une caméra qui suit et des états simples tiennent en quelques lignes. À reprendre si les besoins grossissent (IA de boss, caméra à zones).
- **Plus tard** : Cyclops Level Builder (formes libres), ProtonScatter (débris), Gaea ou Wave Function Collapse (mode généré).
- **Contenu** : PixelLab (sprites, textures de tuiles, normal maps, objets).

## Plus tard
(idées hors étape)
