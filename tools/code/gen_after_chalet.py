"""gen_after_chalet.py : écrit src/shared/Config/AfterChaletModels.luau à partir des contrats de l'Art. Propriétaire : lead-luau-developer.

Sources (lecture seule, propriétaire : art-blender-artist) :
- assets/models/chalet_refuge/refuge_styles.json (chalet 2 « Refuge de la forêt », DEC-092)
- assets/models/chalet_lac/lac_styles.json (chalet 3 « Chalet du lac gelé », DEC-092)

Le module Luau produit est une recopie fidèle (aucune valeur inventée) : morceaux dans l'ordre d'achat, boîte commune,
chantier, styles extérieurs (palette, habillage, toit soulevé, morceaux cachés) et intérieurs (meubles du kit, repère
du pivot en studs Roblox, rotY en degrés, recolorations). Couleurs hexadécimales -> Color3.fromHex.

Usage : py -3 -I -X utf8 tools/code/gen_after_chalet.py [--check]
  --check : n'écrit rien, code de sortie 1 si le fichier Luau diffère de ce que produiraient les JSON (contrôle K1).
Sans installation (bibliothèque standard seulement). Sortie : fins de ligne Unix (stylua.toml).
"""

import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCES = [
    ("Refuge", ROOT / "assets" / "models" / "chalet_refuge" / "refuge_styles.json"),
    ("Lake", ROOT / "assets" / "models" / "chalet_lac" / "lac_styles.json"),
]
TARGET = ROOT / "src" / "shared" / "Config" / "AfterChaletModels.luau"

HEADER = """--!strict
-- AfterChaletModels (Config) : contrats de l'Art des chalets 2 et 3 (DEC-092) : morceaux, boîte, chantier, styles extérieurs et intérieurs. Propriétaire : lead-luau-developer.
--
-- FICHIER GÉNÉRÉ par tools/code/gen_after_chalet.py (ne pas modifier à la main : relancer le script ; `--check`
-- vérifie que ce fichier = les JSON). Sources : assets/models/chalet_refuge/refuge_styles.json et
-- assets/models/chalet_lac/lac_styles.json (art-blender-artist), fiches docs/reports/import-refuge-foret-2026-12-09.md
-- et import-lac-gele-2026-12-09.md.
-- Repère : celui du pivot commun du chalet (studs Roblox, façade vers -Z) ; tous les morceaux et habillages se posent
-- au MÊME CFrame (repère `_Anchor`). Meubles : `pos` dans ce repère, `rotY` en degrés autour de Y.
-- Palette : la 1re règle dont `match` est trouvé (recherche simple) dans « nom de la MeshPart .. "_" » s'applique
-- (Utilities/AfterChaletRules.PaletteRule). `tint` : SurfaceAppearance.Color d'une pièce texturée (Part.Color
-- sinon) ; `color` : Part.Color ; `maps` : images de la SurfaceAppearance d'une autre clé avant la teinte ; `hide` :
-- pièce invisible, sans collision. Recoloration d'un meuble : clé (fin du nom de la MeshPart) -> couleur.
-- Placement dans la vallée, prix, sauvegarde : Config/AfterChalet, Config/EconomyAfterChalet, Utilities/AfterChaletRules.

export type PaletteRule = { match: string, tint: Color3?, color: Color3?, maps: string?, hide: boolean? }

export type ExteriorStyle = {
\tid: string,
\tname: string,
\tfree: boolean,
\toverlay: string?, -- habillage posé au même CFrame (nil : aucun)
\troofLift: number, -- studs : `liftModel` soulevé d'autant
\tliftModel: string?,
\thidePieces: { string }, -- morceaux non posés avec ce style
\tpalette: { PaletteRule },
}

export type InteriorItem = { asset: string, pos: Vector3, rotY: number, recolor: { [string]: Color3 } }

export type InteriorStyle = {
\tid: string,
\tname: string,
\tfree: boolean,
\tpalette: { PaletteRule }, -- appliquée aux morceaux posés (plancher)
\titems: { InteriorItem },
}

export type ChaletModels = {
\tid: string,
\tpieces: { string }, -- ordre d'achat (morceau n = pieces[n])
\ttrailPost: string?, -- poteau du sentier rapide (modèle autonome, posé à un repère)
\tboxMin: Vector3, -- boîte commune (studs, repère du pivot)
\tboxMax: Vector3,
\tscaffold: string, -- échafaudage du chantier (repères Scaffold_*)
\tpiles: { string }, -- tas du chantier (repères Piles_1, Piles_2...)
\tremoveAtPiece: number, -- chantier retiré à l'achat de ce morceau
\texterior: { ExteriorStyle },
\tinterior: { InteriorStyle },
}

"""

FOOTER = """
local function deepFreeze(value: any)
\tif typeof(value) == "table" and not table.isfrozen(value) then
\t\tfor _, child in value do
\t\t\tdeepFreeze(child)
\t\tend
\t\ttable.freeze(value)
\tend
end

local Models: { [string]: ChaletModels } = {
\tRefuge = REFUGE,
\tLake = LAKE,
}
deepFreeze(Models)

return Models
"""


def num(value):
    v = float(value)
    if v == int(v):
        return str(int(v))
    return repr(round(v, 4))


def color(hexa):
    return f'Color3.fromHex("{hexa.upper()}")'


def string(text):
    return json.dumps(text, ensure_ascii=False)


def palette(rules, indent):
    if not rules:
        return "{}"
    pad = "\t" * indent
    lines = ["{"]
    for rule in rules:
        fields = [f"match = {string(rule['match'])}"]
        if "tint" in rule:
            fields.append(f"tint = {color(rule['tint'])}")
        if "color" in rule:
            fields.append(f"color = {color(rule['color'])}")
        if "maps" in rule:
            fields.append(f"maps = {string(rule['maps'])}")
        if rule.get("hide"):
            fields.append("hide = true")
        lines.append(f"{pad}\t{{ {', '.join(fields)} }},")
    lines.append(f"{pad}}}")
    return "\n".join(lines)


def item(entry, indent):
    pad = "\t" * indent
    pos = entry["pos"]
    recolor = entry.get("recolor") or {}
    if recolor:
        inner = [f"{k} = {color(v)}" for k, v in sorted(recolor.items())]
        one_line = "{ " + ", ".join(inner) + " }"
        if len(pad) * 4 + 4 + len("recolor = ") + len(one_line) + 1 <= 120:
            rec = one_line
        else:
            rec = "{\n" + "".join(f"{pad}\t\t{x},\n" for x in inner) + f"{pad}\t}}"
    else:
        rec = "{}"
    return (
        f"{pad}{{\n"
        f"{pad}\tasset = {string(entry['asset'])},\n"
        f"{pad}\tpos = Vector3.new({num(pos[0])}, {num(pos[1])}, {num(pos[2])}),\n"
        f"{pad}\trotY = {num(entry.get('rotY', 0))},\n"
        f"{pad}\trecolor = {rec},\n"
        f"{pad}}},"
    )


def chalet(var, chalet_id, data):
    pieces = data["pieces"]
    box = data["box_studs"]
    site = data["site"]
    trail = data.get("trailPost")
    if trail is None and pieces and pieces[-1] == "MET_Chalet_TrailPost":
        trail = "MET_Chalet_TrailPost"
    lo = [min(box["min"][i], box["max"][i]) for i in range(3)]
    hi = [max(box["min"][i], box["max"][i]) for i in range(3)]
    out = [f"local {var}: ChaletModels = {{"]
    out.append(f"\tid = {string(chalet_id)},")
    out.append("\tpieces = {")
    for p in pieces:
        out.append(f"\t\t{string(p)},")
    out.append("\t},")
    out.append(f"\ttrailPost = {string(trail) if trail else 'nil'},")
    out.append(f"\tboxMin = Vector3.new({num(lo[0])}, {num(lo[1])}, {num(lo[2])}),")
    out.append(f"\tboxMax = Vector3.new({num(hi[0])}, {num(hi[1])}, {num(hi[2])}),")
    out.append(f"\tscaffold = {string(site['scaffold'])},")
    out.append("\tpiles = { " + ", ".join(string(p) for p in site["piles"]) + " },")
    out.append(f"\tremoveAtPiece = {int(site['removeAtPiece'])},")
    out.append("\texterior = {")
    for style in data["exterior"]:
        out.append("\t\t{")
        out.append(f"\t\t\tid = {string(style['id'])},")
        out.append(f"\t\t\tname = {string(style['name'])},")
        out.append(f"\t\t\tfree = {'true' if style['free'] else 'false'},")
        overlay = style.get("overlay")
        out.append(f"\t\t\toverlay = {string(overlay) if overlay else 'nil'},")
        out.append(f"\t\t\troofLift = {num(style.get('roofLift', 0))},")
        lift = style.get("liftModel")
        out.append(f"\t\t\tliftModel = {string(lift) if lift else 'nil'},")
        hidden = style.get("hidePieces") or []
        out.append("\t\t\thidePieces = { " + ", ".join(string(h) for h in hidden) + " }," if hidden else "\t\t\thidePieces = {},")
        out.append(f"\t\t\tpalette = {palette(style.get('palette') or [], 3)},")
        out.append("\t\t},")
    out.append("\t},")
    out.append("\tinterior = {")
    for style in data["interior"]:
        out.append("\t\t{")
        out.append(f"\t\t\tid = {string(style['id'])},")
        out.append(f"\t\t\tname = {string(style['name'])},")
        out.append(f"\t\t\tfree = {'true' if style['free'] else 'false'},")
        out.append(f"\t\t\tpalette = {palette(style.get('palette') or [], 3)},")
        out.append("\t\t\titems = {")
        for entry in style["items"]:
            out.append(item(entry, 4))
        out.append("\t\t\t},")
        out.append("\t\t},")
    out.append("\t},")
    out.append("}")
    return "\n".join(out) + "\n"


def render():
    parts = [HEADER]
    for chalet_id, path in SOURCES:
        data = json.loads(path.read_text(encoding="utf-8"))
        if data.get("chalet") != chalet_id:
            raise SystemExit(f"{path} : chalet {data.get('chalet')!r}, attendu {chalet_id!r}")
        parts.append(chalet(chalet_id.upper(), chalet_id, data))
        parts.append("\n")
    text = "".join(parts).rstrip("\n") + "\n" + FOOTER
    return text


def main():
    text = render()
    if "--check" in sys.argv[1:]:
        current = TARGET.read_text(encoding="utf-8").replace("\r\n", "\n") if TARGET.exists() else ""
        if current != text:
            print(f"[after-chalet] {TARGET.relative_to(ROOT)} diffère des JSON : relancer sans --check")
            return 1
        print("[after-chalet] OK : AfterChaletModels.luau = refuge_styles.json + lac_styles.json")
        return 0
    TARGET.write_bytes(text.encode("utf-8"))
    print(f"[after-chalet] écrit {TARGET.relative_to(ROOT)} ({len(text)} octets)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
