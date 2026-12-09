"""Contrôle des emprises du village de montagne (DEC-062, docs/design/VILLAGE.md v1.1 §2.3), gabarit commun des 6 vallées.

Propriétaire : lead-luau-developer. Modèle : tools/validation/economy_construction_spots_check.py.
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/studio/check_village_footprints.py [-v]
Python 3 standard, sans dépendance. Tout est LU dans la Config (lecture seule) :
- src/shared/Config/ValleyTemplate.luau : bâtiments (`villageSite(...)` dans VILLAGE_BUILDINGS), 12 maisons
  endormies (liste de positions), 16 lampadaires (formule recalculée ici à partir des constantes lues), rectangle du
  village, Grand-Rue, place ronde, décors permis sur la rue, terrasses modelées (Sculpt.VillageMin / VillageMax) ;
- tools/validation/economy_village_sim.py (game-economy-designer) : FOOTPRINTS et HOUSES, comparés au code (miroir).

12. Lotissements (DEC-068, VILLAGE_V2_ETOILES §3, lus dans VILLAGE_LOT_DEFS) : 6 lotissements de 6 maisons (emprises
   24 x 24 studs soumises aux contrôles 1 à 5 et 11 comme les 12 maisons), une plaque chacun, sur sa ruelle, dans le
   village et hors de toute emprise ; ruelles de 4 m (z = R +- 2) libres de toute emprise (les igloos, au bout, exceptés)
   sur toute la zone modelée ; les 2 rangées d'un lotissement à 8,4 m l'une de l'autre au moins (jardin).

Unités : positions en MÈTRES du repère local ; tailles en STUDS (2,5 studs par mètre) ; cran 0 / 6 / 12 / 18 (façade
vers -Z, -X, +Z, +X ; crans 6 et 18 : largeur le long de Z).

Contrôles (vrais pour TOUTES les combinaisons de sites A / B) :
1. Chaque emprise (bâtiments, deux sites des grands bâtiments, maisons) est dans le rectangle du village ET sur les
   terrasses modelées de la carte (Sculpt.VillageMin / VillageMax).
2. Deux emprises ne se chevauchent jamais (sauf les deux sites d'un même bâtiment : un seul est construit).
3. Rien sur la Grand-Rue ni sur la place ronde, sauf les décors prévus (OnStreetAllowed).
4. Plaque d'une étape dans son emprise ; sortie des avatars hors de toute emprise et dans le village.
5. Lampadaires : hors de la rue, hors de toute emprise, dans le village.
6. Miroir de la simulation de l'économie : mêmes emprises et mêmes maisons.
7. Interface (lot 2) : Strings.Village.Order (src/client/UI/Strings.luau, ui-ux) = ordre des 25 plaques de
   src/shared/Config/EconomyVillage.luau (même identifiant au même rang).
8. Voyageurs du train (lot 2, Config/Village.Life.Travellers) : sortie devant la façade de chaque gare, chemin
   (gare -> Grand-Rue -> porte, ±1 m de couloir) hors de toute emprise sauf la gare, porte dans la rue.
9. Enseignes (lot 3) : clés de Strings.Village.Signs (ui-ux) = identifiants de plaques ; plus de Signs dans
   Config/Village.Life.
10. Gare (lot 3, modèle de l'Art MET_Village_Station_1 : axe de la voie à TRACK_AXIS_STUDS du pivot, côté quai) : le
   quai de chaque site longe la voie (Sculpt.RailFrom.Y), à 0,5 m près.
11. Annexes de la V1 (lot V1-6 : école niv. 2 et hôtel niv. 2, Config/V1Look `annex`), pour CHAQUE site : emprise dans
   la zone Building ou la bande plate du village (relief à 0 jusqu'à VillageProfile, 1 m de tolérance) ; au moins 2 m de
   toute réserve (script economy_construction_spots_check : guichet, file, Spawn, vestiges, terrain des débutants,
   décors du Réveil, gare aval) et de son propre bâtiment ; au moins 4 m de tout autre emplacement (comme les
   emplacements entre eux), de toute annexe d'un autre bâtiment (toutes combinaisons de sites) et de toute emprise du
   village ; allées des skieurs à 3 m + 1 m ; plaque du bâtiment hors de l'annexe.
13. Chalets 2 et 3 de l'après-chalet (DEC-092, src/shared/Config/AfterChalet.luau et la boîte commune de
   Config/AfterChaletModels) : boîte de chaque chalet, disque de glace du lac (carré englobant) et plaques d'achat
   dans le rectangle du village et sur le palier plat à -10 m (VillageProfile, hors raccords de VillageFillet ; 3 m de
   tolérance pour les boîtes, tout le raccord pour la glace) ; hors de la Grand-Rue, de toute emprise du village, de toute annexe de la V1
   (tous les sites), des plaques de lotissement et des lampadaires ; les deux chalets ne se chevauchent pas.
"""

import importlib.util
import math
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
V1_LOOK = os.path.join(ROOT, "src", "shared", "Config", "V1Look.luau")
SPOTS_CHECK = os.path.join(ROOT, "tools", "validation", "economy_construction_spots_check.py")
TEMPLATE = os.path.join(ROOT, "src", "shared", "Config", "ValleyTemplate.luau")
SIM = os.path.join(ROOT, "tools", "validation", "economy_village_sim.py")
STRINGS = os.path.join(ROOT, "src", "client", "UI", "Strings.luau")
ECONOMY_VILLAGE = os.path.join(ROOT, "src", "shared", "Config", "EconomyVillage.luau")
LOOK = os.path.join(ROOT, "src", "shared", "Config", "Village.luau")
AFTER_CHALET = os.path.join(ROOT, "src", "shared", "Config", "AfterChalet.luau")
AFTER_CHALET_MODELS = os.path.join(ROOT, "src", "shared", "Config", "AfterChaletModels.luau")
LANE_METERS = 1.0  # couloir des voyageurs (±2,5 studs)
S = 2.5  # studs par mètre
EXIT_METERS = 3
TRACK_AXIS_STUDS = 20.4  # repère TrackAxis de MET_Village_Station_1 (fiche import-village-station-1-2026-12-08)
NUM = r"(-?[\d.]+)"


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def block(text, start, end):
    i = text.index(start)
    j = text.index(end, i)
    return text[i:j]


def vector2(text, name):
    m = re.search(name + r"\s*=\s*Vector2\.new\(" + NUM + r",\s*" + NUM + r"\)", text)
    if not m:
        raise SystemExit(f"introuvable : {name}")
    return float(m.group(1)), float(m.group(2))


def number(text, name):
    m = re.search(name + r"\s*=\s*" + NUM, text)
    if not m:
        raise SystemExit(f"introuvable : {name}")
    return float(m.group(1))


def facade(rot):
    yaw = math.radians(rot * 15)
    return round(-math.sin(yaw), 6), round(-math.cos(yaw), 6)


def site(x, z, rot, w, d, plate):
    fx, fz = facade(rot)
    half_depth = d / 2 / S
    inset = plate / 2 / S
    k = max(0.0, half_depth - inset)
    ww, dd = w / S, d / S
    if rot in (6, 18):
        ww, dd = dd, ww
    return {
        "x": x, "z": z, "rot": rot, "w": w, "d": d, "plate": plate,
        "rect": (x - ww / 2, x + ww / 2, z - dd / 2, z + dd / 2),
        "plaque": (x + fx * k, z + fz * k),
        "exit": (x + fx * (half_depth + EXIT_METERS), z + fz * (half_depth + EXIT_METERS)),
    }


def overlap(a, b):
    return a[0] < b[1] and b[0] < a[1] and a[2] < b[3] and b[2] < a[3]


def inside(p, r, margin=0.0):
    return r[0] - margin <= p[0] <= r[1] + margin and r[2] - margin <= p[1] <= r[3] + margin


def contains(outer, inner):
    return outer[0] <= inner[0] and inner[1] <= outer[1] and outer[2] <= inner[2] and inner[3] <= outer[3]


def load():
    text = read(TEMPLATE)
    bld = block(text, "local VILLAGE_BUILDINGS", "-- 12 maisons endormies")
    sites = []
    current = None
    for line in bld.splitlines():
        m = re.search(r"^\s*(\w+) = villageBuilding\(", line)
        if m:
            current = m.group(1)
        for s in re.finditer(r"villageSite\(" + r",\s*".join([NUM] * 6) + r"\)", line):
            vals = [float(v) for v in s.groups()]
            sites.append((current, vals))
    named = []
    count = {}
    for building, vals in sites:
        count[building] = count.get(building, 0) + 1
    seen = {}
    for building, vals in sites:
        seen[building] = seen.get(building, 0) + 1
        name = building if count[building] == 1 else building + "AB"[seen[building] - 1]
        named.append((name, building, site(*vals)))
    houses_block = block(text, "local VILLAGE_HOUSES", "table.insert(VILLAGE_HOUSES")
    houses = [(float(a), float(b)) for a, b in re.findall(r"\{\s*" + NUM + r",\s*" + NUM + r"\s*\}", houses_block)]
    hsize = re.search(r"if p\[1\] < 0 then (\d+) else (\d+), (\d+), (\d+), (\d+)\)", text)
    left, right, hw, hd, hp = (float(v) for v in hsize.groups())
    for k, (x, z) in enumerate(houses, 1):
        named.append((f"House{k}", "House", site(x, z, left if x < 0 else right, hw, hd, hp)))
    lots = []
    lots_block = block(text, "local VILLAGE_LOT_DEFS", "local VILLAGE_LOTS")
    for part in lots_block.split('id = "')[1:]:
        lot_id = part.split('"', 1)[0]
        pm = re.search(r"plaque = \{\s*" + NUM + r",\s*" + NUM + r"\s*\}", part)
        houses_text = part[part.index("houses"):]
        houses_lot = [
            tuple(float(v) for v in h)
            for h in re.findall(r"\{\s*" + NUM + r",\s*" + NUM + r",\s*" + NUM + r"\s*\}", houses_text)
        ]
        lots.append((lot_id, (float(pm.group(1)), float(pm.group(2))), houses_lot))
    lsize = re.search(r"villageSite\(h\[1\], h\[2\], h\[3\], (\d+), (\d+), (\d+)\)", text)
    lw, ld, lp = (float(v) for v in lsize.groups())
    for lot_id, _, houses_lot in lots:
        for k, (x, z, rot) in enumerate(houses_lot, 1):
            named.append((f"{lot_id}_{k}", "LotHouse", site(x, z, rot, lw, ld, lp)))
    village = block(text, "ValleyTemplate.Village = table.freeze", "PortalX")
    lamp_block = block(text, "local VILLAGE_LAMPS", "ValleyTemplate.Village = table.freeze")
    lm = re.search(r"for k = 0, (\d+) do", lamp_block)
    zm = re.search(r"local z = " + NUM + r" - " + NUM + r" \* k", lamp_block)
    xm = re.search(r"Vector2\.new\(side \* " + NUM + r", z\)", lamp_block)
    pm = re.search(r"Vector2\.new\(0, " + NUM + r"\)\)\.Magnitude < " + NUM, lamp_block)
    rm = re.search(r"\n\s*p = Vector2\.new\(side \* " + NUM + r", z\)", lamp_block)  # repli sur le pourtour
    lamps = []
    for k in range(int(lm.group(1)) + 1):
        side = -1 if k % 2 == 0 else 1
        z = float(zm.group(1)) - float(zm.group(2)) * k
        p = (side * float(xm.group(1)), z)
        if math.hypot(p[0], p[1] - float(pm.group(1))) < float(pm.group(2)):
            p = (side * float(rm.group(1)), z)
        lamps.append(p)
    allowed = set(re.findall(r"(\w+) = true", block(village, "OnStreetAllowed", "})")))
    sculpt_min = vector2(text, "VillageMin")
    sculpt_max = vector2(text, "VillageMax")
    return {
        "sites": named,
        "lots": lots,
        "lamps": lamps,
        "area": vector2(village, "AreaMin") + vector2(village, "AreaMax"),
        "sculpt": (sculpt_min[0], sculpt_max[0], sculpt_min[1], sculpt_max[1]),
        "half": number(village, "StreetHalfWidth"),
        "top": number(village, "StreetTop"),
        "bottom": number(village, "StreetBottom"),
        "plaza": vector2(village, "PlazaCenter") + (number(village, "PlazaRadius"),),
        "allowed": allowed,
    }


def to_world(x, z, rot, lx, lz):
    """Point local (studs, repère du pivot) -> vallée (m) ; même rotation que CFrame.Angles(0, rot * 15°, 0)."""
    yaw = math.radians(rot * 15)
    return x + (lx * math.cos(yaw) + lz * math.sin(yaw)) / S, z + (-lx * math.sin(yaw) + lz * math.cos(yaw)) / S


def world_rect(x, z, rot, x0, x1, z0, z1):
    pts = [to_world(x, z, rot, a, c) for a in (x0, x1) for c in (z0, z1)]
    return (min(q[0] for q in pts), max(q[0] for q in pts), min(q[1] for q in pts), max(q[1] for q in pts))


def after_chalet():
    """Contrôle 13 : [(nom, rect (x0, x1, z0, z1) en m, palier strict ?)] des chalets 2 et 3, de la glace et des plaques."""
    text = read(AFTER_CHALET)
    models = read(AFTER_CHALET_MODELS)
    out = []
    for chalet, nxt in (("Refuge", "Lake = {"), ("Lake", "LakeIce = {")):
        body = block(text, f"\t\t{chalet} = {{", nxt)
        x, z, rot = (number(body, k) for k in ("x", "z", "rot"))
        mbody = block(models, f'id = "{chalet}"', "exterior =")
        box = [
            tuple(float(v) for v in re.search(k + r" = Vector3\.new\(" + r",\s*".join([NUM] * 3) + r"\)", mbody).groups())
            for k in ("boxMin", "boxMax")
        ]
        out.append((chalet, world_rect(x, z, rot, box[0][0], box[1][0], box[0][2], box[1][2]), False))
        plates = re.search(r"plates = \{(.*?)\},?\s*(--.*)?\n", body).group(1)
        for k, (px, _, pz) in enumerate(re.findall(r"Vector3\.new\(" + r",\s*".join([NUM] * 3) + r"\)", plates), 1):
            cx, cz = to_world(x, z, rot, float(px), float(pz))
            out.append((f"{chalet}.Plate_{k}", (cx - 1.6, cx + 1.6, cz - 1.6, cz + 1.6), True))
        if chalet == "Lake":
            ice = block(text, "\n\tLakeIce = {", "}")
            c = re.search(r"center = Vector3\.new\(" + r",\s*".join([NUM] * 3) + r"\)", ice).groups()
            radius = number(ice, "diameter") / 2
            out.append(("LakeIce", world_rect(x, z, rot, float(c[0]) - radius, float(c[0]) + radius,
                                              float(c[2]) - radius, float(c[2]) + radius), False))
    return out


def check_after_chalet(cfg, sites, street, problems, verbose):
    """Contrôle 13 : chalets 2 et 3 de l'après-chalet (voir l'en-tête)."""
    items = after_chalet()
    area = cfg["area"]
    area_rect = (area[0], area[2], area[1], area[3])
    profile_text = read(TEMPLATE)
    profile = [(float(a), float(b)) for a, b in re.findall(
        r"\{\s*" + NUM + r",\s*" + NUM + r"\s*\}", block(profile_text, "VillageProfile =", "\n"))]
    fillet = number(profile_text, "VillageFillet")
    flats = [(a[0], b[0]) for a, b in zip(profile, profile[1:]) if a[1] == b[1] == -10]
    if len(flats) != 1:
        problems.append("13. palier à -10 m introuvable dans VillageProfile")
        return 0
    flat = (flats[0][0] + fillet, flats[0][1] - fillet)
    annexes = [a[4] for a in annex_rects()[0]]
    lot_plates = [(p[0] - 1.6, p[0] + 1.6, p[1] - 1.6, p[1] + 1.6) for _, p, _ in cfg["lots"]]
    for name, r, strict in items:
        # Boîtes : 3 m dans les raccords (bord de terrasse, rien de construit là). Glace (disque de 0,4 m d'épaisseur,
        # dessus 0,1 m au-dessus du sol mesuré au centre) : tout le raccord, où le sol s'écarte de moins de 0,13 m du
        # palier (pente 12,8 % moyennée sur 2 x VillageFillet) : la glace couvre toujours le terrain.
        tolerance = 0.0 if strict else (fillet if name == "LakeIce" else 3.0)
        if not contains(area_rect, r) or not contains(cfg["sculpt"], r):
            problems.append(f"13. {name} hors du rectangle du village ou des terrasses")
        if r[2] < flat[0] - tolerance or r[3] > flat[1] + tolerance:
            problems.append(f"13. {name} (z {r[2]:.1f} .. {r[3]:.1f}) hors du palier plat (z {flat[0]} .. {flat[1]})")
        if overlap(r, street):
            problems.append(f"13. {name} sur la Grand-Rue")
        for site_name, _, s in sites:
            if overlap(r, s["rect"]):
                problems.append(f"13. {name} / {site_name} se chevauchent")
        for a in annexes:
            if overlap(r, (a[0], a[2], a[1], a[3])):
                problems.append(f"13. {name} sur une annexe de la V1")
        for pr in lot_plates:
            if overlap(r, pr):
                problems.append(f"13. {name} sur une plaque de lotissement")
        for lamp in cfg["lamps"]:
            if inside(lamp, r, 1.0):
                problems.append(f"13. {name} sur un lampadaire {lamp}")
        if verbose:
            print(f"  {name:16} x {r[0]:7.1f} .. {r[1]:7.1f}  z {r[2]:7.1f} .. {r[3]:7.1f}")
    boxes = {n: r for n, r, _ in items}
    if overlap(boxes["Refuge"], boxes["Lake"]) or overlap(boxes["Refuge"], boxes["LakeIce"]):
        problems.append("13. le refuge chevauche le chalet du lac ou sa glace")
    return len(items)


def sim_footprints():
    text = read(SIM)
    fp_text = block(text, "FOOTPRINTS = {", "}\n")
    fps = {}
    for name, a, b, c, d, e in re.findall(
        r'"(\w+)": \(' + r",\s*".join([NUM] * 5) + r"\)", fp_text
    ):
        fps[name] = tuple(float(v) for v in (a, b, c, d, e))
    houses_text = block(text, "HOUSES = [", "]")
    houses = [(float(a), float(b)) for a, b in re.findall(r"\(" + NUM + r",\s*" + NUM + r"\)", houses_text)]
    return fps, houses


def annex_rects():
    """Annexes de Config/V1Look : [(bâtiment, site, rect (x0, z0, x1, z1) en m, centre)] pour chaque site ; lecture seule.

    Même calcul que Utilities/V1Rules.AnnexSite : décalage local (studs) tourné du cran de l'emplacement du bâtiment."""
    look = read(V1_LOOK)
    spots_check = load_spots_check()
    tpl = spots_check.read_template()
    spots = {e[0]: e for e in tpl["emplacements"]}
    out = []
    for name, size_x, size_z, offsets, ids in re.findall(
            r'local (\w+): V1BuildingLook = \{\s*annex = \{ size = Vector2\.new\(' + NUM + r',\s*' + NUM
            + r'\), offsets = \{(.*?)\} \},\s*sites = \{([^}]*)\}', look, re.S):
        vectors = re.findall(r"Vector3\.new\(" + NUM + r",\s*" + NUM + r",\s*" + NUM + r"\)", offsets)
        site_ids = re.findall(r'"(\w+)"', ids)
        if len(vectors) != len(site_ids):
            raise SystemExit(f"{name} : une position d'annexe par site")
        for k, (sid, vec) in enumerate(zip(site_ids, vectors), 1):
            _, family, x, z, rot, _, _, _ = spots[sid]
            yaw = math.radians(rot * 15)
            ox, oz = float(vec[0]) / S, float(vec[2]) / S
            cx = x + ox * math.cos(yaw) + oz * math.sin(yaw)
            cz = z - ox * math.sin(yaw) + oz * math.cos(yaw)
            w, d = float(size_x) / S, float(size_z) / S
            if rot in (6, 18):
                w, d = d, w
            out.append((name, family, sid, k, (cx - w / 2, cz - d / 2, cx + w / 2, cz + d / 2)))
    return out, spots_check, tpl


def load_spots_check():
    spec = importlib.util.spec_from_file_location("spots_check", SPOTS_CHECK)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def check_annexes(sites, problems, verbose):
    """Contrôle 11 : annexes des agrandissements de la V1 (voir l'en-tête)."""
    annexes, sc, tpl = annex_rects()
    if len(annexes) != 4:
        problems.append(f"11. {len(annexes)} annexes lues dans Config/V1Look (attendu : 2 bâtiments x 2 sites)")
    text = read(TEMPLATE)
    profile = re.search(r"VillageProfile\s*=\s*\{(.*)\}", text).group(1)
    flat = max(float(z) for z, h in re.findall(r"\{\s*" + NUM + r",\s*" + NUM + r"\s*\}", profile) if float(h) == 0.0)
    building = tpl["zones"]["Building"][0]
    area = (building[0] + 2.0, flat - 1.0, building[2] - 2.0, building[3] - 2.0)  # x0, z0, x1, z1
    reserves = dict(sc.RESERVES)
    reserves.update(sc.read_heritage(S))
    if tpl["school_ground"]:
        reserves["terrain des débutants"] = tpl["school_ground"]
    cx = tpl["chair_bottom"][0]
    reserves["gare aval du télésiège"] = (cx - sc.CHAIR_FOOT_HALF, -15, cx + sc.CHAIR_FOOT_HALF, -3)
    for decor in sc.PAD_DECOR:
        x, z, _ = tpl["spots"][decor]
        reserves[f"décor {decor}"] = (x - 1.5, z - 1.5, x + 1.5, z + 1.5)
    spot_rects = {e[0]: sc.rect_of(e, S) for e in tpl["emplacements"]}
    village = [(n, (r["rect"][0], r["rect"][2], r["rect"][1], r["rect"][3])) for n, _, r in sites]
    for name, family, sid, k, rect in annexes:
        label = f"annexe {name} sur {sid}"
        if verbose:
            print(f"  {label}: x {rect[0]:7.1f} .. {rect[2]:7.1f}  z {rect[1]:7.1f} .. {rect[3]:7.1f}")
        if not (rect[0] >= area[0] and rect[1] >= area[1] and rect[2] <= area[2] and rect[3] <= area[3]):
            problems.append(f"11. {label} hors de la zone Building / bande plate du village {area}")
        for rn, rr in reserves.items():
            if sc.rect_gap(rect, rr) < 2.0:
                problems.append(f"11. {label} à moins de 2 m de {rn}")
        for an, (a, b) in tpl["alleys"].items():
            if sc.rect_seg_dist(rect, a, b) < tpl["alley_half"] + 1.0:
                problems.append(f"11. {label} trop près de l'allée {an}")
        for other, other_rect in spot_rects.items():
            gap = sc.rect_gap(rect, other_rect)
            if other == sid:
                if gap < 2.0:
                    problems.append(f"11. {label} à {gap:.1f} m de son bâtiment (2 m au moins)")
            elif spots_family(tpl, other) != family and gap < 4.0:
                problems.append(f"11. {label} à {gap:.1f} m de l'emplacement {other} (4 m au moins)")
        for name2, _, sid2, _, rect2 in annexes:
            if name2 != name and sc.rect_gap(rect, rect2) < 4.0:
                problems.append(f"11. {label} à {sc.rect_gap(rect, rect2):.1f} m de l'annexe {name2} sur {sid2}")
        for vn, vr in village:
            if sc.rect_gap(rect, vr) < 2.0:
                problems.append(f"11. {label} à moins de 2 m de l'emprise du village {vn}")
    for e in tpl["emplacements"]:
        if e[1] in ("School", "Hotel"):
            fx, fz = facade(int(e[4]))
            plaque = (e[2] + fx * (e[6] / 2 / S - 1.0), e[3] + fz * (e[6] / 2 / S - 1.0))
            for name, _, sid, _, rect in annexes:
                if rect[0] - 1.0 <= plaque[0] <= rect[2] + 1.0 and rect[1] - 1.0 <= plaque[1] <= rect[3] + 1.0:
                    problems.append(f"11. plaque de {e[0]} dans l'annexe {name} sur {sid}")
    return len(annexes)


def spots_family(tpl, spot_id):
    for e in tpl["emplacements"]:
        if e[0] == spot_id:
            return e[1]
    return None


def main():
    verbose = "-v" in sys.argv
    cfg = load()
    problems = []
    area = cfg["area"]
    area_rect = (area[0], area[2], area[1], area[3])
    sculpt = cfg["sculpt"]
    sites = cfg["sites"]
    street = (-cfg["half"], cfg["half"], cfg["bottom"], cfg["top"])
    cx, cz, radius = cfg["plaza"]
    # 1. Dans le village et sur les terrasses.
    for name, _, s in sites:
        if not contains(area_rect, s["rect"]):
            problems.append(f"1. {name} hors du rectangle du village")
        if not contains(sculpt, s["rect"]):
            problems.append(f"1. {name} hors des terrasses modelées (Sculpt.VillageMin / VillageMax)")
    # 2. Aucun chevauchement (deux sites d'un même bâtiment exceptés).
    for i, (n1, b1, s1) in enumerate(sites):
        for n2, b2, s2 in sites[i + 1:]:
            if b1 == b2 and b1 not in ("House", "LotHouse"):
                continue
            if overlap(s1["rect"], s2["rect"]):
                problems.append(f"2. {n1} / {n2} se chevauchent")
    # 3. Rue et place.
    for name, building, s in sites:
        if building in cfg["allowed"]:
            continue
        if overlap(s["rect"], street):
            problems.append(f"3. {name} sur la Grand-Rue")
        r = s["rect"]
        nx, nz = min(max(cx, r[0]), r[1]), min(max(cz, r[2]), r[3])
        if math.hypot(nx - cx, nz - cz) < radius:
            problems.append(f"3. {name} sur la place ronde")
    # 4. Plaques et sorties.
    for name, building, s in sites:
        if not inside(s["plaque"], s["rect"], 1e-6):
            problems.append(f"4. {name} : plaque hors de son emprise")
        if not inside(s["exit"], area_rect):
            problems.append(f"4. {name} : sortie hors du village")
        for other, b2, s2 in sites:
            if other != name and (b2 != building or building in ("House", "LotHouse")) and inside(s["exit"], s2["rect"]):
                problems.append(f"4. {name} : sortie dans l'emprise de {other}")
    # 5. Lampadaires (2 × 2 studs).
    half_lamp = 1 / S
    for k, (x, z) in enumerate(cfg["lamps"], 1):
        lamp = (x - half_lamp, x + half_lamp, z - half_lamp, z + half_lamp)
        if overlap(lamp, street):
            problems.append(f"5. lampadaire {k} sur la rue")
        if not contains(area_rect, lamp):
            problems.append(f"5. lampadaire {k} hors du village")
        for name, building, s in sites:
            if building != "Lights" and overlap(lamp, s["rect"]):
                problems.append(f"5. lampadaire {k} dans {name}")
    # 6. Miroir de la simulation.
    fps, houses = sim_footprints()
    ours = {name: s for name, building, s in sites if building not in ("House", "Lights", "LotHouse")}
    for name, fp in fps.items():
        if name.startswith("House"):
            continue
        s = ours.get(name)
        if s is None:
            problems.append(f"6. {name} : absent du code")
        elif (s["x"], s["z"], s["rot"], s["w"], s["d"]) != fp:
            problems.append(f"6. {name} : code {(s['x'], s['z'], s['rot'], s['w'], s['d'])} / simulation {fp}")
    for name in ours:
        if name not in fps:
            problems.append(f"6. {name} : absent de la simulation")
    our_houses = [(s["x"], s["z"]) for name, building, s in sites if building == "House"]
    if our_houses != houses:
        problems.append("6. maisons : positions différentes de la simulation")
    # 7. Ordre de l'onglet Village (interface) = ordre des plaques.
    plate_ids = re.findall(r'^\s*plate\("(\w+)"', read(ECONOMY_VILLAGE), re.M)
    order_block = block(read(STRINGS), "Order = {", "}")
    order = re.findall(r'"(\w+)"', order_block)
    if len(plate_ids) != 25:
        problems.append(f"7. EconomyVillage : {len(plate_ids)} plaques lues (25 attendues)")
    if order != plate_ids:
        problems.append(f"7. Strings.Village.Order {order} différent des plaques {plate_ids}")
    # 8. Chemin des voyageurs du train.
    travel = block(read(LOOK), "Travellers = table.freeze", "Colors")
    door_z, gate_z = number(travel, "DoorMeters"), number(travel, "GateMeters")
    if not (cfg["bottom"] <= gate_z <= cfg["top"]):
        problems.append(f"8. porte des voyageurs ({gate_z} m) hors de la Grand-Rue")
    detour, span = number(travel, "PlazaDetourMeters"), number(travel, "PlazaDetourSpanMeters")
    pz = cfg["plaza"][1]
    climb = [(0, door_z), (0, pz - span), (detour, pz - span / 2), (detour, pz + span / 2), (0, pz + span), (0, gate_z)]
    for name, building, s in sites:
        if building != "Station":
            continue
        front = s["z"] + s["d"] / 2 / S
        if door_z <= front:
            problems.append(f"8. {name} : sortie des voyageurs ({door_z} m) dans la gare (façade à {front} m)")
        path = [(s["x"], door_z)] + climb
        for (ax, az), (bx, bz) in zip(path, path[1:]):
            # Boîte du segment élargie du couloir (prudent pour les segments en biais).
            seg = (min(ax, bx) - LANE_METERS, max(ax, bx) + LANE_METERS,
                   min(az, bz) - LANE_METERS, max(az, bz) + LANE_METERS)
            for other, b2, s2 in sites:
                if b2 not in ("Station", "Gate", "Lights") and overlap(seg, s2["rect"]):
                    problems.append(f"8. {name} : chemin des voyageurs ({ax}, {az}) -> ({bx}, {bz}) dans {other}")
    # 9. Enseignes : textes dans Strings.Village.Signs, clés = plaques.
    signs_block = block(read(STRINGS), "Signs = {", "}").split("{", 1)[1]
    sign_ids = re.findall(r"^\s*(\w+)\s*=", signs_block, re.M)
    if not sign_ids:
        problems.append("9. Strings.Village.Signs vide ou introuvable")
    for sid in sign_ids:
        # enseignes V1 : école, bar d'altitude (AltBar2), hôtel (Hotel3)
        if sid not in plate_ids and sid not in ("School3", "SchoolGround", "AltBar2", "Hotel3"):
            problems.append(f"9. Strings.Village.Signs.{sid} : pas une plaque")
    if re.search(r"^\s*Signs\s*=", read(LOOK), re.M):
        problems.append("9. Config/Village contient encore Signs (textes dans Strings.Village.Signs)")
    # 10. Quai de la gare le long de la voie.
    rail_z = vector2(read(TEMPLATE), "RailFrom")[1]
    for name, building, s in sites:
        if building != "Station":
            continue
        fx, fz = facade(s["rot"])
        quay_z = s["z"] - fz * TRACK_AXIS_STUDS / S  # le quai est à l'opposé de la façade
        if abs(quay_z - rail_z) > 0.5:
            problems.append(f"10. {name} : axe de la voie du modèle à z = {quay_z:.2f} m, voie à {rail_z} m")
    # 12. Lotissements (DEC-068).
    lots = cfg["lots"]
    if len(lots) != 6:
        problems.append(f"12. {len(lots)} lotissement(s) lus (6 attendus)")
    alleys = sorted({round((min(h[1] for h in houses) + max(h[1] for h in houses)) / 2, 2) for _, _, houses in lots})
    for lot_id, plaque, houses in lots:
        if len(houses) != 6:
            problems.append(f"12. {lot_id} : {len(houses)} maisons (6 attendues)")
        alley = (min(h[1] for h in houses) + max(h[1] for h in houses)) / 2
        pr = (plaque[0] - 1.6, plaque[0] + 1.6, plaque[1] - 1.6, plaque[1] + 1.6)  # dalle 8 x 8 studs
        if abs(plaque[1] - alley) > 0.01:
            problems.append(f"12. {lot_id} : plaque (z {plaque[1]}) pas sur l'axe de sa ruelle (z {alley})")
        if not contains(area_rect, pr) or not contains(sculpt, pr):
            problems.append(f"12. {lot_id} : plaque hors du village ou des terrasses")
        for name, building, s in sites:
            if overlap(pr, s["rect"]):
                problems.append(f"12. {lot_id} : plaque dans l'emprise de {name}")
        if overlap(pr, street):
            problems.append(f"12. {lot_id} : plaque sur la Grand-Rue")
        north = [h[1] for h in houses if h[2] == 0]
        south = [h[1] for h in houses if h[2] == 12]
        if len(north) != 3 or len(south) != 3:
            problems.append(f"12. {lot_id} : 3 maisons de chaque côté attendues")
        elif min(north) - max(south) < 24 / S + 2.0:
            problems.append(f"12. {lot_id} : rangées trop proches (jardin < 2 m)")
    for alley in alleys:
        strip = (-150, 150, alley - 2 + 0.01, alley + 2 - 0.01)
        for name, building, s in sites:
            if building != "Igloo" and overlap(s["rect"], strip):
                problems.append(f"12. {name} dans la ruelle z = {alley}")
    annex_count = check_annexes(sites, problems, verbose)
    # 13. Chalets 2 et 3 de l'après-chalet (DEC-092).
    after_count = check_after_chalet(cfg, sites, street, problems, verbose)
    if verbose:
        print(f"  ordre de l'onglet Village : {order}")
        print(f"  voyageurs : sortie z = {door_z} m, porte z = {gate_z} m")
    if verbose:
        for name, building, s in sites:
            r = s["rect"]
            print(f"  {name:10} x {r[0]:7.1f} .. {r[1]:7.1f}  z {r[2]:7.1f} .. {r[3]:7.1f}  plaque {s['plaque']}")
        print(f"  {len(cfg['lamps'])} lampadaires : {cfg['lamps']}")
    print(
        f"[village] {len(sites)} emprises ({sum(1 for s in sites if s[1] == 'House')} maisons), "
        f"{len(cfg['lamps'])} lampadaires, décors permis sur la rue : {sorted(cfg['allowed'])}"
    )
    if problems:
        for p in problems:
            print("  ECHEC " + p)
        print(f"[village] {len(problems)} problème(s)")
        return 1
    print(
        "[village] OK : aucun chevauchement, rue et place libres, tout sur les terrasses, miroir de la simulation, "
        "ordre de l'onglet Village, chemin des voyageurs, enseignes, quai de la gare, "
        f"{annex_count} annexes de la V1 (école et hôtel niv. 2, tous les sites), "
        f"{after_count} emprises des chalets 2 et 3 (boîtes, glace, plaques)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
