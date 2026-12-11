#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
synth_sfx.py : generateur de sons ORIGINAUX de Mountain Empire Tycoon (chantier « sons », DEC-157).
Proprietaire : ui-ux (proposition : tools/audio/ et assets/audio/ a confier a ui-ux, a noter par le Studio Director).

Tout est synthetise ici, a partir de bruit et de sinus (numpy) : aucun echantillon, aucun son d'un autre jeu,
aucun service en ligne. Les fichiers sortent en .ogg mono 48 kHz (ffmpeg, libvorbis), debut sans silence,
crete d'echantillon a -3 dBFS, puis mesures (ffmpeg ebur128 : niveau integre et crete vraie).

Usage (depuis la racine du depot) :
    py -3 -I tools/audio/synth_sfx.py                # jeu par defaut (bache, chocard, 3 revelations)
    py -3 -I tools/audio/synth_sfx.py --all          # + les 4 autres raretes (Rare, Legendaire, Mythique, Limited)
    py -3 -I tools/audio/synth_sfx.py --only sfx_bache_pouf sfx_chocard_cri_1
    py -3 -I tools/audio/synth_sfx.py --list
    py -3 -I tools/audio/synth_sfx.py --out <dossier> --wav   # garde aussi un .wav a cote

Regles (docs/ui/SONS_BIBLE.md) : mono, <= 2,5 s, attaque au temps 0, crete <= -3 dBFS, graines fixes
(meme commande = meme fichier), un dossier de sortie par defaut : assets/audio/.
Dependances : Python 3.10+, numpy, ffmpeg dans le PATH (ou %LOCALAPPDATA%/Microsoft/WinGet/Links).
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import wave
from typing import Callable

import numpy as np

SR = 48000
TAU = 2.0 * np.pi
PEAK_DBFS = -3.0

# Gamme de reference des revelations : re majeur (pentatonique pour les cascades).
NOTE = {
    "D3": 146.83, "A3": 220.00, "D4": 293.66, "F#4": 369.99, "A4": 440.00, "B4": 493.88,
    "D5": 587.33, "E5": 659.26, "F#5": 739.99, "A5": 880.00, "B5": 987.77,
    "D6": 1174.66, "E6": 1318.51, "F#6": 1479.98, "A6": 1760.00, "B6": 1975.53, "D7": 2349.32,
    "Bb4": 466.16, "F5": 698.46, "Bb5": 932.33, "F6": 1396.91,
}
PENTA_HIGH = [NOTE[k] for k in ("D6", "E6", "F#6", "A6", "B6", "D7")]


# ============================== outils de base ==============================

def samples(seconds: float) -> int:
    return max(1, int(round(seconds * SR)))


def silence(seconds: float) -> np.ndarray:
    return np.zeros(samples(seconds))


def place(dst: np.ndarray, src: np.ndarray, at: float, gain: float = 1.0) -> np.ndarray:
    """Ajoute src dans dst a l'instant `at` (s) ; agrandit dst si besoin."""
    i = samples(at) if at > 0 else 0
    end = i + len(src)
    if end > len(dst):
        dst = np.concatenate([dst, np.zeros(end - len(dst))])
    dst[i:end] += src * gain
    return dst


def env_ad(n: int, attack: float, tau: float) -> np.ndarray:
    """Attaque lineaire puis decroissance exponentielle (constante de temps tau, en s)."""
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    d = np.exp(-np.maximum(t - attack, 0.0) / max(tau, 1e-4))
    return a * d


def env_points(n: int, points: list[tuple[float, float]]) -> np.ndarray:
    """Enveloppe par points (temps s, valeur), interpolation douce (cosinus)."""
    t = np.arange(n) / SR
    xs = np.array([p[0] for p in points])
    ys = np.array([p[1] for p in points])
    idx = np.clip(np.searchsorted(xs, t, side="right") - 1, 0, len(xs) - 2)
    x0, x1 = xs[idx], xs[idx + 1]
    y0, y1 = ys[idx], ys[idx + 1]
    u = np.clip((t - x0) / np.maximum(x1 - x0, 1e-9), 0.0, 1.0)
    u = 0.5 - 0.5 * np.cos(np.pi * u)
    return y0 + (y1 - y0) * u


def svf(x: np.ndarray, fc, q: float = 0.707, mode: str = "bp") -> np.ndarray:
    """Filtre a variables d'etat (TPT, Zavalishin). fc scalaire ou tableau (Hz). mode : lp, bp, hp."""
    n = len(x)
    fca = np.clip(np.broadcast_to(np.asarray(fc, dtype=np.float64), (n,)), 10.0, SR * 0.45)
    g = np.tan(np.pi * fca / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    xs = x.tolist()
    A1, A2, A3 = a1.tolist(), a2.tolist(), a3.tolist()
    out = [0.0] * n
    ic1 = ic2 = 0.0
    if mode == "lp":
        for i in range(n):
            v3 = xs[i] - ic2
            v1 = A1[i] * ic1 + A2[i] * v3
            v2 = ic2 + A2[i] * ic1 + A3[i] * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = v2
    elif mode == "bp":
        for i in range(n):
            v3 = xs[i] - ic2
            v1 = A1[i] * ic1 + A2[i] * v3
            v2 = ic2 + A2[i] * ic1 + A3[i] * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = k * v1  # gain unite au centre
    else:
        for i in range(n):
            v3 = xs[i] - ic2
            v1 = A1[i] * ic1 + A2[i] * v3
            v2 = ic2 + A2[i] * ic1 + A3[i] * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = xs[i] - k * v1 - v2
    return np.asarray(out)


def noise(seconds: float, rng: np.random.Generator) -> np.ndarray:
    return rng.standard_normal(samples(seconds))


def smooth_random(seconds: float, rate_hz: float, rng: np.random.Generator) -> np.ndarray:
    """Courbe aleatoire lisse (bruit basse frequence) entre -1 et 1."""
    n = samples(seconds)
    k = max(2, int(seconds * rate_hz) + 2)
    pts = rng.uniform(-1.0, 1.0, k)
    xs = np.linspace(0, n - 1, k)
    return np.interp(np.arange(n), xs, pts)


def fftconv(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    n = len(a) + len(b) - 1
    size = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(a, size) * np.fft.rfft(b, size), size)[:n]


def reverb(x: np.ndarray, rt60: float, mix: float, damp_hz: float = 6000.0, predelay: float = 0.012,
           seed: int = 7) -> np.ndarray:
    """Reverbe par convolution avec une reponse synthetique (bruit qui decroit) : espace de montagne, pas de salle."""
    rng = np.random.default_rng(seed)
    n = samples(rt60 * 1.1)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-6.9078 * t / rt60)
    ir = svf(ir, damp_hz, 0.707, "lp")
    ir[: samples(predelay)] = 0.0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-12
    wet = fftconv(x, ir)
    dry = np.concatenate([x, np.zeros(len(wet) - len(x))])
    return dry * (1.0 - mix) + wet * mix * 0.9


def master(x: np.ndarray, peak_db: float = PEAK_DBFS, max_seconds: float = 2.6, reduce_db: float = 0.0) -> np.ndarray:
    """Coupe les tres basses, limiteur doux, enleve la queue sous -50 dB, fondu de sortie, crete vraie."""
    x = limit(svf(x, 35.0, 0.707, "hp"), reduce_db)
    truncated = len(x) > samples(max_seconds)
    x = x[: samples(max_seconds)]
    peak = np.max(np.abs(x)) + 1e-12
    above = np.nonzero(np.abs(x) > peak * 10 ** (-50 / 20))[0]
    if len(above):
        x = x[: above[-1] + 1]
    fo = min(samples(0.35 if truncated else 0.04), len(x) // 3)
    if fo > 1:
        x[-fo:] *= np.linspace(1.0, 0.0, fo) ** 2
    fi = samples(0.001)
    x[:fi] *= np.linspace(0.0, 1.0, fi)
    # crete VRAIE estimee par surechantillonnage x4 (le codec ajoute encore un peu : marge de 0,3 dB)
    return x * (10 ** ((peak_db - 0.3) / 20) / true_peak(x))


def limit(x: np.ndarray, reduce_db: float, release: float = 0.06, look: float = 0.004) -> np.ndarray:
    """Limiteur doux avec anticipation : rabote les cretes de reduce_db pour densifier un son trop « pointu »
    (cuivres, timbales, impacts), sans toucher a l'attaque percue. 0 = rien."""
    if reduce_db <= 0:
        return x
    x = x / (np.max(np.abs(x)) + 1e-12)
    thr = 10 ** (-reduce_db / 20)
    w = max(1, samples(look))
    padded = np.concatenate([np.abs(x), np.zeros(w)])
    env = np.lib.stride_tricks.sliding_window_view(padded, w + 1).max(axis=1)[: len(x)]
    target = np.minimum(1.0, thr / np.maximum(env, 1e-9)).tolist()
    coef = float(np.exp(-1.0 / (release * SR)))
    g = 1.0
    gains = [0.0] * len(target)
    for i, tg in enumerate(target):
        g = tg if tg < g else tg + (g - tg) * coef
        gains[i] = g
    return x * np.asarray(gains)


def true_peak(x: np.ndarray) -> float:
    n = len(x)
    spec = np.fft.rfft(x)
    up = np.fft.irfft(spec, n * 4) * 4.0
    return float(max(np.max(np.abs(up)), np.max(np.abs(x)))) + 1e-12


# ============================== briques sonores ==============================

def modal(f: float, ratios, amps, decays, seconds: float, rng: np.random.Generator,
          attack: float = 0.002, detune: float = 0.0) -> np.ndarray:
    """Somme de sinus amortis (cloche, bois, verre). decays = constantes de temps (s)."""
    n = samples(seconds)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for r, a, d in zip(ratios, amps, decays):
        ph = rng.uniform(0, TAU)
        fr = f * r * (1.0 + detune * rng.uniform(-1, 1))
        if fr >= SR * 0.45:
            continue
        y += a * np.exp(-t / d) * np.sin(TAU * fr * t + ph)
    y *= np.clip(t / attack, 0.0, 1.0)
    return y * tail_fade(n)


def tail_fade(n: int, part: float = 0.3) -> np.ndarray:
    """Fondu de fin (cosinus) sur le dernier `part` d'un son coupe : jamais de clic quand une resonance s'arrete."""
    f = np.ones(n)
    m = max(2, int(n * part))
    f[-m:] = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, m))
    return f


def glock(f: float, seconds: float, rng, length: float = 1.0) -> np.ndarray:
    return modal(f, [1.0, 2.76, 5.40], [1.0, 0.28, 0.10], [0.45 * length, 0.11 * length, 0.04 * length],
                 seconds, rng)


def handbell(f: float, seconds: float, rng, length: float = 1.0) -> np.ndarray:
    return modal(f, [1.0, 2.0, 3.01, 4.18, 5.43], [1.0, 0.45, 0.25, 0.14, 0.07],
                 [0.9 * length, 0.5 * length, 0.28 * length, 0.16 * length, 0.09 * length], seconds, rng)


def low_bell(f: float, seconds: float, rng, length: float = 1.0) -> np.ndarray:
    """Cloche grave (hum, prime, tierce, quinte, nominal) : poids, solennite."""
    return modal(f, [0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.0], [0.35, 1.0, 0.45, 0.3, 0.5, 0.18, 0.12],
                 [2.2 * length, 1.4 * length, 0.9 * length, 0.8 * length, 0.6 * length, 0.3 * length,
                  0.2 * length], seconds, rng, attack=0.003, detune=0.0015)


def glass(f: float, seconds: float, rng, length: float = 1.0) -> np.ndarray:
    """Verre frappe doucement : peu de partiels, battement lent (deux sinus tres proches)."""
    a = modal(f, [1.0, 2.32, 4.25], [1.0, 0.22, 0.07], [1.1 * length, 0.35 * length, 0.12 * length],
              seconds, rng, attack=0.004)
    b = modal(f * 1.0025, [1.0], [0.55], [1.0 * length], seconds, rng, attack=0.004)
    return a + b


def wood_knock(f: float, rng, level: float = 1.0) -> np.ndarray:
    """Petit « tchac » de bois : modes courts + clic de bruit."""
    body = modal(f, [1.0, 2.31, 4.1], [1.0, 0.55, 0.25], [0.045, 0.025, 0.012], 0.12, rng, attack=0.0008)
    click = svf(noise(0.012, rng), 3500, 0.9, "bp") * env_ad(samples(0.012), 0.0005, 0.003)
    return place(body, click, 0.0, 0.5) * level


def sleigh_bell(rng, level: float = 1.0) -> np.ndarray:
    """Un grelot : partiels inharmoniques aigus, tres courts, + clic de bille."""
    y = np.zeros(samples(0.18))
    t = np.arange(len(y)) / SR
    for _ in range(5):
        fr = rng.uniform(2600, 7200)
        y += rng.uniform(0.3, 1.0) * np.exp(-t / rng.uniform(0.025, 0.07)) * np.sin(TAU * fr * t + rng.uniform(0, TAU))
    click = svf(rng.standard_normal(len(y)), 6000, 1.2, "bp") * env_ad(len(y), 0.0004, 0.004)
    return (y * np.clip(t / 0.0015, 0, 1) + 0.6 * click) * tail_fade(len(y)) * level


def jingle(rng, count: int = 4, spread: float = 0.05, level: float = 1.0) -> np.ndarray:
    y = silence(spread + 0.2)
    for _ in range(count):
        y = place(y, sleigh_bell(rng, rng.uniform(0.5, 1.0)), rng.uniform(0, spread))
    return y * level


def whoosh(seconds: float, f0: float, f1: float, rng, q: float = 1.1, shape=None) -> np.ndarray:
    n = samples(seconds)
    t = np.arange(n) / SR
    fc = f0 * (f1 / f0) ** (t / seconds)
    y = svf(rng.standard_normal(n), fc, q, "bp")
    if shape is None:
        shape = env_points(n, [(0, 0), (seconds * 0.8, 1.0), (seconds, 0.0)])
    return y * shape


def shimmer(seconds: float, rng, density: float = 18.0, freqs=None, level: float = 1.0) -> np.ndarray:
    """Pluie de petites etincelles sonores (sinus tres courts sur la pentatonique aigue)."""
    freqs = freqs or PENTA_HIGH
    y = silence(seconds + 0.3)
    count = int(seconds * density)
    for _ in range(count):
        f = rng.choice(freqs) * (2.0 if rng.random() < 0.35 else 1.0)
        dur = rng.uniform(0.08, 0.22)
        n = samples(dur)
        t = np.arange(n) / SR
        g = np.sin(TAU * f * t) * env_ad(n, 0.004, dur / 3.5) * rng.uniform(0.25, 0.7)
        y = place(y, g, rng.uniform(0, seconds))
    return y * level


def crackle(seconds: float, rng, rate: float = 28.0, level: float = 1.0) -> np.ndarray:
    """Braises : petits crepitements (impulsions de bruit aigu)."""
    y = silence(seconds)
    for _ in range(int(seconds * rate)):
        n = samples(rng.uniform(0.001, 0.004))
        pop = svf(rng.standard_normal(n + 64), rng.uniform(2500, 6000), 1.0, "bp")[:n] * np.hanning(n)
        y = place(y, pop * rng.uniform(0.2, 1.0) ** 2, rng.uniform(0, seconds))
    return y * level


def saw(freq: np.ndarray, max_harm: int = 30) -> np.ndarray:
    """Dent de scie a bande limitee (additive) sur une frequence qui peut varier."""
    phase = TAU * np.cumsum(freq) / SR
    top = float(np.max(freq))
    y = np.zeros(len(freq))
    for h in range(1, max_harm + 1):
        if h * top >= SR * 0.45:
            break
        y += np.sin(h * phase) / h
    return y


def brass(f: float, seconds: float, rng, attack: float = 0.04, release: float = 0.12) -> np.ndarray:
    """Cuivre doux : dent de scie dont le filtre s'ouvre a l'attaque, petit vibrato tardif."""
    n = samples(seconds)
    t = np.arange(n) / SR
    vib = 1.0 + 0.004 * np.sin(TAU * 5.2 * t) * np.clip((t - 0.15) / 0.2, 0, 1)
    raw = saw(f * vib * (1.0 + 0.003 * rng.uniform(-1, 1)))
    env = env_points(n, [(0, 0), (attack, 1.0), (attack + 0.06, 0.82), (max(seconds - release, attack + 0.07), 0.75),
                         (seconds, 0.0)])
    y = svf(raw, 350.0 + 2600.0 * env, 0.8, "lp")
    return y * env


def choir(freqs: list[float], seconds: float, rng, attack: float = 0.35) -> np.ndarray:
    """Chœur « ah » synthetique : voix desaccordees, vibrato lent, filtres de formants (700, 1220, 2600 Hz)."""
    n = samples(seconds)
    t = np.arange(n) / SR
    src = np.zeros(n)
    for f in freqs:
        for cents in (-7.0, 0.0, 6.0):
            rate = rng.uniform(4.6, 5.6)
            vib = 1.0 + 0.0045 * np.sin(TAU * rate * t + rng.uniform(0, TAU))
            src += saw(f * 2 ** (cents / 1200) * vib, 24)
    y = svf(src, 700, 5.0, "bp") + 0.55 * svf(src, 1220, 7.0, "bp") + 0.22 * svf(src, 2600, 9.0, "bp")
    env = env_points(n, [(0, 0), (attack, 1.0), (seconds * 0.7, 0.85), (seconds, 0.0)])
    return y * env


def thump(f0: float, f1: float, seconds: float, tau: float) -> np.ndarray:
    """Coup sourd : sinus dont la hauteur tombe (corps d'un impact)."""
    n = samples(seconds)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.03)
    return np.sin(TAU * np.cumsum(f) / SR) * env_ad(n, 0.003, tau)


def timpani(f: float, rng) -> np.ndarray:
    body = modal(f, [1.0, 1.504, 1.742, 2.0, 2.245], [1.0, 0.55, 0.35, 0.3, 0.18], [0.9, 0.55, 0.45, 0.35, 0.25],
                 1.6, rng, attack=0.004)
    mallet = svf(noise(0.03, rng), 900, 0.7, "lp") * env_ad(samples(0.03), 0.001, 0.008)
    return place(body, mallet, 0.0, 0.6)


# ============================== recettes ==============================

def r_bache_glisse(rng) -> np.ndarray:
    """Toile epaisse qui glisse du poteau : frottement qui accelere, fibres qui crissent, petit battement d'air."""
    dur = 0.62
    n = samples(dur)
    t = np.arange(n) / SR
    # frottement : bruit filtre, la bande monte un peu quand la toile prend de la vitesse
    fc = 950.0 + 800.0 * (t / dur) ** 1.5
    rub = svf(rng.standard_normal(n), fc, 0.75, "bp")
    flutter = 1.0 + 0.22 * smooth_random(dur, 22.0, rng)
    env = env_points(n, [(0, 0), (0.07, 0.45), (0.38, 0.85), (0.5, 1.0), (dur, 0.0)])
    rub *= env * flutter
    # fibres : micro-craquements aigus clairsemes
    fibres = silence(dur)
    for _ in range(46):
        m = samples(rng.uniform(0.002, 0.007))
        g = svf(rng.standard_normal(m + 32), rng.uniform(3200, 6500), 1.4, "bp")[:m] * np.hanning(m)
        at = rng.uniform(0.02, dur - 0.03)
        fibres = place(fibres, g * rng.uniform(0.2, 0.8), at)
    fibres = fibres[:n] * env
    # masse de la toile : souffle grave
    body = svf(rng.standard_normal(n), 260.0, 0.7, "lp") * env * 0.9
    # la toile quitte le poteau et prend l'air
    flap = whoosh(0.16, 900, 350, rng, 0.9, None) * 0.7
    y = 0.7 * rub + 0.25 * fibres + body
    y = place(y, flap, dur - 0.14)
    return reverb(svf(y, 5200, 0.707, "lp"), 0.35, 0.1, 5000, seed=11)


def r_bache_pouf(rng) -> np.ndarray:
    """La bache tombe dans la neige : « pouf » sourd et moelleux, poudre qui retombe, quelques cristaux."""
    y = thump(190.0, 80.0, 0.3, 0.06) * 0.75
    puff = svf(rng.standard_normal(samples(0.12)), 520.0, 0.9, "bp") * env_ad(samples(0.12), 0.004, 0.03)
    y = place(y, puff, 0.0, 0.9)
    n = samples(0.5)
    t = np.arange(n) / SR
    powder = svf(rng.standard_normal(n), 600.0 + 2000.0 * np.exp(-t / 0.06), 0.8, "lp")
    powder *= 0.8 * env_ad(n, 0.006, 0.11) + 0.18 * env_ad(n, 0.02, 0.28)
    y = place(y, powder, 0.0)
    for _ in range(7):  # cristaux qui retombent : grains doux de 15 a 40 ms (pas des clics)
        m = samples(rng.uniform(0.015, 0.04))
        crumb = svf(rng.standard_normal(m + 64), rng.uniform(1200, 3000), 1.5, "bp")[:m] * np.hanning(m)
        y = place(y, crumb * rng.uniform(0.03, 0.1), rng.uniform(0.06, 0.34))
    return reverb(y, 0.4, 0.12, 4000, seed=12)


def r_bache_complet(rng) -> np.ndarray:
    """Apercu a ecouter : glissade (0,62 s, comme TarpSlideSeconds = 0,6) puis pouf."""
    a = master(r_bache_glisse(np.random.default_rng(1)), 0.0, 1.0)
    b = master(r_bache_pouf(np.random.default_rng(2)), 0.0, 0.8, 8.0)
    return place(a * 0.5, b, 0.6, 1.0)


def wing_flap(rng, level: float, distance: float) -> np.ndarray:
    """Un battement d'aile : « whup » d'air + plumes ; distance 0..1 assombrit et allonge."""
    n = samples(0.12)
    whup = svf(rng.standard_normal(n), rng.uniform(800, 1050) * (1 - 0.35 * distance), 0.7, "bp")
    whup *= env_ad(n, 0.009, 0.045)
    feathers = svf(rng.standard_normal(n), 3600, 0.9, "hp") * env_ad(n, 0.004, 0.022) * (0.35 - 0.2 * distance)
    air = svf(rng.standard_normal(n), 240, 0.7, "lp") * env_ad(n, 0.01, 0.05) * 1.2
    return (whup + feathers + air) * level


def r_chocard_envol(rng) -> np.ndarray:
    """Le chocard s'envole : 5 battements qui ralentissent et s'eloignent."""
    times = [0.0, 0.095, 0.2, 0.32, 0.46]
    y = silence(0.7)
    for i, at in enumerate(times):
        d = i / (len(times) - 1)
        y = place(y, wing_flap(rng, (1.0 - 0.55 * d) * rng.uniform(0.85, 1.1), d), at + rng.uniform(-0.008, 0.008))
    return reverb(svf(y, 6000, 0.707, "lp"), 0.45, 0.14, 5000, seed=21)


def r_chocard_pose(rng) -> np.ndarray:
    """Le chocard se pose : 2 battements de freinage, petit toc de pattes, poudre."""
    y = silence(0.35)
    y = place(y, wing_flap(rng, 0.8, 0.0), 0.0)
    y = place(y, wing_flap(rng, 0.55, 0.1), 0.07)
    y = place(y, wood_knock(2400, rng, 0.12), 0.17)
    y = place(y, svf(noise(0.15, rng), 1800, 0.7, "lp") * env_ad(samples(0.15), 0.005, 0.04) * 0.15, 0.17)
    return reverb(y, 0.35, 0.1, 5000, seed=22)


def chirp(rng, f_start: float, f_peak: float, f_end: float, seconds: float, trill_hz: float,
          trill_depth: float) -> np.ndarray:
    n = samples(seconds)
    t = np.arange(n) / SR
    contour = env_points(n, [(0, f_start), (seconds * 0.4, f_peak), (seconds, f_end)])
    f = contour + trill_depth * np.sin(TAU * trill_hz * t)
    ph = TAU * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph + 0.4) + 0.06 * np.sin(3 * ph + 1.1)
    am = 1.0 - 0.3 * (0.5 + 0.5 * np.sin(TAU * trill_hz * t))
    env = env_points(n, [(0, 0), (0.015, 1.0), (seconds * 0.6, 0.85), (seconds, 0.0)])
    breath = svf(rng.standard_normal(n), contour, 4.0, "bp") * 0.08
    return svf((tone * am + breath) * env, 5200, 0.707, "lp")


def r_chocard_cri_1(rng) -> np.ndarray:
    """Petit cri roule « tchiirr » : sifflet qui monte puis retombe, roulement rapide (pas strident)."""
    y = chirp(rng, 2050, 2650, 1900, 0.3, 36.0, 110.0)
    return reverb(y, 0.6, 0.12, 5500, seed=31)


def r_chocard_cri_2(rng) -> np.ndarray:
    """Variante : deux syllabes courtes « tchip-tchiip », la 2e plus haute."""
    y = silence(0.32)
    y = place(y, chirp(rng, 1950, 2350, 2150, 0.11, 30.0, 60.0), 0.0)
    y = place(y, chirp(rng, 2200, 2750, 2400, 0.14, 34.0, 80.0), 0.15)
    return reverb(y, 0.6, 0.12, 5500, seed=32)


# --- revelations par rarete (famille « carnet » : bois, grelots, cloches, verre, cuivres, chœur) ---

def r_reveal_common(rng) -> np.ndarray:
    """Commun, 0,7 s : « tchac » de bois + grelots + une note de glockenspiel (la5)."""
    y = wood_knock(520, rng, 0.9)
    y = place(y, jingle(rng, 3, 0.06, 0.55), 0.02)
    y = place(y, glock(NOTE["A5"], 0.6, rng, 0.8), 0.05, 0.5)
    return reverb(y, 0.45, 0.1, 6000, seed=41)


def r_reveal_rare(rng) -> np.ndarray:
    """Rare, 1,1 s avec la queue : petit bois + 3 cloches a main qui montent (re6, fa#6, la6) + grelots sur la derniere."""
    y = wood_knock(560, rng, 0.6)
    for i, k in enumerate(("D6", "F#6", "A6")):
        y = place(y, handbell(NOTE[k], 0.8, rng, 0.6), 0.04 + 0.09 * i, 0.45 + 0.08 * i)
    y = place(y, jingle(rng, 4, 0.06, 0.4), 0.22)
    return reverb(y, 0.7, 0.14, 6500, seed=42)


def r_reveal_epic(rng) -> np.ndarray:
    """Epique, 1,8 s avec la queue : souffle qui monte (anticipation 0,35 s) puis accord de verre (re majeur) + quelques etincelles."""
    rise = whoosh(0.38, 350, 3200, rng, 1.2, env_points(samples(0.38), [(0, 0), (0.3, 1.0), (0.38, 0.2)]))
    y = rise * 0.45
    for i, k in enumerate(("D5", "F#5", "A5", "D6")):
        y = place(y, glass(NOTE[k], 1.1, rng, 0.9), 0.35 + 0.012 * i, 0.32)
    y = place(y, wood_knock(480, rng, 0.35), 0.35)
    y = place(y, shimmer(0.5, rng, 14, level=0.18), 0.4)
    return reverb(y, 1.0, 0.2, 7000, seed=43)


def r_reveal_legendary(rng) -> np.ndarray:
    """Legendaire, 2 s avec la queue : petite fanfare de cuivres (re-la-re) + cloches + etincelles dorees."""
    y = silence(1.5)
    y = place(y, brass(NOTE["D5"], 0.13, rng, 0.02, 0.04), 0.0, 0.35)
    y = place(y, brass(NOTE["A5"], 0.13, rng, 0.02, 0.04), 0.13, 0.35)
    for k in ("D5", "A5", "D6"):
        y = place(y, brass(NOTE[k], 0.85, rng, 0.03, 0.35), 0.26, 0.3)
    y = place(y, handbell(NOTE["D6"], 1.2, rng, 1.0), 0.26, 0.4)
    y = place(y, handbell(NOTE["A6"], 1.2, rng, 0.9), 0.27, 0.25)
    y = place(y, shimmer(0.8, rng, 20, level=0.2), 0.3)
    return reverb(y, 1.3, 0.22, 7000, seed=44)


def r_reveal_mythic(rng) -> np.ndarray:
    """Mythique, 2,5 s avec la queue : deux coups de timbale (re3), cuivres graves, cloche grave, braises qui crepitent."""
    y = timpani(NOTE["D3"], rng) * 0.6
    y = place(y, timpani(NOTE["D3"], rng), 0.12, 0.8)
    for k in ("D4", "A4", "D5"):
        y = place(y, brass(NOTE[k], 1.3, rng, 0.05, 0.5), 0.22, 0.3)
    y = place(y, low_bell(NOTE["D4"], 1.8, rng, 0.8), 0.22, 0.5)
    y = place(y, svf(crackle(1.4, rng, 22, 0.14), 4500, 0.707, "lp"), 0.3)
    return reverb(y, 1.6, 0.24, 5500, seed=45)


def r_reveal_divine(rng) -> np.ndarray:
    """Divin, 3 s avec la queue : chœur doux qui s'ouvre, carillon qui monte (pentatonique), cloche de verre, pluie d'etincelles."""
    y = choir([NOTE["D4"], NOTE["F#4"], NOTE["A4"], NOTE["D5"]], 2.4, rng, 0.45) * 0.3
    for i, f in enumerate(PENTA_HIGH):
        y = place(y, glock(f, 0.9, rng, 1.2), 0.22 + 0.075 * i, 0.22 + 0.02 * i)
    y = place(y, glass(NOTE["D6"], 1.6, rng, 1.3), 0.7, 0.35)
    y = place(y, glass(NOTE["A6"], 1.6, rng, 1.3), 0.71, 0.2)
    y = place(y, low_bell(NOTE["D4"], 1.8, rng, 0.9), 0.7, 0.2)
    y = place(y, shimmer(1.6, rng, 24, level=0.16), 0.3)
    y = place(y, whoosh(0.5, 500, 2600, rng, 1.0) * 0.12, 0.2)
    return reverb(y, 2.0, 0.28, 7500, seed=46)


def r_reveal_limited(rng) -> np.ndarray:
    """Limited, 2,6 s avec la queue : cloche de cristal a l'envers (elle gonfle), puis frappe ; l'accord change de couleur (re -> si b -> re)."""
    bell = handbell(NOTE["D6"], 0.7, rng, 1.0) + 0.6 * handbell(NOTE["A6"], 0.7, rng, 1.0)
    rev = bell[::-1] * np.linspace(0.2, 1.0, len(bell)) * 0.6
    y = rev
    hit = 0.7
    y = place(y, glass(NOTE["D6"], 1.1, rng, 1.0), hit, 0.4)
    y = place(y, glass(NOTE["Bb5"], 1.1, rng, 1.0), hit + 0.28, 0.32)
    y = place(y, glass(NOTE["F5"], 1.0, rng, 1.0), hit + 0.29, 0.22)
    y = place(y, glass(NOTE["A5"], 1.0, rng, 1.0), hit + 0.56, 0.32)
    y = place(y, glass(NOTE["F#5"], 1.0, rng, 1.0), hit + 0.57, 0.22)
    y = place(y, low_bell(NOTE["D4"], 1.0, rng, 0.7), hit, 0.25)
    y = place(y, shimmer(0.9, rng, 22, freqs=[NOTE["D6"], NOTE["F6"], NOTE["A6"], NOTE["Bb5"] * 2], level=0.16), hit)
    return reverb(y, 1.5, 0.25, 6500, seed=47)


Recipe = Callable[[np.random.Generator], np.ndarray]

# nom : (recette, graine, dans le jeu par defaut, duree max en s, niveau vise en LUFS pour le Volume conseille)
# Niveaux vises (docs/ui/SONS_BIBLE.md §5) : les revelations montent d'un cran par rarete ; le monde reste sous l'action.
RECIPES: dict[str, tuple[Recipe, int, bool, float, float, float]] = {
    # nom : (recette, graine, defaut, duree max s, niveau vise LUFS, limiteur dB)
    "sfx_bache_glisse": (r_bache_glisse, 1, True, 1.0, -21.0, 0.0),
    "sfx_bache_pouf": (r_bache_pouf, 2, True, 0.8, -21.0, 8.0),
    "sfx_bache_complet": (r_bache_complet, 3, True, 1.4, -21.0, 0.0),
    "sfx_chocard_envol": (r_chocard_envol, 4, True, 1.0, -23.0, 3.0),
    "sfx_chocard_pose": (r_chocard_pose, 5, True, 0.6, -24.0, 3.0),
    "sfx_chocard_cri_1": (r_chocard_cri_1, 6, True, 0.8, -23.0, 0.0),
    "sfx_chocard_cri_2": (r_chocard_cri_2, 7, True, 0.8, -23.0, 0.0),
    "sfx_revelation_commun": (r_reveal_common, 8, True, 1.0, -19.0, 3.0),
    "sfx_revelation_epique": (r_reveal_epic, 9, True, 1.8, -17.0, 2.0),
    "sfx_revelation_divin": (r_reveal_divine, 10, True, 3.0, -15.0, 4.0),
    "sfx_revelation_rare": (r_reveal_rare, 11, False, 1.3, -18.0, 2.0),
    "sfx_revelation_legendaire": (r_reveal_legendary, 12, False, 2.2, -16.0, 4.0),
    "sfx_revelation_mythique": (r_reveal_mythic, 13, False, 2.6, -15.5, 6.0),
    "sfx_revelation_limited": (r_reveal_limited, 14, False, 2.6, -15.0, 3.0),
}


# ============================== sortie et mesure ==============================

def find_ffmpeg() -> str | None:
    found = shutil.which("ffmpeg")
    if found:
        return found
    local = os.environ.get("LOCALAPPDATA")
    if local:
        cand = os.path.join(local, "Microsoft", "WinGet", "Links", "ffmpeg.exe")
        if os.path.isfile(cand):
            return cand
    return None


def write_wav(path: str, x: np.ndarray) -> None:
    pcm = np.clip(np.round(x * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def write_ogg(ffmpeg: str, path: str, x: np.ndarray) -> None:
    pcm = np.clip(np.round(x * 32767.0), -32768, 32767).astype("<i2").tobytes()
    cmd = [ffmpeg, "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0",
           "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", "-fflags", "+bitexact",
           "-flags:a", "+bitexact", "-serial_offset", "1", path]
    subprocess.run(cmd, input=pcm, check=True)


def measure(ffmpeg: str, path: str) -> tuple[str, str]:
    cmd = [ffmpeg, "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"]
    res = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    text = res.stderr
    i = re.findall(r"I:\s+(-?[\d.]+|-inf) LUFS", text)
    p = re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", text)
    return (i[-1] if i else "?"), (p[-1] if p else "?")


def main() -> int:
    ap = argparse.ArgumentParser(description="Sons originaux synthetises (Mountain Empire Tycoon).")
    ap.add_argument("--out", default=os.path.join("assets", "audio"))
    ap.add_argument("--only", nargs="*", default=None)
    ap.add_argument("--all", action="store_true", help="inclut les revelations Rare, Legendaire, Mythique, Limited")
    ap.add_argument("--wav", action="store_true", help="ecrit aussi un .wav")
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    if args.list:
        for name, (fn, _, default, *_rest) in RECIPES.items():
            doc = (fn.__doc__ or "").strip().splitlines()[0]
            print(f"{name:28s} {'defaut' if default else '--all ':7s} {doc}")
        return 0

    names = args.only if args.only else [k for k, v in RECIPES.items() if v[2] or args.all]
    unknown = [n for n in names if n not in RECIPES]
    if unknown:
        print("inconnu :", ", ".join(unknown), file=sys.stderr)
        return 2

    ffmpeg = find_ffmpeg()
    os.makedirs(args.out, exist_ok=True)
    if ffmpeg is None:
        print("ffmpeg introuvable : seuls des .wav sont ecrits.", file=sys.stderr)

    print(f"{'fichier':34s} {'duree':>6s} {'LUFS':>7s} {'crete vraie':>12s} {'Volume conseille':>17s}")
    for name in names:
        fn, seed, _, max_s, target, reduce_db = RECIPES[name]
        x = master(fn(np.random.default_rng(seed)), max_seconds=max_s, reduce_db=reduce_db)
        seconds = len(x) / SR
        if args.wav or ffmpeg is None:
            write_wav(os.path.join(args.out, name + ".wav"), x)
        if ffmpeg is not None:
            path = os.path.join(args.out, name + ".ogg")
            write_ogg(ffmpeg, path, x)
            lufs, tp = measure(ffmpeg, path)
            vol = "crete" if lufs in ("?", "-inf") or float(lufs) <= -60 else f"{min(1.0, 10 ** ((target - float(lufs)) / 20)):.2f}"
            print(f"{name + '.ogg':34s} {seconds:5.2f}s {lufs:>7s} {tp:>9s} dBTP {vol:>12s}")
        else:
            print(f"{name + '.wav':34s} {seconds:5.2f}s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
