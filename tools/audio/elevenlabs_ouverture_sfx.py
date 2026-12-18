#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_ouverture_sfx.py : bruitages de l'ouverture « Marcel sur son banc » (demande de Mathis du 2026-12-18 :
vent d'hiver doux, vrai tintement de cle, pas dans la neige ; plus aucun son de la banque Roblox).
Candidats a ecouter : rien n'est envoye sur Roblox ni branche. Reprend les fonctions de elevenlabs_sfx.py ; la cle est
lue dans ELEVENLABS_API_KEY, jamais ecrite, affichee ni journalisee. Un fichier deja present n'est pas regenere.

Usage (racine du depot) : py -3 -I tools/audio/elevenlabs_ouverture_sfx.py [son ...]
"""
from __future__ import annotations

import importlib.util
import os
import sys
import urllib.error
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"
VARIANTS = 3

# Son -> (texte envoye, duree en s, boucle, influence du texte).
SOUNDS: dict[str, tuple[str, float, bool, float]] = {
    "wind": ("Soft winter mountain wind blowing steadily over a quiet snowy valley, gentle airy gusts, warm, calm, close and clearly audible, no whistling, no voices, no music, seamless loop", 12.0, True, 0.5),
    "key": ("Old heavy metal key placed in a palm, real metallic key jingle, one soft clear clink with a short warm ring, close, gentle, no click, no magic, no music", 1.0, False, 0.6),
    "step": ("Single footstep in fresh deep snow, soft crunchy compression, winter boot, close, dry, one step only", 0.6, False, 0.6),
    # 2e passe (liste plan par plan validee par Mathis le 18/12) : le son suit l'image, rien d'exagere.
    "life": ("Distant cheerful ski resort on a sunny morning, soft skis gliding on snow passing by, faint happy people far away, light and gentle, outdoors, no music, no clear words", 6.0, False, 0.5),
    "night": ("Soft deep low airy breath of time passing, warm dark night drone slowly swelling, smooth, calm, no melody, no whistle, no impact, seamless loop", 8.0, True, 0.5),
    "day": ("Soft light airy shimmer of morning air, bright gentle breath, smooth, calm, no melody, no bells, no whistle, seamless loop", 8.0, True, 0.5),
    "hush": ("Near silence of a snowy mountain night, one thin distant thread of soft wind, very quiet, lonely, no whistling, no crackle, seamless loop", 8.0, True, 0.5),
    "morning": ("Calm quiet winter morning air outdoors in the mountains, very soft open air ambience, peaceful, no birds, no wind gusts, no crackle, seamless loop", 10.0, True, 0.5),
    "softstep": ("Single very soft muffled footstep in powder snow, padded, low, gentle, no crunch, no crackle, one step only", 0.5, False, 0.7),
    "poof": ("Small clump of powder snow sliding off a wool coat and landing softly, gentle muffled poof, no crackle, no crunch", 0.9, False, 0.6),
    "softkey": ("Small real metal key lightly chiming once as it lands in a hand, delicate warm clink with short soft ring, gentle, quiet, close, no click, no magic", 1.2, False, 0.6),
    # 3e passe : « life » et « softkey » trop faibles ou trop aigus a la mesure.
    "resort": ("Happy skiers chatting and laughing softly on a sunny ski slope, skis gliding on snow passing by from left to right, warm friendly ambience, clearly audible, full recording level, no music, no shouting, no wind", 6.0, False, 0.5),
    "ironkey": ("Old heavy iron key gently dropped into an open palm, warm mid pitched metal clink, rounded, soft short ring, close recording, no high pitched tinkle, no jingle bells", 1.0, False, 0.6),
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
