"""Personnages : soldats du royaume, villageois et armée des Ténèbres.

Chacun est modelé bras en croix, face à +z, en mètres humains (1,75 m), puis réduit à la taille du
jeu. Chaque sommet retient un ou deux os du squelette de gestes.py : le shader s'en sert pour animer.
Vus de haut et de loin, ce sont les chapeaux, les épaules, les boucliers et les capes qui comptent :
ils sont un peu plus gros que nature.

Lancement : python tools/graphismes/personnages.py [noms…]
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from forge import ECHELLE, Modele, base_vers, ecrire, tourner, v3
from gestes import OS, REPOS, TAILLE

NUMERO = {nom: i for i, nom in enumerate(OS)}

# Couleur moyenne de chaque matière : sert à trouver la teinte qui donne la couleur voulue.
MOYENNE = {"uni": (218, 218, 218), "tissu": (208, 208, 208), "fer": (127, 129, 137), "planches": (138, 101, 62),
           "foin": (168, 132, 62), "roc": (148, 142, 132), "dalle": (151, 142, 125), "ecorce": (97, 80, 62), "bout": (189, 152, 106)}

# Palette du royaume (bleu roi, crème, or) et de l'armée des Ténèbres (os, sang, fer noir).
PEAU, PEAU_MATE, PEAU_BRUNE = "#dba682", "#bd8560", "#8f5f42"
CHATAIN, BLOND, ROUX, GRIS, BRUN = "#5d3c22", "#c09347", "#9c4f22", "#b9b3a8", "#2f2119"
BLEU, BLEU_NUIT, CREME, OR, ACIER = "#3a5296", "#28386a", "#c9bb9a", "#c4943e", "#a3a7ae"
CUIR, CUIR_SOMBRE, LAINE = "#7a5231", "#4c3322", "#8d7a5c"
OS_BLANC, ORBITE, BRAISE = "#dcd3b8", "#1b1412", "#ff6a20"
SANG, SANG_SOMBRE, ROUILLE, NOIR, FER_NOIR = "#8c352b", "#5e2421", "#7d5d4c", "#302e33", "#61656e"


def teinte(couleur, mat="tissu"):
    """Teinte à appliquer à une matière pour obtenir une couleur #rrggbb (une teinte déjà calculée passe telle quelle)."""
    if not isinstance(couleur, str):
        return np.array(couleur, float)
    c = np.array([int(couleur[i:i + 2], 16) for i in (1, 3, 5)], float)
    return np.clip(c / np.array(MOYENNE[mat], float), 0, 2)


def assombrie(couleur, mat="tissu", k=0.5):
    return teinte(couleur, mat) * k


# --- Liens entre les sommets et les os ----------------------------------------------------------


def rigide(os):
    n = NUMERO[os]
    return lambda p: np.tile([n, n, 1.0, 0.0], (len(p), 1))


def chaine(axe, paliers):
    """Os qui se relaient le long d'un axe ('y', ou 'x' = distance au corps). paliers : [(cote, os)…] croissants."""
    cotes = np.array([c for c, _ in paliers], float)
    nums = [NUMERO[o] for _, o in paliers]

    def f(p):
        t = p[:, 1] if axe == "y" else np.abs(p[:, 0])
        out = np.zeros((len(p), 4))
        for k, v in enumerate(t):
            i = int(np.clip(np.searchsorted(cotes, v) - 1, 0, len(cotes) - 2))
            u = float(np.clip((v - cotes[i]) / (cotes[i + 1] - cotes[i]), 0, 1))
            a, b, w = nums[i], nums[i + 1], 1 - u * u * (3 - 2 * u)
            if w < 0.01:
                a, b, w = b, b, 1.0
            elif w > 0.99:
                b, w = a, 1.0
            out[k] = (a, b, w, 0)
        return out
    return f


DOS = chaine("y", [(0.86, "hanches"), (0.97, "dos1"), (1.09, "dos2"), (1.22, "dos3"), (1.39, "dos3"), (1.44, "cou"),
                   (1.49, "tete")])
CAPE = chaine("y", [(0.98, "cape"), (1.26, "dos3")])
TETE = rigide("tete")


def liens_bras(c):
    return chaine("x", [(0.12, "dos3"), (0.18, "epaule_" + c), (0.26, "bras_" + c), (0.435, "bras_" + c),
                        (0.515, "avant_" + c), (0.715, "avant_" + c), (0.745, "main_" + c)])


def liens_jambe(c):
    return chaine("y", [(0.075, "pied_" + c), (0.125, "jambe_" + c), (0.43, "jambe_" + c), (0.53, "cuisse_" + c),
                        (0.78, "cuisse_" + c), (0.87, "hanches")])


def liens_jupe(p):
    """Bas de tunique ou robe : chaque pan suit la cuisse de son côté."""
    out = np.zeros((len(p), 4))
    for k, q in enumerate(p):
        if q[1] > 0.845:
            out[k] = (NUMERO["hanches"], NUMERO["hanches"], 1, 0)
        else:
            out[k] = (NUMERO["cuisse_g"], NUMERO["cuisse_d"], 0.5 + 0.38 * np.clip(q[0] / 0.17, -1, 1), 0)
    return out


def liens_tabard(p):
    """Chasuble : le haut suit le buste, le bas suit les cuisses."""
    return np.array([(DOS if q[1] > 0.845 else liens_jupe)(q[None])[0] for q in p])


def liens_epaules(p):
    """Pèlerine : elle tient au dos et s'ouvre quand un bras se lève."""
    out = np.tile([float(NUMERO["dos3"]), float(NUMERO["dos3"]), 1.0, 0.0], (len(p), 1))
    for k, q in enumerate(p):
        t = 0.6 * np.clip((abs(q[0]) - 0.15) / 0.14, 0, 1)
        if t > 0.01:
            out[k] = (NUMERO["dos3"], NUMERO["bras_g" if q[0] > 0 else "bras_d"], 1 - t, 0)
    return out


def liens_spectre(p):
    """Linceul : le bas traîne derrière les jambes pendantes."""
    out = DOS(p)
    for k, q in enumerate(p):
        if q[1] <= 0.845:
            out[k] = (NUMERO["hanches"], NUMERO["jambe_g"], np.clip(0.25 + q[1] * 0.85, 0.05, 0.98), 0)
    return out


def anneau(cote, r1, r2=None, x=0.0, y=0.0, z=0.0, n=10, axe="y", carre=0.0, ouvert=None, phase=None):
    """Anneau de n points perpendiculaire à un axe. carre : de 0 (ellipse) à 1 (rectangle).
    ouvert : demi-angle (degrés) laissé vide devant, pour une capuche ou une cape."""
    r2 = r1 if r2 is None else r2
    if ouvert is None:
        t = np.arange(n) * 2 * np.pi / n + (np.pi / n if phase is None else phase)
    else:
        o = np.radians(ouvert)
        t = np.linspace(np.pi / 2 + o, np.pi / 2 + 2 * np.pi - o, n)
    c, s = np.cos(t), np.sin(t)
    if carre:
        c, s = np.sign(c) * np.abs(c) ** (1 - carre), np.sign(s) * np.abs(s) ** (1 - carre)
    vide = np.full(n, float(cote))
    if axe == "y":
        return np.stack([x + r1 * c, vide, z + r2 * s], 1)
    if axe == "x":
        return np.stack([vide, y + r1 * s, z + r2 * c], 1)
    return np.stack([x + r1 * c, y + r2 * s, vide], 1)


class Perso(Modele):
    """Modèle dont chaque sommet connaît ses os. On choisit `poids` avant d'ajouter des formes."""

    matiere = "personnage"

    def __init__(self, seed=1):
        super().__init__(seed)
        self.liens = []
        self.poids = DOS

    def poly(self, *a, **k):
        n = len(self.polys)
        super().poly(*a, **k)
        if len(self.polys) > n:
            self.liens.append(self.poids(self.polys[-1][0]))

    def gaine(self, anneaux, couleur, mat="tissu", lisse=True, bouts=(0, 0), ferme=True, dehors=None, envers=None,
              nuances=None, lueur=0.0):
        """Enveloppe tendue entre des anneaux (manche, tunique, casque, cape…).
        bouts : bouche le premier et le dernier anneau. dehors : côté visible d'un pan ouvert.
        envers : couleur de l'intérieur, pour un pan visible des deux côtés. nuances : clarté de chaque bande."""
        a = np.array(anneaux, float)
        m, n = a.shape[:2]
        t0 = teinte(couleur, mat)
        nk = n if ferme else n - 1
        pointe = [np.ptp(a[i], axis=0).max() < 1e-6 for i in range(m)]
        nor, faces, sens = np.zeros_like(a), [], 0.0
        for i in range(m - 1):
            for k in range(nk):
                q = [(i, k), (i, (k + 1) % n), (i + 1, (k + 1) % n), (i + 1, k)]
                p = np.array([a[j] for j in q])
                f = np.cross(p[2] - p[0], p[3] - p[1])
                for j in q:
                    nor[j] += f
                ref = p.mean(0) - (a[i].mean(0) + a[i + 1].mean(0)) / 2 if dehors is None else np.array(dehors, float)
                sens += f.dot(ref)
                faces.append(q)
        s = 1 if sens >= 0 else -1
        nor *= s
        for i in range(m):
            if pointe[i]:
                nor[i] = nor[i].sum(0)
        nor /= np.linalg.norm(nor, axis=2, keepdims=True) + 1e-12
        e = ECHELLE[mat]
        larg = np.linalg.norm(np.roll(a, -1, 1) - a, axis=2)[:, :nk].mean(0)
        u = np.concatenate([[0], np.cumsum(larg)]) / e
        v = np.concatenate([[0], np.cumsum(np.linalg.norm(a[1:] - a[:-1], axis=2).mean(1))]) / e
        for q in faces:
            i, k = q[0]
            coins, uv = list(q), [(u[k], v[i]), (u[k + 1], v[i]), (u[k + 1], v[i + 1]), (u[k], v[i + 1])]
            if pointe[i + 1]:
                coins, uv = coins[:3], uv[:3]
            elif pointe[i]:
                coins, uv = [coins[0], coins[2], coins[3]], [uv[0], uv[2], uv[3]]
            if s < 0:
                coins, uv = coins[::-1], uv[::-1]
            p = np.array([a[j] for j in coins])
            nn = np.array([nor[j] for j in coins]) if lisse else None
            self.poly(p, mat, t0 * (1.0 if nuances is None else nuances[i]), uv=uv, normales=nn, lueur=lueur)
            if envers is not None:
                self.poly(p[::-1], mat, teinte(envers, mat), uv=uv[::-1], normales=-nn[::-1] if lisse else None)
        for bout, i in ((bouts[0], 0), (bouts[1], m - 1)):
            if bout:
                f = np.cross(a[i][1] - a[i][0], a[i][2] - a[i][1])
                vers = a[i].mean(0) - a[1 if i == 0 else m - 2].mean(0)
                self.poly(a[i] if f.dot(vers) > 0 else a[i][::-1], mat, t0)

    def plaque(self, contour, o, u, v, ep, couleur, mat="fer", tranche=None):
        """Plaque découpée selon un contour (u, v) étoilé autour de son premier point (fer de hache…)."""
        c = np.array(contour, float)
        x, y = c[:, 0], c[:, 1]
        if (x * np.roll(y, -1) - np.roll(x, -1) * y).sum() < 0:
            c = np.concatenate([c[:1], c[:0:-1]])
        o, u, v = np.array(o, float), np.array(u, float), np.array(v, float)
        n = np.cross(u, v)
        q = o + np.outer(c[:, 0], u) + np.outer(c[:, 1], v)
        t = teinte(couleur, mat)
        for i in range(1, len(q) - 1):
            self.poly(q[[0, i, i + 1]] + n * ep / 2, mat, t)
            self.poly(q[[0, i + 1, i]] - n * ep / 2, mat, t)
        b = t * 1.25 if tranche is None else teinte(tranche, mat)
        for i in range(len(q)):
            j = (i + 1) % len(q)
            self.poly([q[i] - n * ep / 2, q[j] - n * ep / 2, q[j] + n * ep / 2, q[i] + n * ep / 2], mat, b)

    def baton(self, a, b, r, couleur, mat="planches", n=6, r2=None):
        """Manche, hampe ou courroie : un tube de couleur unie."""
        a, b = np.array(a, float), np.array(b, float)
        d = base_vers(b - a)
        t = np.arange(n) * 2 * np.pi / n
        cercle = np.outer(np.cos(t), d[:, 0]) + np.outer(np.sin(t), d[:, 2])
        self.gaine([a + cercle * r, b + cercle * (r if r2 is None else r2)], couleur, mat, bouts=(1, 1))

    def lame(self, o, sections, couleur, mat="fer", lueur=0.0):
        """Lame en losange le long de z. sections : (z, demi-largeur, demi-épaisseur)."""
        self.gaine([[o + v3(w, 0, z), o + v3(0, e, z), o + v3(-w, 0, z), o + v3(0, -e, z)] for z, w, e in sections], couleur, mat,
                   lisse=False, lueur=lueur)

    def ligne(self, points, rayons, couleur, mat="uni", n=6, lueur=0.0):
        """Tube qui suit une ligne (corne, corde, plumet)."""
        self.tube(points, rayons, n, mat, teinte(couleur, mat), bouts=False, phase=0.0, lueur=lueur)

    def bille(self, centre, r, couleur, mat="uni", n=1, ecrase=(1, 1, 1), lisse=True, lueur=0.0):
        self.boule(centre, r, mat, teinte(couleur, mat), n=n, ecrase=ecrase, lisse=lisse, lueur=lueur)

    def bloc(self, centre, taille, couleur, mat="uni", rot=None, biseau=0.0, lueur=0.0):
        self.boite(centre, taille, mat, teinte(couleur, mat), rot=rot, biseau=biseau, lueur=lueur)


# --- Corps ------------------------------------------------------------------------------------

# Tronc : hauteur, demi-largeur, demi-profondeur, recul.
TRONC = [(0.835, 0.150, 0.112, -0.020), (0.93, 0.146, 0.108, -0.020), (1.02, 0.136, 0.100, -0.015),
         (1.13, 0.154, 0.112, -0.010), (1.25, 0.180, 0.120, -0.015), (1.345, 0.172, 0.106, -0.030),
         (1.40, 0.108, 0.082, -0.024), (1.44, 0.064, 0.062, -0.012)]


def tronc(m, couleur, mat="tissu", gros=1.0, nuances=None):
    """Buste vêtu. gros : épaisseur ajoutée (armure, rembourrage)."""
    m.poids = DOS
    m.gaine([anneau(y, a * gros, b * gros, z=z, carre=0.12) for y, a, b, z in TRONC], couleur, mat, nuances=nuances, bouts=(0, 1))


def jupe(m, couleur, bas=0.60, large=0.215, mat="tissu", n=12, envers=None, haut=0.86, dechire=0.0, lisse=True, etages=3):
    """Pan de tunique ou robe, de la taille au bas demandé. dechire : bord en lambeaux."""
    m.poids = liens_jupe
    rs = []
    for k in range(etages + 1):
        t = k / etages
        a = 0.152 + (large - 0.152) * t ** 0.8
        rs.append(anneau(haut + (bas - haut) * t, a, a * (0.76 + 0.16 * t), z=-0.02, n=n, carre=0.08))
    if dechire:
        rs[-1][:, 1] += m.r.uniform(0, dechire, n) * (np.arange(n) % 2 * 1.6 + 0.2)
    m.gaine(rs, couleur, mat, lisse, envers=assombrie(couleur, mat, 0.45) if envers is None else envers)


def ceinture(m, couleur=CUIR_SOMBRE, y=0.945, boucle=OR, ep=0.045, gros=1.07):
    m.poids = DOS
    m.gaine([anneau(y - ep / 2, 0.146 * gros, 0.108 * gros, z=-0.02, carre=0.12),
             anneau(y + ep / 2, 0.144 * gros, 0.106 * gros, z=-0.02, carre=0.12)], couleur, lisse=False)
    if boucle:
        m.bloc((0, y, 0.108 * gros - 0.012), (0.055, 0.05, 0.02), boucle, "fer")


def jambes(m, couleur, bottes=CUIR_SOMBRE, tige=0.36):
    """Chausses et bottes. tige : hauteur des bottes (0 : souliers)."""
    prof = [(0.88, 0.096, 0.085), (0.74, 0.090, 0.10), (0.60, 0.076, 0.105), (0.50, 0.068, 0.105), (0.44, 0.066, 0.105),
            (0.33, 0.064, 0.105), (0.20, 0.052, 0.105), (0.09, 0.046, 0.105)]
    for c, s in (("g", 1), ("d", -1)):
        m.poids = liens_jambe(c)
        m.gaine([anneau(y, r, r * 1.05, x=x * s, z=-0.02 if y > 0.8 else -0.008, n=7) for y, r, x in prof], couleur)
        if tige:
            m.gaine([anneau(y, r, x=0.105 * s, z=-0.011, n=7) for y, r in ((tige + 0.012, 0.080), (tige, 0.082), (tige * 0.55, 0.068), (0.075, 0.060))],
                    bottes, envers=NOIR)
        soulier(m, c, bottes)


def soulier(m, c, couleur, mat="tissu", long=0.0, large=1.0):
    m.poids = rigide("pied_" + c)
    x = 0.105 if c == "g" else -0.105
    rs = []
    for z, w, h in ((-0.105, 0.036, 0.060), (-0.075, 0.050, 0.095), (0.01, 0.052, 0.105), (0.09, 0.056, 0.068), (0.16 + long, 0.034, 0.035)):
        w *= large
        rs.append([(x - w, 0.0, z), (x + w, 0.0, z), (x + w * 0.96, h * 0.6, z), (x + w * 0.45, h, z), (x - w * 0.45, h, z), (x - w * 0.96, h * 0.6, z)])
    m.gaine(rs, couleur, mat, lisse=False, bouts=(1, 1))


def bras(m, couleur, mat="tissu", poignet=None, main=PEAU, jusque=0.71, evase=0.0, avant=None, doublure=NOIR):
    """Bras et poings fermés. evase : manche large. avant : couleur de l'avant-bras (manche retroussée)."""
    prof = [(0.12, 0.072, 1.322, -0.030), (0.19, 0.084, 1.342, -0.055), (0.27, 0.076, 1.349, -0.065), (0.36, 0.066, 1.349, -0.067),
            (0.455, 0.060, 1.349, -0.069), (0.50, 0.059, 1.349, -0.069), (0.60, 0.054, 1.349, -0.067), (jusque, 0.046, 1.349, -0.065)]
    for c, s in (("g", 1), ("d", -1)):
        m.poids = liens_bras(c)
        rs = [anneau(x * s, r + evase * max(0, x - 0.40) ** 1.5, y=y, z=z, n=7, axe="x") for x, r, y, z in prof]
        if avant:
            m.gaine(rs[:5], couleur, mat)
            m.gaine([anneau(x * s, r * 0.90, y=y, z=z, n=7, axe="x") for x, r, y, z in prof[4:]], avant, "uni")
        else:
            m.gaine(rs, couleur, mat, envers=doublure if evase else None)
        if poignet:
            m.gaine([anneau(0.60 * s, 0.060, y=1.349, z=-0.067, n=7, axe="x"), anneau(0.715 * s, 0.054, y=1.349, z=-0.065, n=7, axe="x")],
                    poignet, lisse=False)
        poing(m, c, main)


def poing(m, c, couleur=PEAU, mat="uni", gros=1.0):
    s = 1 if c == "g" else -1
    m.poids = rigide("main_" + c)
    o = REPOS["main_" + c]
    m.bloc(o + v3(0.066 * s, -0.012, 0.0), v3(0.118, 0.080, 0.100) * gros, couleur, mat, biseau=0.022)
    m.bloc(o + v3(0.050 * s, -0.018, 0.056), v3(0.070, 0.034, 0.030) * gros, couleur, mat, biseau=0.010)


# Tête : hauteur, demi-largeur, demi-profondeur, avancée.
CRANE = [(1.452, 0.042, 0.046, 0.034), (1.485, 0.078, 0.088, 0.022), (1.545, 0.103, 0.120, 0.006),
         (1.615, 0.113, 0.132, -0.004), (1.685, 0.104, 0.121, -0.012), (1.735, 0.072, 0.084, -0.016), (1.758, 0, 0, -0.016)]


def tete(m, couleur=PEAU):
    """Visage simple, comme les colons de Going Medieval : un nez, des oreilles, l'ombre du regard."""
    m.poids = DOS
    m.gaine([anneau(1.40, 0.060, z=-0.020, n=7), anneau(1.50, 0.054, z=0.0, n=7)], couleur, "uni")
    m.poids = TETE
    m.gaine([anneau(y, a, b, z=z, n=9, phase=np.pi / 2) for y, a, b, z in CRANE], couleur, "uni", bouts=(1, 0))
    m.gaine([[(-0.018, 1.552, 0.118), (0.018, 1.552, 0.118), (0, 1.556, 0.160)],
             [(-0.008, 1.612, 0.122), (0.008, 1.612, 0.122), (0, 1.614, 0.132)]], couleur, "uni", lisse=False, bouts=(1, 0))
    for s in (-1, 1):
        m.bloc((0.110 * s, 1.585, -0.012), (0.022, 0.052, 0.034), couleur, "uni")
        x = 0.040 * s
        m.poly([(x + 0.016, 1.602, 0.124), (x + 0.016, 1.622, 0.125), (x - 0.016, 1.622, 0.125), (x - 0.016, 1.602, 0.124)], "uni", teinte("#4a342a", "uni"))


def crane(m, yeux=BRAISE, couleur=OS_BLANC):
    """Tête de mort aux yeux de braise."""
    m.poids = DOS
    m.gaine([anneau(1.38, 0.034, z=-0.030, n=6), anneau(1.50, 0.030, z=-0.010, n=6)], couleur, "uni")
    m.poids = TETE
    prof = [(1.452, 0.050, 0.044, 0.048), (1.500, 0.062, 0.070, 0.034), (1.545, 0.088, 0.100, 0.014), (1.615, 0.114, 0.128, -0.006),
            (1.690, 0.108, 0.124, -0.014), (1.742, 0.074, 0.086, -0.018), (1.765, 0, 0, -0.018)]
    m.gaine([anneau(y, a, b, z=z, n=9, phase=np.pi / 2) for y, a, b, z in prof], couleur, "uni", bouts=(1, 0))
    sombre = teinte(ORBITE, "uni")
    for s in (-1, 1):
        r = tourner("y", 0.34 * s)
        for rayon, avance, t, lueur in ((0.033, 0.0, sombre, 0.0), (0.018, 0.004, teinte(yeux, "uni"), 1.9)):
            o = v3(0.046 * s, 1.606, 0.119) + r @ v3(0, 0, avance)
            m.poly([o + r @ v3(rayon * np.cos(a), rayon * np.sin(a), 0) for a in np.arange(6) * np.pi / 3], "uni", t, lueur=lueur)
    m.poly([(-0.013, 1.553, 0.1215), (0.013, 1.553, 0.1215), (0, 1.580, 0.1265)], "uni", sombre)
    m.poly([(-0.044, 1.510, 0.0945), (0.044, 1.510, 0.0945), (0.044, 1.519, 0.0985), (-0.044, 1.519, 0.0985)], "uni", sombre)


def cheveux(m, couleur=CHATAIN, longs=False):
    m.poids = TETE
    rs = [(1.50 if longs else 1.555, 0.104, 0.118, -0.020, 78), (1.615, 0.124, 0.145, -0.014, 62), (1.680, 0.117, 0.135, -0.018, 42),
          (1.735, 0.088, 0.101, -0.018, 8), (1.775, 0, 0, -0.022, 8)]
    if longs:
        rs = [(1.40, 0.095, 0.100, -0.050, 85)] + rs
    m.gaine([anneau(y, a, b, z=z, n=9, ouvert=o) for y, a, b, z, o in rs], couleur, "uni", ferme=False, dehors=(0, 0.4, -1),
            envers=assombrie(couleur, "uni", 0.6))


def barbe(m, couleur=CHATAIN, long=0.05):
    m.poids = TETE
    m.gaine([anneau(1.560, 0.092, 0.040, z=0.092, n=7), anneau(1.500, 0.082, 0.050, z=0.074, n=7), anneau(1.455 - long * 0.4, 0.052, 0.042, z=0.070, n=7),
             anneau(1.440 - long, 0.0, 0.0, z=0.074, n=7)], couleur, "uni", lisse=False)


def capuche(m, couleur, envers=None, pelerine=0.0, pointe=0.10):
    """Capuche ouverte sur le visage. pelerine : longueur du pan qui couvre les épaules."""
    m.poids = TETE
    rs = [(1.425, 0.112, 0.112, -0.005, 16), (1.480, 0.122, 0.134, 0.004, 40), (1.555, 0.138, 0.156, 0.0, 46),
          (1.635, 0.144, 0.164, -0.004, 40), (1.690, 0.134, 0.158, -0.006, 26), (1.722, 0.120, 0.146, -0.012, 0), (1.780, 0.066, 0.086, -0.036, 0)]
    a = [anneau(y, p, q, z=z, n=11, ouvert=o) for y, p, q, z, o in rs]
    a.append(np.tile(v3(0, 1.790 + pointe * 0.25, -0.060 - pointe), (11, 1)))
    m.gaine(a, couleur, ferme=False, dehors=(0, 0.5, -1), envers=assombrie(couleur, k=0.35) if envers is None else envers)
    if pelerine:
        m.poids = liens_epaules
        rs = [(1.448, 0.080, 0.082, -0.008), (1.405, 0.150, 0.118, -0.022), (1.335, 0.215, 0.150, -0.030),
              (1.345 - pelerine, 0.205 + pelerine * 0.35, 0.160 + pelerine * 0.18, -0.028)]
        m.gaine([anneau(y, p, q, z=z, n=12, phase=0) for y, p, q, z in rs], couleur, envers=assombrie(couleur))


def cape(m, couleur, bas=0.34, large=1.0, envers=None, dechire=0.0, col=None, n=9, bord=None):
    """Cape agrafée aux épaules ; son bas suit l'os « cape ». col : fourrure."""
    m.poids = CAPE
    rs = [(1.405, 0.135, 0.105, -0.024, 48), (1.345, 0.225 * large, 0.150, -0.030, 66), (1.22, 0.245 * large, 0.180, -0.030, 92),
          (1.02, 0.250 * large, 0.200, -0.030, 104), (0.78, 0.268 * large, 0.232, -0.036, 110), (0.56, 0.290 * large, 0.262, -0.042, 113),
          (bas, 0.310 * large, 0.290, -0.048, 115)]
    a = [anneau(y, p, q, z=z, n=n, ouvert=o) for y, p, q, z, o in rs if y >= bas]
    for k in range(2, len(a)):
        # Plis : un point sur deux rentre.
        a[k][:, 2] = -0.03 + (a[k][:, 2] + 0.03) * (1 - 0.10 * (np.arange(n) % 2) * (k / len(a)))
    if dechire:
        a[-1][:, 1] += m.r.uniform(0, dechire, n) * (np.arange(n) % 2 * 1.5 + 0.3)
    m.gaine(a, couleur, ferme=False, dehors=(0, 0.3, -1), envers=assombrie(couleur, k=0.55) if envers is None else envers)
    if bord:
        m.gaine([a[-1] + v3(0, 0.050, -0.004), a[-1] - v3(0, 0.002, 0.006)], bord, ferme=False, dehors=(0, 0, -1), envers=bord)
    if col:
        m.poids = rigide("dos3")
        m.gaine([anneau(1.330, 0.235 * large, 0.165, z=-0.032, phase=0), anneau(1.395, 0.222 * large, 0.160, z=-0.032, phase=0),
                 anneau(1.435, 0.120, 0.100, z=-0.024, phase=0)], col, "foin", lisse=False)


def tabard(m, couleur, bas=0.56, bord=None, signe=None):
    """Chasuble d'armes : deux pans, devant et derrière, sur la cotte."""
    m.poids = liens_tabard
    prof = [(1.405, 0.075, 0.060), (1.34, 0.115, 0.098), (1.25, 0.125, 0.132), (1.13, 0.118, 0.128), (1.02, 0.112, 0.116), (0.93, 0.116, 0.122),
            (0.84, 0.122, 0.134), (0.70, 0.132, 0.158), (bas, 0.140, 0.176)]
    for av in (1, -1):
        rs = np.array([[(x * w, y, -0.02 + av * (z * (1 - 0.22 * x * x) + 0.004)) for x in (-1, -0.5, 0, 0.5, 1)] for y, w, z in prof])
        m.gaine(rs, couleur, ferme=False, dehors=(0, 0, av), envers=assombrie(couleur))
        if bord:
            m.gaine([rs[-1] + v3(0, 0.045, 0.005 * av), rs[-1] + v3(0, -0.004, 0.006 * av)], bord, ferme=False, dehors=(0, 0, av))
    if signe:
        m.bloc((0, 1.17, 0.114), (0.036, 0.20, 0.012), signe, "tissu")
        m.bloc((0, 1.20, 0.114), (0.135, 0.036, 0.012), signe, "tissu")


# --- Armures et coiffes -------------------------------------------------------------------------


def plastron(m, couleur=FER_NOIR, bord=None):
    """Cuirasse bombée, à arête."""
    m.poids = DOS
    rs = []
    for y, a, b, z in TRONC[1:7]:
        r = anneau(y, a * 1.10, b * 1.16, z=z, phase=np.pi / 2)
        r[0, 2] += 0.022
        rs.append(r)
    m.gaine(rs, couleur, "fer", lisse=False)
    if bord:
        for y, a, b, z in (TRONC[1], TRONC[6]):
            m.gaine([anneau(y - 0.018, a * 1.14, b * 1.22, z=z, phase=np.pi / 2), anneau(y + 0.018, a * 1.13, b * 1.20, z=z, phase=np.pi / 2)], bord, "fer", lisse=False)


def spalieres(m, couleur=FER_NOIR, gros=1.0, bord=None, pointes=0):
    """Épaulières à deux lames."""
    y, z = 1.352, -0.060
    for c, s in (("g", 1), ("d", -1)):
        m.poids = chaine("x", [(0.10, "epaule_" + c), (0.36, "bras_" + c)])
        rond = lambda x, r, h=0.0: anneau(x * s, r * gros, y=y + h, z=z, n=8, axe="x")  # noqa: E731, B023
        m.gaine([rond(0.125, 0.075, 0.012), rond(0.165, 0.112, 0.010), rond(0.235, 0.122, 0.004), rond(0.300, 0.108)], couleur, "fer", lisse=False, envers=NOIR)
        m.gaine([rond(0.285, 0.100), rond(0.370, 0.088)], couleur, "fer", lisse=False, envers=NOIR)
        if bord:
            m.gaine([rond(0.288, 0.113), rond(0.312, 0.111)], bord, "fer", lisse=False)
        for k in range(pointes):
            a = 0.9 - 0.75 * k
            o = v3(0.225 * s, y + 0.115 * gros * np.cos(a), z + 0.115 * gros * np.sin(a))
            m.ligne([o, o + v3(0.35 * s, np.cos(a), np.sin(a)) * 0.105 * gros], [0.024 * gros, 0.0], OS_BLANC, n=5)


def bras_armure(m, couleur=FER_NOIR, coude=None, gros=1.0):
    for c, s in (("g", 1), ("d", -1)):
        m.poids = liens_bras(c)
        m.gaine([anneau(x * s, r * gros, y=1.349, z=-0.067, n=7, axe="x")
                 for x, r in ((0.30, 0.078), (0.44, 0.068), (0.50, 0.066), (0.58, 0.066), (0.66, 0.056), (0.73, 0.072))], couleur, "fer", lisse=False, envers=NOIR)
        m.poids = rigide("avant_" + c)
        m.bille((0.475 * s, 1.349, -0.082), 0.072 * gros, coude or couleur, "fer", n=0, ecrase=(0.9, 1, 1.0), lisse=False)
        poing(m, c, couleur, "fer", gros=1.12)


def jambes_armure(m, couleur=FER_NOIR, genou=None, gros=1.0):
    prof = [(0.88, 0.100, 0.085), (0.74, 0.096, 0.10), (0.58, 0.082, 0.105), (0.50, 0.074, 0.105), (0.44, 0.072, 0.105), (0.33, 0.076, 0.105),
            (0.18, 0.060, 0.105), (0.085, 0.064, 0.105)]
    for c, s in (("g", 1), ("d", -1)):
        m.poids = liens_jambe(c)
        m.gaine([anneau(y, r * gros, x=x * s, z=-0.008, n=7) for y, r, x in prof], couleur, "fer", lisse=False)
        m.poids = rigide("jambe_" + c)
        m.bille((0.105 * s, 0.485, 0.042), 0.066 * gros, genou or couleur, "fer", n=0, ecrase=(1, 1.1, 0.8), lisse=False)
        soulier(m, c, couleur, "fer", long=0.03, large=1.08)


def tassettes(m, couleur=FER_NOIR, bas=0.70, large=0.215):
    jupe(m, couleur, bas=bas, large=large, mat="fer", n=10, haut=0.93, etages=2, lisse=False, envers=NOIR)


def chapel(m, couleur=ACIER, bord=0.225):
    """Chapel de fer : large bord rabattu, calotte ronde."""
    m.poids = TETE
    rond = lambda y, a, b: anneau(y, a, b, z=-0.006, n=12)  # noqa: E731
    m.gaine([rond(1.610, bord, bord * 1.06), rond(1.655, 0.142, 0.160)], couleur, "fer", lisse=False, envers=assombrie(couleur, "fer", 0.4))
    m.gaine([rond(1.655, 0.142, 0.160), rond(1.725, 0.128, 0.146), rond(1.780, 0.074, 0.088), rond(1.80, 0, 0)], couleur, "fer")
    m.gaine([rond(1.650, 0.147, 0.165), rond(1.676, 0.144, 0.162)], assombrie(couleur, "fer", 0.72), "fer", lisse=False)


def camail(m, couleur=FER_NOIR):
    """Coiffe de mailles qui descend sur les épaules."""
    m.poids = TETE
    m.gaine([anneau(1.470, 0.106, 0.118, z=0.004, n=11, ouvert=26), anneau(1.550, 0.122, 0.140, z=-0.002, n=11, ouvert=44),
             anneau(1.640, 0.124, 0.143, z=-0.006, n=11, ouvert=42), anneau(1.700, 0.110, 0.130, z=-0.012, n=11, ouvert=30)],
            couleur, "fer", ferme=False, dehors=(0, 0.3, -1), envers=NOIR)
    m.poids = DOS
    m.gaine([anneau(1.475, 0.104, 0.112, z=0.0), anneau(1.415, 0.130, 0.118, z=-0.018), anneau(1.345, 0.200, 0.140, z=-0.028)], couleur, "fer")


def heaume(m, couleur=FER_NOIR, laiton=OR, plume=SANG, cornes=0.0, yeux=None):
    """Grand heaume à fente, croix de laiton, plumet ou cornes."""
    m.poids = TETE
    rond = lambda y, a, b, z=0.0: anneau(y, a, b, z=z, phase=np.pi / 2)  # noqa: E731
    m.gaine([rond(1.415, 0.118, 0.128, 0.004), rond(1.470, 0.132, 0.150, 0.004), rond(1.600, 0.138, 0.160), rond(1.700, 0.130, 0.150, -0.004),
             rond(1.768, 0.092, 0.108, -0.008), rond(1.790, 0, 0, -0.008)], couleur, "fer", lisse=False, bouts=(1, 0))
    # Fente des yeux, noire, où luisent parfois deux braises.
    m.gaine([rond(y, 0.1415, 0.1645)[[8, 9, 0, 1, 2]] for y in (1.592, 1.622)], ORBITE, "uni", ferme=False, dehors=(0, 0, 1), lisse=False)
    if yeux:
        for s in (-1, 1):
            m.bloc((0.042 * s, 1.607, 0.154), (0.040, 0.020, 0.012), yeux, "uni", lueur=1.9)
    if laiton:
        m.gaine([[(-0.014, y, z), (0.014, y, z), (0.014, y, z - 0.03), (-0.014, y, z - 0.03)] for y, z in ((1.425, 0.146), (1.480, 0.168), (1.592, 0.174))],
                laiton, "fer", lisse=False, bouts=(1, 1))
        m.gaine([rond(1.630, 0.1405, 0.1625), rond(1.652, 0.1405, 0.1625)], laiton, "fer", lisse=False)
    if plume:
        plumet(m, (0, 1.785, -0.01), plume)
    if cornes:
        for s in (-1, 1):
            corne(m, (0.115 * s, 1.675, -0.01), s, cornes)


def corne(m, o, s, taille=1.0, couleur=OS_BLANC, dresse=1.0):
    o = np.array(o, float)
    pts = [(0, 0, 0), (0.085, 0.020, 0), (0.150, 0.085 * dresse, 0.008), (0.165, 0.175 * dresse, 0.020), (0.135, 0.250 * dresse, 0.038)]
    m.ligne([o + v3(x * s, y, z) * taille for x, y, z in pts], [r * taille for r in (0.040, 0.034, 0.026, 0.015, 0.0)], couleur, n=6)


def plumet(m, o, couleur):
    """Panache couché vers l'arrière."""
    m.poids = TETE
    rs = []
    for (y, z), w, couche in (((-0.01, 0.0), 0.016, 0), ((0.075, 0.0), 0.040, 0), ((0.120, -0.060), 0.050, 1), ((0.085, -0.150), 0.038, 1), ((0.005, -0.215), 0.0, 1)):
        a = np.arange(6) * np.pi / 3
        rs.append(np.array(o, float) + np.stack([w * np.cos(a), y + w * np.sin(a) * (0.35 if couche else 0.14), z + w * np.sin(a) * (0.2 if couche else 0.9)], 1))
    m.gaine(rs, couleur)


def bassinet(m, couleur=ACIER, plume=None):
    """Casque ouvert, à pointe, pour les gardes du château."""
    m.poids = TETE
    rs = [(1.475, 0.118, 0.130, 0.0, 44), (1.560, 0.130, 0.150, -0.004, 46), (1.640, 0.132, 0.152, -0.008, 40), (1.700, 0.118, 0.138, -0.016, 10),
          (1.765, 0.070, 0.086, -0.026, 0)]
    a = [anneau(y, p, q, z=z, n=11, ouvert=o) for y, p, q, z, o in rs]
    a.append(np.tile(v3(0, 1.850, -0.050), (11, 1)))
    m.gaine(a, couleur, "fer", ferme=False, dehors=(0, 0.5, -1), envers=NOIR)
    if plume:
        plumet(m, (0, 1.82, -0.05), plume)


def salade(m, couleur=FER_NOIR, crete=SANG):
    """Casque bas, à couvre-nuque et crête."""
    m.poids = TETE
    rs = [(1.600, 0.145, 0.168, -0.016, 0), (1.650, 0.142, 0.163, -0.012, 0), (1.725, 0.116, 0.136, -0.014, 0), (1.785, 0.048, 0.070, -0.016, 0)]
    a = [anneau(y, p, q, z=z, n=11, ouvert=o) for y, p, q, z, o in rs]
    a[0][3:8] += v3(0, -0.055, -0.050)
    a.append(np.tile(v3(0, 1.798, -0.016), (11, 1)))
    m.gaine(a, couleur, "fer", ferme=False, dehors=(0, 0.5, -0.4), envers=NOIR)
    # Crête : une bande étroite qui suit la calotte.
    ligne = ((1.66, 0.156), (1.76, 0.100), (1.822, -0.01), (1.77, -0.120), (1.66, -0.178))
    m.gaine([[(-0.012, y - 0.04, z * 0.88), (-0.012, y, z), (0.012, y, z), (0.012, y - 0.04, z * 0.88)] for y, z in ligne], crete, lisse=False, bouts=(1, 1))


def chapeau_paille(m, couleur="#d9b45c", bord=0.245, ruban=None):
    m.poids = TETE
    rond = lambda y, a, b: anneau(y, a, b, z=-0.010, n=12)  # noqa: E731
    m.gaine([rond(1.640, bord, bord * 1.02), rond(1.676, 0.150, 0.166)], couleur, "foin", envers=assombrie(couleur, "foin", 0.6))
    m.gaine([rond(1.672, 0.136, 0.152), rond(1.755, 0.112, 0.126), rond(1.775, 0, 0)], couleur, "foin")
    if ruban:
        m.gaine([rond(1.675, 0.140, 0.156), rond(1.705, 0.133, 0.149)], ruban)


def coiffe(m, couleur=CREME):
    """Coiffe de toile nouée, qui couvre la nuque."""
    m.poids = TETE
    rs = [(1.425, 0.095, 0.105, -0.045, 78), (1.520, 0.120, 0.138, -0.020, 66), (1.620, 0.128, 0.150, -0.014, 54), (1.700, 0.116, 0.136, -0.018, 34),
          (1.755, 0.072, 0.090, -0.024, 10)]
    a = [anneau(y, p, q, z=z, n=9, ouvert=o) for y, p, q, z, o in rs]
    a.append(np.tile(v3(0, 1.785, -0.030), (9, 1)))
    m.gaine(a, couleur, ferme=False, dehors=(0, 0.4, -1), envers=assombrie(couleur, k=0.6))


def beret(m, couleur, plume=None):
    m.poids = TETE
    m.gaine([anneau(1.672, 0.122, 0.140, z=-0.010), anneau(1.700, 0.168, 0.180, x=0.012, z=-0.016), anneau(1.752, 0.148, 0.158, x=0.018, z=-0.020),
             anneau(1.785, 0, 0, x=0.018, z=-0.020)], couleur)
    if plume:
        m.ligne([(-0.10, 1.70, 0.05), (-0.155, 1.79, -0.02), (-0.150, 1.83, -0.12)], [0.012, 0.022, 0.0], plume, "tissu", n=5)


# --- Armes et outils ------------------------------------------------------------------------------
# Tenus dans le poing : le manche suit z, le tranchant regarde vers l'extérieur du corps.

X, Z = v3(1, 0, 0), v3(0, 0, 1)


def main_droite(m):
    m.poids = rigide("objet_d")
    return REPOS["objet_d"]


def epee(m, lon=0.86, large=0.046, lame=ACIER, garde=OR, manche=CUIR_SOMBRE):
    o = main_droite(m)
    m.baton(o - Z * 0.10, o + Z * 0.085, 0.021, manche, "tissu")
    m.bille(o - Z * 0.125, 0.036, garde, "fer", n=0, lisse=False)
    m.bloc(o + Z * 0.095, (0.24, 0.036, 0.034), garde, "fer")
    m.lame(o, [(0.11, large, 0.014), (lon * 0.8, large * 0.82, 0.012), (lon, 0.0, 0.0)], lame)


def coutelas(m, lame=ROUILLE):
    """Lame courte et large, ébréchée."""
    o = main_droite(m)
    m.baton(o - Z * 0.10, o + Z * 0.09, 0.022, CUIR_SOMBRE, "tissu")
    m.plaque([(0.022, 0.09), (0.030, 0.50), (-0.012, 0.62), (-0.075, 0.55), (-0.092, 0.40), (-0.062, 0.33), (-0.070, 0.22), (-0.040, 0.09)], o, X, Z, 0.020, lame,
             tranche=ACIER)


def hache(m, fer=FER_NOIR, tranchant=ACIER, manche=0.56, taille=1.0, double=False, bois=CUIR):
    o = main_droite(m)
    h, t = manche, taille
    m.baton(o - Z * 0.30 * t, o + Z * (h + 0.06), 0.022 * min(1.3, t), bois)
    for s in (-1, 1) if double else (-1,):
        m.plaque([(0.0, h - 0.02 * t), (0.06 * s * t, h - 0.075 * t), (0.165 * s * t, h - 0.155 * t), (0.205 * s * t, h - 0.02 * t), (0.165 * s * t, h + 0.115 * t),
                  (0.06 * s * t, h + 0.035 * t)], o, X, Z, 0.034 * t, fer)
        m.plaque([(0.188 * s * t, h - 0.02 * t), (0.150 * s * t, h - 0.140 * t), (0.185 * s * t, h - 0.185 * t), (0.232 * s * t, h - 0.02 * t),
                  (0.185 * s * t, h + 0.145 * t), (0.150 * s * t, h + 0.100 * t)], o, X, Z, 0.020 * t, tranchant)
    if not double:
        m.bloc(o + v3(0.035 * t, 0, h - 0.02), v3(0.05, 0.05, 0.075) * t, fer, "fer")


def masse(m, fer=FER_NOIR):
    o = main_droite(m)
    m.baton(o - Z * 0.16, o + Z * 0.50, 0.022, CUIR)
    c = o + Z * 0.54
    m.bille(c, 0.078, fer, "fer", n=1, lisse=False)
    for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0.7, 0.7, 0.4), (-0.7, 0.7, 0.4), (0.7, -0.7, 0.4), (-0.7, -0.7, 0.4)):
        d = np.array(d, float) / np.linalg.norm(d)
        m.ligne([c + d * 0.06, c + d * 0.135], [0.022, 0.0], ACIER, "fer", n=4)


def dague(m):
    o = main_droite(m)
    m.baton(o - Z * 0.07, o + Z * 0.07, 0.020, CUIR_SOMBRE, "tissu")
    m.bloc(o + Z * 0.078, (0.12, 0.030, 0.026), FER_NOIR, "fer")
    m.lame(o, [(0.09, 0.034, 0.012), (0.34, 0.026, 0.010), (0.46, 0, 0)], ACIER)


def hampe(m, bas=-0.90, haut=1.90, hallebarde=False):
    """Pique, ou hallebarde."""
    o = main_droite(m)
    m.baton(o + Z * bas, o + Z * haut, 0.021, "#a97c4c")
    m.lame(o, [(haut - 0.10, 0.030, 0.030), (haut, 0.028, 0.028)], ACIER)
    m.lame(o, [(haut, 0.020, 0.018), (haut + 0.085, 0.052, 0.018), (haut + 0.30, 0, 0)], "#c9ced6")
    if hallebarde:
        h = haut - 0.02
        m.plaque([(0, h), (-0.05, h - 0.09), (-0.20, h - 0.15), (-0.235, h + 0.01), (-0.17, h + 0.12), (-0.05, h + 0.05)], o, X, Z, 0.024, ACIER)
        m.plaque([(0, h - 0.04), (0.06, h - 0.05), (0.18, h - 0.09), (0.06, h + 0.03), (0, h + 0.04)], o, X, Z, 0.024, ACIER)


def crosse(m, lueur="#58e04a", bas=-1.02, haut=0.66):
    """Bâton de nécromancien : un crâne cornu où brûle une flamme verte."""
    o = main_droite(m)
    m.ligne([o + v3(0.010 * np.sin(k * 2.1), 0.010 * np.cos(k * 1.7), z) for k, z in enumerate(np.linspace(bas, haut, 6))],
            [0.024, 0.026, 0.023, 0.025, 0.024, 0.030], "#4a3a30", "planches")
    c = o + Z * (haut + 0.075)
    m.bille(c, 0.085, OS_BLANC, ecrase=(0.88, 1.0, 1.0))
    for s in (-1, 1):
        m.bille(c + v3(0.034 * s, 0.066, 0.004), 0.024, lueur, n=0, lueur=1.9)
        corne(m, c + v3(0.060 * s, 0, 0.030), s, 0.72, "#8d8268", dresse=0.0)
    m.bille(c + Z * 0.15, 0.050, lueur, n=0, lueur=1.9, lisse=False, ecrase=(0.8, 0.8, 1.5))


def boutefeu(m):
    o = main_droite(m)
    m.baton(o - Z * 0.35, o + Z * 0.62, 0.018, CUIR)
    m.bille(o + Z * 0.65, 0.034, "#ff9a3c", n=0, lueur=1.9)


def louche(m):
    o = main_droite(m)
    m.baton(o - Z * 0.62, o + Z * 0.30, 0.020, "#8a6238")


def arc(m, bois="#8a5a30"):
    """Arc long dans la main gauche ; corde et flèche suivent l'os « corde »."""
    o, encoche = REPOS["objet_g"], REPOS["corde"]
    m.poids = tient = rigide("objet_g")
    suit = rigide("corde")
    z = np.linspace(-0.66, 0.66, 9)
    x = -0.165 * (np.abs(z) / 0.66) ** 1.8
    m.ligne([o + v3(a, 0, b) for a, b in zip(x, z)], list(0.021 * (1 - 0.62 * (np.abs(z) / 0.66) ** 2)), bois, "planches")
    m.baton(o - Z * 0.065, o + Z * 0.065, 0.027, CUIR_SOMBRE, "tissu")
    m.poids = lambda p: np.array([(suit if abs(q[2] - o[2]) < 0.2 else tient)(q[None])[0] for q in p])
    for s in (-1, 1):
        m.ligne([o + v3(-0.165, 0, 0.66 * s), encoche], [0.006, 0.006], "#efe6cf", n=3)
    m.poids = suit
    m.ligne([encoche, encoche + X * 0.74], [0.009, 0.009], "#c79c62", "planches", n=4)
    m.ligne([encoche + X * 0.72, encoche + X * 0.755, encoche + X * 0.86], [0.006, 0.022, 0.0], ACIER, "fer", n=4)
    for a in (0.0, 2.1, 4.2):
        d = v3(0, np.cos(a), np.sin(a)) * 0.040
        q = [encoche + X * 0.02, encoche + X * 0.17, encoche + X * 0.13 + d, encoche + X * 0.02 + d]
        m.poly(q, "tissu", teinte("#f0e9da"))
        m.poly(q[::-1], "tissu", teinte("#f0e9da"))


def carquois(m, cuir=CUIR, plumes="#efe8d8"):
    m.poids = rigide("dos3")
    a, b = v3(0.075, 0.98, -0.165), v3(-0.105, 1.40, -0.185)
    m.baton(a, b, 0.052, cuir, "tissu", n=7, r2=0.062)
    d = (b - a) / np.linalg.norm(b - a)
    lat = base_vers(d)
    for k in range(5):
        o = b + lat[:, 0] * 0.030 * np.cos(k * 1.3) + lat[:, 2] * 0.030 * np.sin(k * 1.3)
        m.baton(o, o + d * 0.055, 0.006, "#c79c62", n=3)
        m.baton(o + d * 0.05, o + d * 0.145, 0.019, plumes, "tissu", n=4, r2=0.013)
    # Courroie en travers de la poitrine.
    m.poids = DOS
    haut, bas = v3(-0.12, 1.385, 0.035), v3(0.125, 0.99, 0.098)
    pts = [haut + (bas - haut) * t + v3(0, 0, 0.040 * np.sin(np.pi * t) + 0.010) for t in np.linspace(0, 1, 5)]
    m.gaine([[p + v3(-0.020, -0.012, 0), p + v3(0.020, 0.012, 0)] for p in pts], CUIR_SOMBRE, ferme=False, dehors=(0, 0, 1))


def bouclier(m, champ=SANG_SOMBRE, bord=FER_NOIR, signe=OS_BLANC, motif="pal", taille=1.0):
    """Écu au bras gauche : il regarde vers +y, sa pointe vers -z."""
    m.poids = rigide("objet_g")
    o = REPOS["objet_g"] + v3(0, 0.055, 0)
    # Galbe : les flancs s'effacent vers l'arrière.
    pt = lambda x, z, leve=0.0: o + v3(x, 0.050 - 1.35 * x * x + leve, z) * taille  # noqa: E731
    rangs = [(0.27, 0.205), (0.15, 0.215), (0.0, 0.200), (-0.15, 0.150), (-0.27, 0.075), (-0.345, 0.0)]
    lignes = [[pt(x * w, z) for x in (-1, -0.5, 0, 0.5, 1)] for z, w in rangs]
    m.gaine(lignes, champ, ferme=False, dehors=(0, 1, 0), envers=CUIR)
    contour = [r[0] for r in lignes] + [r[-1] for r in lignes[-2::-1]] + [lignes[0][k] for k in (3, 2, 1, 0)]
    m.ligne(contour, [0.019 * taille] * len(contour), bord, "fer", n=5)
    bandes = []
    if motif in ("pal", "croix"):
        bandes.append([[pt(x, z, 0.007) for x in (-0.034, 0.034)] for z in (0.255, 0.0, -0.27)])
    if motif == "croix":
        bandes.append([[pt(x, z, 0.007) for x in (-0.185, -0.09, 0, 0.09, 0.185)] for z in (0.125, 0.060)])
    if motif == "griffe":
        for x in (-0.095, 0.0, 0.095):
            bandes.append([[pt(x + 0.35 * z + d, z + 0.03, 0.007) for d in (-e, e)] for z, e in ((0.19, 0.004), (0.04, 0.026), (-0.14, 0.003))])
    for b in bandes:
        m.gaine(b, signe, ferme=False, dehors=(0, 1, 0))


# --- Les gens du royaume ----------------------------------------------------------------------------


def archer():
    m = Perso(1)
    jambes(m, "#6f624a")
    tronc(m, CREME)
    jupe(m, CREME, bas=0.62)
    ceinture(m)
    bras(m, CREME, poignet=CUIR)
    tete(m)
    cheveux(m)
    capuche(m, BLEU, pelerine=0.11, pointe=0.16)
    carquois(m)
    arc(m)
    return m


def piquier():
    m = Perso(2)
    jambes(m, "#5a5f6b", tige=0.34)
    tronc(m, "#8f949d", "fer")
    jupe(m, "#8f949d", bas=0.66, mat="fer", large=0.205)
    bras(m, "#8f949d", "fer", main=PEAU_MATE, poignet=CUIR)
    tabard(m, BLEU, bas=0.56, bord=OR, signe=OR)
    ceinture(m, gros=1.24)
    spalieres(m, ACIER, 0.86)
    tete(m, PEAU_MATE)
    barbe(m, CHATAIN, 0.02)
    camail(m, "#7b808a")
    chapel(m)
    hampe(m)
    return m


def garde():
    m = Perso(3)
    jambes_armure(m, "#8d939e")
    tronc(m, "#8f949d", "fer")
    jupe(m, BLEU, bas=0.52, large=0.235)
    tabard(m, BLEU, bas=0.50, bord=OR, signe=OR)
    ceinture(m, gros=1.24)
    bras_armure(m, "#8d939e")
    spalieres(m, ACIER, 1.0, bord=OR)
    cape(m, BLEU_NUIT, bas=0.34, bord=OR)
    tete(m)
    barbe(m, BRUN, 0.0)
    bassinet(m, ACIER, plume="#efe8d8")
    hampe(m, bas=-1.02, haut=0.98, hallebarde=True)
    return m


def alchimiste():
    m = Perso(4)
    robe, bonnet, vert = "#465486", "#37436c", "#86b851"
    soulier(m, "g", CUIR_SOMBRE)
    soulier(m, "d", CUIR_SOMBRE)
    tronc(m, robe)
    jupe(m, robe, bas=0.07, large=0.265, etages=5)
    bras(m, robe, evase=0.42, jusque=0.70)
    tabard(m, "#8a6238", bas=0.46)
    ceinture(m, gros=1.25, boucle=vert)
    tete(m)
    cheveux(m, GRIS, longs=True)
    barbe(m, "#d6d0c4", 0.20)
    # Bonnet pointu, affaissé vers l'arrière.
    m.poids = TETE
    m.gaine([anneau(1.652, 0.186, 0.200, z=-0.012, n=11), anneau(1.676, 0.140, 0.158, z=-0.012, n=11)], bonnet, envers="#1c2547")
    m.gaine([anneau(y, a, b, z=z, n=9) for y, a, b, z in ((1.672, 0.134, 0.152, -0.012), (1.77, 0.098, 0.108, -0.022), (1.87, 0.056, 0.060, -0.050),
                                                         (1.93, 0.026, 0.028, -0.105), (1.93, 0, 0, -0.150))], bonnet)
    m.gaine([anneau(1.674, 0.139, 0.157, z=-0.012, n=9), anneau(1.708, 0.127, 0.144, z=-0.015, n=9)], vert)
    louche(m)
    return m


def artilleur():
    m = Perso(5)
    jambes(m, "#5d5142", tige=0.30)
    tronc(m, BLEU)
    jupe(m, BLEU, bas=0.66)
    tabard(m, "#7a5231", bas=0.52)
    ceinture(m, gros=1.24)
    bras(m, BLEU, avant=PEAU_MATE, main=PEAU_MATE)
    tete(m, PEAU_MATE)
    barbe(m, ROUX, 0.09)
    cheveux(m, ROUX)
    m.poids = TETE
    rond = lambda y, a, b: anneau(y, a, b, z=-0.012)  # noqa: E731
    m.gaine([rond(1.655, 0.136, 0.156), rond(1.735, 0.108, 0.124), rond(1.785, 0, 0)], ACIER, "fer")
    m.gaine([rond(1.640, 0.142, 0.162), rond(1.668, 0.138, 0.158)], CUIR_SOMBRE)
    boutefeu(m)
    return m


def servant():
    m = Perso(6)
    jambes(m, "#6b5b47", tige=0.0)
    tronc(m, CREME)
    jupe(m, CREME, bas=0.64)
    ceinture(m, BLEU_NUIT, boucle=None, ep=0.07)
    bras(m, CREME, avant=PEAU)
    tete(m)
    cheveux(m, BLOND)
    capuche(m, BLEU, pelerine=0.06, pointe=0.05)
    return m


def paysan():
    m = Perso(11)
    jambes(m, "#6a5a48", CUIR, tige=0.0)
    tronc(m, "#8d6e4a")
    jupe(m, "#8d6e4a", bas=0.60)
    ceinture(m, "#d6c69c", boucle=None, ep=0.035)
    bras(m, "#cdbb92", avant=PEAU_MATE, main=PEAU_MATE)
    tete(m, PEAU_MATE)
    barbe(m, CHATAIN, 0.04)
    cheveux(m)
    chapeau_paille(m, ruban="#7a3a2e")
    return m


def paysanne():
    m = Perso(12)
    robe, toile = "#84493a", "#d3c8ad"
    soulier(m, "g", CUIR)
    soulier(m, "d", CUIR)
    tronc(m, robe)
    jupe(m, robe, bas=0.09, large=0.290, etages=5)
    m.poids = liens_jupe
    m.gaine([[(x * w, y, -0.02 + z * (1 - 0.18 * x * x)) for x in (-1, -0.5, 0, 0.5, 1)]
             for y, w, z in ((0.90, 0.095, 0.124), (0.84, 0.105, 0.142), (0.66, 0.130, 0.196), (0.46, 0.145, 0.230), (0.27, 0.150, 0.254))],
            toile, ferme=False, dehors=(0, 0, 1))
    ceinture(m, toile, boucle=None, ep=0.04)
    bras(m, "#d8c9a4", avant=PEAU)
    tete(m)
    cheveux(m, BLOND, longs=True)
    coiffe(m, "#eee5cd")
    return m


def bucheron():
    m = Perso(13)
    jambes(m, "#5a4d3c")
    tronc(m, "#5b6b45")
    jupe(m, "#5b6b45", bas=0.60)
    ceinture(m)
    bras(m, "#5b6b45", poignet=CUIR, main=PEAU_BRUNE)
    tete(m, PEAU_BRUNE)
    barbe(m, BRUN, 0.06)
    capuche(m, "#46572f", pelerine=0.09)
    hache(m, manche=0.50, taille=0.85)
    return m


def marchand():
    m = Perso(14)
    robe = "#6b6184"
    jambes(m, "#4a4458", CUIR, tige=0.0)
    tronc(m, robe, gros=1.10)
    jupe(m, robe, bas=0.36, large=0.262, etages=4)
    ceinture(m, gros=1.16)
    m.poids = rigide("hanches")
    m.bille((0.165, 0.86, 0.045), 0.060, CUIR, "tissu", ecrase=(1, 1.15, 0.8))
    bras(m, robe, evase=0.25, jusque=0.70)
    cape(m, "#8b7a56", bas=0.56, col="#c2a878")
    tete(m)
    barbe(m, GRIS, 0.03)
    cheveux(m, GRIS)
    beret(m, "#7a3a2e", plume="#efe8d8")
    return m


def moine():
    m = Perso(15)
    bure = "#6e5540"
    soulier(m, "g", CUIR)
    soulier(m, "d", CUIR)
    tronc(m, bure, gros=1.05)
    jupe(m, bure, bas=0.06, large=0.262, etages=5)
    ceinture(m, "#dccfa8", boucle=None, ep=0.030, gros=1.12)
    bras(m, bure, evase=0.45, jusque=0.70)
    tete(m)
    # Couronne de cheveux autour de la tonsure.
    m.poids = TETE
    m.gaine([anneau(1.590, 0.116, 0.136, z=-0.012, n=11, ouvert=58), anneau(1.655, 0.121, 0.142, z=-0.012, n=11, ouvert=30), anneau(1.698, 0.106, 0.124, z=-0.014, n=11, ouvert=16)],
            CHATAIN, "uni", ferme=False, dehors=(0, 0.3, -1), envers=CHATAIN)
    m.poids = DOS
    m.gaine([anneau(1.445, 0.090, 0.088, z=-0.014, n=11), anneau(1.415, 0.150, 0.130, z=-0.035, n=11), anneau(1.345, 0.190, 0.140, z=-0.045, n=11)], "#5c4635")
    return m


# --- L'armée des Ténèbres -----------------------------------------------------------------------------


def pillard(seed, tunique, coiffure, arme, manches=None):
    """Maraudeur décharné, en haillons : avant-bras et tibias à nu."""
    m = Perso(seed)
    for c, s in (("g", 1), ("d", -1)):
        m.poids = liens_bras(c)
        m.gaine([anneau(x * s, r, y=1.349, z=-0.067, n=6, axe="x") for x, r in ((0.40, 0.034), (0.455, 0.042), (0.51, 0.036), (0.60, 0.027), (0.70, 0.032))], OS_BLANC, "uni")
        a = [anneau(x * s, r, y=y, z=z, n=7, axe="x") for x, r, y, z in ((0.12, 0.070, 1.322, -0.030), (0.19, 0.080, 1.342, -0.055), (0.28, 0.072, 1.349, -0.065), (0.42, 0.074, 1.349, -0.067))]
        a[-1][:, 0] += m.r.uniform(-0.035, 0.035, 7)
        m.gaine(a, manches or tunique, envers=NOIR)
        poing(m, c, OS_BLANC)
        m.poids = liens_jambe(c)
        m.gaine([anneau(y, r, x=0.105 * s, z=-0.008, n=6) for y, r in ((0.60, 0.040), (0.50, 0.050), (0.44, 0.042), (0.30, 0.032), (0.12, 0.034), (0.08, 0.040))], OS_BLANC, "uni")
        a = [anneau(y, r, x=x * s, z=-0.01, n=8) for y, r, x in ((0.88, 0.094, 0.085), (0.72, 0.086, 0.10), (0.56, 0.082, 0.105), (0.47, 0.086, 0.105))]
        a[-1][:, 1] += m.r.uniform(-0.05, 0.05, 8)
        m.gaine(a, "#4d4236", envers=NOIR)
        soulier(m, c, OS_BLANC, "uni", large=0.86)
    tronc(m, tunique, gros=0.94)
    jupe(m, tunique, bas=0.54, large=0.225, dechire=0.10)
    ceinture(m, CUIR_SOMBRE, boucle=None, ep=0.05)
    m.poids = DOS
    m.bloc((0.06, 1.16, 0.095), (0.10, 0.10, 0.014), LAINE, "tissu", rot=tourner("z", 0.2) @ tourner("y", 0.25))
    crane(m)
    if coiffure:
        capuche(m, coiffure, pelerine=0.10, pointe=0.10)
    else:
        # Bandeau et foulard rouges, crâne nu.
        m.poids = TETE
        m.gaine([anneau(1.632, 0.119, 0.134, z=-0.008), anneau(1.668, 0.117, 0.132, z=-0.010)], SANG)
        m.ligne([(0.02, 1.65, -0.14), (0.05, 1.60, -0.21), (0.04, 1.53, -0.25)], [0.018, 0.026, 0.0], SANG, "tissu", n=4)
        m.poids = DOS
        m.gaine([anneau(1.455, 0.086, 0.092, z=0.004, n=9), anneau(1.40, 0.142, 0.118, z=-0.012, n=9), anneau(1.35, 0.170, 0.128, z=-0.020, n=9)], SANG)
    arme(m)
    return m


def pillard_1():
    return pillard(21, "#6a4c38", SANG, coutelas)


def pillard_2():
    return pillard(22, "#6b3a31", "#5a3d2c", lambda m: hache(m, manche=0.44, taille=0.72, fer=ROUILLE))


def pillard_3():
    return pillard(23, "#57503f", None, masse, manches="#6b3a2e")


def homme_armes(seed, casque, arme, motif):
    """Soldat des Ténèbres : gambison rouge sombre matelassé, mailles, écu."""
    m = Perso(seed)
    cuir = "#33261f"
    jambes(m, "#433a38", cuir)
    tronc(m, SANG, gros=1.08, nuances=[1, 0.86, 1, 0.86, 1, 0.9, 1])
    jupe(m, SANG, bas=0.58, large=0.235)
    m.poids = liens_jupe
    m.gaine([anneau(0.60, 0.236, 0.216, z=-0.02, n=12, carre=0.08), anneau(0.565, 0.238, 0.219, z=-0.02, n=12, carre=0.08)], "#2f2622")
    ceinture(m, cuir, boucle=FER_NOIR, gros=1.16)
    bras(m, FER_NOIR, "fer", main=OS_BLANC, poignet=cuir)
    spalieres(m, FER_NOIR, 0.92)
    crane(m)
    camail(m, "#4c505a")
    casque(m)
    arme(m)
    bouclier(m, motif=motif)
    return m


def homme_armes_1():
    return homme_armes(31, lambda m: chapel(m, FER_NOIR, bord=0.215), lambda m: hache(m, manche=0.50, taille=0.95), "pal")


def homme_armes_2():
    return homme_armes(32, salade, masse, "griffe")


def eclaireur():
    """Éclaireur : léger, vert sombre, capuche, cape courte et dague."""
    m = Perso(41)
    drap, cuir = "#33472f", "#2b241d"
    jambes(m, "#3a3f34", cuir, tige=0.40)
    tronc(m, "#4a5a3c", gros=0.98)
    jupe(m, "#4a5a3c", bas=0.62, dechire=0.05)
    ceinture(m, cuir, boucle=FER_NOIR)
    bras(m, "#37402f", main=OS_BLANC, poignet=cuir)
    crane(m)
    cape(m, drap, bas=0.50, dechire=0.10, envers="#1f2a1d")
    capuche(m, drap, pelerine=0.08, pointe=0.16)
    dague(m)
    return m


def chevalier_noir():
    m = Perso(51)
    laiton, clair = "#8a7a52", "#777c88"
    jambes_armure(m, FER_NOIR, genou=clair)
    tronc(m, "#3a3c46", "fer")
    jupe(m, SANG_SOMBRE, bas=0.50, large=0.232)
    tassettes(m, FER_NOIR, bas=0.72, large=0.222)
    plastron(m, FER_NOIR, bord=laiton)
    bras_armure(m, FER_NOIR, coude=clair)
    spalieres(m, FER_NOIR, 1.08, bord=laiton)
    cape(m, SANG_SOMBRE, bas=0.42, envers="#2c0f0e")
    heaume(m, FER_NOIR, laiton="#a08a52", plume=SANG, yeux=BRAISE)
    epee(m, lon=0.92, garde=laiton)
    bouclier(m, "#2c2d35", laiton, SANG, "croix", taille=1.12)
    return m


def champion():
    """Champion : colosse en armure dorée, heaume à cornes, fourrure et grande hache double."""
    m = Perso(61)
    dore, bronze, maille = "#a8854a", "#5f4a28", "#75674d"
    jambes_armure(m, maille, genou=dore, gros=1.08)
    tronc(m, "#4a4033", "fer", gros=1.04)
    jupe(m, "#3c2a22", bas=0.52, large=0.240)
    tassettes(m, dore, bas=0.70, large=0.236)
    plastron(m, dore, bord=bronze)
    bras_armure(m, maille, coude=dore, gros=1.10)
    spalieres(m, dore, 1.28, bord=bronze, pointes=2)
    cape(m, "#4a2a1f", bas=0.40, col="#7d6a50", envers="#2a1711")
    heaume(m, dore, laiton=bronze, plume=None, cornes=1.15, yeux=BRAISE)
    hache(m, fer="#6d6a66", manche=0.92, taille=1.30, double=True, bois=CUIR_SOMBRE)
    return m


def necromancien():
    m = Perso(71)
    robe, drap, etole, vert = "#33543a", "#223a29", "#1d211d", "#58e04a"
    soulier(m, "g", NOIR)
    soulier(m, "d", NOIR)
    tronc(m, robe, gros=1.04)
    jupe(m, robe, bas=0.05, large=0.285, etages=5, dechire=0.05)
    m.poids = liens_jupe
    m.gaine([[(x * w, y, -0.02 + z) for x in (-1, 0, 1)] for y, w, z in ((0.93, 0.050, 0.130), (0.84, 0.056, 0.148), (0.62, 0.066, 0.205), (0.36, 0.076, 0.244))], etole,
            ferme=False, dehors=(0, 0, 1), envers=etole)
    for y, z in ((0.78, 0.148), (0.60, 0.194), (0.44, 0.222)):
        m.bloc((0, y, z), (0.050, 0.040, 0.012), OS_BLANC, rot=tourner("z", np.pi / 4))
    ceinture(m, etole, boucle=vert, gros=1.16)
    m.poids = rigide("hanches")
    for x in (-0.12, 0.13):
        m.bille((x, 0.86, 0.085), 0.044, OS_BLANC, ecrase=(0.9, 1, 1))
    bras(m, robe, evase=0.62, jusque=0.70, main=OS_BLANC)
    crane(m, yeux="#7cff5a")
    cape(m, drap, bas=0.20, dechire=0.10, envers="#14231a")
    capuche(m, drap, pelerine=0.12, pointe=0.18)
    crosse(m, vert)
    return m


def spectre():
    """Linceul vide : ni jambes ni visage, deux yeux pâles."""
    m = Perso(81)
    m.matiere = "spectre"
    pale = "#b9e2ee"
    tronc(m, pale, gros=1.02)
    m.poids = liens_spectre
    rs = [anneau(y, a, a * 0.86, z=-0.02 - 0.05 * k, n=12) for k, (y, a) in enumerate(((0.86, 0.156), (0.68, 0.196), (0.48, 0.226), (0.28, 0.236), (0.10, 0.215)))]
    rs[-1][:, 1] += m.r.uniform(-0.10, 0.10, 12) * (np.arange(12) % 2 * 2 - 1)
    m.gaine(rs, pale, envers="#6fa6bd")
    bras(m, pale, evase=0.70, jusque=0.70, main="#d6f2f7")
    m.poids = TETE
    m.bille((0, 1.60, 0.02), 0.110, "#1b3a4a", ecrase=(0.9, 1.1, 0.8))
    for s in (-1, 1):
        m.bille((0.040 * s, 1.612, 0.112), 0.026, "#eaffff", n=0, lueur=1.9)
    capuche(m, pale, pelerine=0.11, pointe=0.22, envers="#2b5a70")
    return m


def seigneur():
    """Seigneur des Ténèbres : armure hérissée, couronne de fer, cape immense, épée au fil incandescent."""
    m = Perso(91)
    acier, violet, nuit, feu = "#494553", "#563766", "#36233f", "#c45cff"
    jambes_armure(m, acier, genou=violet, gros=1.12)
    tronc(m, "#2e2a38", "fer", gros=1.06)
    jupe(m, nuit, bas=0.40, large=0.262, dechire=0.06)
    tassettes(m, acier, bas=0.66, large=0.250)
    plastron(m, acier, bord=violet)
    m.poids = DOS
    m.bille((0, 1.24, 0.140), 0.048, feu, n=0, ecrase=(1, 1.3, 0.6), lisse=False, lueur=1.9)
    bras_armure(m, acier, coude=violet, gros=1.12)
    spalieres(m, acier, 1.40, bord=violet, pointes=3)
    cape(m, nuit, bas=0.16, large=1.18, dechire=0.10, envers="#1d1026", n=11, col="#4a4048")
    heaume(m, acier, laiton=violet, plume=None, yeux="#ff4a2a")
    # Couronne de fer aux longues pointes, et deux grandes cornes.
    m.poids = TETE
    for k in range(7):
        a = np.pi / 2 + (k - 3) * 0.62
        d = v3(np.cos(a), 0, np.sin(a))
        o = v3(0.128 * d[0], 1.705, 0.148 * d[2] - 0.004)
        h = 0.17 - 0.022 * abs(k - 3)
        m.ligne([o, o + d * 0.022 + v3(0, h * 0.55, 0), o + d * 0.010 + v3(0, h, 0)], [0.026, 0.020, 0.0], "#8f8798", "fer", n=4)
    for s in (-1, 1):
        corne(m, (0.118 * s, 1.650, -0.02), s, 1.45, "#2f2a30", dresse=1.05)
    o = main_droite(m)
    m.baton(o - Z * 0.20, o + Z * 0.12, 0.026, "#2c0f0e", "tissu")
    m.bille(o - Z * 0.235, 0.048, feu, n=0, lueur=1.6, lisse=False)
    m.plaque([(0.0, 0.115), (0.20, 0.175), (0.17, 0.115), (0.0, 0.070), (-0.17, 0.115), (-0.20, 0.175)], o, X, Z, 0.045, violet)
    m.lame(o, [(0.14, 0.066, 0.020), (0.95, 0.058, 0.016), (1.18, 0, 0)], "#5b5566")
    m.lame(o, [(0.18, 0.018, 0.0225), (0.92, 0.012, 0.0185)], feu, "uni", lueur=1.9)
    return m


PERSONNAGES = {f.__name__: f for f in (
    archer, piquier, garde, alchimiste, artilleur, servant, paysan, paysanne, bucheron, marchand, moine, pillard_1, pillard_2, pillard_3,
    homme_armes_1, homme_armes_2, eclaireur, chevalier_noir, champion, necromancien, spectre, seigneur)}

SORTIE = Path(__file__).parents[2] / "assets" / "models" / "personnages"

# Vus de haut, ce sont la tête, les mains et l'arme qu'on reconnaît : elles sont grossies autour de leur os.
GROSSIR = {"tete": 1.26, "main_g": 1.22, "main_d": 1.22}
GROSSIR_ARME = {"objet_d": 1.24}
A_L_ARME_COURTE = ("pillard", "homme_armes", "eclaireur", "chevalier", "champion", "necromancien", "seigneur")


def styliser(m, facteurs):
    """Grossit ce qui est lié à certains os (les sommets partagés entre deux os suivent à moitié : rien ne se déchire)."""
    centre, gros = np.zeros((len(OS), 3)), np.zeros(len(OS))
    for os, k in facteurs.items():
        centre[NUMERO[os]], gros[NUMERO[os]] = REPOS[os], k - 1
    for i, lien in enumerate(m.liens):
        p = m.polys[i][0]
        a, b, w = lien[:, 0].astype(int), lien[:, 1].astype(int), lien[:, 2:3]
        q = p + (p - centre[a]) * gros[a][:, None] * w + (p - centre[b]) * gros[b][:, None] * (1 - w)
        m.polys[i] = (q,) + tuple(m.polys[i][1:])


def catalogue():
    """Tous les modèles : gens d'ici, monstres (monstres.py), bêtes (menagerie.py) et chefs (chefs.py)."""
    from chefs import CHEFS
    from menagerie import BETES
    from monstres import MONSTRES
    return {**PERSONNAGES, **MONSTRES, **BETES, **CHEFS}


def _fabriquer_un(nom):
    m = catalogue()[nom]()
    if not hasattr(m, "s"):
        # Les bêtes ont leur propre squelette, déjà aux bonnes proportions.
        styliser(m, {**GROSSIR, **(GROSSIR_ARME if nom.startswith(A_L_ARME_COURTE) else {})})
    m.ombrer(24, 0.30, sol=None, mini=0.35)
    # Taille du jeu ; la trame des étoffes est agrandie d'autant, pour rester nette de loin.
    m.polys = [(p * TAILLE, uv * 0.5, mat, t, l, n, c) for p, uv, mat, t, l, n, c in m.polys]
    ecrire(SORTIE / f"{nom}.glb", m.surfaces(lambda _: m.matiere), nom)
    return f"{nom} {m.triangles()} triangles"


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as ex:
        for ligne in ex.map(_fabriquer_un, sys.argv[1:] or list(catalogue())):
            print(ligne, flush=True)


if __name__ == "__main__":
    main()
