"""Vérifie que les blocs recopiés dans tools/studio/BuildMountain.luau (outil Studio autonome, sans require) sont
identiques à leur source dans src/shared :
- bloc RELIEF : src/shared/Config/ValleyTemplate.luau (gabarit, relief d'une vallée et relief modelé relief-2) ;
- bloc FOREST : src/shared/Utilities/ForestRules.luau (placement des sapins, phase 3).
Et que le miroir Python de l'Art (tools/blender/massif_relief.py, maillage de la silhouette lointaine) porte les MÊMES
valeurs que le bloc RELIEF (gabarit, version du relief, formes modelées) et que la disposition du monde de
BuildMountain (marges, raccords, contreforts) : un miroir en retard donnerait une silhouette au-dessus du terrain.
Propriétaire : lead-luau-developer. Usage : py -I tools/studio/check_relief_sync.py (code 0 = tout est aligné).
Miroir proposé (avant que l'Art ne l'applique) : variable d'environnement MET_RELIEF_MIRROR = chemin du fichier."""
import os
import pathlib
import re
import sys
import types

ROOT = pathlib.Path(__file__).resolve().parents[2]
TOOL = ROOT / "tools/studio/BuildMountain.luau"
MIRROR = pathlib.Path(os.environ.get("MET_RELIEF_MIRROR") or ROOT / "tools/blender/massif_relief.py")
BLOCKS = [
    ("RELIEF", ROOT / "src/shared/Config/ValleyTemplate.luau"),
    ("FOREST", ROOT / "src/shared/Utilities/ForestRules.luau"),
]
# Clés du TEMPLATE comparées au miroir Python (mêmes noms des deux côtés ; Sculpt : toutes ses clés).
TEMPLATE_KEYS = [
    "BoundsMin", "BoundsMax", "Spawn", "Zones", "Profile", "ProfileFillet", "FlatMargin", "NoiseRamp", "NoiseAmplitude",
    "CrestLeftInner", "CrestRightInnerFront", "CrestRightInnerSlope", "CrestRightBlendFrom", "CrestRightBlendTo",
    "CrestHeightFront", "CrestHeightTop", "HeadwallHeight", "HeadwallRun", "SkirtDrop", "SkirtRun", "NoiseSeed",
]
# Constantes de disposition du monde (local NOM = valeur dans BuildMountain, même nom dans le miroir).
WORLD_KEYS = ["SCALE", "GROUND_Y", "RES", "MASSIF_HALF", "SIDE_MARGIN", "END_MARGIN", "BLEND", "SMAX_K", "WORLD_NOISE",
              "EDGE_BAND", "RIM_HEIGHT"]


def block(path: pathlib.Path, name: str) -> str:
    start, end = f"-- >>> {name}", f"-- <<< {name}"
    text = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    if text.count(start) != 1 or text.count(end) != 1:
        raise SystemExit(f"{path}: marqueurs {name} absents ou en double")
    begin = text.index(start)
    # La ligne de début porte un commentaire différent selon le fichier : on compare à partir de la ligne suivante.
    begin = text.index("\n", begin) + 1
    return text[begin : text.index(end)]


def luau_value(text: str, key: str) -> str:
    """Texte de la valeur de `key = ...` (première occurrence en début de ligne), jusqu'à la fin de l'expression."""
    match = re.search(rf"^\s*{key} = ", text, re.MULTILINE)
    if match is None:
        raise SystemExit(f"bloc RELIEF : clé {key} introuvable")
    depth, out = 0, []
    for char in text[match.end():]:
        if char in "({":
            depth += 1
        elif char in ")}":
            depth -= 1
        if depth == 0 and char in ",\n":
            break
        out.append(char)
    return "".join(out)


def luau_numbers(value: str) -> list:
    value = re.sub(r"--[^\n]*", " ", value)  # commentaires
    value = re.sub(r'"[^"]*"', " ", value)  # chaînes
    value = re.sub(r"[A-Za-z_][A-Za-z_0-9.]*", " ", value)  # identifiants (Vector2.new, kind, min...)
    return [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?", value)]


def py_numbers(value) -> list:
    if isinstance(value, dict):
        return [n for v in value.values() for n in py_numbers(v)]
    if isinstance(value, (list, tuple)):
        return [n for v in value for n in py_numbers(v)]
    if isinstance(value, (int, float)):
        return [float(value)]
    return []


def check_mirror(relief: str, tool_text: str) -> list:
    # Source relue à chaque fois (jamais le cache __pycache__ : un fichier modifié dans la même seconde y serait ignoré).
    namespace = {"__name__": "massif_relief_mirror"}
    exec(compile(MIRROR.read_text(encoding="utf-8"), str(MIRROR), "exec"), namespace)
    mirror = types.SimpleNamespace(**namespace)
    template = relief[: relief.index("local function reliefSmooth")]
    problems = []
    version = re.search(r'ReliefVersion = "([^"]+)"', template)
    if version is None or mirror.T.get("ReliefVersion") != version.group(1):
        problems.append(f"ReliefVersion : Luau {version.group(1) if version else '?'}, miroir {mirror.T.get('ReliefVersion')}")
    pairs = [(key, luau_numbers(luau_value(template, key)), py_numbers(mirror.T[key])) for key in TEMPLATE_KEYS]
    sculpt = template[template.index("Sculpt = {"):]
    for key, value in mirror.SC.items():
        if isinstance(value, str):
            text = re.search(r'"([^"]*)"', luau_value(sculpt, key))
            if text is None or text.group(1) != value:
                problems.append(f"Sculpt.{key} : Luau {text.group(1) if text else '?'}, miroir {value}")
            continue
        pairs.append((f"Sculpt.{key}", luau_numbers(luau_value(sculpt, key)), py_numbers(value)))
    for key in WORLD_KEYS:
        match = re.search(rf"^local {key} = (-?[\d.]+)", tool_text, re.MULTILINE)
        if match is None:
            problems.append(f"BuildMountain : constante {key} introuvable")
            continue
        pairs.append((key, [float(match.group(1))], py_numbers(getattr(mirror, key))))
    for key, luau, python in pairs:
        if len(luau) != len(python) or any(abs(a - b) > 1e-9 for a, b in zip(luau, python)):
            problems.append(f"{key} : Luau {luau}, miroir {python}")
    luau_keys = set(re.findall(r"^\t\t([A-Za-z]+) = ", sculpt, re.MULTILINE))
    missing = sorted(luau_keys - set(mirror.SC))
    if missing:
        problems.append(f"Sculpt : clés absentes du miroir {missing}")
    return problems


failed = False
for name, source in BLOCKS:
    reference = block(source, name)
    copy = block(TOOL, name)
    if reference != copy:
        print(f"ÉCART : le bloc {name} de BuildMountain.luau diffère de {source.relative_to(ROOT)} (recopier le bloc)")
        failed = True
    else:
        print(f"OK : bloc {name} identique ({reference.count(chr(10))} lignes)")

problems = check_mirror(block(BLOCKS[0][1], "RELIEF"), TOOL.read_text(encoding="utf-8").replace("\r\n", "\n"))
if problems:
    failed = True
    print(f"ÉCART : miroir Python {MIRROR} (Art : régénérer la silhouette après correction) :")
    for problem in problems:
        print(f"  - {problem}")
else:
    print(f"OK : miroir Python {MIRROR} aligné (gabarit, ReliefVersion, Sculpt, disposition du monde)")
sys.exit(1 if failed else 0)
