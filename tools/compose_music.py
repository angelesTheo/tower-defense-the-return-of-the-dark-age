"""Compose la musique d'ambiance du jeu (boucle médiévale originale).

Tout est synthétisé ici, sans échantillon externe : luth (Karplus-Strong),
flûte, nappe de cordes, bourdon et tambour sur cadre, puis réverbération.
La boucle fait 16 mesures et se raccorde sans coupure.

Usage : python3 tools/compose_music.py assets/audio/ambiance.ogg
(nécessite numpy et ffmpeg avec libvorbis)
"""
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
BPM = 78
BEAT = 60.0 / BPM
BAR = 4 * BEAT
BARS = 16
LENGTH = int(BARS * BAR * SR)
rng = np.random.default_rng(7)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


# Accords (notes MIDI de la triade, fondamentale en premier) : ré mineur médiéval.
CHORDS = {
    "Dm": [50, 53, 57], "C": [48, 52, 55], "Bb": [46, 50, 53], "A": [45, 49, 52],
    "F": [41, 45, 48], "Am": [45, 48, 52], "Gm": [43, 46, 50],
}
PROGRESSION = ["Dm", "C", "Bb", "A", "Dm", "C", "Bb", "A",
               "F", "C", "Dm", "Am", "Bb", "F", "Gm", "A"]

# Mélodie de flûte (note MIDI ou None pour un silence, durée en temps), à partir de la mesure 5.
MELODY = [
    [(69, 1.5), (67, 0.5), (65, 1), (64, 1)],
    [(64, 1), (65, 0.5), (67, 0.5), (64, 1), (60, 1)],
    [(62, 1.5), (64, 0.5), (65, 1), (62, 1)],
    [(64, 1), (61, 1), (64, 2)],
    [(69, 1), (72, 1), (69, 0.5), (67, 0.5), (65, 1)],
    [(67, 1.5), (64, 0.5), (60, 2)],
    [(65, 1), (69, 1), (74, 1.5), (72, 0.5)],
    [(72, 1), (69, 1), (64, 2)],
    [(74, 1.5), (72, 0.5), (70, 1), (69, 1)],
    [(69, 1), (67, 0.5), (65, 0.5), (69, 1), (72, 1)],
    [(70, 1), (69, 0.5), (67, 0.5), (65, 1), (67, 1)],
    [(69, 3), (None, 1)],
]


def add(buf, start, sig):
    i = int(start * SR)
    if i >= len(buf):
        return
    # Ce qui dépasse la fin repart au début : la boucle reste continue.
    end = i + len(sig)
    if end <= len(buf):
        buf[i:end] += sig
    else:
        cut = len(buf) - i
        buf[i:] += sig[:cut]
        add(buf, 0, sig[cut:])


def env(n, attack, release):
    e = np.ones(n)
    a = min(n, int(attack * SR))
    r = min(n - a, int(release * SR))
    if a:
        e[:a] = np.linspace(0, 1, a)
    if r:
        e[n - r:] *= np.linspace(1, 0, r)
    return e


def lute(midi, dur, vel=1.0):
    """Corde pincée (Karplus-Strong vectorisé par périodes)."""
    n = int((dur + 1.2) * SR)
    period = int(round(SR / hz(midi)))
    y = np.zeros(n + period + 1)
    y[:period] = rng.uniform(-1, 1, period)
    y[:period] -= y[:period].mean()
    decay = 0.996
    i = period
    while i < len(y):
        j = min(i + period, len(y))
        prev = y[i - period:j - period]
        prev2 = y[i - period - 1:j - period - 1] if i - period - 1 >= 0 else np.concatenate(([0.0], y[:j - period - 1]))
        y[i:j] = decay * 0.5 * (prev + prev2)
        i = j
    y = y[:n]
    # Légère brillance d'attaque, puis étouffement.
    y *= env(n, 0.002, 0.4)
    return y * 0.32 * vel


def flute(midi, dur):
    n = int((dur * BEAT + 0.25) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    phase = 2 * np.pi * f * np.cumsum(vib) / SR
    tone = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    breath = rng.normal(0, 1, n)
    breath = np.convolve(breath, np.ones(12) / 12, mode="same") * 0.05
    return (tone + breath) * env(n, 0.07, 0.25) * 0.11


def pad(notes, dur):
    n = int((dur + 1.5) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for m in notes:
        for detune in (-0.12, 0.12):
            f = hz(m + 12) * 2 ** (detune / 12)
            for h in range(1, 6):
                out += np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6.28)) / (h * h)
    out *= 1 + 0.15 * np.sin(2 * np.pi * 0.3 * t)
    return out * env(n, 1.2, 1.6) * 0.018


def drone(length):
    t = np.arange(length) / SR
    out = np.zeros(length)
    for m, amp in ((38, 1.0), (45, 0.6), (50, 0.25)):
        f = hz(m)
        for h in range(1, 7):
            out += amp * np.sin(2 * np.pi * f * h * t) / (h ** 1.6)
    # Respiration lente, périodique sur la boucle (4 cycles).
    out *= 0.75 + 0.25 * np.sin(2 * np.pi * 4 * t / (length / SR))
    return out * 0.05


def drum(strength, low=True):
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    f0 = 95 if low else 160
    body = np.sin(2 * np.pi * (f0 * t + 30 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * (9 if low else 18))
    skin = np.convolve(rng.normal(0, 1, n), np.ones(6) / 6, mode="same") * np.exp(-t * 45) * 0.25
    return (body + skin) * strength * 0.22


def reverb(sig, seconds=2.4, mix=0.28):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = rng.normal(0, 1, n) * np.exp(-t * 6.9 / seconds)
    ir = np.convolve(ir, np.ones(8) / 8, mode="same")  # tête plus douce
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(np.ceil(np.log2(len(sig) + n)))
    wet = np.fft.irfft(np.fft.rfft(sig, size) * np.fft.rfft(ir, size), size)
    # Queue de réverbération repliée au début : raccord parfait de la boucle.
    full = wet[:len(sig)].copy()
    tail = wet[len(sig):len(sig) + n]
    full[:len(tail)] += tail
    return sig * (1 - mix) + full * mix * 1.6


def main(out_path):
    buf = np.zeros(LENGTH)
    buf += drone(LENGTH)
    pattern = [0, 1, 2, 4, 3, 2, 1, 2]  # arpège en croches sur 2 octaves
    for bar, name in enumerate(PROGRESSION):
        start = bar * BAR
        tri = CHORDS[name]
        tones = [tri[0] - 12, tri[1] - 12 if tri[1] - 12 >= 38 else tri[1], tri[2], tri[0] + 12, tri[1] + 12]
        add(buf, start, pad([t for t in tri], BAR))
        for k, idx in enumerate(pattern):
            vel = 1.0 if k % 2 == 0 else 0.7
            add(buf, start + k * BEAT / 2 + rng.uniform(0, 0.012), lute(tones[idx] + 12, BEAT / 2, vel))
        soft = 0.55 if bar < 4 else 1.0
        add(buf, start, drum(soft))
        add(buf, start + 2 * BEAT, drum(soft * 0.6))
        add(buf, start + 3.5 * BEAT, drum(soft * 0.35, low=False))
        if bar % 4 == 3:
            add(buf, start + 3 * BEAT, drum(soft * 0.45, low=False))
    for i, bar_notes in enumerate(MELODY):
        t = (i + 4) * BAR
        for m, d in bar_notes:
            if m is not None:
                add(buf, t, flute(m, d))
            t += d * BEAT
    mixed = reverb(buf)
    mixed /= np.max(np.abs(mixed)) / 0.8
    pcm = (mixed * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
                        "-c:a", "libvorbis", "-q:a", "5", out_path], check=True)
        if len(sys.argv) > 2:
            subprocess.run(["cp", tmp.name, sys.argv[2]], check=True)
    print("ok", out_path, f"{LENGTH / SR:.1f} s")


if __name__ == "__main__":
    main(sys.argv[1])
