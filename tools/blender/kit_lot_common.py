# kit_lot_common.py : rendu de planche et synthese communs aux lots de l'agent Art permanent (planches 151b, 161 v2,
# 153b, 158b, liste v5). Proprietaire : art-blender-artist. Blender 5.3 headless.
# Reprend exactement la mecanique des lots precedents (model_vehicles_station.py) : une vignette par modele avec la
# silhouette de 5 studs, puis une vue « alignement » de tous les modeles cote a cote avec l'avatar.
import os
import bpy

import met_kit as K
import village_kit as V
import kit_sheet as S
import chalet_kit as C

U = V.U


def render_sheet(root, sc, built, mdir, prefix, sheet_name, line_label, cols_n=3, extra_alpha=None, glow=None,
                 res=(620, 460), samples=40, gap=2.0, line_dir=(0.45, 1.0, 0.62), line_zoom=1.15, tile_zoom=1.0,
                 after_materials=None):
    """Planche de controle : vignettes + alignement avec l'avatar. glow : {cle: (hex, emission)} pour l'apercu."""
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha=extra_alpha or {})
        for o in b["objs"]:
            k = o.name.split(".")[0].rsplit("_", 1)[-1]
            if glow and k in glow:
                hx, em = glow[k]
                o.data.materials[0] = V.simple_mat(f"M_{k}_glow", hx, 0.3, emit=em)
    if after_materials:
        after_materials(built)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, mdir, prefix, ref, res=res, samples=samples, zoom=tile_zoom)
    for o in ref:
        o.hide_render = True
    x, offs = 0.0, []
    for b in built:
        mn, mx = b["bbox"]
        offs.append((b, x - mn.x))
        x += (mx.x - mn.x) + gap
    tot = x - gap
    ymin = min(b["bbox"][0].y for b in built)
    ymax = max(b["bbox"][1].y for b in built)
    zmax = max(max(b["bbox"][1].z for b in built), 5.0)
    for b, dx in offs:
        for o in b["objs"]:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
            o.location.x += (dx - tot / 2) * U
    ppl = V.person(prev, -tot / 2 - 2.0, 0.0)
    tiles.append(C.shot(sc, (-tot / 2 - 3.2, ymin, 0), (tot / 2, ymax, zmax), os.path.join(mdir, f"{prefix}_line.png"),
                        label=line_label, res=res, samples=samples, direction=line_dir, lens=45, zoom=line_zoom))
    for b, dx in offs:
        for o in b["objs"]:
            o.location.x -= (dx - tot / 2) * U
    for o in ppl + ref:
        bpy.data.objects.remove(o)
    S.save_grid(tiles, cols_n, os.path.join(mdir, sheet_name))
    print(f"SHEET {sheet_name}", flush=True)
    return sheet_name


def summary_rows(models, role):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {role[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    rows += ["", f"Total : {sum(m['rr']['triangles'] for m in models)} triangles. Y = hauteur ; Z = profondeur (avant vers −Z)."]
    return rows
