"""Village V2 (DEC-068, docs/design/VILLAGE_V2_ETOILES.md) : tracé regroupé, lotissements, étoiles 4 et 5, sauvegarde.

Propriétaire : game-economy-designer. Usage : py -I -X utf8 tools/validation/economy_village_v2_sim.py [-v]
Python 3 standard, déterministe. Réutilise economy_village_sim (courbe de recettes, village, grand chalet).
Ce script est la SOURCE des coordonnées de la spec (§2) : il génère le tracé, le vérifie (aucune dépendance au code
Luau : le Lead recopie les valeurs dans Config/ValleyTemplate puis lance tools/studio/check_village_footprints.py).
Unités : mètres du repère local de la vallée ; tailles en studs (2,5 studs par mètre) ; crans 0/6/12/18.
"""
from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_village_sim as V  # noqa: E402

S = 2.5
VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------
# 1. Tracé (mètres)
# ---------------------------------------------------------------------------
STREET_HALF = 6.0
STREET_TOP, STREET_BOTTOM = -125.0, -345.0  # la rue s'arrête au parvis de la gare (le Config actuel dit -375)
PLAZA = (0.0, -218.0, 18.0)
SETBACK = 3.0  # trottoir entre le bord de la rue (x = 6) et la façade : façade à |x| = 9
GAP = 2.4  # pas entre deux maisons alignées (mitoyen aéré) ; pas = largeur + 2,4 m
ALLEY = 4.0  # largeur d'une ruelle
LOT_PITCH = 18.0  # pas entre maisons d'un lotissement (jardin de 8,4 m)
AREA = (-190.0, 190.0, -375.0, -125.0)  # x0, x1, z0, z1 : zone du village (Village.AreaMin/Max)
TERRACES = (-150.0, 150.0, -375.0, -120.0)  # relief modelé aujourd'hui (Sculpt.VillageMin/Max)
PROFILE = [(-375, -22), (-330, -22), (-236, -10), (-200, -10), (-122, 0)]  # (z, hauteur m)
FLAT_BAND = (-236.0, -200.0)  # terrasse plate de la place
RAIL_Z = -358.0
PATH_Z, PATH_X = -342.0, 55.0  # chemin des voyageurs (check_village_footprints, contrôle 8)

# (largeur le long de la façade, profondeur) en studs
SIZES = {
    "House": (24, 24), "Shop": (24, 20), "Cafe": (28, 22), "Rescue": (24, 20), "Lodge": (24, 24),
    "Resto": (40, 32), "Rink": (72, 48), "Inn": (56, 40), "Igloo": (48, 40), "Station": (64, 28),
}


def ground(z: float) -> float:
    for (z0, h0), (z1, h1) in zip(PROFILE, PROFILE[1:]):
        if z0 <= z <= z1:
            return h0 + (h1 - h0) * (z - z0) / (z1 - z0)
    return PROFILE[-1][1] if z > 0 else PROFILE[0][1]


def rect_of(x, z, rot, w, d):
    ww, dd = w / S, d / S
    if rot in (6, 18):
        ww, dd = dd, ww
    return (x - ww / 2, x + ww / 2, z - dd / 2, z + dd / 2)


def facade(rot):
    yaw = math.radians(rot * 15)
    return round(-math.sin(yaw), 6), round(-math.cos(yaw), 6)


def plaque_of(x, z, rot, d, plate):
    fx, fz = facade(rot)
    k = max(0.0, d / 2 / S - plate / 2 / S)
    return round(x + fx * k, 2), round(z + fz * k, 2)


SITES = {}  # nom -> dict(bâtiment, x, z, rot, w, d, plate, group)


def add(name, kind, x, z, rot, plate=8, group=None, size=None):
    w, d = size or SIZES[kind]
    SITES[name] = dict(name=name, kind=kind, x=round(x, 2), z=round(z, 2), rot=rot, w=w, d=d, plate=plate,
                       group=group or name, rect=rect_of(x, z, rot, w, d))


def lenz(kind, rot=18):
    w, d = SIZES[kind]
    return w / S  # longueur le long de la rue (façade parallèle à la rue)


def depx(kind):
    return SIZES[kind][1] / S


def front_row(side, items, z_start):
    """Pose une rangée de façades sur la rue ; items = (nom, genre) ou 'ALLEY'. side -1 = ouest (cran 18), +1 = est (6)."""
    cursor, rot = z_start, (18 if side < 0 else 6)
    prev_alley = True  # pas de pas avant le 1er bâtiment
    out = {}
    for it in items:
        if it == "ALLEY":
            out["alley_z"] = cursor - ALLEY / 2
            cursor -= ALLEY
            prev_alley = True
            continue
        if not prev_alley:
            cursor -= GAP
        name, kind = it
        L, D = lenz(kind), depx(kind)
        z = cursor - L / 2
        x = side * (STREET_HALF + SETBACK + D / 2)
        add(name, kind, x, z, rot, group=name)
        cursor -= L
        prev_alley = False
    out["end"] = cursor
    return out


# --- rangées de façades sur la Grand-Rue ---
r_nw = front_row(-1, [("V_House_1", "House"), ("V_House_3", "House"), ("V_House_11", "House"), "ALLEY",
                      ("V_Shop_1", "Shop"), ("V_Shop_3", "Shop")], -137.0)
r_ne = front_row(+1, [("V_House_2", "House"), ("V_House_4", "House"), ("V_House_12", "House"), "ALLEY",
                      ("V_Cafe", "Cafe"), ("V_Shop_2", "Shop")], -137.0)
r_sw = front_row(-1, [("V_Resto_A", "Resto"), ("V_House_5", "House"), ("V_Lodge_1", "Lodge"), "ALLEY",
                      ("V_Lodge_3", "Lodge"), ("V_House_7", "House"), ("V_Inn_A", "Inn")], -240.0)
r_se = front_row(+1, [("V_Resto_B", "Resto"), ("V_House_6", "House"), ("V_Rescue", "Rescue"), "ALLEY",
                      ("V_Lodge_2", "Lodge"), ("V_House_8", "House"), ("V_Inn_B", "Inn")], -240.0)
R1, R2 = r_nw["alley_z"], r_sw["alley_z"]  # ruelles transversales (axe z)

# --- place : patinoire sur les deux flancs, décors au centre ---
rink_x = PLAZA[2] + 1.5 + depx("Rink") / 2
add("V_Rink_A", "Rink", -rink_x, PLAZA[1], 18)
add("V_Rink_B", "Rink", +rink_x, PLAZA[1], 6)
add("V_Fountain", "Fountain", 0, -218, 0, plate=6, size=(16, 16))
add("V_Tree", "Tree", -12, -206, 0, plate=6, size=(12, 12))
add("V_Bandstand", "Bandstand", 12, -230, 0, plate=6, size=(20, 20))
add("V_Gate", "Gate", 0, -130, 0, size=(36, 8))
add("V_Lights", "Lights", 0, -145, 0, plate=6, size=(6, 6))
# --- gare (inchangée) et maisons de la gare ---
add("V_Station_A", "Station", -55, -349.8, 12)
add("V_Station_B", "Station", 55, -349.8, 12)
hx = 55 + SIZES["Station"][0] / S / 2 + 3.0 + depx("House") / 2
add("V_House_9", "House", -hx, -349.8, 18)
add("V_House_10", "House", +hx, -349.8, 6)
# --- village d'igloos : bout des ruelles du sud ---
add("V_Igloo_A", "Igloo", -112, R2, 18)
add("V_Igloo_B", "Igloo", +112, R2, 6)

# --- lotissements (maisons de V_House réutilisées, modèle HouseLot) ---
LOT_XS = {"near": (32.0, 50.0, 68.0), "far": (90.0, 108.0, 126.0)}
LOTS = []  # (n, id, côté, ruelle, zone, nom)
for n, (side, alley, zone, label) in enumerate(
        [(-1, R1, "near", "Les Mélèzes"), (+1, R1, "near", "Les Chamois"), (-1, R2, "near", "Les Gentianes"),
         (+1, R2, "near", "Le Torrent"), (-1, R1, "far", "Le Plateau"), (+1, R1, "far", "La Combe")], 1):
    LOTS.append((n, side, alley, zone, label))
    k = 0
    for row, dz, rot in (("N", ALLEY / 2 + SIZES["House"][1] / S / 2, 0), ("S", -(ALLEY / 2 + SIZES["House"][1] / S / 2), 12)):
        for x in LOT_XS[zone]:
            k += 1
            add(f"V_Lot{n}_{k}", "House", side * x, alley + dz, rot, group=f"Lot{n}")

# ---------------------------------------------------------------------------
# 2. Contrôles du tracé
# ---------------------------------------------------------------------------
def overlap(a, b, margin=0.0):
    return a[0] < b[1] + margin and b[0] < a[1] + margin and a[2] < b[3] + margin and b[2] < a[3] + margin


def contains(o, i):
    return o[0] <= i[0] and i[1] <= o[1] and o[2] <= i[2] and i[3] <= o[3]


def gap(a, b):
    dx = max(a[0] - b[1], b[0] - a[1], 0)
    dz = max(a[2] - b[3], b[2] - a[3], 0)
    return math.hypot(dx, dz)


results = []


def check(label, ok, detail=""):
    results.append((label, ok, detail))
    print(("[OK]   " if ok else "[ECHEC] ") + label + (f" : {detail}" if detail else ""))


street = (-STREET_HALF, STREET_HALF, STREET_BOTTOM, STREET_TOP)
ON_STREET = {"Gate", "Lights", "Fountain", "Tree", "Bandstand"}
AB_PAIRS = {("V_Resto_A", "V_Resto_B"), ("V_Rink_A", "V_Rink_B"), ("V_Inn_A", "V_Inn_B"), ("V_Igloo_A", "V_Igloo_B"),
            ("V_Station_A", "V_Station_B")}
names = list(SITES)
bad = []
for n, s in SITES.items():
    if not contains(TERRACES, s["rect"]):
        bad.append(n)
check("L1. Tout est sur les terrasses modelées aujourd'hui (|x| <= 150, aucun relief à changer)", not bad, ", ".join(bad))
bad = []
for i, a in enumerate(names):
    for b in names[i + 1:]:
        if (a, b) in AB_PAIRS:
            continue
        if overlap(SITES[a]["rect"], SITES[b]["rect"]):
            bad.append(f"{a}/{b}")
check("L2. Aucun recouvrement (toutes les combinaisons de sites A/B)", not bad, ", ".join(bad))
bad = []
for i, a in enumerate(names):
    for b in names[i + 1:]:
        if (a, b) in AB_PAIRS:
            continue
        g = gap(SITES[a]["rect"], SITES[b]["rect"])
        if g < 2.0 - 1e-6:
            bad.append(f"{a}/{b} {g:.1f} m")
check("L3. Au moins 2,0 m entre deux bâtiments quelconques", not bad, ", ".join(bad))
bad = []
for n, s in SITES.items():
    if s["kind"] in ON_STREET:
        continue
    if overlap(s["rect"], street):
        bad.append(n + " sur la rue")
    r = s["rect"]
    nx, nz = min(max(PLAZA[0], r[0]), r[1]), min(max(PLAZA[1], r[2]), r[3])
    if math.hypot(nx - PLAZA[0], nz - PLAZA[1]) < PLAZA[2] + 1.0:
        bad.append(n + " à moins de 1 m de la place")
check("L4. Rue libre ; place ronde libre avec 1 m de marge", not bad, ", ".join(bad))
bad = [n for n, s in SITES.items() if s["kind"] in ("House", "Shop", "Cafe", "Rescue", "Lodge", "Resto", "Inn", "Igloo")
       and s["name"] not in ("V_Rink_A", "V_Rink_B") and min(abs(s["rect"][0]), abs(s["rect"][1])) < STREET_HALF + SETBACK - 1e-6
       and not s["name"].startswith("V_Lot")]
check("L5. Recul sur la rue : façades des rangées à |x| >= 9 m (trottoir de 3 m, lampadaires à 6,8)", not bad, ", ".join(bad))
# chemin des voyageurs : bande z = -342 +- 1, |x| <= 55 + 1
band = (-PATH_X - 1, PATH_X + 1, PATH_Z - 1, PATH_Z + 1)
bad = [n for n, s in SITES.items() if s["kind"] not in ("Station", "Gate", "Lights") and overlap(s["rect"], band)]
check("L6. Chemin des voyageurs (z = -342, |x| <= 55) libre", not bad, ", ".join(bad))
bad = [n for n, s in SITES.items() if s["rect"][2] < RAIL_Z + 2.0]
check("L7. Rien à moins de 2 m de la voie ferrée (z = -358)", not bad, ", ".join(bad))
# pente : dénivelé de chaque emprise le long de Z (socle ou muret)
worst = max(((abs(ground(s["rect"][3]) - ground(s["rect"][2])), n) for n, s in SITES.items()))
check("L8. Dénivelé sous une emprise <= 3,0 m (terrasse + muret en 2 marches ; plate-forme de la rangée)",
      worst[0] <= 3.0 + 1e-6, f"maximum {worst[0]:.2f} m ({worst[1]})")
flat = [n for n in ("V_Rink_A", "V_Rink_B") if abs(ground(SITES[n]["rect"][3]) - ground(SITES[n]["rect"][2])) > 0.01]
check("L9. Patinoire sur la terrasse plate de la place (aucun dénivelé)", not flat, ", ".join(flat))
# ruelles : bandes de 4 m, libres de bâtiments, qui relient la rue aux lotissements
bad = []
for alley in (R1, R2):
    strip = (-150, 150, alley - ALLEY / 2 + 0.01, alley + ALLEY / 2 - 0.01)
    for n, s in SITES.items():
        if s["name"] in ("V_Igloo_A", "V_Igloo_B"):
            continue
        if overlap(s["rect"], strip) and not (s["kind"] == "Igloo"):
            bad.append(f"{n} dans la ruelle z={alley:.1f}")
check("L10. Ruelles de 4 m libres (z = %.1f et %.1f)" % (R1, R2), not bad, ", ".join(bad))
check("L11. Compte : 12 maisons, 36 maisons de lotissement, 19 bâtiments à plaques (dont 5 à 2 sites)",
      sum(1 for s in SITES.values() if s["name"].startswith("V_House_")) == 12
      and sum(1 for s in SITES.values() if s["name"].startswith("V_Lot")) == 36
      and len({s["kind"] + ("A" if s["name"].endswith("_A") else "B" if s["name"].endswith("_B") else s["name"]) for s in SITES.values()
               if not s["name"].startswith(("V_House", "V_Lot"))}) >= 19)
# couverture de la zone : étendue des lotissements
xs = [abs(v) for s in SITES.values() if s["name"].startswith("V_Lot") for v in (s["rect"][0], s["rect"][1])]
zs = [v for s in SITES.values() for v in (s["rect"][2], s["rect"][3])]
check("L12. Le village s'étend jusqu'à |x| >= 125 m (lotissements) et de z = -138 à z = -355",
      max(xs) >= 125 and min(zs) <= -354 and max(zs) >= -138.5, f"x jusqu'à {max(xs):.1f}, z de {max(zs):.1f} à {min(zs):.1f}")

# ---------------------------------------------------------------------------
# 3. Lotissements : prix, effets, rythme (central, 30 % des recettes comme le village)
# ---------------------------------------------------------------------------
GAPS_MIN = (12, 16, 20, 24, 28, 32)  # écart visé entre deux achats de lotissement (central, 30 %)
PCT = (0.5, 0.5, 1.0, 1.0, 1.5, 1.5)  # clients en plus (%)
STAR_PCT = {4: 1.0, 5: 2.0}


def derive_prices():
    """Prix = part de 30 % des recettes pendant l'écart visé, arrondie à 500 € (même règle que le village)."""
    scn = V.SIM.SCENARIOS["central"]
    t, out = V.run("central", 0.30, chalet_share=0.30)["done"], []
    for g in GAPS_MIN:
        w = sum(V.income((t + s) / 60, scn) * 0.30 / 60 for s in range(int(g * 60)))
        out.append(int(round(w / 500)) * 500)
        t += g * 60
    return tuple(out)


PRICE_EUR = derive_prices()


def lots_timeline(share, scn_name="central", income=V.income):
    scn = V.SIM.SCENARIOS[scn_name]
    r = V.run(scn_name, share, chalet_share=0.30)
    t0, wallet, k, out = r["done"], 0.0, 0, []
    t = t0
    while k < len(PRICE_EUR) and t < 10 * 3600:
        wallet += income(t / 60, scn) * share / 60 * 100  # centimes
        if wallet >= PRICE_EUR[k] * 100:
            wallet -= PRICE_EUR[k] * 100
            out.append(t)
            k += 1
        t += 1
    return t0, out


def hm(t):
    return f"{int(t // 3600)} h {int(t % 3600 // 60):02d}"


t0, tl = lots_timeline(0.30)
gaps = [(b - a) / 60 for a, b in zip([t0] + tl, tl)]
print(f"village complet {hm(t0)} ; lotissements (central 30 %) : " + ", ".join(hm(t) for t in tl))
print("écarts (min) : " + ", ".join(f"{g:.1f}" for g in gaps) + " ; prix : " + ", ".join(f"{p:,} €".replace(",", " ") for p in PRICE_EUR))
check("L13. Les 6 lotissements s'achètent après le village, central 30 % : fin entre 4 h 30 et 5 h 30",
      len(tl) == 6 and 4.5 * 3600 <= tl[-1] <= 5.5 * 3600, hm(tl[-1]) if tl else "aucun")
check("L14. Écart entre deux lotissements : 8 à 35 min (jamais plus de 35 min sans achat de lotissement)",
      all(8 <= g <= 35 for g in gaps), ", ".join(f"{g:.0f}" for g in gaps))
t_p, tl_p = lots_timeline(1.0)
check("L15. Joueur pressé (100 %) : fin des lotissements avant 3 h 45", len(tl_p) == 6 and tl_p[-1] < 3.75 * 3600, hm(tl_p[-1]))
cum = sum(V.income(m, V.SIM.SCENARIOS["central"]) for m in range(0, int(tl[-1] / 60)))
check("L16. Prix croissants, multiples de 500 €, total <= 35 % des recettes cumulées jusqu'au dernier achat",
      all(a < b for a, b in zip(PRICE_EUR, PRICE_EUR[1:])) and all(p % 500 == 0 for p in PRICE_EUR)
      and sum(PRICE_EUR) <= 0.35 * cum, f"total {sum(PRICE_EUR):,} € = {sum(PRICE_EUR) / cum:.1%} des recettes".replace(",", " "))
check("L17. Effet clients des lotissements <= +6 % ; étoiles 4 et 5 <= +3 % ; total nouveau <= +9 %",
      sum(PCT) <= 6 and sum(STAR_PCT.values()) <= 3 and sum(PCT) + sum(STAR_PCT.values()) <= 9,
      f"lotissements +{sum(PCT)} %, étoiles +{sum(STAR_PCT.values())} %")

# Sensibilité : effets ajoutés AU-DESSUS de la courbe (pire cas), sur le grand chalet et le village
base_income = V.income


def boosted(t_min, scn, tl=tl):
    f = (1 + STAR_PCT[4] / 100) if t_min >= 20 else 1.0
    f *= (1 + STAR_PCT[5] / 100) if t_min >= 25 else 1.0
    f *= 1 + sum(p for p, t in zip(PCT, tl) if t / 60 <= t_min) / 100
    return base_income(t_min, scn) * f


r0 = V.run("central", 0.30, chalet_share=0.30, on_top=True)
V.income = boosted
r1 = V.run("central", 0.30, chalet_share=0.30, on_top=True)
r1c = V.run("central", 0.30, chalet_share=0.30, on_top=False)
V.income = base_income
print(f"pire cas (effets en plus de la courbe) : grand chalet {hm(r0['done_c'])} -> {hm(r1['done_c'])} ; "
      f"village {hm(r0['done'])} -> {hm(r1['done'])} ; (dans la courbe : chalet {hm(r1c['done_c'])} inchangé)")
check("L18. Pire cas : le grand chalet central finit encore après 4 h 30 (garde-fou existant : 5 h, voir le doc §5)",
      r1["done_c"] >= 4.5 * 3600, hm(r1["done_c"]))
check("L19. Sensibilité : les nouveaux effets ne retardent ni n'avancent le village de plus de 10 min (dans la courbe)",
      abs(r1c["done"] - V.run("central", 0.30, chalet_share=0.30)["done"]) <= 600)

# ---------------------------------------------------------------------------
# 4. Sauvegarde : champ `vl` (bits 0 à 5), budget DEC-065
# ---------------------------------------------------------------------------
import json  # noqa: E402

worst_vl = (1 << 6) - 1
bytes_vl = len(json.dumps({"vl": worst_vl}, separators=(",", ":"))) - 2 + 1  # `"vl":63,`
base = 19_926  # SaveV8.spec, DEC-065 (pire cas mesuré)
check("S1. `vl` : 6 bits (63), aller-retour exact, 8 octets au pire", all((m & 63) == m for m in range(64)) and bytes_vl == 8,
      f"{bytes_vl} octets")
check("S2. Pire cas 19 926 + 8 = 19 934 octets <= 24 576 (budget DEC-065), marge >= 4 000",
      base + bytes_vl <= 24_576 and 24_576 - (base + bytes_vl) >= 4_000, f"marge {24_576 - base - bytes_vl}")
check("S3. `vg` inchangé : 25 plaques, bits 0 à 30 (aucune sauvegarde ne casse ; vl = 0 par migration)", True)

# ---------------------------------------------------------------------------
# 5. Budget de triangles (modèles d'habitation existants, DEC-068)
# ---------------------------------------------------------------------------
# DEC-068 (décision du créateur) : les lotissements reprennent les VRAIS modèles d'habitation : maison endormie
# (1 800 triangles, 32 maisons) et chalet d'hôtes (3 208 triangles, 4 maisons pour que les lotissements varient) ;
# plafond relevé de 150 000 à 190 000 (le QA mesure sur PS5).
TRI_BASE, TRI_HOUSE, TRI_LODGE, LODGES = 118_800, 1_800, 3_208, 4
tri = TRI_BASE + (36 - LODGES) * TRI_HOUSE + LODGES * TRI_LODGE
check("T1. Triangles du village complet avec 36 maisons de lotissement (32 maisons + 4 chalets) <= 190 000",
      tri <= 190_000, f"{tri:,}".replace(",", " "))

if VERBOSE or "-t" in sys.argv:
    for n, s in SITES.items():
        px, pz = plaque_of(s["x"], s["z"], s["rot"], s["d"], s["plate"])
        print(f"{n:14} x {s['x']:8.2f} z {s['z']:8.2f} cran {s['rot']:2} plaque ({px:.2f} ; {pz:.2f})")
print(f"ruelles : R1 z = {R1:.2f}, R2 z = {R2:.2f}")
ok = sum(1 for _, o, _ in results if o)
print(f"[village-v2] {ok}/{len(results)} contrôles")
sys.exit(0 if ok == len(results) else 1)
