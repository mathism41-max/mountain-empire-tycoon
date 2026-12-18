#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_piano6.py : suites du piano choisi par Mathis (OUVERTURE_PIANO_6 = Q3_piano_malice, 2026-12-18) : le debut et
la fin restent LE MEME enregistrement (morceaux de reference), seul le creux « Marcel seul la nuit » est refait ; et une
version longue du meme theme pour le debut du jeu, fermee en boucle par boucle_piano6.py.
Proprietaire : lead-luau-developer (outil). Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Rien ne part sur Roblox.

Usage (racine du depot) :  py -3 -I tools/audio/elevenlabs_piano6.py [--only R6A_creux ...] [--force]
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

BASE = "https://api.elevenlabs.io/v1/music"
MODEL = "music_v2_5"
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "ouverture-elevenlabs"
SOURCE = OUT / "Q3_piano_malice.mp3"
SONG = OUT / "Q3_piano_malice.song_id.txt"

STYLE = ["solo piano only", "instrumental", "upright piano", "cozy snowy mountain village", "C major",
         "original melody", "great production quality"]
NEG = ["vocals", "drums", "strings", "synth", "electronic", "bells", "music box", "epic", "dark", "horror", "tragic"]


def ref(song: str, start: int, end: int) -> dict:
    return {"song_id": song, "range": {"start_ms": start, "end_ms": end}}


def gen(text: str, ms: int, yes: list[str], no: list[str], cond: dict | None = None, strength: str = "high") -> dict:
    chunk = {"text": text, "duration_ms": ms, "positive_styles": STYLE + yes, "negative_styles": NEG + no,
             "context_adherence": "high"}
    if cond:
        chunk.update(conditioning_ref=cond, condition_strength=strength)
    return chunk


def plans(song: str) -> dict[str, list[dict]]:
    theme = ref(song, 0, 5500)
    full = ref(song, 19000, 31000)
    slow = ["very slow", "half tempo", "pianissimo", "sparse single notes", "long pauses", "long resonance", "lonely",
            "tender", "quiet snowy night"]
    busy = ["loud", "staccato", "bouncy", "fast", "cheerful", "busy left hand"]
    # Version longue : le meme debut est remis a la fin, la boucle se coupe donc dans deux passages identiques.
    parts = [
        ("[Theme]", 22000, ["playful light staccato left hand", "104 BPM", "charming main melody", "steady"], []),
        ("[Calm variation]", 24000, ["104 BPM", "same melody softer", "fewer notes", "relaxed", "warm"], ["loud"]),
        ("[Walking in the snow]", 24000, ["104 BPM", "answering melody", "light and curious", "steady pulse"], ["loud"]),
        ("[Theme, higher]", 22000, ["104 BPM", "main melody one octave higher", "sparkling", "gentle"], ["loud"]),
        ("[Quiet bridge]", 22000, ["104 BPM", "soft chords", "dreamy", "spacious", "still moving"], ["silence"]),
        ("[Leading back]", 14000, ["104 BPM", "main melody returning", "leads back to the beginning"],
         ["ending", "final chord", "fading out", "ritardando"]),
    ]
    return {
        # A : la melodie ralentit, quelques notes isolees, puis presque rien juste avant l'arrivee du joueur.
        "R6A_creux": [theme,
                      gen("[Alone at night]", 9500, slow + ["the melody slows down and thins out"], busy),
                      gen("[Held breath] {near silence}", 4000, ["near silence", "one very soft low note",
                                                                 "long resonance", "still"], busy + ["melody"]),
                      ref(song, 19000, 34250)],
        # B : une vraie berceuse, la meme melodie deux fois plus lente dans l'aigu, qui ne s'arrete jamais.
        "R6B_berceuse": [theme,
                         gen("[Night lullaby]", 13500, ["the main melody as a slow lullaby", "half tempo", "una corda",
                                                        "high register", "pianissimo", "very gentle", "nostalgic",
                                                        "long resonance"], busy + ["silence"], theme, "medium"),
                         ref(song, 19000, 34250)],
        # Nuits jouees SEULES (dans la phrase entiere, le modele gardait l'entrain du theme) ; montees par creux_piano6.py.
        "R6N_lent": [gen("[Night lullaby]", 16000, slow + ["the main melody as a slow lullaby", "45 BPM", "una corda",
                                                           "high register"], busy, theme, "medium")],
        "R6N_notes": [gen("[Alone at night]", 16000, slow + ["only a few isolated high notes", "40 BPM", "una corda",
                                                             "mostly silence between notes"], busy + ["chords"])],
        "R6_LONG": [theme, *(gen(t, ms, yes, no, full) for t, ms, yes, no in parts), theme],
    }


def call(url: str, key: str, body: bytes, kind: str) -> bytes:
    req = urllib.request.Request(url, data=body, method="POST", headers={"xi-api-key": key, "Content-Type": kind})
    with urllib.request.urlopen(req, timeout=600) as r:
        return r.read()


def song_id(key: str) -> str:
    if SONG.exists():
        return SONG.read_text().strip()
    edge = uuid.uuid4().hex
    body = (f'--{edge}\r\nContent-Disposition: form-data; name="file"; filename="theme.mp3"\r\n'
            "Content-Type: audio/mpeg\r\n\r\n").encode() + SOURCE.read_bytes() + f"\r\n--{edge}--\r\n".encode()
    found = json.loads(call(f"{BASE}/upload", key, body, f"multipart/form-data; boundary={edge}"))["song_id"]
    SONG.write_text(found)
    return found


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        print("ELEVENLABS_API_KEY absente")
        return 1

    def make(item: tuple[str, list[dict]]) -> bool:
        name, chunks = item
        dest = OUT / f"{name}.mp3"
        if dest.exists() and not a.force:
            print(f"{name} : deja la")
            return True
        try:
            body = json.dumps({"composition_plan": {"chunks": chunks}, "model_id": MODEL}).encode()
            dest.write_bytes(call(f"{BASE}?output_format=mp3_44100_192", key, body, "application/json"))
            print(f"{name} : ok ({dest.stat().st_size // 1024} Ko)")
            return True
        except urllib.error.HTTPError as e:
            print(f"{name} : erreur HTTP {e.code} {e.read()[:500]!r}")
            return False

    try:
        song = song_id(key)
    except urllib.error.HTTPError as e:
        print(f"envoi du theme : erreur HTTP {e.code} {e.read()[:500]!r}")
        return 1
    todo = [p for p in plans(song).items() if not a.only or p[0] in a.only]
    with ThreadPoolExecutor(2) as pool:  # 2 demandes a la fois au plus
        return 0 if all(list(pool.map(make, todo))) else 1


if __name__ == "__main__":
    sys.exit(main())
