# catalog_v1.py : ajoute les modeles du lot V1-0 (assets/models/v1/*_parts.json, ecrits par village_kit.run_pipeline)
# a assets/models/catalog.json (lot « V10 ») et regenere assets/models/CATALOGUE.md (met_kit.write_catalogue).
# Proprietaire : art-blender-artist. A relancer apres chaque model_v1_*.py.
# Usage : blender --background --factory-startup --python tools/blender/catalog_v1.py -- <racine>
import sys, os, json, glob

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())

# fichier -> (titre, budget, fiche d'import, planche)
MODELS = {
    "school_1": ("École de ski, étape 1 : fondations, plancher, poteaux (chantier)", 3500, "school"),
    "school_2": ("École de ski, étape 2 : chalet, casiers à skis, drapeaux", 4000, "school"),
    "school_3": ("École de ski, étape 3 : toit, balcon, enseigne vierge, mât de rassemblement", 4000, "school"),
    "beginner_ground": ("Terrain des débutants : butte damée 100 × 150 studs, balisage vert, arches", 4000, "beginner"),
    "beginner_carpet": ("Tapis roulant des débutants (120 studs, galerie d'arceaux)", 2500, "beginner"),
    "altbar_1": ("Bar d'altitude, étape 1 : terrasse, comptoir, parasols repliés", 3000, "altbar"),
    "altbar_2": ("Bar d'altitude, étape 2 : chalet à guichet, poêle, braseros", 4500, "altbar"),
    "treehouse_1": ("Cabane dans les arbres, étape 1 : 3 sapins porteurs, plateforme, échelle de corde", 3500, "treehouse"),
    "treehouse_2": ("Cabane dans les arbres, étape 2 : cabane visitable, toit enneigé, lanterne, coffre", 3500, "treehouse"),
    "hotel_1": ("Hôtel, étape 1 : rez de pierre, perron, grue à tour (chantier)", 6500, "hotel"),
    "hotel_2": ("Hôtel, étape 2 : deux étages de bois, balcons, charpente apparente", 8000, "hotel"),
    "hotel_3": ("Hôtel, étape 3 : toit enneigé, porche, enseigne vierge, valises, terrasse", 9000, "hotel"),
    "school_l2_1": ("École niv. 2, annexe étape 1 : dalle damée, butte et 2e tapis, haies de neige, jardin des neiges", 4500, "school_l2"),
    "school_l2_2": ("École niv. 2, annexe étape 2 : club des moniteurs (chalet blanc et bleu, enseigne vierge éclairée)", 4000, "school_l2"),
    "hotel_l2_1": ("Hôtel niv. 2, annexe étape 1 : aile des suites (rez de pierre, 2 étages de bois à balcons, toit)", 9000, "hotel_l2"),
    "hotel_l2_2": ("Hôtel niv. 2, annexe étape 2 : verrière du spa et salon panoramique, bains nordiques", 4500, "hotel_l2"),
}

cat_path = os.path.join(root, "assets", "models", "catalog.json")
with open(cat_path, encoding="utf-8") as f:
    catalog = json.load(f)
for stem, (title, budget, slug) in MODELS.items():
    pj = os.path.join(root, "assets", "models", "v1", f"{stem}_parts.json")
    if not os.path.exists(pj):
        print("ABSENT", pj)
        continue
    with open(pj, encoding="utf-8") as f:
        d = json.load(f)
    fiches = sorted(glob.glob(os.path.join(root, "docs", "reports", f"import-v1-{slug.replace('_', '-')}-2*.md")))
    fiche = os.path.relpath(fiches[-1], os.path.join(root, "assets", "models")).replace("\\", "/") if fiches else ""
    sx, sy, sz = d["size_studio"]
    ok = d["triangles"] <= budget
    catalog["v1_" + stem] = {
        "name": d["name"], "title": title, "lot": "V10", "family": "v1", "triangles": d["triangles"], "budget": budget,
        "parts": len(d["parts"]), "dims_m": [round(sx * K.STUD, 3), round(sz * K.STUD, 3), round(sy * K.STUD, 3)],
        "dims_studs": [sx, sz, sy], "fbx": f"assets/models/v1/{stem}.fbx", "blend": f"assets/blender/v1/{slug if slug != 'beginner' else 'beginner'}.blend",
        "fiche": fiche, "preview": f"assets/models/v1/{slug}_sheet.png", "check": "OK" if ok else "ECHEC",
    }
    print("CATALOG", stem, d["name"], d["triangles"], budget, ok, flush=True)
with open(cat_path, "w", encoding="utf-8") as f:
    json.dump(dict(sorted(catalog.items(), key=lambda kv: (kv[1]["lot"], kv[1]["family"], kv[0]))), f, indent=1, ensure_ascii=False)
K.write_catalogue(root, catalog)
print("CATALOG_DONE", flush=True)
