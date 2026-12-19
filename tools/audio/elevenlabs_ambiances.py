#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_ambiances.py : 4 musiques de fond au piano, dans la famille du piano 6 (Q3_piano_malice, valide par Mathis le
2026-12-18) : jour, nuit, soir orange, soir violet (oui de Mathis le 2026-12-19, a ecouter avant toute utilisation).
Proprietaire : lead-luau-developer (outil). Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Rien ne part sur Roblox.

Usage (racine du depot) :  py -3 -I tools/audio/elevenlabs_ambiances.py [--credits] [--only jour ...]
Sorties : assets/audio/candidats/ambiances-elevenlabs/<nom>.mp3 (brut) et <nom>_boucle.ogg (bouclee, volume lisse).
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

API = "https://api.elevenlabs.io/v1"
MODEL = "music_v2_5"
CANDIDATS = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats"
SONG = CANDIDATS / "ouverture-elevenlabs" / "Q3_piano_malice.song_id.txt"
OUT = CANDIDATS / "ambiances-elevenlabs"
FF = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
SR = 44100

STYLE = ["solo piano only", "instrumental", "upright piano", "cozy snowy mountain village", "original melody",
         "background music for a game", "great production quality"]
NEG = ["vocals", "drums", "strings", "synth", "electronic", "bells", "music box", "epic", "horror", "tragic", "loud",
       "silence", "final chord", "fading out"]

# nom -> (styles communs, interdits en plus, [(partie, styles)])
PIECES = {
    "jour": (["96 BPM", "C major", "light staccato left hand", "cheerful but calm", "sunny morning"], ["sad", "busy"], [
        ("[Theme]", ["charming main melody", "playful"]), ("[Answer]", ["answering melody", "curious", "walking in the snow"]),
        ("[Open air]", ["spacious", "soft chords", "warm"]), ("[Theme again]", ["main melody one octave higher", "gentle"]),
        ("[Leading back]", ["main melody returning", "leads back to the beginning"])]),
    "nuit": (["60 BPM", "C major", "una corda", "pianissimo", "sparse", "long resonance", "quiet starry night", "lullaby"],
             ["staccato", "bouncy", "fast", "dark"], [
        ("[Lullaby]", ["the main melody as a slow lullaby"]), ("[Stars]", ["high register", "few notes"]),
        ("[Warm windows]", ["low soft chords", "tender"]), ("[Lullaby again]", ["softer"]),
        ("[Leading back]", ["leads back to the beginning"])]),
    "soir_orange": (["80 BPM", "F major", "golden sunset", "warm", "nostalgic and happy", "flowing arpeggios"], ["dark", "sad"], [
        ("[Sunset theme]", ["warm variation of the main melody"]), ("[Golden light]", ["flowing left hand", "glowing"]),
        ("[Last run of the day]", ["a little more movement", "hopeful"]), ("[Sunset theme again]", ["fuller chords", "soft"]),
        ("[Leading back]", ["leads back to the beginning"])]),
    "soir_violet": (["72 BPM", "lydian mode", "magical", "wonder", "dreamy", "rare purple sky", "shimmering high arpeggios"],
                    ["dark", "scary", "sad"], [
        ("[Purple sky]", ["mysterious and gentle variation of the main melody"]), ("[Shimmer]", ["sparkling high notes", "floating"]),
        ("[Wonder]", ["wide open chords", "amazed"]), ("[Purple sky again]", ["melody one octave higher"]),
        ("[Leading back]", ["leads back to the beginning"])]),
}
# Version 2 de la nuit et du soir orange (Mathis, 2026-12-19 : « les memes », « juste les deux memes notes ») : plus de
# phrase modele du piano 6 (elle ramenait tout au meme motif), une tonalite, une mesure et des accords propres a chacune,
# une melodie qui change a chaque partie. Deux prises (A, B), la meilleure est choisie par mesure_melodie.py.
MELODY = ["memorable singing melody in the right hand", "wide melodic range", "melody constantly developing",
          "expressive phrases", "clear chord changes every bar"]
FLAT = ["repetitive", "two-note motif", "ostinato", "static harmony", "minimalist", "drone", "ambient pads"]
NIGHT = (MELODY + ["3/4 waltz", "66 BPM", "D flat major", "slow tender lullaby waltz", "quiet starry night", "soft felt piano",
                   "low bass note then two soft chords"], FLAT + ["bouncy", "fast", "dark", "sad", "4/4"], [
    ("[Lullaby waltz] {a tender melody climbs then falls back}", ["first melody", "I vi ii V chords"]),
    ("[Second melody] {a new, higher melody, like stars}", ["new melody different from the first", "IV V iii vi chords"]),
    ("[Middle] {minor colour, warm low melody}", ["melody in the low register", "B flat minor", "tender"]),
    ("[Lullaby waltz, ornamented]", ["first melody with small ornaments and fuller chords", "most beautiful moment"]),
    ("[Leading back]", ["melody descends gently", "leads back to the beginning"])])
ORANGE = (MELODY + ["4/4", "104 BPM", "G major", "golden sunset", "happy and nostalgic", "folk song feeling",
                    "rolling broken chords in the left hand", "end of a great ski day"],
          FLAT + ["lullaby", "slow", "waltz", "3/4", "sad", "dark", "sparse"], [
    ("[Sunset song] {a warm folk melody you can hum}", ["first melody", "G D Em C chords"]),
    ("[Answer] {the melody runs up the keyboard}", ["new lively melody", "C D Bm Em chords", "eighth notes"]),
    ("[Last run of the day] {a playful skipping melody}", ["syncopated", "playful", "E minor then back to G major"]),
    ("[Sunset song, fuller]", ["first melody in octaves", "rich chords", "glowing", "highest point"]),
    ("[Leading back]", ["melody settles down", "leads back to the beginning"])])
NEW = {"nuit_v2_A": NIGHT, "nuit_v2_B": NIGHT, "soir_orange_v2_A": ORANGE, "soir_orange_v2_B": ORANGE}
PIECES.update(NEW)
PART_MS = 24000


def request(path: str, key: str, body: bytes | None = None) -> bytes:
    head = {"xi-api-key": key, "Content-Type": "application/json"}
    with urllib.request.urlopen(urllib.request.Request(API + path, data=body, headers=head), timeout=600) as r:
        return r.read()


def credits(key: str) -> str:
    try:
        sub = json.loads(request("/user/subscription", key))
    except urllib.error.HTTPError as e:
        return f"illisibles avec cette cle (HTTP {e.code})"
    return f"{sub['character_count']} / {sub['character_limit']}"


def plan(name: str, song: str) -> list[dict]:
    style, no, parts = PIECES[name]
    if name in NEW:
        base = [s for s in STYLE if s != "background music for a game"]
        return [{"text": text, "duration_ms": PART_MS, "positive_styles": base + style + yes,
                 "negative_styles": NEG + no, "context_adherence": "medium"} for text, yes in parts]
    theme = {"song_id": song, "range": {"start_ms": 0, "end_ms": 5500}}
    return [{"text": text, "duration_ms": PART_MS, "positive_styles": STYLE + style + yes, "negative_styles": NEG + no,
             "context_adherence": "high", "conditioning_ref": theme, "condition_strength": "medium" if i == 0 else "low"}
            for i, (text, yes) in enumerate(parts)]


def loop(name: str) -> None:
    raw = subprocess.run([FF, "-v", "error", "-i", str(OUT / f"{name}.mp3"), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float).reshape(-1, 2)
    loud = np.where(np.abs(x).max(axis=1) > 0.01)[0]
    x = x[loud[0] : loud[-1]]  # blancs du debut et de la fin
    w = 8 * SR  # volume lisse : jamais de bosse ni de trou en fond de jeu
    c = np.concatenate([[0], np.cumsum(np.pad((x**2).mean(axis=1), (w // 2, w - w // 2), mode="reflect"))])
    local = np.sqrt((c[w:] - c[:-w]) / w)[: len(x)]
    x = x * np.clip((0.1 / local) ** 0.6, 0.6, 2.0)[:, None]
    k = int(2.5 * SR)  # fin fondue dans le debut
    ramp = np.linspace(0, 1, k)[:, None]
    body = x[:-k].copy()
    body[:k] = x[:k] * np.sqrt(ramp) + x[-k:] * np.sqrt(1 - ramp)
    body *= 0.1 / np.sqrt((body**2).mean())
    body *= min(1, 0.95 / np.abs(body).max())
    subprocess.run([FF, "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                    str(OUT / f"{name}_boucle.ogg")], input=body.astype(np.float32).tobytes(), check=True)
    parts = [round(20 * np.log10(np.sqrt((body[i : i + 10 * SR] ** 2).mean()) + 1e-9)) for i in range(0, len(body) - 5 * SR, 10 * SR)]
    print(f"{name} : boucle de {len(body) / SR:.1f} s, volume par 10 s {parts}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*", choices=list(PIECES))
    ap.add_argument("--credits", action="store_true")
    a = ap.parse_args()
    key = (os.environ.get("ELEVENLABS_API_KEY") or "").strip()
    if not key:
        print("ELEVENLABS_API_KEY absente")
        return 1
    print("credits utilises :", credits(key))
    if a.credits:
        return 0
    OUT.mkdir(exist_ok=True)
    song = SONG.read_text().strip()

    def make(name: str) -> bool:
        dest = OUT / f"{name}.mp3"
        if not dest.exists():
            try:
                body = json.dumps({"composition_plan": {"chunks": plan(name, song)}, "model_id": MODEL}).encode()
                dest.write_bytes(request("/music?output_format=mp3_44100_192", key, body))
            except urllib.error.HTTPError as e:
                print(f"{name} : erreur HTTP {e.code} {e.read()[:400]!r}")
                return False
        loop(name)
        return True

    with ThreadPoolExecutor(2) as pool:
        done = list(pool.map(make, a.only or PIECES))
    print("credits utilises :", credits(key))
    return 0 if all(done) else 1


if __name__ == "__main__":
    sys.exit(main())
