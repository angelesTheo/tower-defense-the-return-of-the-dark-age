"""Peint les matières du jeu (bois, pierre, chaume, tuiles…) et les range dans deux planches :
assets/matieres/couleurs.png et assets/matieres/reliefs.png (une case de 512 px par matière).

Lancement : python tools/graphismes/matieres.py [dossier de sortie]
Tout est calculé ici, aucune image extérieure n'est utilisée.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from peinture import (N, bruit, cellules, fbm, flou, lisse, melange, normale, onduler, par_cellule,  # noqa: E402
                      peindre, rampe, rangees, reduire, rgb, rng, semis)

CASE = 512
COLONNES = 5

# Ordre des matières : le numéro sert de couche dans matiere.gdshader et dans forge.py.
NOMS = ["uni", "planches", "rondin", "bout", "pierre",
        "moellon", "brique", "torchis", "chaume", "bardeau",
        "tuile", "dalle", "roc", "ecorce", "bouleau",
        "tissu", "fer", "foin", "feuillage", "terre",
        "herbe", "strates", "neige", "gravier", "cendre"]

YY, XX = np.mgrid[0:N, 0:N].astype(float)


def uni():
    c = np.ones((N, N, 3)) * 0.86
    t = fbm(180, 4, 1)
    s = fbm(26, 3, 2, etire=3.0)
    h = 0.5 * t + 0.5 * s
    return np.clip(c * (0.9 + 0.1 * t + 0.1 * s)[..., None], 0, 1), h, 3, 0.9


def _fibres(seed, larg=5, longueur=260):
    """Fil du bois vertical : longues veines qui ondulent."""
    v = bruit(larg, longueur, seed) * 0.6 + bruit(larg * 2.6, longueur * 1.6, seed + 1) * 0.4
    return onduler(v, 7, 160, seed + 2)


def planches():
    # Dix planches verticales, joints sombres, fil du bois marqué, quelques nœuds et clous.
    r = rng(11)
    w = r.uniform(0.8, 1.2, 10)
    e = np.concatenate([[0], np.cumsum(w / w.sum() * N)])
    x = np.mod(XX + (bruit(300, 220, 12) - 0.5) * 6, N)
    i = np.clip(np.searchsorted(e, x, side="right") - 1, 0, 9)
    d = np.minimum(x - e[i], e[i + 1] - x)
    fil = _fibres(13)
    grosse = _fibres(17, 14, 420)
    h = lisse(0, 9, d) * 0.8 + 0.1 * fil + 0.1 * grosse
    ton = r.uniform(0, 1, 10)[i]
    c = rampe(0.45 * ton + 0.35 * grosse + 0.2 * fil, [rgb(112, 70, 34), rgb(150, 98, 49), rgb(183, 127, 68)])
    veine = lisse(0.68, 0.8, fil) * 0.32
    c = melange(c, rgb(78, 46, 22) * np.ones_like(c), veine)
    # Nœuds.
    for k in range(7):
        px, py = r.uniform(0, N, 2)
        dx = (XX - px + N / 2) % N - N / 2
        dy = (YY - py + N / 2) % N - N / 2
        q = np.sqrt((dx * 1.5) ** 2 + (dy * 0.8) ** 2)
        c = melange(c, rgb(84, 48, 24) * np.ones_like(c), np.clip(1 - q / 15, 0, 1) * 0.85)
        c = melange(c, rgb(196, 140, 78) * np.ones_like(c), np.clip(1 - np.abs(q - 19) / 5, 0, 1) * 0.35)
    c = melange(rgb(38, 22, 13) * np.ones_like(c), c, lisse(1.5, 7, d))
    return peindre(c, flou(h, 1.2), 14, 0.25, 0.4, 0.45, 7), flou(h, 1.5), 16, 0.85


def rondin():
    # Bois rond écorcé : fil long, fentes sombres, reflet clair par plages.
    fil = _fibres(23, 6, 340)
    grosse = _fibres(27, 26, 520)
    h = 0.5 * fil + 0.5 * grosse
    c = rampe(0.55 * grosse + 0.45 * fil, [rgb(120, 72, 32), rgb(168, 107, 50), rgb(204, 142, 74)])
    fente = lisse(0.78, 0.9, onduler(bruit(5, 420, 29), 10, 240, 30))
    c = melange(c, rgb(70, 38, 18) * np.ones_like(c), fente * 0.75)
    h = h - 0.6 * fente
    return peindre(c, flou(h, 1.5), 10, 0.2, 0.25, 0.4, 9), flou(h, 2), 10, 0.85


def bout():
    # Bois de bout : cernes et rayons (centre de la case = cœur de l'arbre).
    dx, dy = XX - N / 2, YY - N / 2
    q = np.sqrt(dx * dx + dy * dy) + (bruit(140, seed=31) - 0.5) * 46
    cerne = 0.5 + 0.5 * np.sin(q / 9.5)
    a = np.arctan2(dy, dx)
    fente = lisse(0.93, 1.0, np.cos(a * 3 + 1.2 + (bruit(90, seed=32) - 0.5) * 1.4)) * lisse(20, 140, q)
    c = rampe(0.6 * cerne + 0.4 * fbm(60, 3, 33), [rgb(166, 114, 62), rgb(208, 158, 96), rgb(232, 190, 126)])
    c = melange(c, rgb(104, 62, 32) * np.ones_like(c), fente * 0.7)
    c = melange(c, rgb(112, 70, 36) * np.ones_like(c), lisse(N * 0.45, N * 0.5, q) * 0.7)
    h = 0.6 * cerne - fente
    return np.clip(c, 0, 1), flou(h, 1.5), 5, 0.9


def _blocs(hauteurs, largeur, alea, seed, joint, biseau, mou):
    d, i, rel = rangees(hauteurs, largeur, alea, seed)
    d = onduler(d, mou, 34, seed + 1)
    return d, i, rel, lisse(joint * 0.4, joint + biseau, d)


def pierre():
    # Calcaire taillé, huit assises, arêtes claires.
    r = rng(41)
    d, i, rel, bord = _blocs(r.uniform(0.85, 1.15, 8), 190, 0.28, 42, 5, 16, 5)
    ton = par_cellule(i, 43)
    teinte = par_cellule(i, 44)
    grain = fbm(46, 4, 45)
    rayures = fbm(16, 3, 46, etire=0.3)
    c = rampe(0.55 * ton + 0.45 * grain, [rgb(148, 137, 118), rgb(178, 166, 143), rgb(203, 192, 168)])
    c = melange(c, c * rgb(268, 246, 212), lisse(0.55, 1.0, teinte) * 0.5)
    c = melange(c, c * rgb(214, 226, 240), lisse(0.55, 1.0, 1 - teinte) * 0.35)
    c = c * (0.94 + 0.1 * rayures)[..., None]
    h = bord * (0.78 + 0.22 * ton) + 0.12 * grain
    joint = rgb(92, 78, 62) * np.ones_like(c)
    c = melange(joint, c, lisse(3, 10, d))
    return peindre(c, flou(h, 2), 20, 0.32, 0.42, 0.42, 8), flou(h, 2), 22, 0.95


def moellon():
    # Pierres sèches irrégulières, plus larges que hautes.
    pts = semis(8, 12, 0.34, 51)
    d, i = cellules(pts, etire=(1.0, 1.55), relief=9)
    ton, teinte = par_cellule(i, 52), par_cellule(i, 53)
    grain = fbm(40, 4, 54)
    facette = fbm(110, 2, 55)
    bord = lisse(5, 44, d)
    c = rampe(0.6 * ton + 0.4 * grain, [rgb(120, 108, 92), rgb(158, 143, 121), rgb(192, 176, 149)])
    c = melange(c, c * rgb(272, 240, 200), lisse(0.6, 1, teinte) * 0.55)
    c = melange(c, c * rgb(206, 220, 236), lisse(0.6, 1, 1 - teinte) * 0.4)
    c = melange(rgb(66, 54, 42) * np.ones_like(c), c, lisse(4, 20, d))
    h = np.sqrt(bord) * (0.65 + 0.35 * ton) + 0.12 * grain + 0.1 * facette
    return peindre(c, flou(h, 2.5), 26, 0.42, 0.35, 0.4, 10), flou(h, 2.5), 30, 0.95


def brique():
    r = rng(61)
    d, i, rel, bord = _blocs(r.uniform(0.95, 1.05, 12), 150, 0.12, 62, 4, 12, 3)
    ton = par_cellule(i, 63)
    grain = fbm(30, 4, 64)
    c = rampe(0.65 * ton + 0.35 * grain, [rgb(128, 58, 34), rgb(166, 82, 46), rgb(196, 110, 66)])
    c = melange(rgb(112, 88, 70) * np.ones_like(c), c, lisse(2.5, 8, d))
    h = bord * (0.8 + 0.2 * ton) + 0.1 * grain
    return peindre(c, flou(h, 1.6), 16, 0.3, 0.35, 0.4, 7), flou(h, 1.8), 18, 0.95


def torchis():
    # Enduit de terre et de paille : coups de truelle, fissures fines.
    t = fbm(150, 4, 71)
    coups = fbm(50, 3, 72, etire=0.4)
    c = rampe(0.6 * t + 0.4 * coups, [rgb(176, 146, 100), rgb(204, 176, 126), rgb(222, 199, 152)])
    d, _ = cellules(semis(5, 5, 0.45, 73, decale=False), relief=22)
    fissure = (1 - lisse(0, 3.0, d)) * lisse(0.45, 0.7, bruit(180, seed=74))
    c = melange(c, rgb(122, 92, 58) * np.ones_like(c), fissure * 0.8)
    paille = lisse(0.86, 0.94, onduler(bruit(3, 26, 75), 26, 30, 76))
    c = melange(c, rgb(236, 212, 150) * np.ones_like(c), paille * 0.35)
    h = 0.5 * t + 0.4 * coups - 0.8 * fissure
    return peindre(c, flou(h, 2), 12, 0.2, 0.2, 0.35, 9), flou(h, 2), 12, 1.0


def chaume():
    # Trois couches de paille ; le bas de chaque couche est frangé et fait une ombre.
    fr = onduler(bruit(4.5, 150, 81), 9, 120, 82)
    gros = onduler(bruit(16, 260, 83), 12, 200, 84)
    n = 3
    y = (YY + (fr - 0.5) * 66 + (gros - 0.5) * 34) / N * n
    f = np.mod(y, 1.0)  # 0 en haut de la couche, 1 à la frange
    c = rampe(0.5 * fr + 0.5 * gros, [rgb(136, 104, 54), rgb(181, 146, 82), rgb(214, 182, 112)])
    c = c * (0.72 + 0.42 * f)[..., None]
    ombre = 1 - lisse(0.0, 0.16, f)
    c = melange(c, rgb(66, 46, 24) * np.ones_like(c), ombre * 0.72)
    h = 0.55 * f + 0.3 * fr + 0.15 * gros
    return peindre(c, flou(h, 1.5), 12, 0.25, 0.3, 0.35, 6), flou(h, 1.6), 14, 1.0


def _ecailles(rangs, largeur, alea, seed, bas, arrondi):
    """Rangées décalées d'écailles (bardeaux, tuiles) : y relatif, distance aux côtés, numéro."""
    r = rng(seed)
    hh = N / rangs
    k = int(round(N / largeur))
    ident = np.zeros((N, N), int)
    rel = np.zeros((N, N))
    cote = np.zeros((N, N))
    w0 = N / k
    # Chaque rangée recouvre la suivante : on peint du haut vers le bas.
    for j in range(rangs):
        lw = r.uniform(1 - alea, 1 + alea, k)
        lw = lw / lw.sum() * N
        e = np.concatenate([[0], np.cumsum(lw)])
        dec = (j % 2) * w0 * 0.5 + r.uniform(-3, 3)
        x = np.mod(XX[0] - dec, N)
        b = np.clip(np.searchsorted(e, x, side="right") - 1, 0, k - 1)
        u = (x - e[b]) / lw[b]
        dc = np.minimum(x - e[b], e[b + 1] - x)
        depasse = r.uniform(-bas, bas, k)[b] * hh
        fin = hh + depasse - arrondi * hh * (np.abs(u * 2 - 1) ** 2.4)
        for y in range(int(hh * 1.35)):
            yy = int(j * hh + y) % N
            ok = y < fin
            # Le haut de la rangée du dessous reste caché par la frange de celle du dessus.
            m = ok & (y >= 0)
            sel = m if y < hh else m
            rel[yy, sel] = (y / fin)[sel]
            cote[yy, sel] = np.minimum(dc, (fin - y) * 1.0)[sel]
            ident[yy, sel] = (j * k + b)[sel]
    return ident, rel, cote


def bardeau():
    ident, rel, cote = _ecailles(9, 104, 0.22, 91, 0.1, 0.0)
    ton = par_cellule(ident, 92)
    fil = _fibres(93, 4, 120)
    c = rampe(0.6 * ton + 0.4 * fil, [rgb(92, 62, 40), rgb(128, 90, 60), rgb(162, 122, 86)])
    c = c * (0.66 + 0.5 * lisse(0.0, 0.75, rel))[..., None]
    c = melange(rgb(40, 26, 18) * np.ones_like(c), c, lisse(0.5, 5, cote))
    h = 0.75 * rel + 0.12 * ton + 0.1 * fil
    return peindre(c, flou(h, 1.4), 14, 0.35, 0.3, 0.35, 7), flou(h, 1.6), 18, 0.95


def tuile():
    ident, rel, cote = _ecailles(8, 96, 0.06, 101, 0.04, 0.42)
    ton = par_cellule(ident, 102)
    grain = fbm(40, 4, 103)
    c = rampe(0.65 * ton + 0.35 * grain, [rgb(140, 62, 38), rgb(178, 88, 52), rgb(206, 120, 76)])
    c = c * (0.68 + 0.46 * lisse(0.0, 0.7, rel))[..., None]
    c = melange(rgb(64, 28, 20) * np.ones_like(c), c, lisse(0.5, 6, cote))
    h = 0.7 * rel + 0.12 * ton + 0.12 * lisse(0, 30, cote)
    return peindre(c, flou(h, 1.6), 16, 0.35, 0.35, 0.35, 7), flou(h, 1.8), 20, 0.9


def dalle():
    # Grandes pierres plates irrégulières aux joints sombres (routes, sols).
    pts = semis(8, 8, 0.36, 111)
    d, i = cellules(pts, relief=8)
    ton, teinte = par_cellule(i, 112), par_cellule(i, 113)
    grain = fbm(60, 4, 114)
    c = rampe(0.55 * ton + 0.45 * grain, [rgb(134, 122, 104), rgb(164, 150, 128), rgb(190, 176, 151)])
    c = melange(c, c * rgb(270, 242, 206), lisse(0.6, 1, teinte) * 0.45)
    c = melange(c, c * rgb(210, 224, 238), lisse(0.6, 1, 1 - teinte) * 0.35)
    c = melange(rgb(74, 60, 46) * np.ones_like(c), c, lisse(5, 15, d))
    h = lisse(4, 26, d) * (0.8 + 0.2 * ton) + 0.1 * grain
    return peindre(c, flou(h, 2), 18, 0.3, 0.4, 0.4, 8), flou(h, 2), 20, 0.95


def roc():
    # Roche naturelle : facettes et fissures.
    d, i = cellules(semis(5, 6, 0.42, 121), relief=30)
    d2, i2 = cellules(semis(13, 14, 0.45, 122), relief=14)
    ton = 0.6 * par_cellule(i, 123) + 0.4 * par_cellule(i2, 124)
    grain = fbm(70, 5, 125)
    c = rampe(0.55 * ton + 0.45 * grain, [rgb(112, 108, 102), rgb(146, 140, 130), rgb(180, 173, 160)])
    fissure = 1 - lisse(1, 9, d)
    c = melange(c, rgb(58, 52, 48) * np.ones_like(c), fissure * 0.7)
    h = 0.5 * ton + 0.3 * grain - 0.5 * fissure + 0.12 * lisse(0, 14, d2)
    return peindre(c, flou(h, 2.5), 22, 0.4, 0.4, 0.35, 10), flou(h, 2.5), 26, 0.95


def ecorce():
    crevasse = onduler(bruit(11, 120, 131), 14, 90, 132)
    fin = _fibres(133, 5, 90)
    h = lisse(0.25, 0.7, crevasse) * 0.8 + 0.2 * fin
    c = rampe(0.7 * h + 0.3 * fbm(120, 3, 134), [rgb(52, 38, 28), rgb(96, 72, 52), rgb(140, 108, 80)])
    return peindre(c, flou(h, 1.5), 18, 0.3, 0.35, 0.35, 7), flou(h, 2), 24, 1.0


def bouleau():
    r = rng(141)
    c = rampe(fbm(90, 4, 142), [rgb(196, 190, 178), rgb(224, 219, 208), rgb(240, 237, 228)])
    marque = np.zeros((N, N))
    for k in range(46):
        px, py = r.uniform(0, N, 2)
        lx, ly = r.uniform(30, 120), r.uniform(3, 11)
        dx = (XX - px + N / 2) % N - N / 2
        dy = (YY - py + N / 2) % N - N / 2 + 0.0016 * dx * dx * r.uniform(-1, 1)
        marque = np.maximum(marque, np.clip(1.3 - np.sqrt((dx / lx) ** 2 + (dy / ly) ** 2) * 1.3, 0, 1))
    marque = onduler(marque, 6, 26, 143)
    c = melange(c, rgb(44, 38, 36) * np.ones_like(c), lisse(0.25, 0.6, marque))
    return c, flou(-marque, 2), 8, 0.95


def tissu():
    plis = onduler(bruit(60, 320, 151), 24, 240, 152)
    trame = 0.5 + 0.25 * np.sin(XX * 2 * np.pi / 8) + 0.25 * np.sin(YY * 2 * np.pi / 8)
    t = fbm(120, 4, 153)
    c = np.ones((N, N, 3)) * 0.8
    c = c * (0.8 + 0.3 * plis + 0.08 * t + 0.05 * trame)[..., None]
    h = plis + 0.05 * trame
    return np.clip(c, 0, 1), flou(h, 1.5), 16, 1.0


def fer():
    # Fer forgé : coups de marteau doux, un peu de rouille.
    d, i = cellules(semis(15, 15, 0.45, 161), relief=16)
    coups = flou(lisse(0, 36, d), 11)
    grain = fbm(60, 5, 162)
    c = rampe(0.55 * grain + 0.25 * coups + 0.2 * par_cellule(i, 163), [rgb(96, 98, 106), rgb(126, 129, 138), rgb(164, 168, 176)])
    rouille = lisse(0.7, 0.92, fbm(120, 5, 164))
    c = melange(c, rgb(112, 72, 46) * np.ones_like(c), rouille * 0.4)
    h = 0.45 * coups + 0.3 * grain
    return peindre(c, flou(h, 3), 10, 0.14, 0.16, 0.12, 12), flou(h, 4), 7, 0.5


def foin():
    a = lisse(0.55, 0.9, onduler(bruit(4, 70, 171), 60, 90, 172))
    b = lisse(0.55, 0.9, onduler(bruit(70, 4, 173), 60, 90, 174))
    t = fbm(80, 3, 175)
    h = np.maximum(a, b * 0.85) + 0.2 * t
    c = rampe(0.6 * norme01(h) + 0.4 * t, [rgb(130, 96, 40), rgb(190, 150, 70), rgb(232, 200, 116)])
    return peindre(c, flou(h, 1.2), 12, 0.25, 0.35, 0.4, 6), flou(h, 1.6), 16, 1.0


def norme01(a):
    return (a - a.min()) / (a.max() - a.min() + 1e-9)


def feuillage():
    # Masse de feuilles serrées : écailles pointues claires sur fond sombre.
    h = np.zeros((N, N))
    ton = np.zeros((N, N))
    r = rng(181)
    for k in range(900):
        px, py = r.uniform(0, N, 2)
        s = r.uniform(26, 46)
        a = r.uniform(0, 2 * np.pi)
        x0, y0 = int(px - s), int(py - s)
        m = int(2 * s)
        ys, xs = np.mgrid[0:m, 0:m]
        u = ((xs - s) * np.cos(a) + (ys - s) * np.sin(a)) / s
        v = (-(xs - s) * np.sin(a) + (ys - s) * np.cos(a)) / s
        f = 1 - np.abs(v) / (0.42 * np.clip(1 - np.abs(u) ** 1.5, 1e-3, 1))
        z = 0.25 + 0.75 * k / 900
        inside = (f > 0) & (np.abs(u) < 1)
        yy = (ys + y0) % N
        xx = (xs + x0) % N
        val = z + 0.14 * np.clip(f, 0, 1)
        ow = inside & (val > h[yy, xx])
        h[yy[ow], xx[ow]] = val[ow]
        ton[yy[ow], xx[ow]] = r.uniform(0, 1)
    c = rampe(0.55 * lisse(0.3, 1.0, h) + 0.45 * ton, [rgb(52, 78, 30), rgb(94, 128, 48), rgb(142, 172, 74)])
    c = c * (0.55 + 0.55 * lisse(0.2, 1.0, h))[..., None]
    return peindre(c, flou(h, 1.2), 14, 0.35, 0.25, 0.4, 8), flou(h, 1.5), 22, 1.0


def terre():
    t = fbm(140, 5, 191)
    mottes, i = cellules(semis(16, 16, 0.46, 192), relief=14)
    cail = lisse(0.8, 0.95, par_cellule(i, 193)) * lisse(3, 18, mottes)
    c = rampe(0.7 * t + 0.3 * par_cellule(i, 194), [rgb(104, 74, 48), rgb(142, 104, 68), rgb(172, 132, 90)])
    c = melange(c, rgb(178, 160, 134) * np.ones_like(c), cail * 0.6)
    h = 0.5 * t + 0.25 * lisse(0, 26, mottes) + 0.5 * cail
    return peindre(c, flou(h, 2), 16, 0.28, 0.25, 0.35, 9), flou(h, 2), 16, 1.0


def _brins(nombre, longueur, largeur, seed, penche=0.5):
    """Touches de pinceau en forme de brins : (hauteur, numéro du brin, position le long du brin)."""
    r = rng(seed)
    h = np.zeros((N, N))
    ton = np.zeros((N, N))
    along = np.zeros((N, N))
    for k in range(nombre):
        px, py = r.uniform(0, N, 2)
        s = r.uniform(0.6, 1.2) * longueur
        a = -np.pi / 2 + r.normal(0, penche)
        m = int(2 * s)
        ys, xs = np.mgrid[0:m, 0:m]
        u = ((xs - s) * np.cos(a) + (ys - s) * np.sin(a)) / s
        v = (-(xs - s) * np.sin(a) + (ys - s) * np.cos(a)) + 6 * u * u * r.uniform(-1, 1)
        f = 1 - np.abs(v) / (largeur * np.clip(0.55 - 0.45 * u, 0.02, 1))
        inside = (f > 0) & (np.abs(u) < 1)
        yy, xx = (ys + int(py - s)) % N, (xs + int(px - s)) % N
        z = (0.2 + 0.8 * k / nombre) * np.ones((m, m))
        ow = inside & (z > h[yy, xx])
        h[yy[ow], xx[ow]] = z[ow]
        ton[yy[ow], xx[ow]] = r.uniform(0, 1)
        along[yy[ow], xx[ow]] = (u[ow] + 1) / 2
    return h, ton, along


def herbe():
    # Herbe rase vue de haut : grandes taches douces et petites touches de brins.
    t = fbm(210, 4, 201)
    m = fbm(60, 3, 202)
    h, ton, along = _brins(2600, 30, 5, 203, 0.7)
    c = rampe(0.6 * t + 0.4 * m, [rgb(86, 104, 44), rgb(108, 126, 54), rgb(130, 146, 66)])
    brin = rampe(0.55 * along + 0.45 * ton, [rgb(74, 94, 38), rgb(112, 134, 56), rgb(156, 170, 82)])
    c = melange(c, brin, 0.55 * (h > 0))
    c = c * (0.93 + 0.12 * t)[..., None]
    return np.clip(c, 0, 1), flou(0.6 * h + 0.4 * m, 2.0), 8, 1.0


def strates():
    # Falaise de terre et de calcaire : bancs horizontaux, fissures sombres, blocs usés.
    r = rng(211)
    hs = r.uniform(0.5, 1.6, 9)
    e = np.concatenate([[0], np.cumsum(hs / hs.sum() * N)])
    y = np.mod(YY + (bruit(220, 90, 212) - 0.5) * 60 + (bruit(46, 30, 213) - 0.5) * 22, N)
    i = np.clip(np.searchsorted(e, y, side="right") - 1, 0, 8)
    d = np.minimum(y - e[i], e[i + 1] - y)
    haut = (y - e[i]) / (e[i + 1] - e[i])
    # Fissures verticales courtes, propres à chaque banc.
    pts = semis(7, 9, 0.46, 214)
    dv, iv = cellules(pts, etire=(1.0, 0.55), relief=16)
    ton = 0.6 * r.uniform(0, 1, 9)[i] + 0.4 * par_cellule(iv, 215)
    grain = fbm(50, 4, 216, etire=0.35)
    c = rampe(0.5 * ton + 0.5 * grain, [rgb(134, 112, 80), rgb(170, 146, 106), rgb(203, 180, 136)])
    fissure = 1 - lisse(1.0, 9, d)
    fv = (1 - lisse(0.5, 5, dv)) * 0.55
    c = melange(c, rgb(62, 46, 32) * np.ones_like(c), np.maximum(fissure * 0.85, fv))
    c = c * (1.1 - 0.26 * haut)[..., None]
    h = lisse(0, 26, d) * (0.6 + 0.4 * ton) + 0.2 * grain - 0.3 * fv
    return peindre(c, flou(h, 2), 20, 0.35, 0.35, 0.4, 9), flou(h, 2.2), 24, 1.0


def neige():
    t = fbm(200, 5, 221)
    g = fbm(24, 3, 222)
    c = rampe(0.75 * t + 0.25 * g, [rgb(196, 208, 226), rgb(226, 233, 243), rgb(248, 250, 253)])
    h = 0.8 * t + 0.2 * g
    return c, flou(h, 3), 14, 0.9


def gravier():
    # Terre pierreuse : petits galets serrés.
    d, i = cellules(semis(22, 22, 0.46, 231), relief=8)
    ton = par_cellule(i, 232)
    t = fbm(150, 4, 233)
    c = rampe(0.6 * ton + 0.4 * t, [rgb(112, 100, 84), rgb(150, 137, 116), rgb(186, 173, 149)])
    c = melange(rgb(92, 76, 58) * np.ones_like(c), c, lisse(2, 11, d))
    h = lisse(0, 18, d) * (0.5 + 0.5 * ton)
    return peindre(c, flou(h, 1.6), 16, 0.3, 0.3, 0.35, 6), flou(h, 1.8), 18, 1.0


def cendre():
    # Sol brûlé : croûte craquelée, cendre claire dans les creux.
    d, i = cellules(semis(8, 8, 0.45, 241), relief=20)
    t = fbm(160, 5, 242)
    g = fbm(30, 4, 243)
    c = rampe(0.5 * t + 0.3 * g + 0.2 * par_cellule(i, 244), [rgb(58, 52, 50), rgb(86, 78, 74), rgb(120, 110, 104)])
    fissure = 1 - lisse(1, 7, d)
    c = melange(c, rgb(30, 25, 24) * np.ones_like(c), fissure * 0.7)
    poudre = lisse(0.62, 0.85, t)
    c = melange(c, rgb(158, 150, 144) * np.ones_like(c), poudre * 0.45)
    h = 0.5 * t + 0.2 * g - 0.4 * fissure
    return peindre(c, flou(h, 2), 18, 0.3, 0.25, 0.35, 9), flou(h, 2.2), 18, 1.0


def centres_dalles(sortie):
    """Carte des dalles : centre de la dalle dans la planche (rouge, vert), hasard par dalle (bleu),
    distance au joint (transparence : 0,5 au milieu du joint, 1 dès 1,6 cm). Le sol s'en sert pour garder
    ou retirer chaque dalle en entier au bord des routes, et remplir les joints de terre."""
    pts = semis(8, 8, 0.36, 111)
    d, i = cellules(pts, relief=8)
    p = np.mod(pts, N)[i] / N
    im = np.stack([p[..., 0], p[..., 1], par_cellule(i, 117), 0.5 + 0.5 * np.clip(d / 24, 0, 1)], -1)
    im = im[::2, ::2]
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sortie / "dalles.png", optimize=True)


def bruit_sol(sortie):
    """Quatre bruits répétables pour varier le sol et ses bordures."""
    im = np.stack([fbm(160, 3, 301), fbm(48, 4, 302), fbm(20, 3, 303), bruit(110, seed=304)], -1)
    im = im.reshape(256, 4, 256, 4, 4).mean((1, 3))
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sortie / "bruit.png", optimize=True)


# Couleur moyenne voulue pour certaines matières : bois dorés mais pas orange, terre sobre.
CIBLES = {"planches": (138, 101, 62), "rondin": (150, 110, 66), "bout": (190, 152, 106), "terre": (128, 107, 83),
          "brique": (150, 96, 70), "tuile": (146, 86, 62), "bardeau": (112, 88, 67), "ecorce": (98, 80, 62),
          "pierre": (160, 154, 142), "moellon": (140, 132, 119), "dalle": (152, 143, 126),
          "torchis": (208, 186, 146), "chaume": (166, 140, 88), "strates": (156, 138, 108)}


def etalonner(nom, c):
    """Ramène la couleur moyenne d'une matière à sa cible, sans toucher aux contrastes."""
    if nom not in CIBLES:
        return c
    return np.clip(c * (np.array(CIBLES[nom]) / 255 / c.mean((0, 1))), 0, 1)


def main():
    sortie = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parents[2] / "assets" / "matieres"
    choix = sys.argv[2].split(",") if len(sys.argv) > 2 else NOMS
    sortie.mkdir(parents=True, exist_ok=True)
    lignes = -(-len(NOMS) // COLONNES)
    pc, pr = sortie / "couleurs.png", sortie / "reliefs.png"
    couleurs = np.zeros((lignes * CASE, COLONNES * CASE, 3), np.uint8)
    reliefs = np.zeros((lignes * CASE, COLONNES * CASE, 3), np.uint8)
    if pc.exists() and len(choix) < len(NOMS):
        # On ne repeint que les matières demandées.
        for im, chemin in ((couleurs, pc), (reliefs, pr)):
            vieux = np.array(Image.open(chemin))
            im[:vieux.shape[0], :vieux.shape[1]] = vieux
    for nom in choix:
        k = NOMS.index(nom)
        c, h, force, rugosite = globals()[nom]()
        c = etalonner(nom, c)
        n = normale(h, force)
        # Relief : x et y de la normale dans rouge et vert, rugosité dans bleu.
        n[..., 2] = rugosite
        y, x = divmod(k, COLONNES)
        zone = np.s_[y * CASE:(y + 1) * CASE, x * CASE:(x + 1) * CASE]
        couleurs[zone] = (reduire(np.clip(c, 0, 1), CASE) * 255 + 0.5).astype(np.uint8)
        reliefs[zone] = (reduire(np.clip(n, 0, 1), CASE) * 255 + 0.5).astype(np.uint8)
        print(nom, "couleur moyenne", (c.mean((0, 1)) * 255).round().astype(int))
    centres_dalles(sortie)
    bruit_sol(sortie)
    Image.fromarray(couleurs).save(pc, optimize=True)
    Image.fromarray(reliefs).save(pr, optimize=True)


if __name__ == "__main__":
    main()
