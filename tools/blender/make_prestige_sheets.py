# make_prestige_sheets.py : PLANCHES COMPARATIVES DE PRESTIGE PAR CATEGORIE (DEC-097, Art Bible §55).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/make_prestige_sheets.py -- <racine>
# Produit : assets/models/catalog/prestige_<categorie>.png (6 planches), assets/models/catalog/prestige_scores.json
#   et imprime le tableau Markdown des notes (recopie dans l'Art Bible §55.4).
# Chaque objet DEJA produit (Commun, Rare, Epique, Legendaire) est rendu sous le meme angle, trie par rarete, avec sa
# note S/D/L/P/M/Son et son total ; « SOUS LE PALIER » si le total ou un minimum de sa rarete n'est pas atteint.
# Les objets non modelises (recolorations) montrent leur base ; les effets montrent leur image de particule.
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
U = V.U
OUT = os.path.join(root, "assets", "models", "catalog")
for k, v in {"Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or"), "GoldLight": ("FFD27A", "Neon", 0.3, 0.0, False, "or lumineux"),
             "Fresco": ("FFFFFF", "Plaster", 0.9, 0.0, False, "fresque")}.items():
    K.PALETTE.setdefault(k, v)

# --- grille (§55) : bornes du total et minimums par rarete --------------------------------------------------------
ORDER = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Divine"]
FR = {"Common": "Commun", "Rare": "Rare", "Epic": "Épique", "Legendary": "Légendaire", "Mythic": "Mythique", "Divine": "Divine"}
BAND = {"Common": (1, 3), "Rare": (4, 6), "Epic": (8, 10), "Legendary": (12, 14), "Mythic": (15, 17), "Divine": (18, 22)}
AX = ("S", "D", "L", "P", "M", "Son")


def check(rar, sc, cat):
    s = dict(zip(AX, sc))
    lo, hi = BAND[rar]
    tot = sum(sc)
    why = []
    if tot < lo:
        why.append(f"total {tot} < {lo}")
    if tot > hi:
        why.append(f"total {tot} > {hi}")
    if rar in ("Common", "Rare", "Epic") and s["M"] > 0:
        why.append("mouvement réservé à Légendaire+")
    if rar == "Rare" and cat != "Effect" and s["D"] < 2:
        why.append("D < 2")
    if rar == "Epic" and cat != "Effect" and s["D"] < 3:
        why.append("D < 3")
    if rar == "Epic" and max(s["L"], s["P"]) < 2 and cat != "Outfit":
        why.append("ni lumière ni particules ≥ 2")
    if rar == "Legendary":
        if cat != "Effect" and s["D"] < 4:
            why.append("pas d'or (D < 4)")
        if s["M"] < 1:
            why.append("aucun mouvement")
        if max(s["L"], s["P"]) < 2:
            why.append("lumière et particules < 2")
    return why


# --- catalogue produit : (categorie, rarete, id, note S/D/L/P/M/Son, rendu) -------------------------------------
M_ = "assets/models/"
SKI = M_ + "skis/skis_emile.fbx"


def skis(img, extra=(), stripe=None):
    return ("skis", img, extra, stripe)


ITEMS = [
    # Decor
    ("Decor", "Common", "BenchBirch", (0, 1, 0, 0, 0, 0), ("fbx", [M_ + "decor/bench.fbx"], {"tint": {"WoodLight": "D9C29A"}})),
    ("Decor", "Common", "LampLantern", (1, 1, 1, 0, 0, 0), ("fbx", [M_ + "kit_street/lamp_low.fbx"], {})),
    ("Decor", "Common", "FirRibbon", (0, 2, 0, 0, 0, 0), ("fbx", [M_ + "catalog/decor_firsmall_ribbon.fbx"], {})),
    ("Decor", "Common", "SnowmanScarf", (1, 2, 0, 0, 0, 0), ("fbx", [M_ + "catalog/decor_snowman_knit.fbx"], {})),
    ("Decor", "Rare", "BenchCastIron", (1, 3, 0, 0, 0, 0), ("fbx", [M_ + "kit_street/bench_cast.fbx"], {})),
    ("Decor", "Rare", "LampDouble", (2, 2, 2, 0, 0, 0), ("fbx", [M_ + "kit_street/lamp_double.fbx"], {})),
    ("Decor", "Epic", "DeckchairPlaid", (2, 3, 0, 0, 0, 0), ("fbx", [M_ + "catalog/decor_deckchair_plaid.fbx"], {})),
    ("Decor", "Legendary", "FirGoldStar", (3, 4, 3, 2, 2, 0),
     ("fbx", [M_ + "vegetation/fir_l.fbx", M_ + "catalog/decor_firgoldstar.fbx"], {})),
    ("Decor", "Legendary", "LampCrown", (3, 4, 3, 2, 1, 0), ("fbx", [M_ + "decor/lamp.fbx", M_ + "catalog/decor_lampcrown.fbx"], {})),
    # Facade
    ("Facade", "Common", "RentalShutRed", (0, 1, 0, 0, 0, 0), ("fbx", [M_ + "buildings/rental_l1_v3.fbx"], {"note": "base (recoloration)"})),
    ("Facade", "Common", "CafeAwnStripe", (1, 1, 0, 0, 0, 0), ("fbx", [M_ + "buildings/cafe_l1.fbx"], {"note": "base (réemploi d'auvent)"})),
    ("Facade", "Common", "ShopShutBlue", (0, 1, 0, 0, 0, 0), ("fbx", [M_ + "village/shop.fbx"], {"note": "base (recoloration)"})),
    ("Facade", "Rare", "RentalCarved", (1, 3, 0, 0, 0, 0), ("fbx", [M_ + "kit_interior/railing_carved_8.fbx"], {"note": "pièce du kit"})),
    ("Facade", "Rare", "InnFlowerBox", (1, 2, 0, 0, 0, 0),
     ("fbx", [M_ + "catalog/facade_curtains_a.fbx", M_ + "kit_street/planter_long.fbx"], {"offset": {1: (0, 1.2, 0)}})),
    ("Facade", "Epic", "CafeAlpine", (2, 3, 0, 0, 0, 0), ("fbx", [M_ + "buildings/cafe_l1.fbx", M_ + "catalog/facade_cafealpine_l1.fbx"], {})),
    ("Facade", "Epic", "GroomerHangar", (2, 3, 2, 0, 0, 0),
     ("fbx", [M_ + "buildings/groomer_garage.fbx", M_ + "catalog/facade_groomerhangar.fbx"], {})),
    ("Facade", "Legendary", "RestoChalet", (3, 4, 3, 2, 2, 0),
     ("fbx", [M_ + "village/resto_1.fbx", M_ + "catalog/facade_restochalet.fbx"], {"fresco": True})),
    ("Facade", "Legendary", "InnGoldSign", (3, 4, 3, 2, 2, 0),
     ("fbx", [M_ + "village/inn_1.fbx", M_ + "catalog/facade_inngoldsign.fbx"], {})),
    # Outfit
    ("Outfit", "Common", "BeaniePompom", (1, 1, 0, 0, 0, 0), ("fbx", [M_ + "catalog/acc_beaniepompom.fbx"], {})),
    ("Outfit", "Common", "ScarfStripe", (1, 1, 0, 0, 0, 0), ("fbx", [M_ + "catalog/acc_scarfstripe.fbx"], {})),
    ("Outfit", "Epic", "HatFur", (2, 3, 0, 0, 0, 0), ("fbx", [M_ + "catalog/acc_hatfur.fbx"], {})),
    ("Outfit", "Legendary", "CoatLoden", (3, 4, 3, 2, 1, 0), ("fbx", [M_ + "catalog/acc_guidestaff.fbx"], {"note": "bâton (manteau en attente)"})),
    ("Outfit", "Legendary", "HatTyrol", (3, 4, 2, 2, 1, 0), ("fbx", [M_ + "catalog/acc_hattyrol.fbx"], {})),
    # Skis
    ("Skis", "Common", "SkisOak", (0, 1, 0, 0, 0, 0), skis("MET_SkiTop_Oak.png")),
    ("Skis", "Common", "SkisRedStripe", (0, 1, 0, 0, 0, 0), skis("MET_SkiTop_RedStripe.png", stripe="C8282E")),
    ("Skis", "Common", "SkisFir", (0, 1, 0, 0, 0, 0), skis("MET_SkiTop_Fir.png")),
    ("Skis", "Rare", "SkisGlacier", (0, 1, 0, 0, 0, 0), skis("MET_SkiTop_Glacier.png")),
    ("Skis", "Rare", "SkisRetro1960", (1, 3, 0, 0, 0, 0), skis("MET_SkiTop_Retro1960.png", (M_ + "catalog/skis_retro_kit.fbx",))),
    ("Skis", "Epic", "SkisCarbon", (0, 2, 0, 0, 0, 0), skis("MET_SkiTop_Carbon.png")),
    ("Skis", "Legendary", "SkisGoldLeaf", (3, 4, 2, 2, 1, 0), skis("MET_SkiTop_GoldLeaf.png", (M_ + "catalog/skis_gold_kit.fbx",))),
    ("Skis", "Legendary", "SkisIvoryGold", (3, 4, 2, 2, 1, 0), skis("MET_SkiTop_IvoryGold.png", (M_ + "catalog/skis_gold_kit.fbx",))),
    # Effect
    ("Effect", "Common", "TrailSnowPuff", (0, 0, 0, 1, 0, 0), ("img", "fx/MET_FX_SnowPuff.png", "FFFFFF")),
    ("Effect", "Common", "TrailSparkle", (0, 0, 0, 1, 0, 0), ("img", "fx/MET_FX_FrostSparkle.png", "EAF6FF")),
    ("Effect", "Common", "LightsWarm", (0, 0, 1, 0, 0, 0), ("garland",)),
    ("Effect", "Rare", "LightsIcicle", (1, 1, 2, 0, 0, 0), ("fbx", [M_ + "catalog/decor_garland_icicle.fbx"], {})),
    ("Effect", "Rare", "TrailFlakes", (0, 1, 0, 2, 0, 0), ("img", "fx/MET_FX_Snowflake6.png", "EAF6FF")),
    ("Effect", "Epic", "PartyLanterns", (1, 2, 1, 2, 0, 0), ("img", "fx/MET_FX_PaperLantern.png", "FFFFFF")),
    ("Effect", "Epic", "TrailGoldDust", (0, 2, 1, 2, 0, 0), ("img", "fx/MET_FX_GoldDust.png", "FFFFFF")),
    ("Effect", "Legendary", "FireGolden", (3, 2, 3, 3, 2, 0), ("img", "fx/MET_FX_GoldWillow.png", "FFFFFF")),
    ("Effect", "Legendary", "LightsGolden", (2, 4, 3, 2, 2, 0), ("fbx", [M_ + "catalog/decor_garland_star.fbx"], {})),
    # Sign
    ("Sign", "Common", "FlagFir", (0, 1, 0, 0, 0, 0), ("flag", "catalog/MET_Flag_Fir.png", False)),
    ("Sign", "Common", "FlagSnowflake", (0, 1, 0, 0, 0, 0), ("flag", "catalog/MET_Flag_Snowflake.png", False)),
    ("Sign", "Common", "FlagMountain", (0, 1, 0, 0, 0, 0), ("flag", "catalog/MET_Flag_Mountain.png", False)),
    ("Sign", "Common", "PisteSignWood", (0, 1, 0, 0, 0, 0), ("fbx", [M_ + "signage/sign_piste_green.fbx"], {"note": "base (recoloration)"})),
    ("Sign", "Rare", "ArchGarland", (1, 2, 0, 0, 0, 0),
     ("fbx", [M_ + "landmarks/welcome_arch.fbx", M_ + "catalog/decor_archgarland.fbx"], {})),
    ("Sign", "Rare", "GateBanners", (2, 1, 0, 0, 0, 0), ("fbx", [M_ + "kit_slope/bannerpole_a.fbx"], {"note": "mât à bannière (lot D)"})),
    ("Sign", "Epic", "PisteSignIron", (1, 3, 0, 0, 0, 0),
     ("fbx", [M_ + "signage/sign_piste_green.fbx", M_ + "catalog/sign_pisteiron_frame.fbx"], {})),
    ("Sign", "Legendary", "ArchLantern", (3, 4, 3, 2, 1, 0), ("fbx", [M_ + "catalog/landmark_welcomearch_lantern.fbx"], {})),
    ("Sign", "Legendary", "FlagGold", (2, 4, 3, 2, 2, 0), ("flag", "catalog/MET_Flag_GoldEmbroidered.png", True)),
]


# Axe I (interaction, §55.6, DEC-097 point 6) : hors total, minimum par rareté ; 1 = approche, 2 = usage.
I_MIN = {"Common": 0, "Rare": 0, "Epic": 0, "Legendary": 1, "Mythic": 1, "Divine": 2}
INTER = {"FirGoldStar": 1, "LampCrown": 1, "RestoChalet": 2, "InnGoldSign": 2, "CoatLoden": 2, "HatTyrol": 2,
         "SkisGoldLeaf": 2, "SkisIvoryGold": 2, "LightsGolden": 1, "ArchLantern": 2, "FlagGold": 1, "FireGolden": 2}


# --- rendu ---------------------------------------------------------------------------------------------------------
def visible(objs):
    return [o for o in objs if not o.name.split(".")[0].endswith("_Anchor") and not o.hide_render]


def prep(objs):
    S.preview_materials(root, objs)
    gl = V.simple_mat("M_GoldLight_glow", "FFD27A", 0.3, emit=3.0)
    for o in objs:
        if T.key_of(o) == "GoldLight":
            o.data.materials[0] = gl
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")


def build(spec, coll):
    kind = spec[0]
    objs = []
    note = ""
    if kind == "fbx":
        paths, opt = spec[1], spec[2]
        for i, p in enumerate(paths):
            new = S.import_fbx_piece(root, p, coll)
            off = opt.get("offset", {}).get(i)
            if off:
                for o in new:
                    o.location += Vector(off) * U
            objs += new
        prep(objs)
        for k, hx in opt.get("tint", {}).items():
            for o in objs:
                if T.key_of(o) == k:
                    o.data = o.data.copy()
                    o.data.materials[0] = V.simple_mat(f"M_tint_{hx}", hx, 0.8)
        if opt.get("fresco"):
            m = T.image_mat("M_fresco_p", os.path.join(root, "assets/textures/catalog/MET_Facade_RestoFresco.png"), rough=0.9)
            for o in objs:
                if T.key_of(o) == "Fresco":
                    o.data.materials[0] = m
        note = opt.get("note", "")
    elif kind == "skis":
        _, img, extra, stripe = spec
        objs = S.import_fbx_piece(root, SKI, coll)
        for p in extra:
            objs += S.import_fbx_piece(root, p, coll)
        prep(objs)
        m = T.image_mat(f"M_top_{img}", os.path.join(root, "assets/textures/skis", img), rough=0.35)
        for o in objs:
            if T.key_of(o) == "SkiTop":
                o.data = o.data.copy()
                o.data.materials[0] = m
            if "_Stripe_" in o.name:
                if stripe:
                    o.data = o.data.copy()
                    o.data.materials[0] = V.simple_mat(f"M_stripe_{stripe}", stripe, 0.45)
                else:
                    o.hide_render = True
    elif kind == "flag":
        _, img, gold = spec
        objs = S.import_fbx_piece(root, M_ + "decor/flag_pole.fbx", coll)
        objs += S.import_fbx_piece(root, M_ + "catalog/decor_flagcloth_a.fbx", coll)
        if gold:
            objs += S.import_fbx_piece(root, M_ + "catalog/decor_flagpole_goldtop.fbx", coll)
        prep(objs)
        m = T.image_mat(f"M_flag_{img}", os.path.join(root, "assets/textures", img), rough=0.8)
        for o in objs:
            if any(s in o.name for s in ("_Fabric", "_White")) or (gold and "_Yellow" in o.name):
                o.hide_render = True
            if T.key_of(o) == "FlagCloth":
                o.data.materials[0] = m
    elif kind == "img":
        _, rel, tint = spec
        p = os.path.join(root, "assets/textures", rel)
        for nm, (y, mat) in (("Back", (-0.1, V.simple_mat("M_night", "1B2A4E", 0.9, emit=0.6))),
                             ("Img", (0.0, T.image_mat(f"M_img_{rel}", p, rough=0.9, emit=1.2, alpha=True)))):
            me = bpy.data.meshes.new(nm)
            s = 2.0 * U
            me.from_pydata([(-s, y * U, 0.4 * U), (s, y * U, 0.4 * U), (s, y * U, 0.4 * U + 2 * s), (-s, y * U, 0.4 * U + 2 * s)],
                           [], [(0, 1, 2, 3)])
            me.uv_layers.new(name="UVMap")
            for i, uv in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
                me.uv_layers[0].data[i].uv = uv
            me.materials.append(mat)
            ob = bpy.data.objects.new(f"{nm}_{rel}", me)
            coll.objects.link(ob)
            objs.append(ob)
        note = "image de particule"
    elif kind == "garland":
        a = V.VAsset("MET_Prev_LightsWarm")
        V.garland(a, (-4.0, 0, 2.6), (4.0, 0, 2.6), 9, sag=0.7, group="Garland")
        V.to_metres(a)
        objs = V.build_objects(a, coll)
        prep(objs)
        note = "guirlande du village (village_kit)"
    return objs, note


def tile(sc, coll, cat, rar, iid, sc_, spec, i):
    objs, note = build(spec, coll)
    vis = visible(objs)
    mn, mx = K.world_bbox(vis)
    mn, mx = mn / U, mx / U
    ref = V.person(coll, mx.x + 2.0, (mn.y + mx.y) / 2)
    mx2 = Vector((mx.x + 3.0, mx.y, max(mx.z, 5.2)))
    why = check(rar, sc_, cat)
    inter = INTER.get(iid, 0)
    if inter < I_MIN[rar]:
        why.append(f"interaction {inter} < {I_MIN[rar]}")
    if rar in ("Common", "Rare", "Epic") and inter > 0:
        why.append("interaction réservée à Légendaire+")
    flag = "  SOUS LE PALIER" if why else ""
    lab = f"{FR[rar]} · {iid} · {sum(sc_)}{flag}"
    direction = (0.0, 1.0, 0.12) if spec[0] == "img" else ((0.55, -0.6, 0.9) if spec[0] == "skis" else (0.9, 1.0, 0.5))
    if spec[0] in ("img", "skis"):
        for o in ref:
            o.hide_render = True
        mx2 = mx
    out = os.path.join(OUT, f"pr_tmp_{cat}_{i}.png")
    C.shot(sc, tuple(mn), tuple(mx2), out, label=lab, res=(520, 420), samples=16, direction=direction, lens=45, zoom=1.0)
    for o in objs + ref:
        bpy.data.objects.remove(o)
    return out, why, note


def main():
    sc = K.reset_scene()
    coll = bpy.data.collections.new("Prestige")
    sc.collection.children.link(coll)
    rows = []
    by_cat = {}
    for it in ITEMS:
        by_cat.setdefault(it[0], []).append(it)
    for cat, items in by_cat.items():
        items.sort(key=lambda t: (ORDER.index(t[1]), sum(t[3])))
        tiles = []
        for i, (c, rar, iid, sc_, spec) in enumerate(items):
            p, why, note = tile(sc, coll, c, rar, iid, sc_, spec, i)
            tiles.append(p)
            rows.append(dict(category=c, rarity=rar, id=iid, scores=dict(zip(AX, sc_)), total=sum(sc_), interaction=INTER.get(iid, 0), under=why, note=note))
            print(f"TILE {c} {rar} {iid} total={sum(sc_)} under={why}", flush=True)
        S.save_grid(tiles, 5, os.path.join(OUT, f"prestige_{cat.lower()}.png"))
        print(f"SHEET prestige_{cat.lower()}.png", flush=True)
    # ordre strict dans chaque categorie : max(rarete n) < min(rarete n+1)
    order_breaks = []
    for cat in by_cat:
        prev_max, prev_r = None, None
        for r in ORDER:
            tots = [x["total"] for x in rows if x["category"] == cat and x["rarity"] == r]
            if not tots:
                continue
            if prev_max is not None and min(tots) <= prev_max:
                order_breaks.append(f"{cat} : {FR[r]} min {min(tots)} ≤ {FR[prev_r]} max {prev_max}")
            prev_max, prev_r = max(tots), r
    with open(os.path.join(OUT, "prestige_scores.json"), "w", encoding="utf-8") as f:
        json.dump(dict(bands=BAND, items=rows, order_breaks=order_breaks), f, indent=1, ensure_ascii=False)
    print("| Catégorie | Rareté | Objet | S | D | L | P | M | Son | Total | Palier | Verdict |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for x in rows:
        s = x["scores"]
        lo, hi = BAND[x["rarity"]]
        v = "**sous le palier** : " + ", ".join(x["under"]) if x["under"] else "ok"
        print(f"| {x['category']} | {FR[x['rarity']]} | `{x['id']}` | {s['S']} | {s['D']} | {s['L']} | {s['P']} | {s['M']} | "
              f"{s['Son']} | {x['total']} | {lo}–{hi} | {v} |")
    for b in order_breaks:
        print("ORDER_BREAK " + b)
    print(f"PRESTIGE_DONE items={len(rows)} under={sum(1 for x in rows if x['under'])} breaks={len(order_breaks)}", flush=True)


main()
