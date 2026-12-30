"""Généraux et boss : chacun a sa silhouette, ses couleurs et son arme, reconnaissables de loin.

Mêmes conventions que personnages.py, qui lance la fabrication : bras en croix, face à +z.
"""
import numpy as np

import personnages as P
from forge import tourner, v3
from gestes import REPOS
from monstres import COTES, algue, face, flamme, glacon, griffes, membres, torse, yeux
from personnages import (ACIER, CUIR, CUIR_SOMBRE, DOS, FER_NOIR, NOIR, OS_BLANC, OR, PEAU, PEAU_MATE, SANG, TETE, X, Z, Perso, anneau,
                         assombrie, barbe, bouclier, bras, bras_armure, cape, capuche, ceinture, cheveux, corne, crane, heaume, jambes,
                         jambes_armure, jupe, liens_jupe, main_droite, plastron, plumet, rigide, soulier, spalieres, tabard, tassettes,
                         teinte, tete, tronc)


# --- Morceaux communs ---------------------------------------------------------------------------


def couronne(m, couleur, y=1.700, r=(0.136, 0.156), n=8, haut=0.13, mat="fer", lueur=0.0, bande=True, devant=1.35, evase=0.02):
    """Couronne à pointes, plus haute devant."""
    m.poids = TETE
    if bande:
        m.gaine([anneau(y - 0.022, *r, z=-0.006, n=12), anneau(y + 0.022, r[0] * 1.02, r[1] * 1.02, z=-0.006, n=12)], couleur, mat, lisse=False, lueur=lueur, envers=assombrie(couleur, mat, 0.6))
    for k in range(n):
        a = np.pi / 2 + 2 * np.pi * k / n
        d = v3(np.cos(a), 0, np.sin(a))
        o = v3(r[0] * d[0], y + 0.01, r[1] * d[2] - 0.006)
        h = haut * (1 + (devant - 1) * max(0.0, d[2]))
        m.ligne([o, o + d * evase * 0.6 + v3(0, h * 0.55, 0), o + d * evase + v3(0, h, 0)], [0.028, 0.020, 0.0], couleur, mat, n=4, lueur=lueur)


def pan(m, os, points, larges, couleur, dehors=(0, 0, 1), envers=None, mat="tissu"):
    """Bande d'étoffe (écharpe, étole, fanion) le long d'une ligne de points."""
    m.poids = os
    m.gaine([[np.array(p, float) - v3(w, 0, 0), np.array(p, float) + v3(w, 0, 0)] for p, w in zip(points, larges)], couleur, mat, ferme=False, dehors=dehors,
            envers=couleur if envers is None else envers)


def etendard(m, couleur, signe, hampe=CUIR, haut=2.30, large=0.19, bas=1.62, franges=OR):
    """Étendard porté au dos, au-dessus de la mêlée."""
    m.poids = rigide("dos3")
    m.baton((0, 0.98, -0.18), (0, haut, -0.25), 0.019, hampe)
    m.baton((-large - 0.02, haut - 0.06, -0.246), (large + 0.02, haut - 0.06, -0.246), 0.015, hampe)
    xs = np.linspace(-large, large, 5)
    rs = [[(x, y + (0.07 * (1 - abs(x) / large) if y == bas else 0), -0.256 - 0.025 * np.sin(5 * y + 2 * x)) for x in xs] for y in (haut - 0.07, haut - 0.24, haut - 0.42, bas)]
    m.gaine(rs, couleur, ferme=False, dehors=(0, 0, -1), envers=couleur)
    m.gaine([np.array(rs[-1]) + v3(0, 0.035, -0.004), np.array(rs[-1]) - v3(0, 0.012, 0.004)], franges, ferme=False, dehors=(0, 0, -1), envers=franges)
    for z, f in ((-0.262, 1), (-0.236, -1)):
        signe(v3(0, (haut + bas) / 2 + 0.02, z - 0.012 * f))


def gros_crane(m, o, r, lueur, cornes=0.0, haut=(0, 0, 1)):
    """Crâne sculpté au bout d'un bâton : « haut » est l'axe du bâton."""
    o = np.array(o, float)
    m.bille(o, r, OS_BLANC, ecrase=(0.88, 1.0, 1.0))
    m.bloc(o + v3(0, r * 0.35, -r * 0.85), v3(1.0, 0.9, 0.7) * r, OS_BLANC, biseau=r * 0.12)
    for s in (-1, 1):
        m.bille(o + v3(0.42 * s, 0.80, 0.02) * r, r * 0.27, lueur, n=0, lueur=2.0)
        if cornes:
            corne(m, o + v3(0.70 * s * r, 0, 0.35 * r), s, cornes, "#8d8268", dresse=0.0)


def robe_longue(m, couleur, bas=0.05, large=0.285, dechire=0.0, etole=None, bord=None):
    for c in "gd":
        soulier(m, c, NOIR)
    tronc(m, couleur, gros=1.04)
    jupe(m, couleur, bas=bas, large=large, etages=5, dechire=dechire)
    m.poids = liens_jupe
    if etole:
        m.gaine([[(x * w, y, -0.02 + z) for x in (-1, 0, 1)] for y, w, z in ((0.93, 0.056, 0.130), (0.84, 0.062, 0.150), (0.62, 0.074, 0.210), (0.34, 0.086, 0.252))], etole, ferme=False,
                dehors=(0, 0, 1), envers=etole)
    if bord and not dechire:
        a = large
        m.gaine([anneau(bas + 0.055, a * 0.99, a * 0.91, z=-0.02, n=12, carre=0.08), anneau(bas + 0.002, a * 1.012, a * 0.93, z=-0.02, n=12, carre=0.08)], bord)


def bois_de_cerf(m, o, s, taille=1.0, couleur="#8b7355"):
    o = np.array(o, float)
    p = lambda x, y, z: o + v3(x * s, y, z) * taille  # noqa: E731
    m.ligne([p(0, 0, 0), p(0.10, 0.10, -0.03), p(0.17, 0.24, -0.02), p(0.15, 0.40, 0.03)], [0.030 * taille, 0.026 * taille, 0.019 * taille, 0.0], couleur, "ecorce", n=6)
    for a, b in ((p(0.09, 0.09, -0.03), p(0.115, 0.20, 0.11)), (p(0.15, 0.19, -0.02), p(0.27, 0.27, 0.03)), (p(0.165, 0.28, 0.0), p(0.09, 0.38, -0.05))):
        m.ligne([a, (a + b) / 2, b], [0.019 * taille, 0.015 * taille, 0.0], couleur, "ecorce", n=5)


# --- Les généraux -----------------------------------------------------------------------------------


def grimoald():
    """Grimoald, gardien des Pierres : vieux druide aux bois de cerf, menhirs gravés aux épaules."""
    m = Perso(501)
    robe, mousse, pierre, rune = "#56664f", "#72843f", "#8d9088", "#58ffd0"
    robe_longue(m, robe, large=0.290, dechire=0.07, etole="#8b7a4c")
    ceinture(m, "#6b5034", boucle=rune, gros=1.18)
    bras(m, robe, evase=0.60, jusque=0.70, main=PEAU_MATE)
    tete(m, PEAU_MATE)
    yeux(m, rune, 0.040, 1.612, 0.128, 0.016)
    cheveux(m, "#c9c9bb", longs=True)
    barbe(m, "#d3d2c4", 0.30)
    cape(m, "#3e4d3b", bas=0.20, dechire=0.12, envers="#26301f", col=mousse)
    for c, s in COTES:
        m.poids = rigide("epaule_" + c)
        r = tourner("z", -0.16 * s) @ tourner("y", 0.25 * s)
        o = v3(0.235 * s, 1.50, -0.055)
        m.boite(o, (0.155, 0.32, 0.105), "roc", teinte(pierre, "roc"), rot=r, biseau=0.025, jeu=0.012)
        for a, b in (((0, 0.10), (0, -0.09)), ((0, 0.06), (0.036, 0.02)), ((0, -0.02), (-0.036, -0.06))):
            for f in (1, -1):
                m.ligne([o + r @ v3(a[0], a[1], 0.056 * f), o + r @ v3(b[0], b[1], 0.056 * f)], [0.010, 0.010], rune, n=4, lueur=2.0)
        m.bille(o + r @ v3(0, 0.165, 0), 0.075, mousse, "foin", ecrase=(1.2, 0.42, 0.9), lisse=False)
    m.poids = TETE
    m.gaine([anneau(1.665, 0.128, 0.146, z=-0.014), anneau(1.705, 0.124, 0.142, z=-0.015)], "#6b5034", "ecorce", lisse=False)
    for s in (-1, 1):
        bois_de_cerf(m, (0.075 * s, 1.715, -0.01), s, 1.05)
    # Bâton noueux, pierre levée flottante gravée.
    o = main_droite(m)
    m.ligne([o + v3(0.016 * np.sin(k * 2.1), 0.016 * np.cos(k * 1.7), z) for k, z in enumerate(np.linspace(-1.04, 0.62, 7))], [0.026, 0.028, 0.025, 0.027, 0.026, 0.028, 0.034], "#5c4630", "ecorce")
    for a in (0.3, 2.4, 4.5):
        d = v3(np.cos(a), np.sin(a), 0)
        m.ligne([o + Z * 0.60, o + d * 0.085 + Z * 0.70, o + d * 0.100 + Z * 0.86, o + d * 0.045 + Z * 0.98], [0.024, 0.019, 0.015, 0.0], "#5c4630", "ecorce", n=5)
    m.boite(o + Z * 0.82, (0.085, 0.070, 0.18), "roc", teinte(pierre, "roc"), rot=tourner("z", 0.5), biseau=0.02)
    m.bille(o + Z * 0.82, 0.056, rune, n=0, lueur=2.2, lisse=False, ecrase=(1.05, 1.05, 1.5))
    return m


def roderic():
    """Roderic le Faucon : seigneur braconnier, manteau de feuilles mortes, faucon à l'épaule."""
    m = Perso(502)
    cuir, roux, creme, or_ = "#6d4527", "#b5581f", "#e0cfa2", "#c99a3f"
    jambes(m, "#4b3a2b", "#3a2517", tige=0.44)
    tronc(m, cuir, gros=1.06)
    jupe(m, cuir, bas=0.54, large=0.238)
    plastron(m, "#7f5a34", bord=or_)
    ceinture(m, "#2f1f15", boucle=or_, gros=1.24)
    bras(m, "#7d6a45", main=PEAU, poignet="#3a2517")
    spalieres(m, "#7f5a34", 1.04, bord=or_)
    cape(m, roux, bas=0.28, large=1.08, dechire=0.14, envers="#5e2c12", col=creme)
    tete(m)
    cheveux(m, "#7a3b1a", longs=True)
    barbe(m, "#7a3b1a", 0.03)
    # Coiffe de fauconnier : bec doré au front, plumes couchées.
    m.poids = TETE
    m.gaine([anneau(y, a, b, z=z, n=11, ouvert=o_) for y, a, b, z, o_ in ((1.560, 0.128, 0.146, -0.014, 64), (1.640, 0.133, 0.152, -0.012, 44), (1.715, 0.118, 0.138, -0.016, 6), (1.775, 0.060, 0.076, -0.022, 0))]
            + [np.tile(v3(0, 1.795, -0.026), (11, 1))], creme, ferme=False, dehors=(0, 0.4, -1), envers=cuir)
    m.ligne([(0, 1.725, 0.100), (0, 1.715, 0.165), (0, 1.672, 0.192), (0, 1.640, 0.180)], [0.044, 0.034, 0.018, 0.0], or_, "fer", n=6)
    for s in (-1, 1):
        m.bille((0.052 * s, 1.722, 0.108), 0.020, "#ffcf3a", n=0, lueur=1.6)
        for k in range(4):
            a = v3((0.105 - 0.008 * k) * s, 1.655 + 0.036 * k, -0.02 - 0.012 * k)
            m.plaque([(0, 0), (0.030, 0.10), (0.012, 0.25), (-0.020, 0.10)], a, v3(0, 1, 0.1), v3(0.42 * s, 0.32 + 0.1 * k, -0.84), 0.010, roux if k % 2 else creme, "tissu")
    # Faucon perché.
    m.poids = rigide("epaule_g")
    o = v3(0.235, 1.485, -0.045)
    m.gaine([anneau(o[1] + y, a, b, x=o[0], z=o[2] + z, n=8) for y, a, b, z in ((0.0, 0.028, 0.034, -0.02), (0.06, 0.058, 0.064, -0.01), (0.14, 0.060, 0.062, 0.01), (0.205, 0.036, 0.040, 0.022))], "#6a4a30", bouts=(1, 1))
    m.bille(o + v3(0, 0.245, 0.030), 0.048, "#4a3222")
    m.ligne([o + v3(0, 0.248, 0.066), o + v3(0, 0.235, 0.102), o + v3(0, 0.214, 0.104)], [0.018, 0.012, 0.0], or_, n=4)
    m.gaine([[o + v3(x, 0.10, 0.052) for x in (-0.030, 0.030)], [o + v3(x, 0.17, 0.060) for x in (-0.034, 0.034)]], creme, ferme=False, dehors=(0, 0, 1))
    for s in (-1, 1):
        m.bille(o + v3(0.026 * s, 0.258, 0.060), 0.011, "#ffcf3a", n=0, lueur=1.2)
        m.plaque([(0, 0), (0.045, -0.06), (0.012, -0.26), (-0.040, -0.08)], o + v3(0.058 * s, 0.165, -0.015), v3(0, 0.25, 0.97), v3(0.12 * s, 0.95, 0.28), 0.014, "#4a3222", "tissu")
    m.plaque([(0, 0), (0.030, -0.10), (0, -0.17), (-0.030, -0.10)], o + v3(0, 0.03, -0.05), X, v3(0, 0.80, 0.60), 0.012, "#4a3222", "tissu")
    P.epee(m, lon=0.88, garde=or_, lame="#d5d9de")
    bouclier(m, roux, or_, creme, "griffe", taille=1.10)
    return m


def aldemar():
    """Aldemar, capitaine de la garde : il a trahi ; son bleu royal est rayé de noir, son écu immense."""
    m = Perso(503)
    bleu, or_, acier, noir = "#2b3f7a", "#d2a349", "#8d939e", "#23222a"
    jambes_armure(m, acier, genou=or_, gros=1.05)
    tronc(m, "#6d727c", "fer", gros=1.04)
    jupe(m, bleu, bas=0.46, large=0.248)
    plastron(m, acier, bord=or_)
    tabard(m, bleu, bas=0.44, bord=or_)
    # Bande noire en travers du tabard : la marque du traître.
    m.poids = DOS
    m.gaine([[(x - 0.028, y, z), (x + 0.028, y + 0.02, z)] for x, y, z in ((-0.085, 1.345, 0.096), (-0.030, 1.23, 0.130), (0.030, 1.10, 0.124), (0.085, 0.975, 0.112))], noir, ferme=False, dehors=(0, 0, 1))
    ceinture(m, noir, boucle=or_, gros=1.27)
    bras_armure(m, acier, coude=or_, gros=1.06)
    spalieres(m, acier, 1.24, bord=or_)
    cape(m, "#1c2a55", bas=0.22, large=1.10, envers=noir, bord=or_, col="#d8d2c2")
    tete(m)
    barbe(m, "#3a2a20", 0.04)
    m.poids = TETE
    # Heaume ouvert à visière relevée, cimier bleu et or.
    a = [anneau(y, p, q, z=z, n=11, ouvert=o_) for y, p, q, z, o_ in ((1.470, 0.122, 0.136, 0.0, 46), (1.560, 0.134, 0.154, -0.004, 48), (1.640, 0.137, 0.158, -0.008, 42), (1.715, 0.120, 0.140, -0.014, 6), (1.780, 0.060, 0.076, -0.018, 0))]
    m.gaine(a + [np.tile(v3(0, 1.80, -0.02), (11, 1))], acier, "fer", ferme=False, dehors=(0, 0.5, -1), envers=NOIR)
    m.gaine([[(-0.125, 1.690, 0.085), (0, 1.695, 0.172), (0.125, 1.690, 0.085)], [(-0.128, 1.770, 0.075), (0, 1.790, 0.185), (0.128, 1.770, 0.075)]], acier, "fer", ferme=False, dehors=(0, 0, 1), envers=NOIR, lisse=False)
    m.gaine([anneau(1.655, 0.1385, 0.160, z=-0.008, n=11, ouvert=44), anneau(1.680, 0.136, 0.157, z=-0.009, n=11, ouvert=40)], or_, "fer", ferme=False, dehors=(0, 0, -1), lisse=False)
    plumet(m, (0, 1.80, -0.01), bleu)
    plumet(m, (0.045, 1.785, -0.02), or_)
    P.epee(m, lon=0.92, large=0.050, garde=or_, lame="#c3c8d0")
    bouclier(m, bleu, or_, or_, "croix", taille=1.42)
    return m


def passeur():
    """Le Passeur : grand et maigre sous son chapeau de jonc, une lanterne au bout de sa perche."""
    m = Perso(504)
    toile, jonc, vert = "#5f726b", "#a08c56", "#a8ffb8"
    robe_longue(m, toile, large=0.275, dechire=0.12, etole="#39443f")
    ceinture(m, "#7a6a44", boucle=None, ep=0.03, gros=1.14)
    bras(m, toile, evase=0.75, jusque=0.70, main="#b9c4a8")
    m.poids = TETE
    m.bille((0, 1.585, 0.02), 0.112, "#10181a", ecrase=(0.9, 1.1, 0.8))
    yeux(m, vert, 0.040, 1.600, 0.112, 0.024)
    cape(m, "#465850", bas=0.14, dechire=0.12, envers="#1a2120")
    capuche(m, "#465850", pelerine=0.10, pointe=0.06, envers="#121817")
    m.poids = TETE
    m.gaine([anneau(1.640, 0.310, 0.310, z=-0.006, n=14), anneau(1.735, 0.190, 0.190, z=-0.006, n=14), anneau(1.850, 0.060, 0.060, z=-0.006, n=14), anneau(1.890, 0, 0, z=-0.006, n=14)], jonc, "foin", envers="#5a4d2e", nuances=[1, 0.88, 0.76])
    for k in range(7):
        a = 2 * np.pi * k / 7
        algue(m, (0.285 * np.cos(a), 1.650, 0.285 * np.sin(a) - 0.006), 0.13 + 0.05 * (k % 3), "#55703f", 0.020)
    m.poids = rigide("dos3")
    # Filet et flotteurs au dos.
    for k in range(4):
        m.bille((-0.12 + 0.08 * k, 1.05 + 0.10 * (k % 2), -0.235), 0.038, "#8a4034" if k % 2 else "#c9a65a", "uni", n=0, lisse=False)
    o = main_droite(m)
    m.ligne([o + v3(0.010 * np.sin(k), 0, z) for k, z in enumerate(np.linspace(-1.05, 1.02, 6))], [0.022] * 6, "#6b5638", "planches")
    m.ligne([o + Z * 1.00, o + v3(-0.02, 0.10, 1.07), o + v3(-0.02, 0.21, 1.02), o + v3(-0.02, 0.24, 0.93)], [0.017, 0.015, 0.012, 0.010], FER_NOIR, "fer", n=5)
    c = o + v3(-0.02, 0.24, 0.80)
    rond = lambda z, r: anneau(c[2] + z, r, x=c[0], y=c[1], n=6, axe="z")  # noqa: E731
    m.gaine([rond(-0.105, 0.066), rond(-0.085, 0.070)], FER_NOIR, "fer", lisse=False, bouts=(1, 1))
    m.gaine([rond(0.075, 0.074), rond(0.130, 0.020)], FER_NOIR, "fer", lisse=False, bouts=(1, 1))
    m.gaine([rond(-0.085, 0.052), rond(0.075, 0.056)], vert, "uni", lisse=False, lueur=2.0)
    for a in np.arange(6) * np.pi / 3 + np.pi / 6:
        d = v3(np.cos(a), np.sin(a), 0) * 0.066
        m.baton(c + d - Z * 0.09, c + d + Z * 0.08, 0.007, FER_NOIR, "fer", n=3)
    return m


def skarn():
    """Skarn, seigneur du gel : armure de glace, couronne de stalactites, peau d'ours et hache givrée."""
    m = Perso(505)
    acier, glace, givre, feu = "#5f7f97", "#9fdcf2", "#e6f6fc", "#7feaff"
    jambes_armure(m, acier, genou=glace, gros=1.12)
    tronc(m, "#3e5568", "fer", gros=1.08)
    jupe(m, "#3b5670", bas=0.46, large=0.256, dechire=0.08)
    tassettes(m, acier, bas=0.68, large=0.246)
    plastron(m, acier, bord=glace)
    bras_armure(m, acier, coude=glace, gros=1.12)
    spalieres(m, acier, 1.30, bord=glace)
    cape(m, "#c3d6e2", bas=0.22, large=1.16, dechire=0.10, envers="#5d7587", col=givre)
    for c, s in COTES:
        m.poids = rigide("epaule_" + c)
        for x, z, h, i in ((0.19, -0.05, 0.36, 0.25), (0.27, -0.03, 0.27, 0.65), (0.23, -0.12, 0.30, 0.35), (0.14, -0.10, 0.22, 0.0)):
            glacon(m, (x * s, 1.42, z), h, 0.052, glace, (i * s, 1, -0.22), 0.55)
    m.poids = DOS
    m.bille((0, 1.22, 0.142), 0.050, feu, n=0, ecrase=(1, 1.4, 0.6), lisse=False, lueur=2.0)
    face(m, "#8fb2c6", regard=feu)
    barbe(m, givre, 0.17)
    m.poids = TETE
    for x in (-0.055, -0.018, 0.022, 0.060):
        glacon(m, (x, 1.44, 0.080), 0.17 - abs(x), 0.020, glace)
    m.gaine([anneau(1.640, 0.130, 0.150, z=-0.010), anneau(1.715, 0.116, 0.135, z=-0.012), anneau(1.775, 0.060, 0.072, z=-0.014), anneau(1.785, 0, 0, z=-0.014)], acier, "fer", lisse=False)
    couronne(m, glace, y=1.665, r=(0.140, 0.160), n=9, haut=0.24, mat="uni", lueur=0.55, evase=0.05)
    o = main_droite(m)
    m.baton(o - Z * 0.45, o + Z * 1.00, 0.027, "#4c5f70")
    for s, k in ((-1, 1.0), (1, 0.62)):
        m.plaque([(0.0, 0.88), (0.07 * s * k, 0.80), (0.26 * s * k, 0.66), (0.33 * s * k, 0.90), (0.25 * s * k, 1.14), (0.06 * s * k, 0.98)], o, X, Z, 0.050, "#7fb6d2", "uni", tranche=givre)
        glacon(m, o + v3(0.24 * s * k, 0, 0.90), 0.15 * k, 0.040, glace, (s, 0, 0), 0.8)
    glacon(m, o + Z * 0.98, 0.26, 0.044, glace, (0, 0, 1), 0.8)
    m.bille(o + Z * 0.90, 0.044, feu, n=0, lueur=2.0, lisse=False)
    return m


def morgane():
    """Morgane la contrebandière : tricorne, crinière rousse, manteau de mer, sac d'or et sabre."""
    m = Perso(506)
    manteau, chemise, or_, rouge, roux = "#1f5560", "#e8dcc0", "#d9a73f", "#a8322a", "#b5461c"
    jambes(m, "#4a3f3a", "#2b1c14", tige=0.50)
    tronc(m, chemise, gros=0.98)
    jupe(m, manteau, bas=0.40, large=0.262, etages=4, envers=rouge)
    # Pans du manteau ouverts sur la chemise.
    m.poids = DOS
    for s in (-1, 1):
        m.gaine([[(0.052 * s, y, z + 0.020), (0.120 * s, y, z + 0.004), (0.172 * s * k, y, 0.03)] for y, z, k in ((1.40, 0.060, 0.80), (1.30, 0.100, 1.08), (1.15, 0.112, 1.0), (1.00, 0.104, 0.94), (0.90, 0.106, 0.98))],
                manteau, ferme=False, dehors=(0.4 * s, 0, 1), envers=rouge)
        m.gaine([[(0.044 * s, y, z + 0.026), (0.068 * s, y, z + 0.022)] for y, z in ((1.40, 0.060), (1.30, 0.100), (1.15, 0.112), (1.00, 0.104), (0.90, 0.106))], or_, ferme=False, dehors=(0, 0, 1))
        for y in (1.27, 1.17, 1.07):
            m.bille((0.092 * s, y, 0.128), 0.014, or_, "fer", n=0)
    ceinture(m, rouge, boucle=None, ep=0.085, gros=1.14)
    pan(m, rigide("cuisse_g"), [(0.10, 0.92, 0.110), (0.125, 0.78, 0.165), (0.150, 0.62, 0.190)], (0.035, 0.045, 0.030), rouge)
    bras(m, manteau, main=PEAU, poignet=rouge)
    spalieres(m, or_, 0.72)
    tete(m)
    m.poids = TETE
    # Longue crinière rousse.
    cheveux(m, roux, longs=True)
    m.poids = lambda p: P.CAPE(p)
    for k in range(7):
        x = -0.135 + 0.045 * k
        m.ligne([(x * 0.7, 1.60, -0.13), (x, 1.44, -0.185), (x * 1.25, 1.27, -0.215 - 0.02 * (k % 2)), (x * 1.3, 1.10 + 0.03 * (k % 3), -0.225)], [0.040, 0.046, 0.036, 0.0], roux, "uni", n=5)
    m.poids = TETE
    m.poly([(0.018, 1.600, 0.131), (0.066, 1.600, 0.118), (0.066, 1.638, 0.118), (0.018, 1.638, 0.131)], "uni", teinte(NOIR, "uni"))
    m.gaine([anneau(1.655, 0.123, 0.141, z=-0.010), anneau(1.705, 0.119, 0.137, z=-0.012)], rouge)
    noir = "#2c2224"
    a = np.arange(12) * 2 * np.pi / 12 + np.pi / 2
    aile_ = np.array([[0.255 * np.cos(t) * (1 + 0.10 * np.cos(3 * (t - np.pi / 2))), 1.70 + 0.075 * (1 - np.cos(3 * (t - np.pi / 2))), 0.265 * np.sin(t) * (1 + 0.10 * np.cos(3 * (t - np.pi / 2))) - 0.01] for t in a])
    base = np.array([[0.128 * np.cos(t), 1.695, 0.146 * np.sin(t) - 0.01] for t in a])
    m.gaine([aile_, base], noir, envers=noir, lisse=False)
    m.ligne(list(aile_) + [aile_[0]], [0.011] * 13, or_, n=4)
    m.gaine([anneau(1.690, 0.129, 0.147, z=-0.010, n=12), anneau(1.785, 0.098, 0.112, z=-0.012, n=12), anneau(1.800, 0, 0, z=-0.012, n=12)], noir)
    m.ligne([(-0.13, 1.76, -0.02), (-0.20, 1.90, -0.09), (-0.17, 1.96, -0.23), (-0.10, 1.90, -0.33)], [0.014, 0.040, 0.034, 0.0], "#efe8d8", "tissu", n=5)
    # Sac d'or à la hanche, plein à craquer.
    m.poids = rigide("dos3")
    m.bille((0.06, 1.16, -0.265), 0.165, "#a87f4a", "tissu", ecrase=(1.0, 1.1, 0.85))
    m.gaine([anneau(1.325, 0.050, x=0.06, z=-0.25, n=8), anneau(1.385, 0.092, x=0.06, z=-0.25, n=8)], "#a87f4a", envers=or_)
    for x, y, z in ((0.03, 1.39, -0.25), (0.09, 1.39, -0.23), (0.07, 1.40, -0.29), (0.02, 1.38, -0.21), (0.12, 1.37, -0.28)):
        m.bille((x, y, z), 0.032, "#ffcf4a", "uni", n=0, ecrase=(1, 0.5, 1), lueur=0.35)
    o = main_droite(m)
    m.baton(o - Z * 0.09, o + Z * 0.09, 0.022, CUIR_SOMBRE, "tissu")
    m.ligne([o + v3(0, 0, -0.10), o + v3(-0.085, 0, -0.05), o + v3(-0.095, 0, 0.05), o + v3(-0.02, 0, 0.105)], [0.014, 0.017, 0.017, 0.014], or_, "fer", n=5)
    m.plaque([(0.022, 0.10), (0.030, 0.42), (0.000, 0.72), (-0.075, 0.96), (-0.090, 0.72), (-0.060, 0.42), (-0.030, 0.10)], o, X, Z, 0.020, "#c3c8d0", tranche="#eef1f4")
    return m


def octave():
    """Le légat Octave : cuirasse d'or musclée, cimier rouge en éventail, aigle au bout de la hampe."""
    m = Perso(507)
    or_, rouge, cuir, pourpre, ivoire = "#c99c48", "#a02c25", "#5c3a24", "#6d2447", "#e6dcc4"
    membres(m, "#c9c2a2", maigre=0.90, bras_nus=False)
    for c, s in COTES:
        m.poids = P.liens_jambe(c)
        m.gaine([anneau(y, r, x=0.105 * s, z=-0.004, n=8) for y, r in ((0.50, 0.076), (0.44, 0.078), (0.30, 0.076), (0.12, 0.058))], or_, "fer", lisse=False, envers=NOIR)
    tronc(m, ivoire)
    jupe(m, ivoire, bas=0.56, large=0.230)
    # Lanières de cuir ferrées par-dessus la tunique.
    m.poids = liens_jupe
    for k in range(14):
        a = 2 * np.pi * k / 14
        d = v3(np.cos(a), 0, np.sin(a))
        rs = [[d * v3(r, 0, r * 0.88) + v3(-d[2] * w, y, d[0] * w - 0.02) for w in (-0.030, 0.030)] for y, r in ((0.93, 0.160), (0.80, 0.196), (0.64, 0.240))]
        m.gaine(rs, cuir if k % 2 else rouge, ferme=False, dehors=d, envers=cuir)
        m.bille(d * v3(0.240, 0, 0.212) + v3(0, 0.655, -0.02), 0.022, or_, "fer", n=0)
    plastron(m, or_, bord="#8a6528")
    m.poids = DOS
    for s in (-1, 1):
        m.bille((0.068 * s, 1.265, 0.112), 0.068, or_, "fer", ecrase=(1.1, 0.8, 0.45))
        for y in (1.155, 1.085):
            m.bille((0.038 * s, y, 0.118), 0.040, or_, "fer", ecrase=(1, 0.8, 0.45))
    bras(m, ivoire, avant="#c9c2a2", main="#c9c2a2", poignet=or_)
    spalieres(m, or_, 1.12, bord="#8a6528")
    cape(m, rouge, bas=0.20, large=1.12, envers="#5e1815", bord=or_)
    crane(m, yeux="#ffc23a")
    m.poids = TETE
    # Casque à couvre-joues, cimier transversal.
    a = [anneau(y, p, q, z=z, n=11, ouvert=o_) for y, p, q, z, o_ in ((1.450, 0.118, 0.130, -0.008, 52), (1.550, 0.130, 0.150, -0.008, 50), (1.640, 0.135, 0.156, -0.008, 44), (1.715, 0.119, 0.139, -0.014, 4), (1.782, 0.058, 0.074, -0.018, 0))]
    m.gaine(a + [np.tile(v3(0, 1.80, -0.02), (11, 1))], or_, "fer", ferme=False, dehors=(0, 0.5, -1), envers=NOIR)
    m.gaine([anneau(1.655, 0.142, 0.166, z=-0.008, n=11, ouvert=40), anneau(1.685, 0.136, 0.158, z=-0.010, n=11, ouvert=34)], "#8a6528", "fer", ferme=False, dehors=(0, 0, 1), lisse=False)
    eventail = [(np.cos(t), np.sin(t)) for t in np.linspace(-0.12, np.pi + 0.12, 11)]
    for z, f in ((0.022, 1), (-0.052, -1)):
        m.gaine([[(0.118 * c, 1.680 + 0.112 * s, z) for c, s in eventail], [(0.235 * c, 1.690 + 0.235 * s, z) for c, s in eventail]], rouge, ferme=False, dehors=(0, 0, f))
    m.gaine([[(0.235 * c, 1.690 + 0.235 * s, 0.022) for c, s in eventail], [(0.235 * c, 1.690 + 0.235 * s, -0.052) for c, s in eventail]], "#c23a30", ferme=False, dehors=(0, 1, 0))
    # Aigle des légions déchues.
    o = main_droite(m)
    m.baton(o - Z * 1.04, o + Z * 0.86, 0.022, "#5c3a24")
    m.bloc(o + Z * 0.50, (0.30, 0.020, 0.24), rouge, "tissu")
    m.bloc(o + Z * 0.50, (0.34, 0.012, 0.030), or_, "fer")
    m.gaine([[o + v3(x, y, 0.44) for x in (-0.13, 0.13)] for y in (0.012, 0.013)], or_, ferme=False)
    m.bille(o + Z * 0.90, 0.044, or_, "fer", n=0)
    m.bille(o + v3(0, 0, 1.02), 0.060, or_, "fer", ecrase=(0.8, 0.8, 1.3))
    m.bille(o + v3(0, 0.030, 1.13), 0.036, or_, "fer")
    m.ligne([o + v3(0, 0.055, 1.135), o + v3(0, 0.100, 1.115)], [0.016, 0.0], "#8a6528", "fer", n=4)
    for s in (-1, 1):
        m.plaque([(0, 0), (0.10 * s, 0.10), (0.26 * s, 0.17), (0.24 * s, 0.05), (0.19 * s, -0.05), (0.10 * s, -0.09), (0.02 * s, -0.07)], o + v3(0.03 * s, 0, 1.04), X, Z, 0.022, or_)
    return m


def pleureuse():
    """La Pleureuse : longue robe de deuil, voile de cendre, deux filets de larmes qui luisent."""
    m = Perso(508)
    robe, voile, chair, larme = "#b9c4c4", "#5a666c", "#cfd8d2", "#8effea"
    tronc(m, robe, gros=0.94)
    m.poids = P.liens_spectre
    rs = [anneau(y, a, a * 0.88, z=-0.02 - 0.05 * k, n=14) for k, (y, a) in enumerate(((0.86, 0.145), (0.68, 0.190), (0.46, 0.236), (0.24, 0.276), (0.04, 0.300)))]
    rs[-1][:, 1] += m.r.uniform(-0.09, 0.10, 14) * (np.arange(14) % 2 * 2 - 1)
    m.gaine(rs, robe, envers="#6b7a7e", nuances=[1, 0.92, 0.82, 0.70])
    bras(m, robe, evase=0.95, jusque=0.70, main=chair, doublure="#6b7a7e")
    griffes(m, chair, 0.10, 4)
    ceinture(m, "#7d8a8c", boucle=larme, ep=0.04, gros=0.99)
    face(m, chair, gueule="#1d2a30", regard=larme, menton=0.03)
    m.poids = TETE
    for s in (-1, 1):
        m.ligne([(0.046 * s, 1.592, 0.130), (0.052 * s, 1.540, 0.122), (0.050 * s, 1.485, 0.108), (0.046 * s, 1.440, 0.100)], [0.010, 0.011, 0.012, 0.0], larme, n=4, lueur=2.0)
    # Longs cheveux blancs et voile.
    for k in range(10):
        a = 0.75 + 4.8 * k / 9
        d = v3(np.sin(a), 0, np.cos(a))
        algue(m, v3(0, 1.72, -0.015) + d * v3(0.110, 0, 0.128), 0.42 + 0.10 * (k % 3), "#e6ebe6", 0.030)
    m.gaine([anneau(y, a, b, z=z, n=13, ouvert=o_) for y, a, b, z, o_ in ((1.30, 0.250, 0.235, -0.050, 62), (1.46, 0.190, 0.196, -0.030, 58), (1.60, 0.158, 0.176, -0.012, 54), (1.71, 0.138, 0.158, -0.014, 36), (1.785, 0.070, 0.085, -0.020, 0))]
            + [np.tile(v3(0, 1.805, -0.022), (13, 1))], voile, ferme=False, dehors=(0, 0.4, -1), envers="#363f44")
    cape(m, voile, bas=0.10, large=1.05, dechire=0.16, envers="#363f44", n=11)
    couronne(m, "#8d8266", y=1.725, r=(0.132, 0.150), n=10, haut=0.075, mat="ecorce", evase=0.045)
    return m


def connetable():
    """Le connétable d'Obsidienne : forteresse de verre noir, marteau de runes, tours sur les épaules."""
    m = Perso(509)
    verre, arete, or_, feu = "#262230", "#5a4a78", "#8f7a4a", "#b45cff"
    jambes_armure(m, verre, genou=or_, gros=1.20)
    tronc(m, "#1a1722", "fer", gros=1.12)
    jupe(m, "#3b1d4a", bas=0.42, large=0.270)
    tassettes(m, verre, bas=0.64, large=0.260)
    plastron(m, verre, bord=or_)
    bras_armure(m, verre, coude=or_, gros=1.22)
    spalieres(m, verre, 1.38, bord=or_)
    cape(m, "#33183f", bas=0.18, large=1.18, envers="#170b1e", bord=or_)
    # Une tour crénelée sur chaque épaule.
    for c, s in COTES:
        m.poids = rigide("epaule_" + c)
        o = v3(0.225 * s, 1.47, -0.055)
        m.gaine([anneau(o[1], 0.092, x=o[0], z=o[2], n=8), anneau(o[1] + 0.13, 0.078, x=o[0], z=o[2], n=8), anneau(o[1] + 0.135, 0.098, x=o[0], z=o[2], n=8), anneau(o[1] + 0.180, 0.098, x=o[0], z=o[2], n=8)],
                verre, "fer", lisse=False, envers=NOIR)
        for k in range(4):
            a = np.pi / 4 + k * np.pi / 2
            m.bloc(o + v3(0.082 * np.cos(a), 0.205, 0.082 * np.sin(a)), (0.050, 0.055, 0.050), arete, "fer", rot=tourner("y", -a))
        for f in (0.0, np.pi):
            m.bloc(o + v3(0.080 * np.sin(f), 0.070, 0.080 * np.cos(f)), (0.024, 0.060, 0.016), feu, lueur=2.0)
    m.poids = DOS
    m.plaque([(0, 0), (0.050, 0.05), (0.036, 0.09), (0, 0.065), (-0.036, 0.09), (-0.050, 0.05), (0, -0.09)], v3(0, 1.21, 0.150), X, v3(0, 1, 0), 0.016, or_)
    m.bille((0, 1.225, 0.158), 0.026, feu, n=0, lueur=2.0, lisse=False)
    heaume(m, verre, laiton=or_, plume=None, yeux=feu)
    couronne(m, or_, y=1.700, r=(0.137, 0.157), n=6, haut=0.09, devant=1.9)
    plumet(m, (0, 1.80, -0.02), "#6a2f8a")
    o = main_droite(m)
    m.baton(o - Z * 0.55, o + Z * 0.90, 0.030, "#2a2130")
    for k in (-0.40, -0.20, 0.35):
        m.gaine([anneau(o[2] + k - 0.018, 0.037, x=o[0], y=o[1], axe="z", n=7), anneau(o[2] + k + 0.018, 0.037, x=o[0], y=o[1], axe="z", n=7)], or_, "fer", lisse=False)
    m.boite(o + Z * 0.92, (0.48, 0.21, 0.22), "fer", teinte(verre, "fer"), biseau=0.045)
    for s in (-1, 1):
        m.boite(o + v3(0.225 * s, 0, 0.92), (0.055, 0.235, 0.245), "fer", teinte(or_, "fer"), biseau=0.02)
        m.bloc(o + v3(0, 0.108 * s, 0.92), (0.20, 0.010, 0.030), feu, lueur=2.0)
        m.bloc(o + v3(0, 0.108 * s, 0.92), (0.030, 0.010, 0.130), feu, lueur=2.0)
    m.ligne([o + Z * 1.02, o + Z * 1.20], [0.055, 0.0], or_, "fer", n=5)
    return m


# --- Les boss -----------------------------------------------------------------------------------------


def malgrave():
    """Malgrave le nécromancien : mitre d'ossements, étole brodée de crânes, bâton à trois têtes."""
    m = Perso(601)
    robe, noir, or_, vert = "#2f5540", "#22352a", "#b39c4c", "#5dff4a"
    robe_longue(m, robe, large=0.310, etole="#141a16", bord=or_)
    m.poids = liens_jupe
    for y, z in ((0.80, 0.162), (0.62, 0.208), (0.44, 0.240)):
        m.bille((0, y, z), 0.040, OS_BLANC, ecrase=(1, 1.1, 0.7))
        for s in (-1, 1):
            m.bille((0.014 * s, y + 0.004, z + 0.026), 0.010, vert, n=0, lueur=1.8)
    ceinture(m, or_, boucle=vert, gros=1.20, ep=0.055)
    bras(m, robe, evase=0.95, jusque=0.70, main=OS_BLANC, doublure="#1f5a2c")
    griffes(m, OS_BLANC, 0.09, 4)
    plastron(m, "#4b5a44", bord=or_)
    m.poids = DOS
    m.bille((0, 1.21, 0.136), 0.050, vert, n=0, ecrase=(1, 1.3, 0.6), lisse=False, lueur=2.0)
    cape(m, noir, bas=0.12, large=1.20, dechire=0.10, envers="#1f5a2c", n=11)
    crane(m, yeux=vert)
    # Grand col dressé derrière la tête.
    m.poids = rigide("dos3")
    m.gaine([anneau(1.370, 0.150, 0.125, z=-0.045, n=11, ouvert=70), anneau(1.52, 0.225, 0.195, z=-0.060, n=11, ouvert=76), anneau(1.70, 0.285, 0.225, z=-0.085, n=11, ouvert=88)], noir, ferme=False,
            dehors=(0, 0.2, -1), envers="#1f5a2c")
    spalieres(m, "#4b5a44", 1.05, bord=or_)
    for c, s in COTES:
        m.poids = rigide("epaule_" + c)
        m.bille((0.225 * s, 1.480, -0.05), 0.078, OS_BLANC, ecrase=(0.9, 1, 1.05))
        for t in (-1, 1):
            m.bille((0.225 * s + 0.030 * t, 1.488, 0.016), 0.020, vert, n=0, lueur=2.0)
            corne(m, (0.225 * s + 0.055 * t, 1.525, -0.06), t, 0.55, "#8d8268")
    m.poids = TETE
    # Mitre d'os : lames dressées, gemme verte.
    m.gaine([anneau(1.665, 0.126, 0.144, z=-0.012, n=11), anneau(1.735, 0.134, 0.150, z=-0.012, n=11)], or_, "fer", lisse=False, envers=noir)
    for k in range(9):
        a = np.pi / 2 + (k - 4) * 0.68
        d = v3(np.cos(a), 0, np.sin(a))
        h = 0.36 - 0.045 * abs(k - 4)
        o = v3(0.128 * d[0], 1.715, 0.145 * d[2] - 0.012)
        m.ligne([o, o + d * 0.025 + v3(0, h * 0.5, 0), o + d * -0.012 + v3(0, h, -0.02)], [0.036, 0.030, 0.0], OS_BLANC if k % 2 == 0 else "#b8ad8a", n=5)
    m.bille((0, 1.745, 0.150), 0.036, vert, n=0, ecrase=(0.8, 1.4, 0.6), lueur=2.2, lisse=False)
    o = main_droite(m)
    m.ligne([o + v3(0.014 * np.sin(k * 2.1), 0.014 * np.cos(k * 1.7), z) for k, z in enumerate(np.linspace(-1.02, 0.74, 7))], [0.027, 0.029, 0.026, 0.028, 0.027, 0.030, 0.038], "#3a2f28", "ecorce")
    gros_crane(m, o + Z * 0.86, 0.115, vert, 1.0)
    for s in (-1, 1):
        gros_crane(m, o + v3(0.13 * s, 0, 0.66), 0.070, vert)
    for x, h, r in ((0, 0.30, 0.070), (0.055, 0.20, 0.045), (-0.055, 0.20, 0.045)):
        m.ligne([o + v3(x, 0, 0.94), o + v3(x * 1.4, 0.02, 0.94 + h * 0.5), o + v3(x * 0.7, 0, 0.94 + h)], [r * 0.8, r, 0.0], vert, n=5, lueur=1.8)
    return m


def malgrave_releve():
    """Malgrave le Relevé : la robe pourrie s'ouvre sur ses côtes, le feu vert l'habite, la mitre est brisée."""
    m = Perso(602)
    robe, noir, vert, os_ = "#40553a", "#26332a", "#9dff3a", "#cfc7a0"
    membres(m, os_, maigre=0.62)
    m.poids = DOS
    m.gaine([anneau(y, r, z=-0.030, n=7) for y, r in ((0.84, 0.050), (1.10, 0.042), (1.44, 0.040))], os_, "uni")
    # Cage thoracique ouverte sur un brasier vert.
    m.gaine([anneau(y, a, b, z=-0.012, n=9) for y, a, b in ((0.98, 0.02, 0.02), (1.06, 0.085, 0.062), (1.18, 0.112, 0.080), (1.30, 0.090, 0.066), (1.38, 0.02, 0.02))], vert, "uni", lueur=1.7)
    for y, a, b in ((1.045, 0.120, 0.090), (1.105, 0.142, 0.104), (1.165, 0.158, 0.114), (1.225, 0.168, 0.120), (1.285, 0.166, 0.116), (1.340, 0.150, 0.102)):
        t = np.linspace(np.pi / 2 + 0.18, np.pi / 2 + 2 * np.pi - 0.18, 12)
        m.ligne([(a * np.cos(q), y + 0.022 * np.sin(q), -0.015 + b * np.sin(q)) for q in t], [0.015] * 12, os_, n=5)
    m.poids = P.liens_jambe("g")
    jupe(m, robe, bas=0.16, large=0.300, etages=4, dechire=0.30, envers="#16301a")
    ceinture(m, "#8a7a3a", boucle=vert, gros=1.10)
    for c, s in COTES:
        m.poids = P.liens_bras(c)
        a = [anneau(x * s, r, y=y, z=z, n=9, axe="x") for x, r, y, z in ((0.10, 0.092, 1.322, -0.030), (0.19, 0.098, 1.342, -0.055), (0.34, 0.110, 1.335, -0.066), (0.52, 0.150, 1.30, -0.067))]
        a[-1][:, 0] += m.r.uniform(-0.07, 0.07, 9)
        m.gaine(a, robe, envers="#16301a")
        m.poids = rigide("epaule_" + c)
        flamme(m, (0.20 * s, 1.41, -0.05), 0.30, 0.070, vert, "#efffb0", (0, 0, -0.12))
    griffes(m, os_, 0.14, 4)
    cape(m, noir, bas=0.12, large=1.22, dechire=0.26, envers="#1f5a2c", n=13)
    crane(m, yeux=vert, couleur=os_)
    m.poids = TETE
    m.gaine([anneau(1.665, 0.126, 0.144, z=-0.012, n=11), anneau(1.715, 0.130, 0.148, z=-0.012, n=11)], "#8a7a3a", "fer", lisse=False, envers=noir)
    for k in range(9):
        a = np.pi / 2 + (k - 4) * 0.68
        d = v3(np.cos(a), 0, np.sin(a))
        h = (0.30, 0.10, 0.26, 0.16, 0.34, 0.08, 0.13, 0.27, 0.09)[k]
        o = v3(0.128 * d[0], 1.700, 0.145 * d[2] - 0.012)
        m.ligne([o, o + d * 0.03 + v3(0, h, 0)], [0.036, 0.0 if h > 0.12 else 0.022], os_, n=5)
    for x, z, h, r in ((0, -0.02, 0.36, 0.085), (0.07, -0.06, 0.26, 0.055), (-0.07, -0.05, 0.28, 0.055)):
        flamme(m, (x, 1.75, z), h, r, vert, "#efffb0", (0, 0, -0.10))
    o = main_droite(m)
    m.ligne([o + v3(0.018 * np.sin(k * 2.1), 0.018 * np.cos(k * 1.7), z) for k, z in enumerate(np.linspace(-1.00, 0.72, 7))], [0.026, 0.028, 0.025, 0.027, 0.026, 0.030, 0.034], "#3a2f28", "ecorce")
    # Lame de faux faite d'une échine : le bâton brisé est devenu une arme.
    m.plaque([(0.0, 0.66), (-0.16, 0.80), (-0.36, 0.80), (-0.58, 0.64), (-0.38, 0.92), (-0.14, 0.95), (0.03, 0.82)], o, X, Z, 0.030, os_, "uni", tranche=vert)
    gros_crane(m, o + Z * 0.80, 0.100, vert, 0.9)
    return m


def reine_brumes():
    """La Reine des Brumes : traîne qui se perd en brouillard, couronne de givre, voile de cheveux pâles."""
    m = Perso(603)
    robe, brume, chair, lueur, or_ = "#6f93b8", "#cfe4f0", "#dbe9ee", "#9fe8ff", "#c9d8e8"
    tronc(m, robe, gros=0.92)
    m.poids = P.liens_spectre
    rs = [anneau(y, a, a * (0.86 + 0.10 * k), z=-0.02 - 0.085 * k, n=16) for k, (y, a) in enumerate(((0.86, 0.142), (0.68, 0.196), (0.46, 0.262), (0.24, 0.330), (0.05, 0.400)))]
    rs[-1][:, 1] += m.r.uniform(-0.05, 0.07, 16) * (np.arange(16) % 2 * 2 - 1)
    m.gaine(rs, robe, envers=brume, nuances=[1.0, 1.12, 1.30, 1.50])
    # Volutes de brume autour de la traîne.
    for k in range(9):
        a = 2 * np.pi * k / 9 + 0.2
        d = v3(np.cos(a), 0, np.sin(a))
        o = d * 0.36 + v3(0, 0.10 + 0.03 * (k % 2), -0.32)
        m.bille(o, 0.120 - 0.018 * (k % 3), brume, ecrase=(1.4, 0.62, 1.2), lueur=0.25)
    m.poids = liens_jupe
    m.gaine([[(x * w, y, -0.02 + z) for x in (-1, 0, 1)] for y, w, z in ((0.93, 0.045, 0.118), (0.84, 0.052, 0.134), (0.60, 0.075, 0.200), (0.36, 0.095, 0.262))], or_, ferme=False, dehors=(0, 0, 1))
    ceinture(m, or_, boucle=lueur, ep=0.045, gros=0.98)
    bras(m, robe, evase=1.25, jusque=0.70, main=chair, doublure="#48688c")
    m.poids = DOS
    m.gaine([anneau(1.445, 0.088, 0.088, z=-0.010), anneau(1.40, 0.165, 0.130, z=-0.022), anneau(1.33, 0.212, 0.150, z=-0.030)], brume, "foin", lisse=False)
    m.bille((0, 1.335, 0.108), 0.030, lueur, n=0, lueur=2.0, lisse=False)
    tete(m, chair)
    yeux(m, lueur, 0.040, 1.612, 0.127, 0.019)
    m.poids = TETE
    cheveux(m, brume, longs=True)
    m.poids = P.CAPE
    for k in range(9):
        x = -0.17 + 0.0425 * k
        m.ligne([(x * 0.6, 1.62, -0.13), (x, 1.42, -0.19), (x * 1.25, 1.15, -0.235 - 0.02 * (k % 2)), (x * 1.4, 0.86 + 0.05 * (k % 3), -0.27)], [0.042, 0.050, 0.042, 0.0], brume, "uni", n=5)
    cape(m, "#a9c7dc", bas=0.10, large=1.10, dechire=0.10, envers=robe, n=11)
    couronne(m, lueur, y=1.700, r=(0.124, 0.142), n=9, haut=0.26, mat="uni", lueur=0.9, devant=1.55, evase=0.055)
    # Sceptre : un croissant de lune.
    o = main_droite(m)
    m.baton(o - Z * 0.50, o + Z * 0.62, 0.019, or_, "fer")
    t = np.linspace(0.75, 2 * np.pi - 0.75, 9)
    m.ligne([o + v3(0.135 * np.sin(q), 0, 0.78 - 0.135 * np.cos(q + np.pi)) for q in t], [0.0, 0.016, 0.026, 0.034, 0.038, 0.034, 0.026, 0.016, 0.0], lueur, n=6, lueur=0.9)
    m.bille(o + Z * 0.80, 0.046, "#ffffff", n=0, lueur=2.0, lisse=False)
    return m


def vorgrim():
    """Vorgrim le Briseur : colosse borgne au crâne rasé, mâchoire de fer, barbe tressée, marteau de siège."""
    m = Perso(604)
    chair, cuir, fer, roux, sang = "#a87a5c", "#4c3020", "#6a6e76", "#8f3a17", "#8a2a20"
    jambes_armure(m, fer, genou="#8a6528", gros=1.10)
    torse(m, chair, maigre=1.22)
    membres(m, chair, maigre=1.26, jambes_nues=False)
    jupe(m, "#5d3a26", bas=0.50, large=0.268, mat="foin", lisse=False)
    ceinture(m, cuir, boucle=fer, gros=1.32, ep=0.10)
    bras_armure(m, fer, coude=fer, gros=1.12)
    # Peintures de guerre, baudriers, énorme épaulière cloutée d'un seul côté.
    m.poids = DOS
    for s in (-1, 1):
        m.gaine([[p + v3(-0.030, 0, 0), p + v3(0.030, 0, 0)] for p in (v3(0.13 * s, 1.41, 0.05), v3(0.07 * s, 1.30, 0.148), v3(-0.03 * s, 1.16, 0.142), v3(-0.13 * s, 1.00, 0.108))], cuir, ferme=False, dehors=(0, 0, 1))
    m.bille((0, 1.215, 0.158), 0.052, fer, "fer", n=0, ecrase=(1, 1, 0.5), lisse=False)
    m.poids = rigide("epaule_g")
    m.bille((0.225, 1.385, -0.05), 0.172, fer, "fer", n=1, ecrase=(1, 0.85, 1), lisse=False)
    for x, y, z in ((0.225, 1.55, -0.05), (0.33, 1.49, -0.05), (0.27, 1.49, 0.07), (0.27, 1.49, -0.17), (0.14, 1.51, 0.04)):
        d = v3(x - 0.225, y - 1.385, z + 0.05)
        m.ligne([v3(0.225, 1.385, -0.05) + d * 0.85, v3(0.225, 1.385, -0.05) + d * 1.65], [0.036, 0.0], "#b9b3a8", "fer", n=5)
    m.poids = rigide("dos3")
    m.gaine([anneau(1.335, 0.270, 0.180, z=-0.045, phase=0), anneau(1.41, 0.250, 0.172, z=-0.045, phase=0), anneau(1.455, 0.130, 0.110, z=-0.03, phase=0)], "#4a3a2c", "foin", lisse=False)
    face(m, chair, regard="#ffd23a")
    m.poids = TETE
    # Bandeau sur l'œil gauche, mâchoire de fer, crête rousse, barbe à deux tresses.
    m.poly([(0.018, 1.582, 0.136), (0.080, 1.582, 0.116), (0.080, 1.638, 0.116), (0.018, 1.638, 0.138)], "uni", teinte(NOIR, "uni"))
    m.gaine([anneau(1.622, 0.116, 0.134, z=-0.006), anneau(1.640, 0.115, 0.133, z=-0.007)], NOIR)
    m.gaine([anneau(1.440, 0.090, 0.104, z=0.022, n=9, ouvert=0, phase=0), anneau(1.500, 0.106, 0.120, z=0.012, n=9, ouvert=0), anneau(1.545, 0.106, 0.120, z=0.006, n=9, ouvert=0)], fer, "fer", lisse=False, envers=NOIR)
    for x in (-0.05, -0.017, 0.017, 0.05):
        m.ligne([(x, 1.540, 0.126 - 2 * x * x), (x, 1.585, 0.134 - 2 * x * x)], [0.013, 0.0], "#d8d2c2", "fer", n=4)
    ligne = ((1.70, 0.135, 0.07), (1.80, 0.090, 0.12), (1.88, 0.0, 0.15), (1.84, -0.11, 0.14), (1.70, -0.190, 0.11), (1.56, -0.200, 0.07))
    m.gaine([[(-0.026, y - h * 0.8, z * 0.84), (-0.010, y, z), (0.010, y, z), (0.026, y - h * 0.8, z * 0.84)] for y, z, h in ligne], roux, "foin", lisse=False, bouts=(1, 1))
    for s in (-1, 1):
        m.ligne([(0.040 * s, 1.455, 0.100), (0.058 * s, 1.360, 0.150), (0.052 * s, 1.250, 0.175)], [0.040, 0.034, 0.022], roux, "foin", n=6)
        m.bille((0.052 * s, 1.235, 0.177), 0.030, fer, "fer", n=0, lisse=False)
    # Marteau de siège : un bloc de tour au bout d'une poutre.
    o = main_droite(m)
    m.baton(o - Z * 0.60, o + Z * 0.98, 0.034, "#5c3f28", n=7)
    m.boite(o + Z * 0.96, (0.62, 0.30, 0.31), "roc", teinte("#7d7a74", "roc"), biseau=0.05, jeu=0.012)
    for x in (-0.20, 0.20):
        m.boite(o + v3(x, 0, 0.96), (0.075, 0.325, 0.335), "fer", teinte(fer, "fer"), biseau=0.02)
    for x in (-0.325, 0.325):
        for y, z in ((0.075, 0.07), (-0.075, 0.07), (0.075, -0.08), (-0.075, -0.08)):
            m.ligne([o + v3(x, y, 0.96 + z), o + v3(x * 1.24, y, 0.96 + z)], [0.032, 0.0], "#b9b3a8", "fer", n=4)
    return m


def amiral():
    """L'Amiral Noyé : habit de cour rongé de sel, bicorne, barbe de tentacules, ancre sur l'épaule."""
    m = Perso(605)
    habit, or_, chair, algue_, lueur = "#1f4a55", "#b99a4e", "#7fa89a", "#4a7a4e", "#5affd8"
    jambes(m, "#cfc9b0", "#22282a", tige=0.46)
    tronc(m, "#d3ccb2", gros=1.04)
    jupe(m, habit, bas=0.36, large=0.285, etages=4, dechire=0.10, envers="#7d2f2a")
    m.poids = DOS
    for s in (-1, 1):
        m.gaine([[(0.040 * s, y, z + 0.026), (0.115 * s, y, z + 0.012), (0.182 * s * k, y, 0.03)] for y, z, k in ((1.40, 0.064, 0.80), (1.30, 0.106, 1.08), (1.15, 0.118, 1.0), (1.00, 0.110, 0.94), (0.90, 0.112, 0.98))],
                habit, ferme=False, dehors=(0.4 * s, 0, 1), envers="#7d2f2a")
        m.gaine([[(0.030 * s, y, z + 0.032), (0.062 * s, y, z + 0.027)] for y, z in ((1.40, 0.064), (1.30, 0.106), (1.15, 0.118), (1.00, 0.110), (0.90, 0.112))], or_, ferme=False, dehors=(0, 0, 1))
        for y in (1.28, 1.20, 1.12, 1.04):
            m.gaine([[(x * s, y + d, 0.146 - 0.35 * (x - 0.05) ** 1.0) for x in (0.065, 0.105, 0.140)] for d in (-0.010, 0.010)], or_, ferme=False, dehors=(0.3 * s, 0, 1))
    ceinture(m, "#2a2023", boucle=or_, gros=1.24, ep=0.06)
    bras(m, habit, main=chair, poignet=or_, evase=0.20)
    griffes(m, "#d8cdb6", 0.07, 3)
    # Épaulettes à franges.
    for c, s in COTES:
        m.poids = rigide("epaule_" + c)
        o = v3(0.215 * s, 1.425, -0.050)
        m.bille(o, 0.112, or_, "fer", ecrase=(1.15, 0.42, 1.05), lisse=False)
        for k in range(8):
            a = -0.9 + 1.8 * k / 7
            p = o + v3(0.122 * np.cos(a) * s, -0.012, 0.112 * np.sin(a))
            m.ligne([p, p - v3(-0.012 * s, 0.095, 0)], [0.017, 0.012], or_, n=4)
        for x in (0.15, 0.28):
            algue(m, (x * s, 1.40, 0.055), 0.30, algue_, 0.026)
    cape(m, "#183a42", bas=0.18, large=1.14, dechire=0.18, envers="#0d2227", n=11)
    face(m, chair, regard=lueur)
    m.poids = TETE
    # Barbe de tentacules.
    for k in range(7):
        x = (k - 3) * 0.028
        l = 0.30 - 0.045 * abs(k - 3)
        f = 0.030 * (-1) ** k
        m.ligne([(x, 1.515, 0.110), (x * 1.3, 1.455, 0.140), (x * 1.6 + f, 1.455 - l * 0.55, 0.150), (x * 1.8, 1.455 - l, 0.135 + abs(f))], [0.030, 0.030, 0.021, 0.0], "#5f9484" if k % 2 else "#4d7f74", n=6)
    noir = "#1b2226"
    # Bicorne, large d'une épaule à l'autre.
    cont = [(np.cos(t), np.sin(t)) for t in np.linspace(0, np.pi, 9)]
    for z, f in ((0.105, 1), (-0.125, -1)):
        arc_ = [(0.285 * c, 1.655 + 0.225 * s - 0.045 * abs(c) ** 3, z * (1 - 0.80 * abs(c) ** 2)) for c, s in cont]
        pied = [(0.250 * c, 1.655 - 0.030 * abs(c) ** 3, z * 1.25 * (1 - 0.72 * abs(c) ** 2)) for c, _ in cont]
        m.gaine([pied, arc_], noir, ferme=False, dehors=(0, 0, f), envers=noir)
        m.ligne([np.array(p) + v3(0, 0, 0.006 * f) for p in arc_], [0.016] * 9, or_, "fer", n=5)
    m.bille((0, 1.775, 0.088), 0.050, or_, "fer", n=0, ecrase=(1, 1, 0.45), lisse=False)
    m.bille((0, 1.775, 0.108), 0.024, lueur, n=0, lueur=2.0, lisse=False)
    for x in (-0.20, -0.08, 0.10, 0.22):
        algue(m, (x, 1.70, 0.10 - abs(x) * 0.3), 0.24, algue_, 0.024)
    # Ancre de marine, chaîne et balanes.
    o = main_droite(m)
    fer = "#56646a"
    m.baton(o - Z * 0.40, o + Z * 0.92, 0.036, fer, "fer", n=7)
    m.gaine([[o + v3(0.062 * np.cos(t), 0.0 + y, -0.46 + 0.062 * np.sin(t)) for t in np.arange(8) * np.pi / 4] for y in (-0.014, 0.014)], fer, "fer", lisse=False)
    m.bloc(o - Z * 0.33, (0.42, 0.050, 0.050), "#5c4630", "planches")
    t = np.linspace(-1.15, 1.15, 9)
    m.ligne([o + v3(0.36 * np.sin(q), 0, 0.62 + 0.34 * np.cos(q)) for q in t], [0.026, 0.034, 0.040, 0.046, 0.050, 0.046, 0.040, 0.034, 0.026], fer, "fer", n=6)
    for s in (-1, 1):
        p = o + v3(0.330 * s, 0, 0.755)
        m.plaque([(0, 0), (0.105 * s, -0.045), (0.045 * s, -0.165), (-0.090 * s, -0.060)], p, X, Z, 0.040, fer)
    for x, z, r in ((0.02, 0.93, 0.045), (-0.17, 0.90, 0.036), (0.21, 0.86, 0.038), (0.0, 0.40, 0.036)):
        m.bille(o + v3(x, 0.03, z), r, "#cfc6b0", "roc", n=0, lisse=False)
    return m


def champion_roi():
    """Le Champion-Roi : armure d'or, crinière de lion, couronne haute, épée grande comme un homme."""
    m = Perso(606)
    or_, bronze, rouge, lion, feu = "#c79a3e", "#7a5626", "#8f2a22", "#a8713a", "#ffc23a"
    jambes_armure(m, or_, genou=rouge, gros=1.18)
    tronc(m, "#4a3a26", "fer", gros=1.10)
    jupe(m, rouge, bas=0.42, large=0.268)
    tassettes(m, or_, bas=0.64, large=0.258)
    plastron(m, or_, bord=bronze)
    # Tête de lion à la poitrine.
    m.poids = DOS
    m.bille((0, 1.225, 0.140), 0.070, "#e0b860", "fer", n=1, ecrase=(1, 1, 0.55), lisse=False)
    for k in range(9):
        a = 2 * np.pi * k / 9
        o = v3(0.060 * np.cos(a), 1.225 + 0.060 * np.sin(a), 0.140)
        m.ligne([o, o + v3(0.050 * np.cos(a), 0.050 * np.sin(a), -0.004)], [0.026, 0.0], bronze, "fer", n=4)
    for s in (-1, 1):
        m.bille((0.025 * s, 1.242, 0.180), 0.011, feu, n=0, lueur=2.0)
    bras_armure(m, or_, coude=rouge, gros=1.20)
    spalieres(m, or_, 1.48, bord=bronze, pointes=2)
    cape(m, rouge, bas=0.14, large=1.24, envers="#4a1512", bord=or_, n=11)
    # Crinière sur les épaules.
    m.poids = rigide("dos3")
    m.gaine([anneau(1.310, 0.285, 0.200, z=-0.045, n=14, phase=0), anneau(1.40, 0.270, 0.200, z=-0.045, n=14, phase=0), anneau(1.475, 0.150, 0.130, z=-0.03, n=14, phase=0)], lion, "foin", lisse=False)
    for k in range(16):
        a = 2 * np.pi * k / 16
        o = v3(0.265 * np.cos(a), 1.355, 0.185 * np.sin(a) - 0.045)
        m.ligne([o, o + v3(0.055 * np.cos(a), -0.115, 0.050 * np.sin(a))], [0.050, 0.0], "#7a4a22" if k % 2 else lion, "foin", n=4)
    heaume(m, or_, laiton=bronze, plume=None, yeux=feu)
    couronne(m, "#f0c659", y=1.690, r=(0.144, 0.164), n=8, haut=0.19, devant=1.5, evase=0.035, lueur=0.25)
    m.poids = TETE
    for k in range(8):
        a = np.pi / 2 + 2 * np.pi * (k + 0.5) / 8
        m.bille((0.148 * np.cos(a), 1.692, 0.168 * np.sin(a) - 0.006), 0.018, "#d8322a", n=0, lueur=0.8)
    o = main_droite(m)
    m.baton(o - Z * 0.30, o + Z * 0.13, 0.028, "#5e1815", "tissu")
    m.bille(o - Z * 0.345, 0.056, or_, "fer", n=1, lisse=False)
    m.plaque([(0.0, 0.10), (0.16, 0.16), (0.27, 0.10), (0.24, 0.20), (0.0, 0.20), (-0.24, 0.20), (-0.27, 0.10), (-0.16, 0.16)], o, X, Z, 0.055, or_)
    m.bille(o + v3(0, 0.030, 0.155), 0.034, "#d8322a", n=0, lueur=1.4, lisse=False)
    m.lame(o, [(0.18, 0.092, 0.026), (1.04, 0.082, 0.020), (1.30, 0, 0)], "#d9dde3")
    m.lame(o, [(0.22, 0.020, 0.0285), (0.98, 0.014, 0.0225)], feu, "uni", lueur=1.5)
    return m


def fossoyeur():
    """Le Fossoyeur des Rois : manteau de terre, haut chapeau, pelle immense, couronnes volées à la ceinture."""
    m = Perso(607)
    manteau, terre, os_, feu, or_ = "#66543f", "#40342b", "#cfc7a4", "#ffb84a", "#d8ab46"
    jambes(m, "#3b342f", "#1f1a17", tige=0.46)
    tronc(m, manteau, gros=1.16)
    jupe(m, manteau, bas=0.20, large=0.305, etages=5, dechire=0.14, envers=terre)
    ceinture(m, "#6b4a2c", boucle=or_, gros=1.24, ep=0.07)
    # Couronnes pillées, accrochées à la ceinture.
    m.poids = rigide("hanches")
    for x, y, z, r in ((-0.185, 0.850, 0.090, 0.072), (0.190, 0.845, 0.080, 0.064), (0.02, 0.835, 0.165, 0.060)):
        m.gaine([anneau(y - 0.020, r, x=x, z=z, n=8), anneau(y + 0.022, r * 1.05, x=x, z=z, n=8)], or_, "fer", lisse=False, envers="#8a6528", lueur=0.15)
        for k in range(6):
            a = k * np.pi / 3
            p = v3(x + r * np.cos(a), y + 0.015, z + r * np.sin(a))
            m.ligne([p, p + v3(0.010 * np.cos(a), 0.055, 0.010 * np.sin(a))], [0.018, 0.0], or_, "fer", n=4)
    bras(m, manteau, main=os_, poignet=terre, evase=0.18)
    spalieres(m, "#5c5049", 1.10)
    crane(m, yeux=feu, couleur=os_)
    barbe(m, "#8a8474", 0.16)
    cape(m, terre, bas=0.16, large=1.20, dechire=0.16, envers="#17120f", n=11)
    m.poids = rigide("dos3")
    m.gaine([anneau(1.325, 0.262, 0.178, z=-0.040, n=12, phase=0), anneau(1.41, 0.235, 0.165, z=-0.040, n=12, phase=0), anneau(1.47, 0.135, 0.118, z=-0.03, n=12, phase=0)], "#5e4c3c", "foin", lisse=False)
    # Petites stèles sanglées au dos.
    for x, y, a, h in ((-0.10, 1.30, 0.16, 0.42), (0.11, 1.26, -0.14, 0.36)):
        r = tourner("z", a) @ tourner("x", -0.12)
        o = v3(x, y, -0.27)
        m.gaine([[o + r @ v3(u * 0.105, v * h, z) for u, v in ((-1, -0.5), (1, -0.5), (1, 0.32), (0.55, 0.48), (-0.55, 0.48), (-1, 0.32))] for z in (0.030, -0.030)], "#8b8b84", "roc", lisse=False, bouts=(1, 1))
        m.bloc(o + r @ v3(0, 0.10 * h, -0.034), (0.020, 0.16, 0.010), terre, rot=r)
        m.bloc(o + r @ v3(0, 0.18 * h, -0.034), (0.085, 0.020, 0.010), terre, rot=r)
    m.poids = TETE
    noir = "#2a2320"
    a = [anneau(1.690, 0.225, 0.232, z=-0.014, n=13), anneau(1.705, 0.142, 0.158, z=-0.010, n=13)]
    a[0][:, 1] += 0.022 * np.sin(np.arange(13) * 1.9)
    m.gaine(a, noir, envers="#171210")
    m.gaine([anneau(1.685, 0.134, 0.150, z=-0.010, n=11), anneau(1.86, 0.118, 0.130, z=-0.020, n=11), anneau(2.00, 0.138, 0.150, z=-0.040, n=11), anneau(2.005, 0, 0, z=-0.040, n=11)], noir)
    m.gaine([anneau(1.700, 0.137, 0.153, z=-0.010, n=11), anneau(1.745, 0.131, 0.147, z=-0.013, n=11)], "#7a2a22")
    m.bille((0.05, 1.722, 0.135), 0.028, os_, n=0)
    # Pelle à long manche, et sa lanterne.
    o = main_droite(m)
    m.baton(o - Z * 0.62, o + Z * 0.86, 0.028, "#6b5034", n=7)
    m.bloc(o - Z * 0.64, (0.20, 0.045, 0.045), "#6b5034", "planches")
    m.plaque([(0, 1.05), (-0.165, 0.86), (0.165, 0.86), (0.175, 1.14), (0.105, 1.30), (0.0, 1.38), (-0.105, 1.30), (-0.175, 1.14)], o, X, Z, 0.030, "#6d7178", tranche="#d5d9de")
    m.ligne([o + Z * 0.80, o + Z * 1.04], [0.042, 0.020], "#4c4f56", "fer", n=6)
    m.poids = rigide("hanches")
    c = v3(0.265, 0.70, -0.02)
    m.ligne([(0.200, 0.90, -0.02), (0.262, 0.88, -0.02), c + v3(0, 0.10, 0)], [0.010] * 3, FER_NOIR, "fer", n=4)
    rond = lambda y, r: anneau(c[1] + y, r, x=c[0], z=c[2], n=6)  # noqa: E731
    m.gaine([rond(-0.085, 0.054), rond(-0.065, 0.056)], FER_NOIR, "fer", lisse=False, bouts=(1, 1))
    m.gaine([rond(-0.065, 0.042), rond(0.050, 0.046)], feu, "uni", lisse=False, lueur=2.0)
    m.gaine([rond(0.050, 0.060), rond(0.100, 0.014)], FER_NOIR, "fer", lisse=False, bouts=(1, 1))
    return m


def heraut():
    """Le Héraut de la Fin : heaume ailé, dalmatique au soleil éclipsé, étendard en feu, cor géant."""
    m = Perso(608)
    noir, braise, or_, cendre, feu = "#2a2224", "#b8401c", "#c98f35", "#5a4f4c", "#ff7a2a"
    jambes_armure(m, "#4a4246", genou=or_, gros=1.10)
    tronc(m, "#352c2f", "fer", gros=1.06)
    jupe(m, braise, bas=0.38, large=0.262, dechire=0.08)
    tabard(m, noir, bas=0.36, bord=or_)
    m.poids = DOS
    # Soleil éclipsé sur la poitrine.
    m.bille((0, 1.20, 0.126), 0.070, NOIR, ecrase=(1, 1, 0.25))
    for k in range(12):
        a = 2 * np.pi * k / 12
        d = v3(np.cos(a), np.sin(a), 0)
        m.ligne([v3(0, 1.20, 0.128) + d * 0.064, v3(0, 1.20, 0.126) + d * (0.125 if k % 2 else 0.100)], [0.018, 0.0], feu, n=4, lueur=1.7)
    ceinture(m, or_, boucle=feu, gros=1.26, ep=0.05)
    bras_armure(m, "#4a4246", coude=or_, gros=1.10)
    spalieres(m, "#4a4246", 1.26, bord=or_, pointes=2)
    cape(m, braise, bas=0.16, large=1.18, dechire=0.22, envers="#4a1a0e", n=11, col=cendre)
    heaume(m, "#4a4246", laiton=or_, plume=None, yeux=feu)
    m.poids = TETE
    # Ailes de fer rabattues, flamme au cimier.
    for s in (-1, 1):
        for k in range(4):
            o = v3(0.128 * s, 1.625 + 0.030 * k, 0.03 - 0.02 * k)
            m.plaque([(0, 0), (0.045, 0.09), (0.018, 0.30 - 0.035 * k), (-0.028, 0.10)], o, v3(0.1 * s, -0.35, 0.93), v3(0.55 * s, 0.78 + 0.05 * k, 0.28 - 0.22 * k), 0.014, or_ if k % 2 == 0 else "#e6c27a")
    flamme(m, (0, 1.78, 0.0), 0.34, 0.085, feu, "#ffe08a", (0, 0, -0.12))
    flamme(m, (0, 1.76, -0.08), 0.24, 0.060, feu, "#ffe08a", (0, 0, -0.12))

    def signe(o):
        m.bille(o, 0.075, NOIR, ecrase=(1, 1, 0.15))
        for k in range(10):
            a = 2 * np.pi * k / 10
            d = v3(np.cos(a), np.sin(a), 0)
            m.ligne([o + d * 0.072, o + d * 0.125], [0.017, 0.0], feu, n=3, lueur=1.6)
    etendard(m, braise, signe, "#3a2f28", haut=2.42, large=0.21, bas=1.70)
    m.poids = rigide("dos3")
    for x in (-0.17, -0.06, 0.06, 0.17):
        flamme(m, (x, 2.33, -0.25), 0.17, 0.042, feu, "#ffe08a", (0, 0, -0.06))
    # Cor géant cerclé d'or : embouchure près du poing, pavillon au loin.
    o = main_droite(m)
    pts = [(0, 0, -0.42), (0.02, 0, -0.22), (0.02, 0, 0.02), (-0.03, 0, 0.26), (-0.13, 0, 0.48), (-0.28, 0, 0.64), (-0.43, 0, 0.70)]
    m.ligne([o + v3(*p) for p in pts], [0.022, 0.032, 0.044, 0.060, 0.082, 0.112, 0.165], OS_BLANC, "uni", n=9)
    m.ligne([o + v3(-0.41, 0, 0.695), o + v3(-0.45, 0, 0.705)], [0.170, 0.178], or_, "fer", n=9)
    m.bille(o + v3(-0.415, 0, 0.697), 0.130, "#2a1a14", ecrase=(0.35, 1, 1))
    for i in (1, 3, 4):
        p, q = v3(*pts[i]), v3(*pts[i + 1])
        d = (q - p) / np.linalg.norm(q - p)
        r = (0.036, 0.066, 0.092)[(1, 3, 4).index(i)]
        m.ligne([o + p - d * 0.02, o + p + d * 0.02], [r, r * 1.03], or_, "fer", n=9)
    m.ligne([o + v3(0.02, -0.04, -0.20), o + v3(0.05, -0.20, 0.05), o + v3(-0.10, -0.14, 0.42)], [0.012] * 3, braise, "tissu", n=4)
    return m


CHEFS = {f.__name__: f for f in (
    grimoald, roderic, aldemar, passeur, skarn, morgane, octave, pleureuse, connetable,
    malgrave, malgrave_releve, reine_brumes, vorgrim, amiral, champion_roi, fossoyeur, heraut)}
