# Sprites PixelLab

Outil : `tools/pixellab_perso.py` (clé dans `PIXELLAB_API_KEY`). Identifiants : `tools/pixellab_ids.json`.
Taille : toile 64 px, vue « high top-down », affichés à 40 px par mètre (≈ 1,5 m).

## Compteur
Utilisées pour Mutation : 244 générations. Solde de l'abonnement au 2026-12-15 : ≈ 388 / 2000 (partagé entre tous les projets).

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
| heros | taille (attaque légère) | texte : fast wide diagonal slash, swinging the longsword blade in a big arc in front of the body from right shoulder to left hip, blade extended forward | 8 |
| heros | lourde | texte : slow powerful two-handed overhead sword strike, raising the sword high then smashing it down | 8 |
| heros | roulade | texte : dives forward into a full somersault roll along the ground, tucks and rolls over completely, then springs back up onto both feet | 10 |
| heros | garde | texte : raises the longsword into a defensive guard, blade held diagonally across the body in front, braced and ready, small breathing motion | 6 |
| heros | parade | texte : quick parry, snaps the longsword sideways to deflect an incoming blow with the flat of the blade, sparks, then returns to guard | 6 |

Remplacées (lame peu visible, roulade incomplète) : `legere`, `esquive` — `telecharger` les récupère encore : les supprimer de `sprites/heros/` après téléchargement.
| heros | touche / mort | texte : recoils backward from a heavy hit, staggering / collapses to the ground, dead | 8 |
| mutant | breathing_idle, walking, touche, mort | mêmes sources | 4-8 |
| mutant | attaque | texte : raises its huge claw arm high then swipes it down violently | 8 |
