#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
piano6_final.py : le piano 6 choisi par Mathis (2026-12-18) avec un VRAI creux quand Marcel est seul la nuit, la couche
de petits bruits tres basse dessous, et la version longue en boucle pour le debut du jeu. Rien n'est envoye sur Roblox.
- Debut (0-5,5 s) et retour (19 s -> fin) : le piano 6 exact. Creux : son propre theme, deux fois plus lent, adouci,
  lointain (aucun autre morceau). Variante A : il s'eteint et laisse 3 s de nuit ; variante B : berceuse jusqu'a l'aube.
- Boucle : R6_LONG coupe entre deux debuts identiques du theme, raccord cale sur une attaque de note.

Usage : py -3 tools/audio/piano6_final.py <dossier de sortie> [<video de la scene, qui commence a 0 s>]
Sorties : piano6_A.ogg, piano6_B.ogg, bruits.ogg, theme_boucle.ogg ; avec la video : OUVERTURE_6A.mp4 et 6B.mp4, ou la
boucle prend la suite et baisse quand le joueur reprend la main (memes valeurs que Config/HandsOnOpening.Theme).
"""
import os
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
END = 31.25  # fin de la scene
TOTAL = 34.25  # avec la resonance
KEY = 29.1  # la cle arrive dans la main
MUSIC, FROM, BACK, FADE_IN, SETTLE, FADE_OUT = 0.5, 0.4, 0.16, 2.0, 10.0, 2.5  # volumes du jeu
SRC = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"
FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
N = int(TOTAL * SR)
T = np.arange(N) / SR


def load(name, *filters):
    cmd = [FF, "-v", "error", "-i", str(SRC / f"{name}.mp3"), *filters, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)


def band(x, low, high):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (low / f) ** 8) / np.sqrt(1 + (f / high) ** 8), len(x))


def rms(x, db):
    return x * 10 ** (db / 20) / np.sqrt((x**2).mean())


def peak(x, db):
    return x * 10 ** (db / 20) / np.abs(x).max()


def level(x):
    return 20 * np.log10(np.sqrt((x**2).mean()) + 1e-9)


def curve(*points, t=T):
    xs, ys = zip(*points)
    return np.interp(t, xs, ys)


def fit(x, n=N):
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def looped(x, fade=0.5):
    k = int(fade * SR)
    ramp = np.linspace(0, 1, k)
    body = x[:-k].copy()
    body[:k] = x[:k] * np.sqrt(ramp) + x[-k:] * np.sqrt(1 - ramp)
    return np.tile(body, N // len(body) + 2)[:N]


def room(x, seconds, wet):
    """Grande piece douce : bruit qui decroit, aigus coupes."""
    n = int(seconds * SR)
    tail = np.random.default_rng(6).standard_normal(n) * np.exp(-6.9 * np.arange(n) / n)
    tail = band(tail, 150, 2200)
    size = len(x) + n
    back = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    return fit(x, size) + wet * back * np.sqrt((x**2).mean() / (back**2).mean())


def write(x, path):
    subprocess.run([FF, "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "6", str(path)], input=x.astype(np.float32).tobytes(), check=True)


# ----- Piano
theme = fit(load("Q3_piano_malice"))
theme = rms(theme, -20)
slow = load("Q3_piano_malice", "-af", "atrim=0:7,rubberband=tempo=0.5:transients=smooth")
slow = rms(room(band(slow, 90, 1500), 3.5, 0.55), -20)


def piano(kind):
    ends = {"A": ((5.4, 0), (6.6, 0.42), (10, 0.36), (14.5, 0.14), (16, 0.0), (TOTAL, 0)),
            "B": ((5.4, 0), (6.6, 0.42), (12, 0.36), (17.5, 0.3), (19.1, 0), (TOTAL, 0))}[kind]
    night = np.zeros(N)
    at = int(5.6 * SR)
    part = slow[: N - at]
    night[at : at + len(part)] = part
    # La derniere note claire du debut resonne dans le creux ; le theme revient doucement, puis grandit jusqu'a la cle.
    keep = curve((0, 1), (5.3, 1), (6.6, 0), (18.9, 0), (19.15, 0.45), (22.5, 0.75), (27, 1.12), (END, 1.12), (TOTAL, 0.7))
    echo = room(theme * curve((0, 0), (4.2, 0), (4.7, 1), (5.5, 1), (5.7, 0), (TOTAL, 0)), 3.5, 0.5)[:N] * 0.35
    return theme * keep + night * curve(*ends) + echo * curve((0, 0), (5.3, 0), (6, 1), (TOTAL, 1))


# ----- Petits bruits (liste plan par plan validee le 18/12), tres bas, nuits lues sur l'image
DAYS = [(0, 1), (7.4, 1), (7.8, 0), (9.3, 0), (9.7, 1), (10.6, 1), (11.0, 0), (11.2, 0), (11.4, 1), (11.6, 1), (11.9, 0),
        (12.0, 0), (12.2, 1), (13.5, 1), (13.9, 0), (18.9, 0), (21, 1), (TOTAL, 1)]


def noises():
    day = curve(*DAYS)
    air = load("wind_v1")
    dark, bright = looped(rms(band(air, 110, 420), -36)), looped(rms(band(air, 420, 2200), -40))
    hush = looped(rms(band(load("night_v2"), 80, 400), -40))
    life = fit(peak(band(load("resort_v1")[int(1.3 * SR):], 150, 5000), -24))
    out = life * curve((0, 0), (0.4, 1), (4.8, 1), (7, 0.4), (9, 0), (TOTAL, 0))
    breath = curve((0, 0), (5, 0.1), (7, 0.6), (13.5, 1), (15.5, 0.9), (18.6, 0.8), (19.6, 0.5), (END, 0.4), (TOTAL, 0))
    out += breath * (day * bright + (1 - day) * (dark + hush))

    def add(x, at):
        i = int(at * SR)
        m = min(len(x), N - i)
        out[i : i + m] += x[:m]

    steps = [band(load(f"softstep_v{v}"), 90, 900) for v in (1, 2)]
    for index, at in enumerate((19.2, 19.65, 20.1, 20.55)):
        add(peak(steps[index % 2], -25), at)
    add(peak(band(load("poof_v1"), 100, 2500), -22), 22.35)
    add(peak(band(load("ironkey_v3"), 300, 5500), -14), KEY - 0.06)
    return out


# ----- Boucle
def endless():
    x = load("R6_LONG")
    h = 220
    e = np.sqrt(np.add.reduceat(x[: len(x) // h * h] ** 2, np.arange(0, len(x) // h * h, h)) / h)
    d = np.maximum(np.diff(np.log(e + 1e-3), prepend=0), 0)
    # La fin du morceau s'eteint (3 s de blanc) : on prend la reprise du theme a 2 min 00, qui s'enchaine sans trou.
    k = int(5 * SR / h)
    a = d[20 : 20 + k]
    tries = range(int(119.9 * SR / h), int(120.5 * SR / h))
    score = [float((a * d[i + 20 : i + 20 + k]).sum()) / (np.linalg.norm(a) * np.linalg.norm(d[i + 20 : i + 20 + k])) for i in tries]
    shift = tries[int(np.argmax(score))] * h
    # Raccord juste avant une attaque franche, entre 1 et 3 s du theme.
    first = int(SR / h) + int(np.argmax(d[int(SR / h) : int(3 * SR / h)]))
    cut = first * h - int(0.03 * SR)
    f = int(0.025 * SR)
    ramp = np.linspace(0, 1, f)
    body = x[cut : cut + shift].copy()
    tail = x[cut + shift : cut + shift + f]
    body[:f] = body[:f] * np.sqrt(ramp) + tail * np.sqrt(1 - ramp)
    # La boucle commence au debut du theme, pas au milieu : on fait tourner le fichier.
    body = np.roll(body, cut)
    print("boucle : %.2f s, ressemblance des deux debuts %.2f, raccord a %.2f s" % (shift / SR, max(score), cut / SR))
    # Volume lisse (fenetre de 6 s) : jamais de bosse ni de trou en fond de jeu.
    w = int(6 * SR)
    power = np.concatenate([body[-w:], body, body[:w]]) ** 2
    c = np.concatenate([[0], np.cumsum(power)])
    local = np.sqrt((c[w:] - c[:-w]) / w)[w // 2 : w // 2 + len(body)]
    gain = np.clip((10 ** (-20 / 20) / local) ** 0.6, 0.6, 2.0)
    return rms(body * gain, -20)


out = Path(sys.argv[1])
bed, loop = noises(), endless()
bed *= min(1, 0.9 / np.abs(bed).max())
peaks = max(np.abs(loop).max(), 1)
write(loop / peaks, out / "theme_boucle.ogg")
write(bed, out / "bruits.ogg")
print("boucle par 10 s :", [round(level(loop[i : i + 10 * SR])) for i in range(0, len(loop) - 5 * SR, 10 * SR)], "crete", round(peaks, 2))
for kind in "AB":
    music = piano(kind)
    music *= min(1, 0.95 / np.abs(music).max())
    write(music, out / f"piano6_{kind}.ogg")
    print(kind, "piano / bruits (dB) :", [(f"{a}-{b}", round(level(music[int(a * SR) : int(b * SR)])), round(level(bed[int(a * SR) : int(b * SR)])))
          for a, b in ((0, 5.3), (5.5, 10), (10, 15), (15.5, 18.8), (19, 24), (24, 28), (28, 31))])
    if len(sys.argv) < 3:
        continue
    video = sys.argv[2]
    probe = subprocess.run([FF, "-i", video], capture_output=True, text=True).stderr.split("Duration: ")[1][:11]
    h, m, s = probe.split(":")
    n = int((int(h) * 3600 + int(m) * 60 + float(s)) * SR)
    t = np.arange(n) / SR
    mix = fit(music, n) * curve((0, 1), (END, 1), (END + FADE_OUT, 0), (1e6, 0), t=t) + fit(bed, n) * curve((0, 1), (END, 1), (END + 1, 0), (1e6, 0), t=t)
    i = int(END * SR)
    if n > i:
        after = np.tile(loop / peaks, 1 + (n - i) // len(loop))[: n - i]
        mix[i:] += after * curve((0, 0), (END, 0), (END + FADE_IN, FROM / MUSIC), (END + FADE_IN + SETTLE, BACK / MUSIC), (1e6, BACK / MUSIC), t=t)[i:]
    mix *= 0.9 / np.abs(mix).max()
    subprocess.run([FF, "-v", "error", "-y", "-i", video, "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map", "0:v", "-map", "1:a",
                    "-c:v", "libx264", "-crf", "22", "-pix_fmt", "yuv420p", "-r", "30", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
                    str(out / f"OUVERTURE_6{kind}.mp4")], input=mix.astype(np.float32).tobytes(), check=True)
