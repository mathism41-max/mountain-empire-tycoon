#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
elevenlabs_gestes_sfx.py : bruitages des gestes de la « nouvelle boucle du debut » (tampon, skis, PC, pose de piste),
generes par l'API ElevenLabs (DEC-177). Candidats a ecouter par Mathis : rien n'est envoye sur Roblox ni branche.
Proprietaire : lead-luau-developer (outil).

- Meme methode que tools/audio/elevenlabs_sfx.py (coffres), dont ce script reprend les fonctions : cle lue dans la
  variable d'environnement ELEVENLABS_API_KEY, jamais ecrite, affichee ni journalisee.
- 3 variantes par son : assets/audio/candidats/gestes-elevenlabs/<son>_v<n>.mp3 + <son>_ECOUTE.mp3 (les 3 a la suite).
- Un fichier deja present n'est pas regenere (credits) ; --force pour refaire.
- L'API refuse une duree inferieure a 0,5 s : les sons tres courts sont demandes a 0,5 s (a recouper au branchement).

Usage (racine du depot) :
    py -3 -I tools/audio/elevenlabs_gestes_sfx.py --list
    py -3 -I tools/audio/elevenlabs_gestes_sfx.py
    py -3 -I tools/audio/elevenlabs_gestes_sfx.py --only stamp coins
"""
from __future__ import annotations

import argparse
import importlib.util
import os
import sys
import urllib.error
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "assets" / "audio" / "candidats" / "gestes-elevenlabs"
VARIANTS = 3

# Son -> (texte envoye, duree en s, influence du texte). Chaleureux, bois et montagne, satisfaisant, jamais agressif.
SOUNDS: dict[str, tuple[str, float, float]] = {
    "stamp": ("Single rubber stamp thumping firmly on a paper ticket on a wooden counter, warm satisfying thunk, dry, close", 0.5, 0.6),
    "coins": ("Small handful of coins dropped gently into a wooden tray, warm soft jingle, short, satisfying, not harsh", 0.8, 0.6),
    # Choix de Mathis du 17/12 : pas de pieces, un bruit de BILLETS pour le paiement.
    "bills": ("A few paper banknotes counted and flicked quickly then slapped on a wooden counter, crisp paper rustle, warm, satisfying, short, no coins", 0.8, 0.6),
    # Choix de Mathis du 17/12 (billets refuses : bruit de papier, plat) : un ding par client, un ka-ching pour les gros moments.
    "ding": ("Single small crystal clear bell ding, one pure clean high note, soft gentle attack, short decay, no melody, no reverb, pleasant, game ui", 0.5, 0.6),
    "kaching": ("Cartoon cash register ka-ching, drawer sliding open with a bright little bell ring, cheerful, short, clean, game ui", 0.9, 0.6),
    # Choix de Mathis du 17/12 : ding refuse ; un petit pop doux et rond (bulle) pour chaque client qui paie. 2 consignes.
    "popa": ("Single soft round bubble pop, warm low-mid pitch, gentle, cute, very short, no click, no high pitch, satisfying, game ui", 0.5, 0.6),
    "popb": ("One soft mellow mouth pop sound like a small cork or water droplet plop, warm, round, low pitched, cozy, very short", 0.5, 0.6),
    # Play du 17/12 : son de remise des skis refuse. Nouveau : skis en bois poses dans des mains gantees + clac franc. 2 consignes.
    "givea": ("Pair of wooden skis placed firmly into gloved hands, soft leather glove thud then one clean solid wooden clack, warm, close, satisfying, short, no paper, no rustle", 0.7, 0.6),
    "giveb": ("Two wooden skis knocked together once with a firm satisfying clack, caught by padded gloves, dry, warm, close, short, no rustle", 0.6, 0.6),
    "skis_take": ("Pair of skis lifted off a wooden ski rack, soft wooden clack and light slide, warm, close, short", 0.7, 0.6),
    "skis_give": ("Pair of skis handed over, light metallic tink of ski bindings followed by a tiny cheerful two note chime, warm, short", 1.2, 0.6),
    "pc_on": ("Old computer monitor powering on, soft gentle electric bzzt and tiny warm hum, cozy, short, not harsh", 0.8, 0.6),
    "map_pick": ("Very short soft muffled felt click, selecting a marker on a paper map, warm, gentle, ui", 0.5, 0.6),
    "pc_buy": ("Purchase confirmed, warm wooden knock with a soft bright bell ding, cozy, satisfying, short, game ui", 0.9, 0.6),
    "tree_fall": ("Small pine tree falling into deep soft snow, short branch rustle then soft muffled snow thump, gentle", 1.2, 0.6),
    "ribbon_cut": ("Scissors cutting a fabric ribbon, one crisp clean snip, close, dry, satisfying", 0.5, 0.6),
}


def coffres():
    spec = importlib.util.spec_from_file_location("elevenlabs_sfx", HERE / "elevenlabs_sfx.py")
    module = importlib.util.module_from_spec(spec)  # type: ignore[arg-type]
    spec.loader.exec_module(module)  # type: ignore[union-attr]
    return module


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()
    if args.list:
        for name, (text, sec, _) in SOUNDS.items():
            print(f"{name:11} {sec} s  {text}")
        return 0
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not key:
        print("ELEVENLABS_API_KEY absente : rien genere.")
        return 1
    base = coffres()
    base.OUT = OUT  # le fichier d'ecoute de chaque son va dans le dossier des gestes
    OUT.mkdir(parents=True, exist_ok=True)
    failures = 0
    made_now = 0
    for name in args.only or list(SOUNDS):
        if name not in SOUNDS:
            print(f"son inconnu : {name}")
            failures += 1
            continue
        text, sec, influence = SOUNDS[name]
        made: list[Path] = []
        for n in range(1, VARIANTS + 1):
            path = OUT / f"{name}_v{n}.mp3"
            if path.exists() and not args.force:
                made.append(path)
                continue
            try:
                path.write_bytes(base.generate(key, text, sec, False, influence))
                made.append(path)
                made_now += 1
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
        base.listening_file(name, made)
    print(f"{made_now} fichier(s) genere(s), {failures} echec(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
