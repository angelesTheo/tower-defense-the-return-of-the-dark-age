"""Arbres, buissons, rochers et petites plantes (assets/models/nature/*.glb).

Lancement : python tools/graphismes/nature.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from forge import Modele, base_vers, ecrire, tourner, v3  # noqa: E402

SORTIE = Path(__file__).parents[2] / "assets" / "models" / "nature"
CASES = {"grande": (0, 0), "petite": (0.5, 0), "sapin": (0, 0.5), "fleur": (0.5, 0.5)}


class Feuillage(Modele):
    """Touffes de feuilles : des cartes qui montrent une case de feuilles.png."""

    def __init__(self, seed, centre, rayons):
        super().__init__(seed)
        self.centre, self.rayons = np.array(centre, float), np.array(rayons, float)
        self.ao = []

    def carte(self, p, taille, case="grande", face=None, haut=None, clarte=0.5, ombre=1.0, vent=None, melange=0.5,
              pied=False, normale=None, large=1.0):
        """Carte centrée en p (ou plantée par son bord bas si pied), tournée vers « face »."""
        p = np.array(p, float)
        face = self.r.normal(size=3) if face is None else np.array(face, float)
        b = base_vers(face)
        x, y = b[:, 0], b[:, 2]
        if haut is not None:
            y = np.array(haut, float) - b[:, 1] * np.dot(haut, b[:, 1])
            y /= np.linalg.norm(y) + 1e-9
            x = np.cross(y, b[:, 1])
        else:
            a = self.r.uniform(0, 6.28)
            x, y = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
        d = 0.0 if pied else 0.5
        m = 0.015
        u0, v0 = CASES[case]
        coins = [(-0.5, -d, 0, 1), (0.5, -d, 1, 1), (0.5, 1 - d, 1, 0), (-0.5, 1 - d, 0, 0)]
        pts = np.array([p + x * a * taille * large + y * c * taille for a, c, _, _ in coins])
        uv = [(u0 + 0.5 * (m + (1 - 2 * m) * u), v0 + 0.5 * (m + (1 - 2 * m) * v)) for _, _, u, v in coins]
        q = (pts - self.centre) / self.rayons
        if normale is None:
            n = q / (np.linalg.norm(q, axis=1, keepdims=True) + 1e-6) / self.rayons
            n = n / np.linalg.norm(n, axis=1, keepdims=True)
            c = b[:, 1] if b[:, 1].dot(p - self.centre) > 0 else -b[:, 1]
            n = n * 0.75 + c * 0.35
        else:
            n = np.repeat(np.array(normale, float)[None], 4, 0)
        n = n / np.linalg.norm(n, axis=1, keepdims=True)
        prof = np.clip(np.linalg.norm(q, axis=1), 0, 1.2)
        o = np.clip(0.35 + 0.65 * prof ** 1.4, 0, 1) * np.clip(0.72 + 0.28 * (q[:, 1] + 0.6), 0.5, 1) * ombre
        cl = np.clip(clarte + 0.16 * q[:, 1] + self.r.uniform(-0.10, 0.10), 0, 1)
        w = np.clip(0.25 + 0.75 * prof, 0, 1) if vent is None else np.full(4, vent)
        coul = np.stack([np.full(4, np.clip(melange + self.r.uniform(-0.45, 0.45), 0, 1)), cl, w], 1)
        self.polys.append((pts, np.array(uv), "feuillage_carte", np.ones(3), 0.0, n, coul))
        self.ao.append(np.clip(o, 0, 1))

    def rendre(self, nom):
        return {nom: self.surfaces(lambda m: nom)[nom]}


def branche(m, depart, sens, longueur, rayon, mat, teinte, profondeur, bouts, courbe=0.35, cotes=5, montee=0.25, n=3):
    """Branche qui se divise ; ajoute à « bouts » les extrémités où pousseront les feuilles."""
    pts, rs = [np.array(depart, float)], [rayon]
    d = np.array(sens, float) / np.linalg.norm(sens)
    for i in range(n):
        d = d + m.r.normal(0, courbe / n, 3) + v3(0, montee / n, 0)
        d /= np.linalg.norm(d)
        pts.append(pts[-1] + d * longueur / n)
        rs.append(rayon * (1 - 0.62 * (i + 1) / n))
    if not profondeur:
        rs[-1] = 0.0
    m.tube(pts, rs, cotes, mat, teinte, bouts=False)
    bouts.append((pts[-1], d))
    if len(pts) > 2:
        bouts.append((pts[-2], d))
    if profondeur:
        for k in range(m.r.integers(2, 4)):
            axe = tourner("y", m.r.uniform(0, 6.28)) @ base_vers(d) @ v3(0, 0, 1)
            s = d * 0.75 + axe * m.r.uniform(0.5, 0.95)
            i = m.r.integers(max(1, n - 1), n + 1)
            branche(m, pts[i], s, longueur * m.r.uniform(0.55, 0.75), rs[i] * 0.85 + 0.002, mat, teinte, profondeur - 1,
                    bouts, courbe, max(3, cotes - 1), montee, max(2, n - 1))


def feuillu(seed, h=1.55, large=0.5, plein=1.0, case="grande", mat="ecorce", teinte=(1, 1, 1), r=0.055, taille=0.36,
            debut=0.36, touffes=46, pousses=4, tiges=1):
    """Arbre à feuilles : tronc visible, branches, couronne de touffes anguleuses."""
    m = Modele(seed)
    centre = v3(0, h * (debut + (1 - debut) * 0.55), 0)
    ray = v3(large * h * 0.62, h * (1 - debut) * 0.52, large * h * 0.62)
    f = Feuillage(seed + 1, centre, ray)
    bouts = []
    for t in range(tiges):
        a0 = m.r.uniform(0, 6.28)
        pied = v3(np.cos(a0), 0, np.sin(a0)) * (0.05 * h if tiges > 1 else 0)
        pen = v3(np.cos(a0), 0, np.sin(a0)) * (0.16 if tiges > 1 else 0.05)
        pts = [pied - v3(0, 0.05, 0), pied + v3(0, 0.02, 0)]
        rs = [r * 1.7, r * 1.25]
        d = v3(0, 1, 0) + pen
        haut = h * (debut + 0.22)
        for i in range(4):
            d = d + m.r.normal(0, 0.07, 3)
            d /= np.linalg.norm(d)
            pts.append(pts[-1] + d * haut / 4)
            rs.append(r * (1.05 - 0.16 * i))
        m.tube(pts, rs, 6, mat, teinte, bouts=False)
        for k in range(pousses):
            a = a0 + k * 2 * np.pi / pousses + m.r.uniform(-0.4, 0.4)
            i = m.r.integers(3, 6)
            s = v3(np.cos(a), m.r.uniform(0.5, 1.0), np.sin(a))
            branche(m, pts[i], s, h * m.r.uniform(0.24, 0.34) * (0.6 + large), rs[i] * 0.7, mat, teinte, 1, bouts)
        branche(m, pts[-1], d, h * 0.3, rs[-1] * 0.9, mat, teinte, 1, bouts)
    # Touffes : aux bouts des branches, puis réparties sur la couronne pour boucher les trous.
    lieux = [p for p, _ in bouts]
    k = np.arange(touffes) + 0.5
    phi = np.arccos(1 - 1.82 * k / touffes)
    th = np.pi * (1 + 5 ** 0.5) * k + m.r.uniform(0, 6)
    for a, b in zip(phi, th):
        q = v3(np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)) * m.r.uniform(0.55, 0.98)
        lieux.append(centre + q * ray * (0.9 + 0.2 * m.r.uniform()))
    for p in lieux:
        t = taille * h / 1.55 * m.r.uniform(0.8, 1.2)
        out = (p - centre) / ray
        for j in range(2 if m.r.uniform() < 0.55 * plein else 1):
            face = out * 0.8 + m.r.normal(0, 0.75, 3) + v3(0, 0.45, 0.1)
            f.carte(p + m.r.normal(0, 0.03, 3), t, case, face)
    return m, f


def sapin(seed, h=1.9, etages=11, large=0.42, par=8, teinte=(0.8, 0.72, 0.66)):
    m = Modele(seed)
    f = Feuillage(seed + 1, v3(0, h * 0.45, 0), v3(large, h * 0.62, large))
    m.tube([v3(0, -0.05, 0), v3(0, h * 0.5, 0), v3(m.r.uniform(-0.03, 0.03), h * 0.97, 0)], [0.055, 0.032, 0.0], 6, "ecorce",
           teinte, bouts=False)
    for e in range(etages):
        k = e / (etages - 1)
        y = h * (0.16 + 0.76 * k ** 0.92)
        lg = large * h / 1.9 * ((1 - k) ** 0.85 * 1.0 + 0.16) * m.r.uniform(0.9, 1.1)
        n = max(4, int(par * (1 - 0.45 * k)))
        for i in range(n):
            a = (i + 0.5 * (e % 2) + m.r.uniform(-0.2, 0.2)) * 2 * np.pi / n
            d = v3(np.cos(a), -0.42 + 0.35 * k + m.r.uniform(-0.1, 0.1), np.sin(a))
            d /= np.linalg.norm(d)
            cote = v3(-np.sin(a), 0, np.cos(a))
            face = np.cross(d, cote)
            if face[1] < 0:
                face = -face
            nor = v3(np.cos(a) * 0.62, 0.62, np.sin(a) * 0.62)
            f.carte(v3(0, y, 0) + d * 0.02, lg, "sapin", face, haut=d, clarte=0.34 + 0.34 * k, pied=True, normale=nor,
                    ombre=0.72 + 0.28 * k, vent=0.25 + 0.5 * k, large=0.92)
    for i in range(3):
        a = i * np.pi / 3
        f.carte(v3(0, h * 0.86, 0), h * 0.17, "sapin", v3(np.cos(a), 0, np.sin(a)), haut=v3(0, 1, 0), clarte=0.8, pied=True,
                normale=v3(0, 1, 0), vent=0.8, large=0.55)
    return m, f


def mort(seed, h=1.35, teinte=(0.62, 0.58, 0.58), r=0.055):
    m = Modele(seed)
    d = v3(m.r.uniform(-0.15, 0.15), 1, m.r.uniform(-0.15, 0.15))
    pts, rs = [v3(0, -0.05, 0), v3(0, 0.03, 0)], [r * 1.8, r * 1.2]
    for i in range(4):
        d = d + m.r.normal(0, 0.16, 3)
        d[1] = max(d[1], 0.7)
        d /= np.linalg.norm(d)
        pts.append(pts[-1] + d * h * 0.14)
        rs.append(r * (1.0 - 0.17 * i))
    m.tube(pts, rs, 6, "ecorce", teinte, bouts=False)
    bouts = []
    for k in range(6):
        a = k * 2.4 + m.r.uniform(-0.4, 0.4)
        i = m.r.integers(2, 6)
        branche(m, pts[i], v3(np.cos(a), m.r.uniform(0.4, 1.1), np.sin(a)), h * m.r.uniform(0.26, 0.4), rs[i] * 0.7, "ecorce",
                teinte, 2, bouts, courbe=0.75, cotes=4)
    branche(m, pts[-1], d, h * 0.34, rs[-1], "ecorce", teinte, 2, bouts, courbe=0.7, cotes=4)
    return m, None


def saule(seed, h=1.35):
    m, f = feuillu(seed, h, large=0.62, case="petite", touffes=30, taille=0.34, debut=0.34, teinte=(0.8, 0.85, 0.7), r=0.075)
    for k in range(30):
        a = k * 2.39996
        q = v3(np.cos(a), 0, np.sin(a)) * h * m.r.uniform(0.26, 0.42)
        y = h * m.r.uniform(0.62, 0.86)
        lg = h * m.r.uniform(0.34, 0.55)
        f.carte(q + v3(0, y - lg, 0), lg, "sapin", v3(np.cos(a), 0.15, np.sin(a)), haut=v3(0, 1, 0), clarte=0.42, pied=True,
                normale=v3(np.cos(a), 0.5, np.sin(a)), large=0.42, vent=1.0)
    return m, f


def cypres(seed, h=1.8):
    m = Modele(seed)
    m.tube([v3(0, -0.05, 0), v3(0, h * 0.6, 0)], [0.04, 0.02], 5, "ecorce", bouts=False)
    f = Feuillage(seed + 1, v3(0, h * 0.5, 0), v3(0.19, h * 0.52, 0.19))
    n = 46
    for k in range(n):
        t = (k + 0.5) / n
        a = k * 2.39996
        r = 0.155 * np.sin(np.pi * np.clip(t * 0.93 + 0.07, 0, 1)) ** 0.7
        p = v3(np.cos(a) * r, h * (0.09 + 0.88 * t), np.sin(a) * r)
        f.carte(p, 0.27, "petite", v3(np.cos(a), 0.4, np.sin(a)) + m.r.normal(0, 0.25, 3), clarte=0.36 + 0.2 * t, vent=t * 0.7)
    return m, f


def pin(seed, h=1.7):
    """Pin parasol : long tronc penché, couronne plate."""
    m = Modele(seed)
    a0 = m.r.uniform(0, 6.28)
    pen = v3(np.cos(a0), 0, np.sin(a0)) * 0.16
    pts = [v3(0, -0.05, 0), v3(0, 0.03, 0), pen * 0.4 + v3(0, h * 0.3, 0), pen * 1.1 + v3(0, h * 0.62, 0)]
    m.tube(pts, [0.075, 0.055, 0.045, 0.036], 6, "ecorce", (1.15, 0.95, 0.82), bouts=False)
    c = pts[-1] + v3(0, h * 0.2, 0)
    ray = v3(0.52, 0.2, 0.52)
    f = Feuillage(seed + 1, c - v3(0, 0.12, 0), v3(0.56, 0.32, 0.56))
    bouts = []
    for k in range(6):
        a = k * 2 * np.pi / 6 + m.r.uniform(-0.3, 0.3)
        branche(m, pts[-1], v3(np.cos(a), 0.62, np.sin(a)), 0.42, 0.026, "ecorce", (1.1, 0.95, 0.82), 1, bouts, montee=0.0)
    for k in range(46):
        r, a = np.sqrt((k + 0.5) / 46), k * 2.39996
        p = c + v3(np.cos(a) * r, (1 - r * r) * 0.8 - 0.25, np.sin(a) * r) * ray
        f.carte(p, m.r.uniform(0.26, 0.36), "petite", v3(np.cos(a) * r, 1.1, np.sin(a) * r) + m.r.normal(0, 0.45, 3),
                clarte=0.5)
    return m, f


def buisson(seed, taille=0.42, case="petite", n=15, haut=0.62):
    f = Feuillage(seed, v3(0, taille * 0.12, 0), v3(taille * 0.62, taille * haut, taille * 0.62))
    for k in range(n):
        t = (k + 0.5) / n
        a = k * 2.39996
        r = np.sqrt(1 - t * t) * 0.48 * taille
        p = v3(np.cos(a) * r, t * taille * haut * 0.72 + taille * 0.1, np.sin(a) * r)
        f.carte(p, taille * f.r.uniform(0.55, 0.78), case, v3(np.cos(a), 0.9, np.sin(a)) + f.r.normal(0, 0.45, 3), clarte=0.44,
                vent=0.35)
    return None, f


def rocher(seed, taille=(0.4, 0.3, 0.34), n=2, mat="roc", teinte=(1.0, 0.98, 0.94), jeu=0.13, coupe=5):
    """Bloc facetté, aplati par quelques coupes nettes."""
    m = Modele(seed)
    m.boule((0, 0, 0), 1.0, mat, teinte, n=n, jeu=jeu, lisse=False)
    plans = []
    for k in range(coupe + 3):
        a = m.r.uniform(0, 6.28)
        d = v3(np.cos(a), m.r.uniform(-0.1, 0.9), np.sin(a))
        plans.append((d / np.linalg.norm(d), m.r.uniform(0.62, 0.85)))

    def tailler(p):
        q = p.copy()
        for d, s in plans:
            e = q @ d - s
            q = q - np.outer(np.clip(e, 0, None), d)
        q[:, 1] = np.maximum(q[:, 1], -0.35)
        return q * np.array(taille)
    m.deformer(tailler)
    # Textures refaites après la taille.
    polys, m.polys = m.polys, []
    for p, _, mm, t, *_ in polys:
        m.poly(p, mm, t * m.r.uniform(0.94, 1.06), dec=(0.3, 0.7))
    return m, None


def rochers(seed, blocs):
    m = Modele(seed)
    for i, (x, z, t) in enumerate(blocs):
        b, _ = rocher(seed * 10 + i, (t, t * 0.78, t * 0.88), n=1 if t < 0.2 else 2)
        m.ajouter(b, (x, t * 0.12, z), tourner("y", m.r.uniform(0, 6.28)))
    return m, None


def souche(seed=1, r=0.11, h=0.14):
    m = Modele(seed)
    m.tube([v3(0, -0.03, 0), v3(0, 0.03, 0), v3(0, h, 0)], [r * 1.35, r * 1.05, r], 9, "ecorce", bouts=True, mat_bout="bout",
           fond=False)
    for k in range(4):
        a = k * 1.6 + m.r.uniform(-0.3, 0.3)
        m.tube([v3(np.cos(a) * r * 0.7, 0.05, np.sin(a) * r * 0.7), v3(np.cos(a) * r * 1.9, -0.02, np.sin(a) * r * 1.9)],
               [r * 0.4, r * 0.12], 4, "ecorce", bouts=False)
    return m, None


def tronc_couche(seed=1, lg=0.75, r=0.075):
    m = Modele(seed)
    m.tube([v3(-lg / 2, r * 0.9, 0), v3(0, r * 0.85, 0.02), v3(lg / 2, r * 0.8, 0)], [r, r * 0.95, r * 0.8], 8, "ecorce", fond=True)
    m.tube([v3(lg * 0.1, r, 0), v3(lg * 0.2, r * 2.6, 0.06)], [r * 0.35, r * 0.2], 5, "ecorce")
    return m, None


def cristal(seed=1, n=5, h=0.55, teinte=(1.05, 0.5, 1.5), lueur=0.55):
    m = Modele(seed)
    for k in range(n):
        a = k * 2.4
        d = v3(np.cos(a) * 0.45 * (k > 0), 1, np.sin(a) * 0.45 * (k > 0))
        d /= np.linalg.norm(d)
        lg = h * (1.0 if k == 0 else m.r.uniform(0.4, 0.75))
        r = 0.075 * (1.0 if k == 0 else 0.7)
        p = v3(np.cos(a), 0, np.sin(a)) * 0.08 * (k > 0)
        m.tube([p - d * 0.05, p + d * lg * 0.72, p + d * lg], [r, r * 0.9, 0], 6, "uni", m.nuance(teinte, 0.12), bouts=False,
               lisse=False, lueur=lueur)
    b, _ = rocher(seed + 5, (0.16, 0.08, 0.15), n=1, teinte=(0.55, 0.5, 0.62))
    m.ajouter(b, (0.02, 0.0, 0.03))
    return m, None


def roseaux(seed=1):
    m = Modele(seed)
    for k in range(11):
        a, r = k * 2.4, 0.02 + 0.13 * m.r.uniform()
        p = v3(np.cos(a) * r, 0, np.sin(a) * r)
        h = m.r.uniform(0.26, 0.46)
        d = v3(m.r.uniform(-0.12, 0.12), 1, m.r.uniform(-0.12, 0.12))
        m.tube([p, p + d * h], [0.006, 0.004], 3, "uni", (0.50, 0.58, 0.26), bouts=False)
        if k % 3:
            m.tube([p + d * h * 0.82, p + d * h * 0.84, p + d * h, p + d * h * 1.02], [0.006, 0.016, 0.016, 0.004], 5, "uni",
                   (0.42, 0.24, 0.13), bouts=False)
        else:
            q = p + d * h * 0.5
            t = v3(np.cos(a), 0, np.sin(a))
            m.poly([p - t * 0.012, p + t * 0.012, q + t * 0.12 + v3(0, 0.05, 0)], "uni", (0.46, 0.60, 0.24))
            m.poly([p + t * 0.012, p - t * 0.012, q + t * 0.12 + v3(0, 0.05, 0)], "uni", (0.46, 0.60, 0.24))
    return m, None


def champignons(seed=1):
    m = Modele(seed)
    for k in range(5):
        a = k * 2.4
        p = v3(np.cos(a) * 0.05 * k ** 0.7, 0, np.sin(a) * 0.05 * k ** 0.7)
        s = m.r.uniform(0.7, 1.2)
        m.tube([p, p + v3(0, 0.05 * s, 0)], [0.012 * s, 0.009 * s], 5, "uni", (1.12, 1.06, 0.94), bouts=False)
        m.cone(p + v3(0, 0.045 * s, 0), 0.032 * s, 0.036 * s, 7, "uni", (0.95, 0.30, 0.20), r_haut=0.008, lisse=True)
    return m, None


MODELES = {
    "chene_1": lambda: feuillu(3, 1.6, 0.56), "chene_2": lambda: feuillu(17, 1.4, 0.62, touffes=42),
    "chene_3": lambda: feuillu(29, 1.75, 0.48, touffes=50),
    "bouleau_1": lambda: feuillu(41, 1.75, 0.38, case="petite", mat="bouleau", r=0.034, taille=0.33, debut=0.4, touffes=40),
    "bouleau_2": lambda: feuillu(53, 1.6, 0.44, case="petite", mat="bouleau", r=0.028, taille=0.31, debut=0.38, touffes=40,
                                 tiges=2, pousses=3),
    "pommier_1": lambda: feuillu(61, 1.05, 0.66, case="petite", r=0.045, taille=0.3, debut=0.34, touffes=34),
    "fleuri_1": lambda: feuillu(67, 1.1, 0.66, case="fleur", r=0.045, taille=0.32, debut=0.34, touffes=34),
    "sapin_1": lambda: sapin(3), "sapin_2": lambda: sapin(11, 1.6, 10, 0.44), "sapin_3": lambda: sapin(19, 2.15, 12, 0.38),
    "mort_1": lambda: mort(5), "mort_2": lambda: mort(13, 1.15), "mort_3": lambda: mort(27, 1.5),
    "saule_1": lambda: saule(7), "saule_2": lambda: saule(23, 1.2),
    "cypres_1": lambda: cypres(9), "cypres_2": lambda: cypres(31, 1.5),
    "pin_1": lambda: pin(15), "pin_2": lambda: pin(37, 1.45),
    "buisson_1": lambda: buisson(3), "buisson_2": lambda: buisson(8, 0.36, "grande", 12), "buisson_3": lambda: buisson(12, 0.4, "fleur"),
    "rocher_1": lambda: rocher(2, (0.30, 0.22, 0.26)), "rocher_2": lambda: rocher(9, (0.42, 0.34, 0.36)),
    "rocher_3": lambda: rochers(4, [(0, 0, 0.3), (0.32, 0.16, 0.18), (-0.24, 0.22, 0.13)]),
    "cailloux_1": lambda: rochers(6, [(0, 0, 0.085), (0.13, 0.05, 0.06), (-0.08, 0.12, 0.045), (0.05, -0.12, 0.04)]),
    "cailloux_2": lambda: rochers(8, [(0, 0, 0.12), (-0.14, 0.06, 0.06), (0.1, 0.13, 0.05)]),
    "souche_1": lambda: souche(), "tronc_1": lambda: tronc_couche(), "cristal_1": lambda: cristal(),
    "cristal_2": lambda: cristal(4, 3, 0.36), "roseaux_1": lambda: roseaux(1), "roseaux_2": lambda: roseaux(5),
    "champignons_1": lambda: champignons(),
}


def materiau_feuilles(nom):
    if nom.startswith(("sapin",)):
        return "resineux"
    return "fleuri" if nom in ("fleuri_1", "buisson_3") else "feuillage"


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    for nom in sys.argv[1:] or MODELES:
        m, f = MODELES[nom]()
        s = {}
        if m is not None:
            m.subdiviser(0.4)
            m.ombrer(24, 0.5)
            s.update(m.surfaces())
        if f is not None:
            s.update(f.rendre(materiau_feuilles(nom)))
        ecrire(SORTIE / f"{nom}.glb", s, nom)
        print(nom, sum(len(i) // 3 for _, i in s.values()), "triangles")


if __name__ == "__main__":
    main()
