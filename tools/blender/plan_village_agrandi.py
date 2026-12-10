"""Plan du village agrandi, vue de dessus (DEC-068, DEC-098 Q1 et Q3, PLAN_ULTRA point 6 et « plusieurs hôtels »).

Propriétaire : art-blender-artist. Document à montrer au créateur AVANT tout code : rien n'est écrit dans src/ ni dans
Studio. Blender 5.3 en arrière-plan (rendu Workbench à plat, comme tools/blender/render_station_plans.py) :
    blender --background --factory-startup --python tools/blender/plan_village_agrandi.py
Sorties :
    docs/reports/plan-village-agrandi-2026-12-10.png        (image du plan + légende)
    assets/plans/village_agrandi/plan_village_agrandi.json  (toutes les positions proposées, pour le Lead plus tard)

Le village ACTUEL (gris) est lu en lecture seule dans la Config, par les lecteurs de tools/blender/check_station_plans.py
(ValleyTemplate.Village : bâtiments et sites A/B, 12 maisons, 36 maisons de lotissement, lampadaires, Grand-Rue, place ;
chalets 2 et 3 ; réserves, allées des skieurs, zones de pistes et de remontées ; lieux d'histoire). Les AJOUTS (couleurs)
sont définis ci-dessous, en MÈTRES du repère de la vallée (2,5 studs par mètre, comme ValleyTemplate) ; tailles des
bâtiments en studs. Cran 0 / 6 / 12 / 18 = façade vers -Z / -X / +Z / +X.

Contrôles faits à chaque exécution (sortie « CONTROLE ... OK / ECHEC ») :
 C1. Aucun ajout ne touche le village actuel (bâtiments, maisons, lotissements, chalets 2 et 3, glace du lac), à 1 m près.
 C2. Aucun bâtiment ajouté sur une rue, une place ou une allée (actuelle ou nouvelle), ni sur la voie ferrée.
 C3. Deux bâtiments ajoutés sont à 2 m au moins l'un de l'autre.
 C4. Tout est dans les terrasses actuelles (|x| <= 150, z -375 à -125) ou dans le bas de la vallée à remodeler.
 C5. Aucune nouvelle plaque à moins de 18 m (45 studs) d'une autre plaque, nouvelle ou actuelle.
 C6. Rien sur une zone interdite (réserves du front de neige, allées des skieurs, pistes, lieux d'histoire, tunnels).
"""

import bpy
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_station_plans as C  # noqa: E402

ROOT = C.ROOT
S = C.S  # 2,5 studs par mètre de la carte
OUT_PNG = os.path.join(ROOT, "docs", "reports", "plan-village-agrandi-2026-12-10.png")
OUT_JSON = os.path.join(ROOT, "assets", "plans", "village_agrandi", "plan_village_agrandi.json")
TMP = os.path.join(ROOT, "assets", "plans", "village_agrandi", "_tmp")

PPM = 4.0  # pixels par mètre
MAP = (-200.0, -462.0, 200.0, 55.0)  # x0, z0, x1, z1 (m)
LEG_W = 190.0  # largeur de la légende (m de l'image)
LEG_ORIGIN = (3000.0, 0.0)

# ---------------------------------------------------------------------------------------------------------------
# AJOUTS PROPOSÉS (mètres du repère de la vallée)
HOUSE = 24.0 / S  # chalet de lotissement ou maison de quartier : 24 x 24 studs = 9,6 m
HOTEL_W, HOTEL_D = 64.0, 44.0  # studs (même gabarit que l'hôtel de la station, MET_Hotel_1..3)

SQUARES = [
    ("Grande Place", (-18.0, -236.0, 18.0, -200.0), "pavée : 90 x 90 studs autour de la fontaine"),
    ("Place Basse", (-24.0, -390.0, 24.0, -371.0), "au bout de la Grand-Rue, après le passage à niveau"),
]
STREETS = [  # rues pavées (pavés)
    ("Grand-Rue pavée", (-6.0, -371.0, 6.0, -125.0)),
]
SIDEWALKS = [(-9.0, -345.0, -6.0, -128.0), (6.0, -345.0, 9.0, -128.0)]
ALLEYS = [  # allées et ruelles pavées (pavés clairs ou béton), nom, rectangle
    ("Rue Haute (côté Lac)", (9.0, -136.2, 140.0, -131.8)),
    ("Rue Haute (côté Refuge)", (-140.0, -136.2, -9.0, -131.8)),
    ("Promenade des Chalets", (-112.0, -202.8, 91.0, -198.8)),
    ("Ruelle du Lac", (77.0, -340.0, 81.0, -131.8)),
    ("Ruelle du Refuge", (-81.0, -340.0, -77.0, -131.8)),
    ("Rue des Terrasses (côté Lac)", (22.0, -255.0, 133.0, -251.0)),
    ("Rue des Terrasses (côté Refuge)", (-133.0, -255.0, -22.0, -251.0)),
    ("Allée de la gare (côté Lac)", (9.0, -342.0, 81.0, -338.0)),
    ("Allée de la gare (côté Refuge)", (-81.0, -342.0, -9.0, -338.0)),
    ("Allée de la voie", (-150.0, -371.0, 150.0, -367.0)),
    ("Allée des Myrtilles", (-126.0, -395.0, -24.0, -391.0)),
    ("Allée du train", (24.0, -395.0, 126.0, -391.0)),
    ("Allée du Pré", (26.0, -434.0, 30.0, -371.0)),
    ("Ruelle du Pré", (-26.0, -434.0, 26.0, -430.0)),
]
EXISTING_LANES_PAVED = [  # ruelles R1 et R2 des lotissements : déjà là, pavées en plus
    ("Ruelle R1 (côté Lac)", (18.6, -174.6, 136.3, -170.6)),
    ("Ruelle R1 (côté Refuge)", (-136.3, -174.6, -18.6, -170.6)),
    ("Ruelle R2 (côté Lac)", (18.6, -284.0, 78.3, -280.0)),
    ("Ruelle R2 (côté Refuge)", (-78.3, -284.0, -18.6, -280.0)),
]
CROSSING = (-6.0, -362.0, 6.0, -354.0)  # passage à niveau sur la voie (z -358)

# Nouveaux chalets (lotissements 7 à 10, 8 chalets chacun) : modèle de maison existant (variantes), 24 x 24 studs.
RH_X = (27.6, 39.6, 51.6, 63.6, 87.6, 99.6, 111.6, 123.6)
TR_X = (30.6, 42.6, 54.6, 66.6)
CHALET_LOTS = [
    ("Lot7", "Rue Haute, côté Refuge", (-22.0, -134.0), [(-x, -142.0, 12) for x in RH_X]),
    ("Lot8", "Rue Haute, côté Lac", (22.0, -134.0), [(x, -142.0, 12) for x in RH_X]),
    ("Lot9", "Terrasses, côté Refuge", (-30.0, -253.0),
     [(-x, -245.7, 0) for x in TR_X] + [(-x, -260.3, 12) for x in TR_X]),
    ("Lot10", "Terrasses, côté Lac", (30.0, -253.0),
     [(x, -245.7, 0) for x in TR_X] + [(x, -260.3, 12) for x in TR_X]),
]
HOTELS = [  # id, nom proposé, x, z, cran
    ("H1", "Grand Hôtel", 0.0, -402.0, 12),
    ("H2", "Hôtel des Cimes", -62.0, -218.0, 12),
    ("H3", "Hôtel du Lac", 62.0, -218.0, 12),
]
# Quartiers de renommée (paliers 6 à 10, 8 maisons, disposition « row » de station_plans.py : 2 rangées de 4 face à face)
QUARTERS = [
    (6, "Les Sorbiers", (107.0, -253.0)),
    (7, "Les Balcons", (-107.0, -253.0)),
    (8, "Les Myrtilles", (-100.0, -393.0)),
    (9, "Le Quartier du train", (100.0, -393.0)),
    (10, "Le Pré de Steve", (0.0, -432.0)),
]
BOTTOM = (-150.0, -448.0, 150.0, -366.0)  # bas de la vallée à remodeler (à -22 m, comme la voie)
TERRACES = (-150.0, -375.0, 150.0, -125.0)  # terrasses actuelles (VillageMin / VillageMax, Sculpt)
MURETS = [  # murets de pierre au pied des rangées en pente (x0, x1, z)
    (22.8, 128.4, -147.4), (-128.4, -22.8, -147.4),
    (25.8, 131.3, -250.5), (-131.3, -25.8, -250.5),
    (25.8, 131.3, -265.1), (-131.3, -25.8, -265.1),
]

COL = {
    "ground": "F3F6F9", "terraces": "E9EEF3", "bottom": "DCE9F6", "bottom_edge": "1D4E89", "edge": "E2ECE1",
    "crest": "B9C7B8", "forest": "D3E0D2", "front": "F1F1EE", "front_spot": "D6D6D2", "skier_alley": "CFD8E3",
    "corridor": "BFD7EE", "rail": "2E2E2E", "tunnel": "111111",
    "old_bld": "8F8F8F", "old_house": "ABABAB", "old_lot": "BDBDBD", "old_street": "CBCBCB", "old_chalet": "7A7A7A",
    "old_ice": "D4DEE6", "old_lamp": "6E6E6E", "outline": "3A3A3A",
    "paved": "A9744F", "sidewalk": "D8C3AE", "alley": "D9B98E", "square": "E6B98A", "square_edge": "7F5539",
    "chalet": "1A9E8F", "hotel": "F2C230", "plate": "FFFFFF", "lamp": "FFB000", "muret": "4B4B4B",
    "forbid": "D7263D", "forbid_fill": "F7D3D7", "text": "1B2A4E", "white": "FFFFFF",
}
Q_COL = {6: "E63946", 7: "F77F00", 8: "8E44AD", 9: "2F6FDB", 10: "2D6A4F"}


# ---------------------------------------------------------------------------------------------------------------
# Géométrie
def rect_of(x, z, w_studs, d_studs, rot):
    return C.rect_c(x, z, w_studs / S, d_studs / S, rot)


def quarter_houses(center):
    cx, cz = center
    out = []
    for o in (-19.5, -6.5, 6.5, 19.5):
        out.append((cx + o, cz + 7.3, 0))
        out.append((cx + o, cz - 7.3, 12))
    lane = (cx - 26.0, cz - 2.0, cx + 26.0, cz + 2.0)
    return out, lane


def plaque_of(x, z, d_studs, rot, plate=8.0):
    fx, fz = C.facade(rot)
    k = max(0.0, d_studs / 2 / S - plate / 2 / S)
    return (x + fx * k, z + fz * k)


def gap(a, b):
    return C.rect_gap(a, b)


def area(r):
    return max(0.0, r[2] - r[0]) * max(0.0, r[3] - r[1])


def overlap_area(a, b):
    w = min(a[2], b[2]) - max(a[0], b[0])
    h = min(a[3], b[3]) - max(a[1], b[1])
    return max(0.0, w) * max(0.0, h)


# ---------------------------------------------------------------------------------------------------------------
# Village actuel (lecture seule)
CFG = C.config()
V = CFG["village"]


def existing_buildings():
    """[(nom, rect (x0, z0, x1, z1), catégorie)] du village actuel (sites A ET B : l'un ou l'autre est construit)."""
    out = []
    for name, building, s in V["sites"]:
        r = C.vrect(s["rect"])
        if building in ("Fountain", "Tree", "Bandstand", "Lights", "Gate"):
            cat = "decor"
        elif building == "House":
            cat = "house"
        elif building == "LotHouse":
            cat = "lot"
        else:
            cat = "building"
        out.append((name, r, cat, building, s))
    for name, r, _ in CFG["after"]:
        if "." in name:
            continue
        out.append((name, C.vrect(r), "ice" if name == "LakeIce" else "chalet", name, None))
    return out


def existing_plaques():
    out = []
    for name, building, s in V["sites"]:
        if building in ("House", "LotHouse"):
            continue
        out.append((f"village {name}", plaque_of(s["x"], s["z"], s["d"], int(s["rot"]),
                                                 8.0 if building not in ("Fountain", "Tree", "Bandstand", "Lights") else 6.0)))
    for lot_id, plaque, _ in V["lots"]:
        out.append((f"lotissement {lot_id}", tuple(plaque)))
    for name, r, _ in CFG["after"]:
        if ".Plate_" in name:
            x0, x1, z0, z1 = r
            out.append((name, ((x0 + x1) / 2, (z0 + z1) / 2)))
    return out


# ---------------------------------------------------------------------------------------------------------------
# Construction des ajouts
def build_additions():
    blds = []  # (id, nom, rect, kind, x, z, rot, w, d, extra)
    plaques = []
    for lot_id, label, plaque, houses in CHALET_LOTS:
        for k, (x, z, rot) in enumerate(houses, 1):
            blds.append(dict(id=f"{lot_id}_{k}", group=lot_id, label=label, kind="chalet", x=x, z=z, rot=rot,
                             w=24.0, d=24.0, rect=rect_of(x, z, 24.0, 24.0, rot)))
        plaques.append((f"{lot_id} ({label})", plaque))
    for hid, name, x, z, rot in HOTELS:
        blds.append(dict(id=hid, group=hid, label=name, kind="hotel", x=x, z=z, rot=rot, w=HOTEL_W, d=HOTEL_D,
                         rect=rect_of(x, z, HOTEL_W, HOTEL_D, rot)))
        plaques.append((f"{hid} ({name})", plaque_of(x, z, HOTEL_D, rot)))
    qlanes = []
    for tier, name, center in QUARTERS:
        houses, lane = quarter_houses(center)
        for k, (x, z, rot) in enumerate(houses, 1):
            blds.append(dict(id=f"Q{tier}_{k}", group=f"Q{tier}", label=name, kind="quarter", tier=tier, x=x, z=z,
                             rot=rot, w=24.0, d=24.0, rect=rect_of(x, z, 24.0, 24.0, rot)))
        qlanes.append((f"ruelle du quartier {tier}", lane))
    return blds, plaques, qlanes


def lamps_along(rect_, step=22.0, start=6.0):
    """Lampadaires (2 x 2 studs) en quinconce le long d'une allée, 0,8 m hors du bord."""
    x0, z0, x1, z1 = rect_
    pts = []
    if x1 - x0 >= z1 - z0:  # allée le long de x
        n = int((x1 - x0 - start) // step) + 1
        for k in range(n):
            x = x0 + start + k * step
            z = (z1 + 0.8) if k % 2 == 0 else (z0 - 0.8)
            pts.append((x, z))
    else:
        n = int((z1 - z0 - start) // step) + 1
        for k in range(n):
            z = z1 - start - k * step
            x = (x1 + 0.8) if k % 2 == 0 else (x0 - 0.8)
            pts.append((x, z))
    return pts


# ---------------------------------------------------------------------------------------------------------------
# Contrôles
RESULTS = []


def check(name, ok, detail=""):
    RESULTS.append((name, ok, detail))
    print(f"CONTROLE {name} : {'OK' if ok else 'ECHEC'}{(' - ' + detail) if detail and not ok else ''}", flush=True)


def run_checks(blds, plaques, qlanes, lamps):
    old = existing_buildings()
    # C1
    bad = []
    for b in blds:
        for name, r, cat, _, _ in old:
            if gap(b["rect"], r) < 1.0:
                bad.append(f"{b['id']}~{name} ({gap(b['rect'], r):.1f} m)")
    check("C1 aucun ajout sur le village actuel (>= 1 m)", not bad, "; ".join(bad[:8]))
    # C2
    pav = [r for _, r, _ in SQUARES] + [r for _, r in STREETS] + [r for _, r in ALLEYS] + \
        [r for _, r in EXISTING_LANES_PAVED] + [r for _, r in qlanes] + \
        [(-V["half"], V["bottom"], V["half"], V["top"])]
    bad = []
    for b in blds:
        for r in pav:
            if gap(b["rect"], r) < 0.3:
                bad.append(f"{b['id']} sur {r}")
        if gap(b["rect"], C.RAIL) < 1.0:
            bad.append(f"{b['id']} sur la voie")
        pc = (V["plaza"][0], V["plaza"][1])
        if C.disc_rect_dist(b["rect"], pc, V["plaza"][2]) < 0.5:
            bad.append(f"{b['id']} sur la place ronde")
    check("C2 aucun bâtiment sur une rue, une place, une allée ou la voie", not bad, "; ".join(bad[:8]))
    # C3
    bad = []
    for i, a in enumerate(blds):
        for b in blds[i + 1:]:
            g = gap(a["rect"], b["rect"])
            if g < 2.0:
                bad.append(f"{a['id']}~{b['id']} ({g:.2f} m)")
    check("C3 écart >= 2 m entre bâtiments ajoutés", not bad, "; ".join(bad[:8]))
    # C4
    bad = [b["id"] for b in blds if not (C.inside(b["rect"], TERRACES) or C.inside(b["rect"], BOTTOM))]
    for name, r in ALLEYS + [(n, r) for n, r, _ in SQUARES]:
        if not (C.inside(r, (TERRACES[0], TERRACES[1] - 1, TERRACES[2], TERRACES[3] + 1)) or C.inside(r, BOTTOM)
                or C.inside(r, (BOTTOM[0], BOTTOM[1], BOTTOM[2], TERRACES[3]))):
            bad.append(name)
    check("C4 tout dans les terrasses actuelles ou le bas de la vallée", not bad, ", ".join(bad))
    # C5
    allp = [(n, p, True) for n, p in plaques] + [(n, p, False) for n, p in existing_plaques()]
    bad = []
    dmin = math.inf
    for i, (na, pa, newa) in enumerate(allp):
        for nb, pb, newb in allp[i + 1:]:
            if not (newa or newb):
                continue
            d = math.hypot(pa[0] - pb[0], pa[1] - pb[1])
            dmin = min(dmin, d)
            if d < 18.0:
                bad.append(f"{na}~{nb} ({d:.1f} m)")
    check(f"C5 nouvelles plaques à >= 18 m (45 studs) de toute plaque (min {dmin:.1f} m = {dmin * S:.0f} studs)",
          not bad, "; ".join(bad))
    # C6
    obs = [o for o in C.static_obstacles() if o["cat"] in ("reserve", "alley", "corridor", "story", "rail")]
    bad = []
    items = [(b["id"], b["rect"]) for b in blds] + [(n, r) for n, r in ALLEYS if n != "Allée de la voie"] + \
        [(n, r) for n, r, _ in SQUARES]
    for name, r in items:
        hit = C.clear_of(r, [o for o in obs if not (o["cat"] == "rail" and name.startswith(("Allée", "Place")))])
        if hit:
            bad.append(f"{name} sur {hit['name']}")
    for k, p in enumerate(lamps):
        r = (p[0] - 0.4, p[1] - 0.4, p[0] + 0.4, p[1] + 0.4)
        if any(gap(r, b["rect"]) < 0.3 for b in blds) or any(gap(r, o[1]) < 0.3 for o in old):
            bad.append(f"lampadaire {k} ({p[0]:.1f} ; {p[1]:.1f}) sur un bâtiment")
    check("C6 rien sur une zone interdite ni sous un lampadaire", not bad, "; ".join(bad[:8]))
    return all(ok for _, ok, _ in RESULTS)


def filter_lamps(blds, lamps):
    old = existing_buildings()
    keep = []
    pav = [r for _, r, _ in SQUARES] + [r for _, r in STREETS]
    old_lamps = [tuple(p) for p in V["lamps"]]
    for p in lamps:
        r = (p[0] - 0.6, p[1] - 0.6, p[0] + 0.6, p[1] + 0.6)
        if any(gap(r, b["rect"]) < 0.8 for b in blds) or any(gap(r, o[1]) < 0.8 for o in old):
            continue
        if any(gap(r, q) < 0.2 for q in pav):
            continue
        if any(math.hypot(p[0] - q[0], p[1] - q[1]) < 8.0 for q in keep + old_lamps):
            continue
        if not (C.inside(r, TERRACES) or C.inside(r, BOTTOM)):
            continue
        keep.append(p)
    return keep


# ---------------------------------------------------------------------------------------------------------------
# Chiffres
def figures(blds, lamps, qlanes):
    old = existing_buildings()
    n_old_houses = sum(1 for o in old if o[2] in ("house", "lot"))
    n_old_bld = len({o[3] for o in old if o[2] in ("building", "decor")})
    paved_new = sum(area(r) for _, r in ALLEYS) + sum(area(r) for _, r in qlanes)
    paved_old = sum(area(r) for _, r in EXISTING_LANES_PAVED)
    street = area(STREETS[0][1]) - overlap_area(STREETS[0][1], SQUARES[0][1])
    squares = sum(area(r) for _, r, _ in SQUARES)
    return dict(
        chalets=sum(1 for b in blds if b["kind"] == "chalet"),
        hotels=sum(1 for b in blds if b["kind"] == "hotel"),
        quarter_houses=sum(1 for b in blds if b["kind"] == "quarter"),
        old_houses=n_old_houses, old_buildings=n_old_bld,
        lamps_new=len(lamps), lamps_old=len(V["lamps"]),
        street_m2=street, squares_m2=squares, alleys_new_m2=paved_new, alleys_old_m2=paved_old,
        bottom_m2=area(BOTTOM), terraces_m2=area(TERRACES),
    )


# ---------------------------------------------------------------------------------------------------------------
# Rendu (Workbench à plat, même méthode que render_station_plans.py)
def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def lin(h):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb(h))


def B(x, z):
    """Repère de la vallée (m) -> Blender : X = -x (x positif à gauche), Y = z (montagne en haut)."""
    return (-x, z)


def mesh_b(name, verts_b, h, col):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(v[0], v[1], h) for v in verts_b], [], [list(range(len(verts_b)))])
    me.update()
    ob = bpy.data.objects.new(name, me)
    ob.color = (*lin(col), 1.0)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def poly(name, pts, h, col):
    return mesh_b(name, [B(*p) for p in pts], h, col)


def rect(name, r, h, col):
    x0, z0, x1, z1 = r
    return poly(name, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], h, col)


def frame_rect(name, r, h, col, t=0.5):
    x0, z0, x1, z1 = r
    for k, e in enumerate([(x0, z0, x1, z0 + t), (x0, z1 - t, x1, z1), (x0, z0, x0 + t, z1), (x1 - t, z0, x1, z1)]):
        rect(f"{name}_{k}", e, h, col)


def outlined(name, r, h, col, edge=COL["outline"], t=0.45):
    x0, z0, x1, z1 = r
    rect(name + "_o", (x0 - t, z0 - t, x1 + t, z1 + t), h - 0.001, edge)
    rect(name, r, h, col)


def disc(name, c, rad, h, col, n=32):
    return poly(name, [(c[0] + rad * math.cos(2 * math.pi * k / n), c[1] + rad * math.sin(2 * math.pi * k / n))
                       for k in range(n)], h, col)


def ring(name, c, rad, h, col, t=0.8, n=48, dash=False):
    for k in range(n):
        if dash and k % 2:
            continue
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        pts = [(c[0] + (rad - t) * math.cos(a0), c[1] + (rad - t) * math.sin(a0)),
               (c[0] + rad * math.cos(a0), c[1] + rad * math.sin(a0)),
               (c[0] + rad * math.cos(a1), c[1] + rad * math.sin(a1)),
               (c[0] + (rad - t) * math.cos(a1), c[1] + (rad - t) * math.sin(a1))]
        poly(f"{name}_{k}", pts, h, col)


def seg(name, a, b, half, h, col):
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz) or 1.0
    nx, nz = -dz / L * half, dx / L * half
    return poly(name, [(a[0] + nx, a[1] + nz), (b[0] + nx, b[1] + nz), (b[0] - nx, b[1] - nz), (a[0] - nx, a[1] - nz)],
                h, col)


def dashed(name, a, b, half, h, col, on=3.0, off=2.0):
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    t = 0.0
    k = 0
    while t < L:
        t1 = min(L, t + on)
        p = (a[0] + (b[0] - a[0]) * t / L, a[1] + (b[1] - a[1]) * t / L)
        q = (a[0] + (b[0] - a[0]) * t1 / L, a[1] + (b[1] - a[1]) * t1 / L)
        seg(f"{name}_{k}", p, q, half, h, col)
        t += on + off
        k += 1


def dashed_rect(name, r, h, col, half=0.5):
    x0, z0, x1, z1 = r
    for k, (a, b) in enumerate([((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]):
        dashed(f"{name}_{k}", a, b, half, h, col, 5.0, 3.0)


def hatch(name, r, h, col, step=4.0, half=0.35):
    """Hachures à 45° dans un rectangle (zone interdite)."""
    x0, z0, x1, z1 = r
    c = x0 - (z1 - z0)
    k = 0
    while c < x1:
        # droite x = c + (z - z0) : bouts dans le rectangle
        za, zb = z0, z1
        za = max(za, z0 + (x0 - c))
        zb = min(zb, z0 + (x1 - c))
        if zb > za:
            seg(f"{name}_{k}", (c + (za - z0), za), (c + (zb - z0), zb), half, h, col)
        c += step
        k += 1


def text(body, x, z, size, h=0.6, col=COL["text"], align="CENTER", bold=False):
    return text_b(body, *B(x, z), size, h, col, align)


def text_b(body, bx, by, size, h=0.6, col=COL["text"], align="CENTER"):
    cu = bpy.data.curves.new("T", "FONT")
    cu.body = body
    cu.size = size
    cu.align_x = align
    cu.align_y = "CENTER"
    ob = bpy.data.objects.new("T", cu)
    ob.location = (bx, by, h)
    ob.color = (*lin(col), 1.0)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def rect_b(name, r, h, col):
    x0, y0, x1, y1 = r
    return mesh_b(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], h, col)


def facade_strip(name, r, rot, h, col=COL["outline"], t=0.7):
    fx, fz = C.facade(rot)
    x0, z0, x1, z1 = r
    edge = {(0, -1): (x0, z0, x1, z0 + t), (0, 1): (x0, z1 - t, x1, z1), (-1, 0): (x0, z0, x0 + t, z1),
            (1, 0): (x1 - t, z0, x1, z1)}[(round(fx), round(fz))]
    rect(name, edge, h, col)


# ---------------------------------------------------------------------------------------------------------------
def build_scene(blds, plaques, qlanes, lamps):
    for ob in list(bpy.data.objects):
        if ob.type != "CAMERA":
            bpy.data.objects.remove(ob, do_unlink=True)
    x0, z0, x1, z1 = MAP
    # --- sols
    rect("g", (x0 - 5, z0 - 5, x1 + 5, z1 + 5), 0.0, COL["ground"])
    rect("forest_low", (x0, z0, x1, -375), 0.002, COL["forest"])
    rect("front", (-200, -120, 200, 0), 0.003, COL["front"])
    for sx in (-1, 1):
        rect(f"edge{sx}", (150, -375, 190, -125) if sx > 0 else (-190, -375, -150, -125), 0.004, COL["edge"])
        rect(f"crest{sx}", (190, z0, 200, z1) if sx > 0 else (-200, z0, -190, z1), 0.005, COL["crest"])
    rect("terraces", TERRACES, 0.006, COL["terraces"])
    rect("bottom", BOTTOM, 0.007, COL["bottom"])
    dashed_rect("bottom_edge", BOTTOM, 0.3, COL["bottom_edge"], 0.6)
    # grille légère (50 m)
    for gx in range(-150, 151, 50):
        seg(f"gx{gx}", (gx, z0), (gx, z1), 0.08, 0.009, "DDE3EA")
    for gz in range(-450, 51, 50):
        seg(f"gz{gz}", (x0, gz), (x1, gz), 0.08, 0.009, "DDE3EA")
    # --- pistes et remontées (zone interdite), allées des skieurs, réserves, emplacements du front de neige
    for k, zr in enumerate(CFG["corridors"]):
        r = (zr[0], zr[1], zr[2], min(zr[3], z1))
        rect(f"corr{k}", r, 0.01, COL["corridor"])
        hatch(f"corrh{k}", r, 0.011, "8FB3D9", 5.0, 0.3)
    for name, (a, b) in CFG["alleys"].items():
        seg(f"sk_{name}", a, b, CFG["alley_half"], 0.012, COL["skier_alley"])
    for sid, e in CFG["emp"].items():
        if e[3] < -5 and e[3] > -120:
            r = C.SPOTS.rect_of(e, S)
            rect(f"spot_{sid}", r, 0.013, COL["front_spot"])
    r = CFG["reserves"].get("terrain des débutants (ValleyTemplate.SchoolGround)")
    for name, rr in CFG["reserves"].items():
        if rr[1] > z1 or rr[3] < z0:
            continue
        rr = (rr[0], rr[1], rr[2], min(rr[3], z1))
        rect(f"res_{name}", rr, 0.014, COL["forbid_fill"])
        hatch(f"resh_{name}", rr, 0.015, COL["forbid"], 3.0, 0.25)
        frame_rect(f"resf_{name}", rr, 0.016, COL["forbid"], 0.5)
    # lieux d'histoire
    for name, (kind, g, rad) in C.STORY.items():
        if kind == "disc" and z0 < g[1] < z1:
            ring(f"st_{name}", g, rad + 1.0, 0.3, COL["forbid"], 0.8)
        elif kind == "rect" and g[1] < z1:
            frame_rect(f"st_{name}", (g[0] - rad, g[1] - rad, g[2] + rad, min(g[3] + rad, z1)), 0.3, COL["forbid"], 0.8)
        elif kind == "seg":
            pass
    ring("engr", C.ENGRAVINGS[1], C.ENGRAVINGS[2], 0.3, COL["forbid"], 0.8, dash=True)
    # --- village actuel (gris)
    rect("old_street", (-V["half"], V["bottom"], V["half"], V["top"]), 0.02, COL["old_street"])
    disc("old_plaza", (V["plaza"][0], V["plaza"][1]), V["plaza"][2], 0.021, COL["old_street"])
    for lot_id, plaque, houses in V["lots"]:
        xs = [h[0] for h in houses]
        rect(f"oldlane_{lot_id}", (min(xs) - 5.5, plaque[1] - 2, max(xs) + 5.5, plaque[1] + 2), 0.022, COL["old_street"])
    # --- ajouts : rues, allées, places (sous les bâtiments)
    for k, r in enumerate(SIDEWALKS):
        rect(f"sw{k}", r, 0.03, COL["sidewalk"])
    for name, r in EXISTING_LANES_PAVED + ALLEYS + qlanes:
        rect(f"al_{name}", r, 0.031, COL["alley"])
    for name, r in STREETS:
        rect(f"st_{name}", r, 0.032, COL["paved"])
        # pavés : petites marques
        for zz in np.arange(r[1] + 2, r[3], 4.0):
            seg(f"pv_{zz}", (r[0] + 1, zz), (r[2] - 1, zz), 0.12, 0.033, "93613F")
    for name, r, _ in SQUARES:
        outlined(f"sq_{name}", r, 0.035, COL["square"], COL["square_edge"], 0.6)
        for xx in np.arange(r[0] + 3, r[2], 6.0):
            seg(f"sqp_{name}_{xx}", (xx, r[1] + 0.8), (xx, r[3] - 0.8), 0.1, 0.036, "D9A472")
    # passage à niveau
    rect("crossing", CROSSING, 0.07, COL["paved"])
    # voie ferrée et tunnels
    rect("rail", C.RAIL, 0.06, COL["rail"])
    for xx in np.arange(-188, 188, 3.0):
        if not (CROSSING[0] - 0.5 <= xx <= CROSSING[2] + 0.5):
            seg(f"tie{xx}", (xx, -361.5), (xx, -354.5), 0.25, 0.061, "6B6B6B")
    for k in range(5):  # barrière rouge et blanche du passage à niveau
        for zz, side in ((-353.0, 0), (-363.0, 1)):
            rect(f"bar{k}_{side}", (-6 + k * 2.4, zz - 0.5, -6 + (k + 1) * 2.4, zz + 0.5), 0.071,
                 "D7263D" if k % 2 == 0 else "FFFFFF")
    for px in V.get("portal_x", (-185.0, 185.0)) if isinstance(V, dict) and "portal_x" in V else (-185.0, 185.0):
        rect(f"tunnel{px}", (px - 6, -368.0, px + 6, -348.0), 0.065, COL["tunnel"])
    # bâtiments actuels
    for name, r, cat, building, s in existing_buildings():
        col = {"building": COL["old_bld"], "decor": COL["old_bld"], "house": COL["old_house"], "lot": COL["old_lot"],
               "chalet": COL["old_chalet"], "ice": COL["old_ice"]}[cat]
        h = 0.05 if cat == "ice" else 0.08
        outlined(f"old_{name}", r, h, col, "6A6A6A", 0.3)
        if s is not None and cat in ("building", "house", "lot"):
            facade_strip(f"oldf_{name}", r, int(s["rot"]), h + 0.002, "5A5A5A", 0.5)
    for k, p in enumerate(V["lamps"]):
        disc(f"oldlamp{k}", p, 0.9, 0.09, COL["old_lamp"], 10)
    # --- ajouts : bâtiments
    for b in blds:
        if b["kind"] == "chalet":
            col = COL["chalet"]
        elif b["kind"] == "hotel":
            col = COL["hotel"]
        else:
            col = Q_COL[b["tier"]]
        outlined(f"new_{b['id']}", b["rect"], 0.1, col, "1E1E1E", 0.4)
        facade_strip(f"newf_{b['id']}", b["rect"], b["rot"], 0.102, "1E1E1E", 0.8)
        cx, cz = (b["rect"][0] + b["rect"][2]) / 2, (b["rect"][1] + b["rect"][3]) / 2
        if b["kind"] == "quarter":
            text(str(b["tier"]), cx, cz, 5.0, col=COL["white"])
        elif b["kind"] == "hotel":
            text(b["id"], cx, cz + 2.5, 6.5, col="1E1E1E")
            text(b["label"], cx, cz - 3.5, 3.6, col="1E1E1E")
    # murets
    for k, (xa, xb, zz) in enumerate(MURETS):
        dashed(f"mur{k}", (xa, zz), (xb, zz), 0.45, 0.11, COL["muret"], 2.5, 1.5)
    # lampadaires et plaques
    for k, p in enumerate(lamps):
        disc(f"lamp{k}", p, 1.1, 0.12, "7A5200", 10)
        disc(f"lampi{k}", p, 0.75, 0.121, COL["lamp"], 10)
    for k, (name, p) in enumerate(plaques):
        rect(f"pl{k}_o", (p[0] - 2.2, p[1] - 2.2, p[0] + 2.2, p[1] + 2.2), 0.13, "1E1E1E")
        rect(f"pl{k}", (p[0] - 1.6, p[1] - 1.6, p[0] + 1.6, p[1] + 1.6), 0.131, COL["plate"])
        text("P", p[0], p[1], 2.8, h=0.7, col="1E1E1E")
    # --- étiquettes
    text("FRONT DE NEIGE (station) : rien ne change", 0, -112.0 + 4, 4.6, col="5A5A5A")
    text("Pistes", -70, 30, 7.0, col="2B5C8A")
    text("Remontée", 70, 30, 5.0, col="2B5C8A")
    text("Remontée", -125, 20, 4.2, col="2B5C8A")
    text("Vieux garage (ch. 7)", -172, 33, 3.0, col=COL["forbid"])
    text("Pierre 2", -143, -13.5, 3.0, col=COL["forbid"])
    text("^ vers les pistes et la montagne ^", 0, 49.0, 4.6, col="2B5C8A")
    text("Zone des débutants", -130, -56, 3.6, col=COL["forbid"])
    text("Guichet", 20, -70, 3.4, col=COL["forbid"])
    text("Gare historique", -158, -46, 3.2, col=COL["forbid"])
    text("Gravures (vide)", -158, -88, 3.2, col=COL["forbid"])
    text("Porte", 0, -126.0, 3.4, col="1E1E1E")
    text("Rue Haute", 75, -127.5, 4.0, col="6B4226")
    text("Rue Haute", -75, -127.5, 4.0, col="6B4226")
    text("Promenade des Chalets", -50, -196.0, 3.6, col="6B4226")
    text("Grande Place", 0, -239.5, 4.2, col="6B4226")
    text("Refuge (chalet 2)", -125, -238.5, 3.6, col="4A4A4A")
    text("Lac (chalet 3)", 114, -197.0, 3.6, col="4A4A4A")
    text("Rue des Terrasses", 48, -237.3, 3.2, col="6B4226")
    text("Rue des Terrasses", -48, -237.3, 3.2, col="6B4226")
    text("Ruelle du Lac", 87.5, -312.0, 3.2, col="6B4226")
    text("Ruelle du Refuge", -88.0, -312.0, 3.2, col="6B4226")
    text("Gare A", -55, -349.8, 3.6, col=COL["white"])
    text("Gare B", 55, -349.8, 3.6, col=COL["white"])
    text("Allée de la gare", 40, -335.0, 3.2, col="6B4226")
    text("passage à niveau ->", 26, -358.0, 3.0, h=0.8, col=COL["white"])
    text("Place Basse", 0, -380.5, 4.2, col="6B4226")
    text("Allée de la voie", -95, -373.5, 3.2, col="6B4226")
    text("Voie ferrée", 130, -350.0, 3.6, col="2E2E2E")
    text("Tunnel", 185, -341.0, 3.4, col="111111")
    text("Tunnel", -185, -341.0, 3.4, col="111111")
    text("Crête", 195, -200, 3.0, col="4A5A4A")
    text("Crête", -195, -200, 3.0, col="4A5A4A")
    text("Bord : forêt", 170, -150.0, 3.4, col="4A6A4A")
    text("gardée", 170, -155.5, 3.4, col="4A6A4A")
    text("Bord : forêt", -170, -150.0, 3.4, col="4A6A4A")
    text("gardée", -170, -155.5, 3.4, col="4A6A4A")
    text("Forêt", -172, -440.0, 4.0, col="4A6A4A")
    text("BAS DE LA VALLÉE : terrain à remodeler une fois (plat à -22 m)", -40, -453.5, 3.6,
         col=COL["bottom_edge"])
    text("Terrasses actuelles : -10 m à la place, -22 m à la gare", -100, -140.0 + 18.5, 3.2, col="5A6A7A")
    for tier, name, (cx, cz) in QUARTERS:
        if tier == 10:
            text(f"{name} (palier {tier})", cx - 60, cz, 3.8, col=Q_COL[tier])
        elif tier in (6, 7):
            text(f"{name} (palier {tier})", cx, cz - 15.6, 3.8, col=Q_COL[tier])
        else:
            text(f"{name} (palier {tier})", cx, cz + 16.5, 3.8, col=Q_COL[tier])
    for lot_id, label, plaque, houses in CHALET_LOTS:
        xs = [h[0] for h in houses]
        zs = [h[1] for h in houses]
        cz = (min(zs) + max(zs)) / 2
        n = lot_id.replace("Lot", "Lotissement ")
        if lot_id in ("Lot7", "Lot8"):
            text(n, (min(xs) + max(xs)) / 2, -151.5, 3.2, col="0E6B60")
        else:
            text(n, (min(xs) + max(xs)) / 2, -267.7, 3.0, col="0E6B60")
    # échelle : en bas à gauche de l'image (x positif à gauche), 0 à gauche
    sx0, sz = 185.0, -457.0
    for k in range(4):
        rect(f"scale{k}", (sx0 - (k + 1) * 12.5, sz - 1.2, sx0 - k * 12.5, sz + 1.2), 0.2,
             "1E1E1E" if k % 2 == 0 else "FFFFFF")
    frame_rect("scale_f", (sx0 - 50, sz - 1.2, sx0, sz + 1.2), 0.21, "1E1E1E", 0.3)
    text("0", sx0, sz + 3.8, 3.2, col="1E1E1E")
    text("62,5", sx0 - 25, sz + 3.8, 3.2, col="1E1E1E")
    text("125 studs", sx0 - 50, sz + 3.8, 3.2, col="1E1E1E")
    text("(= 50 m de carte)", sx0 - 70, sz, 3.0, col="1E1E1E", align="LEFT")


def build_legend(fig):
    ox, oy = LEG_ORIGIN
    H = MAP[3] - MAP[1]
    top = oy + H / 2
    left = ox - LEG_W / 2 + 6
    rect_b("leg_bg", (ox - LEG_W / 2, oy - H / 2, ox + LEG_W / 2, oy + H / 2), 0.0, "FFFFFF")
    rect_b("leg_bar", (ox - LEG_W / 2, oy - H / 2, ox - LEG_W / 2 + 1.2, oy + H / 2), 0.01, "1B2A4E")
    y = top - 10
    text_b("Village agrandi", left, y, 9.5, align="LEFT")
    y -= 10
    text_b("plan vu de dessus, vallée 1 (proposition du 10/12/2026)", left, y, 4.6, align="LEFT")
    y -= 7
    for line in ("Gris = village actuel (positions réelles de la Config).",
                 "Couleurs = ajouts proposés. Rien n'est construit dans le jeu.",
                 "Montagne en haut. Côté Lac à gauche, côté Refuge à droite",
                 "(comme quand on regarde la montagne depuis le village)."):
        text_b(line, left, y, 3.6, align="LEFT", col="333333")
        y -= 5.2
    y -= 4
    items = [
        ("Village actuel : bâtiments (sites A et B)", COL["old_bld"], "rect"),
        ("Village actuel : maisons et lotissements 1 à 6", COL["old_lot"], "rect"),
        ("Chalets 2 et 3 (Refuge, Lac)", COL["old_chalet"], "rect"),
        ("Grand-Rue pavée, passage à niveau compris", COL["paved"], "rect"),
        ("Trottoirs (béton)", COL["sidewalk"], "rect"),
        ("Allées et ruelles pavées (nouvelles + R1, R2)", COL["alley"], "rect"),
        ("Places pavées : Grande Place, Place Basse", COL["square"], "rect"),
        (f"Nouveaux chalets : lotissements 7 à 10 ({fig['chalets']})", COL["chalet"], "rect"),
        (f"Hôtels H1, H2, H3 ({fig['hotels']})", COL["hotel"], "rect"),
    ]
    items += [(f"Quartier palier {t} : {n} (8 maisons)", Q_COL[t], "rect") for t, n, _ in QUARTERS]
    items += [
        ("Plaque d'achat nouvelle (P)", COL["plate"], "plate"),
        (f"Lampadaire nouveau ({fig['lamps_new']})", COL["lamp"], "lamp"),
        ("Muret de pierre (terrasse en pente, <= 3 m)", COL["muret"], "dash"),
        ("Trait noir sur un bâtiment = sa façade", "1E1E1E", "rect"),
        ("Voie ferrée et tunnels", COL["rail"], "rect"),
        ("Pistes et remontées : interdit", COL["corridor"], "rect"),
        ("Zone interdite (guichet, file, départs, histoire)", COL["forbid_fill"], "forbid"),
        ("Bas de la vallée : terrain à remodeler", COL["bottom"], "bottom"),
        ("Bords et crêtes : forêt gardée", COL["edge"], "rect"),
    ]
    for k, (name, col, kind) in enumerate(items):
        cy = y - k * 8.2
        sw = (left, cy - 2.8, left + 9, cy + 2.8)
        if kind == "lamp":
            rect_b(f"li{k}o", (left + 2.2, cy - 2.2, left + 6.8, cy + 2.2), 0.1, "7A5200")
            rect_b(f"li{k}", (left + 2.9, cy - 1.5, left + 6.1, cy + 1.5), 0.11, col)
        elif kind == "plate":
            rect_b(f"li{k}o", (left + 1.5, cy - 3.0, left + 7.5, cy + 3.0), 0.1, "1E1E1E")
            rect_b(f"li{k}", (left + 2.3, cy - 2.2, left + 6.7, cy + 2.2), 0.11, col)
        elif kind == "dash":
            for j in range(3):
                rect_b(f"li{k}_{j}", (left + j * 3.4, cy - 0.5, left + j * 3.4 + 2.2, cy + 0.5), 0.1, col)
        else:
            rect_b(f"li{k}o", (sw[0] - 0.4, sw[1] - 0.4, sw[2] + 0.4, sw[3] + 0.4), 0.09,
                   "1E1E1E" if kind != "forbid" else COL["forbid"])
            rect_b(f"li{k}", sw, 0.1, col)
            if kind == "bottom":
                for j in range(0, 9, 3):
                    rect_b(f"li{k}_{j}", (left + j, cy + 2.4, left + j + 1.8, cy + 2.8), 0.11, COL["bottom_edge"])
        text_b(name, left + 13, cy, 3.7, align="LEFT")
    y = y - len(items) * 8.2 - 6
    text_b("Les chiffres", left, y, 6.0, align="LEFT")
    y -= 8
    total_houses = fig["old_houses"] + fig["chalets"] + fig["quarter_houses"]
    lines = [
        f"Maisons aujourd'hui : {fig['old_houses']} (12 endormies + 36 de lotissement)",
        f"Maisons en plus : {fig['chalets']} chalets + {fig['quarter_houses']} de quartiers = "
        f"{fig['chalets'] + fig['quarter_houses']}",
        f"Maisons à la fin : {total_houses}, plus {fig['hotels']} hôtels",
        f"Grand-Rue pavée : {fig['street_m2']:,.0f} m² ({fig['street_m2'] * S * S:,.0f} studs²)".replace(",", " "),
        f"Places pavées : {fig['squares_m2']:,.0f} m² ({fig['squares_m2'] * S * S:,.0f} studs²)".replace(",", " "),
        f"Allées pavées : {fig['alleys_new_m2'] + fig['alleys_old_m2']:,.0f} m² "
        f"({(fig['alleys_new_m2'] + fig['alleys_old_m2']) * S * S:,.0f} studs²)".replace(",", " "),
        f"Terrain à remodeler : {fig['bottom_m2']:,.0f} m² (300 x 82 m)".replace(",", " "),
        f"Lampadaires : {fig['lamps_old']} aujourd'hui + {fig['lamps_new']} nouveaux",
        "Plaques nouvelles : 7 (4 lotissements, 3 hôtels),",
        "toutes à 45 studs au moins des autres plaques.",
        "Quartiers : gratuits, ils sortent de la neige",
        "à chaque palier (6 à 10), sans plaque.",
    ]
    for line in lines:
        text_b(line, left, y, 3.6, align="LEFT", col="333333")
        y -= 5.6
    y -= 4
    text_b("Le village actuel ne bouge pas : tout ce qui est gris", left, y, 3.4, align="LEFT", col="7A2E2E")
    text_b("reste à sa place, aucune sauvegarde ne change.", left, y - 5.0, 3.4, align="LEFT", col="7A2E2E")


def setup_render():
    sc = bpy.context.scene
    try:
        sc.render.engine = "BLENDER_WORKBENCH"
    except TypeError as e:
        raise SystemExit(f"moteur Workbench introuvable : {e}")
    sh = sc.display.shading
    sh.light = "FLAT"
    sh.color_type = "OBJECT"
    sh.show_specular_highlight = False
    sh.show_object_outline = False
    sh.show_shadows = False
    sh.show_cavity = False
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.render.film_transparent = False
    if sc.world is None:
        sc.world = bpy.data.worlds.new("W")
    sc.world.color = rgb("FFFFFF")
    sc.render.image_settings.file_format = "PNG"
    sc.render.resolution_percentage = 100
    sc.render.filter_size = 1.0
    cam = bpy.data.cameras.new("Cam")
    cam.type = "ORTHO"
    cam.sensor_fit = "HORIZONTAL"
    ob = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(ob)
    sc.camera = ob
    return sc, ob


def load_rgba(p):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def render_box(sc, cam, bx0, by0, bx1, by1, out):
    """Rend la boîte Blender (bx0, by0)-(bx1, by1) à PPM pixels par mètre."""
    w, h = bx1 - bx0, by1 - by0
    sc.render.resolution_x = int(round(w * PPM))
    sc.render.resolution_y = int(round(h * PPM))
    cam.location = ((bx0 + bx1) / 2, (by0 + by1) / 2, 100.0)
    cam.rotation_euler = (0, 0, 0)
    cam.data.ortho_scale = max(w, h) if w >= h else max(w, h)
    cam.data.sensor_fit = "HORIZONTAL" if w >= h else "VERTICAL"
    cam.data.clip_end = 300.0
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
    return load_rgba(out)


def save_png_rgb(arr, path):
    import struct
    import zlib
    a = (np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)[::-1]
    h, w = a.shape[:2]
    sub = a.astype(np.int16)
    sub[:, 1:] -= a[:, :-1].astype(np.int16)
    rows = (sub % 256).astype(np.uint8).reshape(h, w * 3)
    raw = np.concatenate([np.ones((h, 1), np.uint8), rows], axis=1).tobytes()

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + \
        chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


# ---------------------------------------------------------------------------------------------------------------
def main():
    blds, plaques, qlanes = build_additions()
    raw_lamps = []
    for name, r in ALLEYS + EXISTING_LANES_PAVED:
        raw_lamps += lamps_along(r)
    for name, r, _ in SQUARES[1:]:
        x0, z0, x1, z1 = r
        raw_lamps += [(x0 - 1.2, z1 + 1.2), (x1 + 1.2, z1 + 1.2), (x0 - 1.2, z0 - 1.2), (x1 + 1.2, z0 - 1.2)]
    lamps = filter_lamps(blds, raw_lamps)
    ok = run_checks(blds, plaques, qlanes, lamps)
    fig = figures(blds, lamps, qlanes)
    for k, v in fig.items():
        print(f"CHIFFRE {k} = {v:.1f}" if isinstance(v, float) else f"CHIFFRE {k} = {v}", flush=True)
    # JSON pour le Lead (positions proposées, rien n'est dans la Config)
    os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
    data = dict(
        units="mètres du repère de la vallée (2,5 studs par mètre), tailles en studs, cran 0/6/12/18",
        status="proposition du 2026-12-10, à valider par le créateur ; rien dans src/",
        streets=[dict(name=n, rect=r) for n, r in STREETS], sidewalks=SIDEWALKS,
        squares=[dict(name=n, rect=r, note=t) for n, r, t in SQUARES],
        alleys=[dict(name=n, rect=r) for n, r in ALLEYS],
        existing_lanes_paved=[dict(name=n, rect=r) for n, r in EXISTING_LANES_PAVED],
        crossing=CROSSING, bottom_sculpt=dict(rect=BOTTOM, height=-22.0),
        chalet_lots=[dict(id=i, name=n, plaque=p, houses=[dict(x=x, z=z, rot=r) for x, z, r in h])
                     for i, n, p, h in CHALET_LOTS],
        hotels=[dict(id=i, name=n, x=x, z=z, rot=r, size=[HOTEL_W, HOTEL_D], plaque=plaque_of(x, z, HOTEL_D, r))
                for i, n, x, z, r in HOTELS],
        quarters=[dict(tier=t, name=n, center=c, layout="row",
                       houses=[dict(x=x, z=z, rot=r) for x, z, r in quarter_houses(c)[0]], lane=quarter_houses(c)[1])
                  for t, n, c in QUARTERS],
        lamps=[[round(p[0], 2), round(p[1], 2)] for p in lamps],
        murets=MURETS, figures=fig, checks=[dict(name=n, ok=o) for n, o, _ in RESULTS],
    )
    with open(OUT_JSON, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    print("JSON", os.path.relpath(OUT_JSON, ROOT), flush=True)
    # rendu
    sc, cam = setup_render()
    build_scene(blds, plaques, qlanes, lamps)
    build_legend(fig)
    os.makedirs(TMP, exist_ok=True)
    x0, z0, x1, z1 = MAP
    bx0, by0 = B(x1, z0)
    bx1, by1 = B(x0, z1)
    m = render_box(sc, cam, bx0, by0, bx1, by1, os.path.join(TMP, "map.png"))
    ox, oy = LEG_ORIGIN
    Hm = z1 - z0
    leg = render_box(sc, cam, ox - LEG_W / 2, oy - Hm / 2, ox + LEG_W / 2, oy + Hm / 2, os.path.join(TMP, "leg.png"))
    h = min(m.shape[0], leg.shape[0])
    canvas = np.concatenate([m[:h, :, :3], leg[:h, :, :3]], axis=1)
    save_png_rgb(canvas, OUT_PNG)
    for f in os.listdir(TMP):
        os.remove(os.path.join(TMP, f))
    os.rmdir(TMP)
    print(f"IMAGE {os.path.relpath(OUT_PNG, ROOT)} {canvas.shape[1]}x{canvas.shape[0]}", flush=True)
    print("FIN plan_village_agrandi", "CONTROLES OK" if ok else "CONTROLES EN ECHEC", flush=True)


main()
