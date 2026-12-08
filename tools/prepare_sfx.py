"""Prépare les bruitages des tours à partir de sons libres de droits.

Pour chaque son du jeu : extrait le bon passage du fichier source, coupe les graves
inutiles, ajoute un fondu d'entrée et de sortie, égalise le volume (même intensité
perçue, crête plafonnée), puis écrit un .ogg mono léger dans assets/audio/sfx/.

Sources : Sonniss #GameAudioGDC Bundle 2026 (libre de droits, usage commercial sans
attribution), et shoot.ogg (tir à l'arc) fourni par Théo. Usage :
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
    "piques": (B + "344 Audio - Historical Weapons Vol. 2/WEAPSwrd_Sword Slide Cuts, Metallic, Impact CM4 2_344 Audio_Medieval Weapons Vol 2.wav", 4.32, 4.74, -5,
               # Trop aigu tel quel : on le descend d'environ 4 demi-tons et on adoucit les aigus.
               "aresample=44100,asetrate=44100*0.8,aresample=44100,lowpass=f=3000"),
    "fiole": (B + "Cinematic Sound Design - Ultra Transitions & Impacts/Woosh Sweep Slide Infographics Basic.wav", 0.0, 0.30, -5),
    "poison": (B + "344 Audio - Elemental Palette Designed Vol. 1/WATRMisc_Water, Liquid Impact, Bubble, Sci Fi, Hit 04_344 Audio_Elemental Palette Designed Vol 1.wav", 0.10, 0.85, -2),
}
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


def main(root, out="assets/audio/sfx"):
    os.makedirs(out, exist_ok=True)
    only = set(os.environ.get("ONLY", "").split(",")) - {""}
    for name, (src, a, b, g, *extra) in SOUNDS.items():
        if only and name not in only:
            continue
        x = process(read(os.path.join(root, src), a, b, *extra), g)
        with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
            with wave.open(tmp.name, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((x * 32767).astype(np.int16).tobytes())
            subprocess.run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", tmp.name,
                            "-c:a", "libvorbis", "-q:a", "4", os.path.join(out, name + ".ogg")], check=True)
        print(f"ok {name}: {len(x) / SR:.2f} s, crête {20 * np.log10(np.abs(x).max()):.1f} dB")


if __name__ == "__main__":
    main(sys.argv[1], *sys.argv[2:])
