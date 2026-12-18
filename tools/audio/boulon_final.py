#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
boulon_final.py : les 5 sons du boulon prets a envoyer (debut coupe pour tomber sur le geste, niveaux egalises).
Rien n'est envoye sur Roblox.

Usage : py -3 tools/audio/boulon_final.py <dossier de sortie>
"""
import os
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
SRC = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "boulon-elevenlabs"
FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
# son -> (variante, debut en s, crete en dB)
PICKS = {
    "grince1": ("grince1_v2", 0.02, -4),
    "grince2": ("grince2_v2", 0.0, -3),
    "clac": ("clac_v1", 0.15, -1),
    "moteur": ("moteur_v1", 0.04, -5),
    "lampes": ("lampes_v2", 0.04, -8),
}

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for name, (source, start, db) in PICKS.items():
    cmd = [FF, "-v", "error", "-i", str(SRC / f"{source}.mp3"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)
    x = x[int(start * SR) :].copy()
    head, tail = int(0.003 * SR), int(0.08 * SR)
    x[:head] *= np.linspace(0, 1, head)
    x[-tail:] *= np.linspace(1, 0, tail)
    x *= 10 ** (db / 20) / np.abs(x).max()
    subprocess.run([FF, "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                    str(out / f"{name}.ogg")], input=x.astype(np.float32).tobytes(), check=True)
    print(name, source, "%.2f s, crete a %.3f s" % (len(x) / SR, np.abs(x).argmax() / SR))
