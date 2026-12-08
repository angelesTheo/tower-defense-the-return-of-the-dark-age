"""Copie dans assets/ui/ les cadres du pack Kenney « Fantasy UI Borders » (CC0) utilisés
par l'interface, et compose un séparateur symétrique à partir de divider-003.

Usage : python3 tools/prepare_ui.py <dossier dézippé du pack>
"""
import shutil
import sys
from pathlib import Path

from PIL import Image

# Cadres utilisés (version « Default », 48 px, traits de 2 px).
STYLES = ["009", "011", "015", "027"]


def main(pack: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    src = pack / "PNG" / "Default"
    for n in STYLES:
        shutil.copy(src / "Border" / f"panel-border-{n}.png", out / f"border-{n}.png")
        shutil.copy(src / "Panel" / f"panel-{n}.png", out / f"fill-{n}.png")
    # Séparateur : ornement à chaque bout, trait double au milieu (étiré).
    d = Image.open(src / "Divider" / "divider-003.png").convert("RGBA")
    orn = d.crop((76, 0, 96, d.height))
    line = d.crop((0, 0, 8, d.height))
    sep = Image.new("RGBA", (48, d.height))
    sep.paste(orn.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
    sep.paste(line, (20, 0))
    sep.paste(orn, (28, 0))
    # Version fine (10 px de haut) pour ne pas trop allonger le panneau latéral.
    sep.crop((0, 4, sep.width, 14)).save(out / "divider.png")
    shutil.copy(pack / "License.txt", out / "LICENSE-kenney-fantasy-ui-borders.txt")
    print("ok", out)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2] if len(sys.argv) > 2 else "assets/ui"))
