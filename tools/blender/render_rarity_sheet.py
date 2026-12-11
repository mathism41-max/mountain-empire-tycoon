# render_rarity_sheet.py : planche de controle des textures de rarete (DEC-149, DEC-154, DEC-148 A5), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Lit les FBX deja livres (skis, snowboard, luge, motoneige) et les images de
# tools/blender/rarity_skin_tex.py (assets/textures/rarity_skins.json) ; ne modifie aucun fichier du depot sauf la planche.
#   blender --background --factory-startup --python tools/blender/render_rarity_sheet.py -- <racine du depot> [sortie.jpg]
# Rendu EEVEE : apercu de matieres seulement. Les effets de rarete (liseré Highlight, particules, rubans) sont poses par
# le code dans Roblox : la rangee « effets » montre les images a plat, teintees comme le conseille la fiche.
# Les objets sont agrandis pour la lecture (echelle de la planche non respectee : voir la fiche pour les vraies tailles).
import json
import math
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
ROOT = os.path.abspath(argv[0])
OUT = argv[1] if len(argv) > 1 else os.path.join(ROOT, "docs", "reports", "textures-rarete-planche-2026-12-11.jpg")
MAN = json.load(open(os.path.join(ROOT, "assets", "textures", "rarity_skins.json"), encoding="utf-8"))
SK = MAN["skins"]

COLS = ["Rare", "Epic", "Legendary", "Mythic", "Divine", "NuitOr"]
COL_LABEL = {"Rare": "Rare", "Epic": "Épique", "Legendary": "Légendaire", "Mythic": "Mythique", "Divine": "Divin",
             "NuitOr": "A5 VIP « Nuit d'or »"}
COL_X = {c: 4.9 * i for i, c in enumerate(COLS)}
ROW_Y = {"skis": 0.0, "board": -3.9, "luge": -7.8, "snowmob": -11.7, "fx": -15.9}
# couleur de demonstration posee SOUS la zone couleur des Divins (dans le jeu : MeshPart.Color qui parcourt l'aurore)
DIVINE_TINT = {"skis": "A8E8D4", "board": "E9B6DC", "luge": "CDB8EE", "snowmob": "4FA8FF"}

PALETTE = {  # couleurs des pieces non texturees (fiches d'import d'origine)
    "Anchor": None, "Binding_Iron": ("2A2D33", 0.9, 0.45), "Binding_Leather": ("3E2C22", 0, 0.6),
    "Binding_Rubber": ("1E1B1A", 0, 0.8), "Binding_Steel": ("8E959C", 0.9, 0.35), "Engraving_SkiEngrave": None,
    "SkiSole": ("1E1B1A", 0, 0.5), "SkiWood": ("8A5A34", 0, 0.55), "Stripe_Red": ("B3262E", 0, 0.5),
    "BoardBase": ("1E1B1A", 0, 0.5), "Brass": ("B08D57", 1, 0.35), "Iron": ("2A2D33", 0.9, 0.45),
    "LeatherDark": ("3E2C22", 0, 0.6), "Light": ("FFB65C", 0, 0.5), "WoodLight": ("8A5A34", 0, 0.6),
    "Primary": ("C9A574", 0, 0.55), "Rope": ("9C8560", 0, 0.9), "Secondary": ("B3262E", 0, 0.9),
    "Glass": ("9FB4C4", 0, 0.1), "Red": ("B3262E", 0, 0.4), "Rubber": ("1E1B1A", 0, 0.85), "Steel": ("8E959C", 0.9, 0.35),
}
# cotes des skis (piece SkiWood, sans image) proposes par skin (couleur posee par le code, comme Stripe)
SKI_SIDES = {"Rare": ("8A5733", 0), "Epic": ("7C5340", 0), "Legendary": ("D2A245", 0.8), "Mythic": ("2A1810", 0),
             "Divine": ("EFE6D2", 0.2)}


def hexc(h, a=1.0):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    return (*lin, a)


def bsdf_of(mat):
    return next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def flat_mat(name, h, metal=0.0, rough=0.5, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = bsdf_of(m)
    b.inputs["Base Color"].default_value = hexc(h)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit > 0:
        b.inputs["Emission Color"].default_value = hexc(h)
        b.inputs["Emission Strength"].default_value = emit
    return m


IMG = {}


def img(rel, data=False):
    if rel not in IMG:
        im = bpy.data.images.load(os.path.join(ROOT, rel))
        if data:
            im.colorspace_settings.name = "Non-Color"
        IMG[rel] = im
    return IMG[rel]


def tex_mat(name, maps, tint=None, emit_hex=None, emit_strength=0.0, rough=0.5):
    """maps : {Color, Metal, Rough, Normal, Emissive} -> chemins. tint : couleur sous l'alpha (AlphaMode Overlay)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = bsdf_of(m)
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img(maps["Color"])
    if tint:
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        mx.inputs[6].default_value = hexc(tint)
        nt.links.new(t.outputs["Alpha"], mx.inputs[0])
        nt.links.new(t.outputs["Color"], mx.inputs[7])
        nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    else:
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
    if "Metal" in maps:
        tm = nt.nodes.new("ShaderNodeTexImage")
        tm.image = img(maps["Metal"], True)
        nt.links.new(tm.outputs["Color"], b.inputs["Metallic"])
    if "Rough" in maps:
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = img(maps["Rough"], True)
        nt.links.new(tr.outputs["Color"], b.inputs["Roughness"])
    if "Normal" in maps:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = img(maps["Normal"], True)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if "Emissive" in maps and emit_hex:
        te = nt.nodes.new("ShaderNodeTexImage")
        te.image = img(maps["Emissive"], True)
        nt.links.new(te.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit_strength
        # la teinte d'emission (EmissiveTint) multiplie le masque
        mul = nt.nodes.new("ShaderNodeMix")
        mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        mul.inputs[0].default_value = 1.0
        mul.inputs[7].default_value = hexc(emit_hex)
        nt.links.new(te.outputs["Color"], mul.inputs[6])
        nt.links.new(mul.outputs[2], b.inputs["Emission Color"])
    return m


def import_fbx(rel):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(ROOT, rel))
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def part_key(ob, model):
    return ob.name.split(".")[0][len(model) + 1:]


def place(objs, x, y, scale, rot_z=-70.0):
    import mathutils
    rot = mathutils.Matrix.Rotation(math.radians(rot_z), 4, "Z")
    for o in objs:
        o.matrix_world = mathutils.Matrix.Translation((x, y, 0)) @ rot @ mathutils.Matrix.Scale(scale, 4) @ o.matrix_world


def palette_mat(model, key, cache={}):
    p = PALETTE.get(key)
    if p is None:
        return None
    k = key
    if k not in cache:
        cache[k] = flat_mat("P_" + k, p[0], p[1], p[2], emit=2.0 if key == "Light" else 0.0)
    return cache[k]


def dress(objs, model, special):
    for o in objs:
        key = part_key(o, model)
        if key in ("Anchor", "Engraving_SkiEngrave"):
            o.hide_render = True
            continue
        m = special.get(key) or palette_mat(model, key)
        if m is None:
            o.hide_render = True
            continue
        o.data.materials.clear()
        o.data.materials.append(m)


def label(text, x, y, size=0.55, hexcol="2A2D33", z=0.02):
    cu = bpy.data.curves.new("T_" + text[:12], type="FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("T_" + text[:12], cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = (x, y, z)
    ob.rotation_euler = (math.radians(35), 0, 0)
    ob.data.materials.append(flat_mat("M_T", hexcol, 0, 0.9))
    return ob


# ------------------------------------------------------------------------------------------------ scene
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        sc.render.engine = eng
        break
    except TypeError:
        continue
sc.render.resolution_x, sc.render.resolution_y = 2600, 1750
sc.render.image_settings.file_format = "JPEG"
sc.render.image_settings.quality = 90
try:
    sc.eevee.taa_render_samples = 48
except Exception:
    pass
sc.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = hexc("C9CDD3")
bg.inputs["Strength"].default_value = 0.55
sc.world = world

ROWS = {
    "skis": ("assets/models/skis/skis_emile.fbx", "MET_Skis_Emile", 2.9, "SkiTop"),
    "board": ("assets/models/glisse/snowboard_a.fbx", "MET_Glisse_Snowboard_A", 2.7, "BoardTop"),
    "luge": ("assets/models/glisse/luge_a.fbx", "MET_Glisse_Luge_A", 2.9, "Primary"),
    "snowmob": ("assets/models/vehicles/snowmobile.fbx", "MET_Vehicle_Snowmobile", 1.2, "Red"),
}
ROW_LABEL = {"skis": "Skis en bois\n(MET_Skis_Emile)", "board": "Snowboard\n(MET_Glisse_Snowboard_A)",
             "luge": "Luge\n(MET_Glisse_Luge_A)", "snowmob": "Motoneige\n(MET_Vehicle_Snowmobile)",
             "fx": "Images d'effets\n(module RarityFx)"}
EMIT = {"Mythic": ("FF7A2A", 4.0)}

for row, (fbx, model, scale, target) in ROWS.items():
    for rar, entry in SK[row].items():
        files = entry[0] if isinstance(entry, list) else entry
        extra = entry[1] if isinstance(entry, list) and len(entry) > 1 else {}
        objs = import_fbx(fbx)
        tint = DIVINE_TINT[row] if rar == "Divine" else None
        if rar == "Mythic":
            eh, es = EMIT["Mythic"]
        elif rar == "Divine":
            eh, es = tint, 1.2
        elif rar == "Epic" and "Emissive" in files:
            eh, es = "C77DFF", 1.5
        else:
            eh, es = None, 0.0
        special = {target: tex_mat(f"S_{row}_{rar}", files, tint=tint, emit_hex=eh, emit_strength=es)}
        if row == "skis":
            st = extra
            stc = DIVINE_TINT["skis"] if st.get("cycle") else st["color"]
            special["Stripe_Red"] = flat_mat(f"St_{rar}", stc, 1.0 if st["material"] == "Metal" else 0.0, 0.3,
                                             emit=2.5 if st["material"] == "Neon" else 0.0)
            sc_, sm_ = SKI_SIDES[rar]
            special["SkiWood"] = flat_mat(f"Sd_{rar}", sc_, sm_, 0.45)
        else:
            for k, v in extra.items():
                colh = v[0]
                if rar == "Divine" and len(v) > 2:
                    colh = DIVINE_TINT[row]
                special[k] = flat_mat(f"X_{row}_{rar}_{k}", colh, 1.0 if v[1] == "Metal" else 0.0, 0.3,
                                      emit=2.5 if v[1] == "Neon" else 0.0)
        dress(objs, model, special)
        place(objs, COL_X[rar], ROW_Y[row], scale)

# ---- rangee des effets : images a plat sur un panneau sombre, teintees comme conseille dans la fiche
FX = [("Rare", "assets/textures/fx/MET_FX_FrostLace.png", "8FD3FF", (3.6, 0.9), 0.0, "Filet de givre"),
      ("Epic", "assets/textures/fx/MET_FX_WispRibbon.png", "B98AE6", (3.6, 0.9), 0.55, "Rubans de volutes"),
      ("Epic", "assets/textures/fx/MET_FX_VioletWisp.png", "C79BFF", (1.1, 1.1), -0.75, "Volute"),
      ("Legendary", "assets/textures/fx/MET_FX_CompanionHalo.png", "FFD86B", (1.6, 1.6), 0.0, "Halo (compagnon)"),
      ("Mythic", "assets/textures/fx/MET_FX_LavaCracks.png", "FFFFFF", (3.6, 1.8), 0.0, "Fissures de lave"),
      ("Divine", "assets/textures/fx/MET_FX_CompanionHalo.png", "CDB8EE", (1.6, 1.6), 0.0, "Halo (compagnon)"),
      ("NuitOr", "assets/textures/fx/MET_FX_GoldTrail.png", "FFFFFF", (3.6, 0.9), 0.0, "Traînée dorée")]
panel = bpy.data.meshes.new("Panel")
panel.from_pydata([(-3.0, -2.0, 0), (27.0, -2.0, 0), (27.0, 1.6, 0), (-3.0, 1.6, 0)], [], [(0, 1, 2, 3)])
po = bpy.data.objects.new("Panel", panel)
sc.collection.objects.link(po)
po.location = (0, ROW_Y["fx"], 0.0)
po.data.materials.append(flat_mat("M_Panel", "141A2A", 0, 0.9))
for col, rel, tint, (w, h), dy, txt in FX:
    me = bpy.data.meshes.new("FX")
    me.from_pydata([(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)], [], [(0, 1, 2, 3)])
    uvl = me.uv_layers.new()
    for i, uv in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uvl.data[i].uv = uv
    ob = bpy.data.objects.new("FX", me)
    sc.collection.objects.link(ob)
    ob.location = (COL_X[col], ROW_Y["fx"] + dy, 0.01)
    m = bpy.data.materials.new("FXM")
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(n)
    outn = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img(rel)
    em = nt.nodes.new("ShaderNodeEmission")
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    mul.inputs[7].default_value = hexc(tint)
    nt.links.new(t.outputs["Color"], mul.inputs[6])
    nt.links.new(mul.outputs[2], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.6
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(t.outputs["Alpha"], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], outn.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    ob.data.materials.append(m)
FX_LABEL = {"Rare": "Filet de givre (Beam)", "Epic": "Volutes : ruban (Beam) et particule", "Legendary": "Halo de compagnon",
            "Mythic": "Fissures de lave (défile)", "Divine": "Halo de compagnon", "NuitOr": "Traînée dorée (Trail)"}
for c, t in FX_LABEL.items():
    label(t, COL_X[c], ROW_Y["fx"] - 1.75, size=0.26, hexcol="E8ECF4", z=0.02)

# ---- sol, titres
floor = bpy.data.meshes.new("Floor")
floor.from_pydata([(-6.5, -13.7, -0.001), (27.5, -13.7, -0.001), (27.5, 2.5, -0.001), (-6.5, 2.5, -0.001)], [], [(0, 1, 2, 3)])
fo = bpy.data.objects.new("Floor", floor)
sc.collection.objects.link(fo)
fo.data.materials.append(flat_mat("M_Floor", "9EA4AE", 0, 0.8))
for c in COLS:
    label(COL_LABEL[c], COL_X[c], 1.9, size=0.5 if c != "NuitOr" else 0.42)
for r, txt in ROW_LABEL.items():
    label(txt, -4.2, ROW_Y[r] + 0.2, size=0.34, hexcol="2A2D33" if r != "fx" else "2A2D33")
label("Textures de rareté (DEC-149, DEC-154, DEC-156, A5) — planche de contrôle, rendu Blender EEVEE, 2026-12-11. "
      "Divins : couleur de démonstration sous la zone couleur (dans le jeu, MeshPart.Color parcourt l'aurore).",
      11.0, -18.7, size=0.3, hexcol="2A2D33")
label("Cases vides = pas de skin à cette rareté (DEC-154, DEC-156). Objets agrandis pour la lecture (échelle non respectée). "
      "Liseré, particules et rubans : posés par le code (RarityFx), non montrés ici.", 11.0, -19.3, size=0.3, hexcol="2A2D33")

sun = bpy.data.lights.new("Sun", "SUN")
sun.energy = 2.2
sun.angle = math.radians(8)
so = bpy.data.objects.new("Sun", sun)
sc.collection.objects.link(so)
so.rotation_euler = (math.radians(40), math.radians(-25), math.radians(30))
for (x, y, e) in [(4, 4, 250), (20, 4, 250), (12, -9, 200)]:
    al = bpy.data.lights.new("A", "AREA")
    al.energy = e
    al.size = 8
    ao = bpy.data.objects.new("A", al)
    sc.collection.objects.link(ao)
    ao.location = (x, y, 9)

cam = bpy.data.cameras.new("Cam")
cam.type = "ORTHO"
cam.ortho_scale = 35.0
co = bpy.data.objects.new("Cam", cam)
sc.collection.objects.link(co)
co.rotation_euler = (math.radians(35), 0, 0)
co.location = (11.0, -9.6 - 30 * math.sin(math.radians(35)), 30 * math.cos(math.radians(35)))
sc.camera = co
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("SHEET", OUT, flush=True)
