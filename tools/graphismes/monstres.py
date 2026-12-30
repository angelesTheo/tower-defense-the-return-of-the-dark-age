"""Monstres liés aux lieux de l'histoire : maudits, brûlés, gelés, noyés, goules, statues, gargouilles…

Mêmes conventions que personnages.py, qui lance la fabrication : bras en croix, face à +z.
"""
import numpy as np

import personnages as P
from forge import tourner, v3
from gestes import REPOS
from personnages import (ACIER, BLEU_NUIT, BRAISE, CUIR, CUIR_SOMBRE, DOS, FER_NOIR, NOIR, NUMERO, OS_BLANC, ROUILLE, SANG, SANG_SOMBRE,
                         TETE, X, Z, Perso, anneau, assombrie, barbe, bouclier, bras, bras_armure, cape, capuche, ceinture, chaine,
                         crane, jambes, jambes_armure, jupe, liens_bras, liens_jambe, liens_jupe, liens_spectre, main_droite, plastron,
                         poing, rigide, soulier, spalieres, tabard, tassettes, teinte, tronc)

COTES = (("g", 1), ("d", -1))


# --- Morceaux communs ---------------------------------------------------------------------------


def membres(m, peau, mat="uni", maigre=1.0, mains=True, pieds=True, bras_nus=True, jambes_nues=True):
    """Bras et jambes à nu, plus ou moins décharnés."""
    k = maigre
    for c, s in COTES:
        if bras_nus:
            m.poids = liens_bras(c)
            m.gaine([anneau(x * s, r * k, y=y, z=z, n=7, axe="x") for x, r, y, z in (
                (0.12, 0.078, 1.322, -0.030), (0.19, 0.080, 1.342, -0.055), (0.29, 0.064, 1.349, -0.066), (0.41, 0.050, 1.349, -0.067),
                (0.475, 0.054, 1.349, -0.067), (0.56, 0.050, 1.349, -0.067), (0.70, 0.036, 1.349, -0.067))], peau, mat)
            if mains:
                poing(m, c, peau, mat)
        if jambes_nues:
            m.poids = liens_jambe(c)
            m.gaine([anneau(y, r * k, x=x * s, z=-0.008, n=7) for y, r, x in (
                (0.88, 0.094, 0.085), (0.74, 0.084, 0.10), (0.58, 0.062, 0.105), (0.48, 0.060, 0.105), (0.40, 0.056, 0.105), (0.28, 0.054, 0.105),
                (0.09, 0.040, 0.105))], peau, mat)
            if pieds:
                soulier(m, c, peau, mat, large=0.95)


def torse(m, peau, mat="uni", maigre=1.0, cotes_=None):
    """Torse nu ; cotes_ : couleur des côtes saillantes."""
    m.poids = DOS
    prof = [(0.84, 0.150, 0.112, -0.020), (0.93, 0.132, 0.098, -0.020), (1.02, 0.112, 0.084, -0.018), (1.12, 0.140, 0.104, -0.012), (1.24, 0.176, 0.122, -0.016),
            (1.34, 0.170, 0.108, -0.030), (1.40, 0.108, 0.082, -0.024), (1.44, 0.064, 0.062, -0.012)]
    m.gaine([anneau(y, a * maigre, b * maigre, z=z, carre=0.12) for y, a, b, z in prof], peau, mat, bouts=(0, 1))
    if cotes_ is not None:
        for y in (1.10, 1.155, 1.21, 1.265):
            a = np.interp(y, [1.02, 1.12, 1.24], [0.112, 0.140, 0.176]) * maigre
            m.gaine([anneau(y - 0.012, a * 1.045, a * 0.78, z=-0.014, phase=0.3), anneau(y + 0.012, a * 1.045, a * 0.78, z=-0.014, phase=0.3)], cotes_, "uni", lisse=False)


def yeux(m, couleur, ecart=0.043, y=1.606, z=0.118, r=0.022, n=0):
    m.poids = TETE
    for s in (-1, 1):
        m.bille((ecart * s, y, z), r, couleur, n=n, lueur=2.0)


def face(m, peau, mat="uni", gueule=None, regard=BRAISE, menton=0.0):
    """Tête chauve et creusée. gueule : couleur du fond de la bouche ouverte."""
    m.poids = DOS
    m.gaine([anneau(1.38, 0.056, z=-0.028, n=7), anneau(1.50, 0.050, z=0.0, n=7)], peau, mat)
    m.poids = TETE
    prof = [(1.445 - menton, 0.044, 0.050, 0.046), (1.490, 0.074, 0.088, 0.026), (1.545, 0.096, 0.112, 0.008), (1.615, 0.112, 0.130, -0.006), (1.690, 0.104, 0.122, -0.014),
            (1.742, 0.070, 0.084, -0.018), (1.765, 0, 0, -0.018)]
    m.gaine([anneau(y, a, b, z=z, n=9, phase=np.pi / 2) for y, a, b, z in prof], peau, mat, bouts=(1, 0))
    for s in (-1, 1):
        r = tourner("y", 0.34 * s)
        o = v3(0.046 * s, 1.606, 0.119)
        m.poly([o + r @ v3(0.034 * np.cos(a), 0.030 * np.sin(a), 0.002) for a in np.arange(6) * np.pi / 3], "uni", teinte("#17110f", "uni"))
        m.bille(o + r @ v3(0, 0, 0.004), 0.019, regard, n=0, lueur=2.0)
    m.bloc((0, 1.646, 0.112), (0.150, 0.026, 0.030), assombrie(peau, mat, 0.8), mat, rot=tourner("x", 0.3))
    if gueule:
        m.gaine([[(-0.040, 1.470 - menton, 0.090), (0.040, 1.470 - menton, 0.090), (0.046, 1.525, 0.108), (-0.046, 1.525, 0.108)],
                 [(-0.036, 1.474 - menton, 0.108), (0.036, 1.474 - menton, 0.108), (0.042, 1.522, 0.122), (-0.042, 1.522, 0.122)]], gueule, "uni", lisse=False, bouts=(1, 1))
        for x in (-0.026, 0.0, 0.026):
            m.ligne([(x, 1.524, 0.122), (x, 1.500, 0.126)], [0.010, 0.0], OS_BLANC, n=4)


def griffes(m, couleur="#d8cfae", lon=0.11, n=3):
    """Longues griffes au bout des poings."""
    for c, s in COTES:
        m.poids = rigide("main_" + c)
        o = REPOS["main_" + c]
        for k in range(n):
            z = (k - (n - 1) / 2) * 0.036
            a = o + v3(0.115 * s, -0.012, z)
            m.ligne([a, a + v3(lon * 0.6 * s, -0.012, z * 0.3), a + v3(lon * s, -0.052, z * 0.4)], [0.016, 0.012, 0.0], couleur, n=4)


def flamme(m, o, haut, r, couleur="#ff8a2a", coeur="#ffe08a", penche=(0, 0, 0)):
    """Petite flamme : une goutte tordue, et son cœur clair."""
    o, d = np.array(o, float), np.array(penche, float)
    for k, (h, q, c, l) in enumerate(((1.0, 1.0, couleur, 1.6), (0.62, 0.56, coeur, 2.4))):
        pts = [o - v3(0, 0.02, 0), o + v3(0.12 * r, h * haut * 0.22, 0) + d * 0.2, o + v3(-0.30 * r, h * haut * 0.55, 0.15 * r) + d * 0.6, o + v3(0.25 * r, h * haut, 0) + d]
        m.ligne([p + v3(0, 0, 0.35 * r * k) for p in pts], [r * q * 0.7, r * q, r * q * 0.62, 0.0], c, n=6, lueur=l)


def glacon(m, o, lon, r, couleur="#bfe6f5", vers=(0, -1, 0), lueur=0.25):
    d = np.array(vers, float) / np.linalg.norm(vers)
    m.ligne([np.array(o, float), np.array(o, float) + d * lon * 0.45, np.array(o, float) + d * lon], [r, r * 0.62, 0.0], couleur, n=5, lueur=lueur)


def algue(m, o, lon, couleur="#3f6b3a", large=0.018, z=0.0):
    """Ruban d'algue qui pend."""
    o = np.array(o, float)
    x = m.r.uniform(-0.03, 0.03)
    rs = [[o + v3(-w + x * t, -lon * t, z + 0.012 * np.sin(5 * t)), o + v3(w + x * t, -lon * t, z + 0.012 * np.sin(5 * t))] for t, w in
          ((0, large * 0.6), (0.35, large), (0.7, large * 0.8), (1.0, large * 0.15))]
    m.gaine(rs, couleur, "tissu", ferme=False, dehors=(0, 0, 1 if o[2] >= -0.02 else -1), envers=assombrie(couleur, k=0.7))


def paille(m, o, vers, lon=0.13, r=0.045, n=6, couleur="#d9b45c"):
    """Touffe de paille qui sort d'une manche ou d'un col."""
    o, d = np.array(o, float), np.array(vers, float) / np.linalg.norm(vers)
    from forge import base_vers
    b = base_vers(d)
    for k in range(n):
        a = k * 2 * np.pi / n
        e = b[:, 0] * np.cos(a) + b[:, 2] * np.sin(a)
        m.ligne([o + e * r * 0.5, o + e * r * 1.5 + d * lon * m.r.uniform(0.75, 1.15)], [0.017, 0.003], couleur, "foin", n=3)


# --- Les monstres ---------------------------------------------------------------------------------


def epouvantail():
    """Épouvantail maudit : cloué à sa croix, un sac cousu pour visage, la paille qui déborde."""
    m = Perso(401)
    drap, toile, foin = "#6d4a30", "#c2a06a", "#dcb75f"
    for c, s in COTES:
        m.poids = liens_jambe(c)
        a = [anneau(y, r, x=x * s, z=-0.01, n=8) for y, r, x in ((0.88, 0.094, 0.085), (0.60, 0.086, 0.105), (0.22, 0.086, 0.105))]
        a[-1][:, 1] += m.r.uniform(-0.05, 0.05, 8)
        m.gaine(a, "#4c5a68", envers=NOIR)
        m.poids = rigide("pied_" + c)
        paille(m, (0.105 * s, 0.24, -0.01), (0, -1, 0.15), 0.20, 0.050, 8, foin)
        m.poids = rigide("dos3")
        # Manches tendues sur la traverse, sans mains : de la paille.
        a = [anneau(x * s, r, y=y, z=-0.050, n=8, axe="x") for x, r, y in ((0.10, 0.082, 1.33), (0.24, 0.088, 1.345), (0.46, 0.094, 1.335), (0.62, 0.112, 1.325))]
        a[-1][:, 0] += m.r.uniform(-0.04, 0.04, 8)
        m.gaine(a, drap, envers=NOIR)
        paille(m, (0.60 * s, 1.335, -0.05), (s, -0.25, 0), 0.22, 0.062, 9, foin)
        for k in range(3):
            algue(m, (0.24 + 0.13 * k, 1.27, -0.04) if s > 0 else (-0.24 - 0.13 * k, 1.27, -0.04), 0.13, drap, 0.034)
    m.poids = rigide("dos3")
    m.baton((-0.86, 1.352, -0.055), (0.86, 1.352, -0.055), 0.030, "#6b5034", n=6)
    m.baton((0, 0.80, -0.125), (0, 1.52, -0.105), 0.032, "#6b5034", n=6)
    tronc(m, drap, gros=1.08)
    jupe(m, drap, bas=0.56, large=0.245, dechire=0.12)
    ceinture(m, "#a58a5a", boucle=None, ep=0.035, gros=1.16)
    m.poids = DOS
    for x, y, c, a in ((0.075, 1.18, "#8a3a2c", 0.3), (-0.070, 1.06, "#4f6b45", -0.2)):
        m.bloc((x, y, 0.112), (0.105, 0.105, 0.014), c, "tissu", rot=tourner("z", a) @ tourner("y", 0.3 * np.sign(x)))
    m.poids = rigide("dos3")
    paille(m, (0, 1.40, 0.0), (0, 0.6, 0.6), 0.13, 0.085, 10, foin)
    # Tête : un sac noué, deux trous de braise, une bouche cousue.
    m.poids = TETE
    rond = lambda y, a, b, z=0.0: anneau(y, a, b, z=z, n=9, phase=np.pi / 2)  # noqa: E731
    m.gaine([rond(1.440, 0.092, 0.098), rond(1.468, 0.052, 0.058), rond(1.520, 0.112, 0.120), rond(1.610, 0.134, 0.146), rond(1.700, 0.118, 0.128, -0.008), rond(1.755, 0, 0)],
            toile, lisse=True)
    m.gaine([rond(1.458, 0.064, 0.070), rond(1.480, 0.062, 0.068)], "#6b4a2c")
    for s in (-1, 1):
        o = v3(0.050 * s, 1.622, 0.137)
        r = tourner("y", 0.30 * s) @ tourner("z", 0.35 * s)
        m.poly([o + r @ v3(*p, 0.004) for p in ((-0.036, -0.018), (0.036, -0.018), (0.0, 0.034))], "uni", teinte(NOIR, "uni"))
        m.bille(o + v3(0, -0.002, 0.004), 0.017, "#ffb02a", n=0, lueur=2.2)
    for k in range(6):
        x = (k - 2.5) * 0.026
        y = 1.538 + 0.55 * x * x * 10
        m.bloc((x, y, 0.128 - 1.3 * x * x), (0.007, 0.036, 0.010), NOIR)
    m.gaine([[(x, 1.538 + 5.5 * x * x + d, 0.131 - 1.3 * x * x) for x in np.linspace(-0.072, 0.072, 6)] for d in (-0.004, 0.004)], NOIR, "uni", ferme=False, dehors=(0, 0, 1))
    # Chapeau effondré.
    noir = "#3b3029"
    a = [anneau(1.690, 0.262, 0.262, z=-0.010, n=12), anneau(1.712, 0.146, 0.158, z=-0.010, n=12)]
    a[0][:, 1] += 0.028 * np.sin(np.arange(12) * 1.7)
    m.gaine(a, noir, envers="#231b17")
    m.gaine([anneau(y, r, r * 1.06, x=x, z=z, n=9) for y, r, x, z in ((1.705, 0.142, 0, -0.01), (1.80, 0.108, 0.010, -0.025), (1.895, 0.062, 0.035, -0.060), (1.915, 0.0, 0.075, -0.115))], noir)
    m.gaine([anneau(1.712, 0.146, 0.156, z=-0.01, n=9), anneau(1.745, 0.133, 0.142, z=-0.014, n=9)], "#8a3a2c")
    # Un corbeau perché au bout de la traverse.
    m.poids = rigide("dos3")
    m.bille((-0.70, 1.445, -0.05), 0.066, NOIR, ecrase=(0.8, 0.9, 1.5))
    m.bille((-0.70, 1.520, 0.030), 0.042, NOIR)
    m.ligne([(-0.70, 1.518, 0.062), (-0.70, 1.505, 0.115)], [0.017, 0.0], "#c98f35", n=4)
    m.ligne([(-0.70, 1.45, -0.12), (-0.70, 1.40, -0.235)], [0.040, 0.020], NOIR, n=4)
    return m


def tambour():
    """Tambour de guerre : une caisse énorme sanglée au ventre, un bonnet à cornes, une bannière au dos."""
    m = Perso(402)
    ocre = "#a8622c"
    jambes(m, "#433a38", "#33261f")
    tronc(m, ocre, gros=1.06, nuances=[1, 0.8, 1, 0.8, 1, 0.9, 1])
    jupe(m, ocre, bas=0.58, large=0.236, dechire=0.05)
    ceinture(m, "#33261f", boucle=FER_NOIR, gros=1.14)
    bras(m, ocre, main=OS_BLANC, poignet="#33261f")
    spalieres(m, FER_NOIR, 0.86)
    crane(m)
    # Caisse : fût peint, cercles d'os, cordes croisées, peau tendue vers le haut.
    m.poids = rigide("dos1")
    incline = tourner("x", 0.42)
    o = v3(0, 0.995, 0.335)
    rond = lambda y, r, n=14: (anneau(y, r, n=n, phase=0) @ incline.T) + o  # noqa: E731
    m.gaine([rond(-0.150, 0.215), rond(-0.05, 0.236), rond(0.05, 0.236), rond(0.135, 0.222)], SANG, "planches", bouts=(1, 0))
    for y in (-0.145, 0.120):
        m.gaine([rond(y - 0.020, 0.236), rond(y + 0.022, 0.238)], OS_BLANC, "uni", lisse=False)
    m.gaine([rond(0.140, 0.224), rond(0.146, 0.0)], "#e6d5ae", "tissu")
    m.gaine([rond(0.1475, 0.088), rond(0.150, 0.0)], SANG, "tissu")
    for k in range(7):
        a, b = 2 * np.pi * k / 7, 2 * np.pi * (k + 0.5) / 7
        for u in (b, b - 2 * np.pi / 7):
            p, q = v3(np.cos(a) * 0.243, 0.105, np.sin(a) * 0.243), v3(np.cos(u) * 0.243, -0.130, np.sin(u) * 0.243)
            m.ligne([incline @ p + o, incline @ ((p + q) / 2 * v3(1.05, 1, 1.05)) + o, incline @ q + o], [0.007] * 3, "#e9dfc2", n=3)
    m.poids = DOS
    for s in (-1, 1):
        m.gaine([[p + v3(-0.020, 0, 0), p + v3(0.020, 0, 0)] for p in (v3(0.10 * s, 1.405, 0.03), v3(0.125 * s, 1.28, 0.125), v3(0.16 * s, 1.13, 0.17), v3(0.19 * s, 1.03, 0.22))],
                "#33261f", ferme=False, dehors=(0, 0, 1))
    # Baguettes à tête d'os.
    for c in "gd":
        m.poids = rigide("objet_" + c)
        o = REPOS["objet_" + c]
        m.baton(o - Z * 0.08, o + Z * 0.30, 0.016, CUIR)
        m.bille(o + Z * 0.33, 0.044, OS_BLANC, n=1)
    P.salade(m, FER_NOIR, crete="#d8963a")
    m.poids = TETE
    for s in (-1, 1):
        P.corne(m, (0.118 * s, 1.675, -0.01), s, 0.85)
    # Bannière au dos : elle signale le tambour de loin.
    m.poids = rigide("dos3")
    m.baton((0, 0.98, -0.165), (0, 2.16, -0.215), 0.017, CUIR)
    m.baton((-0.17, 2.10, -0.212), (0.17, 2.10, -0.212), 0.013, CUIR)
    rs = [[(x, y + (0.05 if y < 1.7 and abs(x) > 0.08 else 0), -0.222 - 0.02 * np.sin(6 * y)) for x in (-0.155, -0.05, 0.05, 0.155)] for y in (2.095, 1.95, 1.80, 1.66)]
    m.gaine(rs, ocre, ferme=False, dehors=(0, 0, -1), envers=ocre)
    m.bille((0, 1.90, -0.235), 0.058, OS_BLANC, ecrase=(1, 1, 0.3))
    m.bille((0, 1.90, -0.215), 0.058, OS_BLANC, ecrase=(1, 1, 0.5))
    return m


def brule(seed, casque):
    """Brûlé : une croûte de charbon où couvent des braises, des flammes sur les épaules et la tête."""
    m = Perso(seed)
    croute, fente = "#3a302c", "#ff6a1c"
    torse(m, croute, "roc", 1.02)
    membres(m, croute, "roc", 1.02)
    jupe(m, "#4a3a30", bas=0.60, large=0.215, dechire=0.16)
    face(m, croute, "roc", gueule=fente, regard="#ffd23a")
    # Fissures incandescentes.
    m.poids = DOS
    for x0, y0, x1, y1, x2, y2 in ((-0.09, 1.31, -0.02, 1.24, -0.06, 1.16), (0.10, 1.29, 0.05, 1.19, 0.10, 1.10), (-0.02, 1.24, 0.05, 1.19, 0.03, 1.08), (0.03, 1.08, -0.05, 1.03, -0.02, 0.96)):
        pr = lambda x, y: v3(x, y, -0.012 + 0.124 * np.sqrt(max(0.1, 1 - (x / 0.19) ** 2)))  # noqa: E731
        m.ligne([pr(x0, y0), pr(x1, y1), pr(x2, y2)], [0.004, 0.014, 0.004], fente, n=4, lueur=2.0)
        m.ligne([pr(x0, y0) * v3(1, 1, -1) - v3(0, 0, 0.03), pr(x1, y1) * v3(1, 1, -1) - v3(0, 0, 0.03), pr(x2, y2) * v3(1, 1, -1) - v3(0, 0, 0.03)], [0.004, 0.014, 0.004], fente, n=4, lueur=2.0)
    for c, s in COTES:
        m.poids = liens_bras(c)
        m.ligne([(0.26 * s, 1.405, -0.045), (0.34 * s, 1.395, -0.030), (0.42 * s, 1.392, -0.055)], [0.004, 0.013, 0.004], fente, n=4, lueur=2.0)
        m.ligne([(0.54 * s, 1.392, -0.055), (0.60 * s, 1.385, -0.035), (0.67 * s, 1.380, -0.060)], [0.004, 0.012, 0.003], fente, n=4, lueur=2.0)
        m.poids = rigide("epaule_" + c)
        flamme(m, (0.19 * s, 1.40, -0.055), 0.24, 0.062, penche=(0, 0, -0.10))
        m.poids = rigide("main_" + c)
        flamme(m, REPOS["main_" + c] + v3(0.07 * s, 0.02, -0.01), 0.15, 0.045, penche=(0, 0, -0.05))
    m.poids = rigide("dos3")
    flamme(m, (0.02, 1.34, -0.135), 0.30, 0.070, penche=(0, 0, -0.14))
    m.poids = TETE
    if casque:
        P.chapel(m, "#5a5048", bord=0.200)
        flamme(m, (0, 1.79, -0.02), 0.24, 0.070, penche=(0, 0, -0.10))
    else:
        for x, z, h, r in ((0, 0.02, 0.32, 0.080), (-0.065, -0.05, 0.22, 0.055), (0.070, -0.06, 0.25, 0.055)):
            flamme(m, (x, 1.725, z), h, r, penche=(0, 0, -0.11))
    return m


def brule_1():
    return brule(403, False)


def brule_2():
    return brule(404, True)


def garde_royal():
    """Garde des anciens rois : bronze vert-de-gris, tabard fané, couronne murale et écu au lion."""
    m = Perso(405)
    bronze, patine, pourpre, or_ = "#6f8a78", "#4e6a5c", "#5b4a72", "#b9974e"
    jambes_armure(m, patine, genou=or_)
    tronc(m, "#46584f", "fer")
    jupe(m, pourpre, bas=0.46, large=0.240, dechire=0.10)
    plastron(m, bronze, bord=or_)
    tabard(m, pourpre, bas=0.44, bord=or_)
    m.poids = DOS
    m.plaque([(0, 0.0), (0.050, 0.03), (0.034, 0.075), (0.0, 0.055), (-0.034, 0.075), (-0.050, 0.03), (-0.034, -0.05), (0.034, -0.05)], v3(0, 1.18, 0.128), X, v3(0, 1, 0), 0.014, or_)
    ceinture(m, or_, boucle=None, ep=0.04, gros=1.26)
    bras_armure(m, patine, coude=or_)
    spalieres(m, bronze, 1.12, bord=or_)
    cape(m, "#4a3d60", bas=0.36, dechire=0.12, envers="#2b2338")
    crane(m, yeux="#7dffc8", couleur="#cfcfae")
    P.camail(m, "#5a6a62")
    m.poids = TETE
    rond = lambda y, a, b: anneau(y, a, b, z=-0.008, n=12)  # noqa: E731
    m.gaine([rond(1.640, 0.136, 0.156), rond(1.730, 0.118, 0.138), rond(1.785, 0.060, 0.074), rond(1.80, 0, 0)], bronze, "fer", lisse=False, envers=NOIR)
    m.gaine([rond(1.640, 0.144, 0.164), rond(1.685, 0.142, 0.162)], or_, "fer", lisse=False)
    for k in range(8):
        a = np.pi / 2 + k * np.pi / 4
        o = v3(0.140 * np.cos(a), 1.68, 0.160 * np.sin(a) - 0.008)
        m.ligne([o, o + v3(0.012 * np.cos(a), 0.085, 0.012 * np.sin(a))], [0.026, 0.006], or_, "fer", n=4)
    P.epee(m, lon=0.88, garde=or_, lame="#9fb0a4")
    bouclier(m, pourpre, or_, or_, "croix", taille=1.14)
    return m


def feu_follet():
    """Feu follet : une flamme froide, deux yeux sombres, une bouche ronde."""
    m = Perso(406)
    m.matiere = "spectre"
    m.poids = chaine("y", [(0.55, "hanches"), (0.85, "dos1"), (1.05, "dos2"), (1.25, "dos3"), (1.45, "cou"), (1.75, "tete")])
    dehors, dedans = "#48e0a8", "#d8ffe8"
    for k, (r, c, l, h) in enumerate(((1.0, dehors, 0.75, 1.0), (0.62, dedans, 1.6, 0.80))):
        prof = [(0.42, 0.0), (0.50, 0.13), (0.64, 0.225), (0.86, 0.275), (1.08, 0.250), (1.30, 0.180), (1.52, 0.105), (1.78, 0.045), (2.02, 0.0)]
        rs = []
        for y, a in prof:
            y = 0.86 + (y - 0.86) * h
            q = anneau(y, a * r, a * r, z=0.05 * k + 0.02 * np.sin(5 * y), x=0.03 * np.sin(6 * y), n=11)
            q[:, 0] *= 1 + 0.09 * np.cos(3 * np.arange(11) * 2 * np.pi / 11)
            rs.append(q)
        m.gaine(rs, c, "uni", lueur=l)
    # Langues de feu qui l'entourent.
    for k in range(7):
        a = 2 * np.pi * k / 7 + 0.3
        d = v3(np.cos(a), 0, np.sin(a))
        o = d * 0.215 + v3(0, 0.78 + 0.07 * (k % 3), 0)
        m.ligne([o, o + d * 0.115 + v3(0, 0.12, 0), o + d * 0.085 + v3(0, 0.30 + 0.06 * (k % 2), 0)], [0.070, 0.050, 0.0], dehors, n=5, lueur=0.9)
    for s in (-1, 1):
        m.bille((0.092 * s, 1.000, 0.238), 0.048, "#04231c", n=1, ecrase=(0.8, 1.25, 0.6))
    m.bille((0, 0.850, 0.262), 0.036, "#04231c", n=1, ecrase=(1.0, 1.3, 0.6))
    return m


def bourbeux():
    """Bourbeux : un tas de vase qui marche, hérissé de roseaux et de champignons."""
    m = Perso(407)
    vase, clair, mousse = "#5a4a34", "#75623f", "#5f7434"
    m.poids = DOS
    prof = [(0.80, 0.215, 0.180, -0.02), (0.92, 0.250, 0.215, -0.01), (1.06, 0.270, 0.235, 0.0), (1.22, 0.285, 0.230, -0.02), (1.36, 0.250, 0.205, -0.045), (1.46, 0.165, 0.150, -0.050), (1.52, 0.0, 0.0, -0.05)]
    rs = [anneau(y, a, b, z=z, n=11) * (1 + m.r.uniform(-0.05, 0.05, (11, 1)) * v3(1, 0, 1)) for y, a, b, z in prof]
    m.gaine(rs, vase, "roc", bouts=(1, 0))
    for c, s in COTES:
        m.poids = liens_bras(c)
        rs = [anneau(x * s, r, y=y, z=-0.06, n=8, axe="x") for x, r, y in ((0.14, 0.140, 1.32), (0.27, 0.128, 1.335), (0.40, 0.100, 1.335), (0.54, 0.112, 1.325), (0.68, 0.130, 1.32), (0.80, 0.115, 1.32), (0.88, 0.05, 1.32))]
        rs = [q + m.r.uniform(-0.012, 0.012, q.shape) for q in rs]
        m.gaine(rs, vase, "roc", bouts=(0, 1))
        # Boue qui goutte des bras.
        for x in (0.34, 0.50, 0.63, 0.76):
            m.ligne([(x * s, 1.255, -0.06), (x * s, 1.17 - 0.07 * m.r.random(), -0.06)], [0.034, 0.0], clair, "roc", n=5)
        m.poids = liens_jambe(c)
        m.gaine([anneau(y, r, x=0.115 * s, z=-0.008, n=8) for y, r in ((0.88, 0.125), (0.66, 0.118), (0.46, 0.105), (0.26, 0.112), (0.08, 0.140), (0.0, 0.165))], vase, "roc", bouts=(0, 1))
    # Tête enfoncée dans les épaules, large gueule.
    m.poids = TETE
    m.bille((0, 1.565, 0.075), 0.150, vase, "roc", n=1, ecrase=(1.12, 0.90, 1.0), lisse=False)
    m.gaine([[(x, 1.515 + 1.6 * x * x + d, 0.208 - 1.2 * x * x) for x in np.linspace(-0.088, 0.088, 6)] for d in (-0.024, 0.016)], "#1a130c", "uni", ferme=False, dehors=(0, 0, 1))
    yeux(m, "#d9ff6a", 0.062, 1.612, 0.192, 0.028)
    # Mousse, champignons et roseaux.
    m.poids = rigide("dos3")
    for x, y, z, r in ((0.12, 1.44, -0.03, 0.085), (-0.14, 1.41, -0.06, 0.095), (0.0, 1.38, -0.20, 0.090)):
        m.bille((x, y, z), r, mousse, "foin", ecrase=(1.2, 0.55, 1.1), lisse=False)
    for x, y, z, r in ((-0.19, 1.47, 0.00, 0.050), (-0.12, 1.51, -0.06, 0.038), (0.17, 1.49, -0.10, 0.044)):
        m.ligne([(x, y - 0.05, z), (x * 1.05, y + 0.045, z)], [0.017, 0.013], "#e2d4b4", n=5)
        m.gaine([anneau(y + 0.030, r, x=x * 1.05, z=z, n=8), anneau(y + 0.060, r * 0.72, x=x * 1.05, z=z, n=8), anneau(y + 0.078, 0, x=x * 1.05, z=z, n=8)], "#b5482c", "uni", envers="#e2d4b4")
    for x, z, h, i in ((0.05, -0.19, 0.42, 0.05), (-0.05, -0.21, 0.52, -0.06), (0.13, -0.17, 0.33, 0.13)):
        o = v3(x, 1.36, z)
        m.ligne([o, o + v3(i * 0.5, h * 0.6, -0.03), o + v3(i, h, -0.08)], [0.010, 0.008, 0.006], "#7f9145", n=4)
        m.ligne([o + v3(i, h * 0.98, -0.08), o + v3(i * 1.05, h + 0.11, -0.095)], [0.021, 0.019], "#5d3a20", n=5)
    return m


def gele(seed, arme, casque):
    """Pillard gelé : haillons raidis de givre, chair bleue, stalactites aux bras et cristaux au dos."""
    m = Perso(seed)
    # Le corps est sombre : sur la neige et les dalles claires, seul le givre l'est.
    chair, givre, drap = "#2f6fae", "#bfe6f7", "#1c3a5c"
    membres(m, chair, maigre=0.84)
    tronc(m, drap)
    jupe(m, drap, bas=0.54, large=0.228, dechire=0.10, envers="#12202f")
    ceinture(m, "#141d27", boucle=None)
    crane(m, yeux="#7fe6ff", couleur="#c6e0e8")
    m.poids = DOS
    m.gaine([anneau(1.452, 0.090, 0.094, z=0.0), anneau(1.40, 0.160, 0.130, z=-0.02), anneau(1.325, 0.205, 0.146, z=-0.028)], givre, "foin", lisse=False)
    for c, s in COTES:
        m.poids = liens_bras(c)
        for x in (0.27, 0.36, 0.46, 0.56, 0.66):
            glacon(m, (x * s, 1.305, -0.067), m.r.uniform(0.10, 0.19), 0.024)
        m.poids = rigide("bras_" + c)
        glacon(m, (0.24 * s, 1.39, -0.07), 0.19, 0.044, givre, (0.5 * s, 1, -0.35))
        glacon(m, (0.29 * s, 1.38, -0.05), 0.12, 0.034, givre, (0.9 * s, 0.9, 0.1))
    m.poids = rigide("dos3")
    for x, y, h, dx in ((-0.07, 1.30, 0.34, -0.35), (0.06, 1.32, 0.42, 0.18), (0.13, 1.22, 0.24, 0.7), (-0.13, 1.20, 0.22, -0.8), (0.0, 1.16, 0.24, 0.0)):
        glacon(m, (x, y, -0.12), h, 0.054, "#a9ddf0", (dx, 0.75, -0.80), 0.45)
    if casque:
        P.salade(m, "#2c4a68", crete=givre)
        m.poids = TETE
        for x in (-0.09, -0.03, 0.04, 0.10):
            glacon(m, (x, 1.600, 0.145 - 3 * x * x), 0.075, 0.015)
    else:
        capuche(m, drap, pelerine=0.0, pointe=0.10, envers="#0f1b28")
        m.poids = TETE
        for x in (-0.11, -0.06, 0.06, 0.11):
            glacon(m, (x, 1.690 - 3 * x * x, 0.135 - 3 * x * x), 0.09, 0.017)
    m.poids = TETE
    m.gaine([anneau(1.748, 0.090, 0.110, z=-0.035, n=9), anneau(1.800, 0, 0, z=-0.045, n=9)], "#f2fbff", "uni")
    arme(m)
    return m


def gele_1():
    return gele(408, lambda m: P.hache(m, fer="#6f8796", tranchant="#dff5ff", manche=0.48, taille=0.85), False)


def gele_2():
    return gele(409, lambda m: P.coutelas(m, "#8aa6b5"), True)


def noye(seed, amiral_):
    """Noyé : marin gonflé d'eau, algues aux épaules, coquillages, filet en travers du corps."""
    m = Perso(seed)
    chair, vareuse, algue_ = "#7fa08c", "#3c5566", "#4a7a3e"
    membres(m, chair, maigre=1.06)
    tronc(m, vareuse if amiral_ else "#c9c4ac", gros=1.10, nuances=None if amiral_ else [1, 0.55, 1, 0.55, 1, 0.55, 1])
    jupe(m, vareuse, bas=0.56, large=0.236, dechire=0.14)
    for c, s in COTES:
        m.poids = liens_bras(c)
        a = [anneau(x * s, r, y=y, z=z, n=7, axe="x") for x, r, y, z in ((0.12, 0.080, 1.322, -0.030), (0.19, 0.092, 1.342, -0.055), (0.30, 0.080, 1.349, -0.066), (0.42, 0.082, 1.349, -0.067))]
        a[-1][:, 0] += m.r.uniform(-0.03, 0.03, 7)
        m.gaine(a, vareuse if amiral_ else "#c9c4ac", envers=NOIR)
        for x in (0.24, 0.34, 0.45, 0.58):
            algue(m, (x * s, 1.31, -0.02), m.r.uniform(0.16, 0.30), algue_, 0.024)
    face(m, chair, gueule="#1c2c28", regard="#9dffe0", menton=0.02)
    m.poids = DOS
    for x, z in ((-0.13, 0.095), (-0.05, 0.118), (0.05, 0.118), (0.13, 0.095), (-0.10, -0.15), (0.0, -0.165), (0.10, -0.15)):
        algue(m, (x, 1.36, z), m.r.uniform(0.20, 0.44), algue_, 0.027)
    m.gaine([anneau(1.445, 0.092, 0.096, z=-0.006), anneau(1.405, 0.158, 0.130, z=-0.022), anneau(1.350, 0.190, 0.142, z=-0.028)], algue_, "foin", lisse=False)
    # Coquillages accrochés.
    for x, y, z, r in ((0.115, 1.20, 0.108, 0.036), (0.075, 1.14, 0.122, 0.026), (-0.14, 1.06, 0.080, 0.032), (-0.12, 1.30, -0.140, 0.040)):
        m.bille((x, y, z), r, "#d8cdb6", "roc", n=0, ecrase=(1, 1, 0.7), lisse=False)
    m.poids = TETE
    if amiral_:
        # Bonnet de laine détrempé.
        m.gaine([anneau(1.645, 0.128, 0.146, z=-0.012), anneau(1.700, 0.126, 0.144, z=-0.014), anneau(1.775, 0.076, 0.090, z=-0.026), anneau(1.815, 0, 0, z=-0.045)], "#8a4034")
        m.gaine([anneau(1.635, 0.136, 0.155, z=-0.012), anneau(1.678, 0.135, 0.153, z=-0.013)], "#a5564a", "foin")
    for a in np.linspace(0.6, 5.7, 8):
        d = v3(np.sin(a), 0, np.cos(a))
        algue(m, v3(0, 1.735 if not amiral_ else 1.64, -0.012) + d * v3(0.10, 0, 0.12), m.r.uniform(0.16, 0.30), algue_, 0.026)
    # Croc d'abordage.
    o = main_droite(m)
    m.baton(o - Z * 0.20, o + Z * 0.42, 0.020, "#6b5034")
    m.ligne([o + Z * 0.41, o + v3(0, 0, 0.55), o + v3(-0.085, 0, 0.60), o + v3(-0.150, 0, 0.53), o + v3(-0.140, 0, 0.45)], [0.024, 0.022, 0.021, 0.018, 0.0], ROUILLE, "fer", n=5)
    return m


def noye_1():
    return noye(410, False)


def noye_2():
    return noye(411, True)


def aile(m, cote, os, peau, membrane, taille=1.0):
    """Aile de chauve-souris, déployée vers l'extérieur depuis l'os qui la bat."""
    s = 1 if cote == "g" else -1
    m.poids = rigide(os)
    o = REPOS[os]
    pt = lambda x, y, z=0.0: o + v3(x * s, y, z) * taille  # noqa: E731
    epaule, coude, poignet = pt(0, 0), pt(0.24, 0.16, -0.04), pt(0.50, 0.24, -0.04)
    doigts = [pt(0.98, 0.10, -0.06), pt(0.86, -0.20, -0.05), pt(0.58, -0.34, -0.04), pt(0.26, -0.32, -0.02)]
    m.ligne([epaule, coude, poignet], [0.044 * taille, 0.036 * taille, 0.032 * taille], peau, "roc", n=6)
    m.ligne([poignet, poignet + v3(0.015 * s, 0.11, 0.02) * taille], [0.024 * taille, 0.0], "#d8cfae", n=5)
    for d in doigts[:3]:
        m.ligne([poignet, (poignet + d) / 2 + v3(0, 0.03, 0) * taille, d], [0.022 * taille, 0.017 * taille, 0.004], peau, "roc", n=5)
    creux = lambda a, b: (a + b) / 2 * 0.82 + poignet * 0.18  # noqa: E731
    bord = [doigts[0], creux(doigts[0], doigts[1]), doigts[1], creux(doigts[1], doigts[2]), doigts[2], creux(doigts[2], doigts[3]), doigts[3]]
    for centre, pts in ((poignet, bord[:6]), (coude, [poignet, bord[5], bord[6]]), (epaule, [coude, bord[6], pt(0.02, -0.18)])):
        for a, b in zip(pts, pts[1:]):
            p = np.array([centre, a, b])
            m.poly(p, "tissu", teinte(membrane))
            m.poly(p[::-1], "tissu", teinte(membrane) * 0.85)


def gargouille():
    """Gargouille : pierre grise tachée de lichen, cornes, bec, serres et ailes de cuir."""
    m = Perso(412)
    pierre, sombre, lichen = "#8c8f90", "#585c61", "#7f8d58"
    torse(m, pierre, "roc", 1.08)
    membres(m, pierre, "roc", 1.02, pieds=False)
    jupe(m, sombre, bas=0.68, large=0.200, mat="roc", dechire=0.10, lisse=False)
    for c, s in COTES:
        m.poids = rigide("pied_" + c)
        for x in (-0.045, 0.0, 0.045):
            o = v3(0.105 * s + x, 0.045, 0.02)
            m.ligne([o, o + v3(x * 0.6, 0.0, 0.12), o + v3(x * 0.8, -0.055, 0.20)], [0.030, 0.024, 0.0], sombre, "roc", n=5)
        aile(m, c, "objet_" + c, sombre, "#74686a", 1.12)
    griffes(m, "#3b3d42", 0.12)
    face(m, pierre, "roc", gueule="#2a1210", regard="#ff5a2a")
    m.poids = TETE
    m.gaine([[(-0.045, 1.545, 0.105), (0.045, 1.545, 0.105), (0.036, 1.590, 0.110), (-0.036, 1.590, 0.110)], [(-0.016, 1.515, 0.205), (0.016, 1.515, 0.205), (0.012, 1.545, 0.205), (-0.012, 1.545, 0.205)]],
            pierre, "roc", lisse=False, bouts=(1, 1))
    for s in (-1, 1):
        m.ligne([(0.070 * s, 1.700, 0.03), (0.120 * s, 1.800, 0.0), (0.115 * s, 1.900, -0.08), (0.080 * s, 1.950, -0.17)], [0.040, 0.034, 0.022, 0.0], sombre, "roc", n=6)
        m.gaine([[(0.105 * s, 1.560, -0.02), (0.110 * s, 1.640, 0.0), (0.100 * s, 1.600, -0.05)], [(0.235 * s, 1.690, -0.07)] * 3], pierre, "roc", lisse=False)
    m.poids = DOS
    for x, y, z, r in ((0.10, 1.33, 0.065, 0.050), (-0.08, 1.12, 0.090, 0.040), (-0.13, 1.36, -0.08, 0.055), (0.06, 1.20, -0.130, 0.055)):
        m.bille((x, y, z), r, lichen, "foin", ecrase=(1.1, 0.8, 0.5), lisse=False)
    # Queue, qui bat au rythme des ailes.
    m.poids = rigide("corde")
    o = REPOS["corde"]
    m.ligne([o, o + v3(0, -0.10, -0.16), o + v3(0, -0.13, -0.36), o + v3(0, -0.02, -0.54)], [0.050, 0.038, 0.026, 0.018], pierre, "roc", n=6)
    m.plaque([(0, 0), (0.060, 0.02), (0.0, 0.15), (-0.060, 0.02)], o + v3(0, -0.02, -0.53), X, v3(0, 0.55, -0.83), 0.022, sombre, "roc")
    return m


def statue_vivante():
    """Statue vivante : un chevalier de pierre arraché à son socle, mousse aux épaules, runes à la poitrine."""
    m = Perso(413)
    pierre, ombre, mousse = "#a9a596", "#7d7b72", "#6f8148"
    mat = "roc"
    for c, s in COTES:
        m.poids = liens_jambe(c)
        m.gaine([anneau(y, r, x=x * s, z=-0.008, n=8) for y, r, x in ((0.90, 0.118, 0.090), (0.70, 0.112, 0.105), (0.52, 0.092, 0.110), (0.46, 0.098, 0.110), (0.30, 0.098, 0.110), (0.10, 0.082, 0.110))],
                pierre, mat, lisse=False)
        m.poids = rigide("jambe_" + c)
        m.bille((0.110 * s, 0.485, 0.040), 0.080, ombre, mat, n=0, ecrase=(1, 1, 0.8), lisse=False)
        soulier(m, c, ombre, mat, long=0.03, large=1.35)
        m.poids = liens_bras(c)
        m.gaine([anneau(x * s, r, y=y, z=-0.064, n=8, axe="x") for x, r, y in ((0.12, 0.098, 1.33), (0.22, 0.108, 1.345), (0.40, 0.084, 1.349), (0.48, 0.090, 1.349), (0.58, 0.084, 1.349), (0.73, 0.074, 1.349))],
                pierre, mat, lisse=False)
        poing(m, c, ombre, mat, gros=1.25)
        m.poids = chaine("x", [(0.10, "epaule_" + c), (0.36, "bras_" + c)])
        rond = lambda x, r: anneau(x * s, r, y=1.355, z=-0.060, n=8, axe="x")  # noqa: E731, B023
        m.gaine([rond(0.120, 0.090), rond(0.170, 0.140), rond(0.270, 0.146), rond(0.330, 0.112)], ombre, mat, lisse=False, envers=ombre)
    m.poids = DOS
    m.gaine([anneau(y, a * 1.18, b * 1.24, z=z, carre=0.25) for y, a, b, z in P.TRONC], pierre, mat, lisse=False, bouts=(0, 1))
    jupe(m, ombre, bas=0.48, large=0.255, mat=mat, n=10, lisse=False)
    ceinture(m, ombre, boucle=None, ep=0.07, gros=1.30)
    m.poids = TETE
    rond = lambda y, a, b, z=0.0: anneau(y, a, b, z=z, n=8, phase=np.pi / 2)  # noqa: E731
    m.gaine([rond(1.410, 0.112, 0.120), rond(1.500, 0.126, 0.144), rond(1.620, 0.132, 0.154), rond(1.715, 0.118, 0.138), rond(1.790, 0.052, 0.064), rond(1.80, 0, 0)], pierre, mat, lisse=False, bouts=(1, 0))
    m.gaine([[(-0.020, 1.44, 0.135), (0.020, 1.44, 0.135), (0.020, 1.44, 0.10), (-0.020, 1.44, 0.10)], [(-0.020, 1.60, 0.172), (0.020, 1.60, 0.172), (0.020, 1.60, 0.12), (-0.020, 1.60, 0.12)]], ombre, mat, lisse=False, bouts=(1, 1))
    m.gaine([rond(1.590, 0.137, 0.159)[[6, 7, 0, 1, 2]], rond(1.625, 0.137, 0.159)[[6, 7, 0, 1, 2]]], "#16130f", "uni", ferme=False, dehors=(0, 0, 1), lisse=False)
    yeux(m, "#8fe6ff", 0.046, 1.607, 0.150, 0.020)
    m.gaine([[(-0.022, y - 0.05, z * 0.86), (-0.022, y, z), (0.022, y, z), (0.022, y - 0.05, z * 0.86)] for y, z in ((1.70, 0.165), (1.83, 0.075), (1.865, -0.03), (1.80, -0.14), (1.66, -0.175))], ombre, mat, lisse=False, bouts=(1, 1))
    # Rune bleue à la poitrine et mousse sur tout ce qui regarde le ciel.
    m.poids = DOS
    for a, b in (((0, 1.31), (0, 1.13)), ((0, 1.28), (0.055, 1.23)), ((0, 1.22), (-0.055, 1.17))):
        m.ligne([(a[0], a[1], 0.136), (b[0], b[1], 0.140)], [0.011, 0.011], "#6fd8ff", n=4, lueur=1.8)
    m.poids = rigide("dos3")
    for x, y, z, r in ((0.20, 1.475, -0.07, 0.095), (-0.24, 1.470, -0.04, 0.080), (0.03, 1.405, -0.13, 0.090)):
        m.bille((x, y, z), r, mousse, "foin", ecrase=(1.25, 0.45, 1.1), lisse=False)
    m.poids = TETE
    m.bille((0.045, 1.765, -0.055), 0.070, mousse, "foin", ecrase=(1.1, 0.5, 1.1), lisse=False)
    # Épée de pierre tenue à deux mains, pointe au sol.
    o = main_droite(m)
    m.baton(o - Z * 0.20, o + Z * 0.13, 0.030, ombre, mat)
    m.bille(o + Z * 0.16, 0.052, pierre, mat, n=0, lisse=False)
    m.bloc(o - Z * 0.215, (0.36, 0.055, 0.060), ombre, mat)
    m.lame(o, [(-0.23, 0.072, 0.030), (-0.86, 0.060, 0.024), (-1.04, 0.0, 0.0)], pierre, mat)
    return m


def goule(seed, peau, cheveux_):
    """Goule : voûtée, bras trop longs, gueule fendue, échine saillante."""
    m = Perso(seed)
    torse(m, peau, maigre=0.92, cotes_=assombrie(peau, "uni", 1.18))
    membres(m, peau, maigre=0.86)
    jupe(m, "#4b3a2e", bas=0.62, large=0.205, dechire=0.18)
    ceinture(m, CUIR_SOMBRE, boucle=None, gros=0.98)
    griffes(m, "#2c2621", 0.17, 4)
    face(m, peau, gueule="#5a1216", regard="#ffe23a", menton=0.045)
    m.poids = TETE
    for s in (-1, 1):
        m.gaine([[(0.100 * s, 1.560, 0.0), (0.108 * s, 1.650, 0.01), (0.095 * s, 1.605, -0.045)], [(0.225 * s, 1.700, -0.075)] * 3], peau, "uni", lisse=False)
    if cheveux_:
        for k in range(9):
            a = 0.9 + 4.5 * k / 8
            d = v3(np.sin(a), 0, np.cos(a))
            algue(m, v3(0, 1.725, -0.015) + d * v3(0.085, 0, 0.10), m.r.uniform(0.18, 0.32), cheveux_, 0.022)
    m.poids = DOS
    for y in np.linspace(1.00, 1.40, 7):
        z = -0.02 - np.interp(y, [0.93, 1.02, 1.12, 1.24, 1.34, 1.40], [0.098, 0.084, 0.104, 0.122, 0.108, 0.08]) * 0.92
        m.ligne([(0, y, z + 0.01), (0, y + 0.02, z - 0.055)], [0.028, 0.0], "#d8cfae", n=4)
    return m


def goule_1():
    return goule(414, "#d2dc86", "#3d3a34")


def goule_2():
    return goule(415, "#eec46a", None)


def porteur_cercueil():
    """Porteur de cercueil : un colosse encapuchonné, son fardeau enchaîné au dos ; quelque chose cogne dedans."""
    m = Perso(416)
    bure, bois, fer = "#4c4650", "#6e4a2e", "#7a7468"
    jambes(m, "#38343a", "#241f22", tige=0.40)
    tronc(m, bure, gros=1.18)
    jupe(m, bure, bas=0.44, large=0.262, dechire=0.10)
    ceinture(m, "#2a2023", boucle=fer, gros=1.24, ep=0.07)
    bras(m, bure, main="#b9b59c", poignet="#2a2023")
    spalieres(m, "#5a5560", 1.0)
    crane(m, yeux="#ffb84a", couleur="#c9c2a4")
    capuche(m, "#3b3640", pelerine=0.08, pointe=0.12)
    # Cercueil : hexagone allongé, planches, clous, croix de fer.
    m.poids = rigide("dos3")
    r = tourner("x", -0.10)
    o = v3(0, 1.30, -0.36)
    contour = [(-0.13, -0.62), (0.13, -0.62), (0.25, 0.32), (0.15, 0.66), (-0.15, 0.66), (-0.25, 0.32)]
    dos = lambda k, z: [o + r @ v3(x * k, y * k, z) for x, y in contour]  # noqa: E731
    m.gaine([dos(1.0, 0.13), dos(1.0, -0.10)], bois, "planches", lisse=False, bouts=(1, 1))
    m.gaine([dos(1.05, -0.095), dos(1.05, -0.130), dos(0.90, -0.155)], "#86603a", "planches", lisse=False, bouts=(0, 1))
    m.bloc(o + r @ v3(0, 0.12, -0.165), (0.045, 0.62, 0.018), fer, "fer", rot=r)
    m.bloc(o + r @ v3(0, 0.26, -0.165), (0.24, 0.045, 0.018), fer, "fer", rot=r)
    m.gaine([[p + (0, 0, 0) for p in dos(1.02, 0.02)], [p for p in dos(1.02, -0.03)]], "#b8ff7a", "uni", lisse=False, lueur=0.9)
    for y, w in ((0.36, 0.265), (-0.28, 0.205)):
        for a, b in ((v3(-w, y, -0.16), v3(w, y, -0.16)), (v3(w, y, -0.16), v3(w * 1.02, y, 0.14)), (v3(-w, y, -0.16), v3(-w * 1.02, y, 0.14))):
            n = max(3, int(np.linalg.norm(b - a) / 0.055))
            for k in range(n):
                p = a + (b - a) * (k + 0.5) / n
                m.bloc(o + r @ p, (0.052, 0.024, 0.024) if k % 2 else (0.040, 0.036, 0.034), fer, "fer")
    m.poids = DOS
    for s in (-1, 1):
        m.gaine([[p + v3(-0.024, 0, 0), p + v3(0.024, 0, 0)] for p in (v3(0.14 * s, 1.44, -0.12), v3(0.135 * s, 1.445, 0.0), v3(0.135 * s, 1.30, 0.135), v3(0.17 * s, 1.08, 0.125), v3(0.20 * s, 1.02, -0.06))],
                "#8b8478", "fer", ferme=False, dehors=(0, 0.6, 0.6))
    return m


def pavois(m, champ, bord, signe):
    """Grand pavois rectangulaire à arête, plus haut que son porteur est large."""
    m.poids = rigide("objet_g")
    o = REPOS["objet_g"] + v3(0, 0.065, -0.10)
    pt = lambda x, z, leve=0.0: o + v3(x, 0.060 - 0.9 * x * x + (0.030 if abs(x) < 0.05 else 0) + leve, z)  # noqa: E731
    xs = (-0.27, -0.16, -0.045, 0.045, 0.16, 0.27)
    zs = (0.52, 0.48, 0.10, -0.30, -0.62)
    lignes = [[pt(x * (0.80 if z == 0.52 else 1.0), z) for x in xs] for z in zs]
    m.gaine(lignes, champ, "planches", ferme=False, dehors=(0, 1, 0), envers=CUIR, lisse=False)
    contour = lignes[0] + [r[-1] for r in lignes[1:]] + lignes[-1][::-1][1:] + [r[0] for r in lignes[-2::-1]]
    m.ligne(contour, [0.024] * len(contour), bord, "fer", n=5)
    # Soleil noir peint : un disque et ses rayons.
    m.gaine([[pt(x, z, 0.010) for x in (-0.25, -0.16, -0.045, 0.045, 0.16, 0.25)] for z in (0.32, 0.22)], signe, ferme=False, dehors=(0, 1, 0))
    m.gaine([[pt(x, z, 0.010) for x in (-0.25, -0.16, -0.045, 0.045, 0.16, 0.25)] for z in (-0.36, -0.46)], signe, ferme=False, dehors=(0, 1, 0))
    for z in (0.40, 0.14, -0.12, -0.54):
        for x in (-0.225, 0.225):
            m.bille(pt(x, z, 0.012), 0.020, bord, "fer", n=0)
    m.bille(pt(0, -0.06, 0.02), 0.085, bord, "fer", ecrase=(1, 0.55, 1), lisse=False)


def pavoisier():
    m = Perso(417)
    cuir = "#33261f"
    jambes_armure(m, "#5b5f68")
    tronc(m, "#7a6a3c", gros=1.10, nuances=[1, 0.84, 1, 0.84, 1, 0.9, 1])
    jupe(m, "#7a6a3c", bas=0.52, large=0.242)
    ceinture(m, cuir, boucle=FER_NOIR, gros=1.18)
    bras_armure(m, "#5b5f68", coude=ACIER)
    spalieres(m, FER_NOIR, 1.05, bord="#8a7a52")
    crane(m)
    P.camail(m, "#4c505a")
    P.chapel(m, "#6a6e78", bord=0.230)
    P.masse(m)
    pavois(m, "#6b3a26", FER_NOIR, "#d8b04a")
    return m


def garde_obsidienne():
    """Garde d'obsidienne : plaques de verre noir taillées à facettes, veines violettes, vouge au fil brûlant."""
    m = Perso(418)
    verre, arete, feu = "#2b2636", "#5a4a78", "#b45cff"
    jambes_armure(m, verre, genou=arete, gros=1.08)
    tronc(m, "#1d1a26", "fer", gros=1.02)
    jupe(m, "#2d1f3a", bas=0.48, large=0.240, dechire=0.06)
    tassettes(m, verre, bas=0.70, large=0.236)
    plastron(m, verre, bord=arete)
    bras_armure(m, verre, coude=arete, gros=1.08)
    spalieres(m, verre, 1.18, bord=arete)
    for c, s in COTES:
        m.poids = rigide("bras_" + c)
        for x, h, a in ((0.20, 0.20, 0.25), (0.27, 0.15, 0.7), (0.15, 0.13, -0.1)):
            o = v3(x * s, 1.44, -0.06)
            m.ligne([o, o + v3(a * s, 1, -0.25) * h * 0.5, o + v3(a * s, 1, -0.35) * h], [0.046, 0.032, 0.0], "#3a3150", "fer", n=4)
    m.poids = DOS
    for pts in (((-0.075, 1.32), (-0.02, 1.24), (-0.05, 1.14)), ((0.080, 1.30), (0.03, 1.21), (0.06, 1.08)), ((-0.02, 1.24), (0.03, 1.21), (0.0, 1.06))):
        m.ligne([(x, y, 0.004 + 0.132 * np.sqrt(1 - (x / 0.21) ** 2)) for x, y in pts], [0.004, 0.011, 0.003], feu, n=4, lueur=1.9)
    P.heaume(m, verre, laiton=arete, plume=None, yeux=feu)
    m.poids = TETE
    for k in range(5):
        a = np.pi / 2 + (k - 2) * 0.62
        o = v3(0.105 * np.cos(a), 1.735, 0.125 * np.sin(a) - 0.005)
        h = 0.20 - 0.035 * abs(k - 2)
        m.ligne([o, o + v3(0.05 * np.cos(a), h, 0.05 * np.sin(a) - 0.02)], [0.030, 0.0], "#3a3150", "fer", n=4)
    o = main_droite(m)
    m.baton(o - Z * 0.42, o + Z * 0.78, 0.024, "#241d2c")
    m.plaque([(0.02, 0.76), (0.05, 0.92), (0.02, 1.16), (-0.10, 1.34), (-0.17, 1.10), (-0.13, 0.90), (-0.05, 0.76)], o, X, Z, 0.034, "#3a3150", tranche=feu)
    m.ligne([o + v3(-0.105, 0.022, 1.28), o + v3(-0.150, 0.022, 1.10), o + v3(-0.115, 0.022, 0.92)], [0.008, 0.012, 0.006], feu, n=4, lueur=2.0)
    m.ligne([o + v3(-0.105, -0.022, 1.28), o + v3(-0.150, -0.022, 1.10), o + v3(-0.115, -0.022, 0.92)], [0.008, 0.012, 0.006], feu, n=4, lueur=2.0)
    return m


def acolyte():
    """Acolyte noir : soutane, mosette pourpre, encensoir fumant et livre ouvert ; il soigne les siens."""
    m = Perso(419)
    robe, pourpre, or_, feu = "#2c2530", "#7a2a52", "#b9974e", "#ff5ad0"
    soulier(m, "g", NOIR)
    soulier(m, "d", NOIR)
    tronc(m, robe, gros=1.04)
    jupe(m, robe, bas=0.06, large=0.275, etages=5)
    m.poids = liens_jupe
    m.gaine([[(x * w, y, -0.02 + z) for x in (-1, 0, 1)] for y, w, z in ((0.93, 0.055, 0.130), (0.84, 0.060, 0.150), (0.62, 0.070, 0.208), (0.30, 0.080, 0.254))], pourpre, ferme=False, dehors=(0, 0, 1))
    m.gaine([[(x * w, y, -0.018 + z) for x in (-1, 0, 1)] for y, w, z in ((0.40, 0.079, 0.246), (0.34, 0.081, 0.252))], or_, ferme=False, dehors=(0, 0, 1))
    ceinture(m, or_, boucle=None, ep=0.035, gros=1.15)
    bras(m, robe, evase=0.50, jusque=0.70, main=OS_BLANC)
    crane(m, yeux=feu)
    capuche(m, pourpre, pelerine=0.13, pointe=0.24, envers="#2c0f1e")
    # Encensoir au bout de ses chaînes.
    o = main_droite(m)
    m.bille(o, 0.030, or_, "fer", n=0)
    for x, y in ((-0.045, 0.02), (0.045, 0.02), (0.0, -0.045)):
        m.ligne([o, o + v3(x, y, -0.40)], [0.007, 0.007], or_, "fer", n=3)
    b = o - Z * 0.47
    rond = lambda z, r: anneau(z, r, x=b[0], y=b[1], n=8, axe="z")  # noqa: E731
    m.gaine([rond(b[2] - 0.115, 0.035), rond(b[2] - 0.070, 0.088), rond(b[2] + 0.005, 0.096), rond(b[2] + 0.045, 0.060), rond(b[2] + 0.085, 0.018)], or_, "fer", lisse=False, bouts=(1, 1))
    m.gaine([rond(b[2] - 0.035, 0.099), rond(b[2] - 0.005, 0.101)], feu, "uni", lisse=False, lueur=2.0)
    # Livre ouvert.
    m.poids = rigide("objet_g")
    o = REPOS["objet_g"] + v3(0.02, 0.055, 0)
    for s in (-1, 1):
        r = tourner("z", 0.22 * s)
        m.bloc(o + v3(0.078 * s, 0.0, 0), (0.155, 0.020, 0.215), pourpre, "tissu", rot=r)
        m.bloc(o + v3(0.074 * s, 0.022, 0), (0.138, 0.026, 0.195), "#ece0c0", rot=r)
        for k in range(3):
            m.bloc(o + r @ v3(0, 0.037, 0) + v3(0.074 * s, 0.0, -0.055 + 0.055 * k), (0.095, 0.004, 0.012), "#7a2a52", rot=r)
    return m


MONSTRES = {f.__name__: f for f in (
    epouvantail, tambour, brule_1, brule_2, garde_royal, feu_follet, bourbeux, gele_1, gele_2, noye_1, noye_2, gargouille, statue_vivante,
    goule_1, goule_2, porteur_cercueil, pavoisier, garde_obsidienne, acolyte)}
