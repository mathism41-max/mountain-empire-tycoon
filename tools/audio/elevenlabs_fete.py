#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_fete.py : musique de la Fete x2 = le piano 6 (Q3_piano_malice) en plus joyeux (reponse F2 B de Mathis,
2026-12-18). Proprietaire : lead-luau-developer (outil). Cle lue dans ELEVENLABS_API_KEY, jamais affichee.
Rien ne part sur Roblox : ecoute de Mathis d'abord.

Usage (racine du depot) :  py -3 tools/audio/elevenlabs_fete.py [--only F1_piano ...]
"""
import argparse
import json
import os
import sys
import urllib.error
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import elevenlabs_piano6 as p6  # noqa: E402

OUT = p6.OUT.parent / "fete-elevenlabs"
NEG = ["vocals", "choir", "electronic", "synth", "EDM drop", "epic", "brass fanfare", "dark", "sad", "slow",
       "christmas carol", "fading out", "silence"]
VARIANTS = {
    # Piano seul, tres entrainant.
    "F1_piano": (["solo upright piano", "bouncy stride left hand"], ["drums", "strings"]),
    # Petit groupe de fete de village autour du meme piano.
    "F2_village": (["upright piano lead", "hand claps on the beat", "plucked double bass", "light sleigh bells",
                    "brushed snare"], ["heavy drums"]),
}
# Les deux premieres sont restees a 104 BPM et presque identiques au piano 6 : reference plus legere.
VARIANTS["F3_piano_vif"] = VARIANTS["F1_piano"]
VARIANTS["F4_village_vif"] = VARIANTS["F2_village"]
# Theme du piano 6 en reference au debut et au retour seulement, groupe bien present ; accelere ensuite (fete_final.py).
VARIANTS["F5_fete"] = (["upright piano lead", "loud hand claps on beats 2 and 4", "bouncy plucked double bass",
                        "sleigh bells every beat", "brushed snare and tambourine"], ["solo piano"])
PARTS = [
    ("[Party starts] {one bright chord then straight into the theme}", 6000, ["immediate start", "energetic", "big smile"]),
    ("[Theme]", 16000, ["main melody clearly played", "bouncy", "dancing"]),
    ("[Answer]", 14000, ["answering melody", "playful", "even more lively"]),
    ("[Theme, higher]", 16000, ["main melody one octave higher", "sparkling", "joyful peak"]),
    ("[Leading back]", 12000, ["main melody returning", "same energy", "leads back to the beginning"]),
]


def chunks(song: str, name: str) -> list[dict]:
    yes, no = VARIANTS[name]
    base = ["instrumental", "cozy snowy mountain village party", "C major", "124 BPM", "steady tempo", "happy", "festive",
            "tycoon game music", "great production quality"] + yes
    if name == "F5_fete":
        base[base.index("124 BPM")] = "104 BPM"
        out = []
        for i, (t, ms, more) in enumerate(PARTS):
            c = {"text": t, "duration_ms": ms, "positive_styles": base + more, "negative_styles": NEG + no,
                 "context_adherence": "high"}
            if i in (0, 1, 4):
                c.update(conditioning_ref=p6.ref(song, 0, 5500), condition_strength="low")
            out.append(c)
        return out
    return [{"text": t, "duration_ms": ms, "positive_styles": base + more, "negative_styles": NEG + no,
             "context_adherence": "high", "conditioning_ref": p6.ref(song, 19000, 31000) if i % 2 else p6.ref(song, 0, 5500),
             "condition_strength": "low" if name.endswith("_vif") else "medium"} for i, (t, ms, more) in enumerate(PARTS)]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    a = ap.parse_args()
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        print("ELEVENLABS_API_KEY absente")
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    song = p6.song_id(key)

    def make(name: str) -> bool:
        dest = OUT / f"{name}.mp3"
        if dest.exists():
            print(f"{name} : deja la")
            return True
        try:
            body = json.dumps({"composition_plan": {"chunks": chunks(song, name)}, "model_id": p6.MODEL}).encode()
            dest.write_bytes(p6.call(f"{p6.BASE}?output_format=mp3_44100_192", key, body, "application/json"))
            print(f"{name} : ok ({dest.stat().st_size // 1024} Ko)")
            return True
        except urllib.error.HTTPError as e:
            print(f"{name} : erreur HTTP {e.code} {e.read()[:500]!r}")
            return False

    with ThreadPoolExecutor(2) as pool:
        return 0 if all(list(pool.map(make, a.only or VARIANTS))) else 1


if __name__ == "__main__":
    sys.exit(main())
