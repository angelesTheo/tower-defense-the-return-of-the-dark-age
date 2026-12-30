"""Maisons, moulin, champs et objets des villageois (assets/models/decor/*.glb).

Lancement : python tools/graphismes/village.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from batir import (BLEU, BOIS, BOIS_GRIS, BOIS_SOMBRE, CREME, FER, FER_NOIR, OR, OS, PIERRE, PIERRE_CLAIRE, ROUGE,  # noqa: E402
                   banniere, bardage, bouclier, caisse, chainage, cheminee, colombage, corde, drapeau, echelle, etoffe, fenetre, flamme,
                   le_long, meule, moellons, palissade, plancher, porte, poutre, rang, roue, sac, tertre, toit, toit_chaume, toit_croupe, tonneau,
                   torche, tour_carree)
from forge import Modele, fabriquer, tourner, v3  # noqa: E402


def rect(x, z):
    """Côtés d'un rectangle centré : (a, b, angle, longueur)."""
    return [((-x, z), (x, z), 0.0), ((x, z), (x, -z), np.pi / 2), ((x, -z), (-x, -z), np.pi), ((-x, -z), (-x, z), -np.pi / 2)]


# -- Maisons ---------------------------------------------------------------------


def chaumiere():
    """Longue maison de torchis sous un gros toit de chaume."""
    m = Modele(201)
    x, z, h = 0.40, 0.27, 0.34
    tertre(m, 0.56, 0.012, 16)
    for a, b, _ in rect(x, z):
        moellons(m, a, b, 0.0, 0.075, 0.07, (1.02, 0.98, 0.92), 0.11)
        colombage(m, a, b, 0.06, h, 5 if abs(a[0] - b[0]) > 0.1 else 3, True, 0.034)
    m.ajouter(porte(0.15, 0.25, False, "bois"), (-0.10, 0.02, z + 0.008))
    m.ajouter(fenetre(0.095, 0.095), (0.20, 0.15, z + 0.008))
    m.ajouter(fenetre(0.085, 0.09), (x + 0.008, 0.15, 0.0), tourner("y", np.pi / 2))
    m.ajouter(fenetre(0.085, 0.09), (-0.30, 0.16, z + 0.008))
    toit_chaume(m, (0, h, 0), 2 * x, 2 * z, 0.34)
    cheminee(m, x + 0.03, -0.08, 0.0, 0.84, 0.13)
    tonneau(m, (0.36, 0.0, z + 0.10), 0.05, 0.12)
    m.boite((-0.31, 0.055, z + 0.09), (0.20, 0.022, 0.07), "planches", BOIS, sens="x")
    for s in (-1, 1):
        m.boite((-0.31 + s * 0.075, 0.025, z + 0.09), (0.025, 0.05, 0.06), "rondin", BOIS_SOMBRE, sens="y")
    return m


def cabane():
    """Cabane de rondins couchés, toit de bardeaux et réserve de bûches."""
    m = Modele(202)
    x, z, r = 0.36, 0.27, 0.036
    tertre(m, 0.52, 0.012, 16)
    for k in range(5):
        y = 0.045 + k * r * 1.9
        for s in (-1, 1):
            t = m.nuance((0.90, 0.88, 0.86), 0.12)
            m.rondin((-x - 0.07, y, s * z), (x + 0.07, y, s * z), r, 7, t, r2=r)
            m.rondin((s * x, y + r * 0.95, -z - 0.07), (s * x, y + r * 0.95, z + 0.07), r, 7, m.nuance((0.90, 0.88, 0.86), 0.12), r2=r)
    m.boite((0, 0.17, 0), (2 * x - 0.04, 0.33, 2 * z - 0.04), "planches", (0.4, 0.37, 0.35), sens="y")
    m.boite((-0.06, 0.15, z + 0.03), (0.21, 0.30, 0.03), "rondin", BOIS_SOMBRE, sens="y")
    m.ajouter(porte(0.15, 0.25, False, "bois"), (-0.06, 0.02, z + 0.045))
    m.boite((0.21, 0.20, z + 0.03), (0.15, 0.14, 0.03), "rondin", BOIS_SOMBRE, sens="x")
    m.ajouter(fenetre(0.085, 0.085, True, False), (0.21, 0.155, z + 0.045))
    toit(m, (0, 0.36, 0), 2 * x + 0.04, 2 * z + 0.04, 0.27, pignon="planches", debord=0.09)
    cheminee(m, -0.22, -0.10, 0.45, 0.76, 0.12)
    # Bûches empilées sous l'avancée du toit.
    for i in range(4):
        for j in range(3 - i // 2):
            m.rondin((x + 0.055, 0.035 + j * 0.058, -0.18 + i * 0.062 + 0.03 * (j % 2)), (x + 0.20, 0.035 + j * 0.058, -0.18 + i * 0.062 + 0.03 * (j % 2)),
                     0.030, 6, m.nuance((1.05, 1.02, 0.98), 0.12))
    m.tube([(0.44, 0, 0.25), (0.44, 0.09, 0.25)], [0.055, 0.05], 8, "rondin", BOIS_SOMBRE)
    m.rondin((0.44, 0.085, 0.25), (0.52, 0.20, 0.27), 0.010, 5, BOIS)
    m.boite((0.445, 0.11, 0.25), (0.055, 0.045, 0.014), "fer", FER)
    return m


def maison_haute():
    """Maison de bourg : rez-de-chaussée de pierre, étage à colombages en encorbellement."""
    m = Modele(203)
    c, h1, h2 = 0.29, 0.30, 0.61
    tertre(m, 0.50, 0.012, 16)
    tour_carree(m, (0, 0), 2 * c, 0.0, h1, "moellon", (1.03, 1.0, 0.95), angles=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            chainage(m, sx * c, sz * c, 0.0, h1, sx, sz)
            poutre(m, (sx * c, h1 - 0.12, sz * c), (sx * (c + 0.055), h1 + 0.02, sz * (c + 0.055)), 0.035)
    k = c + 0.06
    m.boite((0, h1 + 0.018, 0), (2 * k + 0.03, 0.045, 2 * k + 0.03), "rondin", BOIS_SOMBRE, sens="x")
    for a, b, _ in rect(k, k):
        colombage(m, a, b, h1 + 0.04, h2, 4, True, 0.036, vides=(1,))
    m.ajouter(porte(0.16, 0.23), (-0.10, 0.0, c + 0.004))
    m.ajouter(fenetre(0.10, 0.10), (0.15, 0.13, c + 0.006))
    m.ajouter(fenetre(0.12, 0.13), (0, h1 + 0.10, k + 0.01))
    for s in (-1, 1):
        m.ajouter(fenetre(0.12, 0.13), (s * (k + 0.01), h1 + 0.10, 0), tourner("y", s * np.pi / 2))
    toit(m, (0, h2, 0), 2 * k, 2 * k, 0.40, "tuile", axe="z", pignon="torchis", debord=0.07)
    m.ajouter(fenetre(0.075, 0.08, True, False), (0, h2 + 0.11, k + 0.012))
    cheminee(m, 0.18, -0.16, h2 + 0.10, h2 + 0.50, 0.12, "brique")
    m.rondin((0.27, h1 + 0.24, k), (0.27, h1 + 0.24, k + 0.14), 0.010, 5, BOIS_SOMBRE)
    m.boite((0.27, h1 + 0.165, k + 0.09), (0.018, 0.10, 0.085), "planches", (0.9, 0.42, 0.3), sens="y")
    tonneau(m, (0.31, 0, c + 0.11), 0.05, 0.12)
    caisse(m, (0.20, 0, c + 0.13), 0.10, 0.085, 0.4)
    return m


def longere():
    """Maison de planches sur soubassement de pierre, avec un appentis."""
    m = Modele(204)
    x, z, h = 0.38, 0.26, 0.36
    tertre(m, 0.55, 0.012, 16)
    for a, b, _ in rect(x, z):
        moellons(m, a, b, 0.0, 0.10, 0.075, (1.02, 0.99, 0.94), 0.12)
        bardage(m, a, b, 0.09, h, 0.075, teinte=(0.95, 0.90, 0.86))
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (sx * x, 0.0, sz * z), (sx * x, h, sz * z), 0.05)
    m.ajouter(porte(0.16, 0.24, False, "bois", (0.55, 0.72, 0.80)), (0.06, 0.02, z + 0.018))
    m.ajouter(fenetre(0.10, 0.10), (-0.20, 0.16, z + 0.018))
    m.ajouter(fenetre(0.08, 0.09), (0.27, 0.17, z + 0.018))
    toit(m, (0, h, 0), 2 * x, 2 * z, 0.31, teinte=(1.0, 0.94, 0.9), pignon="planches", debord=0.085)
    cheminee(m, 0.20, -0.09, h + 0.05, h + 0.42, 0.12)
    # Auvent sur la porte.
    for s in (-1, 1):
        m.rondin((0.06 + s * 0.12, 0, z + 0.17), (0.06 + s * 0.12, 0.29, z + 0.17), 0.014, 5, BOIS_SOMBRE)
    sac(m, (-0.32, 0, z + 0.10))
    sac(m, (-0.24, 0, z + 0.12), 0.065)
    roue(m, (x + 0.035, 0.11, 0.05), 0.10, 0.025, (1, 0, 0.12))
    return m


def grange():
    """Grange ouverte pleine de foin."""
    m = Modele(205)
    x, z, h = 0.38, 0.28, 0.38
    tertre(m, 0.55, 0.012, 16)
    for sx in (-1, 0, 1):
        for sz in (-1, 1):
            m.rondin((sx * x, 0, sz * z), (sx * x, h, sz * z), 0.03, 6, m.nuance(BOIS_SOMBRE))
    bardage(m, (x, -z), (-x, -z), 0.02, h, 0.08, teinte=(0.92, 0.88, 0.84))
    bardage(m, (-x, -z), (-x, z), 0.02, h, 0.08, teinte=(0.92, 0.88, 0.84))
    bardage(m, (x, z), (x, -z), 0.02, h * 0.45, 0.08, teinte=(0.92, 0.88, 0.84))
    for s in (-1, 1):
        poutre(m, (-x - 0.03, h - 0.015, s * z), (x + 0.03, h - 0.015, s * z), 0.045)
    toit_chaume(m, (0, h, 0), 2 * x, 2 * z, 0.30, pignon=None)
    meule(m, (-0.18, 0, -0.06), 0.17, 0.21)
    meule(m, (0.16, 0, -0.10), 0.15, 0.16)
    for p, r in (((0.28, 0.06, 0.18), 0.3), ((0.10, 0.06, 0.24), -0.2)):
        m.boite(p, (0.15, 0.11, 0.10), "foin", m.nuance((1.05, 1.0, 0.92)), rot=tourner("y", r), biseau=0.015)
    m.rondin((-0.30, 0.0, z + 0.08), (-0.22, 0.34, z + 0.0), 0.010, 5, BOIS)
    return m


def maison_pilotis():
    """Hutte de roseaux sur pilotis, avec son échelle."""
    m = Modele(206)
    y = 0.30
    for sx in (-1, 0, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.34, -0.35, sz * 0.26), (sx * 0.32, y, sz * 0.24), 0.027, 6, m.nuance(BOIS_SOMBRE))
    for s in (-1, 1):
        poutre(m, (-0.42, y - 0.03, s * 0.24), (0.42, y - 0.03, s * 0.24), 0.04)
        m.rondin((-0.33, -0.1, s * 0.25), (0.32, y - 0.05, s * 0.25), 0.014, 5, BOIS_SOMBRE)
    plancher(m, (0, y, 0), (0.88, 0.68), 8, 0.03, "z", BOIS_GRIS)
    x, z, h = 0.26, 0.19, y + 0.30
    for a, b, _ in rect(x, z):
        a, b = (a[0] - 0.04, a[1] - 0.05), (b[0] - 0.04, b[1] - 0.05)
        bardage(m, a, b, y, h, 0.055, 0.03, teinte=(0.84, 0.85, 0.84))
    m.ajouter(porte(0.13, 0.20, False, "bois"), (0.02, y + 0.01, z - 0.03))
    m.ajouter(fenetre(0.075, 0.08, True, False), (-0.17, y + 0.12, z - 0.03))
    toit_chaume(m, (-0.04, h, -0.05), 2 * x, 2 * z, 0.26, 0.07, 0.08, teinte=(0.86, 0.90, 0.84), pignon="planches")
    for x0 in (-0.40, 0.40):
        m.rondin((x0, y, 0.31), (x0, y + 0.16, 0.31), 0.013, 5, BOIS_SOMBRE)
    m.rondin((-0.42, y + 0.14, 0.31), (0.12, y + 0.14, 0.31), 0.011, 5, BOIS_SOMBRE)
    echelle(m, (0.27, -0.05, 0.47), (0.27, y + 0.03, 0.33), 0.14, 5)
    m.boite((0.36, y + 0.07, -0.02), (0.018, 0.018, 0.4), "rondin", BOIS, sens="z")
    for k in range(4):
        # Poissons qui sèchent.
        m.tube([(0.36, y + 0.06, -0.16 + k * 0.09), (0.36, y + 0.03, -0.16 + k * 0.09), (0.36, y - 0.02, -0.16 + k * 0.09)], [0.004, 0.016, 0.0], 4, "fer",
               (0.95, 1.05, 1.1), lisse=False, bouts=False)
    return m


# -- Moulin ---------------------------------------------------------------------------


def moulin():
    """Tour du moulin ; ses ailes tournent à part, en (0, 1.10, 0.40)."""
    m = Modele(211)
    tertre(m, 0.52, 0.015, 16)
    n = 8
    m.tube([(0, 0, 0), (0, 0.42, 0)], [0.40, 0.355], n, "moellon", (1.02, 1.0, 0.95), phase=np.pi / 8, lisse=False, bouts=False, tour=3)
    m.tube([(0, 0.41, 0), (0, 0.45, 0)], [0.40, 0.40], n, "rondin", BOIS_SOMBRE, phase=np.pi / 8, lisse=False, mat_bout="uni")
    m.tube([(0, 0.45, 0), (0, 1.06, 0)], [0.345, 0.255], n, "bardeau", (1.0, 0.95, 0.92), phase=np.pi / 8, lisse=False, bouts=False, tour=4)
    for k in range(n):
        a = np.pi / 8 + k * 2 * np.pi / n
        d = v3(np.cos(a), 0, np.sin(a))
        poutre(m, d * 0.35 + v3(0, 0.45, 0), d * 0.262 + v3(0, 1.06, 0), 0.035)
        e = v3(np.cos(a + np.pi / n), 0, np.sin(a + np.pi / n))
        moellons(m, tuple((d * 0.41)[[0, 2]]), tuple((v3(np.cos(a - 2 * np.pi / n), 0, np.sin(a - 2 * np.pi / n)) * 0.41)[[0, 2]]), 0.0, 0.09, 0.09,
                 (1, 0.97, 0.92), 0.15)
        if k % 2:
            m.boite(e * 0.302 + v3(0, 0.78, 0), (0.02, 0.09, 0.08), "uni", (1.15, 0.72, 0.28), rot=tourner("y", -(a + np.pi / n)), lueur=0.6)
    m.tube([(0, 1.05, 0), (0, 1.09, 0)], [0.30, 0.30], 10, "rondin", BOIS_SOMBRE, lisse=False, mat_bout="uni")
    toit(m, (0, 1.09, -0.01), 0.50, 0.44, 0.30, teinte=(1.0, 0.95, 0.92), axe="z", pignon="planches", debord=0.05)
    m.tube([(0, 1.16, 0.10), (0, 1.10, 0.40)], [0.035, 0.03], 7, "rondin", BOIS_SOMBRE)
    m.ajouter(porte(0.17, 0.25), (0, 0.0, 0.352))
    for s in (-1, 1):
        m.boite((s * 0.17, 0.05, 0.42), (0.10, 0.09, 0.07), "roc", m.nuance(PIERRE), biseau=0.02)
    sac(m, (0.27, 0, 0.40))
    sac(m, (0.35, 0, 0.34), 0.07)
    roue(m, (-0.36, 0.055, 0.36), 0.11, 0.05, (0.2, 1, 0.1), PIERRE_CLAIRE, 4)
    return m


def moulin_ailes():
    """Quatre ailes de lattes et de toile, axe z, centre à l'origine."""
    m = Modele(212)
    m.boite((0, 0, 0), (0.09, 0.09, 0.08), "rondin", BOIS_SOMBRE, sens="z", biseau=0.015, bouts="bout")
    for k in range(4):
        r = tourner("z", k * np.pi / 2)
        a = Modele(213 + k)
        a.rondin((0, 0, 0.02), (0, 0.66, 0.02), 0.018, 5, BOIS, r2=0.012)
        for y in np.linspace(0.16, 0.64, 6):
            a.rondin((-0.012, y, 0.025), (0.17, y, 0.012), 0.008, 4, BOIS)
        for x in (0.085, 0.165):
            a.rondin((x, 0.15, 0.018), (x, 0.65, 0.018), 0.008, 4, BOIS)

        def toile(u, v):
            return v3(0.012 + u * 0.15, 0.64 - v * 0.48, 0.034 - u * 0.012 + np.sin(u * np.pi) * np.sin(v * np.pi) * 0.012)
        etoffe(a, toile, 2, 4, m.nuance(CREME, 0.05))
        m.ajouter(a, (0, 0, 0), r)
    m.boule((0, 0, 0.05), 0.035, "fer", FER, 0)
    return m


# -- Champs et clôtures ---------------------------------------------------------------------


def _touffe_ble(m, p, h=0.24):
    p = np.array(p, float)
    for k in range(6):
        a = m.hasard(0, 6.28)
        d = v3(np.cos(a), 0, np.sin(a))
        pied = p + d * m.hasard(0, 0.045)
        haut = pied + v3(0, h * m.hasard(0.80, 1.10), 0) + d * m.hasard(0.0, 0.05)
        c = np.cross(d, v3(0, 1, 0)) * 0.012
        t = m.nuance((1.12, 1.0, 0.70), 0.12)
        for s in (1, -1):
            m.poly([pied - c, pied + c, haut + c * 0.6, haut - c * 0.6][::s], "foin", t, lueur=np.array([0, 0, -0.03, -0.03]))
        e = haut + d * 0.012 + v3(0, 0.055, 0)
        m.tube([haut - v3(0, 0.012, 0), (haut + e) / 2, e], [0.006, 0.022, 0.0], 4, "foin", np.array(t) * 1.1, bouts=False, lisse=False, lueur=-0.035)


def champ_ble():
    """Champ de blé mûr sur 2 x 2 cases, rangées d'ouest en est, et un épouvantail."""
    m = Modele(221)
    for k in range(6):
        z = -0.74 + k * 0.285
        m.tube([(-0.88, 0.0, z), (0.88, 0.0, z)], [0.10, 0.10], 6, "terre", m.nuance((0.92, 0.88, 0.84)), phase=0.0, lisse=False)
        if k == 5:
            continue
        for x in np.linspace(-0.84, 0.84, 21):
            if abs(x - 0.05) < 0.14 and k == 2:
                continue
            _touffe_ble(m, (x + m.hasard(-0.03, 0.03), 0.07, z + m.hasard(-0.03, 0.03)))
    epouvantail(m, v3(0.05, 0.05, -0.17))
    for x in (-0.55, 0.05, 0.6):
        m.tube([(x, 0.08, 0.70), (x, 0.15, 0.70), (x, 0.17, 0.70), (x, 0.29, 0.70)], [0.075, 0.045, 0.045, 0.095], 8, "foin", m.nuance((1.12, 1.02, 0.75)),
               lisse=False, mat_bout="foin")
    return m


def epouvantail(m, p):
    m.rondin(p, p + v3(0, 0.44, 0), 0.012, 5, BOIS)
    m.rondin(p + v3(-0.16, 0.31, 0), p + v3(0.16, 0.32, 0), 0.010, 5, BOIS)
    m.tube([p + v3(0, 0.17, 0), p + v3(0, 0.27, 0), p + v3(0, 0.36, 0)], [0.075, 0.06, 0.03], 6, "tissu", (0.55, 0.40, 0.28), lisse=False)
    for s in (-1, 1):
        m.tube([p + v3(s * 0.03, 0.325, 0), p + v3(s * 0.13, 0.31, 0)], [0.03, 0.028], 5, "tissu", (0.55, 0.40, 0.28), lisse=False)
        m.tube([p + v3(s * 0.13, 0.31, 0), p + v3(s * 0.18, 0.30, 0)], [0.014, 0.024], 5, "foin", (1.1, 1.0, 0.8), lisse=False)
    m.boule(p + v3(0, 0.42, 0), 0.045, "tissu", (1.05, 0.90, 0.62), 1, 0.05, lisse=False)
    m.tube([p + v3(0, 0.445, 0), p + v3(0, 0.455, 0), p + v3(0, 0.50, 0)], [0.085, 0.045, 0.02], 7, "foin", (0.9, 0.8, 0.62), lisse=False)


def champ_choux():
    """Potager : rangs de choux, de citrouilles et de jeunes pousses (2 x 2 cases)."""
    m = Modele(222)
    for k in range(5):
        z = -0.70 + k * 0.35
        m.tube([(-0.86, 0.0, z), (0.86, 0.0, z)], [0.13, 0.13], 6, "terre", m.nuance((0.85, 0.80, 0.76)), phase=0.0, lisse=False)
        for x in np.linspace(-0.76, 0.76, 8):
            p = v3(x + m.hasard(-0.02, 0.02), 0.11, z + m.hasard(-0.02, 0.02))
            if k % 3 == 1:
                if m.hasard() < 0.6:
                    m.boule(p + v3(0, 0.03, 0), m.hasard(0.05, 0.07), "uni", m.nuance((1.12, 0.56, 0.16), 0.08), 1, 0.04, lisse=False, ecrase=(1, 0.78, 1))
                    m.rondin(p + v3(0, 0.075, 0), p + v3(0.01, 0.11, 0), 0.008, 4, (0.5, 0.65, 0.3), mat="uni")
                for _ in range(2):
                    a = m.hasard(0, 6.28)
                    m.boule(p + v3(np.cos(a) * 0.07, 0.01, np.sin(a) * 0.07), 0.035, "feuillage", (0.9, 1.05, 0.7), 0, 0.2, lisse=False, ecrase=(1, 0.5, 1))
            else:
                t = (0.85, 1.25, 0.72) if k % 3 == 0 else (1.05, 0.78, 1.0)
                for j in range(5):
                    a = j * 2 * np.pi / 5 + m.hasard(0, 0.5)
                    d = v3(np.cos(a), 0, np.sin(a))
                    c = np.cross(d, v3(0, 1, 0)) * 0.035
                    q = [p + d * 0.01, p + d * 0.05 + c + v3(0, 0.03, 0), p + d * 0.085 + v3(0, 0.055, 0), p + d * 0.05 - c + v3(0, 0.03, 0)]
                    m.poly(q, "feuillage", m.nuance(t, 0.1))
                    m.poly(q[::-1], "feuillage", np.array(t) * 0.8)
                m.boule(p + v3(0, 0.035, 0), 0.042, "feuillage", m.nuance(np.array(t) * 1.15, 0.08), 1, 0.08, lisse=False)
    return m


def cloture(seed=231, lon=1.0):
    """Clôture de branches tressées, longue d'une case."""
    m = Modele(seed)
    n = 6
    xs = np.linspace(-lon / 2 + 0.03, lon / 2 - 0.03, n)
    for x in xs:
        m.rondin((x, 0, 0), (x + m.hasard(-0.01, 0.01), m.hasard(0.21, 0.25), 0), 0.014, 5, m.nuance(BOIS, 0.12), pointe=0.03)
    for k in range(5):
        y = 0.045 + k * 0.034
        pts = [v3(-lon / 2, y, 0)] + [v3(x, y + m.hasard(-0.004, 0.004), 0.016 * (1 if (i + k) % 2 else -1)) for i, x in enumerate(xs)] + [v3(lon / 2, y, 0)]
        m.tube(pts, [0.011] * len(pts), 4, "rondin", m.nuance((0.86, 0.80, 0.74), 0.16))
    return m


def barriere():
    """Barrière de ferme en bois croisé."""
    m = Modele(232)
    for x in (-0.48, 0.0, 0.48):
        m.rondin((x, 0, 0), (x, 0.24, 0), 0.022, 6, m.nuance(BOIS_SOMBRE), pointe=0.03)
    for y in (0.09, 0.18):
        m.rondin((-0.52, y, 0.02), (0.52, y + m.hasard(-0.01, 0.01), 0.02), 0.014, 5, m.nuance(BOIS))
    for s in (-1, 1):
        m.rondin((s * 0.46, 0.05, 0.028), (s * 0.03, 0.20, 0.028), 0.012, 5, m.nuance(BOIS))
    return m


# -- Objets ------------------------------------------------------------------------------------


def charrette():
    m = Modele(241)
    y = 0.15
    plancher(m, (0, y, 0), (0.44, 0.26), 5, 0.025)
    for s in (-1, 1):
        for x in (-0.20, -0.07, 0.07, 0.20):
            m.rondin((x, y, s * 0.13), (x * 1.05, y + 0.12, s * 0.155), 0.010, 5, BOIS_SOMBRE)
        for yy in (0.045, 0.10):
            m.rondin((-0.23, y + yy, s * 0.142), (0.23, y + yy, s * 0.142), 0.011, 5, BOIS)
        roue(m, (-0.03, 0.115, s * 0.175), 0.115, 0.03, (0, 0, 1))
        m.rondin((0.20, y - 0.01, s * 0.09), (0.52, 0.035, s * 0.07), 0.013, 5, BOIS)
    m.rondin((-0.03, 0.115, -0.19), (-0.03, 0.115, 0.19), 0.014, 6, BOIS_SOMBRE)
    for x, z, t in ((-0.12, -0.03, 0.12), (0.06, 0.03, 0.13), (-0.02, 0.05, 0.10)):
        meule(m, (x, y + 0.01, z), t, t * 0.95)
    return m


def etal(seed, teintes, marchandise):
    """Étal de marché sous un auvent rayé."""
    m = Modele(seed)
    for x in (-0.24, 0.24):
        for z, h in ((-0.15, 0.50), (0.17, 0.42)):
            m.rondin((x, 0, z), (x, h, z), 0.014, 5, BOIS_SOMBRE)
    m.boite((0, 0.17, 0.05), (0.50, 0.025, 0.24), "planches", BOIS, sens="x")
    m.boite((0, 0.09, 0.15), (0.46, 0.15, 0.02), "planches", (0.86, 0.8, 0.76), sens="y")
    n = 6
    for k in range(n):
        x0, x1 = -0.28 + k * 0.56 / n, -0.28 + (k + 1) * 0.56 / n

        def pan(u, v, x0=x0, x1=x1):
            return v3(x0 + (x1 - x0) * u, 0.51 - v * 0.11 - 0.025 * np.sin(v * np.pi), -0.18 + v * 0.42)
        etoffe(m, pan, 1, 4, teintes[k % 2])
        for s in (1, -1):
            m.poly([v3(x0, 0.40, 0.24), v3((x0 + x1) / 2, 0.355, 0.245), v3(x1, 0.40, 0.24)][::s], "tissu", teintes[k % 2], lueur=np.array([0, -0.02, 0]))
    for i in range(7):
        for j in range(2):
            p = v3(-0.20 + i * 0.066, 0.20, 0.0 + j * 0.09)
            if marchandise == "fruits":
                c = [(1.0, 0.25, 0.18), (1.1, 0.75, 0.2), (0.55, 0.85, 0.3)][(i // 3) % 3]
                m.boule(p, 0.030, "uni", m.nuance(c, 0.08), 0)
            elif i % 2 == 0:
                c = [ROUGE, BLEU, CREME, OR][(i // 2 + j) % 4]
                m.boite(p + v3(0, 0.005, 0), (0.10, 0.045, 0.075), "tissu", m.nuance(c), rot=tourner("y", m.hasard(-0.2, 0.2)), biseau=0.012)
    caisse(m, (0.33, 0, 0.18), 0.11, 0.09, 0.3)
    sac(m, (-0.34, 0, 0.14))
    return m


def etal_fruits():
    return etal(242, (ROUGE, CREME), "fruits")


def etal_etoffes():
    return etal(243, (BLEU, CREME), "etoffes")


def tas_bois():
    m = Modele(244)
    for j, n in enumerate((5, 4, 3)):
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.092
            e = m.hasard(-0.02, 0.02)
            m.rondin((x, 0.045 + j * 0.08, -0.22 + e), (x, 0.045 + j * 0.08, 0.22 + e), 0.045, 7, m.nuance((0.92, 0.88, 0.85), 0.12))
    for s in (-1, 1):
        for z in (-0.14, 0.14):
            m.rondin((s * 0.255, 0, z), (s * 0.255, 0.22, z), 0.014, 5, BOIS_SOMBRE, pointe=0.03)
    return m


def tonneaux():
    m = Modele(245)
    tonneau(m, (-0.10, 0, 0.0), 0.075, 0.17)
    tonneau(m, (0.07, 0, -0.04), 0.075, 0.17)
    tonneau(m, (0.03, 0, 0.13), 0.065, 0.15, couche=True)
    return m


def caisses():
    m = Modele(246)
    caisse(m, (-0.09, 0, 0), 0.17, 0.14, 0.1)
    caisse(m, (0.10, 0, 0.03), 0.15, 0.12, -0.3)
    caisse(m, (-0.05, 0.14, 0.0), 0.13, 0.11, 0.5)
    sac(m, (0.05, 0, 0.17))
    return m


def meules():
    m = Modele(247)
    meule(m, (0, 0, 0), 0.24, 0.34)
    m.rondin((0, 0.2, 0), (0, 0.50, 0), 0.012, 5, BOIS)
    meule(m, (0.32, 0, 0.12), 0.13, 0.15)
    return m


def feu_de_camp():
    """Cercle de pierres et bûches ; les flammes sont ajoutées par le jeu."""
    m = Modele(248)
    m.tube([(0, 0, 0), (0, 0.008, 0)], [0.15, 0.14], 10, "cendre", (0.7, 0.66, 0.66), lisse=False, mat_bout="cendre")
    for k in range(9):
        a = k * 2 * np.pi / 9
        m.boite((np.cos(a) * 0.165, 0.028, np.sin(a) * 0.165), (0.075, 0.065, 0.085), "roc", m.nuance(PIERRE, 0.12), rot=tourner("y", -a), biseau=0.018, jeu=0.006)
    for k in range(5):
        a = k * 2 * np.pi / 5 + 0.3
        m.rondin((np.cos(a) * 0.125, 0.02, np.sin(a) * 0.125), (np.cos(a + 2.7) * 0.03, 0.10, np.sin(a + 2.7) * 0.03), 0.02, 5, m.nuance((0.55, 0.5, 0.48), 0.12))
    return m


def flammes():
    """Flammes du feu de camp, à poser au-dessus des bûches."""
    m = Modele(261)
    flamme(m, (0, 0.03, 0), 0.24, n=6)
    for k in range(5):
        a = k * 2 * np.pi / 5
        m.boule((np.cos(a) * 0.05, 0.035, np.sin(a) * 0.05), 0.022, "uni", (1.2, 0.34, 0.08), 0, 0.2, lueur=1.4)
    return m


def banc():
    """Rondin couché pour s'asseoir près du feu."""
    m = Modele(249)
    m.rondin((-0.20, 0.055, 0), (0.20, 0.055, 0), 0.055, 7, (0.86, 0.82, 0.80))
    for s in (-1, 1):
        m.boite((s * 0.12, 0.015, 0.0), (0.05, 0.04, 0.13), "roc", m.nuance(PIERRE), biseau=0.012)
    return m


def cible():
    m = Modele(250)
    for s in (-1, 1):
        m.rondin((s * 0.13, 0, 0.05), (s * 0.02, 0.46, -0.02), 0.014, 5, BOIS)
    m.rondin((0, 0, -0.18), (0, 0.44, -0.03), 0.014, 5, BOIS)
    r = tourner("x", -0.18)
    c = v3(0, 0.27, 0.035)
    m.tube([c + r @ v3(0, 0, -0.035), c + r @ v3(0, 0, 0.02)], [0.155, 0.155], 12, "foin", (1.05, 1.0, 0.9), phase=0, mat_bout="foin")
    for k, (rr, t) in enumerate(((0.145, CREME), (0.105, ROUGE), (0.065, CREME), (0.030, OR))):
        a = np.arange(12) * 2 * np.pi / 12
        m.poly([c + r @ v3(np.cos(t2) * rr, np.sin(t2) * rr, 0.022 + 0.002 * k) for t2 in a], "tissu", t)
    for x, y in ((0.03, 0.02), (-0.06, -0.05)):
        p = c + r @ v3(x, y, 0.02)
        m.rondin(p, p + v3(0.02, 0.03, 0.14), 0.005, 4, BOIS)
        m.boite(p + v3(0.02, 0.03, 0.13), (0.024, 0.024, 0.03), "tissu", CREME)
    return m


def tour_guet():
    """Tour de guet couverte, sur une case."""
    m = Modele(251)
    y = 0.72
    tertre(m, 0.40, 0.015, 14)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite((sx * 0.30, 0.03, sz * 0.30), (0.13, 0.08, 0.13), "roc", m.nuance((1.05, 1.0, 0.94), 0.1), biseau=0.02, jeu=0.008)
            m.rondin((sx * 0.30, 0.05, sz * 0.30), (sx * 0.24, y + 0.42, sz * 0.24), 0.034, 6, m.nuance(BOIS))
    for a, b, ang in rect(0.285, 0.285):
        a3, b3 = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
        m.rondin(a3 + v3(0, 0.14, 0), b3 * 0.9 + v3(0, y - 0.08, 0), 0.017, 5, m.nuance(BOIS_SOMBRE))
        m.rondin(b3 + v3(0, 0.14, 0), a3 * 0.9 + v3(0, y - 0.08, 0), 0.017, 5, m.nuance(BOIS_SOMBRE))
        poutre(m, a3 * 1.15 + v3(0, y - 0.04, 0), b3 * 1.15 + v3(0, y - 0.04, 0), 0.042)
    plancher(m, (0, y, 0), (0.72, 0.72), 8)
    for a, b, ang in rect(0.33, 0.33):
        palissade(m, a, b, 0.14, 0.032, y=y, pointe=0.05, traverse=0.45)
    toit_croupe(m, (0, y + 0.42, 0), 0.56, 0.56, 0.26, 0.0, debord=0.06)
    echelle(m, (0.0, 0.0, 0.50), (0.0, y + 0.05, 0.35), 0.15, 9)
    drapeau(m, (0, y + 0.66, 0), 0.34, 0.22, 0.13)
    return m


# -- Eau -------------------------------------------------------------------------------------------


def ponton():
    """Ponton de planches sur pieux, long de 1,1 m vers +x."""
    m = Modele(261)
    n = 11
    for k in range(n):
        m.boite((0.05 + k * 0.10, 0.02 + m.hasard(-0.004, 0.004), 0), (0.092, 0.026, 0.34 + m.hasard(-0.03, 0.03)), "planches", m.nuance(BOIS_GRIS, 0.13), sens="z",
                bouts="bout")
    for s in (-1, 1):
        m.rondin((0.0, -0.01, s * 0.12), (1.08, -0.01, s * 0.12), 0.018, 5, BOIS_SOMBRE)
        for x in (0.12, 0.60, 1.04):
            m.rondin((x, -0.40, s * 0.17), (x, 0.12, s * 0.17), 0.024, 6, m.nuance(BOIS_SOMBRE), pointe=0.02)
    corde(m, (1.04, 0.09, 0.17), (1.04, 0.09, -0.17), 0.006, 0.03)
    return m


def _coque(m, lon, larg, h, teinte=BOIS):
    """Coque à clins, proue vers +x, ligne de flottaison à y = 0."""
    n = 9
    t = np.linspace(-1, 1, n)
    def section(x):
        l = larg / 2 * (1 - abs(x) ** 2.6 * (0.98 if x > 0 else 0.62))
        releve = h * (1 + 0.45 * abs(x) ** 2.5)
        return [v3(x * lon / 2, -0.05 + 0.05 * abs(x) ** 3, 0), v3(x * lon / 2 * 0.99, -0.02 + 0.04 * abs(x) ** 3, l * 0.55),
                v3(x * lon / 2, releve * 0.5, l * 0.9), v3(x * lon / 2 * 1.02, releve, l)]
    s = [section(x) for x in t]
    for i in range(n - 1):
        for k in range(3):
            tt = m.nuance(np.array(teinte) * (0.85 + 0.12 * k), 0.06)
            for sz in (1, -1):
                f = v3(1, 1, sz)
                q = [s[i][k] * f, s[i + 1][k] * f, s[i + 1][k + 1] * f, s[i][k + 1] * f]
                m.poly(q[::sz], "planches", tt, v=v3(1, 0, 0))
                q2 = [p * v3(0.97, 1, 0.90) + v3(0, 0.012, 0) for p in q]
                m.poly(q2[::-sz], "planches", np.array(tt) * 0.75, v=v3(1, 0, 0))
        for sz in (1, -1):
            f = v3(1, 1, sz)
            m.rondin(s[i][3] * f, s[i + 1][3] * f, 0.014, 5, BOIS_SOMBRE)
    m.rondin((lon / 2 * 0.98, -0.02, 0), (lon / 2 * 1.10, h * 1.75, 0), 0.018, 5, BOIS_SOMBRE)


def barque():
    m = Modele(262)
    _coque(m, 0.78, 0.32, 0.11)
    for x in (-0.18, 0.04):
        m.boite((x, 0.075, 0), (0.07, 0.018, 0.27), "planches", BOIS, sens="z")
    for s in (-1, 1):
        m.rondin((-0.10, 0.10, s * 0.10), (0.24, 0.115, s * 0.13), 0.009, 5, BOIS)
        m.boite((0.29, 0.115, s * 0.135), (0.12, 0.012, 0.045), "planches", BOIS, rot=tourner("y", -s * 0.09), sens="x")
    corde(m, (0.33, 0.10, 0), (0.22, 0.06, 0.02), 0.007)
    return m


def voilier():
    """Barque de pêche à voile carrée."""
    m = Modele(263)
    _coque(m, 1.05, 0.40, 0.15)
    for x in (-0.28, 0.24):
        m.boite((x, 0.10, 0), (0.07, 0.018, 0.33), "planches", BOIS, sens="z")
    m.rondin((0.0, 0.0, 0), (0.0, 0.92, 0), 0.018, 6, BOIS, r2=0.013)
    m.rondin((0.02, 0.80, -0.30), (0.02, 0.80, 0.30), 0.012, 5, BOIS_SOMBRE)

    def voile(u, v):
        return v3(0.03 + np.sin(v * np.pi) * 0.10 + 0.02, 0.79 - v * 0.50, (0.5 - u) * (0.56 + 0.05 * v))
    etoffe(m, voile, 6, 5, CREME, souple=lambda u, v: 0.02 * np.sin(v * np.pi))
    for k in (1, 4):
        def bande(u, v, k=k):
            p = voile((k + u) / 6, v)
            return p + v3(0.005, 0, 0)
        etoffe(m, bande, 1, 5, ROUGE, souple=lambda u, v: 0.02 * np.sin(v * np.pi))
    for s in (-1, 1):
        corde(m, (0.0, 0.88, 0), (-0.42, 0.17, s * 0.10), 0.004)
        corde(m, (0.045, 0.29, s * 0.29), (-0.10, 0.14, s * 0.18), 0.004)
    drapeau(m, (0, 0.90, 0), 0.10, 0.16, 0.07, ROUGE, 0.006)
    tonneau(m, (-0.14, 0.02, 0.04), 0.045, 0.11)
    for k in range(3):
        m.boite((0.36, 0.05 + k * 0.02, 0), (0.12, 0.018, 0.12), "tissu", m.nuance((0.86, 0.74, 0.54)), rot=tourner("y", k * 0.5))
    return m


def passerelle():
    """Passerelle de planches sur pieux, longue de 1,2 m vers +x."""
    m = Modele(264)
    for k in range(12):
        m.boite((0.05 + k * 0.10, m.hasard(-0.006, 0.006), m.hasard(-0.01, 0.01)), (0.09, 0.024, 0.26), "planches", m.nuance(BOIS_GRIS, 0.14), sens="z", bouts="bout")
    for s in (-1, 1):
        pts = [v3(x, 0.17 + m.hasard(-0.01, 0.01), s * 0.135) for x in (0.05, 0.42, 0.80, 1.15)]
        for p in pts:
            m.rondin(p * v3(1, 0, 1) - v3(0, 0.40, 0), p, 0.016, 5, m.nuance(BOIS_SOMBRE))
        for a, b in zip(pts[:-1], pts[1:]):
            corde(m, a - v3(0, 0.02, 0), b - v3(0, 0.02, 0), 0.007, 0.03)
    return m


# -- Bêtes -------------------------------------------------------------------------------------------


def mouton(m, p, rot=0.0, taille=1.0, broute=False):
    a = Modele(int(m.r.integers(1 << 30)))
    laine = a.nuance((1.10, 1.06, 0.98), 0.05)
    a.boule((0, 0.135, 0), 0.085, "tissu", laine, 1, 0.09, lisse=False, ecrase=(0.80, 0.78, 1.18))
    for sx in (-1, 1):
        for z in (-0.06, 0.055):
            a.rondin((sx * 0.032, 0.0, z), (sx * 0.035, 0.09, z), 0.012, 5, (0.30, 0.27, 0.26), mat="uni")
    t = v3(0, 0.075 if broute else 0.185, 0.125)
    a.tube([v3(0, 0.15, 0.075), t], [0.038, 0.03], 6, "tissu", laine, lisse=False)
    a.boule(t + v3(0, -0.005, 0.02), 0.036, "uni", (0.30, 0.27, 0.26), 1, 0.0, lisse=False, ecrase=(0.8, 0.9, 1.25))
    for s in (-1, 1):
        a.boite(t + v3(s * 0.036, 0.012, 0.0), (0.032, 0.010, 0.02), "uni", (0.36, 0.32, 0.30), rot=tourner("z", -s * 0.35))
    m.ajouter(a, p, tourner("y", rot), taille)


def moutons():
    """Petit troupeau qui broute."""
    m = Modele(271)
    for x, z, r, b in ((-0.22, 0.05, 0.6, True), (0.14, -0.10, -1.3, False), (0.06, 0.20, 2.4, True)):
        mouton(m, (x, 0, z), r, m.hasard(0.9, 1.05), b)
    return m


MODELES = {f.__name__: f for f in (chaumiere, cabane, maison_haute, longere, grange, maison_pilotis, moulin, moulin_ailes, champ_ble, champ_choux,
                                   cloture, barriere, charrette, etal_fruits, etal_etoffes, tas_bois, tonneaux, caisses, meules, feu_de_camp, flammes,
                                   banc, cible, tour_guet, ponton, barque, voilier, passerelle, moutons)}

if __name__ == "__main__":
    fabriquer(MODELES, "decor", ("moulin_ailes", "flammes", "ponton", "barque", "voilier", "passerelle"))
