"""Habillage de l'interface : grain d'ardoise des panneaux, icônes claires des boutons, image d'ouverture.

Usage : python3 tools/graphismes/interface.py <icons.json du paquet npm @iconify-json/game-icons>
        python3 tools/graphismes/interface.py <photo.png d'un niveau, prise avec tools/capture.gd>

Écrit assets/ui/grain.png et assets/ui/icones/*.svg, ou assets/ui/ouverture.png (affichée pendant le
chargement du jeu). Les pictogrammes viennent de game-icons.net (CC BY 3.0, à créditer) ; les petites
pièces (curseur, cases à cocher, flèches) sont dessinées ici.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import peinture as p

UI = Path(__file__).resolve().parents[2] / "assets" / "ui"
POLICES = UI.parent / "fonts"

# Nom dans le jeu -> pictogramme de game-icons.net.
ICONES = {
    "or": "two-coins", "vies": "hearts", "vague": "skull-crossed-bones", "cor": "hunting-horn",
    "vitesse": "fast-forward-button", "pause": "pause-button", "lecture": "play-button",
    "ameliorer": "upgrade", "vendre": "receive-money", "cible": "archery-target",
    "epees": "crossed-swords", "carte": "treasure-map", "livre": "open-book", "coupe": "trophy-cup",
    "porte": "exit-door", "competences": "skills", "retour": "return-arrow", "recommencer": "anticlockwise-rotation",
    "retablir": "clockwise-rotation", "chateau": "castle", "tour": "white-tower", "cadenas": "padlock",
    "musique": "musical-notes", "son": "speaker", "etoile": "round-star", "reglages": "settings-knobs",
    "route": "stone-path", "riviere": "river", "lac": "water-drop", "objets": "oak", "deplacer": "compass",
    "gomme": "broom", "corbeille": "trash-can", "plume": "quill-ink", "partager": "tied-scroll",
    "copier": "scroll-unfurled", "marteau": "flat-hammer", "valider": "check-mark", "fermer": "cancel",
    "suivant": "fast-arrow",
}

# Petites pièces des curseurs, cases à cocher et listes : largeur, hauteur, dessin.
PIECES = {
    "curseur": (12, 18, '<rect x="1.5" y="1.5" width="9" height="15" rx="1.5" fill="#dfe3e2" stroke="#0c1013"/>'
                '<path d="M4.5 5.5v7M7.5 5.5v7" stroke="#7d8a90" stroke-width="1"/>'),
    "curseur_vif": (12, 18, '<rect x="1.5" y="1.5" width="9" height="15" rx="1.5" fill="#ffd27a" stroke="#0c1013"/>'
                    '<path d="M4.5 5.5v7M7.5 5.5v7" stroke="#8a6a2c" stroke-width="1"/>'),
    "case": (18, 18, '<rect x="1.5" y="1.5" width="15" height="15" rx="1.5" fill="#14191d" stroke="#5a6972"/>'),
    "case_cochee": (18, 18, '<rect x="1.5" y="1.5" width="15" height="15" rx="1.5" fill="#1d5566" stroke="#8fb4c0"/>'
                    '<path d="M4.8 9.4l3 3 5.6-6.6" fill="none" stroke="#fff" stroke-width="2.2"/>'),
    "bas": (12, 12, '<path d="M2 4l4 4.6L10 4" fill="none" stroke="#e6e4dc" stroke-width="1.8"/>'),
    "haut": (12, 12, '<path d="M2 8l4-4.6L10 8" fill="none" stroke="#e6e4dc" stroke-width="1.8"/>'),
}

# Au-dessus d'une tour bloquée par un chef (voir scripts/tower_look.gd).
PASTILLE = """<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 512 512">
<circle cx="256" cy="256" r="232" fill="#12161b" fill-opacity=".9" stroke="#f06a4e" stroke-width="30"/>
<g transform="translate(108 96) scale(.58)">{cadenas}</g></svg>
"""

LICENCE = """Icônes de l'interface : game-icons.net
Auteurs : Lorc, Delapouite et contributeurs (https://game-icons.net/about.html#authors)
Licence : Creative Commons Attribution 3.0 (https://creativecommons.org/licenses/by/3.0/)
Modifications : recadrage en 24 x 24 et couleur blanche, teintée par le jeu.

Le cadenas sert aussi dans assets/ui/bloquee.svg, posé sur une pastille.

Dessinés pour le jeu (tools/graphismes/interface.py), sans rapport avec game-icons.net :
{pieces}
"""


def grain(n=256):
    """Ardoise : grain très fin, nuages légers et quelques rayures. Blanc ou noir selon le signe,
    l'opacité dit la force : l'image se pose telle quelle sur n'importe quelle couleur."""
    fin = p.rng(1).normal(size=(n, n))
    a = 0.55 * fin + 1.3 * (p.bruit(3, seed=2, n=n) - 0.5) + 1.5 * (p.bruit(40, seed=3, n=n) - 0.5)
    a += 1.1 * (p.bruit(26, 2, seed=4, n=n) - 0.5)
    r = p.rng(9)
    yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(16):
        x, y, ang, long = r.uniform(0, n), r.uniform(0, n), r.normal(0.5, 0.35), r.uniform(12, 46)
        dx, dy = (xx - x + n / 2) % n - n / 2, (yy - y + n / 2) % n - n / 2
        le, tr = dx * np.cos(ang) + dy * np.sin(ang), -dx * np.sin(ang) + dy * np.cos(ang)
        a += 1.5 * r.uniform(0.4, 1.0) * np.exp(-((tr / 0.6) ** 2)) * np.clip(1 - np.abs(le) / long, 0, 1)
    a = np.clip(a / 3.0, -1, 1)
    img = np.zeros((n, n, 4))
    img[..., :3] = (a > 0)[..., None]
    img[..., 3] = np.abs(a)
    return Image.fromarray((img * 255).astype(np.uint8), "RGBA")


def ouverture(photo, taille=(1280, 720)):
    """Le niveau 1 sous le voile de l'accueil, titre au même endroit : le menu apparaît sans que rien ne bouge
    (voir _build_intro dans scripts/hud.gd)."""
    x = np.linspace(0, 1, taille[0])[None, :, None]
    voile = 0.93 + (0.10 - 0.93) * np.clip((x - 0.3) / 0.7, 0, 1)
    vue = np.asarray(Image.open(photo).convert("RGB").resize(taille, Image.LANCZOS), dtype=float)
    img = Image.fromarray((vue * (1 - voile) + np.array([5.6, 9.2, 12.2]) * voile).astype(np.uint8))
    d = ImageDraw.Draw(img)
    titre = ImageFont.truetype(str(POLICES / "PirataOne.ttf"), 60)
    for haut, ligne in ((73, "The Return of"), (155, "the Dark Age")):
        d.text((90, haut - titre.getbbox(ligne)[1]), ligne, font=titre, fill="#fac966", stroke_width=4, stroke_fill="#05080a")
    d.text((90, 224), "Chargement…", font=ImageFont.truetype(str(POLICES / "Alegreya.ttf"), 18), fill="#f2f0e6")
    img.save(UI / "ouverture.png", optimize=True)


def main(source):
    dossier = UI / "icones"
    dossier.mkdir(parents=True, exist_ok=True)
    grain().save(UI / "grain.png")
    dessins = json.loads(Path(source).read_text())["icons"]
    for nom, origine in ICONES.items():
        corps = dessins[origine]["body"].replace("currentColor", "#fff")
        (dossier / f"{nom}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 512 512">{corps}</svg>\n')
    for nom, (w, h, corps) in PIECES.items():
        (dossier / f"{nom}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{corps}</svg>\n')
    cadenas = dessins[ICONES["cadenas"]]["body"].replace("currentColor", "#fff")
    (UI / "bloquee.svg").write_text(PASTILLE.format(cadenas=cadenas))
    (dossier / "LICENCE-game-icons.txt").write_text(LICENCE.format(pieces=", ".join(f"{n}.svg" for n in PIECES)))
    print(len(ICONES), "icônes,", len(PIECES), "pièces")


if __name__ == "__main__":
    (ouverture if sys.argv[1].endswith(".png") else main)(sys.argv[1])
