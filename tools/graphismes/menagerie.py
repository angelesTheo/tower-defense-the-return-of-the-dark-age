"""Corps des bêtes : loups, sanglier, ours, crabe géant, destriers et leurs cavaliers.

Leurs squelettes et leurs gestes sont dans betes.py. Lancement : avec les autres personnages,
voir personnages.py.
"""
import numpy as np

import personnages as P
from betes import CHEVAL, CRABE, LOUP, OURS, SANGLIER
from forge import tourner, v3
from personnages import ACIER, BRAISE, FER_NOIR, NOIR, OS_BLANC, SANG, SANG_SOMBRE, Perso, anneau, assombrie, teinte

IVOIRE = "#d9cda8"


class Bete(Perso):
    """Modèle lié à un squelette de bête."""

    def __init__(self, squelette, seed=1):
        super().__init__(seed)
        self.s = squelette
        self.poids = self.rigide(squelette.noms[0])

    def rigide(self, os):
        n = self.s.numero[os]
        return lambda p: np.tile([n, n, 1.0, 0.0], (len(p), 1))

    def le_long(self, axe, paliers):
        """Os qui se relaient le long de l'axe 1 (y) ou 2 (z). paliers : [(cote, os)…] croissants."""
        cotes = np.array([c for c, _ in paliers], float)
        nums = [self.s.numero[o] for _, o in paliers]

        def f(p):
            out = np.zeros((len(p), 4))
            for k, v in enumerate(p[:, axe]):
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

    def echine(self, extra=()):
        """Du bassin à la tête."""
        r = self.s.repos
        b, p, c, t = (r[n][2] for n in ("bassin", "poitrail", "cou", "tete"))
        self.poids = self.le_long(2, [(b + 0.05, "bassin"), (p - 0.12, "poitrail"), (p + 0.04, "poitrail"), (c + 0.06, "cou"), (t - 0.04, "tete")])

    def troncon(self, sections, couleur, mat="foin", n=10, bouts=(1, 1), nuances=None, lisse=True, ventre=None):
        """Corps : sections (z, demi-largeur, demi-hauteur, hauteur du centre) d'arrière en avant."""
        a = [anneau(z, r1, r2, y=y, axe="z", n=n, phase=0) for z, r1, r2, y in sections]
        self.gaine(a, couleur, mat, lisse, bouts=bouts, nuances=nuances)

    def patte(self, nom, cote, rayons, couleur, sabot, mat="foin", griffes=None, n=6, plat=1.0):
        """Patte à trois os. rayons : [(part de la hauteur, demi-largeur, demi-profondeur)…] du haut vers le bas."""
        r, base = self.s.repos, f"{nom}_{cote}_"
        h, b, p = (r[base + x] for x in ("haut", "bas", "pied"))
        fin = v3(p[0], 0.0, p[2] + self.s.pointe[base + "pied"])
        e = 0.07 * h[1]
        self.poids = self.le_long(1, [(p[1] - 0.02, base + "pied"), (p[1] + 0.04, base + "bas"), (b[1] - e, base + "bas"), (b[1] + e, base + "haut")])

        def axe(y):
            pts = [h + v3(0, 0.12, 0), h, b, p, fin]
            for u, v in zip(pts, pts[1:]):
                if v[1] <= y <= u[1]:
                    return u + (v - u) * (u[1] - y) / (u[1] - v[1] + 1e-9)
            return pts[0]
        rs = []
        for y, rx, rz in rayons:
            c = axe(y)
            rs.append(anneau(y, rx, rz, x=c[0], z=c[2], n=n))
        self.gaine(rs, couleur, mat, bouts=(1, 0))
        self.poids = self.rigide(base + "pied")
        k = rayons[-1][1]
        c = axe(rayons[-1][0])
        self.gaine([anneau(rayons[-1][0] + 0.01, k * 1.05, k * 1.10, x=c[0], z=c[2], n=n), anneau(0.0, k * 1.35 * plat, k * 1.7 * plat, x=fin[0], z=fin[2] + 0.01, n=n)],
                   sabot, "uni", lisse=False, bouts=(1, 1))
        for g in range(griffes or 0):
            x = fin[0] + k * 1.5 * (g - (griffes - 1) / 2) * 2 / griffes
            o = v3(x, 0.03, fin[2] + k * 1.7 * plat)
            self.ligne([o, o + v3(0, 0.005, 0.05), o + v3(0, -0.025, 0.09)], [0.014, 0.011, 0.0], IVOIRE, n=4)

    def yeux(self, x, y, z, r=0.022, couleur=BRAISE, dehors=0.5):
        self.poids = self.rigide("tete")
        for s in (-1, 1):
            self.bille((x * s, y, z), r, couleur, n=0, lueur=2.2)

    def oreilles(self, x, y, z, haut, large, couleur, incline=0.25, dedans=None):
        self.poids = self.rigide("tete")
        for s in (-1, 1):
            o = v3(x * s, y, z)
            self.gaine([[o + v3(-large * s, 0, 0.02), o + v3(large * s * 0.6, -0.02, -0.02), o + v3(0, 0, -large)],
                        [o + v3(incline * haut * s, haut, -0.02)] * 3], couleur, "foin", lisse=False)

    def touffe(self, a, b, r, couleur, n=5):
        """Mèche de poils raides."""
        self.gaine([[np.array(a, float) + v3(np.cos(t) * r, 0, np.sin(t) * r) for t in np.arange(n) * 2 * np.pi / n], [np.array(b, float)] * n],
                   couleur, "foin", lisse=False)


def loup(seed, pelage, dos, ventre):
    m = Bete(LOUP, seed)
    m.echine()
    m.troncon([(-0.60, 0.05, 0.06, 0.76), (-0.52, 0.115, 0.125, 0.755), (-0.38, 0.135, 0.150, 0.745), (-0.18, 0.115, 0.125, 0.735), (0.04, 0.135, 0.160, 0.715),
               (0.24, 0.155, 0.190, 0.710), (0.40, 0.135, 0.165, 0.765), (0.54, 0.105, 0.125, 0.86), (0.66, 0.085, 0.095, 0.95)], pelage)
    # Crinière hérissée, plus sombre, de la nuque aux reins.
    for k, z in enumerate(np.linspace(0.58, -0.44, 14)):
        haut = np.interp(z, [-0.52, -0.18, 0.24, 0.54, 0.66], [0.88, 0.855, 0.90, 0.985, 1.04])
        t = 1.0 - 0.055 * k
        for x in (-0.055, 0.055):
            m.touffe((x, haut - 0.045, z), (x * 1.15, haut + 0.035 * t, z - 0.17), 0.060, dos)
    # Poitrail plus clair.
    m.touffe((0, 0.66, 0.40), (0, 0.50, 0.36), 0.095, ventre, 7)
    m.poids = m.rigide("tete")
    m.troncon([(0.62, 0.095, 0.095, 0.965), (0.72, 0.112, 0.105, 0.975), (0.80, 0.092, 0.085, 0.965), (0.86, 0.052, 0.050, 0.945), (0.99, 0.040, 0.036, 0.935),
               (1.02, 0.024, 0.022, 0.940)], pelage, n=8)
    m.bille((0, 0.957, 1.025), 0.024, NOIR, n=0)
    m.troncon([(0.70, 0.10, 0.030, 1.045), (0.84, 0.060, 0.020, 1.005), (0.96, 0.026, 0.016, 0.965)], dos, n=6)
    for s in (-1, 1):
        for z in (0.93, 0.975):
            m.ligne([(0.026 * s, 0.915, z), (0.028 * s, 0.875, z + 0.006)], [0.011, 0.0], OS_BLANC, n=4)
    m.poids = m.rigide("machoire")
    m.troncon([(0.76, 0.060, 0.026, 0.895), (0.95, 0.030, 0.018, 0.868)], ventre, n=6)
    m.yeux(0.066, 0.995, 0.835, 0.019, "#ffd23a")
    m.oreilles(0.070, 1.045, 0.70, 0.135, 0.045, dos)
    for c in "gd":
        m.patte("av", c, [(0.72, 0.070, 0.095), (0.58, 0.060, 0.080), (0.45, 0.044, 0.056), (0.28, 0.034, 0.040), (0.10, 0.032, 0.036)], pelage, dos, griffes=2)
        m.patte("ar", c, [(0.78, 0.085, 0.130), (0.62, 0.080, 0.125), (0.46, 0.052, 0.070), (0.32, 0.036, 0.044), (0.22, 0.032, 0.040), (0.09, 0.030, 0.034)], pelage, dos, griffes=2)
    m.poids = m.le_long(2, [(-0.78, "queue2"), (-0.62, "queue1"), (-0.55, "queue1")])
    m.gaine([anneau(z, r, r, y=y, axe="z", n=7, phase=0) for z, r, y in ((-0.54, 0.040, 0.775), (-0.66, 0.066, 0.715), (-0.82, 0.076, 0.610), (-0.95, 0.050, 0.505), (-1.04, 0.0, 0.440))],
            pelage, "foin", nuances=[1, 1, 0.8, 0.6])
    return m


def loup_1():
    return loup(301, "#7d8088", "#3e4047", "#b9b7b1")


def loup_2():
    return loup(302, "#5c564f", "#2b2725", "#978d7d")


def sanglier():
    """Sanglier maudit : échine hérissée où couvent des braises, défenses énormes."""
    m = Bete(SANGLIER, 303)
    poil, crin = "#5a4334", "#2a1f1a"
    m.echine()
    m.troncon([(-0.62, 0.07, 0.09, 0.66), (-0.54, 0.165, 0.190, 0.645), (-0.34, 0.205, 0.235, 0.635), (-0.08, 0.215, 0.250, 0.640), (0.16, 0.225, 0.285, 0.665),
               (0.36, 0.205, 0.270, 0.690), (0.50, 0.170, 0.215, 0.700), (0.62, 0.140, 0.170, 0.700)], poil)
    for k, z in enumerate(np.linspace(0.62, -0.50, 13)):
        haut = np.interp(z, [-0.54, -0.34, 0.16, 0.36, 0.62], [0.82, 0.865, 0.945, 0.955, 0.865])
        t = 1.15 - 0.055 * k
        m.touffe((0, haut - 0.045, z), (0, haut + 0.15 * t, z - 0.10), 0.062, crin)
        if k % 3 == 1:
            m.bille((0, haut + 0.055, z - 0.02), 0.022, BRAISE, n=0, lueur=1.6)
    m.poids = m.rigide("tete")
    m.troncon([(0.58, 0.150, 0.165, 0.700), (0.70, 0.140, 0.150, 0.690), (0.84, 0.095, 0.105, 0.665), (1.00, 0.066, 0.070, 0.640), (1.08, 0.070, 0.074, 0.640), (1.10, 0.066, 0.070, 0.640)],
              poil, n=8, nuances=[1, 0.95, 0.85, 0.75, 0.75])
    m.troncon([(1.095, 0.058, 0.060, 0.640), (1.125, 0.054, 0.056, 0.640)], "#8a5f50", "uni", n=8)
    for s in (-1, 1):
        # Défenses recourbées.
        o = v3(0.062 * s, 0.600, 0.97)
        m.ligne([o, o + v3(0.060 * s, 0.010, 0.045), o + v3(0.095 * s, 0.095, 0.060), o + v3(0.080 * s, 0.185, 0.030)], [0.030, 0.028, 0.020, 0.0], IVOIRE, n=6)
    m.yeux(0.098, 0.745, 0.80, 0.022, "#ff4a1c")
    m.oreilles(0.105, 0.810, 0.62, 0.135, 0.050, crin, 0.5)
    for c in "gd":
        m.patte("av", c, [(0.70, 0.095, 0.130), (0.54, 0.078, 0.100), (0.40, 0.056, 0.066), (0.24, 0.042, 0.046), (0.08, 0.040, 0.044)], poil, NOIR)
        m.patte("ar", c, [(0.74, 0.115, 0.165), (0.56, 0.100, 0.140), (0.40, 0.062, 0.078), (0.26, 0.044, 0.050), (0.08, 0.040, 0.044)], poil, NOIR)
    m.poids = m.rigide("queue1")
    m.ligne([(0, 0.76, -0.58), (0.02, 0.70, -0.68), (-0.01, 0.62, -0.72)], [0.018, 0.013, 0.010], poil, n=5)
    m.touffe((-0.01, 0.63, -0.72), (-0.01, 0.52, -0.74), 0.026, crin, 4)
    return m


def ours():
    """Ours des neiges : masse fauve (blanche, elle se perdait dans la neige), bosse d'épaules, gueule sombre, griffes noires."""
    m = Bete(OURS, 304)
    poil, ombre, clair = "#5f3f1c", "#3a2614", "#8a6530"
    m.echine()
    m.troncon([(-0.86, 0.11, 0.14, 0.86), (-0.76, 0.250, 0.290, 0.855), (-0.52, 0.315, 0.350, 0.850), (-0.18, 0.315, 0.335, 0.840), (0.16, 0.325, 0.370, 0.880),
               (0.42, 0.315, 0.385, 0.925), (0.62, 0.250, 0.290, 0.960), (0.80, 0.200, 0.225, 0.985)], poil, n=12)
    for z in np.linspace(0.60, -0.60, 9):
        haut = np.interp(z, [-0.76, -0.52, 0.16, 0.42, 0.80], [1.14, 1.19, 1.245, 1.305, 1.205])
        for x in (-0.13, 0.0, 0.13):
            m.touffe((x, haut - 0.080 - 0.55 * x * x, z), (x * 1.2, haut + 0.004 - 0.9 * x * x, z - 0.24), 0.105, clair)
    m.poids = m.rigide("tete")
    m.troncon([(0.76, 0.195, 0.205, 0.995), (0.90, 0.200, 0.195, 1.005), (1.02, 0.160, 0.155, 0.985), (1.08, 0.098, 0.094, 0.945), (1.22, 0.082, 0.076, 0.925), (1.25, 0.066, 0.060, 0.928)],
              poil, n=10)
    m.bille((0, 0.965, 1.250), 0.042, NOIR, n=1, ecrase=(1.2, 0.8, 0.8))
    m.poids = m.rigide("machoire")
    m.troncon([(1.00, 0.095, 0.045, 0.855), (1.19, 0.062, 0.032, 0.832)], ombre, n=7)
    m.troncon([(1.02, 0.080, 0.016, 0.900), (1.20, 0.050, 0.012, 0.872)], "#5e2421", "uni", n=6)
    m.poids = m.rigide("tete")
    for s in (-1, 1):
        for z in (1.13, 1.19):
            m.ligne([(0.050 * s, 0.875, z), (0.052 * s, 0.815, z + 0.006)], [0.016, 0.0], IVOIRE, n=4)
        m.bille((0.145 * s, 1.170, 0.86), 0.066, poil, "foin", ecrase=(1, 1, 0.6))
        m.bille((0.147 * s, 1.170, 0.895), 0.036, ombre, "uni", ecrase=(1, 1, 0.5))
    m.yeux(0.098, 1.030, 1.055, 0.024, "#7fd8ff")
    for c in "gd":
        m.patte("av", c, [(1.00, 0.130, 0.185), (0.78, 0.125, 0.165), (0.50, 0.100, 0.120), (0.26, 0.092, 0.105), (0.10, 0.096, 0.110)], poil, ombre, griffes=4, plat=1.05, n=8)
        m.patte("ar", c, [(1.02, 0.150, 0.225), (0.78, 0.145, 0.205), (0.50, 0.108, 0.130), (0.24, 0.092, 0.105), (0.10, 0.092, 0.108)], poil, ombre, griffes=4, plat=1.05, n=8)
    m.poids = m.rigide("queue1")
    m.bille((0, 0.96, -0.88), 0.075, poil, "foin", ecrase=(1, 0.9, 1))
    return m


def crabe():
    """Crabe géant : carapace couverte de balanes, deux pinces inégales, yeux pédonculés."""
    m = Bete(CRABE, 305)
    carapace, sombre, dessous = "#9c4430", "#5f2b26", "#c9a07c"
    m.poids = m.rigide("corps")
    # Carapace large et bombée : un éventail de sections, d'arrière en avant.
    m.troncon([(-0.42, 0.13, 0.05, 0.36), (-0.34, 0.34, 0.12, 0.37), (-0.16, 0.50, 0.185, 0.385), (0.08, 0.565, 0.205, 0.395), (0.26, 0.50, 0.165, 0.390), (0.37, 0.36, 0.090, 0.375),
               (0.40, 0.26, 0.050, 0.365)], carapace, "roc", n=14, lisse=False)
    m.troncon([(-0.36, 0.26, 0.07, 0.275), (0.02, 0.42, 0.11, 0.255), (0.34, 0.28, 0.06, 0.280)], dessous, "uni", n=10)
    # Bord dentelé, et balanes posées sur le dos.
    for k in range(9):
        a = np.pi * (0.08 + 0.105 * k)
        for s in ((-1, 1) if k < 5 else ()):
            o = v3(0.52 * np.cos(a) * s, 0.40, 0.06 + 0.30 * np.sin(a))
            m.ligne([o, o + v3(0.10 * np.cos(a) * s, 0.035, 0.085 * np.sin(a))], [0.034, 0.0], sombre, "roc", n=4)
    for x, z, r in ((-0.20, -0.06, 0.066), (0.08, -0.18, 0.050), (0.26, 0.02, 0.058), (-0.05, 0.10, 0.044), (-0.33, 0.08, 0.040), (0.17, 0.18, 0.038)):
        y = 0.385 + 0.20 * np.sqrt(max(0.05, 1 - (x / 0.565) ** 2 - (z / 0.5) ** 2))
        m.gaine([anneau(y - 0.02, r, x=x, z=z, n=7), anneau(y + r * 0.9, r * 0.55, x=x, z=z, n=7), anneau(y + r * 0.45, r * 0.30, x=x, z=z, n=7)], "#cfc6b0", "roc", lisse=False)
    for s in (-1, 1):
        m.ligne([(0.10 * s, 0.43, 0.34), (0.125 * s, 0.56, 0.41)], [0.022, 0.018], sombre, n=5)
        m.bille((0.128 * s, 0.585, 0.415), 0.040, "#ffd890", n=1, lueur=0.9)
        m.bille((0.130 * s, 0.590, 0.446), 0.018, NOIR, n=0)
    for c, s in (("g", 1), ("d", -1)):
        gros = 1.25 if c == "d" else 0.95
        for k in range(3):
            a, b = m.s.repos[f"patte_{c}{k}"], m.s.repos[f"tibia_{c}{k}"]
            m.poids = m.rigide(f"patte_{c}{k}")
            m.gaine([_section(a - v3(0.05 * s, 0, 0), b, 0.040, 0.066), _section((a + b) / 2, b, 0.046, 0.078), _section(b, b + (b - a), 0.034, 0.052)], carapace, "roc", lisse=False, bouts=(1, 1))
            pied = v3(b[0] + 0.20 * s, 0.0, b[2] * 1.18)
            m.poids = m.rigide(f"tibia_{c}{k}")
            m.bille(b, 0.048, sombre, "roc", n=0)
            m.gaine([_section(b, pied, 0.036, 0.050), _section((b * 0.55 + pied * 0.45), pied, 0.030, 0.042), _section(pied, pied + (pied - b), 0.004, 0.004)], sombre, "roc", lisse=False)
        p1, p2, p3 = (m.s.repos[f"pince_{c}{i}"] for i in (1, 2, 3))
        m.poids = m.rigide(f"pince_{c}1")
        m.gaine([_section(p1 - (p2 - p1) * 0.2, p2, 0.055, 0.055), _section((p1 + p2) / 2, p2, 0.075 * gros, 0.080 * gros), _section(p2, p2 * 2 - p1, 0.060, 0.062)], carapace, "roc", lisse=False, bouts=(1, 1))
        m.poids = m.rigide(f"pince_{c}2")
        d = p3 - p2
        m.gaine([_section(p2, p3, 0.060, 0.065), _section(p2 + d * 0.40, p3, 0.130 * gros, 0.150 * gros), _section(p2 + d * 0.95, p3 + d, 0.125 * gros, 0.140 * gros), _section(p3 + d * 0.15, p3 + d, 0.080 * gros, 0.070 * gros)],
                carapace, "roc", lisse=False, bouts=(1, 1))
        m.ligne([p3 + v3(-0.055 * s * gros, -0.02, -0.02), p3 + v3(-0.085 * s * gros, -0.03, 0.14 * gros), p3 + v3(-0.030 * s * gros, -0.02, 0.27 * gros)],
                [0.060 * gros, 0.046 * gros, 0.0], dessous, "roc", n=6)
        m.poids = m.rigide(f"pince_{c}3")
        m.ligne([p3 + v3(0.050 * s * gros, 0.03, -0.03), p3 + v3(0.090 * s * gros, 0.05, 0.13 * gros), p3 + v3(0.020 * s * gros, 0.02, 0.27 * gros)],
                [0.062 * gros, 0.048 * gros, 0.0], dessous, "roc", n=6)
    return m


def _section(o, vers, r1, r2, n=6):
    """Anneau perpendiculaire à la direction o → vers."""
    from forge import base_vers
    d = base_vers(np.array(vers, float) - np.array(o, float))
    t = np.arange(n) * 2 * np.pi / n + np.pi / n
    return np.array(o, float) + np.outer(np.cos(t) * r1, d[:, 0]) + np.outer(np.sin(t) * r2, d[:, 2])


# --- Destriers --------------------------------------------------------------------------------------


# Où vont les os d'un personnage quand il monte à cheval.
SELLE = {"cou": "cav_tete", "tete": "cav_tete", "epaule_d": "cavalier", "bras_d": "cav_bras_d", "avant_d": "cav_avant_d", "main_d": "cav_avant_d",
         "objet_d": "lance", "epaule_g": "cavalier", "bras_g": "cav_bras_g", "avant_g": "cav_bras_g", "main_g": "cav_bras_g", "objet_g": "cav_bras_g",
         "cape": "cav_cape", "corde": "cavalier"}


def en_selle(m, cavalier):
    """Ajoute à la monture le haut du corps d'un personnage, assis sur la selle."""
    from gestes import OS
    monte = v3(0, CHEVAL.repos["cav_tete"][1] - 1.488 + 0.03, -0.035)
    num = {P.NUMERO[o]: CHEVAL.numero[SELLE.get(o, "cavalier")] for o in OS}
    for poly, lien in zip(cavalier.polys, cavalier.liens):
        lien = lien.copy()
        lien[:, 0] = [num[int(k)] for k in lien[:, 0]]
        lien[:, 1] = [num[int(k)] for k in lien[:, 1]]
        m.polys.append((poly[0] + monte,) + tuple(poly[1:]))
        m.liens.append(lien)


def cheval(m, robe, crin, housse, bord, metal, chanfrein=True, yeux=BRAISE):
    """Destrier caparaçonné : la housse d'étoffe couvre le corps, une plaque de fer protège la tête."""
    m.echine()
    m.troncon([(-0.90, 0.08, 0.11, 1.18), (-0.80, 0.225, 0.250, 1.160), (-0.58, 0.275, 0.300, 1.150), (-0.22, 0.270, 0.295, 1.130), (0.16, 0.270, 0.300, 1.130),
               (0.44, 0.250, 0.300, 1.150), (0.60, 0.170, 0.235, 1.230)], robe, "tissu", n=12)
    # Encolure dressée.
    m.poids = m.le_long(1, [(1.26, "poitrail"), (1.46, "cou"), (1.72, "cou"), (1.90, "tete")])
    m.gaine([anneau(y, a, b, z=z, n=10) for y, a, b, z in ((1.06, 0.170, 0.200, 0.50), (1.28, 0.150, 0.215, 0.58), (1.52, 0.115, 0.180, 0.70), (1.75, 0.092, 0.140, 0.84), (1.93, 0.082, 0.110, 0.95))],
            robe, "tissu", bouts=(0, 1))
    for k, y in enumerate(np.linspace(1.36, 1.98, 9)):
        z = np.interp(y, [1.28, 1.52, 1.75, 1.93], [0.41, 0.54, 0.72, 0.86])
        m.touffe((0.0, y, z), (0.06 * (-1) ** k, y + 0.035, z - 0.17), 0.058, crin)
    m.poids = m.rigide("tete")
    m.troncon([(0.88, 0.085, 0.105, 1.93), (1.00, 0.098, 0.115, 1.90), (1.16, 0.076, 0.088, 1.825), (1.32, 0.058, 0.066, 1.735), (1.42, 0.062, 0.062, 1.685), (1.46, 0.048, 0.046, 1.675)], robe, "tissu", n=8)
    if chanfrein:
        m.troncon([(0.94, 0.094, 0.060, 1.985), (1.02, 0.100, 0.070, 1.955), (1.18, 0.078, 0.050, 1.870), (1.36, 0.054, 0.036, 1.775)], metal, "fer", n=8, lisse=False)
        m.ligne([(0, 2.02, 1.00), (0, 2.10, 1.05), (0, 2.21, 1.10)], [0.032, 0.020, 0.0], metal, "fer", n=5)
    m.yeux(0.090, 1.930, 1.075, 0.020, yeux)
    m.oreilles(0.055, 2.010, 0.90, 0.125, 0.032, robe, 0.12)
    # Bride et rênes.
    m.gaine([anneau(1.34, 0.066, 0.075, y=1.725, axe="z", n=8, phase=0), anneau(1.37, 0.066, 0.075, y=1.712, axe="z", n=8, phase=0)], "#4c3322", "tissu", lisse=False)
    for c in "gd":
        m.patte("av", c, [(1.18, 0.105, 0.150), (0.98, 0.090, 0.120), (0.76, 0.062, 0.076), (0.50, 0.044, 0.050), (0.30, 0.046, 0.054), (0.12, 0.046, 0.054)], robe, NOIR, "tissu", n=7, plat=1.15)
        m.patte("ar", c, [(1.26, 0.130, 0.195), (1.02, 0.115, 0.165), (0.82, 0.076, 0.100), (0.52, 0.050, 0.060), (0.32, 0.042, 0.050), (0.12, 0.046, 0.054)], robe, NOIR, "tissu", n=7, plat=1.15)
    m.poids = m.rigide("queue1")
    m.gaine([anneau(z, r, r, y=y, axe="z", n=6, phase=0) for z, r, y in ((-0.84, 0.045, 1.33), (-0.96, 0.066, 1.22), (-1.08, 0.076, 0.98), (-1.10, 0.050, 0.72), (-1.12, 0, 0.55))], crin, "foin")
    # Housse : deux pans qui flottent sur la croupe et le poitrail.
    for z0, z1, os, bas in ((-0.86, -0.30, "bassin", 0.60), (0.10, 0.60, "poitrail", 0.62)):
        m.poids = m.rigide(os)
        for s in (-1, 1):
            rs = []
            for y, x in ((1.36, 0.17), (1.22, 0.285), (1.02, 0.320), (0.80, 0.345), (bas, 0.365)):
                ligne = []
                for k in range(6):
                    z = z0 + (z1 - z0) * k / 5
                    bout = 0.055 * (k % 2) if y == bas else 0.0
                    ligne.append((x * s * (0.86 if (z < -0.78 or z > 0.52) and y > 1.0 else 1.0), y + bout, z))
                rs.append(ligne)
            m.gaine(rs, housse, ferme=False, dehors=(s, 0.1, 0), envers=assombrie(housse))
            m.gaine([np.array(rs[-1]) + v3(0.004 * s, 0.05, 0), np.array(rs[-1]) + v3(0.006 * s, 0, 0)], bord, ferme=False, dehors=(s, 0, 0))
        m.gaine([[(x, 1.36 + 0.095 * (1 - (x / 0.17) ** 2), z) for x in np.linspace(-0.17, 0.17, 6)] for z in np.linspace(z0, z1, 4)], housse, ferme=False, dehors=(0, 1, 0))
    # Devant de la housse.
    m.poids = m.rigide("poitrail")
    m.gaine([[(x, y, z + 0.10 * (1 - (x / 0.30) ** 2)) for x in np.linspace(-0.28, 0.28, 5)] for y, z in ((1.26, 0.60), (1.05, 0.62), (0.84, 0.60), (0.66, 0.57))], housse, ferme=False, dehors=(0, 0, 1),
            envers=assombrie(housse))
    # Selle, et jambes du cavalier de part et d'autre.
    m.troncon([(-0.34, 0.165, 0.045, 1.440), (-0.30, 0.175, 0.075, 1.465), (-0.10, 0.150, 0.030, 1.455), (0.10, 0.130, 0.040, 1.460), (0.14, 0.110, 0.075, 1.480)], "#4c3322", "tissu", n=8)


def jambes_en_selle(m, couleur, metal=False, genou=None):
    mat = "fer" if metal else "tissu"
    m.poids = m.rigide("cavalier")
    for s in (-1, 1):
        h, k, p = v3(0.12 * s, 1.56, -0.08), v3(0.345 * s, 1.36, 0.22), v3(0.375 * s, 0.94, 0.10)
        m.gaine([_section(h, k, 0.105, 0.105, 7), _section((h + k) / 2, k, 0.100, 0.105, 7), _section(k, k + (k - h), 0.080, 0.082, 7)], couleur, mat, bouts=(1, 1), lisse=not metal)
        m.gaine([_section(k, p, 0.078, 0.082, 7), _section((k + p) / 2, p, 0.076, 0.080, 7), _section(p, p + (p - k), 0.052, 0.056, 7)], couleur, mat, bouts=(1, 1), lisse=not metal)
        m.bille(k, 0.092, genou or couleur, mat, n=0, lisse=False)
        m.gaine([[(p[0] - 0.045, y0, p[2] + z), (p[0] + 0.045, y0, p[2] + z), (p[0] + 0.04, y0 + h_, p[2] + z), (p[0] - 0.04, y0 + h_, p[2] + z)] for z, y0, h_ in ((-0.07, 0.86, 0.07), (0.05, 0.85, 0.09), (0.18, 0.86, 0.04))],
                couleur, mat, lisse=False, bouts=(1, 1))


def lance(m, bois, fer=ACIER, fanion=None, lon=2.3):
    """Lance de cavalerie, dressée vers l'avant."""
    o = P.main_droite(m)
    Z = P.Z
    m.baton(o - Z * 0.75, o + Z * lon, 0.026, bois, r2=0.018)
    m.gaine([anneau(o[2] + 0.10, 0.030, x=o[0], y=o[1], axe="z", n=8), anneau(o[2] + 0.02, 0.095, x=o[0], y=o[1], axe="z", n=8)], fer, "fer", lisse=False, envers=NOIR)
    m.lame(o, [(lon - 0.02, 0.022, 0.020), (lon + 0.07, 0.055, 0.018), (lon + 0.32, 0, 0)], fer)
    if fanion:
        a = o + Z * (lon - 0.08)
        q = [a, a - Z * 0.40, a - Z * 0.34 + v3(-0.30, 0.02, -0.06), a - Z * 0.20 + v3(-0.20, 0, 0), a - Z * 0.06 + v3(-0.34, -0.02, 0)]
        for t in ((0, 1, 2), (0, 2, 3), (0, 3, 4)):
            p = np.array([q[i] for i in t])
            m.poly(p, "tissu", teinte(fanion))
            m.poly(p[::-1], "tissu", teinte(fanion) * 0.8)


def cavalier_noir():
    m = Bete(CHEVAL, 306)
    cheval(m, "#2f2c30", "#17161a", SANG_SOMBRE, "#8a7a52", FER_NOIR)
    jambes_en_selle(m, FER_NOIR, metal=True, genou="#777c88")
    c = Perso(307)
    P.tronc(c, "#3a3c46", "fer")
    P.jupe(c, SANG_SOMBRE, bas=0.74, large=0.25)
    P.plastron(c, FER_NOIR, bord="#8a7a52")
    P.bras_armure(c, FER_NOIR, coude="#777c88")
    P.spalieres(c, FER_NOIR, 1.10, bord="#8a7a52")
    P.cape(c, SANG_SOMBRE, bas=0.78, envers="#2c0f0e")
    P.heaume(c, FER_NOIR, laiton="#a08a52", plume=SANG, yeux=BRAISE)
    lance(c, "#4a3a30", fanion=SANG)
    P.styliser(c, {"tete": 1.22, "main_d": 1.2})
    en_selle(m, c)
    return m


def harduin():
    """Harduin le Rouge : armure écarlate, destrier roux caparaçonné d'or, bannière au dos."""
    m = Bete(CHEVAL, 308)
    rouge, or_ = "#9c2f26", "#c4943e"
    cheval(m, "#5b2f22", "#2a1512", "#a8322a", or_, or_, yeux="#ffb03a")
    jambes_en_selle(m, rouge, metal=True, genou=or_)
    c = Perso(309)
    P.tronc(c, "#4a2320", "fer", gros=1.05)
    P.jupe(c, "#a8322a", bas=0.72, large=0.26)
    P.tassettes(c, rouge, bas=0.76, large=0.245)
    P.plastron(c, rouge, bord=or_)
    P.bras_armure(c, rouge, coude=or_, gros=1.1)
    P.spalieres(c, rouge, 1.34, bord=or_, pointes=2)
    P.cape(c, "#7d1f1c", bas=0.62, large=1.12, envers="#3a0f0e", col="#c9b48a", bord=or_)
    P.heaume(c, rouge, laiton=or_, plume="#f0e6cc", cornes=1.0, yeux="#ffb03a")
    lance(c, "#6a3a26", fer="#d9dde3", fanion="#e8c05a", lon=2.45)
    P.styliser(c, {"tete": 1.24, "main_d": 1.2})
    en_selle(m, c)
    return m


BETES = {f.__name__: f for f in (loup_1, loup_2, sanglier, ours, crabe, cavalier_noir, harduin)}
