"""Contrôle des emplacements de la construction encadrée (DEC-048), vallée 1 = gabarit commun des 6 vallées.

Propriétaire : game-economy-designer. Référence : docs/design/CONSTRUCTION_ENCADREE.md (§3, §5.4).
Usage (depuis n'importe quel dossier) : py -I -X utf8 tools/validation/economy_construction_spots_check.py [-v] [--table]
Python 3 standard, sans dépendance. Lit src/shared/Config/ValleyTemplate.luau (lecture seule) pour les zones, le Spawn
et les emplacements fixes du Réveil (`Spots`) ; les emplacements proposés sont recopiés ci-dessous (miroir du §3 de la
spec : à reporter par le Lead dans Config/ValleyTemplate, puis ce script lira la Config).

Unités : positions en MÈTRES du repère local de la vallée (comme ValleyTemplate) ; tailles d'emplacement en STUDS
(comme Config/Buildings, échelle de l'avatar), converties ici avec StudsPerMeter = 2,5 (Config/World).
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
6. Façade tournée vers son repère (place du guichet, route, pistes) : cos(angle) >= 0,5.
7. Compacité : chaque emplacement du front de neige à 130 m au plus du guichet.
8. Décor libre : surface décorable du front de neige (hors emplacements, allées, réserves) >= 70 % de la zone ;
   beauté : pour chaque emplacement de la location, >= 600 m² décorables comptés pour la location (lieu le plus
   proche à moins de 30 m, GDD §10.3).
9. Réveil : les emplacements « A » de la location et du garage sont aux places des boutons (ValleyTemplate.Spots).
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
VERBOSE = "-v" in sys.argv
TABLE = "--table" in sys.argv
STUDS_PER_METER = 2.5

# ---------------------------------------------------------------------------
# Familles d'emplacements (spec §3.2). maxCount = objets de la famille posés en même temps au plus.
# ---------------------------------------------------------------------------
FAMILIES = {
    "Rental": dict(name="Location", accepts=["Rental"], maxCount=1, stage="Réveil (A) puis carnet"),
    "Groomer": dict(name="Garage de la dameuse", accepts=["Groomer"], maxCount=1, stage="Réveil (A) puis carnet"),
    "Shop": dict(name="Petit commerce", accepts=["PhotoSpot", "SkiLockers", "MulledWineStand"], maxCount=3,
                 stage="carnet"),
    "Sled": dict(name="Piste de luge des enfants", accepts=["KidsSledRun"], maxCount=1, stage="carnet"),
    "School": dict(name="École de ski", accepts=["SkiSchool"], maxCount=1, stage="alpha"),
    "Hotel": dict(name="Hôtel", accepts=["Hotel"], maxCount=1, stage="alpha"),
    "AltBar": dict(name="Bar d'altitude", accepts=["AltitudeBar"], maxCount=1, stage="alpha (provisoire)"),
    "Treehouse": dict(name="Cabane dans les arbres", accepts=["Treehouse"], maxCount=1, stage="alpha (provisoire)"),
    "Summit": dict(name="Grand chalet du sommet", accepts=["SummitChalet"], maxCount=1,
                   stage="après l'alpha (provisoire, secret)"),
}

# (id, famille, x m, z m, rot cran, taille X studs, taille Z studs, lieu, repère de façade (x, z) en m)
# lieu : "Front" (front de neige, zone Building) ; "Altitude" (hors zones, terrasse à modeler) ; "Outside" (hors gabarit)
PLACE = (20.0, -70.0)  # place du guichet (devant le comptoir, la file)
SPOTS = [
    ("Rental_A", "Rental", -5, -45, 0, 32, 26, "Front", PLACE),
    ("Rental_B", "Rental", -30, -68, 18, 32, 26, "Front", PLACE),
    ("Rental_C", "Rental", 90, -50, 6, 32, 26, "Front", PLACE),
    ("Groomer_A", "Groomer", -40, -40, 12, 24, 32, "Front", "up"),
    ("Groomer_B", "Groomer", -85, -30, 12, 24, 32, "Front", "up"),
    ("Groomer_C", "Groomer", 125, -30, 12, 24, 32, "Front", "up"),
    ("Shop_1", "Shop", 0, -25, 0, 16, 16, "Front", PLACE),
    ("Shop_2", "Shop", 72, -30, 6, 16, 16, "Front", PLACE),
    ("Shop_3", "Shop", 25, -95, 12, 16, 16, "Front", PLACE),
    ("Shop_4", "Shop", -25, -45, 18, 16, 16, "Front", PLACE),
    ("Sled_A", "Sled", -105, -50, 0, 20, 60, "Front", "down"),
    ("Sled_B", "Sled", 140, -60, 0, 20, 60, "Front", "down"),
    ("School_A", "School", -75, -75, 18, 48, 40, "Front", PLACE),
    ("School_B", "School", 100, -85, 6, 48, 40, "Front", PLACE),
    ("Hotel_A", "Hotel", -100, -100, 0, 64, 44, "Front", "down"),
    ("Hotel_B", "Hotel", 125, -98, 0, 64, 44, "Front", "down"),
    ("AltBar_A", "AltBar", -164, 345, 18, 32, 24, "Altitude", "slopes"),
    ("AltBar_B", "AltBar", -164, 310, 18, 32, 24, "Altitude", "slopes"),
    ("AltBar_C", "AltBar", -164, 275, 18, 32, 24, "Altitude", "slopes"),
    ("Treehouse_A", "Treehouse", -182, 90, 18, 24, 24, "Altitude", "slopes"),
    ("Treehouse_B", "Treehouse", -182, 150, 18, 24, 24, "Altitude", "slopes"),
    ("Treehouse_C", "Treehouse", 150, 120, 6, 24, 24, "Altitude", "slopes"),
    ("Summit_A", "Summit", -60, 520, 0, 64, 48, "Outside", "down"),
    ("Summit_B", "Summit", 60, 520, 0, 64, 48, "Outside", "down"),
]

# Objets fixes et réserves (rectangles min x, min z, max x, max z en m). Spec §3.1.
RESERVES = {
    "guichet (2 comptoirs + tapis)": (12, -62, 28, -54),
    "file du guichet (12 visibles)": (16, -78, 24, -62),
    "panneau d'accueil": (-25, -93, -15, -87),
    "vieille buvette + terrasse": (53, -78, 67, -64),
    "Spawn (disque 8 m)": (-8, -108, 8, -92),
    "clôture d'Émile": (-67, -21.5, -53, -18.5),
    "pied des pistes (arrivées, file du téléski)": (0, -18, 60, -3),
    "gare aval du télésiège (couloir gauche, recommandé)": (-135, -15, -115, -3),
    "gare historique": (-163, -67.2, -153, -52.8),
    "panneau « Station fermée »": (-158, -97, -154, -93),
    "vieux télésiège d'Émile (vestige actuel x = 112)": (110, 40, 114, 240),
    "vieux panneau vert": (-165, 38, -161, 42),
    "vieux panneau bleu": (-165, 198, -161, 202),
    "vieux panneau rouge": (114, 318, 118, 322),
}
# Décors posés par les boutons du Réveil (ValleyTemplate.Spots), lus dans la Config : réserve de 1,5 m autour.
PAD_DECOR = ["Fir1", "Bench1", "Lantern1", "Bunting1", "Sled1", "FlagPole1", "Deckchair1"]

# Allées des skieurs (segments, m) : 6 m de large, ni emplacement ni décor. Spec §3.1.
ALLEYS = {
    "A1 entrée -> file du guichet": ((-30, -112), (20, -78)),
    "A2 guichet -> téléski": ((30, -58), (42, -3)),
    "A3 arrivée des pistes -> buvette": ((18, -3), (55, -64)),
    "A4 buvette -> sortie": ((60, -78), (30, -112)),
    "A5 pied des pistes -> télésiège": ((0, -12), (-125, -12)),
}
ALLEY_HALF = 3.0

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
    return dict(zones=zones, spots=spots, spawn=(float(spawn[1]), float(spawn[2])),
                bounds=(float(bmin[1]), float(bmin[2]), float(bmax[1]), float(bmax[2])))


def rect_of(spot):
    _, _, x, z, rot, sx, sz, _, _ = spot
    w, d = sx / STUDS_PER_METER, sz / STUDS_PER_METER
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
    print(f"Gabarit lu : {os.path.relpath(TEMPLATE, ROOT)} ; zone Building {building} ; {len(corridors)} couloirs ; "
          f"Spawn {tpl['spawn']}")
    rects = {s[0]: rect_of(s) for s in SPOTS}
    by_family = {}
    for s in SPOTS:
        by_family.setdefault(s[1], []).append(s)

    print("\n=== 1. Familles : 2 à 4 choix, et le dernier objet garde 2 choix ===")
    for fam, spec in FAMILIES.items():
        n = len(by_family.get(fam, []))
        chk(f"{spec['name']} ({fam}) : {n} emplacements, plafond {spec['maxCount']}",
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
        look = s[8]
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

    print("\n=== 7. Compacité : ≤ 130 m du guichet ===")
    counter = tpl["spots"]["Counter"]
    far = [(s[0], math.hypot(s[2] - counter[0], s[3] - counter[1])) for s in SPOTS if s[7] == "Front"]
    chk("front de neige", all(d <= 130 for _, d in far), ", ".join(f"{i} {d:.0f} m" for i, d in far))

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

    print("\n=== 9. Réveil : emplacements A = places des boutons ===")
    for spot_id, pad_spot in (("Rental_A", "RentalCabin"), ("Groomer_A", "Garage")):
        s = next(t for t in SPOTS if t[0] == spot_id)
        px, pz, prot = tpl["spots"][pad_spot]
        chk(f"{spot_id} = ValleyTemplate.Spots.{pad_spot} ({px:g}, {pz:g})", (s[2], s[3]) == (px, pz))
        if s[4] != prot:
            print(f"   note : orientation proposée {s[4]} (Config actuelle {prot}) : à reporter par le Lead")

    print("\n=== 10. Configurations ===")
    def arrangements(n_spots, n_items):
        return math.perm(n_spots, n_items)
    now = arrangements(3, 1) * arrangements(3, 1) * arrangements(4, 3) * arrangements(2, 1)
    alpha = now * 2 * 2 * 3 * 3
    print(f"   à 15 min (location × garage × 3 petits commerces × luge) : {now} stations différentes")
    print(f"   avec l'alpha (× école × hôtel × bar d'altitude × cabane) : {alpha}")
    chk("au moins 100 configurations dès le carnet", now >= 100)

    if TABLE:
        print("\n| Emplacement | Famille | x ; z (m) | x ; z (studs) | Cran | Façade vers | Taille max (studs) | Taille (m) |")
        print("|---|---|---|---|---|---|---|---|")
        names = {0: "-Z (bas)", 6: "-X (gauche)", 12: "+Z (pistes)", 18: "+X (droite)"}
        for s in SPOTS:
            print(f"| `{s[0]}` | {FAMILIES[s[1]]['name']} | {s[2]:g} ; {s[3]:g} | {s[2] * 2.5:g} ; {s[3] * 2.5:g} | {s[4]} "
                  f"| {names[s[4]]} | {s[5]} × {s[6]} | {s[5] / 2.5:.1f} × {s[6] / 2.5:.1f} |".replace(".", ","))

    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
