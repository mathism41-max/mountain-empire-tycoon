#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
mesure_melodie.py : une musique de fond varie-t-elle ? (retour de Mathis, 2026-12-19 : « juste les deux memes notes »).
Lit des fichiers audio, n'ecrit rien. Pour chacun : notes differentes de la voix du haut, part des 2 notes les plus jouees,
changements de note par 10 s, ressemblance moyenne entre passages de 10 s ; puis ressemblance entre fichiers (tempo, harmonie).
Usage : py -3 -X utf8 tools/audio/mesure_melodie.py a.mp3 b.mp3 ...
"""
import os
import subprocess
import sys
from pathlib import Path

import numpy as np

FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
SR, N, H = 22050, 8192, 1024
MIDI = np.arange(36, 97)  # do2 a do7


def analyse(path: str):
    raw = subprocess.run([FF, "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32)
    frames = np.lib.stride_tricks.sliding_window_view(x, N)[::H] * np.hanning(N)
    mag = np.abs(np.fft.rfft(frames, axis=1)).astype(np.float32)
    freq = np.fft.rfftfreq(N, 1 / SR)
    band = lambda m: (freq > 440 * 2 ** ((m - 69.45) / 12)) & (freq < 440 * 2 ** ((m - 68.55) / 12))
    notes = np.stack([mag[:, band(m)].max(axis=1) for m in MIDI], axis=1)
    sal = notes.copy()  # somme d'harmoniques, moins ce qui vient de l'octave du dessous
    for k, w in ((12, 0.5), (19, 0.3)):
        sal[:, :-k] += w * notes[:, k:]
    sal[:, 12:] -= 0.5 * notes[:, :-12]
    up = MIDI >= 60  # voix du haut
    lead = MIDI[up][sal[:, up].argmax(axis=1)]
    loud = notes.max(axis=1) > 0.1 * np.median(notes.max(axis=1))
    runs = []  # notes tenues au moins 4 trames (0,19 s)
    start = 0
    for i in range(1, len(lead) + 1):
        if i == len(lead) or lead[i] != lead[start]:
            if i - start >= 4 and loud[start:i].all():
                runs.append((start, i - start, lead[start]))
            start = i
    chroma = np.stack([notes[:, MIDI % 12 == c].sum(axis=1) for c in range(12)], axis=1)
    return runs, chroma, len(x) / SR, notes


def main() -> None:
    means = {}
    for path in sys.argv[1:]:
        runs, chroma, seconds, notes = analyse(path)
        total = {}
        for _, length, note in runs:
            total[note] = total.get(note, 0) + length
        share = sorted(total.values(), reverse=True)
        s = sum(share)
        real = sum(1 for v in share if v / s > 0.02)
        block = int(10 * SR / H)
        prof = [p / np.linalg.norm(p) for p in (notes[i : i + block].mean(axis=0) for i in range(0, len(notes) - block, block))]
        prof = np.array(prof)
        self_sim = (prof @ prof.T)[np.triu_indices(len(prof), 1)].mean()
        local = []
        for i in range(0, len(notes) - block, block):
            t = {}
            for a, length, note in runs:
                if i <= a < i + block:
                    t[note] = t.get(note, 0) + length
            if t:
                v = sorted(t.values(), reverse=True)
                local.append(sum(v[:2]) / sum(v))
        means[Path(path).stem] = notes.mean(axis=0) / np.linalg.norm(notes.mean(axis=0))
        print(f"{Path(path).stem:22s} {seconds:5.0f} s | notes du chant {real:2d} | 2 notes dominantes {sum(share[:2]) / s:4.0%}"
              f" (par 10 s {np.mean(local):4.0%}) | changements/10 s {len(runs) / seconds * 10:4.1f} | passages semblables {self_sim:.2f}")
    names = list(means)
    for i, a in enumerate(names):
        print(f"{a:22s}", " ".join(f"{float(means[a] @ means[b]):.2f}" for b in names[: i + 1]))


if __name__ == "__main__":
    main()
