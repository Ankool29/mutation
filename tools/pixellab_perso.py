"""Personnages PixelLab (API v2). Clé dans la variable d'environnement PIXELLAB_API_KEY, jamais dans le dépôt.

python3 tools/pixellab_perso.py creer <nom> "<description>"          -> crée un personnage 8 directions (2 générations)
python3 tools/pixellab_perso.py animer <nom> <anim> <modèle|"texte:action"> [directions]  -> 2-4 générations par direction
python3 tools/pixellab_perso.py miroir <nom> <anim>                  -> crée west, south-west, north-west en miroir (gratuit)
python3 tools/pixellab_perso.py attendre <job_id> [...]              -> attend la fin des tâches
python3 tools/pixellab_perso.py telecharger <nom>                    -> sprites/<nom>/ (rotations + animations)
Les identifiants des personnages sont notés dans docs/SPRITES.md.
"""
import io
import json
import os
import sys
import time
import urllib.request
import zipfile

API = "https://api.pixellab.ai/v2"
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IDS = os.path.join(RACINE, "tools", "pixellab_ids.json")  # nom -> character_id (pas secret)
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{chemin}"

[params]

compress/mode=0
mipmaps/generate=false
detect_3d/compress_to=0
"""


def requete(chemin, corps=None, brut=False):
    entetes = {"Authorization": "Bearer " + os.environ["PIXELLAB_API_KEY"]}
    donnees = None
    if corps is not None:
        donnees = json.dumps(corps).encode()
        entetes["Content-Type"] = "application/json"
    with urllib.request.urlopen(urllib.request.Request(API + chemin, donnees, entetes), timeout=120) as r:
        return r.read() if brut else json.load(r)


def ids():
    return json.load(open(IDS)) if os.path.exists(IDS) else {}


def creer(nom, description):
    r = requete("/create-character-v3", {
        "description": description, "image_size": {"width": 64, "height": 64}, "view": "high top-down",
        "name": "mutation-" + nom, "outline": "single color black outline", "detail": "high detail"})
    d = ids()
    d[nom] = r["character_id"]
    json.dump(d, open(IDS, "w"), indent=1)
    print(r["background_job_id"])


def animer(nom, anim, modele, directions=None, images=None):
    d = ids()
    corps = {"character_id": d[nom], "animation_name": anim}
    if modele.startswith("texte:"):  # mouvement décrit : un seul mouvement 3D pour toutes les directions
        corps.update({"mode": "skeleton-v3", "action_description": modele[6:]})
        if images:
            corps["frame_count"] = int(images)
    else:
        corps["template_animation_id"] = modele
    if directions:
        corps["directions"] = directions.split(",")
    if nom + ":" + anim in d:  # ajoute des directions à une animation existante
        corps["animation_group_id"] = d[nom + ":" + anim]
    r = requete("/animate-character", corps)
    d[nom + ":" + anim] = r["animation_group_id"]
    json.dump(d, open(IDS, "w"), indent=1)
    print(" ".join(r["background_job_ids"]))


def miroir(nom, anim):
    d = ids()
    for source in ("east", "south-east", "north-east"):
        requete("/characters/%s/animations/%s/mirror" % (d[nom], d[nom + ":" + anim]), {"source_direction": source})
    print("ok miroir", nom, anim)


def attendre(*jobs):
    restants = set(jobs)
    while restants:
        for j in list(restants):
            etat = requete("/background-jobs/" + j)
            if etat["status"] in ("completed", "failed"):
                print(j, etat["status"], etat.get("usage"))
                restants.discard(j)
        if restants:
            time.sleep(15)


def telecharger(nom):
    z = zipfile.ZipFile(io.BytesIO(requete("/characters/%s/zip" % ids()[nom], brut=True)))
    for f in z.namelist():
        if not f.endswith(".png"):
            continue
        # rotations/south.png -> sprites/heros/south.png ; animations/<anim>/<dir>/frame_000.png -> sprites/heros/<anim>/<dir>_000.png
        parties = f.split("/")
        if "rotations" in parties:
            cible = "sprites/%s/%s" % (nom, parties[-1])
        elif "animations" in parties:
            i = parties.index("animations")
            anim, direction, image = parties[i + 1], parties[i + 2], parties[-1]
            cible = "sprites/%s/%s/%s_%s" % (nom, anim, direction, image.split("_")[-1])
        else:
            continue
        complet = os.path.join(RACINE, cible)
        os.makedirs(os.path.dirname(complet), exist_ok=True)
        open(complet, "wb").write(z.read(f))
        open(complet + ".import", "w").write(IMPORT.format(chemin=cible))
    print("ok", nom)


if __name__ == "__main__":
    {"creer": creer, "animer": animer, "miroir": miroir, "attendre": attendre, "telecharger": telecharger}[sys.argv[1]](*sys.argv[2:])
