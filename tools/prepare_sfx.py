"""Prépare les bruitages des tours à partir de sons libres de droits.

Pour chaque son du jeu : extrait le bon passage du fichier source, coupe les graves
inutiles, ajoute un fondu d'entrée et de sortie, égalise le volume (même intensité
perçue, crête plafonnée), puis écrit un .ogg mono léger dans assets/audio/sfx/.

Sources : Sonniss #GameAudioGDC Bundle 2026 (libre de droits, usage commercial sans
attribution), shoot.ogg (tir à l'arc) fourni par Théo, et cloth1.ogg du pack Kenney RPG Audio (CC0)
pour l'élan des piquiers. Usage :
  python3 tools/prepare_sfx.py <dossier contenant Sonniss.com-GDC2026-GameAudioBundle>
(nécessite numpy et ffmpeg)
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
B = "Sonniss.com-GDC2026-GameAudioBundle/"
# nom du jeu : (fichier source, début s, fin s, intensité relative en dB[, filtre ffmpeg en plus])
SOUNDS = {
    # Tir à l'arc fourni par Théo (shoot.ogg, rangé à côté du pack Sonniss).
    "arc": ("shoot.ogg", 0.0, 0.45, -2),
    "fleche": (B + "Cinematic Sound Design - Cartoon Bloopers/Arrow Hit Rattle.wav", 0.30, 0.70, -4),
    "catapulte": (B + "344 Audio - Historical Weapons Vol. 2/WEAPBlnt_Spear And Stick Impact, Wooden MKH 2_344 Audio_Medieval Weapons Vol 2.wav", 1.32, 1.76, 0),
    "rocher": (B + "Cinematic Sound Design - Colossal Impacts/Woosh Debris.wav", 0.30, 1.00, 0),
    "fiole": (B + "Cinematic Sound Design - Ultra Transitions & Impacts/Woosh Sweep Slide Infographics Basic.wav", 0.0, 0.30, -5),
    "poison": (B + "344 Audio - Elemental Palette Designed Vol. 1/WATRMisc_Water, Liquid Impact, Bubble, Sci Fi, Hit 04_344 Audio_Elemental Palette Designed Vol 1.wav", 0.10, 0.85, -2),
}
# Piquiers : élan (frottement d'étoffe, Kenney RPG Audio, CC0, dézippé à côté du pack Sonniss)
# puis impact sourd, les deux assombris et l'impact descendu d'environ 3 demi-tons.
PIQUES_SWING = ("Audio/cloth1.ogg", 0.0, 0.18, "lowpass=f=2200")
PIQUES_HIT = (B + "Epic Stock Media - Tower Defense Game/WOODImpt_Hit Blood Spill Splat Wood Impact Light Hit Squelch Small Thump 03_ESM_TDG.wav",
              0.0, 0.33, "aresample=44100,asetrate=44100*0.84,aresample=44100,lowpass=f=2200")
PIQUES_GAIN = -2
TARGET_RMS_DB = -21.0
PEAK_DB = -3.0


def read(path, start, end, extra=""):
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        subprocess.run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-ss", str(start), "-to", str(end),
                        "-i", path, "-ac", "1", "-ar", str(SR), "-af", "highpass=f=70" + ("," + extra if extra else ""), tmp.name], check=True)
        with wave.open(tmp.name) as w:
            return np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768


def process(x, gain_db):
    n_in, n_out = int(0.004 * SR), int(0.12 * SR)
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.linspace(1, 0, n_out) ** 2
    # Intensité mesurée sur la partie forte du son (fenêtres de 50 ms).
    win = int(0.05 * SR)
    rms = max(np.sqrt(np.mean(x[i:i + win] ** 2)) for i in range(0, max(1, len(x) - win), win // 2))
    x = x * 10 ** ((TARGET_RMS_DB + gain_db) / 20) / max(rms, 1e-9)
    peak = np.abs(x).max()
    if peak > 10 ** (PEAK_DB / 20):
        x *= 10 ** (PEAK_DB / 20) / peak
    return x


def piques(root):
    sw = read(os.path.join(root, PIQUES_SWING[0]), *PIQUES_SWING[1:])
    hit = read(os.path.join(root, PIQUES_HIT[0]), *PIQUES_HIT[1:])
    gap = int(0.12 * SR)
    x = np.zeros(gap + len(hit))
    x[:len(sw)] += sw * 0.6
    x[gap:] += hit
    return process(x, PIQUES_GAIN)


def write(x, path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", tmp.name,
                        "-c:a", "libvorbis", "-q:a", "4", path], check=True)


def main(root, out="assets/audio/sfx"):
    os.makedirs(out, exist_ok=True)
    only = set(os.environ.get("ONLY", "").split(",")) - {""}
    for name, (src, a, b, g, *extra) in SOUNDS.items():
        if only and name not in only:
            continue
        x = process(read(os.path.join(root, src), a, b, *extra), g)
        write(x, os.path.join(out, name + ".ogg"))
        print(f"ok {name}: {len(x) / SR:.2f} s, crête {20 * np.log10(np.abs(x).max()):.1f} dB")
    if not only or "piques" in only:
        x = piques(root)
        write(x, os.path.join(out, "piques.ogg"))
        print(f"ok piques: {len(x) / SR:.2f} s, crête {20 * np.log10(np.abs(x).max()):.1f} dB")


if __name__ == "__main__":
    main(sys.argv[1], *sys.argv[2:])
