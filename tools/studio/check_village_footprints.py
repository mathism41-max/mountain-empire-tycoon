"""Contrôle des emprises du village de montagne (DEC-062, docs/design/VILLAGE.md v1.1 §2.3), gabarit commun des 6 vallées.

Propriétaire : lead-luau-developer. Modèle : tools/validation/economy_construction_spots_check.py.
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/studio/check_village_footprints.py [-v]
Python 3 standard, sans dépendance. Tout est LU dans la Config (lecture seule) :
- src/shared/Config/ValleyTemplate.luau : bâtiments (`villageSite(...)` dans VILLAGE_BUILDINGS), 12 maisons
  endormies (liste de positions), 16 lampadaires (formule recalculée ici à partir des constantes lues), rectangle du
  village, Grand-Rue, place ronde, décors permis sur la rue, terrasses modelées (Sculpt.VillageMin / VillageMax) ;
- tools/validation/economy_village_sim.py (game-economy-designer) : FOOTPRINTS et HOUSES, comparés au code (miroir).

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
"""

import math
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEMPLATE = os.path.join(ROOT, "src", "shared", "Config", "ValleyTemplate.luau")
SIM = os.path.join(ROOT, "tools", "validation", "economy_village_sim.py")
STRINGS = os.path.join(ROOT, "src", "client", "UI", "Strings.luau")
ECONOMY_VILLAGE = os.path.join(ROOT, "src", "shared", "Config", "EconomyVillage.luau")
LOOK = os.path.join(ROOT, "src", "shared", "Config", "Village.luau")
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
        "lamps": lamps,
        "area": vector2(village, "AreaMin") + vector2(village, "AreaMax"),
        "sculpt": (sculpt_min[0], sculpt_max[0], sculpt_min[1], sculpt_max[1]),
        "half": number(village, "StreetHalfWidth"),
        "top": number(village, "StreetTop"),
        "bottom": number(village, "StreetBottom"),
        "plaza": vector2(village, "PlazaCenter") + (number(village, "PlazaRadius"),),
        "allowed": allowed,
    }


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
            if b1 == b2 and b1 != "House":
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
            if other != name and (b2 != building or building == "House") and inside(s["exit"], s2["rect"]):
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
    ours = {name: s for name, building, s in sites if building not in ("House", "Lights")}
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
        "ordre de l'onglet Village, chemin des voyageurs, enseignes, quai de la gare"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
