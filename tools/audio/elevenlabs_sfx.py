#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_sfx.py : bruitages des coffres generes par l'API ElevenLabs (DEC-177, choix de Mathis du 2026-12-17).
Proprietaire : lead-luau-developer (outil) ; les sons retenus sont choisis par Mathis a l'ecoute.

- La cle est lue dans la variable d'environnement ELEVENLABS_API_KEY (PC de Mathis). Elle n'est jamais ecrite,
  affichee ni journalisee (DEC-177).
- 3 variantes par moment, fichiers MP3 dans assets/audio/candidats/coffres-elevenlabs/<moment>_v<n>.mp3,
  plus un fichier d'ecoute par moment (<moment>_ECOUTE.mp3 : les 3 variantes separees par 1 s de silence, ffmpeg).
- Un fichier deja present n'est pas regenere (credits) ; --force pour refaire.

Usage (racine du depot) :
    py -3 -I tools/audio/elevenlabs_sfx.py --list
    py -3 -I tools/audio/elevenlabs_sfx.py                    # tous les moments
    py -3 -I tools/audio/elevenlabs_sfx.py --only drop palier
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

API = "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128"
MODEL = "eleven_text_to_sound_v2"
VARIANTS = 3

# Moment -> (texte envoye, duree en s ou None, boucle, influence du texte). Hiver, glace, montagne : rien de cartoon.
MOMENTS: dict[str, tuple[str, float | None, bool, float]] = {
    "drop": ("Heavy wooden treasure chest dropping fast through the air, short low whoosh, no impact", 0.8, False, 0.5),
    "impact": ("Heavy wooden chest slams onto an ice floor in a frozen cave, deep thud with icy crack and short reverb", 1.2, False, 0.5),
    "pulse": ("Deep slow heartbeat-like sub bass pulse, tense, cinematic, seamless loop", 4.0, True, 0.4),
    "palier": ("Bright crystalline ice chime, single magical hit, rising tension, clean, game reward", 1.5, False, 0.5),
    "tick": ("Very short crisp tick of a mechanical counter, clean, dry, ui", 0.5, False, 0.6),
    "false_end": ("Power down, energy drains away, low falling whoosh into silence, tension", 1.5, False, 0.5),
    "restart": ("Sudden energy surge restarts, rising magical whoosh with ice shimmer, powerful", 1.5, False, 0.5),
    "lid": ("Old wooden treasure chest lid bursts open, creak then magical burst of light, sparkle", 1.5, False, 0.5),
    "cracks": ("Ice cave walls cracking under pressure, deep creaking fractures spreading", 2.0, False, 0.5),
    "shatter": ("Huge ice cave shatters into pieces, glass-like explosion, debris, epic", 2.0, False, 0.5),
    "summit_wind": ("Calm high altitude mountain wind above the clouds, soft and airy, seamless loop", 6.0, True, 0.4),
    "doors": ("Three heavy ice doors rise from snow, deep rumble and icy shimmer", 2.0, False, 0.5),
    "door_pick": ("Magical ice door swings open, bright chime and gust of light", 1.5, False, 0.5),
    "cave_ambience": ("Quiet frozen ice cave ambience, faint dripping, low wind hum, seamless loop", 6.0, True, 0.4),
    # Trous de l'ouverture relevés le 17/12 apres l'ecoute de Mathis (moments encore muets).
    "whoosh_in": ("Short cold suction whoosh, air pulled inward into a frozen cave, soft and airy, no impact", 0.8, False, 0.5),
    "ice_crack": ("Single thin line of ice cracking open on a frozen floor, crisp sharp crackle, close", 1.0, False, 0.5),
    "rattle": ("Heavy wooden chest rattling and shaking on ice, two short muffled knocks, tense", 0.6, False, 0.5),
    "hold": ("Soft held breath, tense silence with faint icy shimmer rising, suspense before a reveal", 1.2, False, 0.5),
    "item_rise": ("Magical object rising out of a chest, soft upward sparkling shimmer whoosh, light", 1.2, False, 0.5),
    "frost": ("Frost spreading fast over glass, crisp icy crystallization crackle with a bright chime, magical", 1.5, False, 0.5),
    # Ouverture du 18/12 (retour de Mathis : un seul eclat net, sans bois ni grincement) : 3 caracteres.
    "open_net": ("One single clean bright burst of magical light, crystalline glass hit, instant attack, smooth airy fading tail, no creak, no wood, no melody", 3.0, False, 0.6),
    "open_profond": ("One single deep soft cinematic boom with a bright icy shimmer on top, instant attack, long smooth fading tail, no creak, no wood, no melody", 3.0, False, 0.6),
    "open_chaud": ("One single warm magical bloom, bright shining chord struck once, instant attack, gentle glowing tail fading out, rewarding, no creak, no wood, no melody", 3.0, False, 0.6),
    # Couches de l'ouverture (18/12, Mathis : bruitages seulement, aucune musique ; riche, glace, basse). Mixees ensuite.
    "lay_riser_ice": ("Cinematic tension riser, icy wind and grinding frozen crystals accelerating upward, rising pitch and intensity, cuts off abruptly at the peak, sound design, no music, no melody", 2.5, False, 0.6),
    "lay_riser_energy": ("Cinematic riser, deep rumble building into bright glassy energy, trembling faster and faster, stops dead at the peak, sound design, no music, no melody", 2.5, False, 0.6),
    "lay_boom": ("Massive cinematic sub bass impact, huge punchy low end, instant attack, long deep decaying tail, trailer sound design, no music", 3.0, False, 0.6),
    "lay_crystal": ("Giant pure ice crystal bursting open, instant bright glassy crack with hundreds of tiny resonant shards, wide stereo, detailed high quality sound design, no music", 2.0, False, 0.6),
    "lay_air": ("Short powerful shockwave of freezing air, blast outward then soft airy fade, cinematic sound design, instant attack, no music", 2.0, False, 0.6),
    "lay_sparkle": ("Delicate shower of tiny ice crystals glittering and falling in a frozen cave, fine high shimmering sparkles slowly fading out, spacious reverb, no music, no melody", 5.0, False, 0.6),
    "lay_land": ("Very heavy frozen iron-bound chest falls and slams onto thick ice, huge low thud, ice cracks spreading and small shards scattering, cave reverb, cinematic, no music", 2.5, False, 0.6),
    "lay_shake": ("One single violent jolt of a heavy iron chest on ice, low punchy knock with trembling ice fragments, close, cinematic, no music", 1.0, False, 0.6),
    # Tout refait de zero (18/12, 17 h 51) : ni tic, ni retour en arriere ; chaque son = ce qu'on voit dans la grotte.
    "new_fall": ("Huge heavy object plunging down a deep ice shaft, dense low air rushing past faster and faster, dark and weighty, cinematic sound design, no impact, no music", 1.2, False, 0.6),
    "new_shift": ("A wave of frost energy sweeps across a huge ice cavern, deep soft thump at the start then thousands of ice crystals rapidly growing over the walls, rich layered cinematic sound design, no bell, no chime melody, no music", 2.0, False, 0.6),
    "new_shift_big": ("Enormous surge of energy transforms a frozen cavern, powerful deep whump then thick ice surging and cracking outward with glittering debris, epic layered cinematic sound design, no bell, no melody, no music", 2.5, False, 0.6),
    "new_tension": ("Thick glacier ice straining and creaking under growing pressure, low groans tightening and getting louder, cinematic, no music", 2.5, False, 0.6),
    "new_dark": ("All the lights of a giant ice cavern slam off at once, one heavy deep thud, then the hall dies into cold hollow low air with a faint distant ice groan, cinematic, no reverse effect, no music", 2.0, False, 0.6),
    "new_light": ("Blinding light erupts in a frozen cavern, huge powerful deep burst with roaring energy and bright ice shards, instant attack, cinematic layered sound design, no music, no melody", 2.5, False, 0.6),
    "new_bed": ("Inside a vast frozen glacier cavern, deep smooth low drone of moving ice and slow distant wind, dark, immersive, seamless loop, no music", 10.0, True, 0.5),
    "new_click": ("One tiny crisp dry click, like a small pebble of ice tapped once, very short, close, clean, no reverb", 0.5, False, 0.7),
    "new_cracks": ("Enormous ice cavern walls fracturing, huge deep cracks racing through thick ice faster and faster until the breaking point, cinematic, no music", 2.5, False, 0.6),
    "new_shatter": ("A whole ice cavern explodes outward, gigantic deep blast with tons of ice and crystal shards flying away into open air, long tail, cinematic, no music", 4.0, False, 0.6),
    "new_sky": ("High above the clouds on a mountain summit, wide calm airy wind, vast open space, seamless loop, no music", 10.0, True, 0.5),
    "new_doors": ("Three colossal ice gates slowly rise out of deep snow, heavy grinding rumble, then they lock in place with a massive thud, cinematic, no music", 3.0, False, 0.6),
    "new_gate": ("A colossal ice gate swings open with a deep powerful heave and a rush of bright freezing air, cinematic, no music", 1.5, False, 0.6),
    # Caisse du paiement, version maison (accord du createur, 17 h 56) : meme caractere que l'ancienne (ouverture de caisse).
    "new_cash": ("Vintage cash register drawer popping open once, quick mechanical clack with a small bright bell ding and a light rattle of coins, dry, close, satisfying, game sound", 1.2, False, 0.6),
    "new_cash2": ("Old heavy mechanical cash register: solid key clunk, then the wooden drawer slides open with a warm metallic rattle and coins settling, mid-range, rounded, close, dry, no bright ringing bell", 1.4, False, 0.6),
    # Passage d'une rarete a l'autre (retour du createur, 18/12 : trop aigu, doit monter d'un cran a chaque rarete).
    "tier_glass": ("One single large thick glass bowl struck softly with a felt mallet, warm round mellow low-mid note, clear steady pitch, smooth fade, no high frequencies, no sparkle, no melody", 2.0, False, 0.6),
    "tier_ice": ("Deep hollow block of ice struck once with a soft mallet inside a cave, warm round resonant low note, clear steady pitch, gentle attack, dark tone, no sparkle, no music", 2.0, False, 0.6),
    # Petites percussions de la Fete x2, posees sur le piano par fete_final.py.
    "fete_clap": ("Small group of five people clapping hands once together, tight, warm, dry, close, natural", 0.6, False, 0.7),
    "fete_bells": ("Leather strap of sleigh bells shaken once, short soft jingle, warm, dry, not shrill", 0.6, False, 0.7),
    "fete_stomp": ("One soft boot stomp on a wooden dance floor, warm round low thud, dry", 0.6, False, 0.7),
    "diamond": ("Precious diamond ice reveal, brilliant crystal shimmer, deep resonant chime and sparkling glitter, rare and epic", 2.0, False, 0.5),
}

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "audio" / "candidats" / "coffres-elevenlabs"


def ffmpeg() -> str | None:
    found = shutil.which("ffmpeg")
    if found:
        return found
    local = Path(os.environ.get("LOCALAPPDATA", "")) / "Microsoft" / "WinGet" / "Links" / "ffmpeg.exe"
    return str(local) if local.exists() else None


def generate(key: str, text: str, seconds: float | None, loop: bool, influence: float) -> bytes:
    body: dict[str, object] = {"text": text, "model_id": MODEL, "prompt_influence": influence}
    if seconds is not None:
        body["duration_seconds"] = seconds
    if loop:
        body["loop"] = True
    req = urllib.request.Request(
        API,
        data=json.dumps(body).encode("utf-8"),
        headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=120) as resp:
        return resp.read()


def listening_file(name: str, files: list[Path]) -> None:
    exe = ffmpeg()
    if exe is None or len(files) < 2:
        return
    args = [exe, "-y", "-loglevel", "error"]
    for f in files:
        args += ["-i", str(f)]
    parts = []
    for i in range(len(files)):
        parts.append(f"[{i}:a]aresample=44100,apad=pad_dur=1[a{i}]")
    joined = "".join(f"[a{i}]" for i in range(len(files)))
    flt = ";".join(parts) + f";{joined}concat=n={len(files)}:v=0:a=1[out]"
    args += ["-filter_complex", flt, "-map", "[out]", str(OUT / f"{name}_ECOUTE.mp3")]
    subprocess.run(args, check=False)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()
    if args.list:
        for name, (text, sec, loop, _) in MOMENTS.items():
            print(f"{name:14} {sec or 'auto'} s {'boucle' if loop else ''}  {text}")
        return 0
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not key:
        print("ELEVENLABS_API_KEY absente : rien genere.")
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    names = args.only or list(MOMENTS)
    failures = 0
    for name in names:
        if name not in MOMENTS:
            print(f"moment inconnu : {name}")
            failures += 1
            continue
        text, sec, loop, influence = MOMENTS[name]
        made: list[Path] = []
        for n in range(1, VARIANTS + 1):
            path = OUT / f"{name}_v{n}.mp3"
            if path.exists() and not args.force:
                made.append(path)
                continue
            try:
                path.write_bytes(generate(key, text, sec, loop, influence))
                made.append(path)
                print(f"ok   {path.name}")
            except urllib.error.HTTPError as err:
                # Message de l'API sans la cle (la requete n'est jamais affichee).
                detail = err.read().decode("utf-8", "replace")[:300]
                print(f"ECHEC {path.name} : HTTP {err.code} {detail}")
                failures += 1
                if err.code in (401, 402, 429):
                    return 2
            except Exception as err:  # noqa: BLE001
                print(f"ECHEC {path.name} : {type(err).__name__}")
                failures += 1
        listening_file(name, made)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
