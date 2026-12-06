"""Vérifie que les blocs recopiés dans tools/studio/BuildMountain.luau (outil Studio autonome, sans require) sont
identiques à leur source dans src/shared :
- bloc RELIEF : src/shared/Config/ValleyTemplate.luau (gabarit et relief d'une vallée) ;
- bloc FOREST : src/shared/Utilities/ForestRules.luau (placement des sapins, phase 3).
Propriétaire : lead-luau-developer. Usage : py -I tools/studio/check_relief_sync.py (code 0 = identiques)."""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
TOOL = ROOT / "tools/studio/BuildMountain.luau"
BLOCKS = [
    ("RELIEF", ROOT / "src/shared/Config/ValleyTemplate.luau"),
    ("FOREST", ROOT / "src/shared/Utilities/ForestRules.luau"),
]


def block(path: pathlib.Path, name: str) -> str:
    start, end = f"-- >>> {name}", f"-- <<< {name}"
    text = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    if text.count(start) != 1 or text.count(end) != 1:
        raise SystemExit(f"{path}: marqueurs {name} absents ou en double")
    begin = text.index(start)
    # La ligne de début porte un commentaire différent selon le fichier : on compare à partir de la ligne suivante.
    begin = text.index("\n", begin) + 1
    return text[begin : text.index(end)]


failed = False
for name, source in BLOCKS:
    reference = block(source, name)
    copy = block(TOOL, name)
    if reference != copy:
        print(f"ÉCART : le bloc {name} de BuildMountain.luau diffère de {source.relative_to(ROOT)} (recopier le bloc)")
        failed = True
    else:
        print(f"OK : bloc {name} identique ({reference.count(chr(10))} lignes)")
sys.exit(1 if failed else 0)
