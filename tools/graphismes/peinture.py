"""Boîte à outils pour peindre des textures répétables (numpy + scipy).

Toutes les images sont des tableaux carrés dont les bords se raccordent.
On décrit une matière par une hauteur (0 à 1) et une couleur de base ; `peindre`
ajoute les ombres, les arêtes claires et les creux sombres « au pinceau ».
"""
import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

N = 1024  # taille de travail ; les textures sont ensuite réduites de moitié


def rng(seed):
    return np.random.default_rng(seed)


def norme(a, lo=0.5, hi=99.5):
    """Ramène a entre 0 et 1 en ignorant les valeurs extrêmes."""
    p, q = np.percentile(a, [lo, hi])
    return np.clip((a - p) / max(q - p, 1e-9), 0, 1)


def bruit(sx, sy=None, seed=0, n=N):
    """Bruit doux répétable ; sx, sy : taille des taches en pixels."""
    sy = sx if sy is None else sy
    f = np.fft.fft2(rng(seed).normal(size=(n, n)))
    ky = np.fft.fftfreq(n)[:, None]
    kx = np.fft.fftfreq(n)[None, :]
    g = np.exp(-2 * np.pi**2 * ((kx * sx) ** 2 + (ky * sy) ** 2) * 0.25)
    return norme(np.real(np.fft.ifft2(f * g)))


def fbm(s, octaves=4, seed=0, etire=1.0, n=N):
    """Somme de bruits de plus en plus fins ; etire > 1 allonge les taches verticalement."""
    out = np.zeros((n, n))
    amp = 1.0
    for k in range(octaves):
        out += amp * bruit(s / 2**k, s * etire / 2**k, seed + 37 * k, n)
        amp *= 0.5
    return norme(out)


def tordre(img, dx, dy):
    """Déplace les pixels de l'image de dx, dy (tableaux, en pixels)."""
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]].astype(float)
    return ndi.map_coordinates(img, [yy + dy, xx + dx], order=1, mode="grid-wrap")


def onduler(img, force, taille, seed=0):
    return tordre(img, (bruit(taille, seed=seed) - 0.5) * 2 * force, (bruit(taille, seed=seed + 1) - 0.5) * 2 * force)


def cellules(pts, n=N, etire=(1.0, 1.0), relief=0):
    """Voronoï répétable : (distance au bord entre cellules, numéro de cellule)."""
    e = np.array(etire)
    tree = cKDTree(np.mod(pts, n) * e, boxsize=[n * e[0], n * e[1]])
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    q = np.stack([xx.ravel(), yy.ravel()], 1)
    if relief:
        q = q + np.stack([(bruit(relief * 4, seed=5, n=n) - 0.5).ravel(), (bruit(relief * 4, seed=6, n=n) - 0.5).ravel()], 1) * 2 * relief
        q = np.mod(q, n)
    d, i = tree.query(np.minimum(q * e, np.array([n * e[0], n * e[1]]) - 1e-6), k=2)
    return (d[:, 1] - d[:, 0]).reshape(n, n), i[:, 0].reshape(n, n)


def semis(nx, ny, alea, seed, n=N, decale=True):
    """Points sur une grille irrégulière (une rangée sur deux décalée)."""
    r = rng(seed)
    out = []
    for j in range(ny):
        for i in range(nx):
            x = (i + (0.5 if decale and j % 2 else 0.0) + 0.5 + r.uniform(-alea, alea)) * n / nx
            y = (j + 0.5 + r.uniform(-alea, alea)) * n / ny
            out.append((x, y))
    return np.array(out)


def rangees(hauteurs, largeur_moy, alea, seed, n=N):
    """Appareil de blocs en rangées. Renvoie (distance au joint en px, numéro du bloc, y relatif dans le bloc)."""
    r = rng(seed)
    hs = np.array(hauteurs, float)
    hs = hs / hs.sum() * n
    dist = np.zeros((n, n))
    ident = np.zeros((n, n), int)
    rel = np.zeros((n, n))
    y0 = 0.0
    num = 0
    xs = np.arange(n) + 0.5
    for h in hs:
        k = max(2, int(round(n / largeur_moy)))
        w = r.uniform(1 - alea, 1 + alea, k)
        w = w / w.sum() * n
        start = r.uniform(0, n)
        edges = start + np.concatenate([[0], np.cumsum(w)])
        rows = np.arange(int(np.floor(y0)), int(np.floor(y0 + h)))
        rows = rows[rows < n]
        for b in range(k):
            x = np.mod(xs - edges[b], n)
            inside = x < w[b]
            dx = np.minimum(x, w[b] - x)
            for y in rows:
                dy = min(y + 0.5 - y0, y0 + h - y - 0.5)
                dist[y, inside] = np.minimum(dx[inside], dy)
                rel[y, inside] = (y + 0.5 - y0) / h
                ident[y, inside] = num
            num += 1
        y0 += h
    return dist, ident, rel


def par_cellule(ident, valeurs_seed, lo=0.0, hi=1.0):
    v = rng(valeurs_seed).uniform(lo, hi, ident.max() + 1)
    return v[ident]


def rgb(*c):
    return np.array(c, float) / 255.0


def melange(a, b, t):
    """Mélange de deux couleurs (ou images) selon t (image 0 à 1)."""
    t = t[..., None] if np.ndim(t) == 2 else t
    return a * (1 - t) + b * t


def rampe(t, couleurs):
    """Dégradé de couleurs régulièrement espacées, parcouru par t."""
    c = np.array(couleurs)
    x = np.clip(t, 0, 1) * (len(c) - 1)
    i = np.clip(np.floor(x).astype(int), 0, len(c) - 2)
    f = (x - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flou(a, s):
    return ndi.gaussian_filter(a, s, mode="wrap")


def normale(h, force):
    """Carte de normales (RGB 0 à 1, convention OpenGL : vert vers le haut)."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * force
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * force
    nz = np.ones_like(h)
    ln = np.sqrt(gx * gx + gy * gy + 1)
    return np.stack([-gx / ln, gy / ln, nz / ln], -1) * 0.5 + 0.5


def peindre(base, h, relief=18.0, lumiere=0.35, arete=0.35, creux=0.5, taille=6.0):
    """Ajoute à la couleur de base la lumière venant d'en haut, les arêtes claires et les creux sombres."""
    n = normale(h, relief) * 2 - 1
    eclair = n[..., 0] * -0.35 + n[..., 1] * 0.75
    bosse = h - flou(h, taille)
    clair = np.clip(bosse, 0, None)
    sombre = np.clip(-bosse, 0, None)
    clair = clair / (np.percentile(clair, 99.5) + 1e-9)
    sombre = sombre / (np.percentile(sombre, 99.5) + 1e-9)
    k = 1 + lumiere * eclair + arete * np.clip(clair, 0, 1) - creux * np.clip(sombre, 0, 1)
    return np.clip(base * k[..., None], 0, 1)


def reduire(img, n):
    f = img.shape[0] // n
    return img.reshape(n, f, n, f, *img.shape[2:]).mean((1, 3))


def en_srgb(lin):
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(np.clip(lin, 0, 1), 1 / 2.4) - 0.055)
