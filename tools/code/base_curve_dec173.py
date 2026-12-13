"""Inventaire des achats d'après le carnet et courbe de la BASE du jeu (DEC-172 / DEC-173, lot 0, demande du Studio Director).

Propriétaire : lead-luau-developer. Sortie : docs/design/INVENTAIRE_ACHATS_DEC173.md (tableaux recopiés à la main).
Usage (racine du dépôt) : py -3 -I -X utf8 tools/code/base_curve_dec173.py [-v]
LECTURE SEULE de la Config (EconomyProgression par le lecteur de tools/validation/economy_progression_check.py ; les
autres fichiers par expressions régulières). Python 3 standard, déterministe. Ne change aucune valeur.

CE N'EST PAS UN MIROIR DU SERVEUR : modèle en régime établi (débits par minute), écrit d'après le code lu le 2026-12-13
(VisitorService.counterEnv / computeEnv, VisitorRules.TicketPrice / AutoPaid / arrive, UpgradeRules, CrewRules.PostRate,
DomainRules, VillageRules.Env, V1Rules). Recette de BASE = ce que paient les clients, avant SpendFactor (x2, constant après
le carnet : il disparaît dans les rapports) et avant tout bonus DEC-172.
  A = arrivées/min = 1,5 x produit des pastilles Arrivals x attractivité x (1 + village % x (1 + arbre)) x hôtel x étoiles
  C = guichet/min  = 15 x (1 + Extra) x Equipment x niveaux du guichet x (1 + 0,25 x Rapidité)
  S = clients servis = min(A, C) ; au-delà du plafond de 80 simulés, les clients AGRÉGÉS paient quand même (VisitorRules :
      « ils font la queue et paient comme les autres ») : le plafond de 80 ne borne PAS la recette.
  T = forfait (500, 800 avec 2 remontées en service) + 1/2 x location (400 + skis neufs + Gear)
  recette/min = 0,4 x T x A (part automatique, versée à l'arrivée) + S x (0,6 x T + petits endroits + commerces du
      village + cours de l'école) + café (12 clients/min au plus, 2,50 EUR x 1,2) + bar d'altitude + nuits d'hôtel / 20 min.
Hypothèses écrites (non mesurées) : voir HYP ci-dessous. Arbre de compétences (XP) : HORS achats, facteur à part.
"""
from __future__ import annotations

import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "validation"))
import economy_progression_check as PC  # noqa: E402

VERBOSE = "-v" in sys.argv
CFG = os.path.join(ROOT, "src", "shared", "Config")


def read(name):
    return open(os.path.join(CFG, name), encoding="utf-8").read()


def num(s):
    return float(s.replace("_", ""))


P = PC.load_config()
UP = P["Upgrades"]
STAFF = P["Staff"]

# --- Hypothèses (écrites avant la 1re exécution ; à vérifier en Play) -------------------------------------------------
HYP = dict(
    attract_carnet=1.06,      # piste de Steve seule : 1 + bonus de longueur (~250 m -> +0,06)
    chair_attract=0.50,       # EconomyAlpha.Attract.Chairlift, à la 3e section (télésiège en service)
    slope2=0.30 + 0.06,       # 2e piste d'une autre couleur + longueur, tracée juste après le télésiège (8 000 EUR)
    slope3=0.15 + 0.06,       # 3e piste (objectif « Ouvre une 3e piste ») + longueur
    guide=0.15,               # Guide des Neiges : +0,05 par flocon au-delà de 2 (3 flocons max au-dessus), avec le temps
    stars=1.03,               # 5 étoiles (+1 % puis +2 %), avec le temps
    night=0.90,               # 15 min de jour, 5 de nuit à x0,6 : moyenne (disparaît dans les rapports)
    cafe_per_min=12 * 250 * 1.2,  # buvette niv. 2 : 1 client / 5 s, 2,50 EUR, 2e tasse ~20 %
    altbar_skiers=15.0,       # skieurs du télésiège simulés par minute (4 places / 8 s, 2 descentes)
)

# --- État au carnet : pastilles achetées par les plaques du Réveil ----------------------------------------------------
pre = {}
for pad in P["Pads"]:
    if pad["effect"] == "Step":
        k = f"{pad['target']}/{pad['line']}"
        pre[k] = pre.get(k, 0) + 1


def line(kind, lid):
    for ln in UP[kind]["lines"]:
        if ln["id"] == lid:
            return ln
    raise KeyError(lid)


# --- Catalogue d'après le carnet ---------------------------------------------------------------------------------------
# item : key, fam, price, eff (dict d'effets), req (fonction état -> bool), elig (bonus multiplicatif), note
items = []


def add(key, fam, price, eff, req=None, elig="oui", note=""):
    items.append(dict(key=key, fam=fam, price=int(price), eff=eff, req=req or (lambda s: True), elig=elig, note=note))


for kind, spec in UP.items():
    for ln in spec["lines"]:
        k = f"{kind}/{ln['id']}"
        start = pre.get(k, 0) + (1 if ln["effect"] == "Opens" else 0)
        for i in range(start, len(ln["steps"])):
            eff = {ln["effect"]: ln["perStep"][i]}
            req = None
            if k == "Chair/Seats":
                req = lambda s: s["n"].get("Chair/Sections", 0) >= 3
            elif k == "SmallSpots/Common":
                req = lambda s: any(s["n"].get(f"Build/{x}", 0) for x in P["SmallSpots"])
            elif kind == "Groomer":
                req = (lambda g: (lambda s: s["t"] >= g * 60))(ln["playerLevels"][i])  # porte de niveau ~ 1 niv./min
            note = {"LiftCapacity": "capacité du téléski : aucun effet sur la recette (les agrégés paient sans skier)",
                    "LiftRate": "LU PAR PERSONNE (VisitorService ne lit pas LiftRate)",
                    "LiftPatience": "patience aux remontées : satisfaction seulement",
                    "CounterPatience": "patience au guichet : utile seulement si le guichet sature",
                    "BarShare": "lu seulement avec la règle d'arbre TerraceService",
                    "GroomerSpeedMps": "dameuse : neige seulement", "GroomerWear": "dameuse : neige seulement",
                    "GroomerBoardSeconds": "dameuse : confort"}.get(ln["effect"], "")
            elig = "oui"
            if kind == "Chair" and ln["id"] == "Sections" and i == 2:
                eff["ChairOpen"] = 1
            add(f"{k}#{i + 1}", kind, ln["steps"][i], eff, req, elig, note)
    for lv in spec["levels"]:
        if kind in ("Rental", "Cafe"):
            continue  # achetés par les plaques du Réveil
        need, lvl = lv["stepsRequired"], lv["level"]
        if kind == "Counter":
            req = (lambda n, l: (lambda s: s["bar"]("Counter") >= n and s["lvl"]("Counter") == l - 1))(need, lvl)
        else:
            req = (lambda n, l: (lambda s: s["bar"]("TBar") >= n and s["lvl"]("TBar") == l - 1))(need, lvl)
        eff = {"Level": 1}
        if "CounterSpeed+0.05" in lv["effect"]:
            eff["CounterLevelSpeed"] = 0.05
        add(f"{kind}/Level{lvl}", kind, lv["price"], eff, req, "oui", lv["effect"])

for post, st in STAFF.items():
    hired = post == "Tickets"
    if not hired:
        unlock = {"Rental": lambda s: True, "Bar": lambda s: True}[post]
        add(f"Staff/{post}/Hire", "Staff", st["HireCost"], {"Hire": post}, unlock, "oui",
            "embauche : AUCUN effet sur la recette (offres OfferPrice non branchées)")
    for trait, field in (("Speed", "SpeedSteps"), ("Kindness", "KindnessSteps"), ("Extra", "ExtraSteps")):
        start = 1 if (hired and trait == "Extra") else 0
        for i in range(start, len(st[field])):
            eff = {f"Staff{trait}": post}
            req = (lambda p: (lambda s: s["n"].get(f"Staff/{p}/Hire", 1 if p == "Tickets" else 0) >= 1))(post)
            note = "" if post == "Tickets" and trait in ("Speed", "Extra") else (
                "patience au guichet" if post == "Tickets" else "AUCUN effet sur la recette")
            add(f"Staff/{post}/{trait}#{i + 1}", "Staff", st[field][i], eff, req, "oui", note)

for kind, sp in P["SmallSpots"].items():
    add(f"Build/{kind}", "SmallSpot", sp["Cost"], {"SmallSpot": (sp["SharePoints"], sp["PriceCents"])}, None,
        "oui (unique par genre ; démolition = retrait)", "petit endroit, un par genre")

add("Build/Slope2", "Slope", 8000, {"Attract": HYP["slope2"]}, lambda s: s["chair"], "non (construction libre)",
    "2e piste d'une autre couleur (construction)")
add("Build/Slope3", "Slope", 8000, {"Attract": HYP["slope3"]}, lambda s: s["chair"], "non (construction libre)",
    "3e piste (construction)")

# V1 (EconomyAlpha.V1)
alpha = read("EconomyAlpha.luau")
v1 = alpha[alpha.index("V1 = {"):]


def v1_steps(name):
    blk = v1[v1.index(f"\t\t{name} = {{"):]
    blk = blk[:blk.index("\n\t\t},")]
    steps = re.findall(r'Plate = "(\w+)",\s*Price = ([\d_]+)(?:,\s*StudentsPerMin = (\d+),\s*StudentShare = ([\d.]+),\s*'
                       r'LessonCents = ([\d_]+))?', blk)
    unlock = int(num(re.search(r"UnlockSkiers = ([\d_]+)", blk).group(1)))
    return steps, unlock, blk


V1_REQ = {"School": lambda s: True, "AltBar": lambda s: s["chair"], "Treehouse": lambda s: s["n"].get("V1/School3", 0),
          "Hotel": lambda s: s["t"] >= 40 * 60, "SchoolL2": lambda s: s["n"].get("V1/Hotel3", 0),
          "HotelL2": lambda s: s["n"].get("V1/SchoolL2_2", 0)}
for name in ("School", "AltBar", "Treehouse", "Hotel", "SchoolL2", "HotelL2"):
    steps, unlock, blk = v1_steps(name)
    for j, (plate, price, spm, share, lesson) in enumerate(steps):
        eff = {}
        if spm:
            eff["School"] = (num(spm), num(share), num(lesson))
        if name == "AltBar" and j == len(steps) - 1:
            eff["AltBar"] = 1
        if name in ("Hotel", "HotelL2") and j == len(steps) - 1:
            rooms = num(re.search(r"Rooms = (\d+)", blk).group(1))
            night = num(re.search(r"NightCents = ([\d_]+)", blk).group(1))
            occ = num(re.search(r"Occupancy = ([\d.]+)", blk).group(1))
            arr = num(re.search(r"ArrivalsBonus = ([\d.]+)", blk).group(1))
            eff["Hotel"] = (rooms * occ * night / 20.0, arr)
        prevreq = V1_REQ[name]
        req = (lambda u, pr, prev: (lambda s: s["clients"] >= u and pr(s) and (prev is None or s["n"].get(prev, 0))))(
            unlock, prevreq, f"V1/{steps[j - 1][0]}" if j else None)
        note = {"Treehouse": "AUCUN revenu (D9)"}.get(name, "")
        add(f"V1/{plate}", "V1", num(price), eff, req, "oui", note + (f" ; {unlock} clients" if unlock else ""))

# Village (EconomyVillage)
vil = read("EconomyVillage.luau")
plates = re.findall(r'^\s*plate\("(\w+)", "(\w+)", (\d), (\d), ([\d_]+), "(\w+)", \{(.*)\}\),', vil, re.M)
for idx, (pid, bld, step, steps, price, _xp, effs) in enumerate(plates):
    eff = {}
    m = re.search(r"arrivalsPct = ([\d.]+)", effs)
    if m:
        eff["VillagePct"] = num(m.group(1))
    m = re.search(r"shop = shop\((\d+), (\d+)\)", effs)
    if m:
        eff["Shop"] = (bld, num(m.group(1)), num(m.group(2)))
    req = (lambda i: (lambda s: s["clients"] >= 1000 and s["vil_next"] >= i - 2))(idx)  # 3 offres ouvertes, dans l'ordre
    add(f"Village/{pid}", "Village", num(price), eff, req, "oui",
        "beauté seulement" if not eff and "beauty" in effs else "")
levels = re.findall(r'level\("(\w+)", "(\w+)", (\d), (\d), (\d), ([\d_]+), ([\d_]+), (\d+), (\d+)\)', vil)
for lid, bld, lv, step, steps, price, unlock, share, pc in levels:
    half = int(steps) == 2 and int(step) == 1
    req = (lambda u, b: (lambda s: s["clients"] >= u and s["shop_built"](b)))(num(unlock), bld)
    add(f"VillageLevel/{lid}", "VillageLevel", num(price), {"ShopLevel": (bld, num(share), num(pc), half)}, req, "oui",
        f"{int(num(unlock))} clients")
lots = re.findall(r'lot\("(Lot\d)", "([^"]+)", ([\d_]+), ([\d.]+)\)', vil)
for i, (lid, _name, price, pct) in enumerate(lots):
    req = (lambda i: (lambda s: s["vil_done"] and s["n"].get(f"Village/Lot{i}", 1 if i == 0 else 0)))(i)
    add(f"Village/{lid}", "VillageLot", num(price), {"VillagePct": num(pct)}, req, "oui", "après le village complet")

# Grand chalet (EconomySummit)
summ = read("EconomySummit.luau")
for bid, price, reqs, perk in re.findall(
        r'\{ id = "(\w+)", price = ([\d_]+), spine = \w+, requires = \{([^}]*)\}(?:, perk = "(\w+)")? \}', summ):
    rq = re.findall(r'"(\w+)"', reqs)
    req = (lambda rq: (lambda s: s["chair"] and s["t"] >= s["chair_t"] + 120 and all(s["n"].get(f"GC/{r}") for r in rq)))(rq)
    eff = {"Vip": 1} if perk == "Vip" else {}
    add(f"GC/{bid}", "GrandChalet", num(price), eff, req, "oui",
        {"Spawn": "réapparition", "Spyglass": "longue-vue", "Party": "Fête (réputation)", "Complete": "chalet complet",
         "Vip": "hôte VIP : 1 min de recette / 40 min"}.get(perk, "aucun effet de recette"))

# Après-chalet (EconomyAfterChalet) : aucun effet de recette (couche EconomyRenown éteinte)
ac = read("EconomyAfterChalet.luau")
for chalet in ("Refuge", "Lake"):
    blk = ac[ac.index(f"\t\t{chalet} = {{"):]
    pieces = [num(x) for x in re.search(r"pieces = \{([^}]*)\}", blk).group(1).split(",")]
    for side in ("exterior", "interior"):
        lst = [num(x) for x in re.search(side + r" = \{([^}]*)\}", blk).group(1).split(",")]
        for j, pr in enumerate(lst[1:], 2):
            add(f"AC/{chalet}/{side}{j}", "AfterChalet", pr, {},
                (lambda c: (lambda s: s["ac_done"](c)))(chalet), "à trancher (style, cosmétique)", "style")
    for j, pr in enumerate(pieces, 1):
        prev = f"AC/{chalet}/piece{j - 1}" if j > 1 else None
        first = (lambda s: s["n"].get("GC/Suite")) if chalet == "Refuge" else (lambda s: s["ac_done"]("Refuge"))
        req = (lambda prev, first: (lambda s: (s["n"].get(prev) if prev else first(s))))(prev, first)
        add(f"AC/{chalet}/piece{j}", "AfterChalet", pr, {}, req, "oui", "aucun effet de recette (prix PROVISOIRES)")

# Apparences (LOOK_TARGETS, version 2 puis 3)
prog = read("EconomyProgression.luau")
v3f = int(re.search(r"local LOOK_V3_FACTOR = (\d+)", prog).group(1))
for lid, scope, v2, v3 in re.findall(r'look\("(\w+)", "(\w+)", (\d+)(?:, (?:nil|\{[^}]*\}))?(?:, (\d+))?\)', prog):
    v2 = num(v2)
    v3 = num(v3) if v3 else v2 * v3f
    add(f"Look/{lid}#2", "Look", v2, {"Beauty": 1}, None, "oui (si le modèle est branché)", "beauté")
    add(f"Look/{lid}#3", "Look", v3, {"Beauty": 1}, (lambda k: (lambda s: s["n"].get(k)))(f"Look/{lid}#2"),
        "oui (si le modèle est branché)", "beauté")

BY_KEY = {it["key"]: it for it in items}


# --- Modèle de recette ----------------------------------------------------------------------------------------------
def prod_line(n, k):
    kind, lid = k.split("/")
    ln = line(kind, lid)
    v = 1.0
    for i in range(min(n.get(k, 0), len(ln["steps"]))):
        v *= 1 + ln["perStep"][i]
    return v


def sum_line(n, k):
    kind, lid = k.split("/")
    ln = line(kind, lid)
    return sum(ln["perStep"][i] for i in range(min(n.get(k, 0), len(ln["steps"]))))


def state_counts(owned):
    """n : nombre de pastilles par ligne (Réveil compris) et drapeaux d'objets uniques."""
    n = dict(pre)
    for key in owned:
        if "#" in key and key.split("#")[0].count("/") == 1 and key.split("/")[0] in UP:
            base = key.split("#")[0]
            n[base] = n.get(base, 0) + 1
        elif key.startswith("Staff/"):
            base = key.split("#")[0]
            n[base] = n.get(base, 0) + 1
        n[key] = 1
    return n


def revenue(owned, t_s=1e9):
    """Recette de BASE par minute (EUR stockés), décomposée."""
    # Parcours TRIÉ (déterministe, comme le simulateur de l'économie) : les plaques de commerce d'un même bâtiment
    # s'écrasent, le résultat dépendait de l'ordre d'itération du set `owned` (signalé au lot 0 bis, 13/12).
    ordered = sorted(owned)
    n = state_counts(ordered)
    chair = n.get("Chair/Sections", 0) >= 3
    arr_up = prod_line(n, "WelcomeSign/Ads") * prod_line(n, "WelcomeSign/Transport") * prod_line(n, "WelcomeSign/Partners")
    attract = HYP["attract_carnet"] + (HYP["chair_attract"] if chair else 0)
    attract += HYP["slope2"] if "Build/Slope2" in owned else 0
    attract += HYP["slope3"] if "Build/Slope3" in owned else 0
    vil_pct = sum(BY_KEY[k]["eff"].get("VillagePct", 0) for k in ordered if k.startswith("Village/"))
    hotel_arr = 1.0
    nights = 0.0
    for k in ordered:
        h = BY_KEY[k]["eff"].get("Hotel")
        if h:
            nights += h[0]
            hotel_arr *= 1 + h[1]
    A = 1.5 * arr_up * attract * (1 + vil_pct / 100) * hotel_arr * HYP["night"]
    # Léa + renfort du Réveil (SecondCounter = Extra n° 1) = 2 au carnet ; Extra n° 2 et 3 achetés après.
    staff = 2 + n.get("Staff/Tickets/Extra", 0)
    lvl_speed = 1.0
    for k in ("Counter/Level3", "Counter/Level4"):
        if k in owned:
            lvl_speed *= 1.05
    C = 15 * staff * prod_line(n, "Counter/Equipment") * lvl_speed * (1 + 0.25 * n.get("Staff/Tickets/Speed", 0))
    S = min(A, C)
    pas = 800 if chair else 500
    rental = 400 + sum_line(n, "Rental/NewSkis") + sum_line(n, "Rental/Gear")
    T = pas + 0.5 * rental
    common = sum_line(n, "SmallSpots/Common")
    small = 0.0
    for kind, sp in P["SmallSpots"].items():
        if f"Build/{kind}" in owned:
            small += min(100, sp["SharePoints"] + common) / 100 * sp["PriceCents"]
    shops = {}
    for k in ordered:
        e = BY_KEY[k]["eff"]
        if "Shop" in e:
            b, sh, pc = e["Shop"]
            shops[b] = (sh, pc)
    for k in [it["key"] for it in items if it["key"] in owned]:  # niveaux dans l'ordre de la Config : remplacent
        e = BY_KEY[k]["eff"]
        if "ShopLevel" in e:
            b, sh, pc, half = e["ShopLevel"]
            old = shops.get(b, (0, 0))
            new = (sh, pc)
            if half and f"VillageLevel/{k.split('/')[1][:-1]}b" not in owned:
                v = (old[0] * old[1] + new[0] * new[1]) / 2
                shops[b] = (100, v / 100)
            elif not (half and f"VillageLevel/{k.split('/')[1][:-1]}b" in owned):
                shops[b] = new
    shop_val = sum(sh / 100 * pc for sh, pc in shops.values())
    school = (0.0, 0.0, 0.0)
    for k in ("V1/School1", "V1/School2", "V1/School3", "V1/SchoolL2_1", "V1/SchoolL2_2"):
        if k in owned:
            school = BY_KEY[k]["eff"]["School"]
    students = min(school[0], school[1] * S)
    lessons = students * school[2]
    altbar = HYP["altbar_skiers"] * 0.25 * 450 if (chair and "V1/AltBar2" in owned) else 0.0
    vip = 1.0 + (1 / 40 if "GC/Suite" in owned else 0)
    looks = sum(1 for k in ordered if k.startswith("Look/"))
    beauty = 1 + 0.038 * looks / max(1, sum(1 for it in items if it["fam"] == "Look"))
    clients = (0.4 * T * A + S * (0.6 * T + small + shop_val) + lessons + HYP["cafe_per_min"] + altbar) * vip * beauty
    # €/min montrés au joueur, en BASE : recette client x SpendFactor (2) + nuits d'hôtel (hors SpendFactor, ItemsFactor).
    total = clients * HYP["stars"] * 2.0 + nights
    return dict(total=total, clients=clients, A=A, C=C, S=S, T=T, small=small, shops=shop_val, lessons=lessons,
                nights=nights, attract=attract, vil_pct=vil_pct, arr_up=arr_up)


R0 = revenue(set())["total"]


# --- Achats dans l'ordre jouable ----------------------------------------------------------------------------------------
def simulate(order_key, eligible_only=False, horizon=8 * 3600):
    owned, log = set(), []
    t, wallet, clients = 0.0, 0.0, 0.0
    chair_t = 1e18
    todo = [it for it in items if not (eligible_only and not it["elig"].startswith("oui"))]
    while t < horizon and todo:
        rv = revenue(owned)
        n = state_counts(owned)
        vil_plates = [k for k in owned if k.startswith("Village/") and not k.startswith("Village/Lot")]
        s = dict(n=n, t=t, clients=clients, chair=n.get("Chair/Sections", 0) >= 3, chair_t=chair_t,
                 bar=lambda kind: sum(n.get(f"{kind}/{ln['id']}", 0) for ln in UP[kind]["lines"] if ln["countsForLevel"]),
                 lvl=lambda kind: 1 + sum(1 for k in owned if k.startswith(f"{kind}/Level")),
                 vil_next=len(vil_plates), vil_done=len(vil_plates) == len(plates),
                 shop_built=lambda b: any(BY_KEY[k]["eff"].get("Shop", (None,))[0] == b for k in owned),
                 ac_done=lambda c: all(k in owned for k in BY_KEY if k.startswith(f"AC/{c}/piece")))
        cands = [it for it in todo if it["req"](s)]
        if cands:
            best = min(cands, key=order_key(rv, owned))
            if wallet >= best["price"]:
                wallet -= best["price"]
                owned.add(best["key"])
                todo.remove(best)
                if best["key"] == "Chair/Sections#3":
                    chair_t = t
                after = revenue(owned)["total"]
                log.append((t, best["key"], best["price"], rv["total"], after))
                continue
        wallet += rv["total"] / 60.0 * 5
        clients += rv["A"] / 60.0 * 5
        t += 5
    return owned, log, clients


def cheapest(_rv, _owned):
    return lambda it: (it["price"], it["key"])


def best_ratio(rv, owned):
    def k(it):
        gain = revenue(owned | {it["key"]})["total"] / rv["total"]
        return (-(gain - 1) / it["price"], it["price"], it["key"])
    return k


def fmt(x):
    for b, s in ((1e12, "Bn"), (1e9, "Md"), (1e6, "M"), (1e3, "k")):
        if abs(x) >= b:
            return f"{x / b:.3g} {s}"
    return f"{x:.0f}"


def hms(t):
    t = int(t)
    return f"{t // 3600}:{t % 3600 // 60:02d}:{t % 60:02d}"


def main():
    full = revenue({it["key"] for it in items})
    print(f"Base au carnet (modèle) : {fmt(R0)} EUR/min = {R0 / 60:.0f} EUR/s (SpendFactor 2 compris)")
    print(f"  A={revenue(set())['A']:.1f}/min C={revenue(set())['C']:.1f}/min T={revenue(set())['T']:.0f}")
    print(f"Tout acheté : {fmt(full['total'])} EUR/min = {full['total'] / 60:.0f} EUR/s ; facteur x{full['total'] / R0:.1f}")
    print(f"  A={full['A']:.1f} C={full['C']:.1f} S={full['S']:.1f} T={full['T']:.0f} petits={full['small']:.0f} "
          f"commerces={full['shops']:.0f} cours={fmt(full['lessons'])} nuits={fmt(full['nights'])} attract={full['attract']:.2f}"
          f" village={full['vil_pct']:.1f} % pastilles d'arrivée x{full['arr_up']:.2f}")
    marg = {}
    for name, ok in (("moins cher d'abord", cheapest), ("meilleur rendement d'abord", best_ratio)):
        owned, log, clients = simulate(ok)
        print(f"\n=== Ordre « {name} » (prix ACTUELS, SpendFactor 2, temps du jeu actuel) : {len(log)} achats en "
              f"{hms(log[-1][0]) if log else '-'} ; clients {clients:.0f}")
        marks = [10, 21, 45, 85, 120, 150, 200, 219, 250, 300, 350, 400, len(log)]
        for m in marks:
            if m <= len(log):
                t, key, price, before, after = log[m - 1]
                print(f"  après {m:4d} achats ({hms(t)}) : base x{after / R0:6.2f}  ({key})")
        tot = log[-1][4] / R0 if log else 1
        for frac in (0.5, 0.8, 0.9, 0.95, 0.99):
            target = math.exp(math.log(tot) * frac)
            i = next(i for i, x in enumerate(log) if x[4] / R0 >= target)
            print(f"  {frac:.0%} de la croissance (en log, x{target:.2f}) après {i + 1} achats ({hms(log[i][0])})")
        moved = sum(1 for x in log if x[4] / x[3] > 1.0005)
        print(f"  achats qui bougent la base (> +0,05 %) : {moved} sur {len(log)}")
        if name.startswith("moins"):
            marg = {key: after / before for _t, key, _p, before, after in log}
        if VERBOSE:
            for t, key, price, before, after in log:
                print(f"    {hms(t)} {key:32s} {fmt(price):>8s} x{after / before:.4f} -> x{after / R0:.2f}")
    fams = {}
    for it in items:
        fams.setdefault(it["fam"], []).append(it)
    print("\nFamilles (ordre « moins cher d'abord ») : achats, somme des prix, croissance de base marginale (produit),"
          " achats sans effet, plus gros gain")
    for f, lst in fams.items():
        g = [marg.get(it["key"], 1.0) for it in lst]
        prod = math.prod(g)
        zero = sum(1 for x in g if x <= 1.0005)
        print(f"  {f:13s} {len(lst):4d} achats  {fmt(sum(it['price'] for it in lst)):>8s}  x{prod:7.3f}  sans effet "
              f"{zero:3d}  max x{max(g):.3f}")
    print(f"  TOTAL         {len(items):4d} achats  {fmt(sum(it['price'] for it in items)):>8s}  x{math.prod(marg.values()):.2f}")
    print("\nPlus gros gains marginaux (ordre « moins cher d'abord ») :")
    for key, g in sorted(marg.items(), key=lambda kv: -kv[1])[:30]:
        print(f"  {key:30s} {fmt(BY_KEY[key]['price']):>8s} x{g:.3f}")
    if "--dump" in sys.argv:
        for it in items:
            print("|".join([it["fam"], it["key"], str(it["price"]), ";".join(f"{a}={b}" for a, b in it["eff"].items()),
                            f"{marg.get(it['key'], 1.0):.4f}", it["elig"], it["note"]]))


if __name__ == "__main__":
    main()
