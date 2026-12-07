# build_assets.py : construit, enregistre, exporte, VERIFIE et documente les assets du kit visuel.
# Proprietaire : art-blender-artist.
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/build_assets.py -- <racine_projet> [selection...] [--no-render]
#   selection : identifiants (ex. rental_l1 fir_m), lots (P1 a P9, V1) ou "all" (defaut : all).
# Pour chaque asset : assets/blender/<famille>/<id>.blend, assets/models/<famille>/<id>.fbx,
#   <id>_preview.png, <id>_FICHE.md, puis relecture du FBX dans une scene vide (triangles, dimensions).
# Sortie : une ligne "ASSET_REPORT {json}" par asset et assets/models/catalog.json (fusionne).
import bpy, sys, os, json, math, datetime

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
for mod in ("assets_p1", "assets_p2", "assets_p3", "assets_p4", "assets_p5", "assets_p6", "assets_p7", "assets_p8", "assets_p9", "assets_v1"):
    if os.path.exists(os.path.join(HERE, mod + ".py")):
        __import__(mod)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
flags = {a for a in argv[1:] if a.startswith("--")}
sel = [a for a in argv[1:] if not a.startswith("--")] or ["all"]
do_render = "--no-render" not in flags

ids = []
for s in sel:
    if s == "all":
        ids += list(K.REGISTRY)
    elif s in ("P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9", "V1"):
        ids += [k for k, v in K.REGISTRY.items() if v["lot"] == s]
    elif s in K.REGISTRY:
        ids.append(s)
    else:
        raise SystemExit("asset inconnu : " + s)
ids = list(dict.fromkeys(ids))

D = "Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)"
FAMILY_FIDELITY = {"nature": "Hull", "cliffs": D, "buildings": D, "lift": D, "equipment": D, "landmarks": D, "horizon": "(CanCollide false)", "pads": D, "characters": "(CanCollide false)"}

def measure(objs):
    mn, mx = K.world_bbox(objs)
    dims = mx - mn
    return {
        "triangles": sum(K.tri_count(o) for o in objs),
        "parts": {o.name: K.tri_count(o) for o in objs},
        "dims_m": [round(dims.x, 3), round(dims.y, 3), round(dims.z, 3)],
        "min": [round(mn.x, 3), round(mn.y, 3), round(mn.z, 3)],
        "max": [round(mx.x, 3), round(mx.y, 3), round(mx.z, 3)],
    }

def studs(v):
    return round(v / K.STUD, 2)

def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")

def write_fiche(info, res, paths):
    d = res["dims_m"]
    fid = FAMILY_FIDELITY.get(info["family"], "Box")
    L = []
    L.append(f"# Fiche d'import — {info['title']} (`{info['name']}`)\n")
    L.append(f"Lot **{info['lot']}** · famille `{info['family']}` · généré le {datetime.date.today().isoformat()} par "
             f"`tools/blender/build_assets.py` ({info['aid']}).\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{paths['blend_rel']}` |")
    L.append(f"| Export | `{paths['fbx_rel']}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(paths['png'])}` |")
    L.append(f"| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . {info['aid']}` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget {info['budget']}) — {'OK' if res['triangles'] <= info['budget'] else 'DÉPASSÉ'} |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (largeur X × profondeur Y × hauteur Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(studs(d[0]))} × {fr(studs(d[1]))} × {fr(studs(d[2]))} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(studs(d[0]))} × {fr(studs(d[2]))} × {fr(studs(d[1]))} studs** (tolérance ± 2 %) |")
    if info["footprint_studs"]:
        fx, fz = info["footprint_studs"]
        ok = studs(d[0]) <= fx + 0.05 and studs(d[1]) <= fz + 0.05
        L.append(f"| Emprise du jeu (`Config/Buildings`) | {fx} × {fz} studs — {'tient dans l’emprise' if ok else 'DÉBORDE de l’emprise (voir notes)'} |")
    L.append(f"| Origine | {info['origin']} ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |")
    L.append(f"| Maillages | {len(res['parts'])} objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |")
    L.append("")
    L.append("## Pièces (une MeshPart par matière)\n")
    L.append("| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |\n|---|---|---|---|---|---|")
    for pname, t in sorted(res["parts"].items()):
        key = pname.rsplit("_", 1)[1]
        hx, rbx, _, _, coll, use = K.PALETTE[key]
        if info["collide_all"] is not None:
            coll = info["collide_all"]
        L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {'oui' if coll else 'non'} | {use} |")
    L.append("")
    L.append("## Collisions\n")
    if info["collide_all"] is False:
        L.append("- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.")
    else:
        L.append(f"- Pièces solides : **CollisionFidelity = {fid}** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.")
    L.append("- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.")
    L.append("")
    L.append("## Import (Studio Director, DEC-025)\n")
    L.append("1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).")
    L.append("2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.")
    L.append("3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.")
    L.append("4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).")
    if info["notes"]:
        L.append("\n## Notes\n")
        for n in info["notes"]:
            L.append(f"- {n}")
    if res.get("meta"):
        L.append("\n## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)\n")
        for k, v in res["meta"].items():
            L.append(f"- `{k}` : {v}")
    with open(paths["fiche"], "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")

catalog_path = os.path.join(root, "assets", "models", "catalog.json")
catalog = {}
if os.path.exists(catalog_path):
    with open(catalog_path, encoding="utf-8") as f:
        catalog = json.load(f)

failures = 0
for aid in ids:
    info = K.REGISTRY[aid]
    fam = info["family"]
    blend = os.path.join(root, "assets", "blender", fam, aid + ".blend")
    fbx = os.path.join(root, "assets", "models", fam, aid + ".fbx")
    png = os.path.join(root, "assets", "models", fam, aid + "_preview.png")
    fiche = os.path.join(root, "assets", "models", fam, aid + "_FICHE.md")
    for p in (blend, fbx):
        os.makedirs(os.path.dirname(p), exist_ok=True)

    sc = K.reset_scene()
    a = K.Asset(info["name"])
    info["fn"](a)
    objs = a.build_objects()
    src = measure(objs)
    bpy.context.preferences.filepaths.save_version = 0  # pas de .blend1
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(
        filepath=fbx, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
        use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO",
    )
    if do_render:
        K.setup_render(sc)
        mn, mx = K.world_bbox(objs)
        size = max((mx - mn).length, 1.0)
        K.add_ground(sc, size * 30)
        K.frame_camera(sc, mn, mx)
        K.render_to(sc, png)

    # Relecture du FBX dans une scene vide
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    res = measure(back)
    res["fbx_bytes"] = os.path.getsize(fbx)
    res["meta"] = a.meta
    dims_ok = all(abs(x - y) <= max(0.01, 0.01 * abs(y)) for x, y in zip(res["dims_m"], src["dims_m"]))
    tris_ok = res["triangles"] == src["triangles"]
    ground_ok = res["min"][2] >= -0.005
    budget_ok = res["triangles"] <= info["budget"] and max(res["parts"].values()) <= 20000
    max_studs = max(res["dims_m"]) / K.STUD
    size_ok = max_studs <= 2048
    ok = dims_ok and tris_ok and ground_ok and budget_ok and size_ok
    failures += 0 if ok else 1
    rel = lambda p: os.path.relpath(p, root).replace("\\", "/")
    write_fiche(info, res, dict(blend_rel=rel(blend), fbx_rel=rel(fbx), png=png, fiche=fiche))
    catalog[aid] = {
        "name": info["name"], "title": info["title"], "lot": info["lot"], "family": fam,
        "triangles": res["triangles"], "budget": info["budget"], "parts": len(res["parts"]),
        "dims_m": res["dims_m"], "dims_studs": [studs(x) for x in res["dims_m"]],
        "fbx": rel(fbx), "blend": rel(blend), "fiche": rel(fiche),
        "preview": rel(png) if os.path.exists(png) else None, "check": "OK" if ok else "ECHEC",
    }
    print("ASSET_REPORT " + json.dumps({
        "id": aid, "ok": ok, "tris": res["triangles"], "budget": info["budget"], "parts": len(res["parts"]),
        "dims_m": res["dims_m"], "dims_studs": [studs(x) for x in res["dims_m"]], "min_z": res["min"][2],
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "max2048": size_ok},
        "fbx_kb": res["fbx_bytes"] // 1024,
    }), flush=True)

with open(catalog_path, "w", encoding="utf-8") as f:
    json.dump(dict(sorted(catalog.items(), key=lambda kv: (kv[1]["lot"], kv[1]["family"], kv[0]))), f, indent=1, ensure_ascii=False)
K.write_luau(os.path.join(HERE, "apply_palette_studio.luau"))

# Index lisible du catalogue (genere, ne pas editer a la main)
LOT_TXT = {"P1": "P1 — objets du prototype", "P2": "P2 — ambiance de station", "P3": "P3 — sommets, horizon, falaises (phase 3)",
           "P4": "P4 — idées de l'Art Bible §26, lot A, et compléments de piste (phase 3)",
           "P5": "P5 — refonte : plaques d'achat d'Émile, guidage et couvre-chefs du personnel (DEC-050, Art Bible §29)",
           "P6": "P6 — construction encadrée : plaque d'emplacement au plan d'Émile (DEC-051, Art Bible §29)",
           "P7": "P7 — cinématiques v2 : Émile, Marcel et le vieux siège du télésiège d'Émile (écarts E2 et E4)",
           "P8": "P8 — construction encadrée B6 : les 4 petits endroits (point photo, casiers, luge des enfants, vin chaud)",
           "P9": "P9 — PNJ modélisés : 4 archétypes de visiteurs (skieur, enfant, touriste, expert) et Léa à l'accueil",
           "V1": "V1 — paliers visuels (DEC-056) : versions 2 des petits endroits, du panneau d'accueil et du garage, garage v3, fanions v1 à v3"}
NL = chr(10)
rows = ["# Catalogue du kit visuel (généré par `tools/blender/build_assets.py`)" + NL,
        "Statut de tous les objets : **généré + exporté + FBX relu dans Blender** ; aucun n'est encore importé dans Studio (D7 : import manuel).",
        "Taille attendue dans Studio = X × Y (hauteur) × Z, en studs (1 stud = 0,28 m). Fiche détaillée : colonne « Fiche ». "
        "Après import : `tools/blender/apply_palette_studio.luau` (matières, couleurs, collisions)." + NL]
for lt in ("P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9", "V1"):
    items_l = [(k, v) for k, v in catalog.items() if v["lot"] == lt]
    if not items_l:
        continue
    rows.append(f"## {LOT_TXT[lt]} ({len(items_l)} objets)" + NL)
    rows.append("| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |" + NL + "|---|---|---|---|---|---|---|")
    for k, v in items_l:
        dx, dy, dz = v["dims_studs"]
        rows.append(f"| {v['title']} | `{v['name']}` | {v['triangles']} / {v['budget']} | {v['parts']} | "
                    f"{str(dx).replace('.', ',')} × {str(dz).replace('.', ',')} × {str(dy).replace('.', ',')} | "
                    f"[{os.path.basename(v['fiche'])}]({v['fiche'].replace('assets/models/', '')}) | {v['check']} |")
    rows.append("")
with open(os.path.join(root, "assets", "models", "CATALOGUE.md"), "w", encoding="utf-8") as f:
    f.write(NL.join(rows) + NL)
print(f"BUILD_DONE assets={len(ids)} echecs={failures}", flush=True)
