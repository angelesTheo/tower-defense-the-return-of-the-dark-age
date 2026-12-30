"""Pièces de construction communes aux tours, au château, aux villages et aux machines de guerre.

Chaque fonction ajoute des polygones à un Modele (voir forge.py). Dimensions en mètres :
une case du jeu mesure 1 m, un personnage 0,45 m.
"""
import numpy as np

from forge import ECHELLE, Modele, base_vers, tourner, v3

# Teintes (elles multiplient la couleur peinte de la matière).
BOIS = (1.0, 1.0, 1.0)
BOIS_SOMBRE = (0.72, 0.69, 0.67)
BOIS_GRIS = (0.80, 0.82, 0.84)
PIERRE = (1.0, 1.0, 1.0)
PIERRE_CLAIRE = (1.14, 1.13, 1.10)
ARDOISE = (0.80, 1.04, 1.40)
BLEU = (0.33, 0.38, 0.84)
BLEU_NUIT = (0.22, 0.26, 0.56)
OR = (1.16, 0.80, 0.30)
CREME = (1.10, 1.03, 0.88)
ROUGE = (0.80, 0.22, 0.16)
SANG = (0.46, 0.11, 0.11)
NOIR = (0.20, 0.19, 0.21)
OS = (1.08, 1.02, 0.86)
FER = (0.62, 0.64, 0.70)
FER_NOIR = (0.36, 0.37, 0.42)
BRONZE = (1.10, 0.82, 0.46)
VERT_POISON = (0.50, 1.18, 0.24)
MAGIE = (0.42, 0.86, 1.18)


def le_long(a, b, n, bords=False):
    """n points régulièrement espacés de a à b (au milieu de chaque intervalle, ou bords compris)."""
    a, b = np.array(a, float), np.array(b, float)
    if bords:
        return [a + (b - a) * k / max(1, n - 1) for k in range(n)]
    return [a + (b - a) * (k + 0.5) / n for k in range(n)]


def cap(a, b):
    """Rotation autour de y qui amène l'axe x sur la direction a -> b."""
    d = np.array(b, float) - np.array(a, float)
    return tourner("y", np.arctan2(-d[2], d[0]))


# -- Bois ----------------------------------------------------------------------


def palissade(m, a, b, h=0.3, r=0.045, teinte=BOIS, y=0.0, traverse=0.62, jeu=0.025, pointe=0.07, dehors=1):
    """Rang de rondins taillés en pointe, tenus par une traverse. a et b : (x, z)."""
    a, b = v3(a[0], y, a[1]), v3(b[0], y, b[1])
    lon = np.linalg.norm(b - a)
    n = max(1, round(lon / (2 * r * 0.98)))
    cote = np.cross((b - a) / lon, v3(0, 1, 0)) * dehors
    for p in le_long(a, b, n):
        q = p + v3(m.hasard(-0.004, 0.004), h + m.hasard(-jeu, jeu), m.hasard(-0.004, 0.004))
        m.rondin(p, q, r * m.hasard(0.94, 1.06), 6, m.nuance(teinte, 0.13), pointe=pointe, r2=r * 0.96)
    if traverse:
        d = v3(0, h * traverse, 0) + cote * (r + 0.006)
        ext = (b - a) / lon * 0.012
        m.rondin(a + d - ext, b + d + ext, 0.017, 5, m.nuance(np.array(teinte) * 0.84), r2=0.016)


def plancher(m, centre, taille, n, ep=0.032, sens="x", teinte=BOIS, debord=0.015):
    """Tablier de planches jointives. taille : (x, z) ; sens : direction des planches."""
    cx, cy, cz = centre
    lx, lz = taille
    w = (lz if sens == "x" else lx) / n
    for k in range(n):
        d = -(n - 1) / 2 * w + k * w
        e = m.hasard(-debord, debord)
        lon = (lx if sens == "x" else lz) + m.hasard(-debord, debord)
        t = m.nuance(teinte, 0.12)
        y = cy + m.hasard(-0.003, 0.003)
        if sens == "x":
            m.boite((cx + e / 2, y, cz + d), (lon, ep, w * 0.94), "planches", t, sens="x", bouts="bout")
        else:
            m.boite((cx + d, y, cz + e / 2), (w * 0.94, ep, lon), "planches", t, sens="z", bouts="bout")


def bardage(m, a, b, y0, y1, w=0.075, ep=0.028, teinte=BOIS, jeu=0.012):
    """Mur de planches verticales inégales le long de a -> b (x, z)."""
    a, b = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
    lon = np.linalg.norm(b - a)
    n = max(1, round(lon / w))
    r = cap(a, b)
    larg = m.r.uniform(0.75, 1.25, n)
    larg = larg / larg.sum() * lon
    x = 0.0
    for k in range(n):
        p = a + (b - a) * (x + larg[k] / 2) / lon
        x += larg[k]
        h0, h1 = y0 + m.hasard(-jeu, jeu) * 0.5, y1 + m.hasard(-jeu, jeu)
        dep = r @ v3(0, 0, m.hasard(-0.004, 0.006))
        m.boite(p + dep + v3(0, (h0 + h1) / 2, 0), (larg[k] * 0.95, h1 - h0, ep), "planches", m.nuance(teinte, 0.16), rot=r,
                sens="y")


def poutre(m, a, b, ep=0.05, larg=None, teinte=BOIS_SOMBRE, mat="rondin", roulis=0.0):
    """Poutre équarrie de a vers b."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    base = base_vers(d)
    if roulis:
        base = base @ tourner("y", roulis)
    m.boite((a + b) / 2, (ep, np.linalg.norm(d), larg or ep), mat, m.nuance(teinte, 0.07), rot=base, sens="y", bouts="bout",
            biseau=min(ep, larg or ep) * 0.16)


def echelle(m, bas, haut, larg=0.13, n=6, teinte=BOIS):
    """Échelle posée de bas vers haut."""
    bas, haut = np.array(bas, float), np.array(haut, float)
    d = haut - bas
    c = np.cross(d, v3(0, 1, 0))
    c = v3(1, 0, 0) if np.linalg.norm(c) < 1e-6 else c / np.linalg.norm(c)
    for s in (-1, 1):
        m.rondin(bas + c * s * larg / 2, haut + c * s * larg / 2 + d / np.linalg.norm(d) * 0.05, 0.014, 5, m.nuance(teinte))
    for k in range(n):
        p = bas + d * (k + 0.6) / n
        m.rondin(p - c * larg * 0.62, p + c * larg * 0.62, 0.010, 5, m.nuance(teinte, 0.12))


# -- Pierre ----------------------------------------------------------------------


def chainage(m, x, z, y0, y1, sx, sz, h=0.085, saillie=0.012, mat="pierre", teinte=PIERRE_CLAIRE, grand=0.125, petit=0.075):
    """Pierres d'angle alternées. (x, z) : arête du mur ; sx, sz : côtés extérieurs (+1 ou -1)."""
    n = max(1, round((y1 - y0) / h))
    hh = (y1 - y0) / n
    for k in range(n):
        lx, lz = (grand, petit) if k % 2 else (petit, grand)
        c = v3(x + sx * (saillie - lx / 2), y0 + (k + 0.5) * hh, z + sz * (saillie - lz / 2))
        m.boite(c, (lx, hh * 0.93, lz), mat, m.nuance(teinte, 0.10), biseau=0.008, dec=m.r.uniform(0, 1, 2))


def tour_carree(m, centre, cote, y0, y1, mat="pierre", teinte=PIERRE, fruit=0.0, angles=True, dessus="dalle", cote_z=None):
    """Corps de tour maçonné : quatre murs, pierres d'angle, dessus dallé."""
    x, z = centre
    cz = cote_z or cote
    m.boite((x, (y0 + y1) / 2, z), (cote, y1 - y0, cz), mat, teinte, dec=(0, 0), evase=fruit, faces="abcd")
    m.boite((x, y1 - 0.01, z), (cote * 0.99, 0.02, cz * 0.99), dessus, teinte, faces="e")
    if angles and not fruit:
        for sx in (-1, 1):
            for sz in (-1, 1):
                chainage(m, x + sx * cote / 2, z + sz * cz / 2, y0, y1, sx, sz)


def creneaux(m, a, b, y, n, larg=0.10, haut=0.115, ep=0.085, muret=0.05, mat="pierre", teinte=PIERRE, coin=True):
    """Parapet à merlons de a vers b (x, z), à la hauteur y."""
    a, b = v3(a[0], y, a[1]), v3(b[0], y, b[1])
    r = cap(a, b)
    lon = np.linalg.norm(b - a)
    if muret:
        m.boite((a + b) / 2 + v3(0, muret / 2, 0), (lon, muret, ep), mat, teinte, rot=r)
    for p in le_long(a, b, n, bords=True) if coin else le_long(a, b, n):
        t = m.nuance(teinte, 0.08)
        m.boite(p + v3(0, muret + haut / 2, 0), (larg, haut, ep * 1.02), mat, t, rot=r, dec=m.r.uniform(0, 1, 2))
        m.boite(p + v3(0, muret + haut + 0.012, 0), (larg + 0.022, 0.026, ep + 0.024), "uni",
                m.nuance((0.86, 0.80, 0.69), 0.05), rot=r, biseau=0.007)


def moellons(m, a, b, y0, h, ep, teinte=PIERRE, taille=0.12, mat="roc"):
    """Rang de grosses pierres posées une à une (soubassement, muret)."""
    a, b = v3(a[0], y0, a[1]), v3(b[0], y0, b[1])
    lon = np.linalg.norm(b - a)
    r = cap(a, b)
    n = max(1, round(lon / taille))
    larg = m.r.uniform(0.8, 1.2, n)
    larg = larg / larg.sum() * lon
    x = 0.0
    for k in range(n):
        p = a + (b - a) * (x + larg[k] / 2) / lon
        x += larg[k]
        hh = h * m.hasard(0.86, 1.1)
        m.boite(p + v3(0, hh / 2, 0), (larg[k] * 0.97, hh, ep * m.hasard(0.88, 1.08)), mat, m.nuance(teinte, 0.13), rot=r,
                biseau=min(0.02, hh * 0.25), jeu=0.006)


def archere(m, centre, vers, h=0.15):
    """Fente de tir sombre. vers : angle autour de y (0 = face à +z)."""
    r = tourner("y", vers)
    c = np.array(centre, float)
    for (dx, dy, w, hh) in ((0, 0, 0.026, h), (0, 0, 0.075, 0.026)):
        q = np.array([(dx - w / 2, dy - hh / 2, 0.004), (dx + w / 2, dy - hh / 2, 0.004), (dx + w / 2, dy + hh / 2, 0.004),
                      (dx - w / 2, dy + hh / 2, 0.004)])
        m.poly(q @ r.T + c, "uni", (0.13, 0.12, 0.13))


# -- Toits -------------------------------------------------------------------------


def pan(m, bas0, bas1, haut1, haut0, mat, teinte, ep):
    """Pan de toit épais : quatre coins (bas gauche, bas droit, haut droit, haut gauche)."""
    q = [np.array(p, float) for p in (bas0, bas1, haut1, haut0)]
    triangle = np.linalg.norm(q[2] - q[3]) < 1e-6
    n = np.cross(q[1] - q[0], q[2] - q[0])
    n = n / np.linalg.norm(n)
    monte = q[3] + q[2] - q[0] - q[1]
    face = q[:3] if triangle else q
    m.poly(face, mat, teinte, v=monte, dec=(m.hasard(), 0.0))
    dessous = [p - n * ep for p in face]
    m.poly(dessous[::-1], "planches", BOIS_SOMBRE, v=monte)
    # Tranche basse et tranches latérales.
    m.poly([dessous[0], dessous[1], face[1], face[0]], mat, np.array(teinte) * 0.8, v=v3(0, 1, 0))
    for i, j in (((1, 2),) if triangle else ((1, 2), (3, 0))):
        m.poly([dessous[i], dessous[j], face[j], face[i]], mat, np.array(teinte) * 0.85, v=monte)
    return n


def rang(m, a, b, n_pan, mat, teinte, taille=0.065, ep=0.018, avance=0.03):
    """Rang de bardeaux en relief le long d'un bord de toit a -> b ; n_pan : normale du pan."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    lon = np.linalg.norm(d)
    if lon < 0.05:
        return
    d /= lon
    n = max(1, round(lon / taille))
    desc = np.cross(d, n_pan)
    if desc[1] > 0:
        desc = -desc
    rot = np.stack([d, n_pan, np.cross(d, n_pan)], 1)
    for k in range(n):
        larg = lon / n
        av = avance * m.hasard(0.5, 1.3)
        c = a + d * (k + 0.5) * larg + desc * (av / 2 - 0.03) + np.array(n_pan) * (ep * 0.3 + m.hasard(0, 0.005))
        m.boite(c, (larg * 0.93, ep, av + 0.06), mat, m.nuance(teinte, 0.16), rot=rot, sens="z", dec=m.r.uniform(0, 1, 2))


def _faitage(t, p0, p1, mat, teinte, larg=0.085):
    n = max(2, round(np.linalg.norm(np.array(p1) - np.array(p0)) / 0.11))
    lon = np.linalg.norm(np.array(p1) - np.array(p0)) / n
    for p in le_long(p0, p1, n):
        t.boite(p, (lon * 0.96, 0.035, larg), mat, t.nuance(np.array(teinte) * 0.88, 0.1), biseau=0.012)


def toit(m, centre, lon, larg, h, mat="bardeau", teinte=(1, 1, 1), ep=0.04, debord=0.07, axe="x", pignon=None, rangs=True):
    """Toit à deux pans. centre : milieu du bas du toit (sur les murs) ; axe : direction du faîte.
    pignon : matière des triangles sous le toit (None = ouvert)."""
    t = Modele(int(m.r.integers(1 << 30)))
    pente = h / (larg / 2)
    y0 = -debord * pente
    x = lon / 2 + debord * 0.9
    z = larg / 2 + debord
    for s in (1, -1):
        bas0, bas1 = v3(-x * s, y0, z * s), v3(x * s, y0, z * s)
        haut1, haut0 = v3(x * s, h, 0), v3(-x * s, h, 0)
        n = pan(t, bas0, bas1, haut1, haut0, mat, teinte, ep)
        if rangs:
            rang(t, bas0, bas1, n, mat, teinte)
            rang(t, (bas0 + haut0) / 2, (bas1 + haut1) / 2, n, mat, teinte, avance=0.02)
    if pignon:
        for s in (1, -1):
            t.poly([v3(s * lon / 2, 0, larg / 2 * s), v3(s * lon / 2, 0, -larg / 2 * s), v3(s * lon / 2, h * 0.98, 0)],
                   pignon, (1, 1, 1))
            for c in (1, -1):
                poutre(t, (s * (lon / 2 + 0.008), 0.0, c * larg / 2), (s * (lon / 2 + 0.008), h - 0.02, 0), 0.035)
    _faitage(t, (-x, h + 0.004, 0), (x, h + 0.004, 0), mat, teinte)
    m.ajouter(t, centre, tourner("y", 0 if axe == "x" else np.pi / 2))


def toit_croupe(m, centre, lon, larg, h, faite=None, mat="bardeau", teinte=(1, 1, 1), ep=0.04, debord=0.07, axe="x",
                rangs=True, epi=False):
    """Toit à quatre pans ; faite : longueur du faîte (0 = pyramide)."""
    t = Modele(int(m.r.integers(1 << 30)))
    f = max(0.0, lon - larg) / 2 if faite is None else faite / 2
    pente = h / (larg / 2)
    y0 = -debord * pente
    x, z = lon / 2 + debord, larg / 2 + debord
    g, d = v3(-f, h, 0), v3(f, h, 0)
    coins = [v3(-x, y0, z), v3(x, y0, z), v3(x, y0, -z), v3(-x, y0, -z)]
    pans = [(coins[0], coins[1], d, g), (coins[1], coins[2], d, d), (coins[2], coins[3], g, d), (coins[3], coins[0], g, g)]
    for p in pans:
        n = pan(t, *p, mat, teinte, ep)
        if rangs:
            rang(t, p[0], p[1], n, mat, teinte)
            rang(t, p[0] * 0.55 + p[3] * 0.45, p[1] * 0.55 + p[2] * 0.45, n, mat, teinte, avance=0.02)
    for c, s in zip(coins, (g, d, d, g)):
        lo = np.linalg.norm(s - c)
        k = max(2, round(lo / 0.10))
        b = base_vers(s - c)
        for p in le_long(c + v3(0, 0.012, 0), s + v3(0, 0.012, 0), k):
            t.boite(p, (0.05, lo / k * 0.97, 0.03), mat, t.nuance(np.array(teinte) * 0.86, 0.1), rot=b, sens="y")
    if f > 0.02:
        _faitage(t, g + v3(0, 0.01, 0), d + v3(0, 0.01, 0), mat, teinte, 0.08)
    if epi:
        t.rondin((0, h - 0.02, 0), (0, h + 0.13, 0), 0.012, 5, FER, mat="fer")
        t.boule((0, h + 0.08, 0), 0.026, "fer", OR, 1)
    m.ajouter(t, centre, tourner("y", 0 if axe == "x" else np.pi / 2))


def toit_chaume(m, centre, lon, larg, h, ep=0.085, debord=0.09, axe="x", teinte=(1, 1, 1), pignon="torchis"):
    """Toit de chaume épais, arrondi au faîte, aux bords inégaux."""
    t = Modele(int(m.r.integers(1 << 30)))
    pente = h / (larg / 2)
    z = larg / 2 + debord
    y0 = -debord * pente
    x = lon / 2 + debord * 0.9
    nz, ny = np.array([pente, 1.0]) / np.hypot(pente, 1.0)
    e = np.array([nz, ny]) * ep
    # Contour (z, y) : dessous du bord droit, dessus, faîte, bord gauche, puis sous-face.
    c = [(z, y0), (z + e[0], y0 + e[1] * 0.8), (larg * 0.27 + e[0], h - larg * 0.27 * pente + e[1]), (larg * 0.09, h + ep * 1.05),
         (-larg * 0.09, h + ep * 1.05), (-larg * 0.27 - e[0], h - larg * 0.27 * pente + e[1]), (-z - e[0], y0 + e[1] * 0.8),
         (-z, y0), (0, h - ep * 0.2)]
    n = 5
    ancres = np.linspace(-x, x, n + 1)
    creux = -0.018 * np.cos(np.linspace(-np.pi / 2, np.pi / 2, n + 1))
    dec = t.r.uniform(0, 1, 2)
    ec = ECHELLE["chaume"]
    per = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(c, -1, 0) - np.array(c), axis=1))]) / ec
    jeu = t.r.uniform(-0.012, 0.012, (n + 1, len(c), 2))

    def pt(i, k):
        return v3(ancres[i], c[k][1] + creux[i] + jeu[i, k, 1], c[k][0] + jeu[i, k, 0])

    for i in range(n):
        for k in range(len(c)):
            k2 = (k + 1) % len(c)
            # Le contour monte puis redescend : la paille pointe toujours vers le bas.
            s = -1 if k < 4 else 1
            u0, u1 = ancres[i] / ec + dec[0], ancres[i + 1] / ec + dec[0]
            q = [pt(i, k), pt(i + 1, k), pt(i + 1, k2), pt(i, k2)]
            uv = [(u0, per[k] * s), (u1, per[k] * s), (u1, per[k + 1] * s), (u0, per[k + 1] * s)]
            t.poly(q, "chaume", t.nuance(teinte, 0.04), uv=uv)
    for i, s in ((0, -1), (n, 1)):
        o = v3(ancres[i], h * 0.55, 0)
        for k in range(len(c) - 2):
            t.poly([o, pt(i, k), pt(i, k + 1)][::-s], "chaume", np.array(teinte) * 0.9)
    # Franges de paille au bord, liens de bois croisés sur le faîte.
    for s in (1, -1):
        for p in le_long((-x, y0, (z + e[0] * 0.5) * s), (x, y0, (z + e[0] * 0.5) * s), max(3, round(2 * x / 0.06))):
            hh = t.hasard(0.03, 0.065)
            t.boite(p + v3(0, 0.012 - hh / 2 + e[1] * 0.4, 0), (0.05, hh, 0.045), "chaume", t.nuance(np.array(teinte) * 0.94, 0.1), sens="y")
        t.rondin((-x * 0.98, h + ep * 0.62, larg * 0.17 * s), (x * 0.98, h + ep * 0.62, larg * 0.17 * s), 0.013, 5, BOIS_SOMBRE)
    for p in le_long((-x * 0.92, h + ep * 1.05, 0), (x * 0.92, h + ep * 1.05, 0), max(3, round(2 * x / 0.14)), True):
        for s in (1, -1):
            t.rondin(p + v3(0.03 * s, 0.022, 0.0), p + v3(-0.03 * s, -ep * 0.5, larg * 0.21 * s), 0.011, 5, BOIS)
    if pignon:
        for s in (1, -1):
            t.poly([v3(s * lon / 2, 0, larg / 2 * s), v3(s * lon / 2, 0, -larg / 2 * s), v3(s * lon / 2, h, 0)], pignon, (1, 1, 1))
    m.ajouter(t, centre, tourner("y", 0 if axe == "x" else np.pi / 2))


# -- Ouvertures et façades ------------------------------------------------------------


def fenetre(l=0.10, h=0.13, allumee=True, volets=True, arc=False, seed=1, vitre=None):
    """Fenêtre vue de face (z vers l'extérieur), posée sur son appui."""
    f = Modele(seed)
    lueur = 0.9 if allumee else 0.0
    if vitre is None:
        vitre = (1.15, 0.72, 0.28) if allumee else (0.24, 0.27, 0.33)
    f.boite((0, h / 2, 0.0), (l, h, 0.012), "uni", vitre, lueur=lueur)
    if arc:
        f.poly([v3(-l / 2, h, 0.006), v3(l / 2, h, 0.006), v3(0, h + l * 0.7, 0.006)], "uni", vitre, lueur=lueur)
    f.boite((0, h / 2, 0.008), (0.012, h, 0.012), "rondin", BOIS_SOMBRE, sens="y")
    f.boite((0, h * 0.55, 0.008), (l, 0.012, 0.012), "rondin", BOIS_SOMBRE, sens="x")
    if arc:
        for s in (-1, 1):
            f.boite((s * (l / 2 + 0.014), h / 2, 0.006), (0.03, h, 0.036), "pierre", PIERRE_CLAIRE)
            poutre(f, (s * (l / 2 + 0.014), h - 0.01, 0.006), (0, h + l * 0.78, 0.006), 0.03, 0.036, PIERRE_CLAIRE, "pierre")
        f.boite((0, -0.012, 0.012), (l + 0.07, 0.026, 0.05), "pierre", PIERRE_CLAIRE)
        return f
    for s in (-1, 1):
        f.boite((s * (l / 2 + 0.008), h / 2, 0.008), (0.022, h + 0.03, 0.03), "rondin", BOIS_SOMBRE, sens="y")
        if volets:
            r = tourner("y", s * 0.35)
            f.boite((s * (l * 0.78 + 0.02), h / 2, 0.022), (l * 0.5, h, 0.014), "planches", (0.86, 0.80, 0.74), rot=r, sens="y")
    f.boite((0, h + 0.008, 0.01), (l + 0.06, 0.024, 0.036), "rondin", BOIS_SOMBRE, sens="x")
    f.boite((0, -0.008, 0.014), (l + 0.05, 0.022, 0.046), "rondin", BOIS_SOMBRE, sens="x")
    return f


def porte(l=0.17, h=0.27, arc=True, cadre="pierre", teinte=(0.92, 0.86, 0.80), seed=1):
    """Porte de planches ferrées vue de face, posée au sol."""
    p = Modele(seed)
    r = l / 2
    n = 4
    for k in range(n):
        x = -r + (k + 0.5) * l / n
        hh = h + (np.sqrt(max(0, r * r - x * x)) * 0.85 if arc else 0)
        p.boite((x, hh / 2, 0.0), (l / n * 0.93, hh, 0.03), "planches", p.nuance(teinte, 0.12), sens="y")
    for y in (0.22 * h, 0.78 * h):
        p.boite((0, y, 0.018), (l * 0.94, 0.022, 0.01), "fer", FER_NOIR)
    p.boule((l * 0.3, h * 0.5, 0.026), 0.012, "fer", FER, 0)
    tc = PIERRE_CLAIRE if cadre == "pierre" else BOIS_SOMBRE
    for s in (-1, 1):
        if cadre == "pierre":
            for k in range(3):
                p.boite((s * (r + 0.022), h * (k + 0.5) / 3, 0.006), (0.05 + 0.014 * (k % 2), h / 3 * 0.94, 0.05), cadre, p.nuance(tc),
                        biseau=0.006, dec=p.r.uniform(0, 1, 2))
        else:
            p.boite((s * (r + 0.016), h / 2, 0.006), (0.036, h, 0.05), "rondin", tc, sens="y")
    if arc:
        ang = np.linspace(0, np.pi, 6)
        for a0, a1 in zip(ang[:-1], ang[1:]):
            a = (a0 + a1) / 2
            c = v3(np.cos(a) * (r + 0.02), h + np.sin(a) * (r + 0.02) * 0.9, 0.006)
            p.boite(c, (0.048, (r + 0.03) * np.pi / 5 * 0.95, 0.05), cadre if cadre == "pierre" else "rondin", p.nuance(tc),
                    rot=tourner("z", a), biseau=0.006, dec=p.r.uniform(0, 1, 2))
    else:
        p.boite((0, h + 0.018, 0.008), (l + 0.08, 0.04, 0.056), "rondin" if cadre != "pierre" else "pierre", tc, sens="x")
    return p


def colombage(m, a, b, y0, y1, poteaux=3, croix=True, ep=0.032, mat="torchis", teinte=(1, 1, 1), bois=BOIS_SOMBRE, vides=()):
    """Mur de torchis entre poutres le long de a -> b (x, z), vu de l'extérieur."""
    a3, b3 = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
    d = (b3 - a3) / np.linalg.norm(b3 - a3)
    n = np.cross(d, v3(0, 1, 0))
    m.poly([a3 + v3(0, y0, 0), b3 + v3(0, y0, 0), b3 + v3(0, y1, 0), a3 + v3(0, y1, 0)], mat, teinte)
    o = n * 0.006
    xs = le_long(a3, b3, poteaux, True)
    for y in (y0 + ep / 2, y1 - ep / 2):
        poutre(m, a3 + o + v3(0, y, 0), b3 + o + v3(0, y, 0), ep, teinte=bois)
    for p in xs:
        poutre(m, p + o + v3(0, y0, 0), p + o + v3(0, y1, 0), ep, teinte=bois)
    for k in range(poteaux - 1 if croix else 0):
        if k in vides:
            continue
        p, q = xs[k] + o * 0.6, xs[k + 1] + o * 0.6
        bas, haut = v3(0, y0 + ep, 0), v3(0, y1 - ep, 0)
        poutre(m, p + (bas if k % 2 == 0 else haut), q + (haut if k % 2 == 0 else bas), ep * 0.75, teinte=bois)


def cheminee(m, x, z, y0, y1, cote=0.13, mat="moellon"):
    m.boite((x, (y0 + y1) / 2, z), (cote, y1 - y0, cote), mat, (0.95, 0.93, 0.9))
    m.boite((x, y1 + 0.012, z), (cote + 0.035, 0.035, cote + 0.035), "pierre", PIERRE, biseau=0.008)
    m.boite((x, y1 + 0.032, z), (cote * 0.6, 0.008, cote * 0.6), "uni", (0.12, 0.11, 0.11))


# -- Feu, étoffes et petits objets --------------------------------------------------------


def flamme(m, p, h=0.12, teintes=((1.25, 0.52, 0.10), (1.25, 0.92, 0.30)), lueur=2.4, n=3):
    """Flammes facettées, claires au cœur. La matière les fait vaciller (lueur > 1)."""
    p = np.array(p, float)
    for k in range(n):
        a = k * 2 * np.pi / n + 0.5
        d = v3(np.cos(a), 0, np.sin(a)) * h * 0.17 * (n > 1)
        hh = h * (1.0 if k == 0 else m.hasard(0.55, 0.8))
        r = h * 0.2
        m.tube([p + d, p + d * 1.35 + v3(0, hh * 0.32, 0), p + d * 0.8 + v3(m.hasard(-0.1, 0.1) * h, hh, 0)], [r * 0.55, r, 0.0], 5, "uni",
               teintes[0], bouts=False, lisse=False, lueur=lueur)
    m.tube([p, p + v3(0, h * 0.22, 0), p + v3(0, h * 0.62, 0)], [h * 0.1, h * 0.17, 0.0], 5, "uni", teintes[1], bouts=False,
           lisse=False, lueur=lueur * 1.35)


def torche(m, p, vers=(0, 0, 1), h=0.14):
    """Torche fixée à un mur, penchée vers l'extérieur."""
    p, d = np.array(p, float), np.array(vers, float)
    bout = p + d * 0.06 + v3(0, h, 0)
    m.rondin(p, bout, 0.012, 5, BOIS_SOMBRE)
    m.boite(p + d * 0.018 + v3(0, h * 0.4, 0), (0.035, 0.02, 0.035), "fer", FER_NOIR)
    m.tube([bout - v3(0, 0.02, 0), bout + v3(0, 0.02, 0)], [0.016, 0.026], 6, "fer", FER_NOIR)
    flamme(m, bout + v3(0, 0.018, 0), 0.10)


def brasero(m, p, h=0.16, r=0.055, teintes=((1.25, 0.52, 0.10), (1.25, 0.92, 0.30))):
    """Panier de fer sur trois pieds, plein de braises."""
    p = np.array(p, float)
    for k in range(3):
        a = k * 2 * np.pi / 3 + 0.4
        d = v3(np.cos(a), 0, np.sin(a))
        m.rondin(p + d * r * 1.1, p + d * r * 0.5 + v3(0, h, 0), 0.009, 4, FER_NOIR, mat="fer")
    m.tube([p + v3(0, h * 0.72, 0), p + v3(0, h + 0.02, 0)], [r * 0.62, r], 7, "fer", FER_NOIR, lisse=False, mat_bout="uni")
    m.tube([p + v3(0, h + 0.012, 0), p + v3(0, h + 0.03, 0)], [r * 0.85, r * 0.5], 6, "uni", (1.2, 0.34, 0.08), lisse=False, lueur=1.6,
           mat_bout="uni")
    flamme(m, p + v3(0, h + 0.02, 0), 0.15, teintes)


def etoffe(m, f, nu, nv, teinte, mat="tissu", souple=None):
    """Étoffe : surface f(u, v) -> point, u et v de 0 à 1, visible des deux côtés.
    f doit tourner dans le sens antihoraire vu de face quand u va à droite et v vers le bas.
    souple(u, v) : flottement au vent (0 = tenu)."""
    e = ECHELLE[mat]
    long_u = np.linalg.norm(np.array(f(1, 0.5)) - np.array(f(0, 0.5))) / e
    long_v = np.linalg.norm(np.array(f(0.5, 1)) - np.array(f(0.5, 0))) / e
    for i in range(nu):
        for j in range(nv):
            uv = [(i / nu, (j + 1) / nv), ((i + 1) / nu, (j + 1) / nv), ((i + 1) / nu, j / nv), (i / nu, j / nv)]
            q = np.array([f(*t) for t in uv])
            vent = np.zeros(4) if souple is None else np.array([-souple(*t) for t in uv])
            t2 = np.array([(a * long_u, b * long_v) for a, b in uv])
            m.poly(q, mat, teinte, uv=t2, lueur=vent)
            m.poly(q[::-1], mat, np.array(teinte) * 0.82, uv=t2[::-1], lueur=vent[::-1])


def embleme(m, o, x, y, n, taille, sorte="royaume", souple=0.0):
    """Meuble d'armoiries peint sur une étoffe : tour d'or du royaume ou crâne des Ténèbres.
    o : centre ; x, y : axes de l'étoffe ; n : normale."""
    def carre(cx, cy, w, h, teinte, dz=0.0, w2=None):
        w2 = w if w2 is None else w2
        pts = [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w2 / 2, cy + h / 2), (cx - w2 / 2, cy + h / 2)]
        for s in (1, -1):
            q = [o + x * a * taille + y * b * taille + n * (0.006 + dz) * s for a, b in pts]
            m.poly(q[::s], "tissu", teinte, lueur=-souple)
    if sorte == "royaume":
        carre(0, -0.10, 0.62, 0.62, OR, w2=0.50)
        carre(0, 0.26, 0.72, 0.13, OR)
        for a in (-0.27, 0.0, 0.27):
            carre(a, 0.40, 0.17, 0.17, OR)
        carre(0, -0.26, 0.17, 0.30, BLEU_NUIT, 0.002)
    else:
        carre(0, 0.12, 0.58, 0.52, OS, w2=0.66)
        carre(0, -0.27, 0.34, 0.26, OS)
        for a in (-0.15, 0.15):
            carre(a, 0.08, 0.16, 0.19, NOIR, 0.002)
        carre(0, -0.10, 0.08, 0.10, NOIR, 0.002)
        for a in (-0.07, 0.07):
            carre(a, -0.30, 0.03, 0.16, NOIR, 0.002)


def banniere(m, haut, larg=0.2, h=0.34, vers=(0, 0, 1), teinte=BLEU, sorte="royaume", pointes=2, vent=0.035, bord=OR):
    """Bannière verticale pendue par le haut (centre du bord supérieur), au bas découpé en pointes."""
    haut, n = np.array(haut, float), np.array(vers, float)
    n = n / np.linalg.norm(n)
    y = v3(0, 1, 0)
    x = np.cross(y, n)

    def f(u, v):
        pli = np.sin(u * np.pi * 2.0 + v * 2.2) * 0.010 * v
        return haut + x * (u - 0.5) * larg - y * v * h * 0.8 + n * (0.004 + pli)

    etoffe(m, f, 3, 4, teinte, souple=lambda u, v: vent * v ** 1.5)
    bas = [f(u, 1.0) for u in np.linspace(0, 1, pointes * 2 + 1)]
    for k in range(pointes):
        g, c, d = bas[2 * k], bas[2 * k + 1], bas[2 * k + 2]
        for tri, t in (([g, c - y * h * 0.2, d], 1.0), ([d, c - y * h * 0.2, g], 0.82)):
            m.poly(tri, "tissu", np.array(teinte) * t, lueur=-vent)
    # Hampe, galon du haut et emblème.
    m.boite(haut + n * 0.004 - y * 0.008, (larg + 0.03, 0.024, 0.024), "rondin", BOIS_SOMBRE, rot=np.stack([x, y, n], 1), sens="x")
    q = [f(0.0, 0.17) + n * 0.004, f(1.0, 0.17) + n * 0.004, f(1.0, 0.10) + n * 0.004, f(0.0, 0.10) + n * 0.004]
    m.poly(q, "tissu", bord, lueur=-vent * 0.05)
    m.poly([p - n * 0.008 for p in q[::-1]], "tissu", bord, lueur=-vent * 0.05)
    embleme(m, f(0.5, 0.56) + n * 0.004, x, y, n, larg * 0.66, sorte, vent * 0.42)


def drapeau(m, pied, h=0.6, larg=0.26, haut=0.15, teinte=BLEU, r=0.011, vent=0.05, sens=1):
    """Mât et drapeau à deux queues qui claque vers la droite (sens = 1) ou la gauche."""
    pied = np.array(pied, float)
    m.rondin(pied, pied + v3(0, h, 0), r, 5, BOIS, r2=r * 0.8)
    m.boule(pied + v3(0, h + 0.012, 0), r * 1.7, "fer", OR, 0)

    def f(u, v):
        serre = 1 - 0.25 * u
        return pied + v3(sens * (r + u * larg), h - 0.02 - (0.5 + (v - 0.5) * serre) * haut - 0.05 * u * u, np.sin(u * 4.5) * 0.022 * u)

    etoffe(m, f, 4, 2, teinte, souple=lambda u, v: vent * u)
    for v0, v1 in ((0.0, 0.5), (0.5, 1.0)):
        a, b = f(1, v0), f(1, v1)
        t = [a, b, (a + b) / 2 + v3(sens * larg * 0.35, -0.02, 0.01)]
        for s in (1, -1):
            m.poly(t[::s], "tissu", teinte, lueur=-vent * 1.2)


def etendard(m, pied, h=0.62, larg=0.2, haut=0.36, teinte=SANG, sorte="tenebres", vers=(0, 0, 1), bord=OS):
    """Bannière portée par une hampe plantée au sol."""
    pied, n = np.array(pied, float), np.array(vers, float)
    m.rondin(pied, pied + v3(0, h, 0), 0.014, 5, BOIS_SOMBRE, pointe=0.05)
    banniere(m, pied + v3(0, h - 0.06, 0) + n * 0.016, larg, haut, vers, teinte, sorte, bord=bord)


def tonneau(m, p, r=0.055, h=0.13, couche=False, teinte=BOIS):
    p = np.array(p, float)
    t = Modele(int(m.r.integers(1 << 30)))
    t.tube([(0, 0, 0), (0, h * 0.5, 0), (0, h, 0)], [r * 0.82, r, r * 0.82], 9, "planches", t.nuance(teinte), tour=3)
    for y in (0.16, 0.36, 0.64, 0.84):
        rr = r * (0.82 + 0.18 * np.sin(y * np.pi)) + 0.003
        t.tube([(0, h * y - 0.006, 0), (0, h * y + 0.006, 0)], [rr, rr], 9, "fer", FER_NOIR, bouts=False)
    if couche:
        m.ajouter(t, p + v3(-h / 2, r, 0), tourner("y", m.hasard(-0.3, 0.3)) @ tourner("z", -np.pi / 2))
    else:
        m.ajouter(t, p)


def caisse(m, p, c=0.12, h=0.1, rot=0.0, teinte=BOIS):
    r = tourner("y", rot)
    p = np.array(p, float)
    m.boite(p + v3(0, h / 2, 0), (c * 0.94, h * 0.96, c * 0.94), "planches", m.nuance(teinte), rot=r, sens="x")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.boite(p + r @ v3(sx * c * 0.46, h / 2, sz * c * 0.46), (0.02, h, 0.02), "rondin", BOIS_SOMBRE, rot=r, sens="y")
    for sz in (-1, 1):
        m.boite(p + r @ v3(0, h - 0.008, sz * c * 0.47), (c, 0.02, 0.018), "rondin", BOIS_SOMBRE, rot=r, sens="x")


def sac(m, p, taille=0.075, teinte=(0.92, 0.80, 0.60)):
    p = np.array(p, float)
    m.boule(p + v3(0, taille * 0.5, 0), taille * 0.62, "tissu", m.nuance(teinte), 1, 0.06, ecrase=(1.0, 0.85, 0.8))
    m.tube([p + v3(0, taille * 0.9, 0), p + v3(0, taille * 1.1, 0), p + v3(0, taille * 1.28, 0)], [taille * 0.2, taille * 0.12, taille * 0.24], 6,
           "tissu", np.array(teinte) * 0.9, lisse=False)


def boulets(m, p, r=0.035, etages=2, mat="fer", teinte=FER_NOIR):
    """Pyramide de boulets ou de pierres."""
    p = np.array(p, float)
    for e in range(etages):
        n = etages - e
        for i in range(n):
            for j in range(n):
                c = p + v3((i - (n - 1) / 2) * 2 * r, r * 0.92 + e * r * 1.42, (j - (n - 1) / 2) * 2 * r)
                m.boule(c, r * m.hasard(0.94, 1.04), mat, m.nuance(teinte), 1, 0.0 if mat == "fer" else 0.07)


def roue(m, centre, r=0.09, ep=0.035, axe=(0, 0, 1), teinte=BOIS, rayons=6, cotes=10):
    """Roue à rayons dont l'essieu suit « axe »."""
    c = np.array(centre, float)
    b = base_vers(axe)
    ang = np.linspace(0, 2 * np.pi, cotes + 1)
    dec = m.r.uniform(0, 1, 2)
    e = ECHELLE["rondin"]
    pt = lambda a, rr, d: c + b @ v3(np.cos(a) * rr, d, np.sin(a) * rr)  # noqa: E731
    ri = r * 0.74
    for k in range(cotes):
        a0, a1 = ang[k], ang[k + 1]
        u0, u1 = a0 * r / e + dec[0], a1 * r / e + dec[0]
        t = m.nuance(teinte, 0.07)
        for s in (1, -1):
            q = [pt(a0, ri, s * ep / 2), pt(a1, ri, s * ep / 2), pt(a1, r, s * ep / 2), pt(a0, r, s * ep / 2)]
            uv = [(dec[1], u0), (dec[1], u1), (dec[1] + 0.06, u1), (dec[1] + 0.06, u0)]
            m.poly(q[::s], "rondin", t, uv=uv[::s])
        q = [pt(a0, r, -ep / 2), pt(a0, r, ep / 2), pt(a1, r, ep / 2), pt(a1, r, -ep / 2)]
        m.poly(q[::-1], "fer", FER, uv=[(0, u0), (0.07, u0), (0.07, u1), (0, u1)][::-1])
        q = [pt(a0, ri, -ep / 2), pt(a0, ri, ep / 2), pt(a1, ri, ep / 2), pt(a1, ri, -ep / 2)]
        m.poly(q, "rondin", np.array(t) * 0.8, uv=[(0, u0), (0.07, u0), (0.07, u1), (0, u1)])
    for k in range(rayons):
        a = k * 2 * np.pi / rayons
        poutre(m, pt(a, r * 0.12, 0), pt(a, ri * 1.02, 0), ep * 0.5, ep * 0.6, teinte)
    m.tube([pt(0, 0, -ep * 0.75), pt(0, 0, ep * 0.75)], [r * 0.2, r * 0.2], 6, "rondin", np.array(teinte) * 0.85)


def corde(m, a, b, r=0.006, creux=0.0, n=4, teinte=(0.86, 0.74, 0.54)):
    a, b = np.array(a, float), np.array(b, float)
    pts = [a + (b - a) * t - v3(0, creux * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, n + 1)]
    m.tube(pts, [r] * (n + 1), 4, "tissu", teinte)


def bouclier(m, centre, vers, r=0.06, teinte=BLEU, bord=OR):
    """Écu pendu à un mur."""
    c, n = np.array(centre, float), np.array(vers, float)
    n = n / np.linalg.norm(n)
    x, y = np.cross(v3(0, 1, 0), n), v3(0, 1, 0)
    for k, t, d in ((1.0, bord, 0.008), (0.8, teinte, 0.016)):
        pts = [(-0.8, 0.9), (-0.8, 0.0), (0.0, -1.1), (0.8, 0.0), (0.8, 0.9)]
        q = [c + x * a * r * k + y * b * r * k + n * d for a, b in pts]
        m.poly(q, "uni", t)
        for i in range(5):
            p0, p1 = q[i], q[(i + 1) % 5]
            m.poly([p0, p0 - n * d, p1 - n * d, p1], "uni", np.array(t) * 0.8)


def meule(m, p, r=0.16, h=0.15):
    """Meule de foin."""
    p = np.array(p, float)
    m.tube([p, p + v3(0, h * 0.5, 0), p + v3(0, h * 0.9, 0), p + v3(0, h * 1.15, 0)], [r, r * 0.95, r * 0.55, 0.0], 8, "foin",
           m.nuance((1.08, 1.04, 0.95)), bouts=False, lisse=False)


def tertre(m, r, h=0.05, cotes=12, mat="terre", teinte=(1, 1, 1), jeu=0.03, centre=(0, 0)):
    """Socle de terre battue aux bords irréguliers, qui raccorde une construction au sol."""
    a = np.arange(cotes) * 2 * np.pi / cotes
    r0 = r * (1 + m.r.uniform(-jeu, jeu, cotes)) + 0.04
    r1 = r * (1 + m.r.uniform(-jeu, jeu, cotes))
    o = v3(centre[0], 0, centre[1])
    bas = [o + v3(np.cos(t) * q, -0.02, -np.sin(t) * q) for t, q in zip(a, r0)]
    haut = [o + v3(np.cos(t) * q, h, -np.sin(t) * q) for t, q in zip(a, r1)]
    for k in range(cotes):
        j = (k + 1) % cotes
        m.poly([bas[k], bas[j], haut[j], haut[k]], mat, teinte)
        m.poly([o + v3(0, h, 0), haut[k], haut[j]], mat, teinte)
