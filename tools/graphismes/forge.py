"""Forge : construit des modèles 3D low-poly en Python et les enregistre en .glb pour Godot.

Un modèle est une soupe de polygones plats. Chaque polygone porte sa matière (une case de la
planche peinte par matieres.py), sa teinte et ses coordonnées de texture en mètres. À la fin,
`ombrer` calcule les creux sombres (occlusion ambiante) et `ecrire` produit le fichier.

Repère : x vers la droite, y vers le haut, z vers la caméra (comme Godot). Unité : le mètre,
une case du jeu mesure 1 m.
"""
import json
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from matieres import NOMS

# Taille réelle (mètres) couverte par une répétition de chaque texture.
ECHELLE = {"uni": 0.6, "planches": 0.62, "rondin": 0.5, "bout": 0.2, "pierre": 0.78, "moellon": 0.8, "brique": 0.62,
           "torchis": 0.7, "chaume": 0.6, "bardeau": 0.6, "tuile": 0.56, "dalle": 0.9, "roc": 0.9, "ecorce": 0.35,
           "bouleau": 0.4, "tissu": 0.7, "fer": 0.5, "foin": 0.4, "feuillage": 0.5, "terre": 0.9, "herbe": 1.6,
           "strates": 1.4, "neige": 1.6, "gravier": 0.8, "cendre": 1.6}


def v3(*a):
    return np.array(a, float)


def tourner(axe, angle):
    """Matrice de rotation autour de 'x', 'y', 'z' ou d'un vecteur (angle en radians)."""
    if isinstance(axe, str):
        axe = {"x": v3(1, 0, 0), "y": v3(0, 1, 0), "z": v3(0, 0, 1)}[axe]
    a = np.array(axe, float) / np.linalg.norm(axe)
    c, s = np.cos(angle), np.sin(angle)
    x, y, z = a
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def base_vers(d):
    """Repère orthonormé dont l'axe y suit la direction d."""
    y = np.array(d, float) / np.linalg.norm(d)
    ref = v3(0, 0, 1) if abs(y[2]) < 0.9 else v3(1, 0, 0)
    x = np.cross(y, ref)
    x /= np.linalg.norm(x)
    z = np.cross(x, y)
    return np.stack([x, y, z], 1)


class Modele:
    def __init__(self, seed=1):
        self.r = np.random.default_rng(seed)
        self.polys = []  # (points [n,3], uv [n,2], matière, teinte [3], lueur, normales ou None, extra)

    # -- Briques de base -------------------------------------------------------

    def poly(self, pts, mat="uni", teinte=(1, 1, 1), uv=None, lueur=0.0, u=None, v=None, dec=(0, 0), normales=None,
             couleurs=None):
        """Polygone plat (sens antihoraire vu de l'extérieur). u, v : axes de la texture dans l'espace."""
        p = np.array(pts, float)
        if len(p) < 3:
            return
        if uv is None:
            n = np.cross(p[1] - p[0], p[2] - p[0])
            ln = np.linalg.norm(n)
            if ln < 1e-12:
                n = np.cross(p[1] - p[0], p[-1] - p[0])
                ln = np.linalg.norm(n)
                if ln < 1e-12:
                    return
            n = n / ln
            if v is None:
                v = v3(0, 1, 0) if abs(n[1]) < 0.85 else v3(0, 0, -1)
            v = np.array(v, float)
            v = v - n * v.dot(n)
            v = v / (np.linalg.norm(v) + 1e-12)
            uu = np.cross(v, n) if u is None else np.array(u, float)
            e = ECHELLE[mat]
            uv = np.stack([p @ uu / e + dec[0], -(p @ v) / e + dec[1]], 1)
        self.polys.append((p, np.array(uv, float), mat, np.array(teinte, float), lueur, normales, couleurs))

    def hasard(self, a=0.0, b=1.0):
        return self.r.uniform(a, b)

    def nuance(self, teinte=(1, 1, 1), force=0.08):
        """Teinte légèrement variée d'une pièce à l'autre."""
        k = 1 + self.r.uniform(-force, force)
        return np.array(teinte, float) * k * (1 + self.r.uniform(-force, force, 3) * 0.35)

    def hexa(self, c, mat, teinte=(1, 1, 1), sens=None, lueur=0.0, faces="abcdef", dec=None, mats=None):
        """Hexaèdre donné par ses 8 coins (bas : 0-3 antihoraire vu de dessus, haut : 4-7)."""
        c = np.array(c, float)
        f = {"a": (0, 1, 5, 4), "b": (1, 2, 6, 5), "c": (2, 3, 7, 6), "d": (3, 0, 4, 7), "e": (4, 5, 6, 7), "f": (3, 2, 1, 0)}
        dec = self.r.uniform(0, 1, 2) if dec is None else dec
        for k in faces:
            m = (mats or {}).get(k, mat)
            self.poly(c[list(f[k])], m, teinte, v=sens, dec=dec, lueur=lueur)

    def boite(self, centre, taille, mat="uni", teinte=(1, 1, 1), rot=None, sens=None, biseau=0.0, jeu=0.0, faces="abcdef",
              lueur=0.0, dec=None, bouts=None, evase=0.0):
        """Boîte. sens : axe du fil du bois ('x','y','z'). biseau : arêtes abattues, plus claires.
        jeu : irrégularité des coins. bouts : matière des deux faces perpendiculaires au fil. evase : base élargie."""
        hx, hy, hz = np.array(taille, float) / 2
        rot = np.eye(3) if rot is None else rot
        centre = np.array(centre, float)
        dec = self.r.uniform(0, 1, 2) if dec is None else np.array(dec, float)
        axe = None if sens is None else rot @ {"x": v3(1, 0, 0), "y": v3(0, 1, 0), "z": v3(0, 0, 1)}[sens]
        signes = [(-1, -1, 1), (1, -1, 1), (1, -1, -1), (-1, -1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)]
        coins = np.array([[sx * (hx + (evase if sy < 0 else 0)), sy * hy, sz * (hz + (evase if sy < 0 else 0))]
                          for sx, sy, sz in signes])
        if jeu:
            coins = coins + self.r.uniform(-jeu, jeu, coins.shape)
        noms = {"a": (0, 0, 1), "b": (1, 0, 0), "c": (0, 0, -1), "d": (-1, 0, 0), "e": (0, 1, 0), "f": (0, -1, 0)}
        idx = {"a": (0, 1, 5, 4), "b": (1, 2, 6, 5), "c": (2, 3, 7, 6), "d": (3, 0, 4, 7), "e": (4, 5, 6, 7),
               "f": (3, 2, 1, 0)}
        mondial = lambda q: q @ rot.T + centre  # noqa: E731
        if not biseau:
            for k in faces:
                m = mat
                if bouts and sens and abs(noms[k]["xyz".index(sens)]) == 1:
                    self.bout(mondial(coins[list(idx[k])]), bouts, teinte)
                    continue
                self.poly(mondial(coins[list(idx[k])]), m, teinte, v=axe, dec=dec, lueur=lueur)
            return
        b = min(biseau, 0.49 * min(2 * hx, 2 * hy, 2 * hz))
        retrait = {}
        for k in "abcdef":
            n = np.array(noms[k], float)
            pts = []
            for i in idx[k]:
                s = np.array(signes[i], float)
                pts.append(coins[i] - b * s * (1 - np.abs(n)))
            retrait[k] = np.array(pts)
            if k in faces:
                if bouts and sens and abs(noms[k]["xyz".index(sens)]) == 1:
                    self.bout(mondial(retrait[k]), bouts, teinte)
                else:
                    self.poly(mondial(retrait[k]), mat, teinte, v=axe, dec=dec, lueur=lueur)
        clair = np.array(teinte, float) * 1.16
        # Arêtes : un quadrilatère entre deux faces voisines ; coins : un triangle.
        cles = list(faces)
        for x in range(len(cles)):
            for y in range(x + 1, len(cles)):
                p, q = cles[x], cles[y]
                commun = [i for i in idx[p] if i in idx[q]]
                if len(commun) != 2:
                    continue
                i, j = commun
                a1, a2 = retrait[p][idx[p].index(i)], retrait[p][idx[p].index(j)]
                b1, b2 = retrait[q][idx[q].index(i)], retrait[q][idx[q].index(j)]
                quad = np.array([a1, a2, b2, b1])
                n = np.cross(quad[1] - quad[0], quad[2] - quad[0])
                if n.dot(quad.mean(0)) < 0:
                    quad = quad[::-1]
                self.poly(mondial(quad), mat, clair, v=axe, dec=dec, lueur=lueur)
        for i in range(8):
            tri = [retrait[k][idx[k].index(i)] for k in faces if i in idx[k]]
            if len(tri) == 3:
                tri = np.array(tri)
                n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
                if n.dot(tri.mean(0)) < 0:
                    tri = tri[::-1]
                self.poly(mondial(tri), mat, clair, v=axe, dec=dec, lueur=lueur)

    def bout(self, pts, mat="bout", teinte=(1, 1, 1), lueur=0.0):
        """Section de bois : la case « bout » entière, centrée sur la face."""
        p = np.array(pts, float)
        c = p.mean(0)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        b = base_vers(n)
        q = (p - c) @ b
        m = np.abs(q[:, [0, 2]]).max() + 1e-9
        self.poly(p, mat, teinte, uv=np.stack([0.5 + q[:, 0] / m * 0.46, 0.5 + q[:, 2] / m * 0.46], 1), lueur=lueur)

    def tube(self, points, rayons, cotes=6, mat="rondin", teinte=(1, 1, 1), bouts=True, lisse=True, tour=None, phase=None,
             fond=True, lueur=0.0, etire=1.0, mat_bout="bout"):
        """Tube qui suit une ligne de points (tronc, rondin, mât, corde…). Rayon nul au bout : pointe."""
        pts = [np.array(p, float) for p in points]
        ph = self.r.uniform(0, 6.28) if phase is None else phase
        dec = self.r.uniform(0, 1, 2)
        e = ECHELLE[mat]
        anneaux, normales, vs = [], [], [0.0]
        ref = None
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            b = base_vers(d)
            if ref is not None:
                # Garde l'orientation de l'anneau précédent pour ne pas vriller.
                x = ref - b[:, 1] * ref.dot(b[:, 1])
                x /= np.linalg.norm(x) + 1e-12
                b = np.stack([x, b[:, 1], np.cross(x, b[:, 1])], 1)
            ref = b[:, 0]
            a = ph + np.arange(cotes) * 2 * np.pi / cotes
            dirs = np.outer(np.cos(a), b[:, 0]) + np.outer(np.sin(a), b[:, 2])
            anneaux.append(p + dirs * rayons[i])
            normales.append(dirs)
            if i:
                vs.append(vs[-1] + np.linalg.norm(p - pts[i - 1]))
        per = tour if tour else max(1.0, round(2 * np.pi * max(rayons) / e))
        for i in range(len(pts) - 1):
            for k in range(cotes):
                k2 = (k + 1) % cotes
                quad = [anneaux[i][k], anneaux[i + 1][k], anneaux[i + 1][k2], anneaux[i][k2]]
                nn = [normales[i][k], normales[i + 1][k], normales[i + 1][k2], normales[i][k2]]
                u0, u1 = k / cotes * per, (k + 1) / cotes * per
                uv = [(u0 + dec[0], -vs[i] / e * etire + dec[1]), (u0 + dec[0], -vs[i + 1] / e * etire + dec[1]),
                      (u1 + dec[0], -vs[i + 1] / e * etire + dec[1]), (u1 + dec[0], -vs[i] / e * etire + dec[1])]
                if rayons[i + 1] < 1e-6:
                    quad, nn, uv = [quad[0], quad[1], quad[3]], [nn[0], nn[1], nn[3]], [uv[0], uv[1], uv[3]]
                elif rayons[i] < 1e-6:
                    quad, nn, uv = quad[:3], nn[:3], uv[:3]
                self.poly(quad, mat, teinte, uv=uv, normales=np.array(nn) if lisse else None, lueur=lueur)
        if bouts:
            if rayons[0] > 1e-6 and fond:
                self.bout(anneaux[0][::1], mat_bout, teinte)
            if rayons[-1] > 1e-6:
                self.bout(anneaux[-1][::-1], mat_bout, teinte)

    def rondin(self, a, b, r, cotes=6, teinte=(1, 1, 1), pointe=0.0, r2=None, mat="rondin", fond=True):
        """Rondin de a vers b, éventuellement taillé en pointe (bois clair) à son extrémité b."""
        a, b = np.array(a, float), np.array(b, float)
        r2 = r * 0.94 if r2 is None else r2
        if not pointe:
            self.tube([a, b], [r, r2], cotes, mat, teinte, fond=fond)
            return
        d = (b - a) / np.linalg.norm(b - a)
        ph = self.r.uniform(0, 6.28)
        c = b - d * pointe
        self.tube([a, c], [r, r2], cotes, mat, teinte, bouts=False, phase=ph)
        clair = np.array(teinte) * v3(1.28, 1.34, 1.42)
        self.tube([c, b], [r2, 0.0], cotes, mat, clair, bouts=False, phase=ph, lisse=False)

    def cone(self, base, h, r, cotes=8, mat="bardeau", teinte=(1, 1, 1), r_haut=0.0, phase=0.0, lisse=False, bas=True):
        """Toit conique (ou tronc de cône) dont la texture descend le long de la pente."""
        base = np.array(base, float)
        e = ECHELLE[mat]
        a = phase + np.arange(cotes + 1) * 2 * np.pi / cotes
        pente = np.hypot(h, r - r_haut)
        for k in range(cotes):
            p0 = base + r * v3(np.cos(a[k]), 0, -np.sin(a[k]))
            p1 = base + r * v3(np.cos(a[k + 1]), 0, -np.sin(a[k + 1]))
            q0 = base + v3(r_haut * np.cos(a[k]), h, -r_haut * np.sin(a[k]))
            q1 = base + v3(r_haut * np.cos(a[k + 1]), h, -r_haut * np.sin(a[k + 1]))
            w = np.linalg.norm(p1 - p0) / e
            u0 = k * w
            f = r_haut / r if r else 0
            uv = [(u0, pente / e), (u0 + w, pente / e), (u0 + w * (0.5 + f / 2), 0), (u0 + w * (0.5 - f / 2), 0)]
            if r_haut < 1e-6:
                self.poly([p0, p1, q0], mat, teinte, uv=uv[:2] + [(u0 + w / 2, 0)])
            else:
                self.poly([p0, p1, q1, q0], mat, teinte, uv=uv)
        if bas:
            self.poly([base + r * v3(np.cos(t), 0, np.sin(t)) for t in a[:-1]], "planches", np.array(teinte) * 0.5)

    def boule(self, centre, rayon, mat="uni", teinte=(1, 1, 1), n=1, jeu=0.0, lueur=0.0, lisse=True, ecrase=(1, 1, 1)):
        """Icosphère (n subdivisions), bosselée si jeu > 0."""
        t = (1 + 5 ** 0.5) / 2
        s = np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
                      (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float)
        s /= np.linalg.norm(s[0])
        f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
             (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7),
             (9, 8, 1)]
        pts = [tuple(p) for p in s]
        for _ in range(n):
            memo, nf = {}, []

            def milieu(i, j):
                cle = (min(i, j), max(i, j))
                if cle not in memo:
                    m = np.array(pts[i]) + np.array(pts[j])
                    pts.append(tuple(m / np.linalg.norm(m)))
                    memo[cle] = len(pts) - 1
                return memo[cle]
            for a, b, c in f:
                ab, bc, ca = milieu(a, b), milieu(b, c), milieu(c, a)
                nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
            f = nf
        p = np.array(pts)
        k = rayon * (1 + self.r.uniform(-jeu, jeu, len(p)))
        q = p * k[:, None] * np.array(ecrase) + np.array(centre, float)
        for tri in f:
            i = list(tri)
            self.poly(q[i], mat, teinte, normales=p[i] if lisse else None, lueur=lueur)

    def ajouter(self, autre, pos=(0, 0, 0), rot=None, echelle=1.0, teinte=None):
        """Colle une copie d'un autre modèle."""
        rot = np.eye(3) if rot is None else rot
        pos = np.array(pos, float)
        for p, uv, mat, t, l, n, c in autre.polys:
            self.polys.append((p * echelle @ rot.T + pos, uv, mat, t if teinte is None else t * np.array(teinte), l,
                               None if n is None else n @ rot.T, c))

    def abriter(self):
        """Pièce maniée sans arrêt : une lueur infime empêche la neige d'y tenir (voir matiere.gdshaderinc)."""
        self.polys = [(p, uv, m, t, l if np.any(l) else 0.02, n, c) for p, uv, m, t, l, n, c in self.polys]

    def deformer(self, f):
        """Déplace tous les points par la fonction f(points) -> points."""
        self.polys = [(f(p), uv, m, t, l, n, c) for p, uv, m, t, l, n, c in self.polys]

    def boite_englobante(self):
        q = np.concatenate([p for p, *_ in self.polys])
        return q.min(0), q.max(0)

    # -- Finition ----------------------------------------------------------------

    def subdiviser(self, maxi=0.3):
        """Coupe les grandes faces pour que les ombres peintes aux sommets aient du détail."""
        out = []
        for p, uv, m, t, l, n, c in self.polys:
            pile = [(p, uv, n, c, np.array(l) if np.ndim(l) else None)]
            while pile:
                p, uv, n, c, ls = pile.pop()
                if len(p) == 4:
                    a = max(np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[2] - p[3]))
                    b = max(np.linalg.norm(p[3] - p[0]), np.linalg.norm(p[2] - p[1]))
                    if max(a, b) > maxi:
                        moy = lambda x, i, j: None if x is None else (x[i] + x[j]) / 2  # noqa: E731
                        garde = lambda x, i: None if x is None else x[i]  # noqa: E731
                        if a >= b:
                            for ordre in (((0,), (0, 1), (3, 2), (3,)), ((0, 1), (1,), (2,), (3, 2))):
                                pile.append(tuple(None if x is None else np.array(
                                    [garde(x, o[0]) if len(o) == 1 else moy(x, *o) for o in ordre])
                                    for x in (p, uv, n, c, ls)))
                        else:
                            for ordre in (((0,), (1,), (1, 2), (0, 3)), ((0, 3), (1, 2), (2,), (3,))):
                                pile.append(tuple(None if x is None else np.array(
                                    [garde(x, o[0]) if len(o) == 1 else moy(x, *o) for o in ordre])
                                    for x in (p, uv, n, c, ls)))
                        continue
                elif len(p) == 3:
                    cotes = [np.linalg.norm(p[(i + 1) % 3] - p[i]) for i in range(3)]
                    i = int(np.argmax(cotes))
                    if cotes[i] > maxi * 1.5:
                        j, k = (i + 1) % 3, (i + 2) % 3
                        for ordre in (((i,), (i, j), (k,)), ((i, j), (j,), (k,))):
                            pile.append(tuple(None if x is None else np.array(
                                [x[o[0]] if len(o) == 1 else (x[o[0]] + x[o[1]]) / 2 for o in ordre])
                                for x in (p, uv, n, c, ls)))
                        continue
                out.append((p, uv, m, t, l if ls is None else ls, n, c))
        self.polys = out

    def ombrer(self, rayons=40, portee=0.6, sol=0.0, force=1.0, mini=0.25):
        """Occlusion ambiante à chaque coin (rayons lancés vers l'hémisphère de la face)."""
        import bpy  # noqa: F401 (rend mathutils disponible)
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        verts, faces = [], []
        for p, *_ in self.polys:
            i = len(verts)
            verts.extend(map(tuple, p))
            faces.append(tuple(range(i, i + len(p))))
        if sol is not None:
            lo, hi = self.boite_englobante()
            m = 2.0
            i = len(verts)
            verts += [(lo[0] - m, sol, hi[2] + m), (hi[0] + m, sol, hi[2] + m), (hi[0] + m, sol, lo[2] - m), (lo[0] - m, sol, lo[2] - m)]
            faces.append((i, i + 1, i + 2, i + 3))
        arbre = BVHTree.FromPolygons(verts, faces)
        # Directions réparties sur l'hémisphère, pondérées par le cosinus.
        k = np.arange(rayons) + 0.5
        phi = k * np.pi * (3 - 5 ** 0.5)
        r = np.sqrt(k / rayons)
        local = np.stack([r * np.cos(phi), np.sqrt(1 - r * r), r * np.sin(phi)], 1)
        memo = {}
        self.ao = []
        for p, uv, m, t, l, n, c in self.polys:
            nf = np.cross(p[1] - p[0], p[2] - p[0])
            if np.linalg.norm(nf) < 1e-14 and len(p) > 3:
                nf = np.cross(p[2] - p[0], p[3] - p[0])
            nf = nf / (np.linalg.norm(nf) + 1e-20)
            dirs = local @ base_vers(nf).T
            centre = p.mean(0)
            ao = []
            for q in p:
                cle = tuple(np.round(np.concatenate([q, nf]), 3))
                if cle not in memo:
                    o = q + (centre - q) * 0.06 + nf * 0.004
                    vo = Vector(o)
                    s = 0.0
                    for d in dirs:
                        h = arbre.ray_cast(vo, Vector(d), portee)
                        if h[0] is not None:
                            s += 1 - (h[3] / portee) ** 0.7 * 0.6
                    memo[cle] = max(mini, 1 - force * s / rayons)
                ao.append(memo[cle])
            self.ao.append(np.array(ao))

    def surfaces(self, materiau=lambda m: "matiere"):
        """Regroupe les polygones par matériau du moteur, triangulés et indexés."""
        out = {}
        for k, (p, uv, m, t, l, n, c) in enumerate(self.polys):
            nom = materiau(m)
            s = out.setdefault(nom, [])
            if n is None:
                nf = np.cross(p[1] - p[0], p[2] - p[0])
                if np.linalg.norm(nf) < 1e-14 and len(p) > 3:
                    nf = np.cross(p[2] - p[0], p[3] - p[0])
                n = np.repeat((nf / (np.linalg.norm(nf) + 1e-20))[None], len(p), 0)
            ao = self.ao[k] if hasattr(self, "ao") else np.ones(len(p))
            if c is not None:
                rgba = np.concatenate([c, ao[:, None]], 1)
            else:
                rgba = np.concatenate([np.repeat((np.clip(t, 0, 2) * 0.5)[None], len(p), 0), ao[:, None]], 1)
            couche = NOMS.index(m) if m in NOMS else 0
            cl = np.stack([np.full(len(p), couche), np.broadcast_to(l, len(p))], 1)
            lignes = np.concatenate([p, n, uv, cl, rgba], 1)
            if hasattr(self, "liens"):
                # Personnages : [os a, os b, poids de a, 0] pour chaque sommet.
                lignes = np.concatenate([lignes, self.liens[k]], 1)
            for i in range(1, len(p) - 1):
                s.append(lignes[[0, i, i + 1]])
        res = {}
        for nom, tris in out.items():
            a = np.concatenate(tris).astype(np.float32)
            cle = np.round(a, 4)
            u, inv = np.unique(cle, axis=0, return_inverse=True)
            res[nom] = (u.astype(np.float32), inv.reshape(-1).astype(np.uint32))
        return res

    def triangles(self):
        return sum(len(p) - 2 for p, *_ in self.polys)


def _fabriquer_un(tache):
    fonction, chemin, sol, abri = tache
    m = fonction()
    if abri:
        m.abriter()
    m.subdiviser(0.24)
    lo, _ = m.boite_englobante()
    m.ombrer(30, 0.42, sol=0.0 if sol and lo[1] > -0.2 else None)
    ecrire(chemin, m.surfaces(), Path(chemin).stem)
    return f"{Path(chemin).stem} {m.triangles()} triangles"


def fabriquer(modeles, dossier, flottants=(), abrites=()):
    """Construit et enregistre les modèles nommés sur la ligne de commande (tous par défaut).
    modeles : {nom: fonction} ; flottants : modèles qui ne posent pas au sol (armes, bras…) ;
    abrites : modèles sur lesquels la neige ne tient pas."""
    sortie = Path(__file__).parents[2] / "assets" / "models" / dossier
    sortie.mkdir(parents=True, exist_ok=True)
    noms = [n for n in sys.argv[1:] if n in modeles] or ([] if sys.argv[1:] else list(modeles))
    taches = [(modeles[n], str(sortie / f"{n}.glb"), n not in flottants, n in abrites) for n in noms]
    with ProcessPoolExecutor(4) as ex:
        for ligne in ex.map(_fabriquer_un, taches):
            print(ligne, flush=True)


def ecrire(chemin, surfaces, nom="modele"):
    """Écrit un .glb d'un seul maillage. surfaces : {matériau: (sommets [n,14], indices)}.
    Quatre colonnes de plus (os et poids d'un personnage) deviennent CUSTOM0 dans Godot."""
    bin_ = bytearray()
    vues, acces, prims, mats = [], [], [], []

    def ajouter(data, cible, comptes, typ, comp, norm=False, mini=None, maxi=None):
        while len(bin_) % 4:
            bin_.append(0)
        vues.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": len(data), "target": cible})
        bin_.extend(data)
        a = {"bufferView": len(vues) - 1, "componentType": comp, "count": comptes, "type": typ}
        if norm:
            a["normalized"] = True
        if mini is not None:
            a["min"], a["max"] = mini, maxi
        acces.append(a)
        return len(acces) - 1

    for m, (s, idx) in surfaces.items():
        n = len(s)
        pos, nor, uv, uv2 = s[:, 0:3], s[:, 3:6], s[:, 6:8], s[:, 8:10]
        ln = np.linalg.norm(nor, axis=1, keepdims=True)
        nor = nor / np.where(ln < 1e-9, 1, ln)
        col = (np.clip(s[:, 10:14], 0, 1) * 255 + 0.5).astype(np.uint8)
        attr = {
            "POSITION": ajouter(pos.astype("<f4").tobytes(), 34962, n, "VEC3", 5126, mini=[float(x) for x in pos.min(0)],
                                maxi=[float(x) for x in pos.max(0)]),
            "NORMAL": ajouter(nor.astype("<f4").tobytes(), 34962, n, "VEC3", 5126),
            "TEXCOORD_0": ajouter(uv.astype("<f4").tobytes(), 34962, n, "VEC2", 5126),
            "TEXCOORD_1": ajouter(uv2.astype("<f4").tobytes(), 34962, n, "VEC2", 5126),
            "COLOR_0": ajouter(col.tobytes(), 34962, n, "VEC4", 5121, norm=True),
        }
        if s.shape[1] > 14:
            attr["TEXCOORD_2"] = ajouter(s[:, 14:16].astype("<f4").tobytes(), 34962, n, "VEC2", 5126)
            attr["TEXCOORD_3"] = ajouter(s[:, 16:18].astype("<f4").tobytes(), 34962, n, "VEC2", 5126)
        court = n < 65535
        ind = ajouter(idx.astype("<u2" if court else "<u4").tobytes(), 34963, len(idx), "SCALAR", 5123 if court else 5125)
        mats.append({"name": m, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}})
        prims.append({"attributes": attr, "indices": ind, "material": len(mats) - 1})
    while len(bin_) % 4:
        bin_.append(0)
    doc = {"asset": {"version": "2.0", "generator": "forge.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": [{"mesh": 0, "name": nom}], "meshes": [{"name": nom, "primitives": prims}], "materials": mats,
           "accessors": acces, "bufferViews": vues, "buffers": [{"byteLength": len(bin_)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
