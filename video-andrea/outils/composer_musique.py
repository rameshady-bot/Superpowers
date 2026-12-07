#!/usr/bin/env python3
"""Compose une musique d'ambiance douce (synthèse maison, libre de droits).
Usage : python3 outils/composer_musique.py [durée_s]  -> musique.mp3"""
import sys, subprocess, numpy as np
from pathlib import Path

SR = 44100
DUREE = float(sys.argv[1]) if len(sys.argv) > 1 else 55.0
TEMPO = 72; TEMPS = 60 / TEMPO; MESURE = 4 * TEMPS
def hz(n): return 440.0 * 2 ** ((n - 69) / 12)

# Do majeur, Do - Sol/Si - Lam - Fa (progression apaisée)
ACCORDS = [[48, 55, 64, 67], [47, 55, 62, 67], [45, 52, 60, 64], [41, 53, 60, 65]]
N = int(SR * DUREE); sortie = np.zeros((N, 2))

def nappe(f, dur):
    t = np.arange(int(SR * dur)) / SR
    v = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t + 0.5) + 0.1 * np.sin(2 * np.pi * 3 * f * t)
    v *= 1 + 0.003 * np.sin(2 * np.pi * 5 * t)  # léger chorus
    env = np.minimum(1, t / 1.2) * np.minimum(1, (dur - t) / 1.2)
    return v * env

def note_piano(f, dur=2.5):
    t = np.arange(int(SR * dur)) / SR
    v = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (1.8 + k)) for k, a in [(1, 1), (2, .35), (3, .12), (4, .05)])
    return v * np.minimum(1, t / 0.008)

def poser(sig, debut, gain, pan=0.5):
    i = int(debut * SR); j = min(N, i + len(sig))
    if i >= N: return
    sortie[i:j, 0] += sig[: j - i] * gain * (1 - pan); sortie[i:j, 1] += sig[: j - i] * gain * pan

rng = np.random.default_rng(7); motif = [0, 2, 1, 3, 2, 1, 3, 2]
m = 0; t0 = 0.0
while t0 < DUREE:
    acc = ACCORDS[m % 4]
    for n in acc[1:]: poser(nappe(hz(n), MESURE + 1.2), t0, 0.06, 0.4 + 0.2 * rng.random())
    poser(nappe(hz(acc[0] - 12), MESURE + 1.2), t0, 0.10)
    if m >= 1:  # arpège après une mesure d'intro
        for k, idx in enumerate(motif):
            note = acc[idx] + 12 + (12 if idx == 0 else 0)
            poser(note_piano(hz(note)), t0 + k * TEMPS / 2, 0.11 if k % 2 == 0 else 0.08, 0.3 + 0.4 * rng.random())
    if m >= 4 and m % 2 == 0:  # petite mélodie aiguë, très discrète
        poser(note_piano(hz(acc[2] + 24), 3.5), t0, 0.06, 0.6)
        poser(note_piano(hz(acc[3] + 24), 3.5), t0 + 2 * TEMPS, 0.05, 0.4)
    m += 1; t0 += MESURE

# réverbération simple (retards en peigne)
rev = np.zeros_like(sortie)
for d, g in [(0.031, .35), (0.047, .3), (0.071, .25), (0.113, .2), (0.163, .15)]:
    k = int(d * SR); r = np.zeros_like(sortie)
    for rep in range(1, 8): 
        s = k * rep
        if s < N: r[s:] += sortie[:N - s] * g ** rep
    rev += r
mix = sortie + 0.6 * rev[:, ::-1]
mix *= np.minimum(1, np.arange(N) / SR / 2.0)[:, None]  # fondu d'entrée
mix /= np.abs(mix).max() / 0.6
wav = (mix * 32767).astype("<i2").tobytes()
cible = Path(__file__).resolve().parent.parent / "musique.mp3"
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                "-c:a", "libmp3lame", "-b:a", "192k", str(cible)], input=wav, check=True)
print(f"OK : {cible} ({DUREE:.0f} s)")
