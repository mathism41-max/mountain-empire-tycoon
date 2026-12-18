#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
mix_ouverture_piano.py : ouverture de 31,25 s (Config/HandsOnOpening) avec le piano DEVANT et le souffle tres bas
derriere, un peu plus fort au clic de la cle (demande du createur, 2026-12-18). Rien n'est envoye sur Roblox.
Le souffle suit le jour et la nuit lus sur l'image (luminosite de chaque image).

Usage : py -3 tools/audio/mix_ouverture_piano.py <video.mp4> <piano sans .mp3> <sortie.mp4>
(la video commence au debut de la scene)
"""
import os
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
END = 31.25
TAIL = 2.5  # la derniere image reste, la musique s'eteint
KEY = 29.1
SRC = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"
FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
N = int((END + TAIL) * SR)
T = np.arange(N) / SR


def load(name):
    cmd = [FF, "-v", "error", "-i", str(SRC / f"{name}.mp3"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)


def band(x, low, high):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (low / f) ** 8) / np.sqrt(1 + (f / high) ** 8), len(x))


def rms(x, db):
    return x * 10 ** (db / 20) / np.sqrt((x**2).mean())


def peak(x, db):
    return x * 10 ** (db / 20) / np.abs(x).max()


def loop(x, fade=0.5):
    k = int(fade * SR)
    ramp = np.linspace(0, 1, k)
    body = x[:-k].copy()
    body[:k] = x[:k] * np.sqrt(ramp) + x[-k:] * np.sqrt(1 - ramp)
    return np.tile(body, N // len(body) + 2)[:N]


def curve(*points):
    xs, ys = zip(*points)
    return np.interp(T, xs, ys)


def level(x):
    return 20 * np.log10(np.sqrt((x**2).mean()) + 1e-9)


video, name, target = sys.argv[1], sys.argv[2], sys.argv[3]
raw = subprocess.run([FF, "-v", "error", "-i", video, "-vf", "fps=10,scale=16:9,format=gray", "-f", "rawvideo", "-"],
                     capture_output=True, check=True).stdout
light = np.frombuffer(raw, np.uint8).reshape(-1, 144).mean(axis=1)
day = np.clip((light - 60) / 50, 0, 1)
day = np.convolve(np.pad(day, 2, mode="edge"), np.ones(5) / 5, "valid")
day = np.interp(T, np.arange(len(day)) / 10, day)

# Arc voulu par le createur (18/12, 13 h 23) : un peu joyeux sur la station, plus calme sur Marcel et le temps qui
# passe, puis joyeux quand il donne la cle.
ARC = curve((0, 1), (5, 1), (7, 0.62), (19, 0.62), (24, 0.85), (27, 1.1), (END, 1.1), (END + TAIL, 0))
piano = load(name)
piano = np.pad(rms(piano, -20), (0, max(0, N - len(piano))))[:N] * ARC

air = load("wind_v1")
dark, bright = loop(rms(band(air, 110, 420), -40)), loop(rms(band(air, 420, 2200), -44))
breath = day * bright + (1 - day) * dark
breath *= curve((0, 0), (1, 0.6), (6.5, 0.7), (13.5, 1), (15.5, 0.8), (19, 0.6), (KEY - 1.2, 0.6), (KEY, 2.4), (KEY + 0.8, 1.4), (END, 0.5), (END + TAIL, 0))

fx = np.zeros(N)


def add(x, at):
    i = int(at * SR)
    m = min(len(x), N - i)
    fx[i : i + m] += x[:m]


steps = [band(load(f"softstep_v{v}"), 90, 900) for v in (1, 2)]
for index, at in enumerate((19.2, 19.65, 20.1, 20.55)):
    add(peak(steps[index % 2], -27), at)
add(peak(band(load("poof_v1"), 100, 2500), -24), 22.35)
add(peak(band(load("ironkey_v3"), 300, 5500), -15), KEY - 0.06)

out = piano + breath + fx
out *= 10 ** (-3 / 20) / np.abs(out).max()
print(name, "nuits vues :", [round(i / 10, 1) for i in range(1, len(light)) if (light[i] < 85) != (light[i - 1] < 85)])
for a, b in ((0, 5.5), (5.5, 15.5), (15.5, 19), (19, 28), (28, 31.25)):
    s = slice(int(a * SR), int(b * SR))
    print("  %5.1f-%5.1f s : piano %.0f dB, souffle %.0f dB" % (a, b, level(piano[s]), level(breath[s])))
subprocess.run(
    [FF, "-v", "error", "-y", "-i", video, "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
     "-vf", f"tpad=stop_mode=clone:stop_duration={TAIL + 1}", "-t", str(END + TAIL), "-map", "0:v", "-map", "1:a",
     "-c:v", "libx264", "-crf", "22", "-pix_fmt", "yuv420p", "-r", "30", "-c:a", "aac", "-b:a", "192k",
     "-movflags", "+faststart", target],
    input=out.astype(np.float32).tobytes(), check=True)
