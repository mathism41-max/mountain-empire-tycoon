"""Génère les 10 plans de station vus de dessus (DEC-098, docs/design/MODELES_STATION.md §8 ligne Art, annexes A et B,
§9 bis) : emplacements de décor typés (positions, crans, étapes, porteur, importance) et quartiers de renommée.

Propriétaire : art-blender-artist. Python 3 standard (pas de Blender) :
    py -3 -I -X utf8 tools/blender/station_plans.py
Sorties (une par plan, format proposé au Lead pour Config/StationModels) :
    assets/plans/station_models/plan_XX_<Id>.json   (source, relue par check_station_plans.py et render_station_plans.py)
    assets/plans/station_models/plan_XX_<Id>.luau   (même contenu en table Luau compacte, à coller ou à requérir)
    assets/plans/station_models/story_reserves.json (lieux d'histoire et réserves proposés, mêmes dans les 10 plans)
Ce script ne choisit AUCUN nombre : types, nombres par étape, bâtiments, sites A/B et pistes viennent de
tools/validation/economy_station_models_check.py (lu, jamais recopié) ; les obstacles viennent de
check_station_plans.py (Config lue en lecture seule). Il ne fait que PLACER, de façon déterministe.

Méthode de placement, étape par étape (E0 à E8), pour chaque plan :
 1. E0 : les 7 décors du Réveil aux places fixes de ValleyTemplate.Spots (communs aux 10 plans).
 2. Lieux de beauté qui ouvrent à l'étape : leurs 5 types garantis à moins de 30 m d'abord (contrôle B1).
 3. Kits rattachés aux bâtiments qui ouvrent à l'étape (annexe B) : « Porte » (banc, lampadaire, petit décor ou
    sapin, au bord de la façade, hors du parvis de la porte) et « Terrasse » (2 transats, parasol, guirlande le long de
    la façade) ; ils suivent le bâtiment quand le plan le déplace.
 4. Le reste, rattaché au plan (« Allée », « Bosquet », « Place ») : recherche en anneaux autour des foyers de l'étape,
    en tournant d'un foyer à l'autre ; les gros objets d'abord (monument, igloo, grand sapin).
Chaque position est refusée si elle touche un obstacle (bâtiment + parvis, rue, place, allée, réserve, vestige, lieu
d'histoire, quartier, voie ferrée...) ou un autre emplacement : le contrôle refait tout cela indépendamment.
"""

from __future__ import annotations

import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_station_plans as C  # noqa: E402

ECO = C.ECO
ROOT = C.ROOT
OUT = C.PLAN_DIR
S = C.S

# Noms (narration, CARNET_PLANS_EMILE §3.1, retenus par le Studio Director le 2026-12-09) : plans 1 et 3 renommés.
NAMES = {"Heritage": ("Autour du guichet", "Around the Ticket Booth"),
         "BuvetteStreet": ("La rue de la buvette", "Café Street"),
         "OldStation": ("Côté vieille gare", "Old Station Side"),
         "TwoBanks": ("Les deux rives", "The Two Banks"),
         "FirHamlets": ("Les hameaux des sapins", "Fir Hamlets"),
         "Perched": ("La station perchée", "High Perch Resort"),
         "GrandRue": ("La Grand-Rue", "Main Street"),
         "VillageSquare": ("La place du village", "Village Square"),
         "Lights": ("Le village des lumières", "Village of Lights"),
         "WholeValley": ("La vallée entière", "The Whole Valley")}
STYLE = {"Heritage": "patrimoine", "BuvetteStreet": "bois", "OldStation": "patrimoine", "TwoBanks": "bois",
         "FirHamlets": "givre", "Perched": "givre", "GrandRue": "lumière", "VillageSquare": "bois", "Lights": "lumière",
         "WholeValley": "givre"}

# Quartiers de renommée (§9 bis ; paliers 6-7 sur les bords du village, 8-10 dans le bas de la vallée, réponse 1 du
# créateur) : (palier -> (centre, disposition)) par plan. Dispositions : « row » = 2 rangées de 4 face à face sur une
# ruelle est-ouest ; « rowz » = la même tournée d'un quart (ruelle nord-sud) ; « cluster » = 8 maisons autour d'une
# petite place (3 + 3 + 1 + 1).
VE_L, VE_R = (-100.0, -253.0), (100.0, -253.0)      # terrasse plate, bords gauche et droit (entre lac / refuge et lotissements)
VL_L, VL_R = (-96.0, -318.0), (96.0, -318.0)        # bas du village, au-dessus de la gare
B_L, B_C, B_R = (-100.0, -393.0), (0.0, -393.0), (100.0, -393.0)  # bas de la vallée, sous la voie ferrée
QUARTERS = {
    "Heritage": {6: (VE_R, "row"), 7: (VE_L, "row"), 8: (B_L, "row"), 9: (B_C, "row"), 10: (B_R, "row")},
    "BuvetteStreet": {6: (VE_L, "row"), 7: (VE_R, "row"), 8: (B_R, "row"), 9: (B_C, "row"), 10: (B_L, "cluster")},
    "OldStation": {6: (VL_L, "cluster"), 7: (VE_L, "row"), 8: (B_L, "cluster"), 9: (B_C, "row"), 10: (B_R, "row")},
    "TwoBanks": {6: (VE_L, "row"), 7: (VL_R, "row"), 8: (B_R, "row"), 9: (B_C, "cluster"), 10: (B_L, "row")},
    "FirHamlets": {6: (VL_L, "cluster"), 7: (VL_R, "cluster"), 8: (B_L, "cluster"), 9: (B_C, "cluster"), 10: (B_R, "cluster")},
    "Perched": {6: (VE_R, "row"), 7: (VL_R, "cluster"), 8: (B_R, "cluster"), 9: (B_C, "row"), 10: (B_L, "row")},
    "GrandRue": {6: (VL_R, "row"), 7: (VL_L, "row"), 8: (B_L, "row"), 9: (B_C, "row"), 10: (B_R, "row")},
    "VillageSquare": {6: (VL_R, "cluster"), 7: (VL_L, "cluster"), 8: (B_C, "cluster"), 9: (B_R, "row"), 10: (B_L, "row")},
    "Lights": {6: (VL_L, "row"), 7: (VL_R, "row"), 8: (B_C, "row"), 9: (B_L, "rowz"), 10: (B_R, "rowz")},
    "WholeValley": {6: (VE_L, "row"), 7: (VE_R, "row"), 8: (B_L, "cluster"), 9: (B_C, "row"), 10: (B_R, "cluster")},
}
H = C.HOUSE_STUDS / S  # 9,6 m


def quarter(tier, center, layout, mid):
    cx, cz = center
    houses, lanes = [], []
    if layout in ("row", "rowz"):
        offs = (-19.5, -6.5, 6.5, 19.5)
        for k, o in enumerate(offs):
            if layout == "row":
                houses.append((cx + o, cz + 7.3, 0))
                houses.append((cx + o, cz - 7.3, 12))
            else:
                houses.append((cx - 7.3, cz + o, 18))
                houses.append((cx + 7.3, cz + o, 6))
        lanes.append((cx - 26, cz - 2, cx + 26, cz + 2) if layout == "row" else (cx - 2, cz - 26, cx + 2, cz + 26))
    else:  # cluster
        for o in (-12.0, 0.0, 12.0):
            houses.append((cx + o, cz + 11.0, 0))
            houses.append((cx + o, cz - 11.0, 12))
        houses.append((cx - 17.0, cz, 18))
        houses.append((cx + 17.0, cz, 6))
        lanes += [(cx - 12.5, cz - 2, cx + 12.5, cz + 2), (cx - 2, cz - 6.2, cx + 2, cz + 6.2)]
    out = []
    for k, (x, z, rot) in enumerate(houses, 1):
        out.append(dict(id=f"Q{tier}_{k}", x=round(x, 2), z=round(z, 2), rot=rot, variant=f"Q{tier}_{'AB'[k % 2]}"))
    return dict(tier=tier, name=C.QUARTER_NAMES[tier], layout=layout, center=[cx, cz], houses=out,
                lanes=[[round(v, 2) for v in ln] for ln in lanes])


# ---------------------------------------------------------------------------------------------------------------
STAGE_AREAS = {
    "E1": ["front"], "E2": ["front", "village"], "E3": ["front", "altbar", "forest_left", "forest_right"],
    "E4": ["front", "village"], "E5": ["altbar", "forest_left", "forest_right", "upper_left"],
    "E6": ["village"], "E7": ["summit", "village"], "E8": ["village", "bottom"],
}
BIG_FIRST = ["Monument", "Arch", "Igloo", "BigFir", "Fir", "Snowman", "SmallDecor", "Deckchair", "Bench", "Flag",
             "Parasol", "Lamp", "PathLight", "Garland"]
PORTE = ["Bench", "Lamp", "SmallDecor", "Fir"]
TERRASSE = ["Deckchair", "Deckchair", "Parasol", "Garland", "Lamp"]
ARCH_SPOT = (32.8, -45.0, 0)  # au-dessus de l'allée A2 (guichet -> téléski) : seuls les piliers touchent le sol


class Placer:
    def __init__(self, plan):
        self.plan = plan
        self.obstacles = C.all_obstacles(plan)
        self.slots = []
        self.rects = []  # (rect, slot)
        self.used_facades = set()
        self.count = {}

    def free(self, r, t, skip_alleys=False):
        r = (r[0] - 0.05, r[1] - 0.05, r[2] + 0.05, r[3] + 0.05)  # marge d'arrondi (positions écrites au cm)
        for rr, _ in self.rects:
            if r[0] - 0.5 < rr[2] and rr[0] - 0.5 < r[2] and r[1] - 0.5 < rr[3] and rr[1] - 0.5 < r[3]:
                if C.rect_gap(r, rr) < 0.5:
                    return False
        if t == "Arch":
            return all(C.clear_of(p, self.obstacles) is None for p in C.arch_posts(dict(x=(r[0] + r[2]) / 2,
                       z=(r[1] + r[3]) / 2, rot=0, type="Arch"))) and C.clear_of(r, self.obstacles, True) is None
        return C.clear_of(r, self.obstacles) is None

    def story_ok(self, r, t):
        """Critère 20 tel que le teste tests/unit/StationModels.spec.luau : centre de l'emplacement à au moins
        marge + demi-diagonale de l'emprise de chaque point fixe de l'histoire (QA 2026-12-09, Arch_01 du plan 5)."""
        cx, cz = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
        w, d = C.type_size_m(t)
        rad = math.hypot(w, d) / 2 + 0.01
        for ob in self.obstacles:
            if ob["cat"] != "story":
                continue
            g = ob["geom"]
            if ob["kind"] == "disc":
                free = math.dist((cx, cz), g[0]) - g[1]
            elif ob["kind"] == "seg":
                (ax, az), (bx, bz), h = g
                vx, vz = bx - ax, bz - az
                tt = max(0.0, min(1.0, ((cx - ax) * vx + (cz - az) * vz) / max(vx * vx + vz * vz, 1e-9)))
                free = math.dist((cx, cz), (ax + vx * tt, az + vz * tt)) - h
            else:
                dx = max(g[0] - cx, 0.0, cx - g[2])
                dz = max(g[1] - cz, 0.0, cz - g[3])
                free = math.hypot(dx, dz) - ob["gap"]
            if free < rad:
                return False
        return True

    def add(self, t, x, z, rot, stage, host, kit, **extra):
        self.count[t] = self.count.get(t, 0) + 1
        s = dict(id=f"{t}_{self.count[t]:02d}", type=t, x=round(x, 2), z=round(z, 2), rot=rot, stage=stage, host=host,
                 kit=kit)
        s.update(extra)
        self.slots.append(s)
        if t != "Garland":
            self.rects.append((C.slot_rect(s), s))
        return s

    def try_put(self, t, x, z, rot, stage, host, kit, areas):
        w, d = C.type_size_m(t)
        r = C.rect_c(x, z, w, d, rot)
        if not any(C.inside(r, C.AREAS[a]) for a in areas):
            return None
        if not self.free(r, t):
            return None
        return self.add(t, x, z, rot, stage, host, kit)

    def relocate_story(self, ring_fn):
        """Critère 20 (QA 2026-12-09) : un emplacement déjà posé dont le centre est trop près d'un point fixe de
        l'histoire au sens du test Luau est déplacé APRÈS coup vers la place libre la plus proche (mêmes zones de son
        étape, même cran, libre de tout obstacle et de tous les autres emplacements) ; les autres ne bougent pas.
        Renvoie [(id, ancienne position, nouvelle position)]."""
        moved = []
        for rect, s in list(self.rects):
            if self.story_ok(rect, s["type"]):
                continue
            t, w_d = s["type"], C.type_size_m(s["type"])
            self.rects = [(rr, ss) for rr, ss in self.rects if ss is not s]
            areas = STAGE_AREAS[s["stage"]]
            for x, z in ring_fn((s["x"], s["z"])):
                x, z = round(x, 2), round(z, 2)
                r = C.rect_c(x, z, w_d[0], w_d[1], s["rot"])
                if any(C.inside(r, C.AREAS[a]) for a in areas) and self.free(r, t) and self.story_ok(r, t):
                    moved.append((s["id"], (s["x"], s["z"]), (x, z)))
                    s["x"], s["z"] = x, z
                    self.rects.append((r, s))
                    break
            else:
                raise SystemExit(f"{self.plan['id']} : pas de place libre pour {s['id']} hors des points fixes")
        return moved


def face_rot(dx, dz):
    """Cran dont la façade regarde vers (dx, dz)."""
    if abs(dx) > abs(dz):
        return 18 if dx > 0 else 6
    return 12 if dz > 0 else 0


def perimeter(b, t, sides=("front", "left", "right", "back")):
    """Positions au bord d'un bâtiment (repère u le long de la façade, v vers l'extérieur), dans l'ordre de préférence."""
    bid, fam, x, z, rot, w, d, _ = b
    fx, fz = C.facade(rot)
    rx, rz = -fz, fx
    sw, sd = C.type_size_m(t)
    half = max(sw, sd) / 2
    out = []
    for side in sides:
        if side == "front":
            for v in (d / 2 + 1.0 + half, d / 2 + 2.6 + half):
                u0 = 2.0 + half + 0.6  # hors du parvis (4 m de large)
                u = u0
                while u <= w / 2 + 3.0:
                    out += [(u, v), (-u, v)]
                    u += 1.6
        elif side in ("left", "right"):
            sgn = -1 if side == "left" else 1
            v = d / 2 - half
            while v >= -d / 2 + half:
                out.append((sgn * (w / 2 + 1.0 + half), v))
                v -= 2.0
        else:
            u = 0.0
            while u <= w / 2:
                out += [(u, -(d / 2 + 1.0 + half)), (-u, -(d / 2 + 1.0 + half))]
                u += 2.0
    return [(x + rx * u + fx * v, z + rz * u + fz * v) for u, v in out]


def ring(focus, rmin=3.0, rmax=70.0, step=1.5, n0=16, phase=0.0):
    r = rmin
    while r <= rmax:
        n = max(n0, int(2 * math.pi * r / 2.0))
        for k in range(n):
            a = phase + 2 * math.pi * k / n
            yield focus[0] + r * math.cos(a), focus[1] + r * math.sin(a)
        r += step


def stage_foci(plan, stage, blist):
    by_fam = {b[1]: b for b in blist}
    mid = plan["id"]
    q = {qq["tier"]: tuple(qq["center"]) for qq in plan["quarters"]}

    def pos(fam):
        b = by_fam[fam]
        return (b[2], b[3])
    foci = {
        "E1": [pos("Rental"), pos("Photo"), pos("Lockers"), pos("Wine"), pos("Sled"), (60.0, -70.0), (40.0, -25.0)],
        "E2": [(-100.0, -25.0), (-20.0, -150.0), (20.0, -150.0), (22.0, -195.0), (-22.0, -195.0), (0.0, -125.0)],
        "E3": [pos("School"), pos("AltBar"), pos("Treehouse")],
        "E4": [pos("Hotel"), pos("Resto"), pos("Rink"), pos("Inn")],
        "E5": [pos("AltBar"), (-175.0, 400.0), (150.0, 250.0), (150.0, 380.0), (-175.0, 200.0)],
        "E6": [(-24.0, -172.6), (24.0, -172.6), (-24.0, -282.0), (24.0, -282.0), (-82.0, -172.6), (82.0, -172.6),
               q[6], pos("Igloo")],
        "E7": [(-22.0, 515.0), (22.0, 515.0), (-110.0, -240.0), q[7]],
        "E8": [(105.0, -245.0), q[8], q[9], q[10], pos("Station")],
    }[stage]
    extra = {  # l'idée de chaque plan : où le décor du plan se resserre
        ("BuvetteStreet", "E1"): [(40.0, -72.0), (30.0, -80.0)],
        ("BuvetteStreet", "E2"): [(-20.0, -150.0), (20.0, -175.0)],
        ("OldStation", "E1"): [(-110.0, -45.0), (-95.0, -90.0)],
        ("TwoBanks", "E2"): [(-20.0, -160.0), (20.0, -160.0)],
        ("FirHamlets", "E1"): [(-140.0, -100.0), (140.0, -8.0)],
        ("FirHamlets", "E2"): [(-140.0, -140.0), (140.0, -140.0)],
        ("Perched", "E3"): [pos("AltBar")], ("Perched", "E5"): [pos("AltBar")],
        ("GrandRue", "E2"): [(9.0, -140.0), (-9.0, -150.0)], ("GrandRue", "E4"): [(9.0, -265.0), (-9.0, -300.0)],
        ("VillageSquare", "E2"): [(-24.0, -200.0), (24.0, -236.0)], ("VillageSquare", "E4"): [(0.0, -242.0)],
        ("Lights", "E1"): [(10.0, -80.0), (45.0, -40.0)], ("Lights", "E2"): [(8.0, -160.0), (-8.0, -185.0)],
        ("WholeValley", "E7"): [(-140.0, -300.0)], ("WholeValley", "E8"): [(140.0, -300.0), (-140.0, -330.0)],
    }.get((mid, stage), [])
    return extra + foci


def openings(plan, blist):
    """Bâtiments dont le kit s'ouvre à chaque étape : [(bâtiment, kit)]."""
    by_fam = {b[1]: b for b in blist}
    buv = ("Heritage_Buvette", "Buvette", 60.0, -71.0, 0, 14.0, 14.0, "Front")
    vill = {b[1]: b for b in blist if b[0].startswith("Village_")}
    c = C.config()
    refuge = [r for n, r, _ in c["after"] if n == "Refuge"][0]
    lake = [r for n, r, _ in c["after"] if n == "Lake"][0]
    refuge_b = ("Refuge", "Refuge", (refuge[0] + refuge[1]) / 2, (refuge[2] + refuge[3]) / 2, 18,
                refuge[3] - refuge[2], refuge[1] - refuge[0], "Village")
    lake_b = ("Lake", "Lake", (lake[0] + lake[1]) / 2, (lake[2] + lake[3]) / 2, 6, lake[3] - lake[2], lake[1] - lake[0],
              "Village")
    q_houses = {}
    for q in plan["quarters"]:
        hs = []
        for h in q["houses"][:4:3] + q["houses"][1:2]:
            hs.append((f"Q{q['tier']}", "Quarter", h["x"], h["z"], h["rot"], H, H, "Village"))
        q_houses[q["tier"]] = hs
    return {
        "E1": [(by_fam["Rental"], PORTE), (buv, TERRASSE), (by_fam["Photo"], PORTE), (by_fam["Lockers"], PORTE),
               (by_fam["Wine"], PORTE), (by_fam["Groomer"], PORTE), (by_fam["Sled"], PORTE)],
        "E2": [(vill["Cafe"], TERRASSE), (vill["Shop1"], PORTE), (vill["Shop2"], PORTE), (vill["Shop3"], PORTE),
               (vill["Rescue"], PORTE)],
        "E3": [(by_fam["AltBar"], TERRASSE), (by_fam["School"], PORTE), (by_fam["Treehouse"], PORTE)],
        "E4": [(by_fam["Hotel"], PORTE), (vill["Resto"], TERRASSE), (vill["Inn"], PORTE), (vill["Rink"], PORTE)],
        "E5": [],
        "E6": [(vill["Lodge1"], PORTE), (vill["Lodge2"], PORTE), (vill["Lodge3"], PORTE), (vill["Igloo"], PORTE)]
        + [(h, PORTE) for h in q_houses[6]],
        "E7": [(refuge_b, TERRASSE)] + [(h, PORTE) for h in q_houses[7]],
        "E8": [(lake_b, TERRASSE), (vill["Station"], PORTE)] + [(h, PORTE) for t in (8, 9, 10) for h in q_houses[t]],
    }


def garland_on(pl, b, stage, host, kit):
    """Guirlande le long de la façade d'un bâtiment (portée 7 m, 0,3 m devant le mur), une par façade."""
    bid, fam, x, z, rot, w, d, _ = b
    if bid in pl.used_facades or w < 7.5:
        return None
    fx, fz = C.facade(rot)
    rx, rz = -fz, fx
    v = d / 2 + 0.3
    a = (round(x + rx * -3.5 + fx * v, 2), round(z + rz * -3.5 + fz * v, 2))
    bb = (round(x + rx * 3.5 + fx * v, 2), round(z + rz * 3.5 + fz * v, 2))
    seg_r = (min(a[0], bb[0]), min(a[1], bb[1]), max(a[0], bb[0]), max(a[1], bb[1]))
    for o in pl.obstacles:
        if o["cat"] in ("story", "rail") and C.ob_dist(o, seg_r) < o["gap"]:
            return None
    pl.used_facades.add(bid)
    return pl.add("Garland", (a[0] + bb[0]) / 2, (a[1] + bb[1]) / 2, rot, stage, host, kit, a=list(a), b=list(bb))


def place_plan(mid):
    spec = C.model_spec(mid)
    order = [m[0] for m in ECO.MODELS].index(mid) + 1
    fams = spec[4].split()
    plan = dict(id=mid, order=order, name=NAMES[mid][0], name_en=NAMES[mid][1], unlock=spec[2],
                fallback_tier=spec[3], style=STYLE[mid],
                buildings={f: fams[i] for i, f in enumerate(ECO.FAMILY_ORDER)},
                village_sites=C.chosen_village_sites(spec[5]),
                slopes={"1": spec[6][0], "2": spec[6][1], "3": spec[6][2]},
                quarters=[quarter(t, c, lay, mid) for t, (c, lay) in sorted(QUARTERS[mid].items())])
    blist = C.building_list(plan)
    pl = Placer(plan)
    exp = C.expected_counts(mid)
    spots = C.config()["spots"]
    # E0 : noyau du Réveil (places fixes)
    for place, t in C.REVEIL_CORE.items():
        x, z, rot = spots[place]
        extra = dict(reveil=place)
        if t == "Garland":
            extra.update(a=[x - 4.0, z], b=[x + 4.0, z])
        pl.add(t, x, z, rot, "E0", "reveil", "Réveil", **extra)
    opens = openings(plan, blist)
    phase = (order * 0.37) % (2 * math.pi)
    beauty = C.beauty_points(plan)
    for i, stage in enumerate(C.STAGE_IDS):
        if stage == "E0":
            continue
        need = dict(exp[i])
        areas = STAGE_AREAS[stage]
        # 1. lieux de beauté : couverture gloutonne (un objet placé entre deux lieux proches compte pour les deux)
        opening = {lieu: beauty[lieu] for lieu, (si, _) in ECO.LIEUX.items() if si == i}
        for t in sorted({t for lieu in opening for t in ECO.LIEUX[lieu][1]}):
            def missing():
                return [lieu for lieu in opening if t in ECO.LIEUX[lieu][1] and not any(
                    s["type"] == t and math.dist((s["x"], s["z"]), opening[lieu]) <= 30.0 for s in pl.slots)]
            while missing():
                miss = missing()
                if need.get(t, 0) <= 0:
                    raise SystemExit(f"{mid} {stage} : plus de {t} pour les lieux {miss}")
                cands = []
                for lieu in miss:
                    for n, (x, z) in enumerate(ring(opening[lieu], 4.0, 27.0, 1.0, phase=phase)):
                        cover = sum(1 for l2 in miss if math.dist((x, z), opening[l2]) <= 28.0)
                        cands.append((-cover, n, x, z, lieu))
                cands.sort()
                for _, _, x, z, lieu in cands:
                    p = opening[lieu]
                    rot = face_rot(p[0] - x, p[1] - z)
                    if pl.try_put(t, x, z, rot, stage, "plan", f"Lieu {lieu}", areas):
                        need[t] -= 1
                        break
                else:
                    raise SystemExit(f"{mid} {stage} : pas de place pour {t} près des lieux {miss}")
        # Arche d'accueil (E1) : place fixe au-dessus de l'allée A2
        if need.get("Arch", 0) and stage == "E1":
            x, z, rot = ARCH_SPOT
            w, d = C.type_size_m("Arch")
            r = C.rect_c(x, z, w, d, rot)
            if pl.free(r, "Arch"):
                pl.add("Arch", x, z, rot, stage, "plan", "Place")
                need["Arch"] -= 1
        # 2. kits des bâtiments
        for b, kit in opens[stage]:
            kit_name = "Terrasse" if kit is TERRASSE else "Porte"
            used = set()
            for t in kit:
                if t == "Fir" and "SmallDecor" in used:
                    continue  # « petit décor OU sapin »
                if need.get(t, 0) <= 0:
                    continue
                host = b[0]
                if t == "Garland":
                    if garland_on(pl, b, stage, host, kit_name):
                        need[t] -= 1
                        used.add(t)
                    continue
                sides = ("front", "left", "right") if kit is PORTE else ("front", "left", "right", "back")
                for x, z in perimeter(b, t, sides):
                    rot = b[4] if t in ("Bench", "Deckchair", "Flag", "Snowman") else 0
                    if pl.try_put(t, x, z, rot, stage, host, kit_name, areas):
                        need[t] -= 1
                        used.add(t)
                        break
        # 3. le reste, rattaché au plan (gros objets d'abord), en tournant d'un foyer à l'autre
        foci = stage_foci(plan, stage, blist)
        k = 0
        todo = [t for t in BIG_FIRST for _ in range(max(0, need.get(t, 0)))]
        gens = {}
        for t in todo:
            if t == "Garland":
                ok = False
                cands = sorted(blist + [b for bb, _ in opens[stage] for b in [bb]],
                               key=lambda b: min(math.dist((b[2], b[3]), f) for f in foci))
                for b in cands:
                    if garland_on(pl, b, stage, b[0] if not b[0].startswith("Q") else b[0], "Allée"):
                        ok = True
                        break
                if not ok:
                    raise SystemExit(f"{mid} {stage} : pas de façade libre pour une guirlande")
                continue
            placed = False
            for attempt in range(len(foci)):
                f = foci[(k + attempt) % len(foci)]
                key = (t, f)
                if key not in gens:
                    gens[key] = ring(f, 4.0, 90.0, 1.5, phase=phase + 0.5 * attempt)
                for x, z in gens[key]:
                    rot = face_rot(f[0] - x, f[1] - z) if t not in ("Fir", "BigFir", "Lamp", "PathLight") else 0
                    kit = {"Lamp": "Allée", "PathLight": "Allée", "Fir": "Bosquet", "BigFir": "Bosquet",
                           "Snowman": "Bosquet", "Igloo": "Bosquet", "Monument": "Place", "Flag": "Place"}.get(t, "Plan")
                    if pl.try_put(t, x, z, rot, stage, "plan", kit, areas):
                        placed = True
                        break
                if placed:
                    k += 1
                    break
            if not placed:
                raise SystemExit(f"{mid} {stage} : pas de place pour {t}")
    for sid, old, new in pl.relocate_story(lambda c: ring(c, 0.5, 60.0, 0.25)):
        print(f"MOVED {mid} {sid} {old} -> {new} (critère 20, point fixe de l'histoire)", flush=True)
    # rattachement : un décor « du plan » à moins de 5 m d'une façade de bâtiment (bâtiment du plan, du village,
    # maison de quartier, chalet) l'accompagne ; son kit ne change pas
    hosts = [(b[0], C.rect_c(b[2], b[3], b[5], b[6], b[4])) for b in blist]
    hosts += [(f"Q{q['tier']}", C.rect_c(h["x"], h["z"], H, H, h["rot"])) for q in plan["quarters"] for h in q["houses"]]
    hosts += [(n.split(".")[0], C.vrect(r)) for n, r, _ in C.config()["after"] if "." not in n and n != "LakeIce"]
    hosts += [("Heritage_Buvette", (53.0, -78.0, 67.0, -64.0))]
    for s in pl.slots:
        if s["host"] != "plan" or s["type"] == "Garland":
            continue
        r = C.slot_rect(s)
        d, hid = min((C.rect_gap(r, hr), hid) for hid, hr in hosts)
        if d <= 5.0:
            s["host"] = hid
    # importance : du plus proche d'un lieu (guichet, pied des pistes, buvette, location, village, place) au plus loin
    keys = [(20.0, -60.0), beauty["Base"], beauty["Cafe"], beauty["Rental"], beauty["Village"], (0.0, -218.0)]
    ordered = sorted(pl.slots, key=lambda s: (0 if s["host"] == "reveil" else 1,
                                               min(math.dist((s["x"], s["z"]), p) for p in keys), s["id"]))
    for n, s in enumerate(ordered, 1):
        s["importance"] = n
        near = [(math.dist((s["x"], s["z"]), p), lieu) for lieu, p in beauty.items()]
        dmin, lieu = min(near)
        s["lieu"] = lieu if dmin <= 30.0 else ""
    plan["slots"] = sorted(pl.slots, key=lambda s: s["importance"])
    return plan


# ---------------------------------------------------------------------------------------------------------------
def luau_value(v):
    if isinstance(v, str):
        return '"' + v.replace('"', '\\"') + '"'
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return f"{v:g}" if isinstance(v, float) else str(v)
    if isinstance(v, list):
        return "{ " + ", ".join(luau_value(x) for x in v) + " }"
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{k} = {luau_value(x)}" for k, x in v.items()) + " }"
    raise TypeError(v)


def write_luau(plan, path):
    L = ["--!strict",
         f"-- Plan de station n° {plan['order']} « {plan['name']} » ({plan['id']}) : GÉNÉRÉ par tools/blender/station_plans.py,",
         "-- ne pas éditer à la main. Propriétaire : art-blender-artist. Données pour Config/StationModels (Lead).",
         "-- Unités : mètres du repère de la vallée (comme ValleyTemplate), cran 0/6/12/18 = façade vers -Z/-X/+Z/+X.",
         "-- slots : { id, type, x, z, cran, étape, importance, porteur, lieu } ; guirlande : bouts a et b en plus (m).",
         "return {",
         f"\tid = {luau_value(plan['id'])},", f"\torder = {plan['order']},", f"\tname = {luau_value(plan['name'])},",
         f"\tstyle = {luau_value(plan['style'])},",
         f"\tbuildings = {luau_value(plan['buildings'])},",
         f"\tvillageSites = {luau_value(plan['village_sites'])},",
         "\tslopes = { " + ", ".join(f"[{k}] = {luau_value(v)}" for k, v in plan["slopes"].items()) + " },",
         "\tquarters = {"]
    for q in plan["quarters"]:
        hs = ", ".join("{ " + f"{luau_value(h['id'])}, {h['x']:g}, {h['z']:g}, {h['rot']}, {luau_value(h['variant'])}" + " }"
                       for h in q["houses"])
        L.append(f"\t\t{{ tier = {q['tier']}, name = {luau_value(q['name'])}, layout = {luau_value(q['layout'])}, "
                 f"houses = {{ {hs} }} }},")
    L.append("\t},")
    L.append("\tslots = {")
    for s in plan["slots"]:
        row = [s["id"], s["type"], s["x"], s["z"], s["rot"], s["stage"], s["importance"], s["host"], s["lieu"]]
        line = "\t\t{ " + ", ".join(luau_value(v) if not isinstance(v, float) else f"{v:g}" for v in row)
        if s["type"] == "Garland":
            line += f", a = {luau_value(s['a'])}, b = {luau_value(s['b'])}"
        L.append(line + " },")
    L += ["\t},", "}"]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    summary = []
    for m in ECO.MODELS:
        plan = place_plan(m[0])
        base = f"plan_{plan['order']:02d}_{plan['id']}"
        with open(os.path.join(OUT, base + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(plan, f, ensure_ascii=False, indent=1)
        write_luau(plan, os.path.join(OUT, base + ".luau"))
        att = sum(1 for s in plan["slots"] if s["host"] not in ("plan", "reveil"))
        summary.append((plan["order"], plan["id"], len(plan["slots"]), att))
        print(f"PLAN {plan['order']:2d} {plan['id']:14s} emplacements={len(plan['slots'])} rattachés={att} "
              f"({att / len(plan['slots']):.0%}) quartiers={len(plan['quarters'])}", flush=True)
    story = {name: dict(kind=k, geom=g, margin=r) for name, (k, g, r) in C.STORY.items()}
    story["Gravures de la lanterne"] = dict(kind="disc", geom=C.ENGRAVINGS[1], margin=C.ENGRAVINGS[2])
    with open(os.path.join(OUT, "story_reserves.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(dict(units="m (repère de la vallée)", note="seg : (a, b) et demi-largeur ; disc : centre et rayon ; "
                       "rect : (x0, z0, x1, z1) et marge", reserves=story,
                       bottom_sculpt=dict(rect=[-150, -422, 150, -366], height=-22.0,
                                          note="bas de la vallée, sous la voie ferrée (MODELES_STATION §9 Q1)")),
                  f, ensure_ascii=False, indent=1)
    print("OK", len(summary), "plans écrits dans", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
