"""Contrôle du plan précis du nouveau début (DEC-137, DEC-139 ; docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md, lot 0).

Propriétaire : lead-luau-developer. Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/studio/check_new_start_plan.py [-v]
Python 3 standard, sans dépendance. LECTURE SEULE : rien n'est écrit, aucune Config ne change.

Les positions PROPOSÉES (provisoires) sont recopiées ici depuis le document (section 2) : tant que le lot 1 ne les a pas
mises dans Config/ValleyTemplate, ce script est leur seule forme vérifiable. Ce qui est LU dans le code :
- src/shared/Config/ValleyTemplate.luau : zones, emplacements (`spot(...)`), porte du village (Gate), allées actuelles ;
- src/shared/Config/Heritage.luau : vestiges d'Émile (x, z, size, rotDeg) ;
- src/shared/Config/SkillVisuals.luau : décors fixes de l'arbre (`v("MET_...", ..., x, z, ...)`) ;
- tools/blender/massif_relief.py : miroir Python du bloc RELIEF (relief-3), pour les hauteurs et pour prouver que le
  changement de zone proposé ne change AUCUNE hauteur.

Contrôles (code 0 = tout tient) :
1. Chaque élément posé du début est dans la zone Building (l'arrêt de la navette, décor client sous la vallée, est
   contrôlé sur le relief : hauteur 0 à 0,1 m près).
2. Aucun chevauchement entre éléments du début (marge 1 m), ni avec un emplacement GARDÉ, un vestige gardé, la porte du
   village ; allées des skieurs (demi-largeur 2,5 m sous l'arche, 3 m ailleurs) hors de toute emprise posée.
3. Disque libre de l'apparition (World.SpawnClearRadius = 12 studs = 4,8 m) : aucune emprise posée dedans.
4. Téléski : ligne fixe dans les zones Lift PROPOSÉES (échantillons tous les 8 m comme LiftRules.LineInZone), et hors des
   zones ACTUELLES (preuve qu'il faut les changer) ; longueur 3D 150 à 350 m, dénivelé >= 4 m ; liaison à la piste
   conseillée (départ <= 30 m de la gare amont, arrivée <= 30 m de la gare aval) ; écart ruban de piste / câble.
5. Piste conseillée proposée : tous ses échantillons dans la zone Slope, descendante, 150 à 400 m.
6. Relief : hauteurs (relief naturel + relief modelé, vallée 1 et 6) IDENTIQUES avec les zones actuelles et les zones
   proposées, sur une grille de 4 m de toute la vallée (bande entre couloirs déjà protégée : reliefProtectedDistance).
7. Décors de l'arbre (SkillVisuals) à moins de 2 m d'une emprise du début : listés (à déplacer au lot 1), sans échec.
"""

import math
import os
import re
import sys
import types

sys.dont_write_bytecode = True
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEMPLATE = os.path.join(ROOT, "src", "shared", "Config", "ValleyTemplate.luau")
HERITAGE = os.path.join(ROOT, "src", "shared", "Config", "Heritage.luau")
SKILL_VISUALS = os.path.join(ROOT, "src", "shared", "Config", "SkillVisuals.luau")
MIRROR = os.path.join(ROOT, "tools", "blender", "massif_relief.py")
VERBOSE = "-v" in sys.argv
S = 2.5  # studs par mètre (World.StudsPerMeter)

failures = []


def check(label, ok, detail=""):
    print(f" [{'OK' if ok else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail else ""))
    if not ok:
        failures.append(label)


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


# ---------------------------------------------------------------------------------------------------------------
# 1. Plan proposé (MÈTRES du repère de la vallée ; +X = à GAUCHE du joueur qui regarde la montagne, +Z = la montagne)
# Rectangles : (cx, cz, largeur en x, profondeur en z) APRÈS rotation. Copie du document, section 2.
AXIS_X = 20.0
NEW_RECTS = {
    "Arrêt de la navette (quai)": (20.0, -117.0, 40.0, 6.0),
    "Plaque OpenSlope": (20.0, -93.0, 3.2, 3.2),
    "Arche, pilier droit (côté -X)": (12.5, -82.0, 2.0, 2.0),
    "Arche, pilier gauche (côté +X)": (27.5, -82.0, 2.0, 2.0),
    "Plaque skieurs (Welcome1)": (8.5, -79.0, 3.2, 3.2),
    "Café (réserve 11 x 9)": (47.0, -60.0, 11.0, 9.0),
    "Buvette (réserve 9 x 7)": (-7.0, -60.0, 9.0, 7.0),
    "Guichet": (20.0, -38.0, 12.0, 5.0),
    "Tapis de service": (20.0, -34.0, 3.2, 3.2),
    "Location (Rental_N, 32 x 26 studs, cran 0)": (36.0, -36.0, 12.8, 10.4),
    "Gare aval du téléski": (20.0, -16.0, 8.0, 6.0),
}
NEW_DISCS = {
    "Sapin de la place": (20.0, -60.0, 2.5),
    "Feu et 2 bancs": (13.0, -63.0, 3.0),
}
PLACE = (20.0, -60.0, 16.0)  # cercle de la place (sol pavé ; les allées le traversent)
SPAWN = (20.0, -98.0)
SPAWN_CLEAR_M = 12 / S
# Allées (centre, demi-largeur) : arrivée, file, téléski, retour des pistes, sortie.
ALLEYS = [
    ("N1 navette -> arche (voie d'entrée)", (24.0, -114.0), (23.5, -88.0), 3.0),
    ("N1 sous l'arche (entrée)", (23.5, -88.0), (23.5, -76.0), 2.5),
    ("N1 tour du sapin (côté café)", (23.5, -76.0), (27.0, -62.0), 2.5),
    ("N1 vers la file du guichet", (27.0, -62.0), (21.5, -46.0), 2.5),
    ("N2 guichet -> gare aval", (20.0, -32.0), (20.0, -19.5), 3.0),
    ("N3 arrivée des pistes -> pied du guichet", (4.0, 8.0), (8.0, -10.0), 3.0),
    ("N3 le long du guichet (côté -X)", (8.0, -10.0), (8.0, -44.0), 3.0),
    ("N3 -> buvette", (8.0, -44.0), (-2.0, -57.0), 3.0),
    ("N4 buvette -> arche (sortie)", (-2.0, -64.0), (16.5, -76.0), 2.5),
    ("N4 sous l'arche (sortie)", (16.5, -76.0), (16.5, -88.0), 2.5),
    ("N4 arche -> navette", (16.5, -88.0), (16.0, -114.0), 3.0),
]
# Allées qui touchent volontairement une emprise (bout de l'allée = porte de l'objet).
ALLEY_ENDS_AT = {
    ("N2 guichet -> gare aval", "Gare aval du téléski"),
    ("N2 guichet -> gare aval", "Tapis de service"),
    ("N1 navette -> arche (voie d'entrée)", "Arrêt de la navette (quai)"),
    ("N4 arche -> navette", "Arrêt de la navette (quai)"),
    ("N3 -> buvette", "Buvette (réserve 9 x 7)"),
    ("N4 buvette -> arche (sortie)", "Buvette (réserve 9 x 7)"),
    ("N1 navette -> arche (voie d'entrée)", "Plaque OpenSlope"),  # plaque offerte, achetée à 0:08 puis retirée
    ("N4 arche -> navette", "Plaque OpenSlope"),
}
LIFT_BOTTOM = (20.0, -16.0)
LIFT_TOP = (44.0, 300.0)
LIFT_HALF_WIDTH = 1.5  # m : câble, perches et piste de montée
GUIDE_NEW = [(18.0, 300.0), (-40.0, 200.0), (-20.0, 100.0), (4.0, 8.0)]
SLOPE_HALF_WIDTH = 40 / S / 2  # piste bleue : 40 studs (World.SlopeWidths.Blue)
# Zones proposées : couloir Lift élargi de x = 40 à x = 20 (la bande x 20..40 est déjà plate dans le relief) + pied de
# la gare aval sur l'axe.
ZONE_CHANGES = {"lift_min_x": 20.0, "foot": ((14.0, -20.0), (26.0, 0.0))}
# Emplacements et vestiges désactivés pour un nouveau départ (gardés pour les anciens profils et les specs).
DISABLED_SPOTS = {"Rental_A", "Shop_3"}
DISABLED_HERITAGE = {"StationSign", "Buvette"}  # le portique (drapeau) ; la buvette devient le café, déplacée


# ---------------------------------------------------------------------------------------------------------------
# 2. Lecture du code
def facade_swap(rot):
    return rot % 12 == 6


def parse_spots(src):
    spots = {}
    for m in re.finditer(r'spot\("(\w+)", "(\w+)", (-?[\d.]+), (-?[\d.]+), (\d+), (\d+), (\d+), "(\w+)"\)', src):
        sid, fam, x, z, rot, sx, sz, place = m.groups()
        x, z, rot, sx, sz = float(x), float(z), int(rot), float(sx) / S, float(sz) / S
        w, d = (sz, sx) if facade_swap(rot) else (sx, sz)
        spots[sid] = (x, z, w, d, place)
    return spots


def parse_zones(src):
    zones = []
    block = src.split("Zones = {", 1)[1].split("\n\t},", 1)[0]
    for m in re.finditer(r'kind = "(\w+)", min = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\), max = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\)', block):
        k, a, b, c, d = m.groups()
        zones.append((k, (float(a), float(b)), (float(c), float(d))))
    return zones


def parse_gate(src):
    m = re.search(r'Gate = villageBuilding\("Gate", \{ villageSite\((-?[\d.]+), (-?[\d.]+), (\d+), (\d+), (\d+), \d+\)', src)
    x, z, rot, w, d = m.groups()
    return float(x), float(z), float(w) / S, float(d) / S


def parse_heritage(src):
    out = {}
    specs = src.split("Specs = {", 1)[1]
    for m in re.finditer(r'(\w+) = \{\s*\n\s*id = "(\w+)",(.*?)\n\t\t\},', specs, re.S):
        body = m.group(3)
        x = re.search(r"\bx = (-?[\d.]+)", body)
        z = re.search(r"\bz = (-?[\d.]+)", body)
        size = re.search(r"size = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\)", body)
        rot = re.search(r"rotDeg = (-?[\d.]+)", body)
        if not (x and z):
            continue
        sx, sz = (float(size.group(1)), float(size.group(2))) if size else (24.0, 16.0)  # Buvette : Buildings.Cafe
        r = abs(float(rot.group(1))) if rot else 0.0
        w, d = (sz / S, sx / S) if abs(r - 90) < 1 else (sx / S, sz / S)
        out[m.group(2)] = (float(x.group(1)), float(z.group(1)), w, d)
    return out


def parse_skill_visuals(src):
    out = []
    # Seulement l'ancrage FIXE (F = "Fixed") : les autres (gare aval, toit, piste) suivent leur objet.
    for m in re.finditer(r'v\("(MET_[\w]+)",\s*[^,]+,\s*(\w+),\s*(-?[\d.]+),\s*(-?[\d.]+),', src):
        if m.group(2) == "F":
            out.append((m.group(1), float(m.group(3)), float(m.group(4))))
    return out


def load_mirror():
    module = types.ModuleType("massif_relief")
    exec(compile(read(MIRROR), MIRROR, "exec"), module.__dict__)
    return module


# ---------------------------------------------------------------------------------------------------------------
# 3. Géométrie
def rect_bounds(r):
    cx, cz, w, d = r[:4]
    return cx - w / 2, cz - d / 2, cx + w / 2, cz + d / 2


def rect_gap(a, b):
    ax0, az0, ax1, az1 = rect_bounds(a)
    bx0, bz0, bx1, bz1 = rect_bounds(b)
    dx = max(bx0 - ax1, ax0 - bx1, 0.0)
    dz = max(bz0 - az1, az0 - bz1, 0.0)
    overlap = ax0 < bx1 and bx0 < ax1 and az0 < bz1 and bz0 < az1
    return -1.0 if overlap else math.hypot(dx, dz)


def point_rect_distance(p, r):
    x0, z0, x1, z1 = rect_bounds(r)
    dx = max(x0 - p[0], 0.0, p[0] - x1)
    dz = max(z0 - p[1], 0.0, p[1] - z1)
    return math.hypot(dx, dz)


def seg_point_distance(a, b, p):
    ax, az = a
    bx, bz = b
    vx, vz = bx - ax, bz - az
    l2 = vx * vx + vz * vz
    t = 0.0 if l2 < 1e-12 else max(0.0, min(1.0, ((p[0] - ax) * vx + (p[1] - az) * vz) / l2))
    return math.hypot(p[0] - (ax + vx * t), p[1] - (az + vz * t))


def sample(a, b, step):
    n = max(1, math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
    return [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n + 1)]


def seg_rect_distance(a, b, r):
    # échantillonnage fin (0,25 m) : suffisant pour des marges d'un mètre
    return min(point_rect_distance(p, r) for p in sample(a, b, 0.25))


def seg_seg_distance(a1, a2, b1, b2):
    return min(seg_point_distance(b1, b2, p) for p in sample(a1, a2, 0.5))


def in_rect(p, mn, mx, eps=1e-9):
    return mn[0] - eps <= p[0] <= mx[0] + eps and mn[1] - eps <= p[1] <= mx[1] + eps


def in_zones(p, zones, kind):
    return any(k == kind and in_rect(p, mn, mx) for k, mn, mx in zones)


def proposed_zones(zones):
    out = []
    for k, mn, mx in zones:
        if k == "Lift" and mn == (40.0, 0.0):
            mn = (ZONE_CHANGES["lift_min_x"], mn[1])
        out.append((k, mn, mx))
    foot = ZONE_CHANGES["foot"]
    out.append(("Lift", foot[0], foot[1]))
    return out


# ---------------------------------------------------------------------------------------------------------------
def main():
    tsrc = read(TEMPLATE)
    zones = parse_zones(tsrc)
    spots = parse_spots(tsrc)
    gate = parse_gate(tsrc)
    heritage = parse_heritage(read(HERITAGE))
    visuals = parse_skill_visuals(read(SKILL_VISUALS))
    M = load_mirror()
    print(f"Lu : {len(zones)} zones, {len(spots)} emplacements, {len(heritage)} vestiges, {len(visuals)} décors fixes de l'arbre ; miroir {M.T['ReliefVersion']}")
    check("zones lues = zones du miroir du relief", [(mn, mx) for _, mn, mx in zones] == [tuple(map(tuple, z)) for z in M.T["Zones"]])
    new_zones = proposed_zones(zones)
    building = [(mn, mx) for k, mn, mx in zones if k == "Building"][0]

    # 1. Zone Building
    print("\n1. Zone Building et relief des éléments posés")
    for name, r in NEW_RECTS.items():
        x0, z0, x1, z1 = rect_bounds(r)
        inside = in_rect((x0, z0), *building) and in_rect((x1, z1), *building)
        if name.startswith("Arrêt"):
            hs = [M.relief_sculpt_meters(x, z, M.relief_height_meters(x, z), 1) for x, z in
                  ((x0, z0), (x1, z0), (x0, z1), (x1, z1), (r[0], r[1]))]
            check(f"{name} : hors zone Building (z {z0:.1f} à {z1:.1f}), sol plat", max(abs(h) for h in hs) <= 0.1,
                  f"hauteurs {min(hs):.3f} à {max(hs):.3f} m")
        else:
            check(f"{name} dans la zone Building", inside, f"x {x0:.1f} à {x1:.1f}, z {z0:.1f} à {z1:.1f}")
    for name, (cx, cz, rad) in NEW_DISCS.items():
        check(f"{name} dans la zone Building", in_rect((cx - rad, cz - rad), *building) and in_rect((cx + rad, cz + rad), *building))
    check("Apparition dans la zone Building", in_rect(SPAWN, *building))

    # 2. Chevauchements
    print("\n2. Chevauchements (marge 1 m entre emprises posées)")
    placed = dict(NEW_RECTS)
    for name, (cx, cz, rad) in NEW_DISCS.items():
        placed[name] = (cx, cz, 2 * rad, 2 * rad)
    names = list(placed)
    worst = []
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            if ("pilier" in a and "pilier" in b) or {a, b} == {"Guichet", "Tapis de service"}:
                continue
            if a in NEW_DISCS and b in NEW_DISCS:
                (ax, az, ar), (bx, bz, br) = NEW_DISCS[a], NEW_DISCS[b]
                g = math.dist((ax, az), (bx, bz)) - ar - br
            else:
                g = rect_gap(placed[a], placed[b])
            if g < 1.0:
                worst.append(f"{a} / {b} ({g:.2f} m)")
    check("éléments du début entre eux", not worst, "; ".join(worst))
    kept = {k: v for k, v in spots.items() if v[4] == "Front" and k not in DISABLED_SPOTS}
    bad = []
    for sid, (x, z, w, d, _) in kept.items():
        for name, r in placed.items():
            g = rect_gap((x, z, w, d), r)
            if g < 2.0:
                bad.append(f"{sid} / {name} ({g:.2f} m)")
    check("emplacements gardés du front de neige à 2 m au moins", not bad, "; ".join(bad))
    for sid in sorted(DISABLED_SPOTS):
        x, z, w, d, _ = spots[sid]
        hits = [n for n, r in placed.items() if rect_gap((x, z, w, d), r) < 2.0]
        hits += [a[0] for a in ALLEYS if seg_rect_distance(a[1], a[2], (x, z, w, d)) < a[3]]
        print(f"   désactivé {sid} ({x:g} ; {z:g}) : gêne {', '.join(hits) if hits else '(rien : désactivé pour libérer le chemin)'}")
    badh = []
    for hid, r in heritage.items():
        if hid in DISABLED_HERITAGE:
            continue
        for name, pr in placed.items():
            if rect_gap(r, pr) < 2.0:
                badh.append(f"{hid} / {name}")
    check("vestiges gardés à 2 m au moins", not badh, "; ".join(badh))
    check("porte du village (Gate) à 2 m au moins de l'arrêt", rect_gap(gate, NEW_RECTS["Arrêt de la navette (quai)"]) >= 2.0,
          f"écart {rect_gap(gate, NEW_RECTS['Arrêt de la navette (quai)']):.2f} m")
    bada = []
    for label, a, b, hw in ALLEYS:
        for name, r in placed.items():
            if (label, name) in ALLEY_ENDS_AT:
                continue
            d = seg_rect_distance(a, b, r)
            if d < hw:
                bada.append(f"{label} / {name} ({d:.2f} m < {hw} m)")
        for sid, (x, z, w, d0, _) in kept.items():
            d = seg_rect_distance(a, b, (x, z, w, d0))
            if d < hw:
                bada.append(f"{label} / {sid} ({d:.2f} m)")
    check("allées des skieurs hors des emprises", not bada, "; ".join(bada))

    # 3. Apparition
    print("\n3. Apparition")
    near = [n for n, r in placed.items() if point_rect_distance(SPAWN, r) < SPAWN_CLEAR_M and not n.startswith("Plaque")]
    check(f"disque libre de {SPAWN_CLEAR_M:.1f} m autour de l'apparition", not near, ", ".join(near))
    print(f"   apparition -> arche {abs(SPAWN[1] + 82):.1f} m ; -> plaque OpenSlope {math.dist(SPAWN, (20, -93)):.1f} m ;"
          f" -> plaque skieurs {math.dist(SPAWN, (8.5, -79)):.1f} m")

    # 4. Téléski
    print("\n4. Téléski (ligne fixe)")
    pts = sample(LIFT_BOTTOM, LIFT_TOP, 8.0)
    check("ligne dans les zones Lift proposées (échantillons de 8 m)", all(in_zones(p, new_zones, "Lift") for p in pts))
    out_now = [p for p in pts if not in_zones(p, zones, "Lift")]
    check("ligne HORS des zones actuelles (il faut bien les changer)", len(out_now) > 0, f"{len(out_now)} échantillons sur {len(pts)} hors zone aujourd'hui")
    hb = M.relief_height_meters(*LIFT_BOTTOM)
    ht = M.relief_height_meters(*LIFT_TOP)
    flat = math.dist(LIFT_BOTTOM, LIFT_TOP)
    length = math.hypot(flat, ht - hb)
    check("longueur 3D 150 à 350 m, dénivelé >= 4 m", 150 <= length <= 350 and ht - hb >= 4,
          f"{length:.1f} m, dénivelé {ht - hb:.1f} m")
    gs = math.dist(GUIDE_NEW[0], LIFT_TOP)
    ge = math.dist(GUIDE_NEW[-1], LIFT_BOTTOM)
    check("liaison : départ <= 30 m de la gare amont, arrivée <= 30 m de la gare aval", gs <= 30 and ge <= 30,
          f"{gs:.1f} m et {ge:.1f} m")
    clear = min(seg_seg_distance(LIFT_BOTTOM, LIFT_TOP, GUIDE_NEW[i], GUIDE_NEW[i + 1]) for i in range(len(GUIDE_NEW) - 1))
    margin = clear - SLOPE_HALF_WIDTH - LIFT_HALF_WIDTH
    check("ruban de la piste conseillée et téléski séparés de 2 m au moins", margin >= 2.0,
          f"axe à axe {clear:.1f} m, bord à bord {margin:.1f} m")
    old_end = (18.0, 15.0)
    old_clear = seg_point_distance(LIFT_BOTTOM, LIFT_TOP, old_end) - SLOPE_HALF_WIDTH - LIFT_HALF_WIDTH
    print(f"   pour mémoire, fin de piste actuelle (18 ; 15) : bord à bord {old_clear:.1f} m (croisement) ;"
          f" liaison {math.dist(old_end, LIFT_BOTTOM):.1f} m")
    for z in (0, 15, 40, 130, 247):
        t = (z - LIFT_BOTTOM[1]) / (LIFT_TOP[1] - LIFT_BOTTOM[1])
        print(f"   ligne à z = {z} m : x = {LIFT_BOTTOM[0] + t * (LIFT_TOP[0] - LIFT_BOTTOM[0]):.1f} m")

    # 5. Piste conseillée
    print("\n5. Piste conseillée proposée")
    sp = []
    for i in range(len(GUIDE_NEW) - 1):
        sp += sample(GUIDE_NEW[i], GUIDE_NEW[i + 1], 8.0)
    check("tous les échantillons dans la zone Slope", all(in_zones(p, zones, "Slope") for p in sp))
    L = 0.0
    hs = [M.relief_height_meters(*p) for p in GUIDE_NEW]
    for i in range(len(GUIDE_NEW) - 1):
        L += math.hypot(math.dist(GUIDE_NEW[i], GUIDE_NEW[i + 1]), hs[i] - hs[i + 1])
    check("longueur 150 à 400 m, chaque segment descend", 150 <= L <= 400 and all(hs[i] > hs[i + 1] - 1e-6 for i in range(len(hs) - 1)),
          f"{L:.1f} m, hauteurs {', '.join(f'{h:.1f}' for h in hs)}")

    # 6. Relief inchangé
    print("\n6. Relief : zones actuelles contre zones proposées (grille de 4 m, vallées 1 et 6)")
    zones_now = [list(z) for z in M.T["Zones"]]
    worst_d = 0.0
    count = 0
    for valley in (1, 6):
        for ix in range(-50, 51):
            for iz in range(-100, 111):
                x, z = ix * 4.0, iz * 4.0
                M.T["Zones"] = zones_now
                h0 = M.relief_sculpt_meters(x, z, M.relief_height_meters(x, z), valley)
                M.T["Zones"] = [(mn, mx) for _, mn, mx in new_zones]
                h1 = M.relief_sculpt_meters(x, z, M.relief_height_meters(x, z), valley)
                worst_d = max(worst_d, abs(h1 - h0))
                count += 1
        M.T["Zones"] = zones_now
    check("aucune hauteur ne change (écart max <= 1e-9 m)", worst_d <= 1e-9, f"{count} points, écart max {worst_d:.2e} m")

    # 7. Décors de l'arbre à déplacer
    print("\n7. Décors de l'arbre (SkillVisuals) en conflit avec le plan (à déplacer au lot 1)")
    moved = []
    for model, x, z in visuals:
        hits = [n for n, r in placed.items() if point_rect_distance((x, z), r) < 2.0]
        if math.dist((x, z), PLACE[:2]) < PLACE[2]:
            hits.append("place")
        hits += [a[0] for a in ALLEYS if seg_point_distance(a[1], a[2], (x, z)) < a[3]]
        if hits:
            moved.append((model, x, z, hits))
    print(f"   {len(moved)} décors sur {len(visuals)} :")
    for model, x, z, hits in moved:
        if VERBOSE or len(moved) <= 40:
            print(f"   - {model} ({x:g} ; {z:g}) : {', '.join(sorted(set(hits)))}")

    print("\n" + ("TOUT TIENT" if not failures else f"{len(failures)} ÉCHEC(S)"))
    return 0 if not failures else 1


if __name__ == "__main__":
    sys.exit(main())
