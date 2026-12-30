"""Habille les modèles Kenney (CC0) avec les matières peintes du jeu.

Les modèles d'origine n'ont que des aplats de couleur. On lit la couleur de chaque face pour lui
donner une vraie matière (pierre, bois, tuiles, toile…), on recalcule les coordonnées de texture
et les creux sombres, et on réécrit le fichier au même endroit : mêmes formes, même taille, mêmes noms.
Les arbres et les plantes sont remplacés par ceux de nature.py, ramenés à la taille d'origine.

Lancement : python tools/graphismes/habiller.py <dossier des modèles d'origine> [modèles…]
Les originaux sont dans l'historique du dépôt :
  git archive 0b66128 assets/models | tar -x -C /tmp/originaux
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import nature  # noqa: E402
from forge import ECHELLE, Modele, ecrire, v3  # noqa: E402
from lire_glb import triangles  # noqa: E402

SORTIE = Path(__file__).parents[2] / "assets" / "models"

# Échelle habituelle de chaque pack dans le jeu : la texture doit garder sa taille réelle.
PACKS = {"castle": 0.58, "td": 0.72, "forest": 0.55}

# Case de la palette (colonne sur 16, ligne sur 4) -> (matière, teinte, lueur).
PALETTE = {
    "castle": {(13, 3): ("pierre", (1.0, 0.98, 0.94)), (9, 3): ("rondin", (0.92, 0.88, 0.84)),
               (15, 3): ("pierre", (1.18, 1.15, 1.08)), (9, 2): ("tuile", (0.98, 0.92, 0.88)), (7, 3): ("tissu", (1.12, 1.08, 0.98)),
               (5, 3): ("fer", (0.95, 0.95, 1.0)), (1, 2): ("feuillage", (1.0, 1.0, 1.0)), (3, 3): ("roc", (1.0, 0.98, 0.95)),
               (0, 2): ("herbe", (1.0, 1.0, 0.9)), (14, 3): ("pierre", (1.18, 1.15, 1.08)), (1, 3): ("uni", (0.12, 0.11, 0.12)),
               (12, 3): ("pierre", (1.1, 1.06, 1.0)), (8, 2): ("tuile", (0.98, 0.92, 0.88))},
    "td": {(9, 2): ("herbe", (1.0, 1.0, 0.92)), (13, 3): ("pierre", (1.02, 1.02, 1.02)), (5, 1): ("moellon", (0.92, 0.9, 0.88)),
           (1, 2): ("rondin", (0.92, 0.88, 0.84)), (9, 3): ("moellon", (0.72, 0.72, 0.76)), (15, 2): ("brique", (1.0, 1.0, 1.0)),
           (5, 3): ("uni", (0.32, 0.74, 0.74)), (7, 1): ("uni", (1.05, 0.5, 1.5), 0.55), (11, 2): ("uni", (1.15, 0.9, 0.35)),
           (7, 3): ("fer", (0.55, 0.55, 0.6)), (12, 3): ("pierre", (1.1, 1.1, 1.1)), (10, 3): ("fer", (0.65, 0.65, 0.7)),
           (5, 2): ("planches", (1.15, 1.1, 1.0))},
    "forest": {(1, 3): ("strates", (0.95, 0.95, 0.95)), (15, 3): ("rondin", (0.92, 0.88, 0.84)), (3, 3): ("feuillage", (1, 1, 1)),
               (15, 2): ("tissu", (0.42, 0.52, 0.82)), (3, 2): ("planches", (1.15, 1.1, 1.02)), (1, 2): ("rondin", (0.66, 0.6, 0.56)),
               (2, 3): ("herbe", (1.05, 1.05, 0.95)), (0, 2): ("rondin", (0.7, 0.64, 0.6)), (14, 2): ("tissu", (0.45, 0.55, 0.85)),
               (13, 2): ("uni", (0.86, 0.30, 0.22)), (13, 3): ("uni", (1.08, 1.05, 0.98))},
}

# Modèles remplacés par une plante de nature.py.
PLANTES = {"forest/tree": "chene_2", "forest/tree-high": "sapin_1", "castle/tree-large": "chene_1", "castle/tree-small": "pommier_1",
           "td/detail-tree-large": "sapin_2", "td/detail-tree": "buisson_1", "castle/tree-trunk": "souche_1",
           "castle/tree-log": "tronc_1", "forest/plant": "buisson_2", "td/detail-crystal": "cristal_2",
           "td/detail-crystal-large": "cristal_1", "td/detail-rocks": "cailloux_1", "td/detail-rocks-large": "rocher_3",
           "castle/rocks-small": "cailloux_2", "forest/stones": "cailloux_2"}


def matiere_de(pack, modele, cellule, normale):
    r = PALETTE[pack].get(cellule, ("uni", (0.8, 0.8, 0.8)))
    mat, teinte, lueur = r[0], r[1], r[2] if len(r) > 2 else 0.0
    nom = modele.split("/")[1]
    if mat == "rondin" and nom.startswith("tile"):
        mat, teinte = "terre", (1.0, 0.94, 0.88)
    if cellule in ((9, 2), (8, 2)) and pack == "castle" and ("flag" in nom or "siege" in nom):
        mat, teinte = "tissu", (0.34, 0.44, 0.86)
    if cellule == (15, 2) and pack == "forest" and "roof" in nom:
        mat, teinte = "bardeau", (1, 1, 1)
    if cellule == (9, 2) and pack == "td" and ("tree" in nom):
        mat, teinte = ("herbe", teinte) if normale[1] > 0.99 else ("feuillage", (1, 1, 1))
    if "rock" in nom and mat in ("pierre", "moellon"):
        mat, teinte = "roc", (1.0, 0.98, 0.95)
    if nom.startswith("patch-dirt") or nom.startswith("detail-dirt"):
        mat, teinte = "terre", (1.0, 0.94, 0.88)
    if "ammo" in nom and mat in ("pierre", "moellon"):
        mat = "roc"
    return mat, teinte, lueur


def composantes(pos):
    """Numéro de pièce de chaque triangle (triangles reliés par leurs sommets)."""
    cle = np.round(pos.reshape(-1, 3) * 2000).astype(int)
    _, inv = np.unique(cle, axis=0, return_inverse=True)
    inv = inv.reshape(-1, 3)
    pere = np.arange(inv.max() + 1)

    def racine(i):
        while pere[i] != i:
            pere[i] = pere[pere[i]]
            i = pere[i]
        return i
    for a, b, c in inv:
        ra, rb, rc = racine(a), racine(b), racine(c)
        pere[rb] = ra
        pere[racine(rc)] = ra
    return np.array([racine(t[0]) for t in inv])


def habiller(source, modele):
    pack = modele.split("/")[0]
    pos, nor, uv, _ = triangles(source / f"{modele}.glb")
    m = Modele(3)
    ech = 1.0 / PACKS[pack]
    comp = composantes(pos)
    c = uv.mean(1)
    cell = [(int(a % 1 * 16), int(b % 1 * 4)) for a, b in c]
    infos = {}
    for k in np.unique(comp):
        p = pos[comp == k].reshape(-1, 3)
        q = p - p.mean(0)
        _, _, vt = np.linalg.svd(q, full_matrices=False)
        e = np.ptp(q @ vt.T, axis=0)
        # Un axe presque droit est ramené droit : le fil du bois suit les arêtes.
        axe = vt[0]
        i = int(np.argmax(np.abs(axe)))
        if abs(axe[i]) > 0.93:
            axe = np.eye(3)[i]
        infos[k] = (axe, e[0] / (e[1] + 1e-9), m.nuance((1, 1, 1), 0.07), m.r.uniform(0, 1, 2), p.mean(0))
    for t in range(len(pos)):
        p, n = pos[t], nor[t]
        nf = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(nf) < 1e-12:
            continue
        nf /= np.linalg.norm(nf)
        mat, teinte, lueur = matiere_de(pack, modele, cell[t], nf)
        axe, allonge, nuance, dec, centre = infos[comp[t]]
        v = None
        if mat == "rondin":
            v = axe if allonge > 1.6 else v3(0, 1, 0)
            if allonge <= 1.6:
                mat = "planches"
            if abs(nf @ v) > 0.8:
                v = None
                mat = "rondin"
        elif mat in ("tuile", "bardeau"):
            if abs(nf[1]) > 0.97:
                mat, teinte = "planches", (0.7, 0.66, 0.62)
            else:
                v = v3(0, 1, 0)
        elif mat == "pierre" and nf[1] > 0.9:
            mat = "dalle"
        # Texture projetée face par face, à sa taille réelle dans le jeu.
        if v is None:
            v = v3(0, 1, 0) if abs(nf[1]) < 0.85 else v3(0, 0, -1)
        v = v - nf * (v @ nf)
        v /= np.linalg.norm(v)
        u = np.cross(v, nf)
        e = ECHELLE[mat] * ech
        d = dec if mat in ("rondin", "planches", "tissu", "fer", "uni", "roc") else np.zeros(2)
        tuv = np.stack([p @ u / e + d[0], -(p @ v) / e + d[1]], 1)
        # Arêtes abattues un peu plus claires (faces fines et inclinées).
        aire = np.linalg.norm(np.cross(p[1] - p[0], p[2] - p[0])) / 2
        clair = 1.12 if aire < 0.004 and max(abs(nf)) < 0.95 else 1.0
        m.poly(p, mat, np.array(teinte) * nuance * clair, uv=tuv, lueur=lueur, normales=n)
    return m


def plante(source, modele, nom):
    """Plante de nature.py ramenée dans la boîte du modèle d'origine."""
    pos, *_ = triangles(source / f"{modele}.glb")
    lo, hi = pos.reshape(-1, 3).min(0), pos.reshape(-1, 3).max(0)
    m, f = nature.MODELES[nom]()
    pts = np.concatenate([p for x in (m, f) if x is not None for p, *_ in x.polys])
    a, b = pts.min(0), pts.max(0)
    a[1] = max(a[1], 0.0)
    k = (hi - lo) / (b - a)
    e = min(k[1], (k[0] + k[2]) / 2 * 1.02)
    centre = (lo + hi) / 2
    dec = v3(centre[0] - (a[0] + b[0]) / 2 * e, lo[1] - a[1] * e, centre[2] - (a[2] + b[2]) / 2 * e)
    s = {}
    if m is not None:
        m.deformer(lambda p: p * e + dec)
        m.subdiviser(0.4)
        m.ombrer(24, 0.5, sol=lo[1])
        s.update(m.surfaces())
    if f is not None:
        f.deformer(lambda p: p * e + dec)
        s.update(f.rendre(nature.materiau_feuilles(nom)))
    return s


def main():
    source = Path(sys.argv[1])
    source = source / "assets" / "models" if (source / "assets").exists() else source
    voulus = sys.argv[2:] or [f"{p.parent.name}/{p.stem}" for pack in PACKS for p in sorted((source / pack).glob("*.glb"))]
    for modele in voulus:
        if modele in PLANTES:
            s = plante(source, modele, PLANTES[modele])
        else:
            m = habiller(source, modele)
            m.subdiviser(0.45)
            lo, _ = m.boite_englobante()
            m.ombrer(20, 0.55, sol=min(0.0, lo[1]))
            s = m.surfaces()
        ecrire(SORTIE / f"{modele}.glb", s, modele.split("/")[1])
        print(modele, sum(len(i) // 3 for _, i in s.values()), "triangles")


if __name__ == "__main__":
    main()
