"""Synthétise les bruitages des tours (aucun échantillon externe).

Sons produits dans assets/audio/sfx/ :
  arc.ogg        corde d'arc qui claque + sifflement de la flèche
  fleche.ogg     flèche qui se plante (petit choc sec)
  catapulte.ogg  bras de bois qui frappe la butée + grincement
  rocher.ogg     rocher qui s'écrase (grondement et éclats)
  piques.ogg     estoc des piquiers : froissement d'air + choc métallique
  fiole.ogg      lancer de la fiole (souffle + tintement de verre)
  poison.ogg     verre brisé + bouillonnement du poison

Usage : python3 tools/compose_sfx.py assets/audio/sfx
(nécessite numpy et ffmpeg avec libvorbis)
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(11)


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def env(dur, attack=0.002, decay=0.1):
    t = t_axis(dur)
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / decay)


def lowpass(x, cutoff):
    """Filtre passe-bas à un pôle (appliqué deux fois pour une pente plus douce)."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc
            y[i] = acc
        x = y
    return x


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def band(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR))


def pad(x, dur):
    n = int(dur * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def pluck(freq, dur, damp=0.996):
    """Corde pincée (Karplus-Strong)."""
    n = int(dur * SR)
    p = int(SR / freq)
    buf = rng.uniform(-1, 1, p)
    out = np.empty(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out


def partials(freqs, amps, decays, dur):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for f, a, d in zip(freqs, amps, decays):
        out += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return out


def sweep(f0, f1, dur, decay):
    t = t_axis(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay)


# ---------------------------------------------------------------- sons

def arc():
    d = 0.45
    twang = pluck(98, d, 0.993) * env(d, 0.001, 0.09)
    twang += 0.5 * pluck(196, d, 0.99) * env(d, 0.001, 0.05)
    whoosh = band(noise(d), 900, 4000) * env(d, 0.03, 0.08)
    snap = highpass(noise(d), 2500) * env(d, 0.0005, 0.006)
    return 0.9 * twang + 0.45 * whoosh + 0.5 * snap


def fleche():
    d = 0.18
    thud = lowpass(noise(d), 1200) * env(d, 0.0005, 0.02)
    knock = partials([380, 910], [0.6, 0.3], [0.025, 0.012], d)
    return thud * 1.4 + knock


def catapulte():
    d = 0.7
    boom = sweep(120, 45, d, 0.12)
    knock = lowpass(noise(d), 700) * env(d, 0.001, 0.05)
    wood = partials([210, 330, 515], [0.5, 0.35, 0.2], [0.06, 0.04, 0.03], d)
    t = t_axis(d)
    creak = band(noise(d) * (1 + np.sin(2 * np.pi * 38 * t)), 500, 1800) * env(d, 0.08, 0.15) * 0.35
    rope = band(noise(d), 600, 2500) * env(d, 0.05, 0.12) * 0.35
    return boom + 1.2 * knock + wood + creak + rope


def rocher():
    d = 0.9
    boom = sweep(80, 35, d, 0.22)
    crash = lowpass(noise(d), 1800) * env(d, 0.001, 0.12)
    debris = np.zeros(int(d * SR))
    for _ in range(9):
        at = rng.uniform(0.03, 0.35)
        bit = band(noise(0.05), 1500, 5000) * env(0.05, 0.0005, 0.01)
        i = int(at * SR)
        debris[i:i + len(bit)] += bit[:len(debris) - i] * rng.uniform(0.2, 0.5)
    return 1.1 * boom + 1.3 * crash + debris


def piques():
    d = 0.5
    swish = band(noise(d), 700, 3500) * env(d, 0.04, 0.05)
    clang = partials([620, 1490, 2380, 3390, 4730], [0.5, 0.35, 0.25, 0.15, 0.1],
                     [0.12, 0.08, 0.06, 0.04, 0.03], d)
    clang = np.roll(clang, int(0.05 * SR))
    clang[:int(0.05 * SR)] = 0
    hit = np.roll(lowpass(noise(d), 1500) * env(d, 0.0005, 0.02), int(0.05 * SR))
    stomp = np.roll(sweep(90, 50, d, 0.06), int(0.05 * SR)) * 0.6
    return 0.5 * swish + 0.7 * clang + 0.8 * hit + stomp


def fiole():
    d = 0.4
    whoosh = band(noise(d), 500, 2500) * env(d, 0.06, 0.07)
    clink = partials([2630, 3980, 5270], [0.3, 0.2, 0.12], [0.05, 0.035, 0.025], d)
    slosh = band(noise(d) * np.sin(2 * np.pi * 9 * t_axis(d)) ** 2, 300, 1200) * env(d, 0.02, 0.12)
    return 0.6 * whoosh + 0.5 * clink + 0.5 * slosh


def poison():
    d = 1.0
    shatter = highpass(noise(d), 3000) * env(d, 0.0005, 0.03)
    glass = partials([3120, 4410, 5830, 7270], [0.25, 0.2, 0.15, 0.1], [0.06, 0.05, 0.04, 0.03], d)
    splash = band(noise(d), 300, 1800) * env(d, 0.005, 0.1)
    bubbles = np.zeros(int(d * SR))
    for _ in range(14):
        at = rng.uniform(0.08, 0.75)
        f0 = rng.uniform(280, 650)
        blip = sweep(f0, f0 * 1.9, 0.06, 0.03)
        i = int(at * SR)
        bubbles[i:i + len(blip)] += blip[:len(bubbles) - i] * rng.uniform(0.15, 0.35)
    return 0.6 * shatter + 0.7 * glass + 0.8 * splash + bubbles


SOUNDS = {
    "arc": (arc, 0.75), "fleche": (fleche, 0.5), "catapulte": (catapulte, 0.85),
    "rocher": (rocher, 0.9), "piques": (piques, 0.8), "fiole": (fiole, 0.6),
    "poison": (poison, 0.75),
}


def write_ogg(sig, peak, path):
    sig = np.asarray(sig, dtype=float)
    n_fade = int(0.02 * SR)
    sig[-n_fade:] *= np.linspace(1, 0, n_fade)
    sig *= peak / max(1e-9, np.max(np.abs(sig)))
    pcm = (sig * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
                        "-c:a", "libvorbis", "-q:a", "5", path], check=True)


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for name, (fn, peak) in SOUNDS.items():
        path = os.path.join(out_dir, name + ".ogg")
        write_ogg(fn(), peak, path)
        print("ok", path)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/sfx")
