"""Personnages PixelLab (API v2). Clé dans la variable d'environnement PIXELLAB_API_KEY, jamais dans le dépôt.

python3 tools/pixellab_perso.py creer <nom> "<description>"          -> crée un personnage 8 directions (2 générations)
python3 tools/pixellab_perso.py animer <nom> <modèle> [directions]   -> anime avec un modèle (2-4 générations par direction)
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


def animer(nom, modele, directions=None):
    corps = {"character_id": ids()[nom], "template_animation_id": modele, "animation_name": modele}
    if directions:
        corps["directions"] = directions.split(",")
    r = requete("/animate-character", corps)
    print(" ".join(r.get("background_job_ids") or [r.get("background_job_id", "")]))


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
    {"creer": creer, "animer": animer, "attendre": attendre, "telecharger": telecharger}[sys.argv[1]](*sys.argv[2:])
