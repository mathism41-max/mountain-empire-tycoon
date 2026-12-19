#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_boulon_sfx.py : bruitages de la reparation du teleski « clic, clic, CLAC » (2 variantes par son).
Candidats a ecouter : rien n'est envoye sur Roblox ni branche. Reprend les fonctions de elevenlabs_sfx.py ; la cle est
lue dans ELEVENLABS_API_KEY, jamais ecrite, affichee ni journalisee. Un fichier deja present n'est pas regenere.

Usage (racine du depot) : py -3 -I tools/audio/elevenlabs_boulon_sfx.py [son ...]
"""
from __future__ import annotations

import importlib.util
import os
import sys
import urllib.error
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "assets" / "audio" / "candidats" / "boulon-elevenlabs"
VARIANTS = 2

# Son -> (texte envoye, duree en s, boucle, influence du texte). Liste du storyboard valide par Mathis le 17/12 au soir.
SOUNDS: dict[str, tuple[str, float, bool, float]] = {
    "grince1": ("Rusty old bolt giving way under a wrench, one short quarter turn, low wooden metal creak, satisfying, close, dry, not shrill, no squeal", 0.6, False, 0.6),
    "grince2": ("Very stiff rusty bolt forced with effort by a wrench, longer lower strained metal groan, tense, close, dry, not shrill, no squeal", 0.8, False, 0.6),
    "clac": ("Big bolt snapping tight with one sharp heavy metal clunk, solid, satisfying, then a brief soft crackle of sparks, close, dry", 1.0, False, 0.6),
    "moteur": ("Old electric ski lift motor coughing twice then starting and settling into a warm steady hum, pulley turning softly, friendly, not harsh", 3.0, False, 0.5),
    # 19/12 (Mathis) : « coughing twice » s'entendait comme un eternuement.
    "moteur2": ("Old chairlift electric motor waking up gently, one soft low clunk, then a smooth slow rising hum as the big wheel begins to turn, continuous, warm, cozy, no cough, no sputter, no hiss", 2.5, False, 0.6),
    "lampes": ("Row of old lamps switching on one after another, five soft warm light switch ticks evenly spaced, getting farther away, gentle, no buzz", 2.0, False, 0.6),
    "bip": ("Old computer waking up, one short warm friendly soft boot beep with a tiny click, cozy, not loud, not harsh", 0.8, False, 0.6),
}


def main() -> int:
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not key:
        print("ELEVENLABS_API_KEY absente : rien genere.")
        return 1
    spec = importlib.util.spec_from_file_location("elevenlabs_sfx", HERE / "elevenlabs_sfx.py")
    base = importlib.util.module_from_spec(spec)  # type: ignore[arg-type]
    spec.loader.exec_module(base)  # type: ignore[union-attr]
    base.OUT = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    failures = 0
    for name in sys.argv[1:] or list(SOUNDS):
        text, sec, loop, influence = SOUNDS[name]
        made: list[Path] = []
        for n in range(1, VARIANTS + 1):
            path = OUT / f"{name}_v{n}.mp3"
            if not path.exists():
                try:
                    path.write_bytes(base.generate(key, text, sec, loop, influence))
                except urllib.error.HTTPError as err:
                    print(f"{name} v{n} : erreur HTTP {err.code}")
                    failures += 1
                    continue
            made.append(path)
            print(f"{path.name} : {path.stat().st_size} octets")
        base.listening_file(name, made)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
