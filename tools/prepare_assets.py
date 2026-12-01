"""Prépare les sprites du jeu à partir du pack Kenney « Medieval RTS » (CC0) décompressé.

Usage : python3 tools/prepare_assets.py <dossier_kenney_medieval-rts>

On prend les images « Retina » (2x) sans les redimensionner : le jeu les dessine
à demi-taille, ce qui reste net même en plein écran sur un grand moniteur.
Chaque image est recadrée ; son point d'ancrage (le centre de l'image d'origine)
est écrit dans scripts/sprite_data.gd.
"""
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")

TILES = [3, 4, 5, 6, 7, 17, 18, 19, 20, 21, 27, 28, 31, 32, 33, 34, 35] + list(range(41, 59))
ENVIRONMENT = list(range(1, 22))
STRUCTURES = list(range(1, 24))
UNITS = list(range(1, 25))


def export(src, name, crop=True):
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    bb = im.getbbox() if crop else (0, 0, w, h)
    im.crop(bb).save(os.path.join(OUT, name + ".png"), optimize=True)
    return (w / 2 - bb[0], h / 2 - bb[1])


def main():
    pack = os.path.join(sys.argv[1], "PNG", "Retina")
    os.makedirs(OUT, exist_ok=True)
    anchors = {}
    for n in TILES:
        anchors["tile_%02d" % n] = export(os.path.join(pack, "Tile", "medievalTile_%02d.png" % n), "tile_%02d" % n, crop=False)
    for n in ENVIRONMENT:
        anchors["env_%02d" % n] = export(os.path.join(pack, "Environment", "medievalEnvironment_%02d.png" % n), "env_%02d" % n)
    for n in STRUCTURES:
        anchors["str_%02d" % n] = export(os.path.join(pack, "Structure", "medievalStructure_%02d.png" % n), "str_%02d" % n)
    for n in UNITS:
        anchors["unit_%02d" % n] = export(os.path.join(pack, "Unit", "medievalUnit_%02d.png" % n), "unit_%02d" % n)
    with open(os.path.join(ROOT, "scripts", "sprite_data.gd"), "w", encoding="utf-8") as fh:
        fh.write("## Fichier généré par tools/prepare_assets.py : ne pas modifier à la main.\n")
        fh.write("## ANCHORS : point du sprite (en pixels Retina) à placer sur la position voulue.\n")
        fh.write("extends RefCounted\n\nconst ANCHORS := {\n")
        for k in sorted(anchors):
            fh.write('\t"%s": Vector2(%s, %s),\n' % (k, anchors[k][0], anchors[k][1]))
        fh.write("}\n")
    print(len(anchors), "sprites")


if __name__ == "__main__":
    main()
