"""Graphismes provisoires de l'étape 1 : textures 32x32 (+ normal maps) et sprites 48x64.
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


CONTOUR = (14, 12, 16, 255)


def contour(img):
    a = np.array(img)
    plein = a[:, :, 3] > 0
    autour = np.zeros_like(plein)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        autour |= np.roll(np.roll(plein, dy, 0), dx, 1)
    a[autour & ~plein] = CONTOUR
    return Image.fromarray(a, "RGBA")


def heros():
    im = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Bras arrière muté (veines violettes)
    d.rectangle((15, 26, 18, 40), (58, 50, 44))
    for y in (28, 31, 35, 38):
        d.point((16 + y % 2, y), (180, 108, 255))
    # Jambes et bottes
    d.rectangle((19, 46, 22, 59), (43, 42, 51))
    d.rectangle((25, 46, 28, 59), (38, 37, 46))
    d.rectangle((18, 59, 23, 63), (28, 26, 31))
    d.rectangle((25, 59, 30, 63), (28, 26, 31))
    # Manteau
    d.polygon([(17, 24), (31, 24), (33, 50), (15, 50)], (74, 63, 53))
    d.polygon([(17, 24), (21, 24), (19, 50), (15, 50)], (58, 49, 41))
    d.rectangle((17, 38, 31, 40), (42, 36, 32))
    # Tête et capuche
    d.ellipse((17, 7, 31, 23), (58, 51, 44))
    d.rectangle((24, 12, 29, 20), (201, 168, 136))
    d.point((27, 15), (20, 20, 22))
    # Bras avant, main
    d.rectangle((27, 27, 31, 36), (74, 63, 53))
    d.rectangle((30, 35, 32, 38), (201, 168, 136))
    # Épée
    d.line((32, 37, 45, 12), (200, 204, 210), 2)
    d.line((33, 35, 45, 13), (235, 238, 242), 1)
    d.line((28, 35, 34, 40), (138, 109, 59), 2)
    return contour(im)


def mutant():
    im = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((16, 48, 20, 62), (90, 76, 64))  # jambes fléchies
    d.rectangle((26, 50, 30, 62), (107, 90, 78))
    d.rectangle((14, 60, 21, 63), (70, 58, 50))
    d.rectangle((26, 60, 33, 63), (70, 58, 50))
    d.ellipse((10, 22, 34, 52), (138, 122, 98))  # torse voûté
    d.ellipse((10, 22, 22, 50), (112, 98, 80))
    d.ellipse((27, 24, 40, 37), (154, 135, 106))  # tête en avant
    d.rectangle((33, 33, 40, 36), (120, 100, 80))  # mâchoire
    d.point((37, 28), (157, 255, 106))
    d.point((36, 28), (157, 255, 106))
    for x, y, r in ((15, 27, 2), (20, 24, 2), (13, 35, 1), (18, 31, 1)):  # pustules
        d.ellipse((x - r, y - r, x + r, y + r), (124, 255, 79))
        d.point((x, y), (210, 255, 180))
    d.line((28, 36, 39, 46), (122, 106, 85), 5)  # bras-griffe
    for a, b in (((39, 46), (46, 53)), ((40, 44), (47, 48)), ((38, 48), (42, 56))):
        d.line(a + b, (232, 220, 192), 1)
    return contour(im)


if __name__ == "__main__":
    for nom, f in (("sol", sol), ("mur", mur), ("caisse", caisse)):
        alb, nrm = f()
        sauver(alb, f"textures/{nom}.png")
        sauver(nrm, f"textures/{nom}_n.png")
    sauver(heros(), "sprites/heros.png", mip=False)
    sauver(mutant(), "sprites/mutant.png", mip=False)
    print("ok")
