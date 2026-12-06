"""Vérifie que le bloc RELIEF de tools/studio/BuildMountain.luau est identique à celui de
src/shared/Config/ValleyTemplate.luau (l'outil Studio est autonome et recopie le gabarit).
Propriétaire : lead-luau-developer. Usage : py -I tools/studio/check_relief_sync.py (code 0 = identiques)."""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
START, END = "-- >>> RELIEF", "-- <<< RELIEF"


def block(path: pathlib.Path) -> str:
    text = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    if text.count(START) != 1 or text.count(END) != 1:
        raise SystemExit(f"{path}: marqueurs RELIEF absents ou en double")
    begin = text.index(START)
    # La ligne de début porte un commentaire différent selon le fichier : on compare à partir de la ligne suivante.
    begin = text.index("\n", begin) + 1
    return text[begin : text.index(END)]


template = block(ROOT / "src/shared/Config/ValleyTemplate.luau")
tool = block(ROOT / "tools/studio/BuildMountain.luau")
if template != tool:
    print("ÉCART : le bloc RELIEF de BuildMountain.luau diffère de Config/ValleyTemplate.luau (recopier le bloc)")
    sys.exit(1)
print(f"OK : bloc RELIEF identique ({template.count(chr(10))} lignes)")
