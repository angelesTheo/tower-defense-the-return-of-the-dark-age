"""Compose une musique originale différente pour chacun des 100 niveaux.

Chaque niveau reçoit une boucle de 16 mesures tirée d'une graine fixe : tonalité,
mode, tempo, suite d'accords, mélodie, instrument soliste et rythme changent
d'un niveau à l'autre, avec une couleur propre à chaque chapitre :
  - chapitre 1 (Forêt de Brumeval) : modes clairs, flûte, tempo allant ;
  - chapitre 2 (Marches d'Automne) : modes mineurs, vièle, tambourin ;
  - chapitre 3 (Terres de Cendre) : phrygien et mineur harmonique, chalumeau
    et cor graves, tambours de guerre, tempo lent ;
  - chapitres 4 à 10 : marais (dorien, cor et flûte, lent), cols de givre (éolien,
    cor), côte (mixolydien, vièle, allant), ruines (mineur harmonique, chalumeau),
    cimetière (phrygien, très lent), plaines brûlées (rapide et martial) et
    citadelle (phrygien, cor grave).
Le dernier niveau de chaque chapitre (boss) est plus rapide et plus percussif.

Les instruments de base (luth, flûte, nappe, tambour, réverbération) viennent de
compose_music.py. Tout est synthétisé : aucun échantillon externe.

Usage : python3 tools/compose_levels.py assets/audio [numéro ...]
(nécessite numpy et ffmpeg avec libvorbis)
"""
import os
import subprocess
import sys
import tempfile
import wave
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose_music as cm  # noqa: E402

SR = cm.SR
LEVELS = 100
PER_CHAPTER = 10

MODES = {
    "ionien": [0, 2, 4, 5, 7, 9, 11],
    "dorien": [0, 2, 3, 5, 7, 9, 10],
    "mixolydien": [0, 2, 4, 5, 7, 9, 10],
    "éolien": [0, 2, 3, 5, 7, 8, 10],
    "phrygien": [0, 1, 3, 5, 7, 8, 10],
    "harmonique": [0, 2, 3, 5, 7, 8, 11],
}

CHAPTERS = [
    {"modes": ["dorien", "ionien", "mixolydien", "éolien", "dorien"], "tempo": (86, 100),
     "leads": ["flute", "flute", "fiddle"], "roots": [50, 52, 48, 53, 55]},
    {"modes": ["éolien", "dorien", "mixolydien", "éolien", "harmonique"], "tempo": (76, 90),
     "leads": ["fiddle", "fiddle", "flute", "shawm"], "roots": [45, 47, 50, 52, 48]},
    {"modes": ["phrygien", "harmonique", "éolien", "phrygien"], "tempo": (64, 78),
     "leads": ["shawm", "horn", "fiddle"], "roots": [45, 43, 46, 48, 50]},
    {"modes": ["dorien", "éolien", "phrygien", "éolien"], "tempo": (70, 84),
     "leads": ["flute", "horn", "fiddle"], "roots": [43, 45, 47, 50]},
    {"modes": ["éolien", "dorien", "ionien", "éolien"], "tempo": (72, 86),
     "leads": ["horn", "flute", "horn"], "roots": [48, 50, 52, 45]},
    {"modes": ["mixolydien", "dorien", "ionien", "éolien"], "tempo": (84, 98),
     "leads": ["fiddle", "flute", "shawm"], "roots": [50, 52, 55, 48]},
    {"modes": ["harmonique", "dorien", "éolien", "mixolydien"], "tempo": (78, 92),
     "leads": ["shawm", "fiddle", "horn"], "roots": [47, 45, 52, 50]},
    {"modes": ["phrygien", "éolien", "harmonique"], "tempo": (60, 72),
     "leads": ["horn", "fiddle", "shawm"], "roots": [43, 45, 41, 46]},
    {"modes": ["harmonique", "phrygien", "éolien"], "tempo": (82, 96),
     "leads": ["shawm", "horn", "fiddle"], "roots": [45, 47, 43, 48]},
    {"modes": ["phrygien", "harmonique", "phrygien", "éolien"], "tempo": (66, 80),
     "leads": ["horn", "shawm", "horn"], "roots": [41, 43, 45, 46]},
]

# Suites d'accords en degrés de la gamme (0 = tonique), une par phrase de 4 mesures.
PROGRESSIONS = [
    [0, 6, 5, 4], [0, 3, 4, 0], [0, 5, 3, 4], [0, 2, 3, 4], [0, 6, 3, 0],
    [0, 4, 5, 3], [0, 3, 6, 4], [5, 3, 0, 4], [0, 5, 6, 0], [3, 4, 0, 0],
]
DARK_PROGRESSIONS = [[0, 1, 0, 6], [0, 5, 1, 0], [0, 6, 5, 1], [0, 3, 1, 0]]

# Rythmes d'une mesure de mélodie (durées en temps, total 4).
RHYTHMS = [
    [1, 1, 1, 1], [1.5, 0.5, 1, 1], [2, 1, 1], [1, 0.5, 0.5, 2], [0.5, 0.5, 1, 2],
    [1, 1, 2], [1.5, 0.5, 2], [0.5, 0.5, 0.5, 0.5, 2], [3, 1],
]
ARPEGGIOS = [
    [0, 1, 2, 4, 3, 2, 1, 2], [0, 2, 1, 2, 3, 2, 1, 2], [0, 1, 2, 3, 4, 3, 2, 1],
    [0, 2, 4, 2, 0, 2, 4, 2], [0, 0, 2, 1, 3, 1, 2, 1],
]


def fiddle(rng, midi, beats, beat):
    """Vièle à archet : dents de scie adoucies, vibrato et attaque lente."""
    n = int((beats * beat + 0.2) * SR)
    t = np.arange(n) / SR
    f = cm.hz(midi)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip(t / 0.3, 0, 1)
    phase = 2 * np.pi * f * np.cumsum(vib) / SR
    tone = sum(np.sin(h * phase) / h ** 1.15 for h in range(1, 9))
    bow = np.convolve(rng.normal(0, 1, n), np.ones(20) / 20, mode="same") * 0.04
    return (tone * 0.5 + bow) * cm.env(n, 0.09, 0.18) * 0.085


def shawm(rng, midi, beats, beat):
    """Chalumeau (bombarde) : son nasal riche en harmoniques."""
    n = int((beats * beat + 0.15) * SR)
    t = np.arange(n) / SR
    f = cm.hz(midi)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 4.8 * t)
    phase = 2 * np.pi * f * np.cumsum(vib) / SR
    amps = [1.0, 0.8, 0.65, 0.5, 0.4, 0.28, 0.2, 0.12]
    tone = sum(a * np.sin((h + 1) * phase) for h, a in enumerate(amps))
    return tone * cm.env(n, 0.04, 0.12) * 0.045


def horn(rng, midi, beats, beat):
    """Cor grave : peu d'harmoniques, attaque douce."""
    n = int((beats * beat + 0.3) * SR)
    t = np.arange(n) / SR
    phase = 2 * np.pi * cm.hz(midi - 12) * t
    bright = np.clip(t / 0.25, 0, 1)
    tone = (np.sin(phase) + 0.5 * bright * np.sin(2 * phase)
            + 0.25 * bright * np.sin(3 * phase) + 0.1 * np.sin(4 * phase))
    return tone * cm.env(n, 0.12, 0.25) * 0.11


def flute(rng, midi, beats, beat):
    return cm.flute(midi, beats)


LEADS = {"flute": flute, "fiddle": fiddle, "shawm": shawm, "horn": horn}


def drone(root, length, dark):
    t = np.arange(length) / SR
    out = np.zeros(length)
    for m, amp in ((root - 12, 1.0), (root - 5, 0.55), (root, 0.25)):
        f = cm.hz(m)
        for h in range(1, 7):
            out += amp * np.sin(2 * np.pi * f * h * t) / (h ** (1.3 if dark else 1.6))
    out *= 0.75 + 0.25 * np.sin(2 * np.pi * 4 * t / (length / SR))
    return out * (0.06 if dark else 0.045)


def tambourine(rng, strength):
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    jingle = rng.normal(0, 1, n) * np.exp(-t * 22)
    jingle = jingle - np.convolve(jingle, np.ones(4) / 4, mode="same")  # garde les aigus
    return jingle * strength * 0.12


def compose(level):
    ch = level // PER_CHAPTER
    local = level % PER_CHAPTER
    boss = local == PER_CHAPTER - 1
    spec = CHAPTERS[ch]
    rng = np.random.default_rng(4242 + 97 * level)
    cm.rng = rng

    mode_name = "harmonique" if boss else spec["modes"][local % len(spec["modes"])]
    scale = MODES[mode_name]
    root = spec["roots"][(local * 3 + ch) % len(spec["roots"])]
    lo, hi = spec["tempo"]
    bpm = int(rng.integers(lo, hi + 1)) + (10 if boss else 0)
    beat = 60.0 / bpm
    bar = 4 * beat
    cm.BEAT = beat
    length = int(16 * bar * SR)
    lead_name = "shawm" if boss and ch < 2 else spec["leads"][local % len(spec["leads"])]
    lead = LEADS[lead_name]
    dark = ch in (2, 7, 8, 9) or boss

    def note(degree, octave=0):
        o, d = divmod(degree, 7)
        return root + scale[d] + 12 * (o + octave)

    def triad(degree):
        return [note(degree), note(degree + 2), note(degree + 4)]

    # Suite d'accords : phrases A A' B A' (la dernière mesure ramène à la tonique).
    dominant = 1 if mode_name == "phrygien" else 4
    progs = DARK_PROGRESSIONS if mode_name == "phrygien" else PROGRESSIONS
    a = list(progs[rng.integers(len(progs))])
    b = list(PROGRESSIONS[rng.integers(len(PROGRESSIONS))])
    a2 = a[:3] + [dominant]
    chords = a + a2 + b + a2

    buf = np.zeros(length)
    buf += drone(root, length, dark)
    arp = ARPEGGIOS[rng.integers(len(ARPEGGIOS))]
    for bi, deg in enumerate(chords):
        start = bi * bar
        tri = triad(deg)
        while tri[0] > root + 4:
            tri = [x - 12 for x in tri]
        cm.add(buf, start, cm.pad(tri, bar) * (1.3 if dark else 1.0))
        tones = [tri[0] - 12, tri[1] - 12 if tri[1] - 12 >= root - 12 else tri[1], tri[2], tri[0] + 12, tri[1] + 12]
        for k, idx in enumerate(arp):
            if dark and k % 2 == 1 and rng.random() < 0.4:
                continue  # arpège plus clairsemé dans les morceaux sombres
            vel = 1.0 if k % 2 == 0 else 0.65
            cm.add(buf, start + k * beat / 2 + rng.uniform(0, 0.012), cm.lute(tones[idx] + 12, beat / 2, vel))
        soft = 0.5 if bi < 4 else 1.0
        if dark:
            # Tambours de guerre : coups graves, roulement en fin de phrase.
            cm.add(buf, start, cm.drum(soft * 1.3))
            cm.add(buf, start + 1.5 * beat, cm.drum(soft * 0.7))
            cm.add(buf, start + 2 * beat, cm.drum(soft * 1.1))
            if bi % 4 == 3:
                for r in range(4):
                    cm.add(buf, start + (3 + r * 0.25) * beat, cm.drum(soft * (0.4 + 0.15 * r), low=False))
        else:
            cm.add(buf, start, cm.drum(soft))
            cm.add(buf, start + 2 * beat, cm.drum(soft * 0.6))
            cm.add(buf, start + 3.5 * beat, cm.drum(soft * 0.35, low=False))
            if ch == 1:
                for k in range(4):
                    cm.add(buf, start + (k + 0.5) * beat, tambourine(rng, soft * (0.8 if k % 2 else 0.5)))
            if bi % 4 == 3:
                cm.add(buf, start + 3 * beat, cm.drum(soft * 0.45, low=False))

    # Mélodie (degrés de gamme) : une note de l'accord sur le temps fort,
    # puis des pas conjoints ou de petits sauts.
    def phrase(bars):
        out = []
        pos = int(rng.integers(7, 10))
        for deg in bars:
            rhythm = RHYTHMS[rng.integers(len(RHYTHMS))]
            notes = []
            for j, d in enumerate(rhythm):
                if j == 0:
                    cands = [deg + 7 + c for c in (0, 2, 4)] + [deg + 14]
                    pos = min(cands, key=lambda c: abs(c - pos))
                else:
                    pos += int(rng.choice([-2, -1, -1, 1, 1, 2]))
                pos = int(np.clip(pos, 5, 15))
                notes.append([pos, d])
            out.append(notes)
        return out

    # Mesures 5 à 16 : phrase A, phrase B, puis A reprise avec une fin sur la tonique.
    mel_a = phrase(chords[4:8])
    mel_b = phrase(chords[8:12])
    mel_a2 = [[list(n) for n in bar_notes] for bar_notes in mel_a]
    last = mel_a2[-1]
    last[-1][0] = 7 if abs(last[-1][0] - 7) < abs(last[-1][0] - 14) else 14
    octave = -1 if lead_name == "horn" else 0
    for i, bar_notes in enumerate(mel_a + mel_b + mel_a2):
        t = (i + 4) * bar
        for deg, d in bar_notes:
            cm.add(buf, t, lead(rng, note(deg, octave), d, beat))
            t += d * beat

    mixed = cm.reverb(buf, seconds=3.0 if dark else 2.4, mix=0.32 if dark else 0.28)
    mixed /= np.max(np.abs(mixed)) / 0.8
    return mixed, {"mode": mode_name, "tempo": bpm, "root": root, "lead": lead_name}


def render(args):
    level, out_dir = args
    mixed, info = compose(level)
    pcm = (mixed * 32767).astype(np.int16)
    out = os.path.join(out_dir, "niveau_%02d.ogg" % (level + 1))
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
                        "-c:a", "libvorbis", "-q:a", "3", out], check=True)
    return "%s  %s, %d bpm, tonique %d, %s, %.0f s" % (
        out, info["mode"], info["tempo"], info["root"], info["lead"], len(mixed) / SR)


if __name__ == "__main__":
    out_dir = sys.argv[1]
    levels = [int(a) - 1 for a in sys.argv[2:]] or list(range(LEVELS))
    with Pool() as pool:
        for line in pool.imap(render, [(lv, out_dir) for lv in levels]):
            print(line)
