"""check_top_locals.py : compte les variables locales de PREMIER NIVEAU des modules Luau. Propriétaire : lead-luau-developer.

Pourquoi : Luau refuse de compiler un module dont la fonction principale garde plus de 200 locales vivantes
(« Out of local registers when trying to allocate ... : exceeded limit 200 », constaté sur BuildController le
2026-12-07 : le module ne se charge plus et entraîne les contrôleurs qui en dépendent). Ce contrôle compte chaque nom
déclaré par une instruction `local` (ou `local function`) écrite en colonne 0 (code formaté par StyLua : les locales
des blocs imbriqués sont indentées), y compris `local a, b = ...` (2 noms). Les temporaires du compilateur ne sont pas
comptés : d'où la marge (LIMIT = 180 au lieu de 200).

Usage : py -3 -I tools/code/check_top_locals.py [--all] [--limit N]
  Sans --all : n'affiche que les modules au-dessus de WARN (150). Code de sortie 1 si un module dépasse LIMIT.
Sans installation (bibliothèque standard seulement).
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCES = [ROOT / "src", ROOT / "tests", ROOT / "tools" / "studio"]
LIMIT = 180
WARN = 150

LOCAL_FUNCTION = re.compile(r"^local\s+function\s+[A-Za-z_]\w*")
LOCAL_DECL = re.compile(r"^local\s+(.*)$")


def split_top(text: str) -> list[str]:
    """Découpe aux virgules de profondeur 0 (types génériques, tables et parenthèses ignorés)."""
    parts, depth, current = [], 0, ""
    for ch in text:
        if ch in "{(<[":
            depth += 1
        elif ch in "})>]":
            depth = max(0, depth - 1)
        if ch == "," and depth == 0:
            parts.append(current)
            current = ""
        else:
            current += ch
    parts.append(current)
    return [p for p in parts if p.strip()]


def names_of(line: str) -> list[str]:
    if LOCAL_FUNCTION.match(line):
        return [line.split()[2].split("(")[0]]
    match = LOCAL_DECL.match(line)
    if not match:
        return []
    rest = match.group(1)
    # Partie avant le premier « = » de profondeur 0 (pas « == »).
    depth, cut = 0, len(rest)
    for index, ch in enumerate(rest):
        if ch in "{(<[":
            depth += 1
        elif ch in "})>]":
            depth = max(0, depth - 1)
        elif ch == "=" and depth == 0 and rest[index : index + 2] != "==" and rest[index - 1 : index] not in ("=", "~", "<", ">"):
            cut = index
            break
    names = []
    for part in split_top(rest[:cut]):
        name = part.split(":")[0].strip()
        if re.fullmatch(r"[A-Za-z_]\w*", name):
            names.append(name)
    return names


def count(path: pathlib.Path) -> tuple[int, int]:
    """(nombre de locales de premier niveau, ligne de la dernière)."""
    total, last = 0, 0
    in_long_comment = False
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if in_long_comment:
            if "]]" in line:
                in_long_comment = False
            continue
        if line.startswith("--[[") or line.startswith("--[=["):
            in_long_comment = "]]" not in line
            continue
        found = names_of(line)
        if found:
            total += len(found)
            last = number
    return total, last


def main(argv: list[str]) -> int:
    show_all = "--all" in argv
    limit = LIMIT
    if "--limit" in argv:
        limit = int(argv[argv.index("--limit") + 1])
    failures = 0
    files = sorted(p for base in SOURCES if base.exists() for p in base.rglob("*.luau"))
    for path in files:
        total, _ = count(path)
        if total > limit:
            failures += 1
            print(f"  TROP [{total} > {limit}] {path.relative_to(ROOT)}")
        elif show_all or total > WARN:
            print(f"  {total:4d}  {path.relative_to(ROOT)}")
    if failures:
        print(f"[top-locals] ECHEC : {failures} module(s) au-dessus de {limit} locales de premier niveau (limite Luau 200)")
        return 1
    print(f"[top-locals] OK : {len(files)} module(s), aucun au-dessus de {limit} locales de premier niveau")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
