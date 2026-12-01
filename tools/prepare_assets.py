"""Prépare les sprites du jeu à partir des packs Kenney (CC0) décompressés.

Usage : python3 tools/prepare_assets.py <dossier_tower_defense> <dossier_farm> <dossier_dungeon> <dossier_bases>

Chaque sprite est mis à l'échelle de la carte (losange de 70 px de large),
recadré, puis enregistré dans assets/sprites/. Le point d'ancrage (centre du
sol de la case) est écrit dans scripts/sprite_data.gd.
"""
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")
TILE_W = 70.0
TD_SCALE = TILE_W / 132.0
MINI_SCALE = TILE_W / 256.0
CHAR_SCALE = 0.30

anchors = {}
lifts = {}


def opaque_rows(im, x):
    a = im.split()[3]
    return [y for y in range(im.size[1]) if a.getpixel((x, y)) > 100]


def save(name, im, anchor, scale):
    im = im.convert("RGBA")
    w, h = im.size
    im = im.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)
    ax, ay = anchor[0] * scale, anchor[1] * scale
    bb = im.getbbox()
    im = im.crop(bb)
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    anchors[name] = (round(ax - bb[0], 1), round(ay - bb[1], 1))


def td_tile(path, name, thick=True):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    bottom = opaque_rows(im, w // 2)[-1]
    cy = bottom - 64 if thick else 33
    save(name, im, (w / 2, cy), TD_SCALE)


def td_piece(path, name):
    """Morceau de tour empilable : ancre = centre du losange du bas."""
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    bottom = opaque_rows(im, w // 2)[-1]
    base_c = bottom - w / 4
    left = opaque_rows(im, im.getbbox()[0] + 2)
    top_c = left[0] if left else base_c
    save(name, im, (w / 2, base_c), TD_SCALE)
    lifts[name] = round((base_c - top_c) * TD_SCALE, 1)


def mini(path, name, scale=MINI_SCALE, anchor=(128, 437)):
    save(name, Image.open(path), anchor, scale)


def main():
    td, farm, dungeon, bases = sys.argv[1:5]
    os.makedirs(OUT, exist_ok=True)
    land = os.path.join(td, "PNG", "Landscape")
    td_tile(os.path.join(land, "landscape_13.png"), "ground_grass")
    td_tile(os.path.join(land, "landscape_17.png"), "ground_dirt", thick=False)
    det = os.path.join(td, "PNG", "Details")
    for f in sorted(os.listdir(det)):
        td_tile(os.path.join(det, f), "decor_" + f[:-4])
    for color, folder in (("grey", "Towers (grey)"), ("brown", "Towers (brown)"), ("red", "Towers (red)")):
        for n in ("01", "07", "22", "25", "28", "30", "36", "46", "47", "51", "53"):
            td_piece(os.path.join(td, "PNG", folder, "tower_%s.png" % n), "tower_%s_%s" % (color, n))
    fi = os.path.join(farm, "Isometric")
    for n in ("hayBales", "hayBalesStacked", "hay", "fenceLow", "fenceHigh", "fenceLowBroken", "corn",
              "cornDouble", "cornYoung", "sacksCrate", "sack", "dirtFarmland", "chimneyBase"):
        for d in ("S", "E"):
            mini(os.path.join(fi, "%s_%s.png" % (n, d)), "farm_%s_%s" % (n, d))
    di = os.path.join(dungeon, "Isometric")
    for n in ("barrels", "barrel", "barrelsStacked", "woodenCrate", "woodenCrates", "woodenPile", "stoneWall",
              "stoneWallBroken", "stoneWallHalf", "stoneColumn", "stoneWallAged", "chestClosed", "stoneWallRoundBroken"):
        for d in ("S", "E"):
            mini(os.path.join(di, "%s_%s.png" % (n, d)), "dungeon_%s_%s" % (n, d))
    bi = os.path.join(bases, "Isometric")
    for n in ("base_stone_flat", "square_wood_flat", "square_stone_flat", "base_wood_flat"):
        mini(os.path.join(bi, n + "_S.png"), "base_" + n)
    ch = os.path.join(dungeon, "Characters", "Male")
    for d in range(8):
        mini(os.path.join(ch, "Male_%d_Idle0.png" % d), "man_%d_idle" % d, CHAR_SCALE, (128, 450))
        for f in range(10):
            mini(os.path.join(ch, "Male_%d_Run%d.png" % (d, f)), "man_%d_run%d" % (d, f), CHAR_SCALE, (128, 450))

    with open(os.path.join(ROOT, "scripts", "sprite_data.gd"), "w", encoding="utf-8") as fh:
        fh.write("## Fichier généré par tools/prepare_assets.py : ne pas modifier à la main.\n")
        fh.write("## ANCHORS : point du sprite à placer au centre du sol de la case.\n")
        fh.write("## LIFTS : hauteur d'un morceau de tour, pour empiler le suivant.\n")
        fh.write("extends RefCounted\n\nconst ANCHORS := {\n")
        for k in sorted(anchors):
            fh.write('\t"%s": Vector2(%s, %s),\n' % (k, anchors[k][0], anchors[k][1]))
        fh.write("}\n\nconst LIFTS := {\n")
        for k in sorted(lifts):
            fh.write('\t"%s": %s,\n' % (k, lifts[k]))
        fh.write("}\n")
    print(len(anchors), "sprites")


if __name__ == "__main__":
    main()
