"""Plan du haut autour du grand chalet, vue de dessus (DEC-128 point 4 : « même type de plan pour le haut »).

Propriétaire : art-blender-artist. Document à montrer au créateur AVANT tout code : rien n'est écrit dans src/ ni dans
Studio. Même méthode que tools/blender/plan_village_agrandi.py (rendu Workbench à plat), avec en plus le RELIEF :
le fond de l'image est l'ombrage du terrain proposé, calculé par tools/blender/massif_relief.py (miroir Python du bloc
RELIEF de ValleyTemplate et de BuildMountain), avec les courbes de niveau tous les 5 m.
    blender --background --factory-startup --python tools/blender/plan_haut_grand_chalet.py
    (variable d'environnement MET_MUTATION=1 : essai de mutation, les contrôles C1 et C7 doivent échouer)
Sorties :
    docs/reports/plan-haut-grand-chalet-2026-12-10.png             (image du plan + légende)
    assets/plans/haut_grand_chalet/plan_haut_grand_chalet.json     (positions proposées et chiffres, pour le Lead)

L'EXISTANT (gris) est lu en lecture seule dans la Config : Config/Summit (replat, emplacements Summit_A et Summit_B,
plaques P1 et P2, sortie, longue-vue, pierre d'Émile, arrivée « Y aller », poteau « Redescendre », sentier, rampe et
jalons), Config/AfterChalet (poteau du sentier rapide), ValleyTemplate (emplacements, zones de pistes et de remontées),
réserves d'histoire (pierres du flocon 4, 5, 6) et décor de l'étape E7 des 10 plans de station.
Les AJOUTS (couleurs) sont définis ci-dessous en MÈTRES du repère de la vallée (2,5 studs par mètre) ; tailles en studs.
Cran 0 / 6 / 12 / 18 = façade vers -Z / -X / +Z / +X.

Contrôles faits à chaque exécution (sortie « CONTROLE ... OK / ECHEC ») :
 C1. Aucun ajout ne touche l'existant du sommet (les DEUX emplacements du grand chalet, plaques, sortie, pierre d'Émile,
     poteaux, décor E7 des plans de station), à 1 m près.
 C2. Aucun bâtiment sur une allée, sur la rampe du sentier (6 m de part et d'autre de l'axe) ni sur le parvis d'un
     emplacement (bande libre devant chaque façade, plaques et sortie des personnages).
 C3. Deux bâtiments ajoutés sont à 2 m au moins l'un de l'autre (petit décor : 0,5 m).
 C4. Tout est sur le replat (actuel ou agrandi). Exception : belvédère et aire d'envol sur pilotis, accrochés au bord
     du replat et pas plus de 10 m au-delà.
 C5. Aucune nouvelle plaque à moins de 18 m (45 studs) d'une autre plaque, et à 6 m au moins d'un poteau.
 C6. Rien sur une zone interdite (pierres 4, 5, 6, arrivée « Y aller », paroi réservée à l'histoire, départ de la luge
     réservé, pistes et remontées).
 C7. Le terrain remodelé ne change pas (|écart| <= 0,1 m) : pistes, remontées et haut du gabarit (z <= 440 m), rampe et
     sentier, les deux emplacements, la pierre d'Émile, les pierres 5 et 6 ; la crête commune avec la vallée d'en face
     et les crêtes entre vallées voisines ne baissent pas de plus de 0,5 m.
"""

import bpy
import json
import math
import os
import re
import sys
import glob

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_station_plans as C  # noqa: E402
import massif_relief as MR  # noqa: E402

ROOT = C.ROOT
S = C.S  # 2,5 studs par mètre de la carte
OUT_PNG = os.path.join(ROOT, "docs", "reports", "plan-haut-grand-chalet-2026-12-10.png")
OUT_JSON = os.path.join(ROOT, "assets", "plans", "haut_grand_chalet", "plan_haut_grand_chalet.json")
TMP = os.path.join(ROOT, "assets", "plans", "haut_grand_chalet", "_tmp")
MUTATION = os.environ.get("MET_MUTATION") == "1"

PPM = 8.0  # pixels par mètre (plan)
LEG_PPM = 5.0  # pixels par mètre (légende)
MAP = (-135.0, 415.0, 135.0, 600.0)  # x0, z0, x1, z1 (m) : cadre de l'image
STAT = (-200.0, 400.0, 200.0, 760.0)  # grille du relief : toute la largeur de la vallée, jusqu'au replat d'en face
LEG_W = 270.0  # largeur de la légende (m de l'image)
LEG_ORIGIN = (3000.0, 0.0)
GRID_STEP = 1.0  # m, grille du relief (rendu)


# ---------------------------------------------------------------------------------------------------------------
# Existant (lecture seule)
def _read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read()


SUMMIT_SRC = _read("src/shared/Config/Summit.luau")
AFTER_SRC = _read("src/shared/Config/AfterChalet.luau")
NUM = r"(-?[\d.]+)"


def v2(src, key):
    m = re.search(rf"\b{key} = Vector2\.new\({NUM}, {NUM}\)", src)
    return (float(m.group(1)), float(m.group(2)))


def v3(src, key, local=False):
    pat = rf"\blocal {key} = Vector3\.new\({NUM}, {NUM}, {NUM}\)" if local else \
        rf"\b{key} = Vector3\.new\({NUM}, {NUM}, {NUM}\)"
    m = re.search(pat, src)
    return (float(m.group(1)), float(m.group(2)), float(m.group(3)))


def num(src, key):
    return float(re.search(rf"\b{key} = {NUM}", src).group(1))


_trail = re.search(r"\bTrail = \{(.*?)\n\t\}", SUMMIT_SRC, re.S).group(1)
TRAIL = [(float(a), float(b)) for a, b in re.findall(rf"Vector2\.new\({NUM}, {NUM}\)", _trail)]
RAMP_FROM = int(num(SUMMIT_SRC, "RampFrom"))
RAMP = TRAIL[RAMP_FROM - 1:]
CAIRN = v2(SUMMIT_SRC, "Cairn")
ARRIVAL = v2(SUMMIT_SRC, "Arrival")
SIGN_OFF = v2(SUMMIT_SRC, "SignpostOffset")
SIGNPOST = (ARRIVAL[0] + SIGN_OFF[0], ARRIVAL[1] + SIGN_OFF[1])
SUMMIT_POST = v2(AFTER_SRC, "SummitPost")
PLATEAU = (*v2(SUMMIT_SRC, "PlateauMin"), *v2(SUMMIT_SRC, "PlateauMax"))
P1 = v3(SUMMIT_SRC, "P1", local=True)
P2 = v3(SUMMIT_SRC, "P2", local=True)
EXIT = v3(SUMMIT_SRC, "ExitPoint")
SPYGLASS = v3(SUMMIT_SRC, "Spyglass")
POLE_SPACING = num(SUMMIT_SRC, "PoleSpacingMeters")
POLE_SIDE = num(SUMMIT_SRC, "PoleSideStuds") / S
POLE_FIRST = int(num(SUMMIT_SRC, "PoleFirstIndex"))
PLATEAU_H = MR.SC["PlateauHeights"][0]
RAMP_HALF = MR.SC["RampHalfWidth"] + MR.SC["BermWidth"]  # rampe praticable + bourrelets

CFG = C.config()
SITES = {}
for sid in ("Summit_A", "Summit_B"):
    e = CFG["emp"][sid]
    SITES[sid] = dict(x=e[2], z=e[3], w=e[5], d=e[6], rect=C.SPOTS.rect_of(e, S))
assert abs(PLATEAU_H - 97.6) < 1e-6 and RAMP[-1] == (-10.0, 500.0), "Config du sommet changée : relire le plan"


def chalet_pt(site, p):
    """Repère du chalet (studs, façade vers -Z, cran 0) -> repère de la vallée (m)."""
    return (site["x"] + p[0] / S, site["z"] + p[2] / S)


def site_plates(site):
    return [chalet_pt(site, P1), chalet_pt(site, P2)]


def site_parvis(site):
    """Bande libre devant la façade : plaques, sortie des personnages, arrivée sur le chantier."""
    x0, z0, x1, z1 = site["rect"]
    return (x0, PLATEAU[1] + 1.0, x1, z0)


def trail_poles():
    """Jalons du sentier : tous les PoleSpacingMeters à partir du point PoleFirstIndex, décalés à droite."""
    pts = []
    carry = 0.0
    for i in range(POLE_FIRST - 1, len(TRAIL) - 1):
        a, b = TRAIL[i], TRAIL[i + 1]
        L = math.dist(a, b)
        ux, uz = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        rx, rz = uz, -ux  # droite du sentier en montant (x vers la droite quand on regarde +Z)
        t = carry
        while t <= L:
            pts.append((a[0] + ux * t + rx * POLE_SIDE, a[1] + uz * t + rz * POLE_SIDE))
            t += POLE_SPACING
        carry = t - L
    return pts


def e7_slots():
    """Décor du sommet prévu par les 10 plans de station (étape E7) : union, pour qu'aucun ajout ne le touche."""
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, "assets", "plans", "station_models", "plan_*.json"))):
        with open(f, encoding="utf-8") as fh:
            plan = json.load(fh)
        for s in plan["slots"]:
            if s["z"] > 480:
                out.append((f"{plan['id']}:{s['id']}", C.slot_rect(s), s["type"]))
    return out


E7 = e7_slots()
STONE5 = (15.0, 575.0)
STONE6 = (-40.0, 650.0)

# ---------------------------------------------------------------------------------------------------------------
# AJOUTS PROPOSÉS (mètres du repère de la vallée)
# Terrain : ailes et balcons au niveau du replat (97,6 m). Pas de terrasse à l'arrière : la pente du fond est la crête
# commune avec la vallée d'en face (vallées 4 à 6 tournées de 180°) et porte les pierres 5 et 6 (variante écartée,
# chiffrée par REJECTED_TERRAIN).
# Ailes de 14 m : au-delà, les talus des vallées voisines entament les crêtes (16 m : -2,7 m ; 20 m : -12,8 m au
# coin des crêtes). Pas de balcon côté A : son remblai déborde sur la rampe du sentier (+4,2 m sur le bourrelet).
NEW_FLAT = [  # nom, rectangle (x0, z0, x1, z1)
    ("Aile du sentier (côté A)", (-98.0, 498.0, -84.0, 538.0)),
    ("Aile des étoiles (côté B)", (84.0, 498.0, 98.0, 538.0)),
    ("Balcon côté B", (8.0, 490.0, 98.0, 498.0)),
]
REJECTED_TERRAIN = [  # grandes ailes (34 m) et terrasse à l'arrière, à +3 m
    (-118.0, 498.0, -84.0, 538.0, 97.6), (84.0, 498.0, 118.0, 538.0, 97.6),
    (-118.0, 547.0, -28.0, 565.0, 100.6), (56.0, 547.0, 118.0, 565.0, 100.6),
]
if MUTATION:  # essai : une terrasse à l'arrière qui entame la crête et la pierre 5
    NEW_FLAT.append(("MUTATION terrasse arrière", (-20.0, 538.0, 50.0, 556.0)))

FLAT_ALL = [PLATEAU] + [r for _, r in NEW_FLAT]

# Bâtiments et objets ajoutés : id, nom, sorte, x, z, cran, L, P (studs), plaque (oui/non), sur pilotis
MAZOT = 20.0  # mazot (chalet d'hôtes) : 20 x 20 studs = 8 m
BUILDINGS = [
    ("MZ_A1", "Mazot A1", "mazot", -40.0, 507.0, 18, MAZOT, MAZOT),
    ("MZ_A2", "Mazot A2", "mazot", -40.0, 519.0, 18, MAZOT, MAZOT),
    ("MZ_A3", "Mazot A3", "mazot", -40.0, 531.0, 18, MAZOT, MAZOT),
    ("MZ_B1", "Mazot B1", "mazot", 40.0, 507.0, 6, MAZOT, MAZOT),
    ("MZ_B2", "Mazot B2", "mazot", 40.0, 519.0, 6, MAZOT, MAZOT),
    ("MZ_B3", "Mazot B3", "mazot", 40.0, 531.0, 6, MAZOT, MAZOT),
    ("OBS", "Observatoire des étoiles", "obs", 88.0, 527.0, 0, 40.0, 40.0),
    ("IG1", "Igloo 1", "igloo", -94.0, 529.0, 0, 12.0, 12.0),
    ("IG2", "Igloo 2", "igloo", -80.0, 529.0, 0, 12.0, 12.0),
    ("IG3", "Igloo 3", "igloo", -87.0, 519.0, 0, 12.0, 12.0),
    ("METEO", "Station météo", "meteo", 94.0, 508.0, 0, 15.0, 15.0),
    ("BEL", "Belvédère VIP", "vip", 25.0, 490.0, 0, 55.0, 30.0),
    ("ENV", "Aire d'envol du parapente", "glide", -89.0, 493.0, 0, 40.0, 25.0),
]
STILTS = {"BEL", "ENV"}
if MUTATION:  # essai : l'observatoire posé sur l'emplacement B
    BUILDINGS = [b if b[0] != "OBS" else ("OBS", b[1], b[2], 60.0, 520.0, 0, 40.0, 40.0) for b in BUILDINGS]

GROUPS = {  # plaques d'achat (une par groupe) : id -> (nom, position)
    "Mazots A": ("3 mazots côté A", (-34.0, 519.0)),
    "Mazots B": ("3 mazots côté B", (34.0, 519.0)),
    "OBS": ("Observatoire des étoiles", None),  # pied de la façade (calculé)
    "Igloos": ("Camp des igloos", (-87.0, 509.0)),
}
# Jardin de glace : sur l'emplacement NON choisi (un seul des deux existe) ; sa plaque remplace celles de ce site.
ICE_GARDEN_PLATE = {sid: (s["x"], s["z"] - 8.0) for sid, s in SITES.items()}

ALLEYS = [  # dalles de pierre (matériau du terrain), nom, rectangle
    ("Promenade des Crêtes", (-98.0, 499.0, 98.0, 502.5)),
    ("Ruelle des mazots A", (-35.2, 502.5, -32.8, 535.0)),
    ("Ruelle des mazots B", (32.8, 502.5, 35.2, 535.0)),
    ("Allée de l'observatoire", (86.8, 502.5, 89.2, 518.4)),
    ("Allée des igloos", (-88.2, 502.5, -85.8, 516.0)),
    ("Accès au belvédère", (23.8, 496.0, 26.2, 499.0)),
    ("Accès à l'aire d'envol", (-90.2, 498.0, -87.8, 499.0)),
]
SMALL = [  # petit décor : id, sorte, x, z, demi-côté (m)
    ("BR1", "brasero", -87.0, 527.0, 0.75), ("BR2", "brasero", -28.0, 530.0, 0.75), ("BR3", "brasero", 28.0, 530.0, 0.75),
    ("BN1", "banc", -94.0, 521.0, 1.2), ("BN2", "banc", 80.0, 506.0, 1.2), ("BN3", "banc", -80.0, 506.0, 1.2),
    ("FT1", "sapin", -95.5, 510.5, 1.8), ("FT2", "sapin", -96.0, 536.0, 1.8), ("FT3", "sapin", 96.0, 516.0, 1.8),
    ("FT4", "sapin", 76.5, 535.5, 1.8),
    ("RK1", "rocher", -96.5, 504.5, 1.4), ("RK2", "rocher", 96.0, 493.5, 1.4), ("RK3", "rocher", -78.0, 536.0, 1.4),
    ("RK4", "rocher", 76.5, 529.0, 1.4), ("RK5", "rocher", 96.5, 537.0, 1.4),
    ("FL1", "fanions", 0.0, 536.5, 1.0),
]
FENCES = [  # barrière en rondins au bord du vide : (a, b)
    ((-81.0, 498.0), (-17.0, 498.0)), ((-3.0, 498.0), (8.0, 498.0)), ((8.0, 498.0), (8.0, 490.0)),
    ((8.0, 490.0), (14.0, 490.0)), ((36.0, 490.0), (60.0, 490.0)), ((80.0, 490.0), (98.0, 490.0)),
]
WALLS = [  # murs de soutènement en pierre au pied des nouvelles parois rocheuses : (a, b)
    ((-98.0, 498.0), (-98.0, 538.0)), ((-98.0, 538.0), (-84.0, 538.0)),
    ((98.0, 490.0), (98.0, 538.0)), ((84.0, 538.0), (98.0, 538.0)),
]
STORY_WALL = ("Paroi du cirque : réservée à l'histoire (ch. 8 à 10)", (-25.0, 540.0, 25.0, 562.0))
LUGE = ("Départ de la luge privée (plus tard, GRAND_CHALET §5.2)", (60.0, 488.0, 80.0, 498.0))

COL = {
    "outline": "3A3A3A", "old_site": "8F8F8F", "old_terrace": "A6A6A6", "old_plate": "6E6E6E", "old_item": "5A5A5A",
    "old_ramp": "B8B2A6", "old_e7": "B5B5B5", "corridor": "BFD7EE",
    "mazot": "1A9E8F", "obs": "5B4BB7", "igloo": "8FD3E8", "meteo": "D7263D", "vip": "F2C230", "glide": "F77F00",
    "ice": "CFE8F7", "alley": "D9B98E", "plate": "FFFFFF", "lamp": "FFB000", "fence": "7F5539", "wall": "4B4B4B",
    "forbid": "D7263D", "forbid_fill": "F7D3D7", "luge": "8E44AD", "text": "1B2A4E", "white": "FFFFFF",
    "small": {"brasero": "C0392B", "banc": "8B5A2B", "sapin": "2D6A4F", "rocher": "7D7D7D", "fanions": "E67E22"},
}
KIND_COL = {"mazot": COL["mazot"], "obs": COL["obs"], "igloo": COL["igloo"], "meteo": COL["meteo"],
            "vip": COL["vip"], "glide": COL["glide"]}


# ---------------------------------------------------------------------------------------------------------------
# Géométrie
def rect_of(x, z, w_studs, d_studs, rot):
    return C.rect_c(x, z, w_studs / S, d_studs / S, rot)


def plaque_of(x, z, d_studs, rot, plate=8.0):
    fx, fz = C.facade(rot)
    k = max(0.0, d_studs / 2 / S - plate / 2 / S)
    return (x + fx * k, z + fz * k)


def area(r):
    return max(0.0, r[2] - r[0]) * max(0.0, r[3] - r[1])


def overlap_area(a, b):
    w = min(a[2], b[2]) - max(a[0], b[0])
    h = min(a[3], b[3]) - max(a[1], b[1])
    return max(0.0, w) * max(0.0, h)


def flat_share(r):
    """Part de l'emprise posée sur le replat (actuel ou agrandi), rectangles disjoints ou contigus."""
    a = area(r)
    return sum(overlap_area(r, f) for f in FLAT_ALL) / a if a else 0.0


def build_additions():
    blds = []
    for bid, name, kind, x, z, rot, w, d in BUILDINGS:
        blds.append(dict(id=bid, label=name, kind=kind, x=x, z=z, rot=rot, w=w, d=d, rect=rect_of(x, z, w, d, rot)))
    plaques = []
    for gid, (name, p) in GROUPS.items():
        if p is None:
            b = next(b for b in blds if b["id"] == gid)
            p = plaque_of(b["x"], b["z"], b["d"], b["rot"])
        plaques.append((gid, name, p))
    return blds, plaques


def lamps_along(r, step=12.0, start=4.0):
    x0, z0, x1, z1 = r
    pts = []
    if x1 - x0 >= z1 - z0:
        n = int((x1 - x0 - start) // step) + 1
        for k in range(n):
            pts.append((x0 + start + k * step, (z1 + 1.2) if k % 2 == 0 else (z0 - 1.2)))
    else:
        n = int((z1 - z0 - start) // step) + 1
        for k in range(n):
            pts.append(((x1 + 1.2) if k % 2 == 0 else (x0 - 1.2), z1 - start - k * step))
    return pts


def existing_items():
    """[(nom, rectangle, sorte)] de l'existant du sommet (obstacles pour C1)."""
    out = []
    for sid, s in SITES.items():
        out.append((f"emplacement {sid}", s["rect"], "site"))
        for k, p in enumerate(site_plates(s), 1):
            out.append((f"plaque P{k} {sid}", (p[0] - 1.6, p[1] - 1.6, p[0] + 1.6, p[1] + 1.6), "plate"))
        ex = chalet_pt(s, EXIT)
        out.append((f"sortie {sid}", (ex[0] - 1.0, ex[1] - 1.0, ex[0] + 1.0, ex[1] + 1.0), "exit"))
    for name, p, half in (("pierre d'Émile (Steve)", CAIRN, 2.0), ("poteau Redescendre", SIGNPOST, 0.6),
                          ("poteau du sentier rapide (après-chalet)", SUMMIT_POST, 2.8)):
        out.append((name, (p[0] - half, p[1] - half, p[0] + half, p[1] + half), "post"))
    for name, r, t in E7:
        out.append((f"décor E7 {name}", r, "e7"))
    return out


def existing_plaques():
    return [(f"{k} {sid}", p) for sid, s in SITES.items() for k, p in zip(("P1", "P2"), site_plates(s))]


# ---------------------------------------------------------------------------------------------------------------
# Relief : terrain actuel et terrain proposé (même formule que world_height_sculpted_np, formes ajoutées dans les 6
# vallées, comme le ferait le gabarit commun)
def terrain(extra, lx, lz):
    o = MR.VALLEY_ORIGINS[0]
    xw, zw = lx + o[0], lz + o[1]
    h = MR.world_height_np(xw, zw)
    env = MR.world_sculpt_env_np(xw, zw)
    SC = MR.SC
    if extra:
        for valley, origin in enumerate(MR.VALLEY_ORIGINS, 1):
            vx, vz = MR.valley_local(origin, xw, zw)
            rough = 1 + SC["Roughness"] * MR.noise_np(vx / SC["RoughScale"], vz / SC["RoughScale"], SC["RoughSeed"])
            for x0, z0, x1, z1, hh in extra:
                d = MR._rect_distance_np(vx, vz, (x0, z0), (x1, z1))
                MR._shape_np(env, d, hh, SC["SummitCut"], SC["SummitFill"], 0.0, rough, 2)
    cut, fill, near, guard, pin, rank = env
    sculpted = np.where(rank > 0, pin, np.maximum(np.minimum(h, cut), fill))
    nlx, nlz = MR._nearest_local_np(xw, zw)
    zone = np.min([MR._rect_distance_np(nlx, nlz, mn, mx) for mn, mx in MR.T["Zones"]], axis=0)
    w = np.where(guard, MR._smooth_np((zone - SC["GuardStart"]) / SC["GuardRun"]), 1.0)
    return np.where(np.isinf(near), h, h + (sculpted - h) * w)


def dist_to_polyline(px, pz, pts):
    best = np.full(px.shape, np.inf)
    for a, b in zip(pts[:-1], pts[1:]):
        abx, abz = b[0] - a[0], b[1] - a[1]
        t = np.clip(((px - a[0]) * abx + (pz - a[1]) * abz) / (abx * abx + abz * abz), 0, 1)
        best = np.minimum(best, np.hypot(px - (a[0] + abx * t), pz - (a[1] + abz * t)))
    return best


def relief_study():
    xs = np.arange(STAT[0], STAT[2] + GRID_STEP / 2, GRID_STEP)
    zs = np.arange(STAT[1], STAT[3] + GRID_STEP / 2, GRID_STEP)
    lx, lz = np.meshgrid(xs, zs)
    extra = [(*r, PLATEAU_H) for _, r in NEW_FLAT]
    cur = terrain(None, lx, lz)
    new = terrain(extra, lx, lz)
    d = new - cur
    cell = GRID_STEP * GRID_STEP
    st = dict(xs=xs, zs=zs, lx=lx, lz=lz, cur=cur, new=new, d=d)
    st["cut_m3"] = float(-d[d < 0].sum() * cell)
    st["fill_m3"] = float(d[d > 0].sum() * cell)
    st["cut_max"] = float(-d.min())
    st["fill_max"] = float(d.max())
    st["changed_m2"] = float((np.abs(d) > 0.5).sum() * cell)
    # contrôles du relief
    keep = {}
    zones = np.zeros(lx.shape, bool)
    for zr in CFG["corridors"]:
        zones |= (lx >= zr[0]) & (lx <= zr[2]) & (lz >= zr[1]) & (lz <= zr[3])
    keep["pistes, remontées et haut du gabarit (z <= 440 m)"] = zones | (lz <= 440.0)
    keep["rampe et sentier"] = dist_to_polyline(lx, lz, TRAIL) <= RAMP_HALF
    sites = np.zeros(lx.shape, bool)
    for s in SITES.values():
        r = s["rect"]
        sites |= (lx >= r[0]) & (lx <= r[2]) & (lz >= r[1]) & (lz <= r[3])
    keep["les deux emplacements du grand chalet"] = sites
    keep["pierre d'Émile (pierre 4)"] = np.hypot(lx - CAIRN[0], lz - CAIRN[1]) <= 6.0
    keep["pierre 5 (crête du cirque)"] = np.hypot(lx - STONE5[0], lz - STONE5[1]) <= 8.0
    keep["pierre 6 (rocher fendu)"] = np.hypot(lx - STONE6[0], lz - STONE6[1]) <= 12.0
    st["keep"] = {k: float(np.abs(d[m]).max()) if m.any() else 0.0 for k, m in keep.items()}
    st["keep_at"] = {}
    for k, m in keep.items():
        if m.any() and np.abs(d[m]).max() > 0.1:
            idx = np.argmax(np.where(m, np.abs(d), -1.0))
            st["keep_at"][k] = (float(lx.flat[idx]), float(lz.flat[idx]))
    crest = (lz >= 600.0) & (lz <= 720.0)
    st["crest_before"] = float(cur[crest].max())
    st["crest_after"] = float(new[crest].max())
    side = np.abs(lx) >= 190.0
    st["side_drop"] = float(np.max(cur[side] - new[side]))
    idx = np.argmax(np.where(side, cur - new, -1e9))
    st["side_at"] = (float(lx.flat[idx]), float(lz.flat[idx]))
    # variante écartée (grille de 2 m, mêmes contrôles principaux)
    xs2 = np.arange(STAT[0], STAT[2] + 1, 2.0)
    zs2 = np.arange(STAT[1], STAT[3] + 1, 2.0)
    lx2, lz2 = np.meshgrid(xs2, zs2)
    cur2 = terrain(None, lx2, lz2)
    rej = terrain(REJECTED_TERRAIN, lx2, lz2)
    d2 = rej - cur2
    crest2 = (lz2 >= 600.0) & (lz2 <= 720.0)
    m6 = np.hypot(lx2 - STONE6[0], lz2 - STONE6[1]) <= 12.0
    m5 = np.hypot(lx2 - STONE5[0], lz2 - STONE5[1]) <= 8.0
    st["rejected"] = dict(cut_m3=float(-d2[d2 < 0].sum() * 4.0), cut_max=float(-d2.min()),
                          crest_after=float(rej[crest2].max()), crest_before=float(cur2[crest2].max()),
                          stone6=float(np.abs(d2[m6]).max()), stone5=float(np.abs(d2[m5]).max()))
    return st


# ---------------------------------------------------------------------------------------------------------------
# Contrôles
RESULTS = []


def check(name, ok, detail=""):
    RESULTS.append((name, ok, detail))
    print(f"CONTROLE {name} : {'OK' if ok else 'ECHEC'}{(' - ' + detail) if detail and not ok else ''}", flush=True)


def run_checks(blds, plaques, lamps, st):
    old = existing_items()
    small = [(sid, (x - h, z - h, x + h, z + h)) for sid, _, x, z, h in SMALL]
    # C1
    bad = []
    for bid, r in [(b["id"], b["rect"]) for b in blds] + small:
        for name, o, _ in old:
            if C.rect_gap(r, o) < 1.0:
                bad.append(f"{bid}~{name} ({C.rect_gap(r, o):.1f} m)")
    check("C1 aucun ajout sur l'existant du sommet (>= 1 m)", not bad, "; ".join(bad[:8]))
    # C2
    bad = []
    for b in blds:
        for name, r in ALLEYS:
            if C.rect_gap(b["rect"], r) < 0.3 and not (name.startswith("Accès") and b["id"] in STILTS):
                bad.append(f"{b['id']} sur {name}")
        if C.seg_rect_dist(b["rect"], RAMP[0], RAMP[1]) < RAMP_HALF or \
                C.seg_rect_dist(b["rect"], RAMP[1], RAMP[2]) < RAMP_HALF:
            bad.append(f"{b['id']} sur la rampe")
        for sid, s in SITES.items():
            if C.rect_gap(b["rect"], site_parvis(s)) < 0.5:
                bad.append(f"{b['id']} sur le parvis {sid}")
    check("C2 aucun bâtiment sur une allée, la rampe ou le parvis d'un emplacement", not bad, "; ".join(bad[:8]))
    # C3
    bad = []
    for i, a in enumerate(blds):
        for b in blds[i + 1:]:
            g = C.rect_gap(a["rect"], b["rect"])
            if g < 2.0:
                bad.append(f"{a['id']}~{b['id']} ({g:.2f} m)")
    for sid, r in small:
        for b in blds:
            if C.rect_gap(r, b["rect"]) < 0.5:
                bad.append(f"{sid}~{b['id']}")
        for name, a in ALLEYS:
            if C.rect_gap(r, a) < 0.3:
                bad.append(f"{sid} sur {name}")
    check("C3 écart >= 2 m entre bâtiments ajoutés (petit décor : 0,5 m, hors allées)", not bad, "; ".join(bad[:8]))
    # C4
    bad = []
    for b in blds:
        share = flat_share(b["rect"])
        if b["id"] in STILTS:
            touch = [f for f in FLAT_ALL if C.rect_gap(b["rect"], f) <= 0.1]
            beyond = (min(f[1] for f in touch) - b["rect"][1]) if touch else math.inf
            if not touch or beyond > 10.0:
                bad.append(f"{b['id']} ({share:.0%} sur le replat, {beyond:.1f} m au-delà)")
        elif share < 0.999:
            bad.append(f"{b['id']} ({share:.0%} sur le replat)")
    for sid, x, z in [(s[0], s[2], s[3]) for s in SMALL] + [(f"lampe {k}", p[0], p[1]) for k, p in enumerate(lamps)]:
        if flat_share((x - 0.1, z - 0.1, x + 0.1, z + 0.1)) < 0.999:
            bad.append(f"{sid} hors du replat")
    for name, r in ALLEYS:
        if flat_share(r) < 0.999:
            bad.append(f"{name} hors du replat")
    check("C4 tout sur le replat actuel ou agrandi (pilotis : accroché au bord, <= 10 m au-delà)", not bad,
          "; ".join(bad[:8]))
    # C5
    newp = [(f"{gid}", p) for gid, _, p in plaques]
    oldp = existing_plaques()
    garden = [(f"Jardin de glace {sid}", p, sid) for sid, p in ICE_GARDEN_PLATE.items()]
    bad = []
    dmin = math.inf
    pairs = []
    for i, (na, pa) in enumerate(newp):
        for nb, pb in newp[i + 1:] + oldp + [(g[0], g[1]) for g in garden]:
            pairs.append((na, pa, nb, pb))
    for gname, gp, gsid in garden:
        for nb, pb in oldp:
            if not nb.endswith(gsid):
                pairs.append((gname, gp, nb, pb))
    for na, pa, nb, pb in pairs:
        dd = math.dist(pa, pb)
        dmin = min(dmin, dd)
        if dd < 18.0:
            bad.append(f"{na}~{nb} ({dd:.1f} m)")
    for na, pa in newp + [(g[0], g[1]) for g in garden]:
        for post in (SIGNPOST, SUMMIT_POST):
            if math.dist(pa, post) < 6.0:
                bad.append(f"{na} près d'un poteau")
    check(f"C5 nouvelles plaques à >= 18 m (45 studs) de toute plaque (min {dmin:.1f} m = {dmin * S:.0f} studs)",
          not bad, "; ".join(bad))
    # C6
    discs = [("pierre d'Émile (pierre 4)", CAIRN, 4.0), ("arrivée « Y aller »", ARRIVAL, 4.0),
             ("pierre 5", STONE5, 4.0), ("pierre 6", STONE6, 6.0)]
    rects = [(STORY_WALL[0], STORY_WALL[1]), (LUGE[0], LUGE[1])] + \
        [(f"couloir {k + 1}", zr) for k, zr in enumerate(CFG["corridors"])]
    bad = []
    items = [(b["id"], b["rect"]) for b in blds] + small + \
        [(f"lampe {k}", (p[0] - 0.4, p[1] - 0.4, p[0] + 0.4, p[1] + 0.4)) for k, p in enumerate(lamps)] + \
        [(gid, (p[0] - 1.6, p[1] - 1.6, p[0] + 1.6, p[1] + 1.6)) for gid, _, p in plaques]
    for name, r in items:
        for dn, c, rad in discs:
            if C.disc_rect_dist(r, c, rad) < 0.0:
                bad.append(f"{name} sur {dn}")
        for rn, rr in rects:
            if C.rect_gap(r, rr) < 0.5:
                bad.append(f"{name} sur {rn}")
    check("C6 rien sur une zone interdite (histoire, arrivée, luge réservée, pistes)", not bad, "; ".join(bad[:8]))
    # C7
    bad = [f"{k} : {v:.2f} m en {st['keep_at'].get(k)}" for k, v in st["keep"].items() if v > 0.1]
    if st["crest_before"] - st["crest_after"] > 0.5:
        bad.append(f"crête commune {st['crest_before']:.1f} -> {st['crest_after']:.1f} m")
    if st["side_drop"] > 0.5:
        bad.append(f"crêtes entre vallées voisines : -{st['side_drop']:.1f} m en {st['side_at']}")
    check("C7 relief : pistes, rampe, emplacements, pierres 4 à 6 et crêtes inchangés", not bad, "; ".join(bad))
    return all(ok for _, ok, _ in RESULTS)


# ---------------------------------------------------------------------------------------------------------------
# Rendu (Workbench à plat, comme plan_village_agrandi.py)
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


def ring(name, c, rad, h, col, t=0.6, n=48, dash=False):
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


def dashed_rect(name, r, h, col, half=0.4, on=4.0, off=2.5):
    x0, z0, x1, z1 = r
    for k, (a, b) in enumerate([((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]):
        dashed(f"{name}_{k}", a, b, half, h, col, on, off)


def hatch(name, r, h, col, step=4.0, half=0.3):
    x0, z0, x1, z1 = r
    c = x0 - (z1 - z0)
    k = 0
    while c < x1:
        za = max(z0, z0 + (x0 - c))
        zb = min(z1, z0 + (x1 - c))
        if zb > za:
            seg(f"{name}_{k}", (c + (za - z0), za), (c + (zb - z0), zb), half, h, col)
        c += step
        k += 1


def text(body, x, z, size, h=0.6, col=COL["text"], align="CENTER"):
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


def label(body, x, z, size, col=COL["text"], h=0.6, pad=0.9):
    """Texte sur un fond blanc (lisible sur l'ombrage du relief)."""
    w = len(body) * size * 0.5 + 2 * pad
    rect(f"lab_{body[:10]}_{x}_{z}", (x - w / 2, z - size * 0.62 - pad * 0.4, x + w / 2, z + size * 0.62 + pad * 0.4),
         h - 0.01, "FFFFFF")
    return text(body, x, z, size, h, col)


def rect_b(name, r, h, col):
    x0, y0, x1, y1 = r
    return mesh_b(name, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], h, col)


def facade_strip(name, r, rot, h, col=COL["outline"], t=0.7):
    fx, fz = C.facade(rot)
    x0, z0, x1, z1 = r
    edge = {(0, -1): (x0, z0, x1, z0 + t), (0, 1): (x0, z1 - t, x1, z1), (-1, 0): (x0, z0, x0 + t, z1),
            (1, 0): (x1 - t, z0, x1, z1)}[(round(fx), round(fz))]
    rect(name, edge, h, col)


def build_scene(blds, plaques, lamps, st):
    for ob in list(bpy.data.objects):
        if ob.type != "CAMERA":
            bpy.data.objects.remove(ob, do_unlink=True)
    x0, z0, x1, z1 = MAP
    # grille légère (25 m)
    for gx in range(-125, 126, 25):
        seg(f"gx{gx}", (gx, z0), (gx, z1), 0.06, 0.009, "C9D3DE")
    for gz in range(425, 601, 25):
        seg(f"gz{gz}", (x0, gz), (x1, gz), 0.06, 0.009, "C9D3DE")
    # pistes et remontées (zone interdite, sous le haut du gabarit)
    for k, zr in enumerate(CFG["corridors"]):
        r = (zr[0], max(zr[1], z0), zr[2], zr[3])
        rect(f"corr{k}", r, 0.01, COL["corridor"])
        hatch(f"corrh{k}", r, 0.011, "8FB3D9", 5.0, 0.3)
    # --- existant (gris)
    frame_rect("plateau", PLATEAU, 0.05, "7A7A7A", 0.5)
    for k, (a, b) in enumerate(zip(TRAIL[:-1], TRAIL[1:])):
        seg(f"ramp{k}", a, b, RAMP_HALF, 0.04, COL["old_ramp"])
        seg(f"rampc{k}", a, b, MR.SC["RampHalfWidth"], 0.041, "D8D2C4")
    for k, p in enumerate(trail_poles()):
        if z0 < p[1] < z1:
            disc(f"pole{k}", p, 0.8, 0.045, "B03A2E", 8)
    for sid, s in SITES.items():
        outlined(f"site_{sid}", s["rect"], 0.08, COL["old_site"], "5A5A5A", 0.35)
        x_0, z_0, x_1, z_1 = s["rect"]
        rect(f"terr_{sid}", (s["x"] - 12.0, z_0, s["x"] + 12.0, z_0 + 6.0), 0.081, COL["old_terrace"])
        facade_strip(f"sitef_{sid}", s["rect"], 0, 0.082, "4A4A4A", 0.6)
        dashed_rect(f"parvis_{sid}", site_parvis(s), 0.05, "9A9A9A", 0.25, 2.0, 1.5)
        for p in site_plates(s):
            rect(f"op_{sid}_{p}", (p[0] - 1.6, p[1] - 1.6, p[0] + 1.6, p[1] + 1.6), 0.09, COL["old_plate"])
        sp = chalet_pt(s, SPYGLASS)
        disc(f"spy_{sid}", sp, 0.7, 0.09, "333333", 10)
    for name, r, t in E7:
        rect(f"e7_{name}", r, 0.07, COL["old_e7"])
    disc("cairn", CAIRN, 2.0, 0.09, "6E6E6E", 16)
    disc("signpost", SIGNPOST, 0.6, 0.09, "4A4A4A", 8)
    disc("arrival", ARRIVAL, 0.8, 0.09, "4A4A4A", 12)
    disc("fastpost", SUMMIT_POST, 0.9, 0.09, "3B6E8F", 10)
    # --- lieux d'histoire et réserves
    for name, c, rad in (("cairn", CAIRN, 4.0), ("arr", ARRIVAL, 4.0), ("s5", STONE5, 4.0), ("s6", STONE6, 6.0)):
        ring(f"st_{name}", c, rad + 0.6, 0.3, COL["forbid"], 0.6)
    r = STORY_WALL[1]
    rect("storywall", r, 0.02, COL["forbid_fill"])
    hatch("storywallh", r, 0.021, COL["forbid"], 3.0, 0.22)
    frame_rect("storywallf", r, 0.022, COL["forbid"], 0.45)
    dashed_rect("luge", LUGE[1], 0.3, COL["luge"], 0.4, 2.0, 1.4)
    # --- ajouts : terrain agrandi (bord bleu en tirets), allées
    for k, (name, rr) in enumerate(NEW_FLAT):
        dashed_rect(f"newflat{k}", rr, 0.03, "1D4E89", 0.45, 4.0, 2.5)
    for name, rr in ALLEYS:
        rect(f"al_{name}", rr, 0.031, COL["alley"])
    # jardin de glace (sur l'emplacement non choisi) : hachures bleu pâle sur les deux sites
    for sid, s in SITES.items():
        hatch(f"ice_{sid}", s["rect"], 0.085, "7FB3D5", 3.5, 0.28)
    # bâtiments ajoutés
    for b in blds:
        col = KIND_COL[b["kind"]]
        outlined(f"new_{b['id']}", b["rect"], 0.1, col, "1E1E1E", 0.35)
        facade_strip(f"newf_{b['id']}", b["rect"], b["rot"], 0.102, "1E1E1E", 0.6)
        if b["kind"] == "obs":  # coupole
            ring("dome", (b["x"], b["z"]), 6.0, 0.103, "FFFFFF", 0.5)
        if b["id"] in STILTS:
            fr = b["rect"]
            for xx in np.arange(fr[0] + 2.0, fr[2] - 1.0, 4.0):
                for zz in np.arange(fr[1] + 1.5, fr[3], 4.0):
                    disc(f"stilt_{b['id']}_{xx}_{zz}", (xx, zz), 0.35, 0.103, "1E1E1E", 6)
    for sid, kind, x, z, hh in SMALL:
        if kind in ("sapin", "rocher", "brasero"):
            disc(f"sm_{sid}", (x, z), hh, 0.095, COL["small"][kind], 12)
        else:
            rect(f"sm_{sid}", (x - hh, z - hh * 0.5, x + hh, z + hh * 0.5), 0.095, COL["small"][kind])
    for k, (a, b) in enumerate(FENCES):
        dashed(f"fence{k}", a, b, 0.35, 0.11, COL["fence"], 1.6, 0.8)
    for k, (a, b) in enumerate(WALLS):
        seg(f"wall{k}", a, b, 0.6, 0.111, COL["wall"])
    for k, p in enumerate(lamps):
        disc(f"lamp{k}", p, 0.9, 0.12, "7A5200", 10)
        disc(f"lampi{k}", p, 0.6, 0.121, COL["lamp"], 10)
    for k, (gid, name, p) in enumerate(plaques):
        rect(f"pl{k}_o", (p[0] - 2.0, p[1] - 2.0, p[0] + 2.0, p[1] + 2.0), 0.13, "1E1E1E")
        rect(f"pl{k}", (p[0] - 1.5, p[1] - 1.5, p[0] + 1.5, p[1] + 1.5), 0.131, COL["plate"])
        text("P", p[0], p[1], 2.5, h=0.7, col="1E1E1E")
    for sid, p in ICE_GARDEN_PLATE.items():
        rect(f"igp_{sid}_o", (p[0] - 2.0, p[1] - 2.0, p[0] + 2.0, p[1] + 2.0), 0.13, "2B6E99")
        rect(f"igp_{sid}", (p[0] - 1.5, p[1] - 1.5, p[0] + 1.5, p[1] + 1.5), 0.131, "E6F2FA")
        text("P", p[0], p[1], 2.5, h=0.7, col="2B6E99")
    # --- étiquettes
    for sid, s in SITES.items():
        letter = sid[-1]
        label(f"Emplacement {letter}", s["x"], s["z"] + 6.2, 2.0, "333333")
        label("du grand chalet", s["x"], s["z"] + 3.6, 1.7, "333333")
        label(f"si {letter} n'est pas choisi :", s["x"], s["z"] - 0.4, 1.5, "2B6E99")
        label("Jardin de glace", s["x"], s["z"] - 2.6, 1.7, "2B6E99")
    for b in blds:
        cx, cz = (b["rect"][0] + b["rect"][2]) / 2, (b["rect"][1] + b["rect"][3]) / 2
        if b["kind"] == "mazot":
            text(b["id"][-2:], cx, cz, 2.6, h=0.7, col=COL["white"])
    label("Mazots (chalets d'hôtes)", -40.0, 537.4, 1.7, "0E6B60")
    label("Mazots (chalets d'hôtes)", 40.0, 537.4, 1.7, "0E6B60")
    label("Observatoire", 88.0, 540.0, 1.8, "3D2F8F")
    label("des étoiles", 88.0, 537.6, 1.8, "3D2F8F")
    label("Camp des igloos", -87.0, 535.6, 1.7, "1F6F8B")
    label("Station météo", 94.0, 512.4, 1.5, "8A1C27")
    label("Belvédère VIP (Pass VIP)", 25.0, 482.0, 2.0, "7A5C00")
    label("Aire d'envol", -89.0, 486.0, 1.9, "8A4500")
    label("du parapente", -89.0, 483.6, 1.9, "8A4500")
    label("Promenade des Crêtes", -60.0, 497.0, 1.6, "6B4226")
    label("Pierre de Steve", CAIRN[0] + 8.0, CAIRN[1] + 1.2, 1.6, COL["forbid"])
    label("Arrivée « Y aller »", ARRIVAL[0] - 8.0, ARRIVAL[1] + 3.0, 1.5, COL["forbid"])
    label("Pierre 5", STONE5[0] + 9.0, STONE5[1], 1.8, COL["forbid"])
    label("Paroi réservée à l'histoire", 0.0, 553.5, 1.9, COL["forbid"])
    label("(ch. 8 à 10)", 0.0, 550.9, 1.7, COL["forbid"])
    label("Départ de la luge (plus tard)", 70.0, 486.3, 1.5, COL["luge"])
    label("Rampe du sentier (depuis le télésiège de Steve)", -95.0, 452.0, 2.0, "6E6352")
    label("Aile du sentier (nouvelle)", -91.0, 543.0, 1.7, "1D4E89")
    label("Aile des étoiles (nouvelle)", 91.0, 543.0, 1.7, "1D4E89")
    label("Balcon (nouveau)", 48.0, 486.3, 1.5, "1D4E89")
    label("REPLAT ACTUEL (97,6 m)", 0.0, 531.5, 1.9, "555555")
    label("Pistes (interdit)", -40.0, 421.0, 3.0, "2B5C8A")
    label("Remontée", 70.0, 421.0, 2.4, "2B5C8A")
    label("Télésiège de Steve", -118.0, 421.0, 2.2, "2B5C8A")
    label(f"^ plus haut, inchangées : crête commune avec la vallée d'en face ({st['crest_after']:.0f} m) et pierre 6 ^",
          0.0, 596.0, 2.2, "4A4A4A")
    for (x, z) in ((118.0, 520.0), (-118.0, 520.0), (0.0, 470.0), (-55.0, 575.0), (65.0, 575.0), (-60.0, 440.0)):
        ii = int(round((z - STAT[1]) / GRID_STEP))
        jj = int(round((x - STAT[0]) / GRID_STEP))
        label(f"{st['new'][ii, jj]:.0f} m", x, z, 2.0, "4A4A4A")
    # échelle (en haut à gauche de l'image = x positif)
    sx0, sz = 130.0, 588.0
    for k in range(4):
        rect(f"scale{k}", (sx0 - (k + 1) * 10.0, sz - 0.8, sx0 - k * 10.0, sz + 0.8), 0.2,
             "1E1E1E" if k % 2 == 0 else "FFFFFF")
    frame_rect("scale_f", (sx0 - 40, sz - 0.8, sx0, sz + 0.8), 0.21, "1E1E1E", 0.2)
    label("0", sx0, sz + 3.0, 1.8, "1E1E1E")
    label("50", sx0 - 20, sz + 3.0, 1.8, "1E1E1E")
    label("100 studs", sx0 - 40, sz + 3.0, 1.8, "1E1E1E")
    label("(= 40 m de carte)", sx0 - 20, sz - 3.2, 1.8, "1E1E1E")


def legend_items(fig):
    return [
        ("Existant : emplacements A et B du grand chalet", COL["old_site"], "rect"),
        ("Existant : plaques P1, P2, pierre, poteaux", COL["old_plate"], "rect"),
        ("Existant : décor du sommet des plans de station (E7)", COL["old_e7"], "rect"),
        ("Existant : rampe du sentier et jalons", COL["old_ramp"], "rect"),
        ("Terrain agrandi au niveau du replat (bord en tirets)", "E9D9B5", "flat"),
        ("Paroi rocheuse nouvelle (déblai, plus foncé = plus creusé)", "F4A259", "rect"),
        ("Remblai (balcon)", "7FB7BE", "rect"),
        (f"Mazots, chalets d'hôtes ({fig['mazots']})", COL["mazot"], "rect"),
        ("Observatoire des étoiles", COL["obs"], "rect"),
        (f"Camp des igloos ({fig['igloos']} igloos, brasero)", COL["igloo"], "rect"),
        ("Belvédère VIP sur pilotis (Pass VIP, DEC-101)", COL["vip"], "rect"),
        ("Aire d'envol du parapente (DEC-100)", COL["glide"], "rect"),
        ("Station météo", COL["meteo"], "rect"),
        ("Jardin de glace : sur l'emplacement non choisi", COL["ice"], "ice"),
        ("Allées en dalles de pierre", COL["alley"], "rect"),
        ("Plaque d'achat nouvelle (P)", COL["plate"], "plate"),
        (f"Borne lumineuse nouvelle ({fig['lamps']})", COL["lamp"], "lamp"),
        ("Barrière en rondins au bord du vide", COL["fence"], "dash"),
        ("Mur de soutènement en pierre", COL["wall"], "rect"),
        ("Trait noir sur un bâtiment = sa façade", "1E1E1E", "rect"),
        ("Pistes et remontées : interdit", COL["corridor"], "rect"),
        ("Histoire : pierres et paroi réservées", COL["forbid_fill"], "forbid"),
        ("Réservé plus tard : départ de la luge", COL["luge"], "luge"),
        ("Courbes de niveau tous les 5 m (25 m en gras)", "6A6A6A", "dash"),
    ]


def build_legend(fig, st, H):
    ox, oy = LEG_ORIGIN
    top = oy + H / 2
    left = ox - LEG_W / 2 + 6
    col2 = left + 136
    rect_b("leg_bg", (ox - LEG_W / 2, oy - H / 2, ox + LEG_W / 2, oy + H / 2), 0.0, "FFFFFF")
    rect_b("leg_bar", (ox - LEG_W / 2, oy - H / 2, ox - LEG_W / 2 + 1.2, oy + H / 2), 0.01, "1B2A4E")
    y = top - 9
    text_b("Le haut : autour du grand chalet", left, y, 8.0, align="LEFT")
    y -= 8.5
    text_b("plan vu de dessus, replat du sommet, vallée 1 (proposition du 10/12/2026)", left, y, 3.8, align="LEFT")
    y -= 6
    for line in ("Gris = existant (positions réelles de la Config). Couleurs = ajouts proposés. Rien n'est construit dans le jeu.",
                 "Fond = relief proposé (ombrage et courbes de niveau, calculés depuis le relief de la carte).",
                 "Montagne en haut. Emplacement B à gauche, A à droite (comme en arrivant par le sentier, face à la montagne)."):
        text_b(line, left, y, 3.1, align="LEFT", col="333333")
        y -= 4.6
    y -= 3
    items = legend_items(fig)
    ytop = y
    for k, (name, col, kind) in enumerate(items):
        cy = ytop - k * 6.7
        sw = (left, cy - 2.3, left + 8, cy + 2.3)
        if kind == "lamp":
            rect_b(f"li{k}o", (left + 2.0, cy - 2.0, left + 6.0, cy + 2.0), 0.1, "7A5200")
            rect_b(f"li{k}", (left + 2.6, cy - 1.4, left + 5.4, cy + 1.4), 0.11, col)
        elif kind == "plate":
            rect_b(f"li{k}o", (left + 1.5, cy - 2.6, left + 6.5, cy + 2.6), 0.1, "1E1E1E")
            rect_b(f"li{k}", (left + 2.2, cy - 1.9, left + 5.8, cy + 1.9), 0.11, col)
        elif kind == "dash":
            for j in range(3):
                rect_b(f"li{k}_{j}", (left + j * 3.0, cy - 0.45, left + j * 3.0 + 1.9, cy + 0.45), 0.1, col)
        elif kind == "luge":
            for j in range(3):
                rect_b(f"li{k}_{j}", (left + j * 3.0, cy + 1.8, left + j * 3.0 + 1.9, cy + 2.4), 0.1, col)
                rect_b(f"li{k}b_{j}", (left + j * 3.0, cy - 2.4, left + j * 3.0 + 1.9, cy - 1.8), 0.1, col)
        else:
            rect_b(f"li{k}o", (sw[0] - 0.4, sw[1] - 0.4, sw[2] + 0.4, sw[3] + 0.4), 0.09,
                   "1E1E1E" if kind != "forbid" else COL["forbid"])
            rect_b(f"li{k}", sw, 0.1, col)
            if kind == "flat":
                for j in range(0, 8, 3):
                    rect_b(f"li{k}_{j}", (left + j, cy + 1.9, left + j + 1.7, cy + 2.3), 0.11, "1D4E89")
            if kind == "ice":
                for j in range(0, 8, 2):
                    rect_b(f"li{k}_{j}", (left + j, cy - 0.3, left + j + 0.8, cy + 0.3), 0.11, "7FB3D5")
        text_b(name, left + 11, cy, 3.1, align="LEFT")
    # colonne 2 : les chiffres
    y = ytop + 2
    text_b("Les chiffres", col2, y, 5.2, align="LEFT")
    y -= 7
    rej = st["rejected"]
    lines = [
        f"Replat aujourd'hui : {fig['plateau_m2']:,.0f} m² (168 x 40 m)",
        f"Replat agrandi : {fig['flat_m2']:,.0f} m² (+{fig['flat_gain']:.0%})",
        f"  ailes 2 x 14 x 40 m, balcon de 8 m côté B",
        f"Paroi creusée : jusqu'à {st['cut_max']:.0f} m, {st['cut_m3'] / 1000:,.0f} milliers de m³",
        f"Remblai du balcon : jusqu'à {st['fill_max']:.0f} m",
        f"Pistes, rampe, emplacements, pierres : inchangés",
        f"Crête commune : {st['crest_before']:.0f} m, inchangée",
        "",
        f"Nouveaux bâtiments : {fig['buildings']}",
        f"  {fig['mazots']} mazots, 1 observatoire, {fig['igloos']} igloos,",
        "  1 belvédère VIP, 1 aire d'envol, 1 station météo",
        "  + 1 jardin de glace (emplacement non choisi)",
        f"Plaques nouvelles : {fig['plates']} (+1 pour le jardin),",
        "  toutes à 45 studs au moins des autres plaques.",
        f"Bornes lumineuses : {fig['lamps']} ; barrière : {fig['fence_m']:.0f} m ;",
        f"murs de pierre : {fig['wall_m']:.0f} m",
        "",
        "Variante écartée (terrasse à l'arrière et",
        "ailes de 34 m) : la crête commune baisse de",
        f"{rej['crest_before'] - rej['crest_after']:.0f} m, la pierre 6 de {rej['stone6']:.0f} m ; "
        f"{rej['cut_m3'] / 1e6:.1f} million de m³.",
        "",
        "Le grand chalet ne bouge pas : ses deux",
        "emplacements, la pierre et le sentier",
        "restent à leur place, aucune sauvegarde",
        "ne change.",
    ]
    for line in lines:
        text_b(line, col2, y, 3.1, align="LEFT", col="7A2E2E" if line.startswith(("Le grand", "emplacements, la",
                                                                                     "restent", "ne change"))
               else "333333")
        y -= 4.9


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
    if sc.world is None:
        sc.world = bpy.data.worlds.new("W")
    sc.world.color = rgb("FFFFFF")
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_percentage = 100
    sc.render.filter_size = 1.0
    cam = bpy.data.cameras.new("Cam")
    cam.type = "ORTHO"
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


def render_box(sc, cam, bx0, by0, bx1, by1, out, transparent, ppm):
    w, h = bx1 - bx0, by1 - by0
    sc.render.film_transparent = transparent
    sc.render.resolution_x = int(round(w * ppm))
    sc.render.resolution_y = int(round(h * ppm))
    cam.location = ((bx0 + bx1) / 2, (by0 + by1) / 2, 100.0)
    cam.rotation_euler = (0, 0, 0)
    cam.data.ortho_scale = max(w, h)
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
# Fond : ombrage du relief proposé, teintes de déblai et de remblai, courbes de niveau
def bilinear(grid, xs, zs, px, pz):
    fx = np.clip((px - xs[0]) / (xs[1] - xs[0]), 0, len(xs) - 1.001)
    fz = np.clip((pz - zs[0]) / (zs[1] - zs[0]), 0, len(zs) - 1.001)
    i0 = np.floor(fz).astype(int)
    j0 = np.floor(fx).astype(int)
    tz = fz - i0
    tx = fx - j0
    g00 = grid[i0, j0]
    g01 = grid[i0, j0 + 1]
    g10 = grid[i0 + 1, j0]
    g11 = grid[i0 + 1, j0 + 1]
    return (g00 * (1 - tx) + g01 * tx) * (1 - tz) + (g10 * (1 - tx) + g11 * tx) * tz


def background(st, w, h):
    x0, z0, x1, z1 = MAP
    cols = np.arange(w)
    rows = np.arange(h)
    px = x1 - (cols + 0.5) / PPM  # x positif à gauche de l'image
    pz = z0 + (rows + 0.5) / PPM
    PX, PZ = np.meshgrid(px, pz)
    xs, zs = st["xs"], st["zs"]
    new = st["new"]
    # ombrage (lumière venant du haut à gauche de l'image : +x, +z)
    gz, gx = np.gradient(new, GRID_STEP)
    n = np.stack([-gx, -gz, np.ones_like(gx)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    L = np.array([0.45, 0.45, 0.77])
    L /= np.linalg.norm(L)
    shade = n @ L
    flat = L[2]
    Hn = bilinear(new, xs, zs, PX, PZ)
    Sh = bilinear(shade, xs, zs, PX, PZ)
    D = bilinear(st["d"], xs, zs, PX, PZ)
    grey = np.clip(0.94 + 0.85 * (Sh - flat), 0.42, 1.0)
    bg = np.stack([grey * 0.965, grey * 0.978, grey * 1.0], axis=-1)

    def mix(mask, hexcol, alpha):
        c = np.array(rgb(hexcol))
        a = (alpha * mask)[..., None]
        return bg * (1 - a) + c * a

    in_new = np.zeros(PX.shape, bool)
    for _, r in NEW_FLAT:
        in_new |= (PX >= r[0]) & (PX <= r[2]) & (PZ >= r[1]) & (PZ <= r[3])
    in_old = (PX >= PLATEAU[0]) & (PX <= PLATEAU[2]) & (PZ >= PLATEAU[1]) & (PZ <= PLATEAU[3])
    bg = mix(in_old.astype(float), "DADADA", 0.55)
    bg = mix(in_new.astype(float), "E9D9B5", 0.75)
    cut = (~in_new) & (D < -0.5)
    bg = mix(cut.astype(float), "F4A259", np.clip(-D / 30.0, 0.2, 0.75))
    fill = (~in_new) & (D > 0.5)
    bg = mix(fill.astype(float), "7FB7BE", np.clip(D / 8.0, 0.25, 0.65))
    # courbes de niveau
    k5 = np.floor(Hn / 5.0)
    edge = np.zeros(k5.shape, bool)
    edge[:, 1:] |= k5[:, 1:] != k5[:, :-1]
    edge[1:, :] |= k5[1:, :] != k5[:-1, :]
    k25 = np.floor(Hn / 25.0)
    edge25 = np.zeros(k25.shape, bool)
    edge25[:, 1:] |= k25[:, 1:] != k25[:, :-1]
    edge25[1:, :] |= k25[1:, :] != k25[:-1, :]
    bg = np.where(edge[..., None], bg * 0.80, bg)
    bg = np.where(edge25[..., None], bg * 0.70, bg)
    return bg


# ---------------------------------------------------------------------------------------------------------------
def figures(blds, plaques, lamps):
    flat_new = sum(area(r) for _, r in NEW_FLAT)
    fence_m = sum(math.dist(a, b) for a, b in FENCES)
    wall_m = sum(math.dist(a, b) for a, b in WALLS)
    return dict(
        plateau_m2=area(PLATEAU), flat_m2=area(PLATEAU) + flat_new, flat_gain=flat_new / area(PLATEAU),
        buildings=len(blds), mazots=sum(1 for b in blds if b["kind"] == "mazot"),
        igloos=sum(1 for b in blds if b["kind"] == "igloo"), plates=len(plaques), lamps=len(lamps),
        fence_m=fence_m, wall_m=wall_m, fence_modules_32=math.ceil(fence_m / 12.8),
        wall_modules_32=math.ceil(wall_m / 12.8), alleys_m2=sum(area(r) for _, r in ALLEYS),
    )


def filter_lamps(blds, raw):
    keep = []
    old = existing_items()
    for p in raw:
        r = (p[0] - 0.6, p[1] - 0.6, p[0] + 0.6, p[1] + 0.6)
        if any(C.rect_gap(r, b["rect"]) < 0.8 for b in blds) or any(C.rect_gap(r, o[1]) < 0.8 for o in old):
            continue
        if any(C.rect_gap(r, a) < 0.2 for _, a in ALLEYS):
            continue
        if any(C.rect_gap(r, (x - hh, z - hh, x + hh, z + hh)) < 0.5 for _, _, x, z, hh in SMALL):
            continue
        if any(C.disc_rect_dist(r, c, rad) < 0.5 for c, rad in ((CAIRN, 4.0), (ARRIVAL, 4.0))):
            continue
        if C.rect_gap(r, LUGE[1]) < 0.5:
            continue
        if any(math.dist(p, q) < 7.0 for q in keep):
            continue
        if flat_share((p[0] - 0.1, p[1] - 0.1, p[0] + 0.1, p[1] + 0.1)) < 0.999:
            continue
        keep.append(p)
    return keep


def main():
    blds, plaques = build_additions()
    raw = []
    for name, r in ALLEYS:
        raw += lamps_along(r)
    lamps = filter_lamps(blds, raw)
    print("RELIEF calcul du terrain actuel et proposé ...", flush=True)
    st = relief_study()
    ok = run_checks(blds, plaques, lamps, st)
    fig = figures(blds, plaques, lamps)
    for k, v in fig.items():
        print(f"CHIFFRE {k} = {v:.1f}" if isinstance(v, float) else f"CHIFFRE {k} = {v}", flush=True)
    for k in ("cut_m3", "fill_m3", "cut_max", "fill_max", "changed_m2", "crest_before", "crest_after", "side_drop"):
        print(f"RELIEF {k} = {st[k]:.1f}", flush=True)
    for k, v in st["keep"].items():
        print(f"RELIEF écart max sur {k} = {v:.3f} m", flush=True)
    for k, v in st["rejected"].items():
        print(f"VARIANTE ECARTEE {k} = {v:.1f}", flush=True)
    if not MUTATION:
        os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
        data = dict(
            units="mètres du repère de la vallée (2,5 studs par mètre), tailles en studs, cran 0/6/12/18 ; hauteurs en "
                  "mètres au-dessus de l'Origin de la vallée",
            status="proposition du 2026-12-10, à valider par le créateur ; rien dans src/",
            plateau=dict(rect=PLATEAU, height=PLATEAU_H),
            new_flat=[dict(name=n, rect=r, height=PLATEAU_H) for n, r in NEW_FLAT],
            buildings=[dict(id=b["id"], name=b["label"], kind=b["kind"], x=b["x"], z=b["z"], rot=b["rot"],
                            size=[b["w"], b["d"]], stilts=b["id"] in STILTS) for b in blds],
            plates=[dict(group=g, name=n, pos=[round(p[0], 2), round(p[1], 2)]) for g, n, p in plaques],
            ice_garden=dict(rule="sur l'emplacement non choisi (Summit_A ou Summit_B)",
                            plates={k: list(v) for k, v in ICE_GARDEN_PLATE.items()}),
            alleys=[dict(name=n, rect=r) for n, r in ALLEYS],
            small_decor=[dict(id=i, kind=k, x=x, z=z) for i, k, x, z, _ in SMALL],
            lamps=[[round(p[0], 2), round(p[1], 2)] for p in lamps],
            fences=FENCES, walls=WALLS,
            reserves=dict(story_wall=dict(name=STORY_WALL[0], rect=STORY_WALL[1]),
                          luge=dict(name=LUGE[0], rect=LUGE[1])),
            relief={k: st[k] for k in ("cut_m3", "fill_m3", "cut_max", "fill_max", "changed_m2", "crest_before",
                                        "crest_after", "side_drop")} | dict(keep=st["keep"],
                                                                             rejected=st["rejected"]),
            figures=fig, checks=[dict(name=n, ok=o) for n, o, _ in RESULTS],
        )
        with open(OUT_JSON, "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        print("JSON", os.path.relpath(OUT_JSON, ROOT), flush=True)
        sc, cam = setup_render()
        build_scene(blds, plaques, lamps, st)
        Hleg = (MAP[3] - MAP[1]) * PPM / LEG_PPM
        build_legend(fig, st, Hleg)
        os.makedirs(TMP, exist_ok=True)
        x0, z0, x1, z1 = MAP
        bx0, by0 = B(x1, z0)
        bx1, by1 = B(x0, z1)
        over = render_box(sc, cam, bx0, by0, bx1, by1, os.path.join(TMP, "map.png"), True, PPM)
        bg = background(st, over.shape[1], over.shape[0])
        a = over[:, :, 3:4]
        m = over[:, :, :3] * a + bg * (1 - a)
        ox, oy = LEG_ORIGIN
        leg = render_box(sc, cam, ox - LEG_W / 2, oy - Hleg / 2, ox + LEG_W / 2, oy + Hleg / 2,
                         os.path.join(TMP, "leg.png"), False, LEG_PPM)
        h = min(m.shape[0], leg.shape[0])
        canvas = np.concatenate([m[:h], leg[:h, :, :3]], axis=1)
        save_png_rgb(canvas, OUT_PNG)
        for f in os.listdir(TMP):
            os.remove(os.path.join(TMP, f))
        os.rmdir(TMP)
        print(f"IMAGE {os.path.relpath(OUT_PNG, ROOT)} {canvas.shape[1]}x{canvas.shape[0]}", flush=True)
    print("FIN plan_haut_grand_chalet", "(MUTATION)" if MUTATION else "", "CONTROLES OK" if ok else "CONTROLES EN ECHEC",
          flush=True)


main()
