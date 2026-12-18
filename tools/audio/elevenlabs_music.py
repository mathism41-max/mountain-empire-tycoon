#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_music.py : musique sur mesure de la cinematique d'ouverture (21 s, calee sur les plans), API Music
d'ElevenLabs (decision de Mathis du 2026-12-18 : musique et sons faits sur mesure, plus de musique de banque Roblox).
Proprietaire : lead-luau-developer (outil) ; les pistes retenues sont choisies par Mathis a l'ecoute.

- La cle est lue dans ELEVENLABS_API_KEY (PC de Mathis) ; jamais ecrite, affichee ni journalisee.
- Plan de composition (modele music_v2_5, durees respectees) cale sur Config/HandsOnOpening :
  0-8,5 s Marcel sur son banc (melodie douce) ; 8,5-11,5 s elle ralentit et s'eteint ; 11,5-14,5 s presque silence
  (le vent de la scene) ; 14,5-21 s la meme melodie revient, plus lumineuse (Marcel leve les yeux, la cle).
- Fichiers : assets/audio/candidats/ouverture-elevenlabs/<variante>.mp3 ; un fichier deja present n'est pas refait
  (credits) sauf --force. Rien n'est envoye sur Roblox.

Usage (racine du depot) :  py -3 -I tools/audio/elevenlabs_music.py [--only A B] [--force]
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

API = "https://api.elevenlabs.io/v1/music?output_format=mp3_44100_128"
MODEL = "music_v2_5"
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"

NEG = ["vocals", "choir", "drums", "percussion loops", "electronic", "epic", "fanfare", "brass", "dark", "horror"]

# Variante -> (instruments du theme, instruments du retour)
VARIANTS: dict[str, tuple[list[str], list[str]]] = {
    "A_piano_celesta": (
        ["felt piano", "celesta doubling the melody", "very light sleigh bells"],
        ["felt piano", "celesta", "soft warm strings", "glockenspiel"],
    ),
    "B_boite_a_musique": (
        ["wooden music box melody", "soft nylon string guitar", "light pizzicato strings"],
        ["music box", "nylon guitar", "soft flute", "warm strings"],
    ),
    "D_piano_celesta_retour": (
        ["felt piano", "celesta doubling the melody", "very light sleigh bells"],
        ["felt piano", "celesta", "soft warm strings", "glockenspiel"],
    ),
    "E_boite_a_musique_retour": (
        ["wooden music box melody", "soft nylon string guitar", "light pizzicato strings"],
        ["music box", "nylon guitar", "soft flute", "warm strings"],
    ),
    "C_piano_cordes": (
        ["solo upright piano", "soft cello pad", "gentle harp"],
        ["upright piano", "soft string ensemble", "harp", "gentle french horn pad"],
    ),
}


def plan(theme: list[str], back: list[str]) -> dict:
    base = ["cozy cartoon winter game", "instrumental", "simple 4-bar lullaby melody", "D major", "72 BPM",
            "intimate", "warm", "great production quality"]
    return {
        "chunks": [
            {"text": "[Intro]", "duration_ms": 8500,
             "positive_styles": base + theme + ["gently playful", "lively little ski village at dusk"],
             "negative_styles": NEG, "context_adherence": "high"},
            {"text": "[Falling asleep]", "duration_ms": 3000,
             "positive_styles": theme + ["same melody slowing down", "ritardando", "thinning out",
                                         "fewer notes", "fading to silence", "decrescendo"],
             "negative_styles": NEG + ["loud", "new melody"], "context_adherence": "high"},
            {"text": "[Silence] {near silence}", "duration_ms": 3000,
             "positive_styles": ["near silence", "single very soft sustained low note", "almost nothing",
                                 "faint", "still"],
             "negative_styles": NEG + ["melody", "loud", "rhythm"], "context_adherence": "high"},
            {"text": "[Return]", "duration_ms": 6500,
             "positive_styles": back + ["same lullaby melody returns", "brighter and hopeful", "one octave higher",
                                        "clearly audible", "mezzo forte", "full warm sound", "melody played clearly",
                                        "gentle swell", "ends on a soft resolved chord", "tender"],
             "negative_styles": NEG + ["abrupt ending", "sad", "silence", "fading out", "quiet", "sparse"],
             "context_adherence": "high"},
        ]
    }


# 2026-12-18, nouvelle direction de Mathis : piano seul, intime, nostalgique puis plein d'espoir (ni celesta ni boite a
# musique). Durees (ms) calees sur la scene de 30 s et plus : vie, temps qui file, nuit presque muette, retour, cle.
PIANO_MS = (5500, 8500, 5000, 5000, 6500, 3500)  # scene de 31,25 s, puis la resonance
PIANO: dict[str, list[str]] = {
    "P1_piano_intime": ["close felt piano", "very soft touch", "slow rubato", "sparse right hand melody"],
    "P2_piano_arpeges": ["grand piano", "gentle flowing left hand arpeggios", "singing right hand melody", "rubato"],
    "P3_piano_souffle": ["soft upright piano", "warm room", "melody with a faint distant string pad at the very end"],
}
PIANO_NEG = NEG + ["celesta", "music box", "glockenspiel", "bells", "lullaby", "childish", "cartoon", "cheerful pop"]


def piano_plan(touch: list[str]) -> dict:
    base = ["solo piano", "instrumental", "emotional animated film soundtrack", "intimate", "nostalgic",
            "tender harmonies", "slow free tempo", "original melody"] + touch
    parts = [
        ("[Memory]", ["warm and alive", "the main melody is stated simply", "bittersweet smile"], ["sad", "silence"]),
        ("[Years passing]", ["same melody", "wistful", "gently moving forward", "slowly thinning out"], ["loud"]),
        ("[Night] {near silence}", ["near silence", "pianissimo", "two isolated soft low notes", "long resonance", "still"],
         ["melody", "loud", "arpeggios", "rhythm"]),
        ("[Someone arrives]", ["the main melody returns softly", "hope slowly growing", "warmer harmony"], ["sad"]),
        ("[The key]", ["main melody at its fullest", "bright and full of hope", "clearly audible", "mezzo forte",
                       "rising line", "gentle swell"], ["sad", "ending", "fading out", "sparse", "quiet"]),
        ("[Last chord]", ["one warm resolved final chord", "long natural decay"], ["abrupt ending", "new melody"]),
    ]
    return {"chunks": [{"text": name, "duration_ms": ms, "positive_styles": base + yes,
                        "negative_styles": PIANO_NEG + no, "context_adherence": "high"}
                       for ms, (name, yes, no) in zip(PIANO_MS, parts)]}


# 2026-12-18, 13 h 23 : aucun des trois pianos precedents ; Mathis veut un ARC, toujours au piano : un peu joyeux sur la
# station vivante, un tout petit peu plus calme sur Marcel et le temps qui passe, puis plus joyeux quand il donne la cle.
# Coupes de la scene : station 0-5,5 ; Marcel et les annees 5,5-19 ; le joueur arrive 19-24 ; cle 24-31,25 ; resonance.
ARC_MS = (5500, 13500, 5000, 7250, 3000)
ARC: dict[str, list[str]] = {
    "Q1_piano_valse": ["bright felt piano", "light lilting waltz in 3/4", "singable melody", "gentle bounce", "G major"],
    "Q2_piano_balade": ["warm grand piano", "flowing left hand", "memorable singing melody", "96 BPM", "D major"],
    "Q3_piano_malice": ["upright piano", "playful light staccato left hand", "charming simple melody", "104 BPM", "C major"],
}
ARC_NEG = [n for n in PIANO_NEG if n != "cheerful pop"] + ["pop song", "sad", "tragic", "melancholic", "minor key drama",
                                                            "strings", "synth"]


def arc_plan(touch: list[str]) -> dict:
    base = ["solo piano only", "instrumental", "animated family film soundtrack", "cozy snowy mountain village",
            "major key", "original melody", "pleasant and comforting"] + touch
    parts = [
        ("[Village full of life]", ["joyful", "lively", "smiling", "main melody stated clearly from the first second",
                                    "mezzo forte"], ["slow intro", "silence", "quiet"]),
        ("[Old man, years passing]", ["same melody a little slower and softer", "calm", "tender", "still warm",
                                      "a few less notes", "never stopping"], ["loud", "silence", "dark"]),
        ("[Someone arrives]", ["the melody slowly wakes up", "curious", "gently building", "rising"], ["silence"]),
        ("[The gift]", ["joyful main melody fully back", "brighter than the beginning", "uplifting", "full chords",
                        "forte but gentle", "happy"], ["quiet", "sparse", "fading out"]),
        ("[Last chord]", ["one happy resolved final chord", "natural decay"], ["abrupt ending", "new melody"]),
    ]
    return {"chunks": [{"text": name, "duration_ms": ms, "positive_styles": base + yes,
                        "negative_styles": ARC_NEG + no, "context_adherence": "high"}
                       for ms, (name, yes, no) in zip(ARC_MS, parts)]}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        print("ELEVENLABS_API_KEY absente")
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    plans = {name: plan(theme, back) for name, (theme, back) in VARIANTS.items()}
    plans.update({name: piano_plan(touch) for name, touch in PIANO.items()})
    plans.update({name: arc_plan(touch) for name, touch in ARC.items()})
    for name, composition in plans.items():
        if a.only and name not in a.only:
            continue
        dest = OUT / f"{name}.mp3"
        if dest.exists() and not a.force:
            print(f"{name} : deja la")
            continue
        body = json.dumps({"composition_plan": composition, "model_id": MODEL}).encode()
        req = urllib.request.Request(API, data=body, method="POST",
                                     headers={"xi-api-key": key, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=300) as r:
                dest.write_bytes(r.read())
            print(f"{name} : ok ({dest.stat().st_size // 1024} Ko)")
        except urllib.error.HTTPError as e:
            print(f"{name} : erreur HTTP {e.code} {e.read()[:300]!r}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
