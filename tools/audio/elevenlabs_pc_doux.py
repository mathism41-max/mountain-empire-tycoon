#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""elevenlabs_pc_doux.py : allumage du PC refait plus doux (DEC-196), 3 essais courts a ecouter. Cle lue dans
ELEVENLABS_API_KEY, jamais affichee. Rien ne part sur Roblox. Sorties : candidats/ambiances-elevenlabs/pc_doux_<A|B|C>.mp3
Proprietaire : lead-luau-developer (outil)."""
import json, os, sys, urllib.error, urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "candidats" / "ambiances-elevenlabs"
SOUNDS = {
    "A": "Soft rounded button click then a warm gentle two-note rising wooden marimba chime, cozy, clean, quiet",
    "B": "Soft low felt pop then a smooth warm rising hum that blooms and fades, cozy friendly startup, clean and round",
    "C": "Gentle soft click then one warm mellow glowing chime note like a kalimba, cozy cabin, clean, short tail",
}
for name, text in SOUNDS.items():
    body = json.dumps({"text": text, "duration_seconds": 1.2, "prompt_influence": 0.6}).encode()
    req = urllib.request.Request("https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128", body,
                                 {"xi-api-key": os.environ["ELEVENLABS_API_KEY"], "Content-Type": "application/json"})
    try:
        data = urllib.request.urlopen(req, timeout=90).read()
    except urllib.error.HTTPError as error:
        sys.exit(f"{name}: HTTP {error.code}")
    (OUT / f"pc_doux_{name}.mp3").write_bytes(data)
    print(name, len(data))
