# Sprites PixelLab

Outil : `tools/pixellab_perso.py` (clé dans `PIXELLAB_API_KEY`). Identifiants : `tools/pixellab_ids.json`.
Taille : toile 64 px, vue « high top-down », affichés à 40 px par mètre (≈ 1,5 m).

## Compteur
Utilisées pour Mutation : 184 générations. Solde de l'abonnement au 2026-12-15 : ≈ 388 / 2000 (partagé entre tous les projets).

## Personnages
| Nom | Description (prompt) | Coût |
|---|---|---|
| heros | lone mutant survivor, worn brown leather long coat, dark hood, pale face, holding a steel longsword, left forearm with glowing violet veins, dark gritty post-apocalyptic | 2 |
| mutant | hunched grotesque human mutant, sickly pale grey-beige flesh, one oversized arm ending in long bone claws, glowing green pustules on its back, dark horror | 2 |

## Animations
Modèles « skeleton-v3 », 3 générations par direction. 5 directions générées (south, south-east, east, north-east, north), les 3 autres en miroir (gratuit). Toile 96 px.
Commande : `python3 tools/pixellab_perso.py animer <nom> <anim> <modèle|"texte:action"> <directions>`, puis `miroir` et `telecharger`.

| Perso | Dossier | Source | Images |
|---|---|---|---|
| heros | breathing_idle | modèle breathing-idle | 4 |
| heros | walking | modèle walking | 6 |
| heros | legere | texte : quick horizontal one-handed sword slash, then back to guard | 8 |
| heros | lourde | texte : slow powerful two-handed overhead sword strike, raising the sword high then smashing it down | 8 |
| heros | esquive | texte : quick forward combat roll on the ground, then stands up | 8 |
| heros | touche / mort | texte : recoils backward from a heavy hit, staggering / collapses to the ground, dead | 8 |
| mutant | breathing_idle, walking, touche, mort | mêmes sources | 4-8 |
| mutant | attaque | texte : raises its huge claw arm high then swipes it down violently | 8 |
