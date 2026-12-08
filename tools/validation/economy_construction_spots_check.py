"""Contrôle des emplacements de la construction encadrée (DEC-048), vallée 1 = gabarit commun des 6 vallées.

Propriétaire : game-economy-designer. Référence : docs/design/CONSTRUCTION_ENCADREE.md (§3, §5.4).
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/validation/economy_construction_spots_check.py [-v] [--table]
Python 3 standard, sans dépendance. Tout est LU dans la Config (lecture seule, aucune copie) :
- src/shared/Config/ValleyTemplate.luau : zones, Spawn, limites, places fixes du Réveil (`Spots`), `Emplacements`
  (liste `spot(...)`), `EmplacementFamilies` (genres acceptés, plafond, étape), `Alleys`, `AlleyHalfWidth`,
  `SpotStudsPerMeter`, `Lines.EmileChair` (gare aval du vieux télésiège) ;
- src/shared/Config/Heritage.luau : vestiges d'Émile (position, emprise en studs) ; le vieux télésiège est à x = -125
  depuis DEC-051 ;
- src/shared/Config/EconomyProgression.luau : boutons « Build » du Réveil (location, garage) ;
- src/server/Services/PadService.luau : table SPOT_ALIAS (ancien nom de place -> emplacement), contrôle 9.
Restent propres au script : noms affichés des familles, repère de façade de chaque famille, réserves qui ne sont pas
des objets de la Config (guichet, file, pied des pistes, terrasse de la buvette, Spawn) et lieux de beauté.
2026-12-08 (V1-2) : terrain des débutants (SchoolGround, lu dans la Config) = réserve ; façade de l'école vers son
centre ; limite au guichet 160 m pour l'école seulement.
2026-12-07 (B6, demande du Lead) : lecture des emplacements dans la Config au lieu d'une copie ; contrôle 9 sur la
chaîne réelle bouton -> emplacement ; réserve du vieux télésiège lue dans Heritage (x = -125).

Unités : positions en MÈTRES du repère local de la vallée (comme ValleyTemplate) ; tailles d'emplacement en STUDS
(comme Config/Buildings, échelle de l'avatar), converties avec ValleyTemplate.SpotStudsPerMeter (2,5 = Config/World).
Orientation : cran 0..23 de 15° ; seuls 0, 6, 12, 18 sont utilisés (façade vers -Z, -X, +Z, +X ; convention de
Config/Heritage.ClosedSign : -90° = façade vers +X).

Contrôles (« toujours harmonieux » = vrai pour TOUTES les combinaisons de choix) :
1. Familles : 2 à 4 emplacements, et au moins (plafond + 1) : le dernier objet construit a encore 2 choix.
2. Chaque emplacement du front de neige est dans la zone Building (marge 2 m) ; chaque emplacement d'altitude est
   hors de toutes les zones (couloirs de piste et de remontée : une piste libre ne peut jamais en traverser un).
3. Deux emplacements ne se touchent jamais (écart >= 4 m) : toute combinaison tient sans chevauchement.
4. Aucun emplacement sur un objet fixe ou une réserve (guichet, file, buvette, panneau d'accueil, Spawn, clôture
   d'Émile, pied des pistes, gare aval du télésiège, décors posés par les boutons, vestiges) : écart >= 2 m.
5. Aucun emplacement sur une allée des skieurs (6 m de large) : écart >= 1 m au bord de l'allée.
6. Façade tournée vers son repère (place du guichet, route, pistes ; centre du terrain des débutants pour l'école) :
   cos(angle) >= 0,5.
7. Compacité : chaque emplacement du front de neige à 130 m au plus du guichet (160 m pour l'école, V1-2).
8. Décor libre : surface décorable du front de neige (hors emplacements, allées, réserves) >= 70 % de la zone ;
   beauté : pour chaque emplacement de la location, >= 600 m² décorables comptés pour la location (lieu le plus
   proche à moins de 30 m, GDD §10.3).
9. Réveil : chaque bouton « Build » de la location et du garage pose sur l'emplacement « A » de sa famille (étape
   Awakening), via PadService.SPOT_ALIAS si le bouton porte encore un ancien nom de place.
10. Nombre de configurations différentes de la station (produit des choix).
"""

from __future__ import annotations

import math
import os
import re
import sys
from itertools import combinations

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
TEMPLATE = os.path.join(ROOT, "src", "shared", "Config", "ValleyTemplate.luau")
HERITAGE = os.path.join(ROOT, "src", "shared", "Config", "Heritage.luau")
PROGRESSION = os.path.join(ROOT, "src", "shared", "Config", "EconomyProgression.luau")
PAD_SERVICE = os.path.join(ROOT, "src", "server", "Services", "PadService.luau")
VERBOSE = "-v" in sys.argv
TABLE = "--table" in sys.argv
NUM = r"(-?[\d.]+)"

# ---------------------------------------------------------------------------
# Familles d'emplacements (spec §3.2) : genres acceptés, plafond et étape LUS dans EmplacementFamilies ; ici seulement
# le nom affiché et le repère vers lequel la façade doit regarder ("place" = place du guichet, "up" = vers les pistes,
# "down" = vers la vallée, "slopes" = vers le milieu du domaine).
# ---------------------------------------------------------------------------
FAMILY_INFO = {
    "Rental": ("Location", "place"),
    "Groomer": ("Garage de la dameuse", "up"),
    "Shop": ("Petit commerce", "place"),
    "Sled": ("Piste de luge des enfants", "down"),
    "School": ("École de ski", "ground"),  # V1-2 : façade vers le centre du terrain des débutants (SchoolGround)
    "Hotel": ("Hôtel", "down"),
    "AltBar": ("Bar d'altitude", "slopes"),
    "Treehouse": ("Cabane dans les arbres", "slopes"),
    "Summit": ("Grand chalet du sommet", "down"),
}
PLACE = (20.0, -70.0)  # place du guichet (devant le comptoir, la file)
MAX_COUNTER_DIST = {"default": 130.0, "School": 160.0}  # m ; V1-2 : l'école est au pied de son terrain, à l'ouest

# Réserves qui ne sont pas des objets de la Config (rectangles min x, min z, max x, max z en m). Spec §3.1.
# Les vestiges d'Émile (Heritage) et la gare aval du télésiège (Lines.EmileChair) sont ajoutés à la lecture.
RESERVES = {
    "guichet (2 comptoirs + tapis)": (12, -62, 28, -54),
    "file du guichet (12 visibles)": (16, -78, 24, -62),
    "panneau d'accueil": (-25, -93, -15, -87),
    "vieille buvette + terrasse": (53, -78, 67, -64),
    "Spawn (disque 8 m)": (-8, -108, 8, -92),
    "pied des pistes (arrivées, file du téléski)": (0, -18, 60, -3),
}
HERITAGE_MARGIN = 1.0  # m autour de l'emprise d'un vestige (panneau de 1,6 × 0,8 m tourné : réserve ≈ 3,8 × 3,2 m)
CHAIR_FOOT_HALF = 10.0  # m : gare aval du télésiège = x ± 10 m, z de -15 à -3 m (front de neige, sous la ligne)
# Décors posés par les boutons du Réveil (ValleyTemplate.Spots), lus dans la Config : réserve de 1,5 m autour.
PAD_DECOR = ["Fir1", "Bench1", "Lantern1", "Bunting1", "Sled1", "FlagPole1", "Deckchair1"]

# Lieux de beauté (GDD §10.3) : café = buvette ; pied des pistes = point de la zone le plus proche de la gare aval
# du téléski conseillé (≈ (45, 12) m).
CAFE = (60.0, -70.0)
FOOT = (45.0, -3.0)
BEAUTY_RADIUS = 30.0

FACADE = {0: (0, -1), 6: (-1, 0), 12: (0, 1), 18: (1, 0)}


# ---------------------------------------------------------------------------
def read_template():
    src = open(TEMPLATE, encoding="utf-8").read()
    zones = {}
    for kind, a, b, c, d in re.findall(
            r'\{\s*kind\s*=\s*"(\w+)",\s*min\s*=\s*Vector2\.new\((-?[\d.]+),\s*(-?[\d.]+)\),\s*'
            r'max\s*=\s*Vector2\.new\((-?[\d.]+),\s*(-?[\d.]+)\)', src):
        zones.setdefault(kind, []).append((float(a), float(b), float(c), float(d)))
    spots = {}
    for name, x, z, rot in re.findall(
            r'(\w+)\s*=\s*table\.freeze\(\{\s*x\s*=\s*(-?[\d.]+),\s*z\s*=\s*(-?[\d.]+),\s*rot\s*=\s*(\d+)\s*\}\)', src):
        spots[name] = (float(x), float(z), int(rot))
    spawn = re.search(r'Spawn\s*=\s*Vector2\.new\((-?[\d.]+),\s*(-?[\d.]+)\)', src)
    bmin = re.search(r'BoundsMin\s*=\s*Vector2\.new\((-?[\d.]+),\s*(-?[\d.]+)\)', src)
    bmax = re.search(r'BoundsMax\s*=\s*Vector2\.new\((-?[\d.]+),\s*(-?[\d.]+)\)', src)
    # Emplacements : appels spot("Id", "Famille", x, z, rot, tailleX, tailleZ, "Lieu") de la liste SPOT_LIST.
    emplacements = [
        (i, fam, float(x), float(z), int(rot), float(sx), float(sz), place)
        for i, fam, x, z, rot, sx, sz, place in re.findall(
            r'spot\(\s*"(\w+)",\s*"(\w+)",\s*' + NUM + r',\s*' + NUM + r',\s*(\d+),\s*' + NUM + r',\s*' + NUM
            + r',\s*"(\w+)"\s*\)', src)]
    fam_block = src[src.index("ValleyTemplate.EmplacementFamilies"):src.index("ValleyTemplate.AlleyHalfWidth")]
    families = {}
    for name, accepts, max_count, stage in re.findall(
            r'(\w+)\s*=\s*table\.freeze\(\{\s*accepts\s*=\s*table\.freeze\(\{([^}]*)\}\),\s*maxCount\s*=\s*(\d+),'
            r'\s*stage\s*=\s*"(\w+)"', fam_block):
        families[name] = dict(accepts=re.findall(r'"(\w+)"', accepts), maxCount=int(max_count), stage=stage)
    alleys = {}
    for i, a1, a2, b1, b2 in re.findall(
            r'id\s*=\s*"(\w+)",\s*a\s*=\s*Vector2\.new\(' + NUM + r',\s*' + NUM + r'\),\s*b\s*=\s*Vector2\.new\('
            + NUM + r',\s*' + NUM + r'\)', src):
        a, b = (float(a1), float(a2)), (float(b1), float(b2))
        alleys[f"{i} ({a[0]:g} ; {a[1]:g}) -> ({b[0]:g} ; {b[1]:g})"] = (a, b)
    half = float(re.search(r'ValleyTemplate\.AlleyHalfWidth\s*=\s*' + NUM, src)[1])
    spm = float(re.search(r'ValleyTemplate\.SpotStudsPerMeter\s*=\s*' + NUM, src)[1])
    chair = re.search(r'EmileChair\s*=\s*table\.freeze\(\{[^}]*?bottom\s*=\s*Vector2\.new\(' + NUM + r',\s*' + NUM
                      + r'\)', src, re.S)
    sg = re.search(r'ValleyTemplate\.SchoolGround\s*=\s*table\.freeze\(\{\s*x\s*=\s*' + NUM + r',\s*z\s*=\s*' + NUM
                   + r',\s*rot\s*=\s*\d+,\s*size\s*=\s*Vector2\.new\(' + NUM + r',\s*' + NUM + r'\)', src)
    school_ground = None
    if sg:  # rectangle (m) = centre ± taille(studs) / SpotStudsPerMeter / 2 (cran 0)
        gx, gz, gw, gd = (float(sg[i]) for i in (1, 2, 3, 4))
        school_ground = (gx - gw / spm / 2, gz - gd / spm / 2, gx + gw / spm / 2, gz + gd / spm / 2)
    return dict(zones=zones, school_ground=school_ground, spots=spots, spawn=(float(spawn[1]), float(spawn[2])),
                bounds=(float(bmin[1]), float(bmin[2]), float(bmax[1]), float(bmax[2])),
                emplacements=emplacements, families=families, alleys=alleys, alley_half=half, studs_per_meter=spm,
                chair_bottom=(float(chair[1]), float(chair[2])) if chair else None)


def read_heritage(studs_per_meter):
    """Vestiges d'Émile : rectangle englobant (m) de l'emprise en studs, tournée de rotDeg ; marge HERITAGE_MARGIN."""
    src = open(HERITAGE, encoding="utf-8").read()
    out = {}
    for block in re.findall(r'\n\t\t(\w+) = \{\n(.*?)\n\t\t\},', src, re.S):
        name, body = block
        name_m = re.search(r'displayName\s*=\s*"([^"]+)"', body)
        x, z = re.search(r'\bx\s*=\s*' + NUM, body), re.search(r'\bz\s*=\s*' + NUM, body)
        size = re.search(r'size\s*=\s*Vector2\.new\(' + NUM + r',\s*' + NUM + r'\)', body)
        if size is None:  # constante locale (ex. size = SIGN_SIZE)
            const = re.search(r'size\s*=\s*([A-Z_]+)\s*,', body)
            size = const and re.search(r'local\s+' + const[1] + r'\s*=\s*Vector2\.new\(' + NUM + r',\s*' + NUM + r'\)',
                                       src)
        if not (x and z and size):
            continue  # ex. la buvette (emprise du café) : réserve « vieille buvette + terrasse » du script
        rot = re.search(r'rotDeg\s*=\s*' + NUM, body)
        a = math.radians(float(rot[1]) if rot else 0.0)
        w, d = float(size[1]) / studs_per_meter, float(size[2]) / studs_per_meter
        hw = (abs(math.cos(a)) * w + abs(math.sin(a)) * d) / 2 + HERITAGE_MARGIN
        hd = (abs(math.sin(a)) * w + abs(math.cos(a)) * d) / 2 + HERITAGE_MARGIN
        cx, cz = float(x[1]), float(z[1])
        label = f"{name_m[1] if name_m else name} (Heritage.{name}, x = {cx:g})"
        out[label] = (cx - hw, cz - hd, cx + hw, cz + hd)
    return out


def read_build_pads():
    """Boutons « Build » du Réveil (EconomyProgression.Pads) : (id, cible, place) ; table SPOT_ALIAS de PadService."""
    src = open(PROGRESSION, encoding="utf-8").read()
    pads = re.findall(r'id\s*=\s*"(\w+)",\s*lane\s*=\s*"\w+",\s*price\s*=\s*\d+,\s*effect\s*=\s*"Build",\s*'
                      r'target\s*=\s*"(\w+)",\s*spot\s*=\s*"(\w+)"', src)
    alias = {}
    if os.path.exists(PAD_SERVICE):
        m = re.search(r'SPOT_ALIAS[^=]*=\s*table\.freeze\(\{([^}]*)\}', open(PAD_SERVICE, encoding="utf-8").read())
        if m:
            alias = dict(re.findall(r'(\w+)\s*=\s*"(\w+)"', m[1]))
    return pads, alias


def rect_of(spot, studs_per_meter):
    _, _, x, z, rot, sx, sz, _ = spot
    w, d = sx / studs_per_meter, sz / studs_per_meter
    if rot in (6, 18):
        w, d = d, w
    return (x - w / 2, z - d / 2, x + w / 2, z + d / 2)


def rect_gap(a, b):
    dx = max(b[0] - a[2], a[0] - b[2], 0)
    dz = max(b[1] - a[3], a[1] - b[3], 0)
    if dx == 0 and dz == 0:
        # chevauchement : profondeur négative
        return -min(a[2] - b[0], b[2] - a[0], a[3] - b[1], b[3] - a[1])
    return math.hypot(dx, dz)


def seg_point_dist(p, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    t = max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / (dx * dx + dz * dz)))
    return math.hypot(p[0] - (ax + t * dx), p[1] - (az + t * dz))


def rect_seg_dist(r, a, b):
    # distance minimale rectangle-segment (échantillonnage fin du segment et des bords, précision 0,1 m)
    best = math.inf
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) / 0.1) + 1
    for i in range(n + 1):
        t = i / n
        p = (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))
        dx = max(r[0] - p[0], 0, p[0] - r[2])
        dz = max(r[1] - p[1], 0, p[1] - r[3])
        best = min(best, math.hypot(dx, dz))
    return best


def inside(r, zone, margin):
    return r[0] >= zone[0] + margin and r[1] >= zone[1] + margin and r[2] <= zone[2] - margin and r[3] <= zone[3] - margin


def main():
    tpl = read_template()
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail and (VERBOSE or not cond) else ""))

    building = tpl["zones"]["Building"][0]
    corridors = tpl["zones"].get("Slope", []) + tpl["zones"].get("Lift", [])
    SPOTS, FAMILIES, ALLEYS = tpl["emplacements"], tpl["families"], tpl["alleys"]
    ALLEY_HALF, SPM = tpl["alley_half"], tpl["studs_per_meter"]
    print(f"Gabarit lu : {os.path.relpath(TEMPLATE, ROOT)} ; zone Building {building} ; {len(corridors)} couloirs ; "
          f"Spawn {tpl['spawn']}")
    print(f"Config lue : {len(SPOTS)} emplacements, {len(FAMILIES)} familles, {len(ALLEYS)} allées "
          f"(demi-largeur {ALLEY_HALF:g} m), {SPM:g} studs/m ; ligne EmileChair, gare aval {tpl['chair_bottom']}")
    chk("Config lue : au moins 1 emplacement, 1 famille, 1 allée, la ligne EmileChair",
        SPOTS and FAMILIES and ALLEYS and tpl["chair_bottom"] is not None)
    chk("chaque famille a un nom et un repère de façade dans le script",
        set(FAMILIES) <= set(FAMILY_INFO) and all(s[1] in FAMILIES for s in SPOTS),
        f"{sorted(set(FAMILIES) - set(FAMILY_INFO))} {[s[0] for s in SPOTS if s[1] not in FAMILIES]}")
    rects = {s[0]: rect_of(s, SPM) for s in SPOTS}
    by_family = {}
    for s in SPOTS:
        by_family.setdefault(s[1], []).append(s)

    print("\n=== 1. Familles : 2 à 4 choix, et le dernier objet garde 2 choix ===")
    for fam, spec in FAMILIES.items():
        n = len(by_family.get(fam, []))
        chk(f"{FAMILY_INFO.get(fam, (fam,))[0]} ({fam}) : {n} emplacements, plafond {spec['maxCount']}",
            2 <= n <= 4 and n >= spec["maxCount"] + 1)
    ids = [s[0] for s in SPOTS]
    chk("identifiants uniques, ≤ 16 caractères, forme Famille_X", len(set(ids)) == len(ids) and all(
        re.match(r"^[A-Z][A-Za-z]+_[A-Z0-9]$", i) and len(i) <= 16 for i in ids))

    print("\n=== 2. Zones ===")
    for s in SPOTS:
        r = rects[s[0]]
        if s[7] == "Front":
            chk(f"{s[0]} dans le front de neige (marge 2 m)", inside(r, building, 2.0), f"{r}")
        else:
            out = all(rect_gap(r, c) >= 4.0 for c in corridors + [building])
            chk(f"{s[0]} hors des couloirs et du front de neige (écart ≥ 4 m)", out, f"{r}")
            b = tpl["bounds"]
            if s[7] == "Altitude":
                chk(f"{s[0]} dans le gabarit (terrasse à modeler)", inside(r, b, 0.0), f"{r}")

    print("\n=== 3. Aucune paire d'emplacements ne se touche (écart ≥ 4 m) ===")
    worst = (math.inf, None)
    bad = []
    for a, b in combinations(SPOTS, 2):
        g = rect_gap(rects[a[0]], rects[b[0]])
        if g < worst[0]:
            worst = (g, (a[0], b[0]))
        if g < 4.0:
            bad.append(f"{a[0]}/{b[0]} {g:.1f} m")
    chk(f"{len(SPOTS) * (len(SPOTS) - 1) // 2} paires, plus petit écart {worst[0]:.1f} m ({worst[1][0]} / {worst[1][1]})",
        not bad, "; ".join(bad))

    print("\n=== 4. Objets fixes et réserves (écart ≥ 2 m) ===")
    reserves = dict(RESERVES)
    reserves.update(read_heritage(SPM))
    sgr = tpl["school_ground"]
    chk("terrain des débutants lu dans ValleyTemplate.SchoolGround (x -150 à -110, z -86 à -26)",
        sgr is not None and all(abs(a - b) < 0.01 for a, b in zip(sgr, (-150, -86, -110, -26))), f"{sgr}")
    if sgr:
        reserves["terrain des débutants (ValleyTemplate.SchoolGround)"] = sgr
    cx = tpl["chair_bottom"][0]
    reserves[f"gare aval du télésiège (Lines.EmileChair, x = {cx:g})"] = (cx - CHAIR_FOOT_HALF, -15, cx + CHAIR_FOOT_HALF, -3)
    chair_res = [k for k in reserves if k.startswith("Vieux télésiège")]
    chk("vieux télésiège d'Émile lu dans Heritage, sur la ligne EmileChair (DEC-051, x = -125)", len(chair_res) == 1 and
        abs((reserves[chair_res[0]][0] + reserves[chair_res[0]][2]) / 2 - cx) < 0.5 and abs(cx + 125) < 0.5,
        f"{chair_res} ; ligne x = {cx:g}")
    for name in PAD_DECOR:
        x, z, _ = tpl["spots"][name]
        reserves[f"décor du Réveil {name}"] = (x - 1.5, z - 1.5, x + 1.5, z + 1.5)
    bad = []
    for s in SPOTS:
        for rn, rr in reserves.items():
            g = rect_gap(rects[s[0]], rr)
            if g < 2.0:
                bad.append(f"{s[0]} / {rn} : {g:.1f} m")
    chk(f"{len(SPOTS)} emplacements × {len(reserves)} réserves", not bad, "; ".join(bad))

    print("\n=== 5. Allées des skieurs (6 m de large, écart ≥ 1 m au bord) ===")
    bad = []
    for s in SPOTS:
        for an, (a, b) in ALLEYS.items():
            d = rect_seg_dist(rects[s[0]], a, b)
            if d < ALLEY_HALF + 1.0:
                bad.append(f"{s[0]} / {an} : {d:.1f} m")
    chk(f"{len(SPOTS)} emplacements × {len(ALLEYS)} allées", not bad, "; ".join(bad))
    warn = []
    for name in PAD_DECOR:
        x, z, _ = tpl["spots"][name]
        for an, (a, b) in ALLEYS.items():
            if seg_point_dist((x, z), a, b) < ALLEY_HALF:
                warn.append(f"{name} sur {an}")
    chk("décors du Réveil hors des allées", not warn, "; ".join(warn))

    print("\n=== 6. Façades tournées vers leur repère (cos ≥ 0,5) ===")
    bad = []
    for s in SPOTS:
        fx, fz = FACADE[s[4]]
        look = FAMILY_INFO[s[1]][1]
        if look == "ground":
            look = ((sgr[0] + sgr[2]) / 2, (sgr[1] + sgr[3]) / 2)  # centre du terrain des débutants
        look = PLACE if look == "place" else look
        if look == "up":
            tx, tz = 0, 1
        elif look == "down":
            tx, tz = 0, -1
        elif look == "slopes":
            tx, tz = (1 if s[2] < 0 else -1), 0
        else:
            tx, tz = look[0] - s[2], look[1] - s[3]
        n = math.hypot(tx, tz)
        c = (fx * tx + fz * tz) / n
        if c < 0.5:
            bad.append(f"{s[0]} cos {c:.2f}")
    chk("façades", not bad, "; ".join(bad))

    print("\n=== 7. Compacité : ≤ 130 m du guichet (école : 160 m) ===")
    counter = tpl["spots"]["Counter"]
    far = [(s[0], math.hypot(s[2] - counter[0], s[3] - counter[1])) for s in SPOTS if s[7] == "Front"]
    lim = lambda i: MAX_COUNTER_DIST.get(i.split("_")[0], MAX_COUNTER_DIST["default"])
    chk("front de neige", all(d <= lim(i) for i, d in far), ", ".join(f"{i} {d:.0f} m (max {lim(i):g})" for i, d in far))

    print("\n=== 8. Décor libre et beauté (grille de 1 m) ===")
    x0, z0, x1, z1 = building
    excl = [rects[s[0]] for s in SPOTS if s[7] == "Front"]
    soft = [r for k, r in reserves.items() if not k.startswith("pied des pistes") and not k.startswith("décor du")]

    def decorable(px, pz):
        for r in excl:
            if r[0] - 1 <= px <= r[2] + 1 and r[1] - 1 <= pz <= r[3] + 1:
                return False
        for r in soft:
            if r[0] <= px <= r[2] and r[1] <= pz <= r[3]:
                return False
        for a, b in ALLEYS.values():
            if seg_point_dist((px, pz), a, b) < ALLEY_HALF:
                return False
        return True

    cells = [(x0 + 0.5 + i, z0 + 0.5 + j) for i in range(int(x1 - x0)) for j in range(int(z1 - z0))]
    free = [c for c in cells if decorable(*c)]
    share = len(free) / len(cells)
    chk(f"surface décorable {len(free)} m² sur {len(cells)} m² ({share:.0%})", share >= 0.70)
    for s in by_family["Rental"]:
        here = (s[2], s[3])
        n = 0
        for c in free:
            dl = math.dist(c, here)
            if dl <= BEAUTY_RADIUS and dl <= math.dist(c, CAFE) and dl <= math.dist(c, FOOT):
                n += 1
        chk(f"beauté de la location en {s[0]} : {n} m² décorables comptés pour elle", n >= 600)

    print("\n=== 9. Réveil : boutons « Build » -> emplacement A de la famille ===")
    pads, alias = read_build_pads()
    by_id = {t[0]: t for t in SPOTS}
    targets = {"Rental", "Groomer"}
    seen = set()
    for pad_id, target, place in pads:
        if target not in targets:
            continue
        spot_id = place if place in by_id else alias.get(place)
        s = by_id.get(spot_id)
        fam = FAMILIES.get(s[1]) if s else None
        ok = (s is not None and fam is not None and target in fam["accepts"] and spot_id.endswith("_A")
              and fam["stage"] == "Awakening")
        seen.add(target)
        via = f" via SPOT_ALIAS.{place}" if place != spot_id else ""
        chk(f"bouton {pad_id} ({target}) -> {spot_id}{via}", ok, f"place {place}, emplacement {s}")
    chk("un bouton « Build » pour la location et pour le garage", seen == targets, f"{sorted(seen)}")
    legacy = [k for k in ("RentalCabin", "Garage") if k in tpl["spots"]]
    if legacy:
        print(f"   note : ValleyTemplate.Spots.{', .'.join(legacy)} ne sont plus lus par ce script (redondants avec "
              "Emplacements ; encore lus ailleurs : voir le rapport au Lead)")

    print("\n=== 10. Configurations ===")
    def arrangements(n_spots, n_items):
        return math.perm(n_spots, n_items)
    now, alpha = 1, 1
    for fam, spec in FAMILIES.items():
        n = arrangements(len(by_family.get(fam, [])), spec["maxCount"])
        if spec["stage"] in ("Awakening", "Notebook"):
            now *= n
        elif spec["stage"] == "Alpha":
            alpha *= n
    alpha *= now
    print(f"   à 15 min (location × garage × 3 petits commerces × luge) : {now} stations différentes")
    print(f"   avec l'alpha (× école × hôtel × bar d'altitude × cabane) : {alpha}")
    chk("au moins 100 configurations dès le carnet", now >= 100)

    if TABLE:
        print("\n| Emplacement | Famille | x ; z (m) | x ; z (studs) | Cran | Façade vers | Taille max (studs) | Taille (m) |")
        print("|---|---|---|---|---|---|---|---|")
        names = {0: "-Z (bas)", 6: "-X (gauche)", 12: "+Z (pistes)", 18: "+X (droite)"}
        for s in SPOTS:
            print(f"| `{s[0]}` | {FAMILY_INFO[s[1]][0]} | {s[2]:g} ; {s[3]:g} | {s[2] * SPM:g} ; {s[3] * SPM:g} | {s[4]} "
                  f"| {names[s[4]]} | {s[5]} × {s[6]} | {s[5] / SPM:.1f} × {s[6] / SPM:.1f} |".replace(".", ","))

    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
