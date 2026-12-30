"""Les huit tours du jeu et leurs trois niveaux (assets/models/tours/*.glb).

Chaque niveau est un socle immobile ; l'arme qui tourne vers l'ennemi est un modèle à part.
La hauteur du plateau de chaque niveau est celle de PLATEAUX (tower.gd s'en sert aussi).

Lancement : python tools/graphismes/tours.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from batir import (ARDOISE, BLEU, BOIS, BOIS_SOMBRE, BRONZE, CREME, FER, FER_NOIR, MAGIE, OR, PIERRE,  # noqa: E402
                   PIERRE_CLAIRE, VERT_POISON, archere, banniere, bardage, bouclier, boulets, brasero, caisse, chainage, colombage,
                   corde, creneaux, drapeau, echelle, fenetre, flamme, moellons, palissade, plancher, porte, poutre, roue, sac,
                   tertre, tonneau, torche, tour_carree)
from forge import Modele, fabriquer, tourner, v3  # noqa: E402

PLATEAUX = {"archer": (0.43, 0.86, 1.22), "catapult": (0.36, 0.72, 1.08), "pikemen": (0.10, 0.12, 0.15),
            "poison": (0.36, 0.72, 1.08), "mage": (0.40, 0.84, 1.22), "bombard": (0.36, 0.72, 1.08),
            "trebuchet": (0.12, 0.30, 0.36), "banner": (0.15, 0.15, 0.2)}


def carre(r):
    """Les quatre côtés d'un carré de demi-côté r : (a, b, angle vers l'extérieur)."""
    return [((-r, r), (r, r), 0.0), ((r, r), (r, -r), np.pi / 2), ((r, -r), (-r, -r), np.pi), ((-r, -r), (-r, r), -np.pi / 2)]


def parapet_bois(m, r, y, h=0.17, ouverture=None):
    """Garde-corps de rondins pointus autour d'un plateau carré."""
    for k, (a, b, _) in enumerate(carre(r)):
        if k == ouverture:
            palissade(m, a, (a[0] + (b[0] - a[0]) * 0.3, a[1] + (b[1] - a[1]) * 0.3), h, 0.036, y=y, pointe=0.06, traverse=0.45)
            palissade(m, (a[0] + (b[0] - a[0]) * 0.7, a[1] + (b[1] - a[1]) * 0.7), b, h, 0.036, y=y, pointe=0.06, traverse=0.45)
        else:
            palissade(m, a, b, h, 0.036, y=y, pointe=0.06, traverse=0.45)


def socle_pierres(m, r, h=0.07):
    tertre(m, r * 1.12, 0.02, 14)
    for a, b, _ in carre(r):
        moellons(m, a, b, 0.0, h, 0.10, (1.02, 0.98, 0.92))


# -- Tour d'archers ---------------------------------------------------------------


def archer_1():
    m = Modele(11)
    y = PLATEAUX["archer"][0]
    tertre(m, 0.42, 0.018, 14)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((sx * 0.33, 0.03, sz * 0.33), (0.15, 0.08, 0.15), "roc", m.nuance((1.05, 1.0, 0.94), 0.1), biseau=0.02, jeu=0.008)
            m.rondin((sx * 0.335, 0.05, sz * 0.335), (sx * 0.30, y, sz * 0.30), 0.042, 7, m.nuance(BOIS, 0.08))
    for a, b, ang in carre(0.315):
        a3, b3 = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
        if ang != np.pi:
            m.rondin(a3 + v3(0, 0.10, 0), b3 * 0.97 + v3(0, y - 0.05, 0), 0.02, 5, m.nuance(BOIS_SOMBRE))
            m.rondin(b3 + v3(0, 0.10, 0), a3 * 0.97 + v3(0, y - 0.05, 0), 0.02, 5, m.nuance(BOIS_SOMBRE))
        poutre(m, a3 * 1.22 + v3(0, y - 0.045, 0), b3 * 1.22 + v3(0, y - 0.045, 0), 0.045)
    plancher(m, (0, y - 0.016, 0), (0.80, 0.80), 9)
    parapet_bois(m, 0.375, y, ouverture=1)
    echelle(m, (0.60, 0.0, 0.0), (0.42, y + 0.06, 0.0), 0.15, 6)
    banniere(m, (0, y + 0.02, 0.425), 0.17, 0.27)
    tonneau(m, (-0.22, 0.02, 0.05))
    caisse(m, (0.05, 0.02, -0.1), 0.13, 0.11, 0.3)
    return m


def archer_2():
    m = Modele(12)
    y = PLATEAUX["archer"][1]
    socle_pierres(m, 0.36)
    tour_carree(m, (0, 0), 0.68, 0.0, 0.32, "moellon", (1.02, 1.0, 0.96), angles=False)
    for a, b, _ in carre(0.335):
        moellons(m, a, b, 0.30, 0.05, 0.09, (1.05, 1.02, 0.96), 0.15, "pierre")
    for a, b, ang in carre(0.285):
        bardage(m, a, b, 0.33, y - 0.03, teinte=(0.92, 0.90, 0.88))
        r = tourner("y", ang)
        for yy in (0.36, 0.60):
            poutre(m, r @ v3(-0.31, yy, 0.305), r @ v3(0.31, yy, 0.305), 0.036)
        if ang == 0.0:
            continue
        m.boite(r @ v3(0, 0.55, 0.292), (0.10, 0.12, 0.025), "uni", (0.12, 0.11, 0.12), rot=r)
        m.boite(r @ v3(0, 0.62, 0.30), (0.15, 0.025, 0.035), "rondin", BOIS_SOMBRE, rot=r, sens="x")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.295, 0.30, sz * 0.295), (sx * 0.295, y, sz * 0.295), 0.036, 6, m.nuance(BOIS_SOMBRE))
            m.rondin((sx * 0.30, y - 0.22, sz * 0.30), (sx * 0.40, y - 0.04, sz * 0.40), 0.018, 5, BOIS_SOMBRE)
    for a, b, _ in carre(0.385):
        poutre(m, (a[0], y - 0.05, a[1]), (b[0], y - 0.05, b[1]), 0.045)
    plancher(m, (0, y - 0.016, 0), (0.84, 0.84), 9)
    parapet_bois(m, 0.395, y, ouverture=1)
    m.ajouter(porte(0.15, 0.20, True, "pierre"), (0, 0.0, 0.352))
    echelle(m, (0.62, 0.0, 0.0), (0.44, y + 0.06, 0.0), 0.15, 10)
    for s in (-1, 1):
        banniere(m, (s * 0.24, y + 0.02, 0.445), 0.15, 0.30)
    torche(m, (0.15, 0.16, 0.36))
    tonneau(m, (-0.28, 0.0, 0.42), 0.045, 0.11)
    return m


def archer_3():
    m = Modele(13)
    y = PLATEAUX["archer"][2]
    socle_pierres(m, 0.375, 0.09)
    tour_carree(m, (0, 0), 0.66, 0.0, 0.90)
    m.boite((0, 0.46, 0), (0.70, 0.035, 0.70), "pierre", PIERRE_CLAIRE, biseau=0.01)
    for a in (0.0, np.pi / 2, -np.pi / 2, np.pi):
        r = tourner("y", a)
        archere(m, r @ v3(0.0 if a else -0.17, 0.68, 0.331), a)
        # Encorbellement de bois sous le hourd.
        for x in (-0.30, -0.1, 0.1, 0.30):
            poutre(m, r @ v3(x, 0.86, 0.32), r @ v3(x, y - 0.13, 0.42), 0.036)
    for a, b, _ in carre(0.405):
        bardage(m, a, b, 0.96, y - 0.03, teinte=(0.92, 0.90, 0.88))
        poutre(m, (a[0] * 1.03, y - 0.04, a[1] * 1.03), (b[0] * 1.03, y - 0.04, b[1] * 1.03), 0.045)
        poutre(m, (a[0] * 1.02, 0.97, a[1] * 1.02), (b[0] * 1.02, 0.97, b[1] * 1.02), 0.036)
    plancher(m, (0, y - 0.016, 0), (0.88, 0.88), 10)
    parapet_bois(m, 0.415, y, 0.18)
    m.ajouter(porte(0.16, 0.22), (0.06, 0.0, 0.338))
    banniere(m, (0.0, y + 0.03, 0.47), 0.22, 0.42)
    for s in (-1, 1):
        torche(m, (0.06 + s * 0.17, 0.20, 0.34))
        bouclier(m, (s * 0.30, y - 0.13, 0.425), (0, 0, 1))
    drapeau(m, (-0.34, y, -0.34), 0.72, 0.30, 0.17)
    brasero(m, (0.30, y, -0.30), 0.15, 0.05)
    return m


# -- Piquiers -------------------------------------------------------------------------


def enceinte(m, r, y, h, cotes=10, ouverture=(), gros=0.042):
    """Palissade en cercle ; ouverture : numéros des côtés laissés libres."""
    a = np.arange(cotes + 1) * 2 * np.pi / cotes + np.pi / cotes
    p = [(np.sin(t) * r, np.cos(t) * r) for t in a]
    for k in range(cotes):
        if k not in ouverture:
            palissade(m, p[k], p[k + 1], h, gros, y=y, traverse=0.55, pointe=0.075)


def pikemen_1():
    m = Modele(21)
    y = PLATEAUX["pikemen"][0]
    tertre(m, 0.40, y, 14, teinte=(1.05, 1.02, 0.98))
    enceinte(m, 0.41, 0.0, 0.25, 10, (4, 5))
    for s in (-1, 1):
        # Pieux inclinés vers l'ennemi.
        for t in (0.35, 0.75, 1.15):
            d = v3(np.sin(t * s), 0, np.cos(t * s))
            m.rondin(d * 0.36 + v3(0, 0.02, 0), d * 0.54 + v3(0, 0.17, 0), 0.022, 5, m.nuance(BOIS), pointe=0.06)
    drapeau(m, (-0.30, y, -0.24), 0.52, 0.2, 0.13)
    return m


def pikemen_2():
    m = Modele(22)
    y = PLATEAUX["pikemen"][1]
    tertre(m, 0.42, y, 14, teinte=(1.05, 1.02, 0.98))
    plancher(m, (0, y, 0), (0.56, 0.56), 7, 0.03)
    enceinte(m, 0.42, 0.0, 0.29, 10, (4, 5))
    for k in range(7):
        t = -1.3 + k * 2.6 / 6
        d = v3(np.sin(t), 0, np.cos(t))
        m.rondin(d * 0.40 + v3(0, 0.02, 0), d * 0.56 + v3(0, 0.17, 0), 0.022, 5, m.nuance(BOIS), pointe=0.06)
    for s in (-1, 1):
        bouclier(m, (s * 0.15, 0.17, 0.455), (s * 0.3, 0, 1), 0.058)
    drapeau(m, (-0.32, y, -0.24), 0.62, 0.24, 0.15)
    torche(m, (0.32, y + 0.1, -0.26), (0, 0, 0.3), 0.18)
    return m


def pikemen_3():
    m = Modele(23)
    y = PLATEAUX["pikemen"][2]
    tertre(m, 0.43, 0.02, 14)
    n = 10
    a = np.arange(n + 1) * 2 * np.pi / n + np.pi / n
    p = [(np.sin(t) * 0.415, np.cos(t) * 0.415) for t in a]
    m.tube([(0, 0, 0), (0, y, 0)], [0.40, 0.40], n, "moellon", PIERRE, phase=0.0, mat_bout="dalle", lisse=False, fond=False)
    plancher(m, (0, y + 0.004, 0), (0.54, 0.54), 7, 0.03)
    for k in range(n):
        if k in (4, 5):
            continue
        moellons(m, p[k], p[k + 1], 0.0, 0.14, 0.09, (1.0, 0.97, 0.92), 0.135)
        creneaux(m, p[k], p[k + 1], 0.13, 2, 0.085, 0.10, 0.075, 0.05, coin=False)
    for k in range(9):
        t = -1.45 + k * 2.9 / 8
        d = v3(np.sin(t), 0, np.cos(t))
        m.rondin(d * 0.42 + v3(0, 0.02, 0), d * 0.58 + v3(0, 0.16, 0), 0.022, 5, m.nuance(BOIS), pointe=0.06)
    for s in (-1, 1):
        drapeau(m, (s * 0.34, y, -0.24), 0.66, 0.24, 0.15, sens=1)
        bouclier(m, (s * 0.16, 0.11, 0.455), (s * 0.35, 0, 1), 0.055)
    brasero(m, (0, y, -0.34), 0.15, 0.05)
    return m


# -- Catapulte --------------------------------------------------------------------------


def catapult_1():
    m = Modele(31)
    y = PLATEAUX["catapult"][0]
    socle_pierres(m, 0.40)
    tour_carree(m, (0, 0), 0.80, 0.0, y - 0.03, "moellon", (1.0, 0.98, 0.94), angles=False, dessus="terre")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((sx * 0.385, (y - 0.03) / 2, sz * 0.385), (0.13, y - 0.02, 0.13), "roc", m.nuance((1.05, 1.02, 0.96)), biseau=0.02,
                    jeu=0.006)
    for a, b, _ in carre(0.40):
        poutre(m, (a[0], y - 0.03, a[1]), (b[0], y - 0.03, b[1]), 0.06)
    plancher(m, (0, y - 0.016, 0), (0.80, 0.80), 9)
    boulets(m, (0.32, y, 0.32), 0.04, 2, "roc", (1, 0.97, 0.92))
    # Rampe de terre et de rondins.
    for k in range(3):
        m.boite((0.0, (k + 0.5) * 0.10, 0.53 - k * 0.055), (0.24, 0.10, 0.10), "rondin", m.nuance(BOIS), sens="x", biseau=0.01, bouts="bout")
    return m


def catapult_2():
    m = Modele(32)
    y = PLATEAUX["catapult"][1]
    socle_pierres(m, 0.40, 0.09)
    tour_carree(m, (0, 0), 0.76, 0.0, 0.46, "moellon", (1.0, 0.98, 0.94), angles=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            chainage(m, sx * 0.38, sz * 0.38, 0.0, 0.46, sx, sz)
            m.rondin((sx * 0.37, 0.44, sz * 0.37), (sx * 0.37, y, sz * 0.37), 0.045, 6, BOIS_SOMBRE)
    for a, b, ang in carre(0.355):
        bardage(m, a, b, 0.46, y - 0.03, teinte=(0.92, 0.90, 0.88))
        poutre(m, (a[0] * 1.09, 0.475, a[1] * 1.09), (b[0] * 1.09, 0.475, b[1] * 1.09), 0.045)
        poutre(m, (a[0] * 1.15, y - 0.04, a[1] * 1.15), (b[0] * 1.15, y - 0.04, b[1] * 1.15), 0.055)
    plancher(m, (0, y - 0.016, 0), (0.86, 0.86), 9)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.39, y - 0.02, sz * 0.39), (sx * 0.39, y + 0.16, sz * 0.39), 0.038, 6, BOIS, pointe=0.06)
    m.ajouter(porte(0.17, 0.22), (0, 0.0, 0.385))
    banniere(m, (0.0, y - 0.02, 0.435), 0.2, 0.24)
    boulets(m, (-0.33, 0.0, 0.50), 0.045, 2, "roc", (1, 0.97, 0.92))
    torche(m, (0.17, 0.18, 0.385))
    return m


def catapult_3():
    m = Modele(33)
    y = PLATEAUX["catapult"][2]
    socle_pierres(m, 0.415, 0.10)
    tour_carree(m, (0, 0), 0.80, 0.0, y - 0.10)
    m.boite((0, 0.5, 0), (0.845, 0.04, 0.845), "pierre", PIERRE_CLAIRE, biseau=0.01)
    # Consoles et couronnement.
    for ang in (0.0, np.pi / 2, np.pi, -np.pi / 2):
        r = tourner("y", ang)
        for x in np.linspace(-0.36, 0.36, 6):
            m.boite(r @ v3(x, y - 0.14, 0.425), (0.055, 0.08, 0.07), "pierre", m.nuance(PIERRE_CLAIRE), rot=r, biseau=0.01)
        if ang:
            archere(m, r @ v3(0, 0.74, 0.401), ang)
    m.boite((0, y - 0.05, 0), (0.92, 0.10, 0.92), "pierre", PIERRE, dec=(0, 0))
    m.boite((0, y - 0.005, 0), (0.90, 0.012, 0.90), "dalle", (0.98, 0.96, 0.92), faces="e")
    for a, b, _ in carre(0.42):
        for t in (0.0, 1.0):
            p = np.array(a) * (1 - t) + np.array(b) * t
            q = np.array(a) * (0.80 if t == 0 else 0.20) + np.array(b) * (0.20 if t == 0 else 0.80)
            creneaux(m, tuple(p) if t == 0 else tuple(q), tuple(q) if t == 0 else tuple(p), y, 2, 0.095, 0.10, 0.075, 0.05)
    m.ajouter(porte(0.18, 0.24), (0, 0.0, 0.405))
    for s in (-1, 1):
        banniere(m, (s * 0.24, y - 0.20, 0.415), 0.16, 0.36)
        torche(m, (s * 0.17, 0.22, 0.405))
    drapeau(m, (-0.40, y + 0.08, -0.40), 0.58, 0.28, 0.16)
    boulets(m, (0.36, 0.0, 0.50), 0.045, 2, "roc", (1, 0.97, 0.92))
    return m


def catapulte_chassis():
    """Mangonneau sans son bras. Tire vers +z ; le bras pivote en (0, 0.12, 0.02)."""
    m = Modele(34)
    for s in (-1, 1):
        poutre(m, (s * 0.13, 0.055, -0.31), (s * 0.13, 0.055, 0.31), 0.05, 0.06, BOIS)
        poutre(m, (s * 0.13, 0.06, 0.04), (s * 0.13, 0.33, 0.10), 0.045, 0.05, BOIS)
        poutre(m, (s * 0.13, 0.07, 0.27), (s * 0.13, 0.30, 0.11), 0.034, 0.04, BOIS_SOMBRE)
        for z in (-0.23, 0.23):
            roue(m, (s * 0.185, 0.075, z), 0.075, 0.035, (1, 0, 0), BOIS_SOMBRE)
    for z in (-0.29, 0.29):
        poutre(m, (-0.155, 0.06, z), (0.155, 0.06, z), 0.045)
    poutre(m, (-0.17, 0.33, 0.105), (0.17, 0.33, 0.105), 0.055, 0.06, BOIS)
    m.boite((0, 0.335, 0.072), (0.12, 0.055, 0.03), "foin", (1.0, 0.95, 0.85))
    m.tube([(-0.16, 0.115, 0.02), (0.16, 0.115, 0.02)], [0.03, 0.03], 7, "tissu", (0.84, 0.70, 0.48))
    for s in (-1, 1):
        m.tube([(s * 0.155, 0.115, 0.02), (s * 0.175, 0.115, 0.02)], [0.045, 0.045], 7, "fer", FER)
    m.tube([(-0.12, 0.075, -0.27), (0.12, 0.075, -0.27)], [0.024, 0.024], 6, "rondin", BOIS_SOMBRE)
    for a in (0.3, 1.87):
        m.rondin((0.15, 0.075 - np.sin(a) * 0.05, -0.27 - np.cos(a) * 0.05), (0.15, 0.075 + np.sin(a) * 0.05, -0.27 + np.cos(a) * 0.05),
                 0.008, 4, BOIS)
    return m


def catapulte_bras():
    """Bras de catapulte, couché vers l'arrière (-z), pivot à l'origine. Le rocher se pose à part."""
    m = Modele(35)
    m.tube([(0, 0, 0.03), (0, 0.01, -0.16), (0, 0.02, -0.30)], [0.026, 0.024, 0.02], 6, "rondin", BOIS)
    for z in (-0.08, -0.2):
        m.tube([(0, 0.004, z), (0, 0.006, z - 0.025)], [0.029, 0.029], 6, "tissu", (0.84, 0.70, 0.48), bouts=False)
    c = v3(0, 0.035, -0.33)
    m.tube([c - v3(0, 0.025, 0), c + v3(0, 0.02, 0)], [0.035, 0.062], 8, "planches", BOIS, lisse=False)
    return m


# -- Alchimiste ------------------------------------------------------------------------------


def _lanterne(m, p, teinte=VERT_POISON):
    p = np.array(p, float)
    m.boite(p, (0.035, 0.05, 0.035), "uni", teinte, lueur=0.95)
    m.boite(p + v3(0, 0.032, 0), (0.05, 0.014, 0.05), "fer", FER_NOIR)
    m.boite(p - v3(0, 0.03, 0), (0.045, 0.01, 0.045), "fer", FER_NOIR)


def _fioles(m, p, n=4, pas=0.045, axe=(1, 0, 0)):
    """Rang de flacons de couleur."""
    couleurs = [VERT_POISON, (1.1, 0.4, 0.85), (0.45, 0.8, 1.15), (1.2, 0.75, 0.2)]
    for k in range(n):
        c = np.array(p, float) + np.array(axe) * (k - (n - 1) / 2) * pas
        m.tube([c, c + v3(0, 0.022, 0), c + v3(0, 0.036, 0), c + v3(0, 0.052, 0)], [0.013, 0.017, 0.007, 0.008], 6, "uni", couleurs[k % 4],
               lueur=0.45)


def poison_1():
    m = Modele(41)
    y = PLATEAUX["poison"][0]
    socle_pierres(m, 0.37)
    for k, (a, b, ang) in enumerate(carre(0.355)):
        colombage(m, a, b, 0.05, y - 0.02, 4, True, 0.036)
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (sx * 0.36, 0.0, sz * 0.36), (sx * 0.36, y, sz * 0.36), 0.055)
    plancher(m, (0, y - 0.016, 0), (0.86, 0.86), 9, teinte=(0.92, 0.92, 0.92))
    m.ajouter(porte(0.14, 0.20, False, "bois"), (-0.15, 0.03, 0.362))
    m.ajouter(fenetre(0.10, 0.10, True, True), (0.17, 0.12, 0.364))
    for a, b, _ in carre(0.41)[1:]:
        m.rondin((a[0], y + 0.13, a[1]), (b[0], y + 0.13, b[1]), 0.014, 5, BOIS)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.41, y - 0.02, sz * 0.41), (sx * 0.41, y + (0.17 if sz > 0 else 0.30), sz * 0.41), 0.02, 5, BOIS)
    m.rondin((-0.41, y + 0.28, -0.41), (0.41, y + 0.28, -0.41), 0.012, 5, BOIS)
    for x in np.linspace(-0.3, 0.3, 6):
        # Herbes qui sèchent.
        m.tube([(x, y + 0.27, -0.41), (x, y + 0.20, -0.41), (x + 0.005, y + 0.13, -0.41)], [0.006, 0.026, 0.0], 5, "foin",
               m.nuance((0.62, 0.86, 0.5), 0.15), lisse=False, bouts=False)
    _lanterne(m, (0.41, y + 0.22, 0.41))
    tonneau(m, (0.33, 0.0, 0.47), 0.05, 0.12)
    return m


def poison_2():
    m = Modele(42)
    y = PLATEAUX["poison"][1]
    socle_pierres(m, 0.36, 0.09)
    tour_carree(m, (0, 0), 0.68, 0.0, 0.32, "moellon", (0.98, 0.98, 0.94), angles=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            chainage(m, sx * 0.34, sz * 0.34, 0.0, 0.30, sx, sz)
            poutre(m, (sx * 0.335, 0.20, sz * 0.335), (sx * 0.395, 0.36, sz * 0.395), 0.035)
    m.boite((0, 0.335, 0), (0.80, 0.045, 0.80), "rondin", BOIS_SOMBRE, sens="x")
    for a, b, ang in carre(0.385):
        colombage(m, a, b, 0.355, y - 0.02, 4, True, 0.036)
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (sx * 0.39, 0.35, sz * 0.39), (sx * 0.39, y, sz * 0.39), 0.05)
    plancher(m, (0, y - 0.016, 0), (0.88, 0.88), 9, teinte=(0.92, 0.92, 0.92))
    m.ajouter(porte(0.15, 0.20), (0.0, 0.0, 0.345))
    for x in (-0.2, 0.2):
        m.ajouter(fenetre(0.11, 0.14, True, True, seed=5), (x, 0.44, 0.392))
    for a, b, _ in carre(0.42)[1:]:
        m.rondin((a[0], y + 0.13, a[1]), (b[0], y + 0.13, b[1]), 0.014, 5, BOIS)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.42, y - 0.02, sz * 0.42), (sx * 0.42, y + (0.17 if sz > 0 else 0.32), sz * 0.42), 0.02, 5, BOIS)
        _lanterne(m, (sx * 0.42, y + 0.22, 0.42))
    m.boite((0, y + 0.10, -0.37), (0.62, 0.02, 0.10), "planches", BOIS, sens="x")
    m.boite((0, y + 0.05, -0.37), (0.58, 0.09, 0.07), "planches", BOIS_SOMBRE, sens="y")
    _fioles(m, (0, y + 0.11, -0.37), 9, 0.06)
    tonneau(m, (0.36, 0.0, 0.44), 0.05, 0.12)
    sac(m, (-0.36, 0.0, 0.45))
    return m


def poison_3():
    m = Modele(43)
    y = PLATEAUX["poison"][2]
    socle_pierres(m, 0.375, 0.10)
    tour_carree(m, (0, 0), 0.70, 0.0, 0.62)
    m.boite((0, 0.30, 0), (0.74, 0.03, 0.74), "pierre", PIERRE_CLAIRE, biseau=0.008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (sx * 0.34, 0.48, sz * 0.34), (sx * 0.41, 0.66, sz * 0.41), 0.038)
    m.boite((0, 0.645, 0), (0.86, 0.045, 0.86), "rondin", BOIS_SOMBRE, sens="x")
    for a, b, ang in carre(0.41):
        colombage(m, a, b, 0.665, y - 0.02, 5, True, 0.036)
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (sx * 0.415, 0.66, sz * 0.415), (sx * 0.415, y, sz * 0.415), 0.05)
    plancher(m, (0, y - 0.016, 0), (0.92, 0.92), 10, teinte=(0.92, 0.92, 0.92))
    m.ajouter(porte(0.17, 0.23), (0.0, 0.0, 0.355))
    for x in (-0.205, 0.205):
        m.ajouter(fenetre(0.12, 0.17, True, False, seed=5), (x, 0.76, 0.417))
        m.ajouter(fenetre(0.075, 0.10, True, False, True), (x, 0.38, 0.352))
    # Cheminée où monte la vapeur verte.
    m.boite((-0.34, 0.80, -0.36), (0.17, 1.60, 0.17), "brique", (0.95, 0.95, 0.95))
    m.boite((-0.34, 1.61, -0.36), (0.21, 0.04, 0.21), "pierre", PIERRE, biseau=0.01)
    m.boite((-0.34, 1.632, -0.36), (0.10, 0.012, 0.10), "uni", VERT_POISON, lueur=0.9)
    for a, b, _ in carre(0.44)[1:2]:
        m.rondin((a[0], y + 0.13, a[1]), (b[0], y + 0.13, b[1]), 0.014, 5, BOIS)
    for sx, sz, h in ((-1, 1, 0.18), (1, 1, 0.18), (1, -1, 0.34)):
        m.rondin((sx * 0.44, y - 0.02, sz * 0.44), (sx * 0.44, y + h, sz * 0.44), 0.02, 5, BOIS)
        _lanterne(m, (sx * 0.44, y + h + 0.05, sz * 0.44))
    # Alambic de cuivre.
    c = v3(0.30, y, -0.32)
    m.tube([c, c + v3(0, 0.05, 0)], [0.07, 0.07], 8, "brique", (0.9, 0.9, 0.9))
    m.tube([c + v3(0, 0.05, 0), c + v3(0, 0.10, 0), c + v3(0, 0.16, 0), c + v3(0, 0.21, 0)], [0.055, 0.075, 0.055, 0.018], 9, "fer",
           (1.25, 0.72, 0.42))
    m.tube([c + v3(0, 0.21, 0), c + v3(-0.03, 0.27, 0), c + v3(-0.12, 0.25, 0), c + v3(-0.18, 0.10, 0)], [0.016, 0.014, 0.012, 0.010], 6, "fer",
           (1.25, 0.72, 0.42))
    m.boite((0.0, y + 0.05, -0.38), (0.36, 0.10, 0.09), "planches", BOIS_SOMBRE, sens="y")
    _fioles(m, (0.0, y + 0.10, -0.38), 6, 0.06)
    tonneau(m, (0.37, 0.0, 0.46), 0.055, 0.13)
    caisse(m, (-0.37, 0.0, 0.46), 0.12, 0.10, 0.3)
    return m


def chaudron():
    """Chaudron de fonte sur son feu, plein d'un poison vert."""
    m = Modele(44)
    for k in range(3):
        a = k * 2 * np.pi / 3 + 0.5
        d = v3(np.cos(a), 0, np.sin(a))
        m.rondin(d * 0.17, d * 0.13 + v3(0, 0.12, 0), 0.017, 5, FER_NOIR, mat="fer")
    for k in range(5):
        a = k * 2 * np.pi / 5
        d = v3(np.cos(a), 0, np.sin(a))
        m.rondin(d * 0.15 + v3(0, 0.015, 0), d * 0.02 + v3(0, 0.03, 0), 0.016, 5, m.nuance(BOIS_SOMBRE, 0.1))
    flamme(m, (0, 0.02, 0), 0.10, n=5)
    r = [0.09, 0.165, 0.195, 0.185, 0.165, 0.18]
    h = [0.07, 0.10, 0.16, 0.22, 0.255, 0.27]
    m.tube([(0, y, 0) for y in h], r, 11, "fer", FER_NOIR, bouts=False)
    m.tube([(0, 0.075, 0), (0, 0.07, 0)], [0.09, 0.09], 11, "fer", FER_NOIR)
    m.tube([(0, 0.27, 0), (0, 0.225, 0)], [0.18, 0.15], 11, "fer", (0.28, 0.29, 0.33), bouts=False)
    m.tube([(0, 0.225, 0), (0, 0.238, 0)], [0.16, 0.158], 11, "uni", VERT_POISON, lueur=1.0, bouts=False)
    a = -np.arange(11) * 2 * np.pi / 11
    m.bout(np.stack([np.cos(a) * 0.158, np.full(11, 0.238), np.sin(a) * 0.158], 1), "uni", VERT_POISON, lueur=0.12)
    for s in (-1, 1):
        m.tube([(s * 0.185, 0.21, -0.03), (s * 0.225, 0.20, 0), (s * 0.185, 0.21, 0.03)], [0.012] * 3, 5, "fer", FER)
    m.rondin((0.05, 0.23, 0.03), (0.17, 0.40, -0.06), 0.011, 5, BOIS)
    return m


# -- Mage --------------------------------------------------------------------------------------


def _octogone(m, r0, r1, y0, y1, mat, teinte=PIERRE, dessus="dalle"):
    m.tube([(0, y0, 0), (0, y1, 0)], [r0, r1], 8, mat, teinte, phase=np.pi / 8, lisse=False, mat_bout="uni", fond=False, bouts=False,
           tour=max(1, round(2 * np.pi * r0 / 0.78)))
    a = np.pi / 8 + np.arange(8) * np.pi / 4
    m.poly([v3(np.cos(t) * r1, y1, -np.sin(t) * r1) for t in a], dessus, teinte)


def pierre_levee(m, p, h, rot, rune=True, larg=0.10, ep=0.07):
    r = tourner("y", rot) @ tourner("x", m.hasard(-0.05, 0.05))
    p = np.array(p, float)
    m.boite(p + r @ v3(0, h / 2, 0), (larg, h, ep), "roc", m.nuance((0.95, 0.98, 1.06), 0.08), rot=r, biseau=0.022, jeu=0.008)
    if rune:
        for (x, y, w, hh) in ((0, h * 0.62, 0.012, h * 0.34), (0.014, h * 0.70, 0.034, 0.012), (-0.014, h * 0.54, 0.034, 0.012)):
            q = [(x - w / 2, y - hh / 2, ep / 2 + 0.010), (x + w / 2, y - hh / 2, ep / 2 + 0.010), (x + w / 2, y + hh / 2, ep / 2 + 0.010),
                 (x - w / 2, y + hh / 2, ep / 2 + 0.010)]
            m.poly(np.array(q) @ r.T + p, "uni", MAGIE, lueur=0.98)


def mage_1():
    m = Modele(51)
    y = PLATEAUX["mage"][0]
    tertre(m, 0.44, 0.015, 14)
    _octogone(m, 0.44, 0.43, 0.0, 0.14, "moellon")
    _octogone(m, 0.375, 0.365, 0.14, 0.27, "pierre", PIERRE_CLAIRE)
    _octogone(m, 0.30, 0.29, 0.27, y, "pierre", PIERRE_CLAIRE)
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2
        pierre_levee(m, (np.sin(a) * 0.40, 0.13, np.cos(a) * 0.40), 0.36, a)
    for k in range(3):
        m.boite((0, 0.045 + k * 0.09, 0.50 - k * 0.075), (0.20, 0.09, 0.11), "pierre", m.nuance(PIERRE_CLAIRE), biseau=0.01)
    return m


def mage_2():
    m = Modele(52)
    y = PLATEAUX["mage"][1]
    tertre(m, 0.44, 0.015, 14)
    _octogone(m, 0.43, 0.41, 0.0, 0.14, "moellon")
    _octogone(m, 0.35, 0.335, 0.14, y - 0.10, "pierre", PIERRE)
    _octogone(m, 0.38, 0.38, 0.40, 0.435, "pierre", PIERRE_CLAIRE)
    _octogone(m, 0.41, 0.41, y - 0.10, y, "pierre", PIERRE_CLAIRE)
    for k in range(8):
        a = k * np.pi / 4
        r = tourner("y", a)
        if k % 2 == 0:
            m.ajouter(fenetre(0.08, 0.13, True, False, True, vitre=MAGIE), r @ v3(0, 0.50, 0.318), r)
        m.boite(r @ v3(0, y - 0.135, 0.36), (0.06, 0.07, 0.08), "pierre", m.nuance(PIERRE_CLAIRE), rot=r, biseau=0.01)
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2
        pierre_levee(m, (np.sin(a) * 0.355, y - 0.01, np.cos(a) * 0.355), 0.30, a, larg=0.085, ep=0.06)
    m.ajouter(porte(0.14, 0.18), (0, 0.13, 0.330))
    m.boite((0, 0.065, 0.47), (0.22, 0.13, 0.12), "pierre", PIERRE_CLAIRE, biseau=0.01)
    return m


def mage_3():
    m = Modele(53)
    y = PLATEAUX["mage"][2]
    tertre(m, 0.45, 0.015, 14)
    _octogone(m, 0.44, 0.42, 0.0, 0.18, "moellon")
    _octogone(m, 0.355, 0.325, 0.18, y - 0.16, "pierre", PIERRE)
    for yy in (0.52, 0.86):
        _octogone(m, 0.375, 0.375, yy, yy + 0.035, "pierre", PIERRE_CLAIRE)
    _octogone(m, 0.33, 0.43, y - 0.18, y - 0.07, "pierre", PIERRE)
    _octogone(m, 0.445, 0.445, y - 0.07, y, "pierre", PIERRE_CLAIRE)
    for k in range(8):
        a = k * np.pi / 4
        r = tourner("y", a)
        if k % 2 == 0:
            m.ajouter(fenetre(0.085, 0.15, True, False, True, vitre=MAGIE), r @ v3(0, 0.60, 0.316), r)
        else:
            # Contreforts.
            m.boite(r @ v3(0, 0.40, 0.36), (0.09, 0.80, 0.12), "pierre", m.nuance(PIERRE), rot=r, evase=0.02)
            m.boite(r @ v3(0, 0.83, 0.345), (0.10, 0.08, 0.12), "bardeau", ARDOISE, rot=r @ tourner("x", 0.5))
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2
        d = v3(np.sin(a), 0, np.cos(a))
        r = tourner("y", a)
        # Obélisques taillés.
        b = d * 0.385 + v3(0, y, 0)
        m.boite(b + v3(0, 0.03, 0), (0.12, 0.06, 0.12), "pierre", PIERRE_CLAIRE, rot=r, biseau=0.01)
        m.tube([b + v3(0, 0.05, 0), b + v3(0, 0.36, 0), b + v3(0, 0.45, 0)], [0.055, 0.038, 0.0], 4, "roc", (0.92, 0.98, 1.1), lisse=False,
               phase=a, bouts=False)
        m.boule(b + v3(0, 0.49, 0), 0.026, "uni", MAGIE, 0, lueur=1.6)
    m.ajouter(porte(0.15, 0.19), (0, 0.17, 0.340))
    for k in range(2):
        m.boite((0, 0.045 + k * 0.09, 0.52 - k * 0.075), (0.22, 0.09, 0.11), "pierre", PIERRE_CLAIRE, biseau=0.01)
    return m


def cristal():
    """Cristal bleu taillé, posé sur un petit autel."""
    m = Modele(54)
    m.tube([(0, 0, 0), (0, 0.05, 0), (0, 0.09, 0)], [0.11, 0.085, 0.10], 8, "pierre", PIERRE_CLAIRE, lisse=False)
    for (x, z, h, r, i) in ((0, 0, 0.34, 0.062, 0.0), (0.05, 0.03, 0.20, 0.036, 0.3), (-0.05, 0.02, 0.17, 0.034, -0.35),
                            (0.0, -0.05, 0.19, 0.034, 0.1)):
        b = v3(x, 0.08, z)
        d = v3(np.sin(i), np.cos(i), z * 2)
        d /= np.linalg.norm(d)
        t = np.array(MAGIE) * m.hasard(0.85, 1.1)
        m.tube([b, b + d * h * 0.72, b + d * h], [r * 0.8, r, 0.0], 6, "uni", t, lisse=False, bouts=False, lueur=0.75)
    return m


def eclat():
    """Éclat de cristal qui flotte autour de l'autel."""
    m = Modele(55)
    m.tube([(0, -0.05, 0), (0, 0.0, 0), (0, 0.065, 0)], [0.0, 0.022, 0.0], 5, "uni", MAGIE, lisse=False, bouts=False, lueur=1.4)
    return m


# -- Bombarde ----------------------------------------------------------------------------------


def _gabion(m, p, r=0.10, h=0.22):
    """Panier d'osier rempli de terre."""
    p = np.array(p, float)
    m.tube([p, p + v3(0, h * 0.5, 0), p + v3(0, h, 0)], [r, r * 1.05, r], 9, "chaume", m.nuance((0.92, 0.84, 0.76), 0.1), lisse=False, etire=1.0,
           mat_bout="terre")
    for y in (0.12, 0.5, 0.9):
        m.tube([p + v3(0, h * y - 0.012, 0), p + v3(0, h * y + 0.012, 0)], [r * 1.09, r * 1.09], 9, "rondin", BOIS_SOMBRE, bouts=False, lisse=False)


def _poudre(m, p, n=2):
    p = np.array(p, float)
    for k in range(n):
        tonneau(m, p + v3((k - (n - 1) / 2) * 0.10, 0, 0), 0.045, 0.11, teinte=(0.8, 0.76, 0.74))


def bombard_1():
    m = Modele(61)
    y = PLATEAUX["bombard"][0]
    socle_pierres(m, 0.40)
    # Terre-plein tenu par des rondins couchés.
    for ang in (0.0, np.pi / 2, np.pi, -np.pi / 2):
        r = tourner("y", ang)
        for k in range(4):
            m.rondin(r @ v3(-0.42, 0.045 + k * 0.078, 0.385), r @ v3(0.42, 0.045 + k * 0.078, 0.385), 0.041, 6, m.nuance(BOIS_SOMBRE, 0.12))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.415, 0, sz * 0.415), (sx * 0.415, y + 0.03, sz * 0.415), 0.045, 6, BOIS, pointe=0.05)
    m.boite((0, y - 0.05, 0), (0.78, 0.06, 0.78), "terre", (1, 1, 1), faces="e")
    plancher(m, (0, y - 0.012, 0), (0.56, 0.62), 7, sens="z")
    for x, z in ((-0.31, 0.30), (0.31, 0.30), (0.33, 0.06), (-0.33, 0.06)):
        _gabion(m, (x, y - 0.03, z), 0.095, 0.19)
    boulets(m, (0.30, y - 0.02, -0.28), 0.036, 2)
    _poudre(m, (-0.28, y - 0.02, -0.30))
    return m


def bombard_2():
    m = Modele(62)
    y = PLATEAUX["bombard"][1]
    socle_pierres(m, 0.41, 0.10)
    m.boite((0, (y - 0.08) / 2, 0), (0.74, y - 0.08, 0.74), "brique", (1, 1, 1), dec=(0, 0), evase=0.045, faces="abcd")
    for sx in (-1, 1):
        for sz in (-1, 1):
            for k in range(7):
                yy = (k + 0.5) * (y - 0.08) / 7
                e = 0.37 + 0.045 * (1 - yy / (y - 0.08)) + 0.012
                l1, l2 = (0.12, 0.07) if k % 2 else (0.07, 0.12)
                m.boite((sx * (e - l1 / 2), yy, sz * (e - l2 / 2)), (l1, (y - 0.08) / 7 * 0.93, l2), "pierre", m.nuance(PIERRE_CLAIRE, 0.1), biseau=0.008,
                        dec=m.r.uniform(0, 1, 2))
    m.boite((0, y - 0.05, 0), (0.86, 0.09, 0.86), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.boite((0, y - 0.003, 0), (0.84, 0.01, 0.84), "dalle", PIERRE, faces="e")
    for a, b, _ in carre(0.40):
        for p, q in ((a, b), (b, a)):
            c = (p[0] * 0.72 + q[0] * 0.28, p[1] * 0.72 + q[1] * 0.28)
            m.boite(((p[0] + c[0]) / 2, y + 0.075, (p[1] + c[1]) / 2), (abs(p[0] - c[0]) + 0.08, 0.15, abs(p[1] - c[1]) + 0.08), "brique", (1, 1, 1))
            m.boite(((p[0] + c[0]) / 2, y + 0.16, (p[1] + c[1]) / 2), (abs(p[0] - c[0]) + 0.11, 0.03, abs(p[1] - c[1]) + 0.11), "pierre", PIERRE_CLAIRE,
                    biseau=0.008)
    m.ajouter(porte(0.17, 0.22), (0, 0.0, 0.405))
    torche(m, (0.17, 0.2, 0.395))
    banniere(m, (0.0, y - 0.09, 0.44), 0.18, 0.24)
    boulets(m, (0.34, 0.0, 0.52), 0.042, 2)
    _poudre(m, (-0.32, 0, 0.50))
    return m


def bombard_3():
    m = Modele(63)
    y = PLATEAUX["bombard"][2]
    socle_pierres(m, 0.43, 0.12)
    m.boite((0, 0.26, 0), (0.80, 0.52, 0.80), "pierre", PIERRE, dec=(0, 0), evase=0.04, faces="abcd")
    m.boite((0, 0.535, 0), (0.86, 0.045, 0.86), "pierre", PIERRE_CLAIRE, biseau=0.012)
    tour_carree(m, (0, 0), 0.78, 0.55, y - 0.08, "brique", (1, 1, 1))
    for ang in (0.0, np.pi / 2, np.pi, -np.pi / 2):
        r = tourner("y", ang)
        for x in np.linspace(-0.36, 0.36, 5):
            m.boite(r @ v3(x, y - 0.13, 0.42), (0.06, 0.09, 0.08), "pierre", m.nuance(PIERRE_CLAIRE), rot=r, biseau=0.01)
        if ang:
            # Sabord sombre cerclé de pierre.
            m.boite(r @ v3(0, 0.74, 0.392), (0.17, 0.14, 0.02), "pierre", PIERRE_CLAIRE, rot=r)
            m.boite(r @ v3(0, 0.74, 0.398), (0.11, 0.085, 0.02), "uni", (0.13, 0.12, 0.13), rot=r)
    m.boite((0, y - 0.05, 0), (0.93, 0.09, 0.93), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.boite((0, y - 0.003, 0), (0.91, 0.01, 0.91), "dalle", PIERRE, faces="e")
    for a, b, _ in carre(0.43):
        for p, q in ((a, b), (b, a)):
            c = (p[0] * 0.70 + q[0] * 0.30, p[1] * 0.70 + q[1] * 0.30)
            m.boite(((p[0] + c[0]) / 2, y + 0.08, (p[1] + c[1]) / 2), (abs(p[0] - c[0]) + 0.085, 0.16, abs(p[1] - c[1]) + 0.085), "pierre", PIERRE)
            m.boite(((p[0] + c[0]) / 2, y + 0.172, (p[1] + c[1]) / 2), (abs(p[0] - c[0]) + 0.115, 0.03, abs(p[1] - c[1]) + 0.115), "pierre", PIERRE_CLAIRE,
                    biseau=0.008)
    m.ajouter(porte(0.19, 0.25), (0, 0.0, 0.432))
    for s in (-1, 1):
        torche(m, (s * 0.18, 0.24, 0.425))
        banniere(m, (s * 0.24, y - 0.16, 0.405), 0.17, 0.36)
    drapeau(m, (-0.43, y + 0.17, -0.43), 0.5, 0.28, 0.16)
    boulets(m, (0.38, 0.0, 0.54), 0.045, 2)
    _poudre(m, (-0.36, 0, 0.53))
    return m


def bombarde():
    """Bombarde de bronze cerclée de fer sur son affût. Tire vers +z."""
    m = Modele(64)
    for s in (-1, 1):
        poutre(m, (s * 0.075, 0.10, -0.24), (s * 0.075, 0.115, 0.16), 0.045, 0.09, BOIS_SOMBRE)
        roue(m, (s * 0.135, 0.095, 0.05), 0.095, 0.04, (1, 0, 0), BOIS)
        roue(m, (s * 0.115, 0.06, -0.19), 0.06, 0.035, (1, 0, 0), BOIS)
    for z in (-0.2, 0.05):
        poutre(m, (-0.13, 0.08, z), (0.13, 0.08, z), 0.04)
    d = v3(0, np.sin(0.16), np.cos(0.16))
    o = v3(0, 0.18, -0.02)
    pts = [-0.25, -0.22, -0.10, 0.02, 0.18, 0.30, 0.33, 0.36]
    ray = [0.045, 0.078, 0.082, 0.074, 0.066, 0.064, 0.082, 0.078]
    m.tube([o + d * z for z in pts], ray, 10, "fer", BRONZE, bouts=False)
    m.tube([o + d * -0.25, o + d * -0.29, o + d * -0.32], [0.022, 0.03, 0.0], 7, "fer", BRONZE, bouts=False)
    m.tube([o + d * -0.25, o + d * -0.249], [0.045, 0.045], 10, "fer", BRONZE)
    m.tube([o + d * 0.36, o + d * 0.30], [0.078, 0.046], 10, "fer", np.array(BRONZE) * 0.8, bouts=False)
    m.tube([o + d * 0.30, o + d * 0.301], [0.046, 0.046], 10, "uni", (0.08, 0.08, 0.09), mat_bout="uni")
    for z in (-0.16, -0.03, 0.10, 0.24):
        m.tube([o + d * (z - 0.014), o + d * (z + 0.014)], [0.089, 0.087], 10, "fer", FER_NOIR, bouts=False)
    m.tube([o + d * -0.18 + v3(0, 0.075, 0), o + d * -0.18 + v3(0, 0.10, 0)], [0.012, 0.008], 5, "tissu", CREME)
    return m


# -- Trébuchet ------------------------------------------------------------------------------------


def trebuchet_1():
    m = Modele(71)
    y = PLATEAUX["trebuchet"][0]
    tertre(m, 0.44, 0.03, 14)
    for ang in (0.0, np.pi / 2, np.pi, -np.pi / 2):
        r = tourner("y", ang)
        m.rondin(r @ v3(-0.46, 0.05, 0.40), r @ v3(0.46, 0.05, 0.40), 0.05, 7, m.nuance(BOIS_SOMBRE))
    plancher(m, (0, y - 0.016, 0), (0.84, 0.84), 9, 0.036, teinte=(0.95, 0.94, 0.92))
    boulets(m, (0.34, y, 0.33), 0.045, 2, "roc", (1, 0.97, 0.92))
    return m


def trebuchet_2():
    m = Modele(72)
    y = PLATEAUX["trebuchet"][1]
    socle_pierres(m, 0.42, 0.09)
    tour_carree(m, (0, 0), 0.84, 0.0, y - 0.03, "moellon", (1.0, 0.98, 0.94), angles=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            chainage(m, sx * 0.42, sz * 0.42, 0.0, y - 0.03, sx, sz)
            m.rondin((sx * 0.40, y - 0.02, sz * 0.40), (sx * 0.40, y + 0.15, sz * 0.40), 0.035, 6, BOIS, pointe=0.055)
    for a, b, _ in carre(0.41):
        poutre(m, (a[0], y - 0.03, a[1]), (b[0], y - 0.03, b[1]), 0.05)
    plancher(m, (0, y - 0.012, 0), (0.80, 0.80), 9, 0.036)
    banniere(m, (0.0, y - 0.01, 0.44), 0.18, 0.22)
    boulets(m, (0.32, y, 0.32), 0.045, 2, "roc", (1, 0.97, 0.92))
    return m


def trebuchet_3():
    m = Modele(73)
    y = PLATEAUX["trebuchet"][2]
    socle_pierres(m, 0.435, 0.11)
    tour_carree(m, (0, 0), 0.86, 0.0, y - 0.03)
    m.boite((0, y - 0.035, 0), (0.92, 0.07, 0.92), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.boite((0, y + 0.002, 0), (0.90, 0.01, 0.90), "dalle", PIERRE, faces="e")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((sx * 0.40, y + 0.10, sz * 0.40), (0.115, 0.20, 0.115), "pierre", PIERRE, dec=m.r.uniform(0, 1, 2))
            m.boite((sx * 0.40, y + 0.21, sz * 0.40), (0.145, 0.03, 0.145), "pierre", PIERRE_CLAIRE, biseau=0.01)
    for sx in (-1, 1):
        brasero(m, (sx * 0.40, y + 0.22, 0.40), 0.10, 0.04)
        drapeau(m, (sx * 0.40, y + 0.22, -0.40), 0.5, 0.26, 0.15)
    for s in (-1, 1):
        banniere(m, (s * 0.24, y - 0.06, 0.468), 0.16, 0.25)
    boulets(m, (0.0, 0.0, 0.52), 0.05, 2, "roc", (1, 0.97, 0.92))
    return m


def trebuchet_chassis():
    """Bâti du trébuchet. Tire vers +z ; la verge pivote en (0, 0.52, 0)."""
    m = Modele(74)
    for s in (-1, 1):
        x = s * 0.115
        poutre(m, (x, 0.03, -0.32), (x, 0.03, 0.32), 0.05, 0.06, BOIS)
        poutre(m, (x * 1.15, 0.05, -0.23), (x * 0.9, 0.55, -0.005), 0.042, 0.046, BOIS)
        poutre(m, (x * 1.15, 0.05, 0.23), (x * 0.9, 0.55, 0.005), 0.042, 0.046, BOIS)
        poutre(m, (x * 1.05, 0.22, -0.16), (x * 1.05, 0.22, 0.16), 0.032, 0.036, BOIS_SOMBRE)
        poutre(m, (x, 0.05, 0.0), (x, 0.53, 0.0), 0.034, 0.036, BOIS_SOMBRE)
        m.boite((x * 0.92, 0.53, 0), (0.05, 0.075, 0.09), "fer", FER, biseau=0.01)
    for z in (-0.29, 0.0, 0.29):
        poutre(m, (-0.16, 0.035, z), (0.16, 0.035, z), 0.045)
    m.tube([(-0.16, 0.53, 0), (0.16, 0.53, 0)], [0.022, 0.022], 7, "fer", FER)
    m.tube([(-0.105, 0.085, -0.27), (0.105, 0.085, -0.27)], [0.03, 0.03], 7, "rondin", BOIS_SOMBRE)
    roue(m, (0.15, 0.085, -0.27), 0.075, 0.022, (1, 0, 0), BOIS)
    return m


def trebuchet_verge():
    """Verge au repos : contrepoids levé vers +z, fronde vers -z. Pivot à l'origine. Le rocher se pose à part."""
    m = Modele(75)
    # Longue verge : petit bras vers l'avant, grand bras vers l'arrière, légèrement incliné vers le bas.
    d = v3(0, np.sin(0.62), np.cos(0.62))
    m.tube([d * 0.20, d * 0.0, d * -0.30, d * -0.62], [0.032, 0.034, 0.026, 0.016], 6, "rondin", BOIS)
    for t in (0.1, -0.12, -0.32):
        m.tube([d * (t - 0.012), d * (t + 0.012)], [0.037, 0.036], 6, "fer", FER_NOIR, bouts=False)
    # Contrepoids : coffre de bois plein de pierres, suspendu.
    c = d * 0.20 + v3(0, -0.13, 0)
    for s in (-1, 1):
        poutre(m, d * 0.19 + v3(s * 0.045, 0.01, 0), c + v3(s * 0.045, 0.04, 0), 0.018)
    m.boite(c, (0.15, 0.13, 0.15), "planches", BOIS, sens="x")
    for s in (-1, 1):
        m.boite(c + v3(s * 0.05, 0, 0), (0.018, 0.14, 0.16), "fer", FER_NOIR)
    for k in range(5):
        m.boule(c + v3(m.hasard(-0.05, 0.05), 0.07, m.hasard(-0.05, 0.05)), 0.032, "roc", m.nuance(PIERRE), 0, 0.1)
    # Fronde et rocher.
    b = d * -0.62
    p = b + v3(0, -0.10, 0.17)
    for s in (-1, 1):
        corde(m, b, p + v3(s * 0.03, 0.02, 0), 0.005)
    m.boite(p - v3(0, 0.035, 0), (0.08, 0.012, 0.06), "tissu", (0.7, 0.52, 0.36), biseau=0.004)
    return m


# -- Étendard de guerre --------------------------------------------------------------------------


def _socle_marches(m, tailles, h=0.075, mat="pierre"):
    y = 0.0
    for c in tailles:
        m.boite((0, y + h / 2, 0), (c, h, c), mat, m.nuance(PIERRE_CLAIRE if mat == "pierre" else PIERRE, 0.04), biseau=0.012, dec=(0, 0))
        y += h
    m.boite((0, y + 0.002, 0), (tailles[-1] - 0.03, 0.01, tailles[-1] - 0.03), "dalle", PIERRE, faces="e")
    return y


def _grand_etendard(m, y, h, larg, haut):
    """Mât central à traverse et grande bannière tournée vers la caméra."""
    m.boite((0, y + 0.05, 0), (0.14, 0.10, 0.14), "pierre", PIERRE_CLAIRE, biseau=0.015)
    m.rondin((0, y, 0), (0, y + h, 0), 0.022, 7, BOIS, r2=0.017)
    m.rondin((-larg / 2 - 0.05, y + h - 0.08, 0.02), (larg / 2 + 0.05, y + h - 0.08, 0.02), 0.014, 6, BOIS_SOMBRE)
    for s in (-1, 1):
        m.boule((s * (larg / 2 + 0.06), y + h - 0.08, 0.02), 0.02, "fer", OR, 1)
    m.tube([(0, y + h, 0), (0, y + h + 0.04, 0), (0, y + h + 0.14, 0)], [0.012, 0.028, 0.0], 5, "fer", OR, lisse=False)
    banniere(m, (0, y + h - 0.09, 0.034), larg, haut, vent=0.05)


def banner_1():
    m = Modele(81)
    tertre(m, 0.42, 0.015, 14)
    y = _socle_marches(m, (0.70, 0.48))
    _grand_etendard(m, y, 0.92, 0.36, 0.66)
    for s in (-1, 1):
        m.boite((s * 0.29, 0.10, 0.29), (0.07, 0.10, 0.07), "pierre", PIERRE, biseau=0.01)
    return m


def banner_2():
    m = Modele(82)
    tertre(m, 0.43, 0.015, 14)
    y = _socle_marches(m, (0.76, 0.50))
    _grand_etendard(m, y, 1.0, 0.38, 0.70)
    for s in (-1, 1):
        drapeau(m, (s * 0.30, 0.07, -0.26), 0.72, 0.24, 0.16)
        bouclier(m, (s * 0.17, 0.085, 0.385), (0, 0, 1), 0.06)
    # Tambour de guerre.
    m.tube([(0.27, 0.075, 0.25), (0.27, 0.135, 0.25), (0.27, 0.19, 0.25)], [0.065, 0.072, 0.065], 9, "planches", BLEU, tour=2, mat_bout="tissu")
    for yy in (0.085, 0.18):
        m.tube([(0.27, yy - 0.008, 0.25), (0.27, yy + 0.008, 0.25)], [0.071, 0.071], 9, "rondin", OR, bouts=False)
    return m


def banner_3():
    m = Modele(83)
    tertre(m, 0.45, 0.015, 14)
    y = _socle_marches(m, (0.84, 0.62, 0.42), 0.068)
    _grand_etendard(m, y, 1.06, 0.42, 0.76)
    for s in (-1, 1):
        etend = v3(s * 0.33, 0.06, -0.28)
        m.rondin(etend, etend + v3(0, 0.80, 0), 0.015, 6, BOIS)
        m.tube([etend + v3(0, 0.80, 0), etend + v3(0, 0.83, 0), etend + v3(0, 0.90, 0)], [0.008, 0.02, 0.0], 5, "fer", OR, lisse=False)
        banniere(m, etend + v3(0, 0.78, 0.018), 0.20, 0.44)
        brasero(m, (s * 0.33, 0.065, 0.33), 0.17, 0.055)
        bouclier(m, (s * 0.15, 0.08, 0.425), (0, 0, 1), 0.06, teinte=BLEU)
    return m


# -- Projectiles ------------------------------------------------------------------------------------


def fleche():
    m = Modele(91)
    m.rondin((0, 0, 0.16), (0, 0, -0.16), 0.007, 5, (1.1, 1.0, 0.9), r2=0.006)
    m.tube([(0, 0, -0.15), (0, 0, -0.165), (0, 0, -0.21)], [0.006, 0.016, 0.0], 4, "fer", (1.1, 1.1, 1.15), lisse=False, bouts=False)
    for a in (0.0, 2.1, 4.2):
        d = v3(np.cos(a), np.sin(a), 0) * 0.026
        q = [v3(0, 0, 0.09), v3(0, 0, 0.16), d + v3(0, 0, 0.17), d + v3(0, 0, 0.12)]
        m.poly(q, "tissu", CREME)
        m.poly(q[::-1], "tissu", CREME)
    return m


def rocher():
    m = Modele(92)
    m.boule((0, 0, 0), 0.095, "roc", (1.02, 0.98, 0.92), 1, 0.13, lisse=False)
    return m


def boulet():
    m = Modele(93)
    m.boule((0, 0, 0), 0.06, "fer", FER_NOIR, 1)
    return m


def fiole():
    m = Modele(94)
    m.boule((0, 0, 0), 0.055, "uni", VERT_POISON, 1, lueur=0.9)
    m.tube([(0, 0.045, 0), (0, 0.085, 0), (0, 0.09, 0)], [0.022, 0.018, 0.026], 6, "uni", (0.85, 1.05, 0.9), lueur=0.2)
    m.tube([(0, 0.085, 0), (0, 0.115, 0)], [0.017, 0.019], 6, "rondin", BOIS)
    return m


FLOTTANTS = ("catapulte_bras", "trebuchet_verge", "eclat", "fleche", "rocher", "boulet", "fiole")
# Armes et projectiles : la neige ne tient pas sur ce qui sert sans arrêt.
ARMES = {f.__name__: f for f in (catapulte_chassis, catapulte_bras, chaudron, cristal, eclat, bombarde, trebuchet_chassis, trebuchet_verge,
                                 fleche, rocher, boulet, fiole)}
MODELES = {f"{k}_{n}": globals()[f"{k}_{n}"] for k in PLATEAUX for n in (1, 2, 3)} | ARMES


if __name__ == "__main__":
    fabriquer(MODELES, "tours", FLOTTANTS, ARMES)
