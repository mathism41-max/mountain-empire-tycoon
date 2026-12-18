#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
mix_ouverture.py : pose les sons ElevenLabs de l'ouverture « Marcel sur son banc » sur une video de la scene, pour que
Mathis juge avec l'image (liste plan par plan validee le 2026-12-18). Rien n'est envoye sur Roblox.
Les temps viennent de Config/HandsOnOpening ; jour et nuit sont ceux releves sur l'image (3,6 nuit, 5,35 jour, 6,55 nuit,
7,5 jour, 8,0 nuit, 12,0 present). Infrasons (< 70 Hz) retires : ils ne s'entendent pas et font saturer.

Usage : py -3 tools/audio/mix_ouverture.py <video.mp4> <debut de la scene dans la video, s> <sortie.mp4>
"""
import os
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
END = 21.04
SRC = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"
FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")


def load(name):
    cmd = [FF, "-v", "error", "-i", str(SRC / f"{name}.mp3"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)


def band(x, low, high):
    """Passe-bande doux (pentes d'ordre 4 environ), sans dephasage."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    gain = 1 / np.sqrt(1 + (low / f) ** 8) / np.sqrt(1 + (f / high) ** 8)
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))


def rms(x, db):
    return x * 10 ** (db / 20) / np.sqrt((x**2).mean())


def peak(x, db):
    return x * 10 ** (db / 20) / np.abs(x).max()


def loop(x, n, fade=0.5):
    """Boucle avec fondu enchaine."""
    k = int(fade * SR)
    ramp = np.linspace(0, 1, k)
    body = x[:-k].copy()
    body[:k] = x[:k] * np.sqrt(ramp) + x[-k:] * np.sqrt(1 - ramp)
    return np.tile(body, n // len(body) + 2)[:n]


n = int(END * SR)
t = np.arange(n) / SR


def curve(points):
    xs, ys = zip(*points)
    return np.interp(t, xs, ys)


out = np.zeros(n)


def add(x, at, gain=1.0):
    i = int(at * SR)
    m = min(len(x), n - i)
    out[i : i + m] += x[:m] * gain


# 1. La station vivante : elle s'eteint avec les skieurs (2 a 5,5 s).
life = peak(band(load("resort_v1")[int(1.3 * SR) :], 150, 5000), -15)
life = np.pad(life, (0, max(0, n - len(life))))[:n]
out += life * curve([(0, 0), (0.4, 1), (2.0, 1), (4.0, 0.4), (5.5, 0), (END, 0)])

# 2. Le souffle du temps : le meme air, grave la nuit, clair le jour ; il monte et s'accelere, puis s'arrete net.
air = load("wind_v1")
dark = loop(rms(band(air, 110, 420), -24), n)
bright = loop(rms(band(air, 420, 2200), -31), n)
drone = loop(rms(band(load("night_v2"), 80, 400), -30), n)
night = curve([(0, 0), (3.45, 0), (3.7, 1), (5.25, 1), (5.5, 0), (6.45, 0), (6.7, 1), (7.4, 1), (7.6, 0), (7.95, 0), (8.1, 1), (END, 1)])
swell = curve([(0, 0), (1.8, 0), (3.6, 0.45), (6.5, 0.75), (8.3, 1), (8.75, 0), (END, 0)])
out += swell * (night * (dark + drone) + (1 - night) * bright)

# 3. Nuit seule : un filet de vent. 4. Matin : l'air calme.
out += dark * curve([(0, 0), (8.5, 0), (9.2, 0.12), (11.7, 0.12), (12.0, 0), (END, 0)])
out += bright * curve([(0, 0), (11.95, 0), (12.3, 0.35), (19.5, 0.35), (END, 0)])

# 5. Pas feutres, neige des epaules, cle (aigus adoucis).
steps = [band(load(f"softstep_v{v}"), 90, 900) for v in (1, 2)]
for index, at in enumerate((12.2, 12.65, 13.1, 13.55)):
    add(peak(steps[index % 2], -26 - index % 2), at)
add(peak(band(load("poof_v1"), 100, 2500), -19), 14.1)
add(peak(band(load("ironkey_v3"), 300, 5500), -15), 19.1 - 0.06)

out *= 10 ** (5 / 20)  # niveau general
print("crete %.1f dBFS" % (20 * np.log10(np.abs(out).max())))
for a, b in ((0, 2), (2, 3.5), (3.7, 5.2), (5.5, 6.5), (6.7, 7.4), (8.05, 8.4), (9, 12), (12, 14), (14.1, 14.6), (15, 18), (19, 19.5)):
    s = out[int(a * SR) : int(b * SR)]
    f = np.fft.rfftfreq(len(s), 1 / SR)
    p = np.abs(np.fft.rfft(s)) ** 2
    print("%5.1f-%4.1f s : %.1f dB, centre %.0f Hz" % (a, b, 20 * np.log10(np.sqrt((s**2).mean()) + 1e-9), (f * p).sum() / p.sum()))
video, start, target = sys.argv[1], sys.argv[2], sys.argv[3]
subprocess.run(
    [FF, "-v", "error", "-y", "-ss", start, "-t", str(END), "-i", video, "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
     "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-crf", "21", "-pix_fmt", "yuv420p", "-r", "30", "-c:a", "aac",
     "-b:a", "192k", "-movflags", "+faststart", target],
    input=np.clip(out, -0.97, 0.97).astype(np.float32).tobytes(), check=True)
