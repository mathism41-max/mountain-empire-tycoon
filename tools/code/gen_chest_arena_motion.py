"""gen_chest_arena_motion.py : écrit src/shared/Config/ChestArenaMotion.luau à partir des mouvements des coffres de l'Art. Propriétaire : lead-luau-developer.

Source (lecture seule, propriétaire : art-blender-artist) : assets/animations/coffres/<Rareté>.json (DEC-133, fiche
docs/reports/import-arene-coffres-2026-12-10.md, « Mouvements des coffres »). Recopie fidèle des échantillons à 30 Hz
(t, px, py, pz, rx, ry, rz, lid), des durées et des événements de chaque clip (land, idle, open). Aucune valeur
inventée ; arrondi à 4 décimales. Une rareté dont les clips sont identiques à ceux d'une rareté déjà écrite devient un
alias (Limited = Divine aujourd'hui).

Usage : py -3 -I -X utf8 tools/code/gen_chest_arena_motion.py [--check]
  --check : n'écrit rien, code de sortie 1 si le fichier Luau diffère de ce que produiraient les JSON (blancs et
  virgules ignorés : après l'écriture, lancer `stylua src/shared/Config/ChestArenaMotion.luau`).
Sans installation (bibliothèque standard seulement). Sortie : fins de ligne Unix (stylua.toml).
"""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets" / "animations" / "coffres"
TARGET = ROOT / "src" / "shared" / "Config" / "ChestArenaMotion.luau"
RARITIES = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited"]
CLIPS = ["land", "idle", "open"]
COLUMNS = ["t", "px", "py", "pz", "rx", "ry", "rz", "lid"]


def num(value: float) -> str:
    text = f"{round(float(value), 4):.4f}".rstrip("0").rstrip(".")
    if text in ("-0", ""):
        text = "0"
    return text


def clip_text(clip: dict) -> str:
    if clip.get("sampleColumns") != COLUMNS:
        raise SystemExit(f"colonnes inattendues : {clip.get('sampleColumns')}")
    events = ", ".join(f"{e['name']} = {num(e['t'])}" for e in clip["events"])
    rows = ",\n\t\t\t".join("{ " + ", ".join(num(v) for v in row) + " }" for row in clip["samples"])
    loop = "true" if clip["loop"] else "false"
    return (
        f"clip({num(clip['duration'])}, {loop}, {{ {events} }}, {{\n\t\t\t{rows},\n\t\t}})"
    )


def build() -> str:
    out = []
    out.append("--!strict")
    out.append(
        "-- ChestArenaMotion (Config) : mouvements des 7 coffres de l'arène (land, idle en boucle, open) rejoués par"
        " client/ChestArena/ArenaMotion. Propriétaire : lead-luau-developer."
    )
    out.append(
        "-- FICHIER GÉNÉRÉ par tools/code/gen_chest_arena_motion.py depuis assets/animations/coffres/<Rareté>.json"
        " (art-blender-artist) :"
    )
    out.append("-- ne pas modifier à la main ; relancer le script (contrôle : --check).")
    out.append("-- Colonnes d'un échantillon : t (s), px, py, pz (studs, repère du pivot du coffre), rx, ry, rz (degrés),")
    out.append("-- lid (degrés autour de l'Attachment Hinge, 0 fermé, LidOpenDeg ouvert). Interpolation linéaire à 30 Hz.")
    out.append("")
    out.append("export type Clip = {")
    out.append("\tduration: number,")
    out.append("\tloop: boolean,")
    out.append("\tevents: { [string]: number },")
    out.append("\tsamples: { { number } },")
    out.append("}")
    out.append("export type RarityMotion = { land: Clip, idle: Clip, open: Clip }")
    out.append("")
    out.append("local function clip(duration: number, loop: boolean, events: { [string]: number }, samples: { { number } }): Clip")
    out.append("\tfor _, row in samples do")
    out.append("\t\ttable.freeze(row)")
    out.append("\tend")
    out.append(
        "\treturn table.freeze({ duration = duration, loop = loop, events = table.freeze(events),"
        " samples = table.freeze(samples) })"
    )
    out.append("end")
    out.append("")
    written: dict = {}
    names = {}
    for rarity in RARITIES:
        data = json.loads((SOURCE / f"{rarity}.json").read_text(encoding="utf-8"))
        clips = data["clips"]
        key = json.dumps({c: clips[c] for c in CLIPS}, sort_keys=True)
        local = rarity.upper()
        if key in written:
            names[rarity] = written[key]
            continue
        written[key] = local
        names[rarity] = local
        out.append(f"-- {data.get('rarityName', rarity)} (intensité {num(data.get('intensity', 0))})")
        out.append(f"local {local}: RarityMotion = table.freeze({{")
        for c in CLIPS:
            out.append(f"\t{c} = {clip_text(clips[c])},")
        out.append("})")
        out.append("")
    out.append("return table.freeze({")
    out.append("\tFps = 30,")
    out.append("\tLidOpenDeg = 105,")
    out.append("\tByRarity = table.freeze({")
    for rarity in RARITIES:
        out.append(f"\t\t{rarity} = {names[rarity]},")
    out.append("\t}) :: { [string]: RarityMotion },")
    out.append("})")
    out.append("")
    return "\n".join(out)


def main() -> int:
    text = build()
    if "--check" in sys.argv:
        current = TARGET.read_text(encoding="utf-8") if TARGET.exists() else ""
        # Le fichier écrit est ensuite formaté par StyLua : comparaison sans blancs ni virgules.
        if re.sub(r"[\s,]", "", current) != re.sub(r"[\s,]", "", text):
            print(f"DIFFÉRENT : {TARGET.relative_to(ROOT)} (relancer sans --check)")
            return 1
        print("identique")
        return 0
    TARGET.write_bytes(text.encode("utf-8"))
    print(f"écrit : {TARGET.relative_to(ROOT)} ({len(text)} caractères)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
