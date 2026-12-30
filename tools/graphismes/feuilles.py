"""Peint la planche des feuillages (assets/matieres/feuilles.png) : quatre touffes découpées.

  0 : grandes feuilles dentelées (chêne, érable)   1 : petites feuilles (bouleau, buissons)
  2 : rameau de sapin                               3 : fleurs et petites feuilles

Les couleurs sont claires et presque grises : le jeu les teinte selon l'arbre et la saison.
Lancement : python tools/graphismes/feuilles.py [dossier de sortie]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CASE = 512
S = 3  # suréchantillonnage
T = CASE * S


class Toile:
    def __init__(self):
        self.c = np.zeros((T, T, 3))
        self.a = np.zeros((T, T))

    def feuille(self, x, y, angle, longueur, largeur, ton, dents=0, creux=0.0, teinte=(1.0, 1.0, 1.0)):
        """Feuille pointue dont la base est en (x, y) ; dents : nombre de lobes ; angle 0 = vers la droite."""
        m = int(longueur * 1.1) + 4
        x0, y0 = int(x - m), int(y - m)
        ys, xs = np.mgrid[y0:y0 + 2 * m, x0:x0 + 2 * m]
        ok = (ys >= 0) & (ys < T) & (xs >= 0) & (xs < T)
        u = ((xs - x) * np.cos(angle) + (ys - y) * np.sin(angle)) / longueur
        v = (-(xs - x) * np.sin(angle) + (ys - y) * np.cos(angle)) / largeur
        prof = np.clip(np.sin(np.pi * np.clip(u, 0, 1) ** 0.75), 0, 1)
        if dents:
            prof = prof * (1 - creux + creux * np.abs(np.sin(u * np.pi * dents)) ** 0.6)
        inside = ok & (u > 0) & (u < 1) & (np.abs(v) < prof)
        # Une moitié éclairée, l'autre dans l'ombre, nervure claire : la feuille paraît pliée.
        k = ton * np.where(v < 0, 1.08, 0.84) * (0.86 + 0.24 * u)
        k = np.where(np.abs(v) < 0.07, k * 1.18, k)
        yy, xx = ys[inside], xs[inside]
        self.c[yy, xx] = np.clip(k[inside][:, None] * np.array(teinte), 0, 1)
        self.a[yy, xx] = 1

    def trait(self, x0, y0, x1, y1, e, couleur):
        n = int(np.hypot(x1 - x0, y1 - y0)) + 2
        for t in np.linspace(0, 1, n):
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            r = max(1, int(e * (1 - 0.6 * t)))
            ya, yb, xa, xb = int(y - r), int(y + r + 1), int(x - r), int(x + r + 1)
            self.c[max(ya, 0):yb, max(xa, 0):xb] = couleur
            self.a[max(ya, 0):yb, max(xa, 0):xb] = 1

    def rendre(self):
        # On étale la couleur hors des feuilles pour éviter les bords sombres.
        i = ndi.distance_transform_edt(self.a < 0.5, return_distances=False, return_indices=True)
        c = self.c[i[0], i[1]]
        im = np.concatenate([c, self.a[..., None]], -1)
        return im.reshape(CASE, S, CASE, S, 4).mean((1, 3))


def grandes(seed=1):
    r = np.random.default_rng(seed)
    t = Toile()
    c = T / 2
    for k in range(7):
        a = r.uniform(0, 2 * np.pi)
        t.trait(c, c, c + np.cos(a) * T * 0.3, c + np.sin(a) * T * 0.3, 7, (0.36, 0.28, 0.2))
    n = 40
    for k in range(n):
        # Du bord vers le centre : les feuilles claires finissent au-dessus.
        d = (1 - k / n) ** 0.7 * 0.27 * T
        a = k * 2.39996 + r.uniform(-0.3, 0.3)
        lg = r.uniform(0.17, 0.235) * T
        ton = 0.56 + 0.4 * (k / n) + r.uniform(-0.08, 0.08)
        t.feuille(c + np.cos(a) * d, c + np.sin(a) * d, a + r.uniform(-0.6, 0.6), lg, lg * r.uniform(0.3, 0.4),
                  ton, dents=3, creux=0.42)
    return t.rendre()


def petites(seed=2):
    r = np.random.default_rng(seed)
    t = Toile()
    c = T / 2
    for k in range(6):
        a = k * np.pi / 3 + r.uniform(-0.3, 0.3)
        x1, y1 = c + np.cos(a) * T * 0.38, c + np.sin(a) * T * 0.38
        t.trait(c, c, x1, y1, 5, (0.36, 0.28, 0.2))
    n = 110
    for k in range(n):
        d = np.sqrt(1 - k / n) * 0.40 * T * r.uniform(0.8, 1.0)
        a = k * 2.39996 + r.uniform(-0.2, 0.2)
        lg = r.uniform(0.09, 0.125) * T
        ton = 0.54 + 0.42 * (k / n) + r.uniform(-0.1, 0.1)
        t.feuille(c + np.cos(a) * d, c + np.sin(a) * d, a + r.uniform(-1.0, 1.0), lg, lg * r.uniform(0.32, 0.42), ton)
    return t.rendre()


def sapin(seed=3):
    # Rameau vu de dessus : la tige part du bas de la case et monte ; aiguilles en éventail.
    r = np.random.default_rng(seed)
    t = Toile()
    cx = T / 2
    t.trait(cx, T * 0.99, cx, T * 0.08, 9, (0.34, 0.25, 0.17))
    rameaux = []
    for k in range(17):
        f = k / 16
        y = T * (0.95 - 0.82 * f)
        lg = T * (0.46 * (1 - f) ** 0.8 + 0.07) * r.uniform(0.86, 1.06)
        for s in (-1, 1):
            rameaux.append((y, s, lg, f))
    for y, s, lg, f in rameaux:
        a = -np.pi / 2 + s * r.uniform(0.95, 1.12)
        x1, y1 = cx + np.cos(a) * lg, y + np.sin(a) * lg
        ton = 0.6 + 0.3 * f + r.uniform(-0.08, 0.08)
        t.feuille(cx, y, a, lg, T * 0.036, ton, dents=9, creux=0.55)
        for q in np.linspace(0.15, 0.95, 8):
            px, py = cx + (x1 - cx) * q, y + (y1 - y) * q
            for z in (-1, 1):
                t.feuille(px, py, a + z * 0.75, T * 0.05, T * 0.011, ton * r.uniform(0.85, 1.12))
    t.feuille(cx, T * 0.2, -np.pi / 2, T * 0.18, T * 0.035, 0.95, dents=5, creux=0.5)
    return t.rendre()


def fleurs(seed=4):
    r = np.random.default_rng(seed)
    t = Toile()
    c = T / 2
    n = 80
    for k in range(n):
        d = np.sqrt(1 - k / n) * 0.40 * T * r.uniform(0.8, 1.0)
        a = k * 2.39996
        x, y = c + np.cos(a) * d, c + np.sin(a) * d
        if k % 5 < 2:
            lg = r.uniform(0.09, 0.12) * T
            t.feuille(x, y, a + r.uniform(-1, 1), lg, lg * 0.36, 0.5 + 0.3 * k / n, teinte=(0.62, 0.86, 0.45))
        else:
            ton = r.uniform(0.86, 1.0)
            p = r.uniform(0, 6.28)
            lg = r.uniform(0.04, 0.052) * T
            for q in range(5):
                t.feuille(x, y, p + q * 2 * np.pi / 5, lg, lg * 0.5, ton, teinte=(1.0, 0.94, 0.96))
            t.trait(x - 3, y, x + 3, y, 7, (0.98, 0.86, 0.5))
    return t.rendre()


def main():
    sortie = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parents[2] / "assets" / "matieres"
    haut = np.concatenate([grandes(), petites()], 1)
    bas = np.concatenate([sapin(), fleurs()], 1)
    im = np.concatenate([haut, bas], 0)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(sortie / "feuilles.png", optimize=True)


if __name__ == "__main__":
    main()
