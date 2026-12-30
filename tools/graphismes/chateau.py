"""Le château à défendre et les grands bâtiments de pierre (assets/models/decor/*.glb).

Lancement : python tools/graphismes/chateau.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from batir import (ARDOISE, BOIS, BOIS_SOMBRE, CREME, FER, FER_NOIR, MAGIE, OR, PIERRE, PIERRE_CLAIRE, archere,  # noqa: E402
                   banniere, bardage, brasero, caisse, chainage, creneaux, drapeau, etoffe, fenetre, flamme, meule, moellons, pan,
                   plancher, porte, poutre, rang, sac, tertre, toit, toit_chaume, toit_croupe, tonneau, torche, tour_carree)
from forge import Modele, fabriquer, tourner, v3  # noqa: E402
from tours import pierre_levee  # noqa: E402

COTES = ((0.0, "z+"), (np.pi / 2, "x+"), (np.pi, "z-"), (-np.pi / 2, "x-"))


def tour_creneaux(m, x, z, cote, y1, n=3, debord=0.03, fanion=None):
    """Tour carrée couronnée de créneaux."""
    tour_carree(m, (x, z), cote, 0.0, y1 - 0.06)
    m.boite((x, y1 - 0.03, z), (cote + debord * 2, 0.06, cote + debord * 2), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.boite((x, y1 + 0.001, z), (cote + debord, 0.01, cote + debord), "dalle", PIERRE, faces="e")
    r = cote / 2 + debord - 0.035
    for (ax, az), (bx, bz) in (((-r, r), (r, r)), ((r, r), (r, -r)), ((r, -r), (-r, -r)), ((-r, -r), (-r, r))):
        creneaux(m, (x + ax, z + az), (x + bx, z + bz), y1, n, 0.085, 0.10, 0.07, 0.045)
    if fanion:
        drapeau(m, (x, y1, z), fanion, 0.28, 0.16)


def tour_toit(m, x, z, cote, y1, h, debord=0.06):
    """Tour carrée à étage de bois et toit pointu."""
    tour_carree(m, (x, z), cote, 0.0, y1 - 0.20)
    c = cote / 2 + 0.035
    for sx in (-1, 1):
        for sz in (-1, 1):
            poutre(m, (x + sx * cote / 2, y1 - 0.34, z + sz * cote / 2), (x + sx * c, y1 - 0.18, z + sz * c), 0.03)
    for (ax, az), (bx, bz) in (((-c, c), (c, c)), ((c, c), (c, -c)), ((c, -c), (-c, -c)), ((-c, -c), (-c, c))):
        bardage(m, (x + ax, z + az), (x + bx, z + bz), y1 - 0.20, y1 - 0.03, 0.07, teinte=(0.92, 0.9, 0.88))
        poutre(m, (x + ax * 1.04, y1 - 0.19, z + az * 1.04), (x + bx * 1.04, y1 - 0.19, z + bz * 1.04), 0.03)
    for a, _ in COTES:
        r = tourner("y", a)
        m.boite(v3(x, y1 - 0.09, z) + r @ v3(0, 0, c + 0.006), (0.10, 0.075, 0.03), "uni", (0.12, 0.11, 0.12), rot=r)
    toit_croupe(m, (x, y1, z), c * 2, c * 2, h, 0.0, teinte=ARDOISE, debord=debord, epi=True)


def chateau():
    """Château fort sur 2 x 2 cases, porte vers -x."""
    m = Modele(101)
    tertre(m, 1.20, 0.02, 20, jeu=0.02)
    h, ep, hm = 0.80, 0.15, 0.60
    m.boite((0, 0.012, 0), (1.5, 0.03, 1.5), "dalle", (0.95, 0.93, 0.9), faces="e")
    # Courtines : sud, nord, est ; la porte occupe l'ouest.
    for a, lon in ((0.0, 1.3), (np.pi, 1.3), (np.pi / 2, 1.3)):
        r = tourner("y", a)
        m.boite(r @ v3(0, hm / 2, h), (lon, hm, ep), "pierre", PIERRE, rot=r, dec=(0, 0))
        m.boite(r @ v3(0, hm + 0.004, h), (lon, 0.012, ep + 0.02), "dalle", PIERRE, rot=r)
        p, q = r @ v3(-lon / 2, 0, h + ep / 2), r @ v3(lon / 2, 0, h + ep / 2)
        moellons(m, (p[0], p[2]), (q[0], q[2]), 0.0, 0.085, 0.09, (1.0, 0.97, 0.92), 0.14)
        p, q = r @ v3(-0.52, 0, h + 0.045), r @ v3(0.52, 0, h + 0.045)
        creneaux(m, (p[0], p[2]), (q[0], q[2]), hm, 6, 0.095, 0.105, 0.065, 0.045)
        # Chemin de ronde en bois, côté cour.
        c = r @ v3(0, hm - 0.07, h - 0.13)
        plancher(m, tuple(c), (lon, 0.13) if a in (0.0, np.pi) else (0.13, lon), 2, 0.025, "x" if a in (0.0, np.pi) else "z")
        for x in (-0.3, 0.3):
            archere(m, r @ v3(x, 0.34, h + ep / 2), a, 0.13)
        banniere(m, r @ v3(0.0, hm - 0.05, h + ep / 2 + 0.012), 0.18, 0.36, r @ v3(0, 0, 1))
        torche(m, r @ v3(0.15, 0.25, h + ep / 2), r @ v3(0, 0, 1))
    # Mur de la porte.
    for s in (-1, 1):
        m.boite((-h, hm / 2, s * 0.47), (ep, hm, 0.34), "pierre", PIERRE, dec=(0, 0))
        creneaux(m, (-h - 0.045, s * 0.44), (-h - 0.045, s * 0.52), hm, 1, 0.09, 0.105, 0.065, 0.045, coin=False)
    # Tours d'angle, de tailles différentes.
    tour_creneaux(m, -h, h, 0.42, 0.90, 3, fanion=0.52)
    tour_creneaux(m, -h, -h, 0.42, 0.98, 3)
    tour_toit(m, h, h, 0.42, 1.06, 0.46)
    tour_toit(m, h, -h, 0.42, 1.22, 0.52)
    for x, z in ((-h, h), (-h, -h), (h, h), (h, -h)):
        for a, _ in COTES:
            r = tourner("y", a)
            n = r @ v3(0, 0, 1)
            if n[0] * x + n[2] * z > 0:
                archere(m, v3(x, 0.55, z) + n * 0.211, a, 0.14)
                d = r @ v3(1, 0, 0) * 0.23
                moellons(m, (x + n[0] * 0.21 - d[0], z + n[2] * 0.21 - d[2]), (x + n[0] * 0.21 + d[0], z + n[2] * 0.21 + d[2]), 0.0, 0.10, 0.09,
                         (1.0, 0.97, 0.92), 0.13)
    # Châtelet : deux tourelles, herse et bannières.
    for s in (-1, 1):
        tour_creneaux(m, -h - 0.06, s * 0.265, 0.24, 0.84, 2, 0.02)
        banniere(m, (-h - 0.195, 0.72, s * 0.265), 0.15, 0.32, (-1, 0, 0))
        torche(m, (-h - 0.18, 0.24, s * 0.265), (-1, 0, 0))
    r = tourner("y", -np.pi / 2)
    m.boite((-h - 0.02, 0.60, 0), (0.17, 0.24, 0.30), "pierre", PIERRE, dec=(0, 0))
    creneaux(m, (-h - 0.075, -0.09), (-h - 0.075, 0.09), 0.72, 2, 0.075, 0.09, 0.06, 0.04)
    for k in range(5):
        a = np.pi * (k + 0.5) / 5
        m.boite((-h - 0.10, 0.36 + np.sin(a) * 0.125, np.cos(a) * 0.145), (0.05, 0.095, 0.05), "pierre", m.nuance(PIERRE_CLAIRE),
                rot=tourner("x", np.pi / 2 - a), biseau=0.008)
    m.boite((-h + 0.02, 0.24, 0), (0.04, 0.48, 0.29), "uni", (0.10, 0.09, 0.10))
    for z in np.linspace(-0.11, 0.11, 5):
        m.rondin((-h - 0.07, 0.47, z), (-h - 0.07, 0.13, z), 0.013, 4, BOIS_SOMBRE, pointe=0.035)
    for y in (0.22, 0.31, 0.40):
        m.boite((-h - 0.07, y, 0), (0.02, 0.022, 0.27), "rondin", BOIS_SOMBRE, sens="z")
    # Pont-levis abaissé et ses chaînes.
    plancher(m, (-h - 0.28, 0.022, 0), (0.26, 0.30), 6, 0.03, "x", teinte=(0.9, 0.86, 0.82))
    for s in (-1, 1):
        m.rondin((-h - 0.12, 0.42, s * 0.135), (-h - 0.38, 0.05, s * 0.135), 0.007, 4, FER_NOIR, mat="fer")
    # Donjon.
    kx, c, y1 = 0.14, 0.84, 1.36
    tour_carree(m, (kx, 0), c, 0.0, y1)
    m.boite((kx, 0.78, 0), (c + 0.05, 0.045, c + 0.05), "pierre", PIERRE_CLAIRE, biseau=0.012)
    for a, _ in COTES:
        r = tourner("y", a)
        o = v3(kx, 0, 0)
        for x in (-0.2, 0.2):
            m.ajouter(fenetre(0.095, 0.16, True, False, True), o + r @ v3(x, 0.93, c / 2 + 0.004), r)
        for x in np.linspace(-0.36, 0.36, 5):
            poutre(m, o + r @ v3(x, y1 - 0.16, c / 2), o + r @ v3(x, y1 + 0.0, c / 2 + 0.09), 0.036)
    k = c / 2 + 0.09
    m.boite((kx, y1 + 0.012, 0), (2 * k + 0.05, 0.05, 2 * k + 0.05), "rondin", BOIS_SOMBRE, sens="x")
    y2 = y1 + 0.27
    for (ax, az), (bx, bz) in (((-k, k), (k, k)), ((k, k), (k, -k)), ((k, -k), (-k, -k)), ((-k, -k), (-k, k))):
        bardage(m, (kx + ax, az), (kx + bx, bz), y1 + 0.03, y2 - 0.04, 0.08, teinte=(0.95, 0.93, 0.90))
        poutre(m, (kx + ax * 1.02, y2 - 0.09, az * 1.02), (kx + bx * 1.02, y2 - 0.09, bz * 1.02), 0.04)
    for a, _ in COTES:
        r = tourner("y", a)
        for x in (-0.27, 0.27):
            m.boite(v3(kx, y1 + 0.15, 0) + r @ v3(x, 0, k + 0.008), (0.11, 0.095, 0.03), "uni", (0.12, 0.11, 0.12), rot=r)
        banniere(m, v3(kx, y2 - 0.05, 0) + r @ v3(0, 0, k + 0.03), 0.22, 0.46, r @ v3(0, 0, 1))
    toit_croupe(m, (kx, y2, 0), 2 * k, 2 * k, 0.62, 0.26, teinte=ARDOISE, debord=0.09)
    # Lucarnes.
    for s in (-1, 1):
        d = Modele(7)
        d.boite((0, 0.07, -0.06), (0.17, 0.15, 0.20), "planches", (0.92, 0.9, 0.88), sens="y")
        d.ajouter(fenetre(0.08, 0.085, True, False), (0, 0.02, 0.042))
        toit(d, (0, 0.145, -0.08), 0.22, 0.17, 0.10, teinte=ARDOISE, axe="z", debord=0.03, ep=0.025, rangs=False)
        m.ajouter(d, (kx, y2 + 0.14, s * 0.36), tourner("y", 0 if s > 0 else np.pi))
    # Tourelle d'escalier coiffée d'un cône.
    tx, tz = kx - 0.42, -0.42
    m.tube([(tx, 0, tz), (tx, 1.92, tz)], [0.155, 0.15], 8, "pierre", PIERRE, lisse=False, bouts=False, tour=1)
    for y in (0.80, 1.40, 1.86):
        m.tube([(tx, y, tz), (tx, y + 0.04, tz)], [0.172, 0.172], 8, "pierre", PIERRE_CLAIRE, lisse=False, mat_bout="uni")
    for a in (0.0, -np.pi / 2):
        archere(m, v3(tx, 1.62, tz) + tourner("y", a) @ v3(0, 0, 0.146), a, 0.13)
    m.cone((tx, 1.90, tz), 0.46, 0.215, 8, "bardeau", ARDOISE)
    m.rondin((tx, 2.34, tz), (tx, 2.44, tz), 0.01, 4, FER, mat="fer")
    m.boule((tx, 2.41, tz), 0.024, "fer", OR, 1)
    drapeau(m, (kx, y2 + 0.60, 0), 0.62, 0.36, 0.20)
    # Vie dans la cour.
    toit_chaume(m, (0.30, 0.26, 0.615), 0.44, 0.22, 0.13, 0.05, 0.03, pignon=None)
    for x in (0.10, 0.50):
        m.rondin((x, 0, 0.53), (x, 0.27, 0.53), 0.016, 5, BOIS_SOMBRE)
    meule(m, (0.38, 0.02, 0.61), 0.08, 0.10)
    for p in ((-0.50, 0.02, 0.50), (-0.40, 0.02, 0.56), (-0.52, 0.02, 0.38)):
        tonneau(m, p, 0.045, 0.11)
    caisse(m, (-0.50, 0.02, -0.52), 0.12, 0.10, 0.2)
    caisse(m, (-0.37, 0.02, -0.57), 0.11, 0.09, 0.7)
    sac(m, (-0.60, 0.02, -0.38))
    brasero(m, (-0.58, 0.02, 0.20), 0.15, 0.05)
    return m


# -- Édifices religieux et funéraires -------------------------------------------------


def _croix(m, p, h=0.16, mat="fer", teinte=OR, ep=0.02):
    p = np.array(p, float)
    m.boite(p + v3(0, h / 2, 0), (ep, h, ep), mat, teinte)
    m.boite(p + v3(0, h * 0.68, 0), (h * 0.56, ep, ep), mat, teinte)


def abbaye():
    """Chapelle à clocher sur 2 x 2 cases (origine au centre)."""
    m = Modele(111)
    x0, z0, lon, larg, h = 0.16, -0.36, 1.12, 0.62, 0.46
    for s in (-1, 1):
        moellons(m, (x0 - lon / 2, z0 + s * larg / 2 + s * 0.01), (x0 + lon / 2, z0 + s * larg / 2 + s * 0.01), 0.0, 0.07, 0.09, (1, 0.97, 0.92))
    tour_carree(m, (x0, z0), lon, 0.0, h, cote_z=larg)
    couleurs = [(0.45, 0.75, 1.2), (1.2, 0.72, 0.28), (0.9, 0.42, 0.38)]
    for s in (-1, 1):
        r = tourner("y", 0 if s > 0 else np.pi)
        for k, x in enumerate((-0.30, 0.02, 0.34)):
            m.ajouter(fenetre(0.10, 0.17, True, False, True, vitre=couleurs[k]), (x0 + x, 0.15, z0 + s * (larg / 2 + 0.004)), r)
        for x in (-0.46, -0.14, 0.18, 0.50):
            m.boite((x0 + x, 0.17, z0 + s * (larg / 2 + 0.03)), (0.075, 0.34, 0.09), "pierre", m.nuance(PIERRE), evase=0.012)
            m.boite((x0 + x, 0.36, z0 + s * (larg / 2 + 0.025)), (0.085, 0.05, 0.09), "bardeau", ARDOISE, rot=tourner("x", s * 0.5))
    toit(m, (x0, h, z0), lon, larg, 0.44, teinte=ARDOISE, pignon="pierre", debord=0.06)
    # Clocher à l'ouest.
    bx = x0 - lon / 2 - 0.10
    tour_carree(m, (bx, z0), 0.42, 0.0, 1.05)
    for y in (0.48, 1.05):
        m.boite((bx, y, z0), (0.47, 0.045, 0.47), "pierre", PIERRE_CLAIRE, biseau=0.01)
    for a, _ in COTES:
        r = tourner("y", a)
        for x in (-0.075, 0.075):
            m.ajouter(fenetre(0.065, 0.15, False, False, True, vitre=(0.14, 0.13, 0.15)), v3(bx, 0.68, z0) + r @ v3(x, 0, 0.214), r)
    m.ajouter(porte(0.17, 0.24), (bx, 0.0, z0 + 0.225))
    toit_croupe(m, (bx, 1.07, z0), 0.42, 0.42, 0.50, 0.0, teinte=ARDOISE, debord=0.06)
    _croix(m, (bx, 1.56, z0), 0.17)
    _croix(m, (x0 + lon / 2 + 0.03, h + 0.43, z0), 0.13)
    # Jardin du cloître : muret, carrés de plantes et puits.
    moellons(m, (-0.85, 0.88), (0.90, 0.88), 0.0, 0.13, 0.09, (1.0, 0.98, 0.94), 0.13)
    moellons(m, (0.90, 0.88), (0.90, 0.20), 0.0, 0.13, 0.09, (1.0, 0.98, 0.94), 0.13)
    for x in (-0.55, -0.15):
        for z in (0.30, 0.62):
            m.boite((x, 0.02, z), (0.30, 0.05, 0.22), "terre", m.nuance((0.9, 0.86, 0.82)), biseau=0.015)
            for i in range(4):
                for j in range(2):
                    m.boule((x - 0.105 + i * 0.07, 0.065, z - 0.05 + j * 0.10), 0.032, "feuillage", m.nuance((1.0, 1.15, 0.8), 0.15), 0, 0.15, lisse=False)
    _puits(m, (0.50, 0.0, 0.48))
    return m


def _puits(m, p):
    """Puits de pierre à toit de bardeaux."""
    p = np.array(p, float)
    n = 10
    for k in range(n):
        a = k * 2 * np.pi / n
        for e in range(2):
            m.boite(p + v3(np.cos(a + e * 0.3) * 0.12, 0.04 + e * 0.07, np.sin(a + e * 0.3) * 0.12), (0.05, 0.068, 0.078), "roc", m.nuance(PIERRE, 0.12),
                    rot=tourner("y", -a - e * 0.3), biseau=0.01)
    m.tube([p + v3(0, 0.05, 0), p + v3(0, 0.055, 0)], [0.10, 0.10], 10, "uni", (0.12, 0.24, 0.27), mat_bout="uni")
    for s in (-1, 1):
        m.rondin(p + v3(s * 0.13, 0, 0), p + v3(s * 0.13, 0.32, 0), 0.016, 5, BOIS_SOMBRE)
    m.rondin(p + v3(-0.15, 0.25, 0), p + v3(0.15, 0.25, 0), 0.014, 6, BOIS)
    m.rondin(p + v3(0, 0.25, 0), p + v3(0, 0.13, 0), 0.005, 4, CREME, mat="tissu")
    toit(m, tuple(p + v3(0, 0.31, 0)), 0.28, 0.22, 0.11, debord=0.03, ep=0.025, rangs=False)


def puits():
    m = Modele(121)
    tertre(m, 0.26, 0.01, 12)
    _puits(m, (0, 0, 0))
    return m


def mausolee():
    m = Modele(112)
    for k, c in enumerate((0.86, 0.76)):
        m.boite((0, 0.03 + k * 0.06, 0), (c, 0.06, c * 0.86), "pierre", PIERRE_CLAIRE, biseau=0.012)
    tour_carree(m, (0, -0.02), 0.58, 0.12, 0.55, cote_z=0.50, teinte=(0.92, 0.93, 0.95))
    for s in (-1, 1):
        for x in (0.30, 0.11):
            m.tube([(s * x, 0.12, 0.29), (s * x, 0.52, 0.29)], [0.036, 0.032], 8, "pierre", PIERRE_CLAIRE)
            m.boite((s * x, 0.135, 0.29), (0.09, 0.03, 0.09), "pierre", PIERRE_CLAIRE)
            m.boite((s * x, 0.53, 0.29), (0.09, 0.03, 0.09), "pierre", PIERRE_CLAIRE)
    m.boite((0, 0.565, 0.03), (0.74, 0.05, 0.66), "pierre", PIERRE_CLAIRE, biseau=0.01)
    toit(m, (0, 0.59, 0.03), 0.60, 0.66, 0.24, teinte=(0.78, 0.98, 1.2), axe="z", pignon="pierre", debord=0.05)
    m.ajouter(porte(0.15, 0.24, teinte=(0.55, 0.55, 0.6)), (0, 0.12, 0.245))
    embl = v3(0, 0.68, 0.38)
    m.boite(embl, (0.02, 0.10, 0.02), "pierre", PIERRE_CLAIRE)
    m.boite(embl + v3(0, 0.018, 0), (0.07, 0.02, 0.02), "pierre", PIERRE_CLAIRE)
    for s in (-1, 1):
        brasero(m, (s * 0.40, 0.0, 0.46), 0.14, 0.045, ((0.35, 1.1, 0.75), (0.75, 1.25, 0.95)))
    return m


def _tombe(seed, sorte):
    m = Modele(seed)
    t = m.nuance((0.92, 0.95, 0.98), 0.08)
    r = tourner("x", m.hasard(-0.12, 0.04)) @ tourner("z", m.hasard(-0.12, 0.12))
    m.boite((0, 0.012, 0.19), (0.19, 0.05, 0.32), "terre", (0.92, 0.88, 0.84), biseau=0.018)
    if sorte == "stele":
        m.boite(r @ v3(0, 0.12, 0), (0.19, 0.24, 0.05), "pierre", t, rot=r, biseau=0.01)
        m.tube([r @ v3(0, 0.24, -0.025), r @ v3(0, 0.24, 0.025)], [0.095, 0.095], 10, "pierre", t, lisse=False, phase=0, mat_bout="uni")
        m.boite(r @ v3(0, 0.20, 0.028), (0.016, 0.09, 0.008), "uni", (0.4, 0.4, 0.42), rot=r)
        m.boite(r @ v3(0, 0.215, 0.028), (0.055, 0.016, 0.008), "uni", (0.4, 0.4, 0.42), rot=r)
    elif sorte == "croix":
        m.boite(r @ v3(0, 0.17, 0), (0.055, 0.34, 0.05), "pierre", t, rot=r, biseau=0.01)
        m.boite(r @ v3(0, 0.235, 0), (0.21, 0.055, 0.048), "pierre", t, rot=r, biseau=0.01)
        m.boite((0, 0.03, 0), (0.15, 0.06, 0.10), "roc", t, biseau=0.015)
    else:
        m.rondin(r @ v3(0, 0, 0), r @ v3(0, 0.33, 0), 0.02, 5, BOIS_SOMBRE)
        m.rondin(r @ v3(-0.10, 0.23, 0.01), r @ v3(0.10, 0.235, 0.01), 0.017, 5, BOIS_SOMBRE)
    for k in range(3):
        m.boule((m.hasard(-0.09, 0.09), 0.012, m.hasard(0.0, 0.34)), 0.02, "roc", m.nuance(PIERRE, 0.15), 0, 0.2)
    return m


def statue():
    """Ancien roi appuyé sur son épée."""
    m = Modele(114)
    g = (0.98, 0.98, 0.98)
    for k, c in enumerate((0.62, 0.50)):
        m.boite((0, 0.035 + k * 0.07, 0), (c, 0.07, c), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.boite((0, 0.23, 0), (0.34, 0.18, 0.34), "pierre", PIERRE, biseau=0.012)
    m.boite((0, 0.335, 0), (0.40, 0.04, 0.40), "pierre", PIERRE_CLAIRE, biseau=0.01)
    y = 0.355
    m.tube([(0, y, 0), (0, y + 0.18, 0), (0, y + 0.33, 0.0), (0, y + 0.41, 0)], [0.125, 0.095, 0.10, 0.045], 8, "roc", g, lisse=False)
    m.boule((0, y + 0.485, 0.008), 0.058, "roc", g, 1, 0.0, lisse=False)
    m.tube([(0, y + 0.52, 0.004), (0, y + 0.565, 0.004)], [0.056, 0.066], 7, "roc", (1.05, 1.02, 0.95), lisse=False)
    m.boite((0, y + 0.445, 0.045), (0.06, 0.07, 0.04), "roc", g)
    for s in (-1, 1):
        m.tube([(s * 0.105, y + 0.35, 0), (s * 0.13, y + 0.24, 0.06), (s * 0.02, y + 0.23, 0.135)], [0.036, 0.032, 0.026], 6, "roc", g, lisse=False)
    m.boite((0, y + 0.12, 0.14), (0.034, 0.24, 0.016), "roc", g)
    m.boite((0, y + 0.245, 0.14), (0.12, 0.022, 0.024), "roc", g)
    m.boule((0, y + 0.285, 0.14), 0.016, "roc", g, 0)
    for k in range(4):
        m.boule((m.hasard(-0.28, 0.28), 0.02, m.hasard(0.32, 0.38)), 0.035, "roc", m.nuance(PIERRE, 0.1), 0, 0.2)
    return m


# -- Ancien Royaume et ruines -----------------------------------------------------------


def _colonne(m, p, h, r=0.085, chapiteau=True, incline=0.0):
    p = np.array(p, float)
    d = v3(np.sin(incline), np.cos(incline), 0)
    m.boite(p + v3(0, 0.035, 0), (0.27, 0.07, 0.27), "pierre", PIERRE_CLAIRE, biseau=0.012)
    m.tube([p + v3(0, 0.07, 0), p + v3(0, 0.10, 0)], [r * 1.25, r * 1.15], 10, "pierre", PIERRE_CLAIRE, lisse=False)
    n = max(1, round(h / 0.17))
    for k in range(n):
        a, b = 0.10 + h * k / n, 0.10 + h * (k + 1) / n
        m.tube([p + d * (a + 0.003), p + d * (b - 0.003)], [r * m.hasard(0.98, 1.02), r * m.hasard(0.96, 1.0)], 10, "pierre", m.nuance((1.06, 1.05, 1.02), 0.05),
               lisse=False, phase=0.3 * k)
    if chapiteau:
        q = p + d * (0.10 + h)
        m.tube([q, q + v3(0, 0.045, 0)], [r * 1.0, r * 1.45], 10, "pierre", PIERRE_CLAIRE, lisse=False)
        m.boite(q + v3(0, 0.065, 0), (0.27, 0.045, 0.27), "pierre", PIERRE_CLAIRE, biseau=0.01)
    else:
        for _ in range(3):
            m.boule(p + v3(m.hasard(-0.2, 0.2), 0.03, m.hasard(0.12, 0.22)), 0.045, "roc", m.nuance(PIERRE_CLAIRE), 0, 0.2)


def colonnade():
    """Quatre colonnes de l'Ancien Royaume, un linteau, une colonne couchée (3 x 2 cases)."""
    m = Modele(115)
    for k in range(4):
        _colonne(m, (-1.10 + k * 0.72, 0, -0.55), 0.78 if k != 2 else 0.30, chapiteau=k != 2)
    m.boite((-0.74, 1.05, -0.55), (1.02, 0.10, 0.22), "pierre", PIERRE, biseau=0.012)
    m.boite((-0.74, 1.115, -0.55), (1.08, 0.035, 0.27), "pierre", PIERRE_CLAIRE, biseau=0.01)
    a, d = v3(-0.55, 0.10, 0.55), v3(0.93, 0, -0.32)
    for k in range(4):
        e = m.hasard(0.0, 0.02)
        m.tube([a + d * (0.19 * k + e), a + d * (0.19 * k + 0.17 + e)], [0.088, 0.086], 10, "pierre", m.nuance((1.04, 1.03, 1.0), 0.05), lisse=False)
    m.boite((0.42, 0.09, 0.22), (0.25, 0.05, 0.25), "pierre", PIERRE_CLAIRE, rot=tourner("z", 0.5) @ tourner("y", 0.4), biseau=0.01)
    for k in range(9):
        m.boule((m.hasard(-1.2, 1.2), 0.02, m.hasard(-0.2, 0.8)), m.hasard(0.03, 0.07), "roc", m.nuance(PIERRE_CLAIRE), 0, 0.2)
    for k in range(7):
        m.boite((-1.05 + (k % 4) * 0.35 + m.hasard(-0.03, 0.03), 0.004, 0.05 + (k // 4) * 0.33), (0.32, 0.02, 0.30), "dalle", m.nuance(PIERRE, 0.08),
                rot=tourner("y", m.hasard(-0.08, 0.08)))
    return m


def _mur_casse(m, a, b, y_a, y_b, ep=0.15, teinte=PIERRE, dents=6):
    """Pan de mur dont le haut est écroulé en escalier, de la hauteur y_a à y_b."""
    a, b = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
    lon = np.linalg.norm(b - a)
    ang = np.arctan2(-(b - a)[2], (b - a)[0])
    r = tourner("y", ang)
    for k in range(dents):
        h = y_a + (y_b - y_a) * (k + 0.5) / dents + m.hasard(-0.05, 0.05)
        h = max(0.10, round(h / 0.085) * 0.085)
        c = a + (b - a) * (k + 0.5) / dents
        m.boite(c + v3(0, h / 2, 0), (lon / dents * 1.002, h, ep), "pierre", teinte, rot=r, dec=(0, 0))
        if m.hasard() < 0.6:
            m.boite(c + v3(0, h + 0.03, 0) + r @ v3(m.hasard(-0.03, 0.03), 0, 0), (lon / dents * 0.62, 0.075, ep * 0.8), "pierre", m.nuance(teinte), rot=r,
                    biseau=0.01, dec=m.r.uniform(0, 1, 2))
    p, q = a, b
    moellons(m, (p[0], p[2]), (q[0], q[2]), 0.0, 0.07, ep * 1.3, (1, 0.97, 0.93), 0.14)


def _gravats(m, centre, r, n=12, teinte=PIERRE):
    for _ in range(n):
        a, d = m.hasard(0, 6.28), r * np.sqrt(m.hasard())
        t = m.hasard(0.035, 0.085)
        m.boite((centre[0] + np.cos(a) * d, t * 0.35, centre[1] + np.sin(a) * d), (t * 1.5, t, t * 1.1), "pierre", m.nuance(teinte, 0.12),
                rot=tourner("y", m.hasard(0, 3)) @ tourner("x", m.hasard(-0.4, 0.4)), biseau=0.01, dec=m.r.uniform(0, 1, 2))


def ruines():
    """Restes d'une tour et de ses murs (3 x 2 cases)."""
    m = Modele(116)
    tx, tz, c = -0.90, -0.40, 0.31
    _mur_casse(m, (tx - c, tz + c), (tx + c, tz + c), 0.55, 0.28)
    _mur_casse(m, (tx + c, tz + c), (tx + c, tz - c), 0.28, 0.75)
    _mur_casse(m, (tx + c, tz - c), (tx - c, tz - c), 0.75, 1.05)
    _mur_casse(m, (tx - c, tz - c), (tx - c, tz + c), 1.05, 0.55)
    for sx, sz, h in ((-1, -1, 0.95), (1, -1, 0.65), (-1, 1, 0.45)):
        chainage(m, tx + sx * (c + 0.075), tz + sz * (c + 0.075), 0.0, h, sx, sz)
    _mur_casse(m, (-0.50, -0.62), (0.45, -0.62), 0.55, 0.16, dents=8)
    _mur_casse(m, (0.95, -0.70), (1.25, -0.62), 0.42, 0.60, dents=3)
    _mur_casse(m, (1.25, -0.55), (1.25, 0.45), 0.66, 0.20, dents=8)
    # Arche encore debout.
    for x in (0.52, 0.92):
        m.boite((x, 0.24, -0.66), (0.10, 0.48, 0.15), "pierre", PIERRE, dec=(0, 0))
    for k in range(7):
        a = np.pi * (k + 0.5) / 7
        m.boite((0.72 + np.cos(a) * 0.20, 0.48 + np.sin(a) * 0.19, -0.66), (0.085, 0.10, 0.15), "pierre", m.nuance(PIERRE_CLAIRE), rot=tourner("z", a), biseau=0.01)
    _gravats(m, (-0.35, 0.10), 0.35, 14)
    _gravats(m, (0.75, 0.05), 0.40, 10)
    for k in range(3):
        m.rondin((-0.3 + k * 0.1, 0.04, 0.5 - k * 0.12), (0.35 + k * 0.08, 0.05 + 0.06 * k, 0.62 - k * 0.1), 0.028, 6, (0.55, 0.52, 0.5))
    return m


# -- Côte, forge et portes sombres --------------------------------------------------------


def phare():
    m = Modele(117)
    tertre(m, 0.42, 0.02, 14)
    n = 10
    for k in range(n):
        a = k * 2 * np.pi / n
        m.boite((np.cos(a) * 0.33, 0.05, np.sin(a) * 0.33), (0.12, 0.13, 0.20), "roc", m.nuance(PIERRE, 0.1), rot=tourner("y", -a), biseau=0.02, jeu=0.008)
    m.tube([(0, 0, 0), (0, 0.55, 0), (0, 1.12, 0)], [0.31, 0.25, 0.20], 10, "pierre", PIERRE_CLAIRE, lisse=False, bouts=False, tour=2)
    for y, r in ((0.40, 0.285), (0.80, 0.245)):
        m.tube([(0, y, 0), (0, y + 0.13, 0)], [r, r - 0.012], 10, "tissu", (0.92, 0.30, 0.22), lisse=False, bouts=False)
    m.tube([(0, 1.08, 0), (0, 1.13, 0)], [0.25, 0.28], 10, "pierre", PIERRE_CLAIRE, lisse=False, mat_bout="uni")
    a = np.arange(11) * 2 * np.pi / 10
    for k in range(10):
        p, q = v3(np.cos(a[k]) * 0.26, 1.13, np.sin(a[k]) * 0.26), v3(np.cos(a[k + 1]) * 0.26, 1.13, np.sin(a[k + 1]) * 0.26)
        m.rondin(p, p + v3(0, 0.10, 0), 0.012, 5, BOIS_SOMBRE)
        m.rondin(p + v3(0, 0.09, 0), q + v3(0, 0.09, 0), 0.010, 5, BOIS_SOMBRE)
    brasero(m, (0, 1.13, 0), 0.16, 0.10)
    for k in range(4):
        t = k * np.pi / 2 + np.pi / 4
        m.rondin((np.cos(t) * 0.17, 1.13, np.sin(t) * 0.17), (np.cos(t) * 0.17, 1.50, np.sin(t) * 0.17), 0.015, 5, BOIS_SOMBRE)
    m.cone((0, 1.49, 0), 0.24, 0.26, 8, "bardeau", ARDOISE)
    m.boule((0, 1.75, 0), 0.026, "fer", OR, 1)
    m.ajouter(porte(0.16, 0.22), (0, 0.02, 0.30))
    m.ajouter(fenetre(0.07, 0.10, True, False, True), (0, 0.60, 0.246))
    tonneau(m, (0.30, 0.02, 0.36), 0.05, 0.12)
    return m


def forge_ombres():
    """Forge des Ombres : grande cheminée, foyer rougeoyant, enclume et appentis (2 x 2 cases)."""
    m = Modele(118)
    s, sc = (0.62, 0.60, 0.64), (0.74, 0.72, 0.76)
    tertre(m, 0.95, 0.012, 16, mat="cendre")
    tour_carree(m, (-0.40, -0.38), 0.78, 0.0, 0.62, teinte=s, angles=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            chainage(m, -0.40 + sx * 0.39, -0.38 + sz * 0.39, 0.0, 0.62, sx, sz, teinte=sc)
    m.boite((-0.40, 0.64, -0.38), (0.86, 0.05, 0.86), "pierre", sc, biseau=0.012)
    m.tube([(-0.40, 0.66, -0.38), (-0.40, 0.98, -0.38), (-0.40, 1.42, -0.38)], [0.40, 0.21, 0.17], 4, "brique", (0.55, 0.5, 0.52), lisse=False, phase=np.pi / 4,
           mat_bout="uni")
    m.boite((-0.40, 1.43, -0.38), (0.32, 0.05, 0.32), "pierre", sc, biseau=0.01)
    m.boite((-0.40, 1.458, -0.38), (0.19, 0.02, 0.19), "uni", (1.25, 0.42, 0.10), lueur=1.8)
    # Foyer.
    m.boite((-0.40, 0.17, 0.012), (0.36, 0.34, 0.03), "uni", (1.25, 0.36, 0.08), lueur=1.3)
    for k in range(6):
        a = np.pi * (k + 0.5) / 6
        m.boite((-0.40 + np.cos(a) * 0.215, 0.30 + np.sin(a) * 0.18, 0.03), (0.07, 0.115, 0.07), "pierre", m.nuance(sc), rot=tourner("z", a), biseau=0.01)
    for x in (-0.62, -0.18):
        m.boite((x, 0.15, 0.03), (0.08, 0.30, 0.07), "pierre", sc, biseau=0.01)
    for k in range(4):
        flamme(m, (-0.52 + k * 0.08, 0.02, 0.05), m.hasard(0.12, 0.2), n=2)
    # Appentis.
    for x, z, h in ((0.12, 0.22, 0.42), (0.86, 0.22, 0.42), (0.12, -0.72, 0.60), (0.86, -0.72, 0.60)):
        m.rondin((x, 0, z), (x, h, z), 0.032, 6, BOIS_SOMBRE)
    b0, b1, h1, h0 = v3(0.02, 0.40, 0.32), v3(0.96, 0.40, 0.32), v3(0.96, 0.66, -0.80), v3(0.02, 0.66, -0.80)
    n = pan(m, b0, b1, h1, h0, "bardeau", (0.62, 0.60, 0.62), 0.03)
    for t in (0.0, 0.33, 0.66):
        rang(m, b0 * (1 - t) + h0 * t, b1 * (1 - t) + h1 * t, n, "bardeau", (0.62, 0.60, 0.62))
    # Enclume, baquet, charbon, armes.
    m.tube([(0.40, 0, 0.56), (0.40, 0.12, 0.56)], [0.07, 0.065], 8, "rondin", BOIS_SOMBRE)
    m.boite((0.40, 0.14, 0.56), (0.09, 0.05, 0.07), "fer", FER_NOIR)
    m.boite((0.40, 0.185, 0.56), (0.20, 0.05, 0.085), "fer", FER, biseau=0.01)
    m.tube([(0.50, 0.185, 0.56), (0.58, 0.19, 0.56)], [0.024, 0.004], 6, "fer", FER, bouts=False)
    tonneau(m, (0.70, 0, 0.62), 0.07, 0.13)
    for k in range(12):
        m.boule((-0.55 + m.hasard(-0.16, 0.16), 0.03 + m.hasard(0, 0.05), 0.62 + m.hasard(-0.12, 0.12)), m.hasard(0.035, 0.06), "roc", (0.26, 0.25, 0.28), 0, 0.2, lisse=False)
    for k in range(4):
        x = 0.22 + k * 0.15
        m.rondin((x, 0.0, -0.30), (x + 0.03, 0.40, -0.36), 0.010, 5, BOIS_SOMBRE)
        m.tube([(x + 0.03, 0.40, -0.36), (x + 0.034, 0.48, -0.375)], [0.022, 0.0], 4, "fer", FER, lisse=False, bouts=False)
    return m


def porte_obsidienne():
    """Portes d'Obsidienne : deux flèches noires et un voile de lumière mauve."""
    m = Modele(119)
    noir, violet = (0.32, 0.29, 0.40), (0.95, 0.38, 1.25)
    tertre(m, 0.92, 0.015, 16, mat="cendre", teinte=(0.8, 0.76, 0.84))
    for k, c in enumerate((1.62, 1.44)):
        m.boite((0, 0.03 + 0.055 * k, -0.25), (c, 0.055, 0.80 - 0.14 * k), "pierre", noir, biseau=0.014)
    for s in (-1, 1):
        p = v3(s * 0.56, 0.11, -0.25)
        m.tube([p, p + v3(s * 0.03, 0.55, 0), p + v3(-s * 0.02, 1.15, 0), p + v3(-s * 0.16, 1.68, 0)], [0.21, 0.165, 0.11, 0.0], 5, "roc", noir, lisse=False, bouts=False,
               phase=0.3 if s > 0 else 2.84)
        for k in range(4):
            q = p + v3(s * (0.17 - k * 0.025), 0.22 + k * 0.27, 0.02)
            m.tube([q - v3(s * 0.05, 0, 0), q + v3(s * 0.12, 0.13, 0)], [0.05, 0.0], 4, "roc", noir, lisse=False, bouts=False)
            m.boite(p + v3(-s * 0.02, 0.18 + k * 0.26, 0.155 - k * 0.02), (0.03, 0.12, 0.05), "uni", violet, lueur=1.4)
        brasero(m, (s * 0.42, 0.0, 0.42), 0.2, 0.06, ((0.85, 0.30, 1.2), (1.2, 0.75, 1.25)))
    m.tube([(-0.46, 1.22, -0.25), (0, 1.40, -0.25), (0.46, 1.22, -0.25)], [0.085, 0.10, 0.085], 5, "roc", noir, lisse=False)

    def voile(u, v):
        return v3((u - 0.5) * (0.80 - 0.12 * (1 - v)), 1.26 - v * 1.15, -0.25 + np.sin(u * 7 + v * 5) * 0.02)
    etoffe(m, voile, 6, 7, (0.62, 0.28, 0.98), "uni")
    m.polys = [(p, uv, mt, t, 1.15 if mt == "uni" and np.ndim(l) else l, n, c) for p, uv, mt, t, l, n, c in m.polys]
    for x in np.linspace(-0.3, 0.3, 5):
        m.tube([(x, 0.10, 0.30), (x * 1.1, 0.10 + m.hasard(0.1, 0.24), 0.33)], [0.035, 0.0], 5, "uni", violet, lisse=False, bouts=False, lueur=0.7)
    return m


def cercle_pierres():
    """Cromlech aux runes bleues autour d'un cristal (3 x 3 cases)."""
    m = Modele(120)
    m.tube([(0, 0, 0), (0, 0.03, 0)], [0.98, 0.95], 16, "dalle", PIERRE, lisse=False, mat_bout="dalle", fond=False)
    for k in range(9):
        a = k * 2 * np.pi / 9
        h = m.hasard(0.55, 0.78)
        pierre_levee(m, (np.sin(a) * 1.12, 0, np.cos(a) * 1.12), h, a + np.pi, k % 2 == 0, 0.19, 0.12)
        if k in (4,):
            b = a + 2 * np.pi / 9
            c = (v3(np.sin(a), 0, np.cos(a)) + v3(np.sin(b), 0, np.cos(b))) * 0.56
            m.boite(c + v3(0, 0.80, 0), (0.92, 0.13, 0.16), "roc", m.nuance((0.95, 0.98, 1.05)), rot=tourner("y", (a + b) / 2), biseau=0.03, jeu=0.01)
    m.boite((0, 0.09, 0), (0.46, 0.16, 0.46), "roc", (0.95, 0.98, 1.05), biseau=0.03, jeu=0.01)
    for (x, z, h, r, i) in ((0, 0, 0.55, 0.095, 0.05), (0.09, 0.05, 0.32, 0.055, 0.35), (-0.09, 0.04, 0.28, 0.05, -0.4), (0.0, -0.09, 0.32, 0.055, 0.1)):
        b, d = v3(x, 0.15, z), v3(np.sin(i), np.cos(i), z * 2)
        d /= np.linalg.norm(d)
        m.tube([b, b + d * h * 0.72, b + d * h], [r * 0.8, r, 0.0], 6, "uni", np.array(MAGIE) * m.hasard(0.85, 1.1), lisse=False, bouts=False, lueur=0.75)
    return m


def tombe_1():
    return _tombe(1131, "stele")


def tombe_2():
    return _tombe(1132, "croix")


def tombe_3():
    return _tombe(1133, "bois")


def tombe_4():
    return _tombe(1134, "stele")


MODELES = {f.__name__: f for f in (chateau, abbaye, mausolee, statue, colonnade, ruines, phare, forge_ombres, porte_obsidienne,
                                   cercle_pierres, puits, tombe_1, tombe_2, tombe_3, tombe_4)}

if __name__ == "__main__":
    fabriquer(MODELES, "decor")
