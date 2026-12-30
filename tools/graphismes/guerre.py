"""Machines de siège, tentes et campements (assets/models/decor/*.glb).

Lancement : python tools/graphismes/guerre.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from batir import (BLEU, BOIS, BOIS_SOMBRE, CREME, FER, FER_NOIR, NOIR, OR, OS, PIERRE, ROUGE, SANG, banniere, bardage,  # noqa: E402
                   bouclier, boulets, brasero, caisse, corde, drapeau, echelle, etendard, etoffe, pan, plancher, poutre, roue, sac,
                   tertre, tonneau)
from forge import Modele, fabriquer, tourner, v3  # noqa: E402
from tours import catapulte_bras, catapulte_chassis, trebuchet_chassis, trebuchet_verge  # noqa: E402

CUIR = (0.60, 0.42, 0.30)
BOIS_NOIR = (0.56, 0.52, 0.52)


def crane(m, p, r=0.035, vers=0.0):
    """Petit crâne taillé à facettes."""
    p = np.array(p, float)
    b = tourner("y", vers)
    m.boule(p + v3(0, r * 0.25, 0), r, "uni", OS, 1, 0.03, lisse=False, ecrase=(0.86, 0.95, 1.0))
    m.boite(p + b @ v3(0, -r * 0.62, r * 0.38), (r * 0.85, r * 0.6, r * 0.8), "uni", np.array(OS) * 0.95, rot=b)
    for s in (-1, 1):
        m.boite(p + b @ v3(s * r * 0.36, r * 0.08, r * 0.80), (r * 0.42, r * 0.42, r * 0.28), "uni", (0.10, 0.09, 0.10), rot=b)


# -- Machines ---------------------------------------------------------------------


def belier(epave=False):
    """Bélier couvert de peaux, tourné vers +x. epave : il a perdu un pan de toit, son crâne et son drapeau."""
    m = Modele(301)
    lon, larg, y0, h = 0.86, 0.36, 0.11, 0.32
    for s in (-1, 1):
        poutre(m, (-lon / 2, y0, s * larg / 2), (lon / 2, y0, s * larg / 2), 0.05, 0.055, BOIS_NOIR)
        for x in (-0.29, 0.0, 0.29):
            roue(m, (x, 0.095, s * (larg / 2 + 0.055)), 0.095, 0.042, (0, 0, 1), BOIS_SOMBRE, 5, 9)
        for x in (-0.36, 0.0, 0.36):
            m.rondin((x, y0, s * larg / 2), (x, y0 + h, s * larg / 2), 0.020, 5, m.nuance(BOIS_SOMBRE))
    for x in (-0.36, 0.0, 0.36):
        poutre(m, (x, y0, -larg / 2), (x, y0, larg / 2), 0.04, teinte=BOIS_NOIR)
        for s in (-1, 1):
            m.rondin((x, y0 + h - 0.02, s * (larg / 2 + 0.02)), (x, y0 + h + 0.17, 0), 0.018, 5, BOIS_SOMBRE)
    # Toit de planches couvert de peaux cousues.
    x1 = lon / 2 - 0.02
    for s in (-1,) if epave else (1, -1):
        b0, b1 = v3(-x1 * s, y0 + h - 0.05, s * (larg / 2 + 0.085)), v3(x1 * s, y0 + h - 0.05, s * (larg / 2 + 0.085))
        h1, h0 = v3(x1 * s, y0 + h + 0.18, 0), v3(-x1 * s, y0 + h + 0.18, 0)
        pan(m, b0, b1, h1, h0, "planches", BOIS_NOIR, 0.024)
        n = np.cross(b1 - b0, h0 - b0)
        n /= np.linalg.norm(n)
        for k in range(4):
            for j in range(2):
                u0, u1 = (k + 0.04 + m.hasard(0, 0.06)) / 4, (k + 0.98) / 4
                v0, v1 = j * 0.48 + 0.02, j * 0.48 + 0.52
                o = n * (0.008 + 0.006 * (1 - j) + m.hasard(0, 0.004))
                q = [b0 + (b1 - b0) * u + (h0 - b0) * v + o for u, v in ((u0, v0), (u1, v0 + m.hasard(-0.02, 0.02)), (u1, v1), (u0, v1))]
                m.poly(q, "tissu", m.nuance(CUIR if (k + j) % 3 else (0.42, 0.13, 0.12), 0.12))
    m.rondin((-x1 - 0.02, y0 + h + 0.185, 0), (x1 + 0.02, y0 + h + 0.185, 0), 0.022, 6, BOIS_SOMBRE)
    # Tronc suspendu et sa tête de fer.
    m.rondin((-0.46, y0 + 0.15, 0), (0.50, y0 + 0.15, 0), 0.055, 8, m.nuance(BOIS), r2=0.06)
    m.tube([(0.48, y0 + 0.15, 0), (0.54, y0 + 0.15, 0), (0.62, y0 + 0.15, 0), (0.66, y0 + 0.15, 0)], [0.070, 0.074, 0.055, 0.02], 7, "fer", FER,
           lisse=False)
    for s in (-1, 1):
        m.tube([(0.55, y0 + 0.17, s * 0.05), (0.60, y0 + 0.22, s * 0.10), (0.56, y0 + 0.24, s * 0.13)], [0.022, 0.016, 0.0], 5, "fer", FER, lisse=False)
        for x in () if epave else (-0.25, 0.25):
            corde(m, (x, y0 + 0.17, s * 0.05), (x, y0 + h + 0.10, s * 0.03), 0.007)
        bouclier(m, (0.20, y0 + h - 0.12, s * (larg / 2 + 0.03)), (0, 0, s), 0.055, SANG, OS)
        bouclier(m, (-0.18, y0 + h - 0.12, s * (larg / 2 + 0.03)), (0, 0, s), 0.055, NOIR, OS)
    if not epave:
        crane(m, (0.44, y0 + h + 0.19, 0), 0.04, np.pi / 2)
        drapeau(m, (-0.36, y0 + h + 0.17, 0), 0.34, 0.22, 0.13, SANG, sens=-1)
    return m


def tour_siege():
    """Tour de siège : trois étages de planches et de peaux, pont abattant vers +x."""
    m = Modele(302)
    w0, w1, y0, y1 = 0.27, 0.21, 0.12, 0.92
    for s in (-1, 1):
        poutre(m, (-0.33, 0.10, s * 0.24), (0.33, 0.10, s * 0.24), 0.055, 0.06, BOIS_NOIR)
        for x in (-0.22, 0.22):
            roue(m, (x, 0.10, s * 0.31), 0.105, 0.045, (0, 0, 1), BOIS_SOMBRE, 5, 9)
    larg = lambda y: w0 + (w1 - w0) * (y - y0) / (y1 - y0)  # noqa: E731
    etages = (y0, 0.40, 0.66, y1)
    for a, b in zip(etages[:-1], etages[1:]):
        for k in range(4):
            r = tourner("y", k * np.pi / 2)
            la, lb = larg(a), larg(b)
            n = 7
            for i in range(n):
                u = -1 + (2 * i + 1) / n
                p, q = r @ v3(u * la, a + 0.01, la), r @ v3(u * lb, b - 0.01 + m.hasard(-0.01, 0.005), lb)
                d = q - p
                x = r @ v3(1, 0, 0)
                rot = np.stack([x, d / np.linalg.norm(d), np.cross(x, d / np.linalg.norm(d))], 1)
                m.boite((p + q) / 2, (2 * la / n * 0.94, np.linalg.norm(d), 0.022), "planches", m.nuance(BOIS_NOIR, 0.18), rot=rot, sens="y")
            poutre(m, r @ v3(-la - 0.02, a, la + 0.008), r @ v3(la + 0.02, a, la + 0.008), 0.034, teinte=BOIS_SOMBRE)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * w0, 0.08, sz * w0), (sx * w1, y1 + 0.02, sz * w1), 0.024, 6, m.nuance(BOIS_SOMBRE))
    # Peaux clouées et meurtrières.
    for k, y, t in ((0, 0.53, CUIR), (2, 0.50, (0.42, 0.13, 0.12)), (3, 0.36, CUIR), (0, 0.27, (0.42, 0.13, 0.12)), (2, 0.78, CUIR)):
        r = tourner("y", k * np.pi / 2)
        l0 = larg(y - 0.09) + 0.018
        l1 = larg(y + 0.09) + 0.018
        q = [r @ v3(-0.15, y - 0.09, l0), r @ v3(0.02, y - 0.115, l0), r @ v3(0.16, y - 0.085, l0), r @ v3(0.15, y + 0.09, l1), r @ v3(-0.14, y + 0.09, l1)]
        m.poly(q, "tissu", m.nuance(t))
    for k in (0, 2):
        r = tourner("y", k * np.pi / 2)
        for x in (-0.09, 0.09):
            m.boite(r @ v3(x, 0.79, larg(0.79) + 0.012), (0.03, 0.11, 0.02), "uni", (0.10, 0.09, 0.10), rot=r)
    # Plate-forme et parapet pointu.
    plancher(m, (0, y1 + 0.01, 0), (0.54, 0.54), 7, 0.03, teinte=BOIS_NOIR)
    c = 0.25
    for (ax, az), (bx, bz) in (((-c, c), (c, c)), ((c, -c), (-c, -c)), ((-c, -c), (-c, c))):
        for i in range(6):
            t = (i + 0.5) / 6
            p = v3(ax + (bx - ax) * t, y1 + 0.02, az + (bz - az) * t)
            m.rondin(p, p + v3(0, m.hasard(0.12, 0.17), 0), 0.036, 5, m.nuance(BOIS_SOMBRE, 0.12), pointe=0.05)
    # Pont abattant relevé, tenu par deux chaînes.
    r = tourner("z", -0.28)
    for i in range(5):
        z = -0.17 + i * 0.085
        m.boite(v3(c + 0.03, y1 + 0.02, z) + r @ v3(0, 0.14, 0), (0.026, 0.29, 0.078), "planches", m.nuance(BOIS_SOMBRE, 0.12), rot=r, sens="y")
    for s in (-1, 1):
        m.rondin((-0.02, y1 + 0.18, s * c), v3(c + 0.03, y1 + 0.02, s * 0.17) + r @ v3(0, 0.25, 0), 0.007, 4, FER, mat="fer")
        m.tube([v3(c + 0.05, y1 + 0.27, s * 0.12) + v3(0.03, 0, 0), v3(c + 0.14, y1 + 0.33, s * 0.12)], [0.018, 0.0], 4, "fer", FER, lisse=False)
    banniere(m, (0.0, y1 - 0.02, c + 0.045), 0.20, 0.34, (0, 0, 1), SANG, "tenebres", bord=OS)
    banniere(m, (0.0, y1 - 0.02, -c - 0.045), 0.20, 0.34, (0, 0, -1), SANG, "tenebres", bord=OS)
    crane(m, (0.275, 0.70, 0), 0.05, np.pi / 2)
    drapeau(m, (-0.20, y1, -0.20), 0.36, 0.22, 0.13, SANG, sens=-1)
    return m


def tour_vorgrim():
    """La tour de Vorgrim le Briseur : une tour de siège bardée de fer, hérissée de pieux, une catapulte au sommet."""
    m = Modele(341)
    m.ajouter(tour_siege(), (0, 0, 0), np.eye(3), 1.22)
    fer, sombre = (0.62, 0.60, 0.62), (0.40, 0.38, 0.42)
    # Plaques de fer rivetées sur les flancs et l'avant.
    for k, y, l, h in ((0, 0.32, 0.50, 0.24), (2, 0.32, 0.50, 0.24), (1, 0.30, 0.52, 0.26), (1, 0.60, 0.46, 0.22), (0, 0.98, 0.42, 0.13), (2, 0.98, 0.42, 0.13)):
        r = tourner("y", k * np.pi / 2)
        z = 0.345 - 0.075 * (y - 0.15) / 0.97
        m.boite(r @ v3(0, y, z + 0.020), (l, h, 0.022), "fer", m.nuance(fer, 0.08), rot=r @ tourner("x", -0.075), biseau=0.008)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.boule(r @ v3(sx * (l / 2 - 0.035), y + sy * (h / 2 - 0.035), z + 0.036), 0.014, "fer", sombre, n=0)
    # Éperon à l'avant : la gueule d'un bélier de fer.
    m.tube([(0.36, 0.24, 0), (0.52, 0.25, 0), (0.64, 0.23, 0), (0.70, 0.20, 0)], [0.105, 0.120, 0.090, 0.03], 7, "fer", fer, lisse=False)
    for s in (-1, 1):
        m.tube([(0.50, 0.32, s * 0.08), (0.55, 0.40, s * 0.17), (0.66, 0.37, s * 0.21), (0.70, 0.28, s * 0.18)], [0.046, 0.040, 0.026, 0.0], 6, "uni", OS)
        m.boule((0.60, 0.27, s * 0.082), 0.020, "uni", (1.3, 0.45, 0.12), n=0, lueur=1.9)
        for x in (-0.24, 0.0, 0.24):
            m.tube([(x, 0.16, s * 0.40), (x + 0.03, 0.17, s * 0.58)], [0.030, 0.0], 5, "fer", fer, lisse=False)
        for y in (0.62, 0.84):
            for x in (-0.16, 0.02, 0.18):
                m.tube([(x, y, s * 0.29), (x, y + 0.05, s * 0.44)], [0.022, 0.0], 5, "uni", OS)
        # Crânes pendus à des chaînes.
        crane(m, (0.12, 0.76, s * 0.335), 0.055, 0.0 if s > 0 else np.pi)
        m.tube([(-0.20, 1.15, s * 0.30), (-0.20, 1.24, s * 0.36), (-0.20, 1.32, s * 0.36)], [0.018, 0.018, 0.018], 5, "fer", sombre)
        # Braseros.
        m.tube([(-0.20, 1.31, s * 0.36), (-0.20, 1.36, s * 0.36)], [0.030, 0.062], 7, "fer", sombre, lisse=False)
        m.tube([(-0.20, 1.35, s * 0.36), (-0.19, 1.42, s * 0.36), (-0.22, 1.52, s * 0.36)], [0.052, 0.046, 0.0], 6, "uni", (1.35, 0.60, 0.16), lueur=1.9)
    # Le marteau brisé de Vorgrim sur sa bannière, et sa catapulte.
    banniere(m, (-0.345, 0.98, 0), 0.34, 0.52, (-1, 0, 0), NOIR, "tenebres", bord=OS)
    m.ajouter(catapulte(), (0.0, 1.13, 0), tourner("y", np.pi / 2), 0.62)
    drapeau(m, (-0.27, 1.12, 0.24), 0.62, 0.34, 0.18, SANG, sens=-1)
    return m


def entrave_glace():
    """La glace a pris la tour : couronne de cristaux penchés vers elle, givre au sol."""
    m = Modele(342)
    m.tube([(0, 0.0, 0), (0, 0.028, 0), (0, 0.040, 0)], [0.60, 0.52, 0.0], 15, "neige", (1, 1, 1), bouts=False)
    for k in range(15):
        a = 2 * np.pi * (k + m.hasard(-0.25, 0.25)) / 15
        d = v3(np.cos(a), 0, np.sin(a))
        r, h, g = m.hasard(0.43, 0.50), m.hasard(0.34, 0.80) if k % 2 else m.hasard(0.20, 0.38), m.hasard(0.055, 0.085)
        bas, haut = d * r, d * (r - 0.10 * h) + v3(m.hasard(-0.05, 0.05), h, m.hasard(-0.05, 0.05))
        t = np.array((0.62, 0.92, 1.12)) * m.hasard(0.85, 1.08)
        m.tube([bas - v3(0, 0.02, 0), bas + (haut - bas) * 0.72, haut], [g, g * 0.80, 0.0], 5, "uni", t, bouts=False, lisse=False, lueur=0.35)
    for k in range(9):
        a = m.hasard(0, 6.28)
        o = v3(np.cos(a), 0, np.sin(a)) * m.hasard(0.50, 0.62)
        m.tube([o, o + v3(m.hasard(-0.05, 0.05), m.hasard(0.08, 0.16), m.hasard(-0.05, 0.05))], [0.035, 0.0], 5, "uni", (0.75, 1.0, 1.15), bouts=False, lisse=False, lueur=0.35)
    return m


def entrave_gravats():
    """Un tir de la tour de Vorgrim : blocs éboulés et poutres brisées contre les murs."""
    m = Modele(343)
    for k in range(17):
        a = 2 * np.pi * (k + m.hasard(-0.3, 0.3)) / 17
        g = m.hasard(0.075, 0.150)
        o = v3(np.cos(a), 0, np.sin(a)) * m.hasard(0.42, 0.54) + v3(0, g * m.hasard(0.45, 0.9), 0)
        m.boite(o, v3(1.3, 0.95, 1.1) * g, "roc", m.nuance((0.95, 0.92, 0.88), 0.16), rot=tourner("y", a) @ tourner("x", m.hasard(-0.7, 0.7)) @ tourner("z", m.hasard(-0.7, 0.7)),
                biseau=g * 0.16, jeu=g * 0.10)
    for a, h, p in ((0.5, 0.52, 0.5), (2.3, 0.44, -0.6), (4.2, 0.58, 0.4)):
        d = v3(np.cos(a), 0, np.sin(a))
        c = v3(-d[2], 0, d[0])
        m.rondin(d * 0.56 - c * 0.20 * p, d * 0.36 + c * 0.24 * p + v3(0, h, 0), 0.030, 6, m.nuance(BOIS_SOMBRE))
    # Le boulet, à demi enfoncé.
    m.boule((0.30, 0.16, 0.36), 0.17, "roc", (0.72, 0.70, 0.70), n=1, jeu=0.05, lisse=False)
    _debris(m, 14, 0.62, (0.62, 0.58, 0.56))
    return m


def catapulte():
    m = catapulte_chassis()
    m.ajouter(catapulte_bras(), (0, 0.12, 0.02), tourner("x", 0.12))
    return m


def trebuchet():
    m = trebuchet_chassis()
    m.ajouter(trebuchet_verge(), (0, 0.53, 0))
    return m


def baliste():
    """Grande arbalète sur roues, tournée vers +z."""
    m = Modele(305)
    for s in (-1, 1):
        roue(m, (s * 0.15, 0.09, -0.02), 0.09, 0.035, (1, 0, 0), BOIS_SOMBRE)
        poutre(m, (s * 0.04, 0.09, -0.02), (s * 0.04, 0.20, 0.02), 0.035, teinte=BOIS_SOMBRE)
        poutre(m, (s * 0.10, 0.03, -0.30), (s * 0.05, 0.10, 0.0), 0.03, teinte=BOIS_SOMBRE)
        m.tube([(s * 0.03, 0.235, 0.16), (s * 0.20, 0.24, 0.13), (s * 0.33, 0.245, 0.03)], [0.026, 0.02, 0.011], 5, "rondin", BOIS, lisse=False)
        m.boite((s * 0.05, 0.235, 0.16), (0.045, 0.11, 0.05), "fer", FER_NOIR)
        corde(m, (s * 0.33, 0.245, 0.03), (0, 0.24, -0.16), 0.005)
    m.rondin((-0.17, 0.09, -0.02), (0.17, 0.09, -0.02), 0.018, 6, BOIS_SOMBRE)
    poutre(m, (0, 0.21, -0.30), (0, 0.23, 0.24), 0.05, 0.045, BOIS)
    m.rondin((0, 0.255, -0.18), (0, 0.275, 0.30), 0.011, 5, BOIS)
    m.tube([(0, 0.275, 0.29), (0, 0.28, 0.36)], [0.024, 0.0], 4, "fer", FER, lisse=False)
    roue(m, (0.045, 0.21, -0.27), 0.05, 0.014, (1, 0, 0), BOIS, 4, 8)
    return m


# -- Épaves -------------------------------------------------------------------------------


def _debris(m, n, r, teinte=(0.62, 0.58, 0.56)):
    for _ in range(n):
        a, d = m.hasard(0, 6.28), r * np.sqrt(m.hasard(0.1, 1))
        p = v3(np.cos(a) * d, 0.02, np.sin(a) * d)
        m.boite(p, (m.hasard(0.12, 0.30), 0.022, m.hasard(0.035, 0.06)), "planches", m.nuance(teinte, 0.18),
                rot=tourner("y", m.hasard(0, 3.1)) @ tourner("z", m.hasard(-0.25, 0.25)), sens="x", bouts="bout")


def epave_catapulte():
    m = Modele(311)
    r = tourner("z", 0.42) @ tourner("y", 0.2)
    c = catapulte_chassis()
    c.polys = [(p, uv, mt, np.array(t) * 0.72, l, n, k) for p, uv, mt, t, l, n, k in c.polys]
    m.ajouter(c, (0, -0.02, 0), r)
    m.rondin((-0.30, 0.03, 0.22), (0.12, 0.05, 0.36), 0.024, 6, (0.6, 0.56, 0.54))
    roue(m, (0.33, 0.02, 0.12), 0.09, 0.035, (0.1, 1, 0.15), (0.6, 0.56, 0.54))
    _debris(m, 7, 0.42)
    return m


def epave_belier():
    m = Modele(312)
    b = belier(epave=True)
    # Noirci par le feu, et couché sur un essieu cassé.
    b.polys = [(p, uv, mt, np.array(t) * 0.66, l, n, k) for p, uv, mt, t, l, n, k in b.polys]
    m.ajouter(b, (0, 0.0, 0), tourner("x", 0.34) @ tourner("z", -0.08), 0.9)
    for k in range(3):
        m.rondin((-0.3 + k * 0.24, 0.02, 0.30), (-0.2 + k * 0.2, 0.20, 0.10), 0.018, 5, (0.45, 0.42, 0.42))
    roue(m, (0.46, 0.022, 0.30), 0.095, 0.04, (0.15, 1, 0.1), (0.6, 0.56, 0.54))
    _debris(m, 8, 0.48, (0.5, 0.46, 0.45))
    return m


def epave_tour():
    m = Modele(313)
    t = tour_siege()
    t.polys = [(p, uv, mt, np.array(c) * 0.68, l, n, k) for p, uv, mt, c, l, n, k in t.polys if p[:, 1].max() < 0.70]
    m.ajouter(t, (-0.22, 0.20, 0), tourner("z", -1.25) @ tourner("y", 0.3), 0.9)
    m.deformer(lambda p: p + v3(0, 0.05, 0))
    m.polys = [q for q in m.polys if q[0][:, 1].max() > 0.0]
    _debris(m, 12, 0.55, (0.5, 0.46, 0.45))
    return m


# -- Tentes ------------------------------------------------------------------------------------


def _tente(seed, teinte, galon, sorte):
    """Tente à deux pans, ouverture vers +z."""
    m = Modele(seed)
    l, h, lon = 0.27, 0.42, 0.62
    z0, z1 = lon / 2, -lon / 2
    tertre(m, 0.40, 0.008, 14)
    for s in (1, -1):
        def pan_(u, v, s=s):
            z = z0 + (z1 - z0) * (u if s > 0 else 1 - u)
            creux = 0.035 * np.sin(v * np.pi)
            affaisse = 0.022 * np.sin((z - z1) / lon * np.pi) * (1 - v)
            return v3(s * (l * v + 0.012 - creux), h * (1 - v) - affaisse + 0.012 * v, z)
        etoffe(m, pan_, 4, 4, teinte)

        def bande(u, v, s=s):
            return pan_(u, 0.86 + v * 0.14, s) + v3(s * 0.006, 0.006, 0)
        etoffe(m, bande, 4, 1, galon)
        # Rabat ouvert.
        for k in range(1):
            q = [v3(0, h - 0.012, z0 + 0.004), v3(s * 0.05, h * 0.52, z0 + 0.05), v3(s * l * 0.62, 0.02, z0 + 0.10), v3(s * l, 0.012, z0 + 0.004)]
            for f in (1, -1):
                m.poly(q[::f], "tissu", np.array(teinte) * 0.95)
        for z in (z0 - 0.02, 0.0, z1 + 0.02):
            corde(m, (s * l * 0.62, h * 0.38, z), (s * (l + 0.13), 0.012, z), 0.0045)
            m.rondin((s * (l + 0.13), -0.01, z), (s * (l + 0.145), 0.05, z), 0.009, 4, BOIS)
    # Fond.
    for f in (1, -1):
        m.poly([v3(l, 0.012, z1), v3(-l, 0.012, z1), v3(0, h - 0.01, z1)][::f], "tissu", np.array(teinte) * 0.9)
    for z in (z0 + 0.012, z1 - 0.012):
        m.rondin((0, 0, z), (0, h + 0.07, z), 0.012, 5, BOIS_SOMBRE)
    m.rondin((0, h + 0.004, z0 + 0.03), (0, h + 0.004, z1 - 0.03), 0.011, 5, BOIS_SOMBRE)
    m.boite((0, 0.012, 0.0), (l * 1.5, 0.012, lon * 0.9), "tissu", (0.55, 0.42, 0.32), rot=tourner("y", 0.05))
    if sorte == "tenebres":
        crane(m, (0, h + 0.09, z0 + 0.012), 0.032)
    else:
        m.boule((0, h + 0.08, z0 + 0.012), 0.018, "fer", OR, 0)
    return m


def tente():
    return _tente(321, CREME, BLEU, "royaume")


def tente_bleue():
    return _tente(322, (0.42, 0.50, 0.86), CREME, "royaume")


def tente_sombre():
    return _tente(323, (0.50, 0.17, 0.15), (0.24, 0.22, 0.23), "tenebres")


def _pavillon(seed, t1, t2, sorte):
    """Pavillon rond à toit pointu et rayures."""
    m = Modele(seed)
    n, r, h, ht = 12, 0.33, 0.30, 0.68
    tertre(m, 0.42, 0.008, 14)
    a = np.arange(n + 1) * 2 * np.pi / n + np.pi / n
    p = lambda t, rr, y: v3(np.sin(t) * rr, y, np.cos(t) * rr)  # noqa: E731
    for k in range(n):
        t = t1 if k % 2 else t2
        for f in (1, -1):
            if k != n - 1:
                m.poly([p(a[k], r * 1.03, 0.0), p(a[k + 1], r * 1.03, 0.0), p(a[k + 1], r, h), p(a[k], r, h)][::f], "tissu", np.array(t) * (1 if f > 0 else 0.8))
            m.poly([p(a[k], r * 1.12, h - 0.02), p(a[k + 1], r * 1.12, h - 0.02), p(a[k + 1], r * 0.42, h + 0.18), p(a[k], r * 0.42, h + 0.18)][::f], "tissu",
                   np.array(t) * (1 if f > 0 else 0.8))
            m.poly([p(a[k], r * 0.42, h + 0.18), p(a[k + 1], r * 0.42, h + 0.18), v3(0, ht, 0)][::f], "tissu", np.array(t) * (1 if f > 0 else 0.8))
            c = p((a[k] + a[k + 1]) / 2, r * 1.13, h - 0.085)
            m.poly([p(a[k], r * 1.125, h - 0.02), c, p(a[k + 1], r * 1.125, h - 0.02)][::f], "tissu", t, lueur=np.array([0, -0.02, 0]))
        if k % 2 == 0:
            e = p(a[k], r + 0.21, 0.0)
            corde(m, p(a[k], r * 1.12, h - 0.02), e, 0.0045)
            m.rondin(e - v3(0, 0.01, 0), e + v3(0, 0.045, 0), 0.008, 4, BOIS)
    for s in (-1, 1):
        q = [p(a[-1] if s < 0 else a[-2], r, h), v3(s * 0.02 + (0.0), h, r * 1.0), v3(s * 0.13, 0.0, r * 1.22), p(a[-1] if s < 0 else a[-2], r * 1.03, 0.0)]
        for f in (1, -1):
            m.poly(q[::f], "tissu", np.array(t2) * 0.96)
    drapeau(m, (0, ht - 0.04, 0), 0.26, 0.20, 0.12, SANG if sorte == "tenebres" else BLEU)
    return m


def pavillon():
    return _pavillon(324, BLEU, CREME, "royaume")


def pavillon_rouge():
    return _pavillon(325, ROUGE, CREME, "royaume")


def pavillon_sombre():
    return _pavillon(326, (0.50, 0.15, 0.14), (0.26, 0.24, 0.26), "tenebres")


# -- Campement -------------------------------------------------------------------------------------


def etendard_tenebres():
    m = Modele(331)
    etendard(m, (0, 0, 0), 0.86, 0.24, 0.46)
    crane(m, (0, 0.88, 0.0), 0.042)
    for k in range(5):
        m.boule((m.hasard(-0.06, 0.06), 0.015, m.hasard(-0.06, 0.06)), 0.03, "roc", m.nuance((0.7, 0.68, 0.7)), 0, 0.2)
    return m


def etendard_royaume():
    m = Modele(332)
    etendard(m, (0, 0, 0), 0.86, 0.24, 0.46, BLEU, "royaume", bord=OR)
    m.boule((0, 0.88, 0), 0.024, "fer", OR, 1)
    for k in range(5):
        m.boule((m.hasard(-0.06, 0.06), 0.015, m.hasard(-0.06, 0.06)), 0.03, "roc", m.nuance(PIERRE), 0, 0.2)
    return m


def fanion_royaume():
    m = Modele(333)
    drapeau(m, (0, 0, 0), 0.72, 0.28, 0.17, BLEU, 0.014)
    return m


def pieux():
    """Pieux inclinés et crânes, à l'entrée du camp des Ténèbres."""
    m = Modele(335)
    for k in range(6):
        x = -0.40 + k * 0.16
        m.rondin((x, 0, 0.05), (x + m.hasard(-0.03, 0.03), m.hasard(0.24, 0.32), 0.18), 0.022, 5, m.nuance(BOIS_SOMBRE, 0.12), pointe=0.07)
        m.rondin((x + 0.07, 0, -0.03), (x + 0.07 + m.hasard(-0.02, 0.02), m.hasard(0.20, 0.27), 0.08), 0.020, 5, m.nuance(BOIS_SOMBRE, 0.12), pointe=0.07)
    m.rondin((-0.46, 0.10, 0.09), (0.46, 0.12, 0.09), 0.016, 5, BOIS_SOMBRE)
    for x in (-0.28, 0.24):
        m.rondin((x, 0, -0.06), (x, 0.40, -0.06), 0.012, 5, BOIS_SOMBRE)
        crane(m, (x, 0.42, -0.055), 0.042)
    return m


def ratelier():
    """Râtelier de lances, d'épées et de boucliers."""
    m = Modele(336)
    for s in (-1, 1):
        m.rondin((s * 0.27, 0, 0.07), (s * 0.27, 0.30, 0), 0.014, 5, BOIS_SOMBRE)
        m.rondin((s * 0.27, 0, -0.09), (s * 0.27, 0.30, 0), 0.014, 5, BOIS_SOMBRE)
    m.rondin((-0.30, 0.27, 0), (0.30, 0.27, 0), 0.014, 5, BOIS)
    for k in range(5):
        x = -0.21 + k * 0.095
        m.rondin((x, 0.0, 0.10), (x, 0.50, -0.05), 0.008, 5, BOIS)
        m.tube([(x, 0.50, -0.05), (x, 0.53, -0.059), (x, 0.60, -0.08)], [0.010, 0.020, 0.0], 4, "fer", (1.0, 1.02, 1.08), lisse=False)
    bouclier(m, (-0.10, 0.12, 0.085), (0, 0.3, 1), 0.075)
    bouclier(m, (0.13, 0.12, 0.085), (0, 0.3, 1), 0.075, ROUGE, CREME)
    return m


def munitions():
    m = Modele(337)
    boulets(m, (-0.12, 0, 0), 0.06, 3, "roc", (1, 0.97, 0.92))
    caisse(m, (0.20, 0, -0.03), 0.16, 0.13, 0.2)
    tonneau(m, (0.18, 0, 0.17), 0.06, 0.14)
    return m


def camp_armes():
    """Table de guerre : cartes, lanterne et tabourets."""
    m = Modele(338)
    m.boite((0, 0.17, 0), (0.44, 0.022, 0.26), "planches", BOIS, sens="x")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.rondin((sx * 0.19, 0, sz * 0.10), (sx * 0.18, 0.165, sz * 0.09), 0.013, 5, BOIS_SOMBRE)
    m.boite((-0.03, 0.184, 0.01), (0.24, 0.006, 0.17), "tissu", (1.08, 0.98, 0.76), rot=tourner("y", 0.12))
    m.boite((-0.05, 0.189, 0.01), (0.10, 0.004, 0.012), "uni", ROUGE, rot=tourner("y", 0.7))
    m.boite((0.17, 0.205, -0.06), (0.035, 0.05, 0.035), "uni", (1.2, 0.8, 0.35), lueur=0.95)
    m.boite((0.17, 0.236, -0.06), (0.05, 0.014, 0.05), "fer", FER_NOIR)
    for x, z in ((-0.30, 0.05), (0.31, 0.10), (0.05, 0.25)):
        m.tube([(x, 0.10, z), (x, 0.12, z)], [0.055, 0.055], 8, "planches", BOIS, lisse=False)
        for k in range(3):
            a = k * 2.1
            m.rondin((x + np.cos(a) * 0.05, 0, z + np.sin(a) * 0.05), (x + np.cos(a) * 0.03, 0.10, z + np.sin(a) * 0.03), 0.009, 4, BOIS_SOMBRE)
    return m


MODELES = {f.__name__: f for f in (belier, tour_siege, tour_vorgrim, entrave_glace, entrave_gravats, catapulte, trebuchet, baliste, epave_catapulte, epave_belier, epave_tour, tente, tente_bleue,
                                   tente_sombre, pavillon, pavillon_rouge, pavillon_sombre, etendard_tenebres, etendard_royaume, fanion_royaume,
                                   pieux, ratelier, munitions, camp_armes)}

if __name__ == "__main__":
    # La neige ne tient pas sur les engins qui avancent avec l'armée.
    fabriquer(MODELES, "decor", abrites=("belier", "tour_siege", "tour_vorgrim"))
