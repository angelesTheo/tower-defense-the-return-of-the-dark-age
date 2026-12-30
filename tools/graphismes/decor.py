"""Bâtiments, machines et objets du décor (assets/models/decor/*.glb).

Lancement : python tools/graphismes/decor.py [noms…]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from forge import Modele, ecrire, tourner, v3  # noqa: E402
from nature import rocher  # noqa: E402

SORTIE = Path(__file__).parents[2] / "assets" / "models" / "decor"


def pont(seed=1):
    """Pont de bois sur une case, route d'est en ouest."""
    m = Modele(seed)
    n = 11
    for k in range(n):
        x = -0.5 + (k + 0.5) / n
        m.boite((x, -0.012 + m.hasard(-0.004, 0.004), m.hasard(-0.012, 0.012)), (1 / n * 0.93, 0.035, 0.94), "rondin",
                m.nuance((0.95, 0.92, 0.9), 0.12), sens="z", biseau=0.008, bouts="bout")
    for z in (-0.44, 0.44):
        m.rondin((-0.58, -0.06, z * 0.8), (0.58, -0.06, z * 0.8), 0.045, 6, (0.8, 0.78, 0.76))
        for x in (-0.46, 0.0, 0.46):
            m.rondin((x, -0.38, z), (x, 0.17, z), 0.032, 6, m.nuance((0.9, 0.86, 0.82)), pointe=0.04)
        m.rondin((-0.56, 0.115, z), (0.56, 0.115, z), 0.022, 6, m.nuance((1.0, 0.95, 0.9)))
    for x in (-0.53, 0.53):
        for z in (-0.4, -0.2, 0.0, 0.2, 0.4):
            m.boite((x, -0.09, z), (0.13, 0.17, 0.2), "roc", m.nuance((1.05, 1.0, 0.92), 0.12), biseau=0.02, jeu=0.008)
    return m


def eclat_pierre(seed=3):
    """Caillou d'environ un mètre, à réduire : éclat projeté par un rocher ou un boulet."""
    m = Modele(seed)
    b, _ = rocher(seed, (0.5, 0.42, 0.46), n=1)
    m.ajouter(b, (0, 0, 0))
    return m


def eclat_bois(seed=4):
    """Bout de planche brisée (25 cm), projeté quand une machine de guerre est détruite."""
    m = Modele(seed)
    m.boite((0, 0, -0.02), (0.05, 0.022, 0.18), "rondin", (0.95, 0.9, 0.86), sens="z", bouts="bout")
    m.boite((-0.012, 0, 0.09), (0.022, 0.02, 0.07), "rondin", (1.05, 1.0, 0.94), sens="z", bouts="bout")
    m.boite((0.014, 0.002, 0.075), (0.014, 0.016, 0.035), "rondin", (1.0, 0.95, 0.9), sens="z", bouts="bout")
    return m


MODELES = {"pont": pont, "eclat_pierre": eclat_pierre, "eclat_bois": eclat_bois}


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    for nom in sys.argv[1:] or MODELES:
        m = MODELES[nom]()
        m.subdiviser(0.3)
        m.ombrer(36, 0.5)
        ecrire(SORTIE / f"{nom}.glb", m.surfaces(), nom)
        print(nom, m.triangles(), "triangles")


if __name__ == "__main__":
    main()
