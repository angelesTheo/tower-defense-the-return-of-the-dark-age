"""Effets de lumière (Effekseer) : braises d'un impact, étincelles de la foudre, poussière d'or d'une tour améliorée.
Dessine leurs textures, écrit les projets et les convertit en .efkefc dans assets/effects.
  python tools/graphismes/effets.py /chemin/Effekseer1.80.5Linux/Tool/bin/Effekseer
Puis les préparer pour le jeu (avec un écran) : godot --path . --import, et godot --path . -s tools/bake_effects.gd
Outil Effekseer : https://github.com/effekseer/Effekseer/releases (paquets libopengl0 et libglu1-mesa)."""
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
from PIL import Image

SORTIE = Path(__file__).parents[2] / "assets" / "effects"
FONDU, AJOUT = 1, 2  # fusion : ordinaire, ou lumière qui s'ajoute
FACE, AU_SOL, ELAN = 0, 2, 4  # orientation : vers la caméra, à plat, dans le sens du mouvement


# -- Textures : blanc pur, seule la transparence dessine la forme (nulle sur les bords) -------------

def enregistrer(nom, alpha):
    a = (np.clip(alpha, 0, 1) * 255).round().astype(np.uint8)
    a[[0, -1]] = 0
    a[:, [0, -1]] = 0
    blanc = np.full_like(a, 255)
    Image.fromarray(np.dstack([blanc, blanc, blanc, a])).save(SORTIE / "Texture" / f"{nom}.png")


def grille(l, h):
    y, x = np.mgrid[0:h, 0:l]
    return (x + 0.5) / l * 2 - 1, (y + 0.5) / h * 2 - 1


def textures():
    x, y = grille(128, 128)
    r = np.hypot(x, y)
    enregistrer("lueur", np.clip(1 - r, 0, 1) ** 2.2)
    enregistrer("anneau", np.exp(-((r - 0.70) / 0.13) ** 2) * np.clip((1 - r) / 0.12, 0, 1))
    x, y = grille(32, 128)
    enregistrer("trait", 1.5 * np.exp(-(x / 0.42) ** 2) * np.clip(1 - x * x, 0, 1) * np.clip(1 - np.abs(y) ** 1.6, 0, 1) ** 1.2)
    x, y = grille(64, 64)
    r = np.hypot(x, y)
    branches = np.exp(-np.abs(x) / 0.05) * np.clip(1 - np.abs(y), 0, 1) ** 2 + np.exp(-np.abs(y) / 0.05) * np.clip(1 - np.abs(x), 0, 1) ** 2
    enregistrer("eclat", 1.4 * np.exp(-(r / 0.24) ** 2) + 1.2 * branches * np.clip(1.1 - r, 0, 1))


# -- Projets Effekseer -----------------------------------------------------------------------------

def balise(parent, chemin, valeur, entier=False):
    """Écrit parent/a/b/c = valeur. Un couple (mini, maxi) devient un tirage au sort."""
    e = parent
    for nom in chemin.split("/"):
        suivant = e.find(nom)
        e = ET.SubElement(e, nom) if suivant is None else suivant
    if isinstance(valeur, tuple):
        for nom, v in (("Center", sum(valeur) / 2), ("Max", max(valeur)), ("Min", min(valeur))):
            ET.SubElement(e, nom).text = str(round(v)) if entier else f"{v:g}"
    else:
        e.text = str(valeur)


def alea(v):
    return v if isinstance(v, tuple) else (v, v)


def noeud(nom, texture, nombre, vie, taille, fin, couleur, fusion=AJOUT, sens=FACE, lieu=(0, 0, 0), elan=(0, 0, 0), poids=0.0, etale=0.0,
          fondu=8, eveil=0, eclat=1.0):
    """Une famille de particules. vie, lieu, elan, taille… : une valeur, ou (mini, maxi). taille, fin : (largeur, hauteur) au
    départ et à la fin ; etale : durée des naissances ; fondu, eveil : images pour disparaître et apparaître."""
    n = ET.Element("Node")
    balise(n, "CommonValues/MaxGeneration/Value", nombre)
    balise(n, "CommonValues/Life", alea(vie), entier=True)
    balise(n, "CommonValues/GenerationTime", alea(max(etale / nombre, 0.001)))
    balise(n, "LocationValues/Type", 1)
    for axe, l, e in zip("XYZ", lieu, elan):
        balise(n, f"LocationValues/PVA/Location/{axe}", alea(l))
        balise(n, f"LocationValues/PVA/Velocity/{axe}", alea(e))
    balise(n, "LocationValues/PVA/Acceleration/Y", alea(-poids))
    if sens == AU_SOL:
        balise(n, "RotationValues/Type", 0)
        balise(n, "RotationValues/Fixed/Rotation/X", 90)
    balise(n, "ScalingValues/Type", 2)
    for moment, t in (("Start", taille), ("End", fin)):
        for axe, v in zip("XY", t):
            balise(n, f"ScalingValues/Easing/{moment}/{axe}", alea(v))
    balise(n, "RendererCommonValues/ColorTexture", f"Texture/{texture}.png")
    balise(n, "RendererCommonValues/AlphaBlend", fusion)
    balise(n, "RendererCommonValues/Filter", 1)
    balise(n, "RendererCommonValues/ZWrite", False)
    balise(n, "RendererCommonValues/EmissiveScaling", eclat)
    balise(n, "RendererCommonValues/FadeOutType", 1)
    balise(n, "RendererCommonValues/FadeOut/Frame", fondu)
    if eveil:
        balise(n, "RendererCommonValues/FadeInType", 1)
        balise(n, "RendererCommonValues/FadeIn/Frame", eveil)
    balise(n, "DrawingValues/Type", 2)
    balise(n, "DrawingValues/Sprite/Billboard", sens)
    balise(n, "DrawingValues/ColorAll/Type", 1)
    for c, v in zip("RGBA", couleur):
        balise(n, f"DrawingValues/ColorAll/Random/{c}", alea(v), entier=True)
    balise(n, "Name", nom)
    ET.SubElement(n, "Children")
    return n


def projet(noeuds, duree):
    p = ET.Element("EffekseerProject")
    racine = ET.SubElement(p, "Root")
    balise(racine, "Name", "Root")
    ET.SubElement(racine, "Children").extend(noeuds)
    for nom, v in (("ToolVersion", "1.80"), ("Version", 3), ("StartFrame", 0), ("EndFrame", duree), ("IsLoop", False)):
        balise(p, nom, v)
    return p


# Longueurs en cases, durées en images (60 par seconde).
EFFETS = {
    # Boulet de bombarde : le sol s'éclaire, des braises jaillissent et retombent. Poussière et pierres sont faites par le jeu.
    "impact": lambda: projet([
        noeud("sol", "lueur", 1, 14, (1.0, 1.0), (2.6, 2.6), (255, 150, 58, 215), FONDU, AU_SOL, fondu=12, lieu=(0, 0.05, 0)),
        noeud("coeur", "lueur", 1, 8, (0.55, 0.55), (0.85, 0.85), (255, 226, 160, 255), fondu=7, lieu=(0, 0.42, 0)),
        noeud("braises", "trait", 24, (16, 34), ((0.07, 0.11), (0.20, 0.36)), (0.03, 0.07), (255, (96, 176), (22, 62), 255), FONDU, ELAN,
              lieu=((-0.08, 0.08), 0.1, (-0.08, 0.08)), elan=((-0.055, 0.055), (0.03, 0.09), (-0.055, 0.055)), poids=0.0048, fondu=8, eclat=1.3),
        noeud("escarbilles", "lueur", 10, (24, 44), ((0.10, 0.16),) * 2, (0.04, 0.04), (255, (84, 140), 20, 255), FONDU,
              lieu=((-0.12, 0.12), 0.1, (-0.12, 0.12)), elan=((-0.022, 0.022), (0.04, 0.085), (-0.022, 0.022)), poids=0.0036, fondu=14, eclat=1.3),
    ], 50),
    # Foudre du mage, là où elle touche : éclat bleuté et étincelles. Le trait de foudre est fait par le jeu.
    "eclair": lambda: projet([
        noeud("sol", "lueur", 1, 14, (0.7, 0.7), (1.9, 1.9), (104, 176, 255, 200), FONDU, AU_SOL, fondu=12, lieu=(0, 0.05, 0)),
        noeud("coeur", "lueur", 1, 8, (0.5, 0.5), (0.8, 0.8), (196, 230, 255, 255), fondu=7, lieu=(0, 0.42, 0)),
        noeud("etincelles", "trait", 18, (9, 24), ((0.06, 0.09), (0.18, 0.32)), (0.025, 0.06), ((150, 215), (212, 240), 255, 255), FONDU, ELAN,
              lieu=((-0.05, 0.05), 0.35, (-0.05, 0.05)), elan=((-0.06, 0.06), (0.0, 0.07), (-0.06, 0.06)), poids=0.004, fondu=6, eclat=1.4),
    ], 24),
    # Tour améliorée : un anneau doré s'élargit au sol et des éclats d'or montent le long des murs.
    "amelioration": lambda: projet([
        noeud("anneau", "anneau", 1, 36, (1.2, 1.2), (2.9, 2.9), (255, 194, 74, 230), FONDU, AU_SOL, fondu=28, eveil=3, lieu=(0, 0.05, 0), eclat=1.2),
        noeud("or", "eclat", 44, (30, 58), ((0.16, 0.30),) * 2, (0.05, 0.05), (255, (170, 210), (54, 100), 255), FONDU,
              lieu=((-0.56, 0.56), (0.0, 0.6), (-0.56, 0.56)), elan=((-0.002, 0.002), (0.010, 0.026), (-0.002, 0.002)), etale=22, fondu=18, eveil=5,
              eclat=1.3),
    ], 80),
}


if __name__ == "__main__":
    textures()
    with tempfile.TemporaryDirectory() as tmp:
        (Path(tmp) / "Texture").symlink_to(SORTIE / "Texture")
        for nom, construire in EFFETS.items():
            source, cible = Path(tmp) / f"{nom}.efkproj", Path(tmp) / f"{nom}.efkefc"
            ET.ElementTree(construire()).write(source, encoding="utf-8", xml_declaration=True)
            subprocess.run([sys.argv[1], "-cui", "-in", source, "-o", cible], check=True, timeout=120, capture_output=True)
            (SORTIE / cible.name).write_bytes(cible.read_bytes())
            print(nom, cible.stat().st_size, "octets")
