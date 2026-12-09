"""Contrôle des 10 plans de station (DEC-098, docs/design/MODELES_STATION.md §8 ligne Art, annexes A et B, §9 bis).

Propriétaire : art-blender-artist. Usage (depuis n'importe quel dossier) :
    py -3 -I -X utf8 tools/blender/check_station_plans.py [-v]
Python 3 standard, sans dépendance. Lit les plans générés (assets/plans/station_models/plan_XX_<Id>.json, écrits par
tools/blender/station_plans.py) et REPREND, en lecture seule, la logique et les lecteurs de Config de :
- tools/validation/economy_construction_spots_check.py (emplacements de bâtiment, réserves du front de neige, vestiges,
  allées des skieurs, zones de pistes et de remontées, terrain des débutants, gare aval du télésiège) ;
- tools/studio/check_village_footprints.py (village : bâtiments et sites A/B, 12 maisons, 36 maisons de lotissement,
  lampadaires, Grand-Rue, place ronde, chalets 2 et 3 et glace du lac, annexes de la V1) ;
- tools/validation/economy_station_models_check.py (types d'emplacements, nombres par étape, 10 modèles, lieux de
  beauté) : source unique des nombres, rien n'est recopié ici.
Lieux d'histoire (narration, DEC-098 du 2026-12-09) : empreintes du chapitre 2, 6 pierres du flocon du chapitre 5,
vieux garage des dameuses du chapitre 7 ; positions dans STORY (proposées par l'Art là où la narration ne donne qu'une
intention ; à reprendre par le Lead dans la Config).

Unités : MÈTRES du repère de la vallée (comme ValleyTemplate) ; emprises des types en STUDS (annexe A), converties
avec 2,5 studs par mètre ; cran 0 / 6 / 12 / 18 = façade vers -Z / -X / +Z / +X.

Contrôles (pour chacun des 10 plans) :
 P1. Nombre d'emplacements par étape et par type = §3.2 (modèle 1 + écarts du modèle) ; noyau du Réveil (7) aux
     places fixes de ValleyTemplate.Spots ; mêmes totaux et mêmes monuments à chaque étape dans les 10 plans.
 P2. Identifiants uniques, crans permis, importance = 1..N sans trou, porteur connu (bâtiment du plan ou « plan »).
 P3. Chaque emplacement est dans une aire permise (front de neige, terrasses du village, bas de la vallée, replats
     d'altitude, bords des pistes du haut, replat du sommet) et hors des zones de pistes et de remontées.
 P4. Aucun emplacement n'en touche un autre (écart >= 0,5 m entre emprises).
 P5. Aucun emplacement sur une emprise de bâtiment du plan (+ son parvis de porte), une maison, un lotissement et sa
     ruelle, un quartier et sa ruelle, un chalet, la glace du lac, une plaque, la Grand-Rue, la place ronde, un
     lampadaire du village, la voie ferrée, une allée des skieurs, une réserve ou un vestige (écarts de la règle de
     chaque objet). L'arche peut enjamber une allée : seuls ses deux piliers sont contrôlés.
 P6. Lieux d'histoire vides dans les 10 plans (pierre 4 = Summit.Cairn, point d'arrivée Summit.Arrival libre) : aucun emplacement, aucun bâtiment, aucune maison de quartier dessus.
 P7. Guirlandes : portée <= 20 studs (8 m), chaque bout accroché à une façade ou à un lampadaire.
 P8. Quartiers de renommée : 5 par plan (paliers 6 à 10), 8 maisons chacun ; paliers 6 et 7 sur les terrasses du
     village, 8 à 10 dans le bas de la vallée (sous la voie ferrée) ; aucune maison sur une autre emprise.
 P9. Lieux de beauté (B1 du contrôle de l'économie) : à leur ouverture, chaque lieu a ses 5 types garantis à 30 m.
 P10. Emplacements rattachés à un bâtiment : 45 % au moins (cible du document : environ 60 %).
"""

from __future__ import annotations

import glob
import importlib.util
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PLAN_DIR = os.path.join(ROOT, "assets", "plans", "station_models")
VERBOSE = "-v" in sys.argv
S = 2.5  # studs par mètre de la carte (ValleyTemplate.SpotStudsPerMeter)
CRANS = (0, 6, 12, 18)


def _load(name, rel):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, rel))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


SPOTS = _load("met_spots_check", "tools/validation/economy_construction_spots_check.py")
VILLAGE = _load("met_village_check", "tools/studio/check_village_footprints.py")
ECO = _load("met_station_models_check", "tools/validation/economy_station_models_check.py")

TYPES = ECO.TYPES  # id -> (nom, (L, P) studs, hauteur, bases)
STAGE_IDS = [s[0] for s in ECO.STAGES]
REVEIL_CORE = ECO.REVEIL_CORE

# ---------------------------------------------------------------------------------------------------------------
# Lieux d'histoire (narration : docs/narrative/CARNET_PLANS_EMILE.md §4, chapitres 2, 5 et 7 ; positions relues par la
# narration, commit bceef38). Positions en m. Pierre 4 = pierre d'Émile EXISTANTE (Config/Summit.Cairn, lue dans la
# Config par economy_station_models_check), pas une nouvelle pierre. Le point d'arrivée « Y aller » du replat
# (Config/Summit.Arrival, à 10 m devant la pierre) reste libre : réserve à part.
CAIRN = ECO.CAIRN
_arr = re.search(r"\bArrival = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\)", ECO.SUMMIT)
ARRIVAL = (float(_arr.group(1)), float(_arr.group(2)))
STORY = {
    "Empreintes du chapitre 2 (ligne)": ("seg", ((-170.0, 150.0), (-150.0, 230.0)), 4.0),
    "Empreintes du chapitre 2 (arrêt net, neige lisse)": ("disc", (-150.0, 230.0), 6.0),
    "Pierre du flocon 1 (lisière, entre les cabanes A et B)": ("disc", (-178.0, 120.0), 4.0),
    "Pierre du flocon 2 (gare aval du télésiège d'Émile)": ("disc", (-143.0, -6.0), 4.0),
    "Pierre du flocon 3 (gare amont, bord du replat du bar)": ("disc", (-160.0, 327.0), 4.0),
    "Pierre du flocon 4 (pierre d'Émile, Config/Summit.Cairn)": ("disc", CAIRN, 4.0),
    "Point d'arrivée du replat du sommet (« Y aller », Config/Summit.Arrival)": ("disc", ARRIVAL, 4.0),
    "Pierre du flocon 5 (crête du cirque, hors gabarit)": ("disc", (15.0, 575.0), 4.0),
    "Pierre du flocon 6 (rocher fendu, bord du massif commun)": ("disc", (-40.0, 650.0), 6.0),
    "Vieux garage des dameuses (chapitre 7, forêt du 2e couloir)": ("rect", (-187.0, 39.0, -173.0, 51.0), 3.0),
}
# Gravures de la lanterne (DEC-097 point 17) : à moins de 60 studs (24 m) de la gare historique ; aucun emplacement à
# moins de 6 m d'une gravure -> disque de 30 m autour de la gare.
ENGRAVINGS = ("disc", (-158.0, -60.0), 30.0)

# Aires permises (rectangles x0, z0, x1, z1 en m). Le bas de la vallée (z < -366) demande le modelage du terrain
# accepté par le créateur (MODELES_STATION §9 Q1) : rectangle proposé au Lead dans la fiche.
AREAS = {
    "front": (-148.0, -110.0, 148.0, -5.0),
    "village": (-150.0, -375.0, 150.0, -125.0),
    "bottom": (-150.0, -422.0, 150.0, -366.0),
    "altbar": (-197.0, 262.0, -152.0, 358.0),
    "forest_left": (-197.0, 70.0, -152.0, 262.0),
    "forest_right": (102.0, 95.0, 197.0, 432.0),
    "upper_left": (-197.0, 358.0, -152.0, 432.0),
    "summit": (-95.0, 488.0, 95.0, 545.0),
}
RAIL = (-190.0, -362.0, 190.0, -354.0)
BOTTOM_TOP = -366.0
QUARTER_TIERS = (6, 7, 8, 9, 10)
QUARTER_NAMES = {6: "Les Sorbiers", 7: "Les Balcons", 8: "Les Myrtilles", 9: "Le Quartier du train", 10: "Le Pré de Steve"}  # DEC-112 : nom affiché
HOUSE_STUDS = 24.0  # maison de quartier : même emprise que les maisons de lotissement (24 x 24 studs)


# ---------------------------------------------------------------------------------------------------------------
# Géométrie
def facade(rot):
    yaw = math.radians(rot * 15)
    return round(-math.sin(yaw), 6), round(-math.cos(yaw), 6)


def rect_c(x, z, w, d, rot=0):
    """Rectangle (x0, z0, x1, z1) d'une emprise w x d (m, w le long de la façade) au cran rot (6 et 18 : tourné)."""
    if rot in (6, 18):
        w, d = d, w
    return (x - w / 2, z - d / 2, x + w / 2, z + d / 2)


def apron(x, z, w, d, rot, size=4.0):
    """Parvis de porte : size x size m devant le milieu de la façade (porte, plaque, sortie des avatars)."""
    fx, fz = facade(rot)
    hd = d / 2  # d = profondeur (perpendiculaire à la façade) quel que soit le cran
    cx, cz = x + fx * (hd + size / 2), z + fz * (hd + size / 2)
    return (cx - size / 2, cz - size / 2, cx + size / 2, cz + size / 2)


def rect_gap(a, b):
    dx = max(b[0] - a[2], a[0] - b[2], 0.0)
    dz = max(b[1] - a[3], a[1] - b[3], 0.0)
    if dx == 0 and dz == 0:
        return -min(a[2] - b[0], b[2] - a[0], a[3] - b[1], b[3] - a[1])
    return math.hypot(dx, dz)


def seg_rect_dist(r, a, b):
    best = math.inf
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) / 0.25) + 1
    for i in range(n + 1):
        t = i / n
        p = (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))
        dx = max(r[0] - p[0], 0.0, p[0] - r[2])
        dz = max(r[1] - p[1], 0.0, p[1] - r[3])
        best = min(best, math.hypot(dx, dz))
    return best


def disc_rect_dist(r, c, rad):
    dx = max(r[0] - c[0], 0.0, c[0] - r[2])
    dz = max(r[1] - c[1], 0.0, c[1] - r[3])
    return math.hypot(dx, dz) - rad


def inside(r, area, margin=0.0):
    return r[0] >= area[0] + margin and r[1] >= area[1] + margin and r[2] <= area[2] - margin and r[3] <= area[3] - margin


def ob_dist(ob, r):
    """Distance (m) entre un rectangle et un obstacle (négative = chevauchement)."""
    kind, g = ob["kind"], ob["geom"]
    if kind == "rect":
        return rect_gap(r, g)
    if kind == "disc":
        return disc_rect_dist(r, g[0], g[1])
    return seg_rect_dist(r, g[0], g[1]) - g[2]  # seg : (a, b, demi-largeur)


def ob_bbox(ob):
    kind, g = ob["kind"], ob["geom"]
    if kind == "rect":
        return g
    if kind == "disc":
        return (g[0][0] - g[1], g[0][1] - g[1], g[0][0] + g[1], g[0][1] + g[1])
    a, b, h = g
    return (min(a[0], b[0]) - h, min(a[1], b[1]) - h, max(a[0], b[0]) + h, max(a[1], b[1]) + h)


def obstacle(name, kind, geom, gap, cat):
    o = dict(name=name, kind=kind, geom=geom, gap=gap, cat=cat)
    o["bbox"] = ob_bbox(o)
    return o


def type_size_m(t):
    L, P = TYPES[t][1]
    return L / S, P / S


def slot_rect(s):
    w, d = type_size_m(s["type"])
    return rect_c(s["x"], s["z"], w, d, s["rot"])


def arch_posts(s):
    """Deux piliers de l'arche (0,8 m x profondeur) aux bouts de sa portée."""
    w, d = type_size_m("Arch")
    x0, z0, x1, z1 = rect_c(s["x"], s["z"], w, d, s["rot"])
    if s["rot"] in (0, 12):
        return [(x0, z0, x0 + 0.8, z1), (x1 - 0.8, z0, x1, z1)]
    return [(x0, z0, x1, z0 + 0.8), (x0, z1 - 0.8, x1, z1)]


# ---------------------------------------------------------------------------------------------------------------
# Config (lecture seule, par les lecteurs des contrôles existants)
_CACHE = {}


def config():
    if _CACHE:
        return _CACHE
    tpl = SPOTS.read_template()
    spm = tpl["studs_per_meter"]
    assert abs(spm - S) < 1e-9, "SpotStudsPerMeter a changé"
    emp = {e[0]: e for e in tpl["emplacements"]}
    reserves = dict(SPOTS.RESERVES)
    reserves.update(SPOTS.read_heritage(spm))
    if tpl["school_ground"]:
        reserves["terrain des débutants (ValleyTemplate.SchoolGround)"] = tpl["school_ground"]
    cx = tpl["chair_bottom"][0]
    reserves[f"gare aval du télésiège (x = {cx:g})"] = (cx - SPOTS.CHAIR_FOOT_HALF, -15, cx + SPOTS.CHAIR_FOOT_HALF, -3)
    vcfg = VILLAGE.load()
    after = VILLAGE.after_chalet()
    annexes, _, _ = VILLAGE.annex_rects()
    _CACHE.update(tpl=tpl, emp=emp, reserves=reserves, village=vcfg, after=after, annexes=annexes,
                  spots=tpl["spots"], alleys=tpl["alleys"], alley_half=tpl["alley_half"],
                  corridors=tpl["zones"].get("Slope", []) + tpl["zones"].get("Lift", []))
    return _CACHE


def vrect(r):
    """Rectangle du contrôle du village (x0, x1, z0, z1) -> (x0, z0, x1, z1)."""
    return (r[0], r[2], r[1], r[3])


def model_spec(mid):
    for m in ECO.MODELS:
        if m[0] == mid:
            return m
    raise KeyError(mid)


VILLAGE_AB = ("Station", "Rink", "Resto", "Inn", "Igloo")  # ordre de la colonne « Village » du §2.2


def chosen_village_sites(village_ab):
    return {b: village_ab[i] for i, b in enumerate(VILLAGE_AB)}


def static_obstacles():
    """Obstacles communs aux 10 plans."""
    c = config()
    out = []
    for name, r in c["reserves"].items():
        gap = 1.0 if name.startswith("pied des pistes") else 2.0
        out.append(obstacle(name, "rect", r, gap, "reserve"))
    for name, (a, b) in c["alleys"].items():
        out.append(obstacle(f"allée {name}", "seg", (a, b, c["alley_half"]), 0.5, "alley"))
    for k, z in enumerate(c["corridors"]):
        out.append(obstacle(f"couloir de piste ou de remontée {k + 1}", "rect", (z[0], z[1], z[2], z[3]), 1.0, "corridor"))
    v = c["village"]
    out.append(obstacle("Grand-Rue", "rect", (-v["half"], v["bottom"], v["half"], v["top"]), 0.5, "street"))
    out.append(obstacle("place ronde", "disc", ((v["plaza"][0], v["plaza"][1]), v["plaza"][2]), 0.5, "street"))
    for k, p in enumerate(v["lamps"]):
        out.append(obstacle(f"lampadaire du village {k + 1}", "disc", (p, 0.6), 0.6, "lamp"))
    ab_sites = {"Station", "Rink", "Resto", "Inn", "Igloo"}
    for name, building, s in v["sites"]:
        if building in ab_sites:
            continue  # sites A/B : selon le plan
        r = vrect(s["rect"])
        out.append(obstacle(f"village {name}", "rect", r, 1.0, "building"))
        if building not in ("Fountain", "Tree", "Bandstand", "Lights", "Gate"):
            out.append(obstacle(f"parvis {name}", "rect", apron(s["x"], s["z"], s["w"] / S, s["d"] / S, int(s["rot"])),
                                0.0, "apron"))
    for lot_id, plaque, houses in v["lots"]:
        xs = [h[0] for h in houses]
        out.append(obstacle(f"ruelle {lot_id}", "rect", (min(xs) - 5.5, plaque[1] - 2, max(xs) + 5.5, plaque[1] + 2),
                            0.3, "lane"))
        out.append(obstacle(f"plaque {lot_id}", "rect", (plaque[0] - 1.6, plaque[1] - 1.6, plaque[0] + 1.6, plaque[1] + 1.6),
                            0.5, "plate"))
    for name, r, _ in c["after"]:
        out.append(obstacle(f"après-chalet {name}", "rect", vrect(r), 1.0, "chalet"))
    for sid in ("Summit_A", "Summit_B"):  # site choisi à la découverte : les deux restent libres
        e = c["emp"][sid]
        out.append(obstacle(f"grand chalet {sid}", "rect", SPOTS.rect_of(e, S), 2.0, "chalet"))
    out.append(obstacle("voie ferrée", "rect", RAIL, 1.0, "rail"))
    for px in (-185.0, 185.0):
        out.append(obstacle(f"portail du tunnel x = {px:g}", "rect", (px - 6, -368.0, px + 6, -348.0), 1.0, "rail"))
    for name, (kind, g, r) in STORY.items():
        if kind == "seg":
            out.append(obstacle(name, "seg", (g[0], g[1], r), 0.0, "story"))
        elif kind == "disc":
            out.append(obstacle(name, "disc", (g, r), 0.0, "story"))
        else:
            out.append(obstacle(name, "rect", g, r, "story"))
    out.append(obstacle("gravures de la lanterne (60 studs autour de la gare historique + 6 m)", "disc",
                        (ENGRAVINGS[1], ENGRAVINGS[2]), 0.0, "story"))
    return out


def building_list(plan):
    """Bâtiments du plan : [(id, famille, x, z, rot, w m, d m, lieu)] (emplacements choisis + sites A/B du village)."""
    c = config()
    out = []
    for fam, sid in plan["buildings"].items():
        e = c["emp"][sid]
        out.append((sid, fam, e[2], e[3], e[4], e[5] / S, e[6] / S, e[7]))
    ab = plan["village_sites"]
    seen = {}
    for name, building, s in c["village"]["sites"]:
        if building in ab:
            seen[building] = seen.get(building, 0) + 1
            if "AB"[seen[building] - 1] != ab[building]:
                continue
        out.append((f"Village_{name}", building, s["x"], s["z"], int(s["rot"]), s["w"] / S, s["d"] / S, "Village"))
    return out


def model_obstacles(plan):
    c = config()
    out = []
    for bid, fam, x, z, rot, w, d, lieu in building_list(plan):
        if not bid.startswith("Village_"):
            out.append(obstacle(f"bâtiment {bid}", "rect", rect_c(x, z, w, d, rot), 1.0, "building"))
            out.append(obstacle(f"parvis {bid}", "rect", apron(x, z, w, d, rot), 0.0, "apron"))
        elif fam in VILLAGE_AB:
            out.append(obstacle(f"village {bid}", "rect", rect_c(x, z, w, d, rot), 1.0, "building"))
            out.append(obstacle(f"parvis {bid}", "rect", apron(x, z, w, d, rot), 0.0, "apron"))
    chosen = set(plan["buildings"].values())
    for name, family, sid, k, r in c["annexes"]:
        if sid in chosen:
            out.append(obstacle(f"annexe V1 {name} ({sid})", "rect", r, 1.0, "building"))
    for q in plan.get("quarters", []):
        for h in q["houses"]:
            r = rect_c(h["x"], h["z"], HOUSE_STUDS / S, HOUSE_STUDS / S, h["rot"])
            out.append(obstacle(f"quartier {q['tier']} maison {h['id']}", "rect", r, 1.0, "quarter"))
            out.append(obstacle(f"parvis {h['id']}", "rect", apron(h["x"], h["z"], HOUSE_STUDS / S, HOUSE_STUDS / S,
                                                                    h["rot"], 3.0), 0.0, "apron"))
        for k, ln in enumerate(q.get("lanes", [])):
            out.append(obstacle(f"ruelle du quartier {q['tier']} n° {k + 1}", "rect", tuple(ln), 0.3, "lane"))
    return out


def all_obstacles(plan):
    return static_obstacles() + model_obstacles(plan)


def clear_of(r, obstacles, skip_alleys=False):
    """Premier obstacle trop proche du rectangle r (ou None)."""
    for ob in obstacles:
        if skip_alleys and ob["cat"] == "alley":
            continue
        b = ob["bbox"]
        g = ob["gap"]
        if r[0] > b[2] + g or r[2] < b[0] - g or r[1] > b[3] + g or r[3] < b[1] - g:
            continue
        if ob_dist(ob, r) < g:
            return ob
    return None


def in_areas(r):
    return [k for k, a in AREAS.items() if inside(r, a)]


def expected_counts(mid):
    """Emplacements AJOUTÉS par étape et par type (§3.2), noyau du Réveil compris à E0."""
    deltas = model_spec(mid)[7]
    out = []
    for sid, _, ref in ECO.STAGES:
        c = dict(ref)
        if sid == "E0":
            for t in REVEIL_CORE.values():
                c[t] = c.get(t, 0) + 1
        for t, n in deltas.get(sid, {}).items():
            c[t] = c.get(t, 0) + n
        out.append({t: n for t, n in c.items() if n})
    return out


# ---------------------------------------------------------------------------------------------------------------
def check_plan(plan, res, beauty_points):
    mid = plan["id"]
    slots = plan["slots"]
    chk = res

    # P1 nombres
    exp = expected_counts(mid)
    got = [dict() for _ in STAGE_IDS]
    for s in slots:
        i = STAGE_IDS.index(s["stage"])
        got[i][s["type"]] = got[i].get(s["type"], 0) + 1
    bad = [f"{STAGE_IDS[i]} {t} {got[i].get(t, 0)} au lieu de {exp[i].get(t, 0)}" for i in range(len(STAGE_IDS))
           for t in set(exp[i]) | set(got[i]) if got[i].get(t, 0) != exp[i].get(t, 0)]
    chk(f"{mid} P1 nombres par étape et par type (§3.2), total {len(slots)}", not bad, "; ".join(bad))
    spots = config()["spots"]
    core_bad = []
    for place, t in REVEIL_CORE.items():
        x, z, rot = spots[place]
        hit = [s for s in slots if s.get("reveil") == place]
        if len(hit) != 1 or hit[0]["type"] != t or abs(hit[0]["x"] - x) > 1e-6 or abs(hit[0]["z"] - z) > 1e-6 \
                or hit[0]["stage"] != "E0":
            core_bad.append(place)
    chk(f"{mid} P1 noyau du Réveil aux places fixes (7)", not core_bad, f"{core_bad}")

    # P2 identifiants, crans, importance, porteur
    ids = [s["id"] for s in slots]
    imps = sorted(s["importance"] for s in slots)
    hosts = {b[0] for b in building_list(plan)} | {"plan", "reveil"} | {f"Q{q['tier']}" for q in plan["quarters"]} \
        | {"Heritage_Buvette", "Refuge", "Lake"}
    bad = [s["id"] for s in slots if s["rot"] not in CRANS or s["host"] not in hosts]
    chk(f"{mid} P2 identifiants uniques, crans, importance 1..N, porteurs connus",
        len(set(ids)) == len(ids) and imps == list(range(1, len(slots) + 1)) and not bad, f"{bad[:8]}")

    obstacles = all_obstacles(plan)
    rects = {}
    for s in slots:
        if s["type"] != "Garland":
            rects[s["id"]] = slot_rect(s)

    # P3 aires permises
    bad = [sid for sid, r in rects.items() if not in_areas(r)]
    chk(f"{mid} P3 aires permises ({len(rects)} emprises au sol)", not bad, f"{bad[:10]}")

    # P4 emplacements entre eux
    items = sorted(rects.items(), key=lambda kv: kv[1][0])
    bad = []
    for i, (a, ra) in enumerate(items):
        for b, rb in items[i + 1:]:
            if rb[0] > ra[2] + 0.5:
                break
            if rect_gap(ra, rb) < 0.5:
                bad.append(f"{a}/{b}")
    chk(f"{mid} P4 aucun emplacement n'en touche un autre (>= 0,5 m)", not bad, "; ".join(bad[:10]))

    # P5 obstacles
    bad = []
    for s in slots:
        if s["type"] == "Garland":
            continue
        obs = obstacles
        if s["host"] == "reveil":
            # noyau du Réveil : places fixes de ValleyTemplate.Spots, déjà contrôlées par
            # economy_construction_spots_check.py (dans la terrasse de la buvette et le front du guichet par conception)
            obs = [o for o in obstacles if o["cat"] != "reserve"]
        if s["type"] == "Arch":
            for post in arch_posts(s):
                ob = clear_of(post, obstacles)
                if ob:
                    bad.append(f"{s['id']} (pilier) / {ob['name']}")
            ob = clear_of(rects[s["id"]], obs, skip_alleys=True)
        else:
            ob = clear_of(rects[s["id"]], obs)
        if ob:
            bad.append(f"{s['id']} / {ob['name']} ({ob_dist(ob, rects[s['id']]):.2f} m, règle {ob['gap']:g} m)")
    chk(f"{mid} P5 emplacements hors bâtiments, rues, réserves, vestiges ({len(obstacles)} obstacles)", not bad,
        "; ".join(bad[:10]))

    # P6 lieux d'histoire : emplacements, bâtiments du plan, maisons des quartiers
    story = [o for o in obstacles if o["cat"] == "story"]
    bad = []
    for s in slots:
        r = rects.get(s["id"])
        if r is None:  # guirlande : ses deux bouts
            r = (min(s["a"][0], s["b"][0]), min(s["a"][1], s["b"][1]), max(s["a"][0], s["b"][0]), max(s["a"][1], s["b"][1]))
        for o in story:
            if ob_dist(o, r) < o["gap"]:
                bad.append(f"{s['id']} / {o['name']}")
    for o in model_obstacles(plan):
        if o["cat"] in ("building", "quarter"):
            for st in story:
                if ob_dist(st, o["geom"]) < st["gap"]:
                    bad.append(f"{o['name']} / {st['name']}")
    chk(f"{mid} P6 lieux d'histoire vides (empreintes, 6 pierres dont la pierre d'Émile, arrivée du sommet, vieux garage, gravures)", not bad, "; ".join(bad[:10]))

    # P7 guirlandes
    lamp_pts = [o["geom"][0] for o in obstacles if o["cat"] == "lamp"] + \
        [(s["x"], s["z"]) for s in slots if s["type"] == "Lamp"]
    walls = [o["geom"] for o in obstacles if o["cat"] in ("building", "quarter", "chalet")] + \
        [r for k, r in config()["reserves"].items() if "buvette" in k or "guichet" in k]

    def anchored(p):
        if any(math.dist(p, q) <= 1.0 for q in lamp_pts):
            return True
        return any(r[0] - 1.0 <= p[0] <= r[2] + 1.0 and r[1] - 1.0 <= p[1] <= r[3] + 1.0 for r in walls)
    bad = []
    for s in slots:
        if s["type"] != "Garland":
            continue
        span = math.dist(s["a"], s["b"])
        own_posts = s["host"] == "reveil"  # fanions du Réveil : la base Bunting a ses deux mâts
        if span > TYPES["Garland"][1][0] / S + 1e-6 or not (own_posts or (anchored(s["a"]) and anchored(s["b"]))):
            bad.append(f"{s['id']} portée {span:.1f} m")
    chk(f"{mid} P7 guirlandes : portée <= 8 m, bouts accrochés", not bad, "; ".join(bad))

    # P8 quartiers
    qs = plan["quarters"]
    bad = []
    if sorted(q["tier"] for q in qs) != list(QUARTER_TIERS):
        bad.append("paliers")
    stat = static_obstacles()
    model_no_q = model_obstacles(dict(plan, quarters=[]))
    for q in qs:
        if len(q["houses"]) != 8:
            bad.append(f"Q{q['tier']} : {len(q['houses'])} maisons")
        for h in q["houses"]:
            r = rect_c(h["x"], h["z"], HOUSE_STUDS / S, HOUSE_STUDS / S, h["rot"])
            zone = AREAS["village"] if q["tier"] <= 7 else AREAS["bottom"]
            if not inside(r, zone) or (q["tier"] >= 8 and r[3] > BOTTOM_TOP):
                bad.append(f"{h['id']} hors de sa zone")
            ob = clear_of(r, [o for o in stat + model_no_q if o["cat"] not in ("alley",)])
            if ob:
                bad.append(f"{h['id']} / {ob['name']}")
        for q2 in qs:
            if q2["tier"] <= q["tier"]:
                continue
            for h in q["houses"]:
                for h2 in q2["houses"]:
                    if rect_gap(rect_c(h["x"], h["z"], 9.6, 9.6, h["rot"]), rect_c(h2["x"], h2["z"], 9.6, 9.6, h2["rot"])) < 2:
                        bad.append(f"{h['id']}/{h2['id']}")
    chk(f"{mid} P8 quartiers : 5 x 8 maisons, paliers 6-7 au village, 8-10 sous la voie ferrée, sans chevauchement",
        not bad, "; ".join(bad[:10]))

    # P9 lieux de beauté
    bad = []
    for lieu, (stage_idx, types) in ECO.LIEUX.items():
        p = beauty_points(plan)[lieu]
        present = [s for s in slots if STAGE_IDS.index(s["stage"]) <= stage_idx]
        for t in types:
            if not any(s["type"] == t and math.dist((s["x"], s["z"]), p) <= 30.0 for s in present):
                bad.append(f"{lieu} : {t}")
    chk(f"{mid} P9 lieux de beauté : 5 types garantis à 30 m à l'ouverture", not bad, "; ".join(bad))

    # P10 rattachement
    attached = sum(1 for s in slots if s["host"] not in ("plan", "reveil"))
    share = attached / len(slots)
    chk(f"{mid} P10 emplacements rattachés à un bâtiment : {attached}/{len(slots)} ({share:.0%}, cible ≈ 60 %)", share >= 0.45)
    return got


def beauty_points(plan):
    """Lieux de beauté : pied des pistes, location (site du plan), buvette, village (haut de la Grand-Rue)."""
    e = config()["emp"][plan["buildings"]["Rental"]]
    return {"Base": SPOTS.FOOT, "Rental": (e[2], e[3]), "Cafe": SPOTS.CAFE, "Village": (0.0, -170.0)}


def main():
    files = sorted(glob.glob(os.path.join(PLAN_DIR, "plan_*.json")))
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        if VERBOSE or not cond:
            print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail and not cond else ""))

    print(f"Plans lus : {len(files)} dans {os.path.relpath(PLAN_DIR, ROOT)}")
    chk("10 plans, un par modèle de MODELES_STATION §2.1", len(files) == len(ECO.MODELS) == 10)
    per_stage = {}
    for f in files:
        plan = json.load(open(f, encoding="utf-8"))
        got = check_plan(plan, chk, beauty_points)
        per_stage[plan["id"]] = [(sum(g.values()), g.get("Monument", 0)) for g in got]
        print(f"  {plan['order']:2d} {plan['id']:14s} {len(plan['slots'])} emplacements, "
              f"{sum(len(q['houses']) for q in plan['quarters'])} maisons de quartier")
    # Information (ne fait pas échouer) : lieux d'histoire qui touchent une zone de piste ou de remontée de la
    # Config. Les plans n'y mettent rien ; le tracé des pistes C/K/L et des remontées reste au Lead.
    corr = [o for o in static_obstacles() if o["cat"] == "corridor"]
    for o in static_obstacles():
        if o["cat"] != "story":
            continue
        for z in corr:
            d = ob_dist(o, z["geom"])
            if d < 0:
                print(f" [INFO] {o['name']} entre de {-d:.1f} m dans la zone « {z['name']} » "
                      f"(x {z['geom'][0]:g}..{z['geom'][2]:g}, z {z['geom'][1]:g}..{z['geom'][3]:g}) : à garder hors du tracé")
    same = len({tuple(v) for v in per_stage.values()}) == 1
    chk("mêmes totaux et mêmes monuments à chaque étape dans les 10 plans (T3)", same,
        f"{per_stage}")
    ok = all(results)
    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if ok else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
