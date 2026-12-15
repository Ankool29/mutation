"""Graphismes provisoires de l'étape 1 : textures 32x32 (+ normal maps). Les personnages viennent de PixelLab (tools/pixellab_perso.py).
Dessinés par script pour économiser le quota PixelLab ; remplacés plus tard.
python3 tools/assets.py  (depuis la racine du dépôt)
"""
import os
import numpy as np
from PIL import Image, ImageDraw

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rng = np.random.default_rng(7)

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{chemin}"

[params]

compress/mode=0
mipmaps/generate={mip}
detect_3d/compress_to=0
"""


def sauver(img, chemin, mip=True):
    complet = os.path.join(RACINE, chemin)
    os.makedirs(os.path.dirname(complet), exist_ok=True)
    img.save(complet)
    # Import sans perte : la compression VRAM rendrait le pixel art flou.
    with open(complet + ".import", "w") as f:
        f.write(IMPORT.format(chemin=chemin, mip="true" if mip else "false"))


def bruit(n=32, echelle=4):
    """Bruit de valeur raccordable (se répète sans couture)."""
    g = rng.random((n // echelle, n // echelle))
    g = np.kron(g, np.ones((echelle, echelle)))
    for _ in range(2):
        g = (g + np.roll(g, 1, 0) + np.roll(g, 1, 1) + np.roll(g, -1, 0) + np.roll(g, -1, 1)) / 5
    return (g - g.min()) / (g.max() - g.min() + 1e-9)


def colorer(niveaux, rampe):
    """niveaux 0..1 -> couleurs d'une rampe (aplats de pixel art)."""
    idx = np.clip((niveaux * len(rampe)).astype(int), 0, len(rampe) - 1)
    return np.array(rampe, dtype=np.uint8)[idx]


def normale(hauteur, force=2.0):
    """Normal map (convention OpenGL, Y vers le haut) depuis une carte de hauteur raccordable."""
    dx = (np.roll(hauteur, -1, 1) - np.roll(hauteur, 1, 1)) * force
    dy = (np.roll(hauteur, -1, 0) - np.roll(hauteur, 1, 0)) * force
    n = np.dstack([-dx, dy, np.ones_like(hauteur)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def sol():
    n = 32
    h = 0.6 + 0.25 * bruit(n, 2)
    v = 0.35 + 0.4 * bruit(n, 4) + 0.15 * rng.random((n, n))
    for k in (0, 16):  # joints du carrelage
        h[k, :] = h[:, k] = 0.0
        v[k, :] = v[:, k] = 0.05
    for _ in range(3):  # fissures
        x, y = rng.integers(0, n, 2)
        for _ in range(int(rng.integers(5, 10))):
            x, y = (x + rng.integers(-1, 2)) % n, (y + rng.integers(0, 2)) % n
            h[y, x] = 0.2
            v[y, x] = 0.0
    tache = bruit(n, 8) > 0.7  # crasse
    v[tache] *= 0.6
    rampe = [(18, 21, 24), (30, 35, 39), (42, 49, 53), (56, 64, 68), (72, 80, 82)]
    return Image.fromarray(colorer(v, rampe), "RGB"), normale(h)


def mur():
    n = 32
    h = 0.5 + 0.4 * bruit(n, 2)
    v = 0.3 + 0.5 * bruit(n, 4) + 0.2 * rng.random((n, n))
    h[0, :] = h[:, 0] = 0.1  # joints des panneaux de béton
    v[0, :] = v[:, 0] = 0.0
    img = colorer(v, [(26, 24, 23), (40, 37, 35), (54, 50, 47), (68, 63, 58)])
    for _ in range(4):  # coulures de rouille
        x = int(rng.integers(0, n))
        lg = int(rng.integers(6, 20))
        y0 = int(rng.integers(0, n))
        for i in range(lg):
            img[(y0 + i) % n, x] = (92, 52, 30) if i % 3 else (70, 40, 24)
    return Image.fromarray(img, "RGB"), normale(h, 2.5)


def caisse():
    n = 32
    h = np.full((n, n), 0.7) + 0.1 * bruit(n, 2)
    v = 0.4 + 0.3 * bruit(n, 4)
    h[:2, :] = h[-2:, :] = h[:, :2] = h[:, -2:] = 1.0  # cadre en relief
    h[2, 2:-2] = h[2:-2, 2] = 0.4
    img = colorer(v, [(36, 40, 44), (48, 54, 58), (60, 67, 72)])
    img[:2, :] = img[-2:, :] = img[:, :2] = img[:, -2:] = (78, 86, 90)
    for x, y in ((4, 4), (27, 4), (4, 27), (27, 27)):  # rivets
        img[y, x] = (110, 118, 120)
        h[y, x] = 1.2
    for i in range(10, 22):  # bande de danger
        for j in range(12, 20):
            img[j, i] = (150, 120, 30) if (i + j) // 3 % 2 else (30, 28, 24)
    return Image.fromarray(img, "RGB"), normale(h, 2.0)


if __name__ == "__main__":
    for nom, f in (("sol", sol), ("mur", mur), ("caisse", caisse)):
        alb, nrm = f()
        sauver(alb, f"textures/{nom}.png")
        sauver(nrm, f"textures/{nom}_n.png")
    print("ok")
