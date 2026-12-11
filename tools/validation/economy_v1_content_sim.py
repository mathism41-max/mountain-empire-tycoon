"""Contenu de la V1 (alpha) : 3e piste, école de ski, cabane dans les arbres, bar d'altitude, hôtel, puis agrandissements
(école niv. 2, aile des suites de l'hôtel), et gains hors ligne. Simulation AVANT (Config actuelle, DEC-064 appliquée)
/ APRÈS (Config + contenu V1 proposé).

Propriétaire : game-economy-designer. Référence : docs/design/CONTENU_V1.md (v0.2 : + §3.10 Guide des Neiges).
Usage : py -I -X utf8 tools/validation/economy_v1_content_sim.py [-v] [--ecole-fin]
  --ecole-fin : variante « l'école ne sert qu'à sa dernière étape » (règle par défaut de DEC-060), pour comparer.
Python 3 standard, sans dépendance, déterministe. Lit src/shared/Config/EconomyProgression.luau (lecture seule) par
economy_upgrades_sim (qui réutilise economy_progression_check, village, grand chalet, apparence, arbre). Aucun de
ces scripts n'est modifié.

Modèle (hypothèses écrites, ce n'est PAS un miroir du serveur ; même méthode que economy_upgrades_sim) :
- Recettes : courbe centrale 393 € x (t / 25) ^ 0,9 par minute après 25 min (scénarios de skilltree_xp_sim).
- Porte-monnaie séparés, comme les simulations validées : apparence 10 %, grand chalet 30 %, village 30 % (inchangés,
  donc leurs temps ne bougent pas) ; NOUVEAU : contenu V1, V1_SHARE des recettes SEULEMENT pendant qu'une plaque V1
  est ouverte (débloquée et pas encore achetée). Le reste va aux améliorations (la moins chère d'abord).
- Le contenu V1 se construit par plaques (DEC-060) : une plaque par étape, dans l'ordre du bâtiment ; le joueur
  achète la plaque ouverte la moins chère. Bar et hôtel ne rapportent qu'à leur DERNIÈRE étape (règle par défaut) ;
  l'école sert dès l'étape 1 (son tapis), sauf avec --ecole-fin.
- Puissance (« recette possible ») = clients servis x dépense, calée sur la courbe à 25 min (economy_upgrades_sim).
  Ajouts V1 :
  * 3e piste : arrivées x (1 + 0,15 / 1,85) (attractivité codée : +0,15 sur ≈ 1,85 avec 2 pistes et le télésiège) ;
  * école : ses élèves skient sur le terrain des débutants avec son propre tapis (pas sur le téléski ni le
    télésiège) : élèves = min(capacité du tapis, part x arrivées) ; ils paient le cours EN PLUS de la dépense
    habituelle ; ils passent au guichet comme tout le monde ;
  * bar d'altitude : une part des skieurs du télésiège y achète une boisson chaude ;
  * hôtel : chambres x occupation x prix, payés à l'aube de chaque jour de jeu (20 min) ; ses clients skient aussi
    (+ arrivées).
- Cabane : AUCUN revenu (D9 : avantages modestes, rien d'économique).
- Primes, boosts, cadeaux du jour, remises de l'arbre : non comptés (prudent), comme les autres simulations.
- Gains hors ligne : formule de DEC-029 point 5, plafond d'absence du grand chalet (GRAND_CHALET.md, 2 h -> 2 h 30).

- Guide des Neiges (v0.2, §3.10) : la note dépend de grandeurs du serveur (neige, attente, beauté...) que ce modèle
  ne simule pas ; on prend donc des TRAJECTOIRES DE NOTE écrites (GUIDE_PROFILES, hypothèses) et on vérifie : date
  d'ouverture de l'hôtel (6 000e client ET 3 flocons), primes (minutes de recettes), effets (attractivité, occupation
  de l'hôtel selon les flocons) qui ne doivent pas faire s'emballer la station.

Contrôles : voir CHECKS en fin de main() (ratios de la courbe, rythme, temps validés inchangés, rentabilité, part du
contenu V1, hors ligne, primes, sauvegarde).
"""

from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_upgrades_sim as U  # noqa: E402

SIM, VS, GC = U.SIM, U.VS, U.GC
VERBOSE = "-v" in sys.argv
CHECK_MIN = [25, 40, 60, 90, 120, 150, 180, 240, 300, 360, 420, 480, 600]
DAY_MIN = 20.0  # jour de jeu : 15 min de jour + 5 min de nuit (Config/EconomyAlpha.DayCycle, codé)

# ---------------------------------------------------------------------------
# 1. Contenu V1 proposé (centimes). Ordre = index sauvegardé (bit) : ne jamais réordonner une fois codé.
# (id, bâtiment, étape, nb d'étapes du bloc, nom, prix, déblocage)
# déblocage : ("clients", n) = n-ième client accueilli (stats.skiersWelcomed) ; ("after", id) = après une plaque.
# ---------------------------------------------------------------------------
V1_SHARE = 0.20
PLATES = [
    ("School1", "Ecole", 1, 3, "École : terrain des débutants et tapis", 150_000, ("clients", 1_500)),
    ("School2", "Ecole", 2, 3, "École : chalet de l'école", 250_000, ("after", "School1")),
    ("School3", "Ecole", 3, 3, "École : enseigne, moniteurs, 1er cours", 350_000, ("after", "School2")),
    ("Tree1", "Cabane", 1, 2, "Cabane : plateforme et échelle", 200_000, ("after", "School3")),
    ("Tree2", "Cabane", 2, 2, "Cabane : cabane, toit et lanterne", 300_000, ("after", "Tree1")),
    ("Bar1", "Bar", 1, 2, "Bar d'altitude : terrasse et comptoir", 120_000, ("clients", 4_000)),
    ("Bar2", "Bar", 2, 2, "Bar d'altitude : chalet, poêle, ouverture", 180_000, ("after", "Bar1")),
    ("Hotel1", "Hotel", 1, 3, "Hôtel : fondations et rez", 350_000, ("clients", 6_000)),
    ("Hotel2", "Hotel", 2, 3, "Hôtel : étages et balcons", 500_000, ("after", "Hotel1")),
    ("Hotel3", "Hotel", 3, 3, "Hôtel : toit, enseigne, 1re nuit", 700_000, ("after", "Hotel2")),
    # 2026-12-11 (CARTE_6_HEURES, accord du créateur) : École niv. 2 au 20 000e client (30 000e avant).
    ("School4", "Ecole2", 1, 2, "École niv. 2 : 2e tapis et jardin des neiges", 1_000_000, ("niv2", (20_000, "Hotel3"))),
    ("School5", "Ecole2", 2, 2, "École niv. 2 : club des moniteurs", 1_400_000, ("after", "School4")),
    ("Hotel4", "Hotel2", 1, 2, "Hôtel niv. 2 : aile des suites", 2_400_000, ("niv2", (40_000, "School5"))),
    ("Hotel5", "Hotel2", 2, 2, "Hôtel niv. 2 : spa et salon panoramique", 3_200_000, ("after", "Hotel4")),
]
IDS = [p[0] for p in PLATES]
P = {p[0]: p for p in PLATES}

# Effets (école : par étape possédée ; bar et hôtel : à la dernière étape de leur bloc)
THIRD_SLOPE_AT_MIN = 30  # 3e piste tracée vers 30 min (télésiège réparé à 26 min ; tracé ≈ 80 €, déjà codé)
THIRD_SLOPE_ARR = 0.15 / 1.85
# École : (capacité du tapis en élèves/min, part max des arrivées, prix du cours en €), par plaque possédée.
# SCHOOL_STEP_EFFECTS = True : le tapis sert dès l'étape 1 (point à trancher n° 1) ; False : rien avant l'étape 3.
SCHOOL_STEP_EFFECTS = "--ecole-fin" not in sys.argv
SCHOOL_STEPS = {
    "School1": (8.0, 0.10, 0.0),
    "School2": (14.0, 0.15, 0.0),
    "School3": (18.0, 0.20, 6.50),
    # 2026-12-09 (v0.3) : 27 -> 20 et 36 -> 22 élèves/min, cours de l'étape 2 12 -> 12,50 €. Depuis Léa x2 (a3084b0),
    # le guichet ne bride plus les élèves (+655 €/min au lieu de +262) : 1,242 x la courbe à 6 h 17, contrôles 1
    # « ne s'emballe pas » et G4 en échec. Les 12,50 € tiennent « 10 h >= 0,95 » de economy_village_levels_sim.
    # 2026-12-11 : École niv. 2 avancée au 20 000e client (CARTE_6_HEURES, accord du créateur). Sans autre changement :
    # 1,163 x la courbe à 5 h 12 (contrôles 1 et G4 en échec). Élèves 20 -> 19 et 22 -> 20 par minute, parts 0,22 -> 0,21
    # et 0,25 -> 0,23, cours de l'étape 1 10 -> 9 € : max 1,146 à 5 h 12. (Le tapis est toujours plein : la part ne
    # bride jamais ; seuls la capacité et le prix du cours comptent.)
    "School4": (19.0, 0.21, 9.00),
    "School5": (20.0, 0.23, 12.50),
}
BAR_SHARE, BAR_PRICE = 0.25, 4.50  # part des skieurs du télésiège qui s'arrêtent ; vin chaud ou soupe
HOTEL = {  # bloc terminé -> (chambres en plus, prix de la nuit en €, arrivées en plus)
    "Hotel3": (24, 135.00, 0.04),
    # 2026-12-11 : suite 450 -> 540 € la nuit. Compense, après 6 h 30 seulement, l'école niv. 2 réduite : sans cela,
    # « 10 h >= 0,95 » de economy_village_levels_sim tombe à 0,949 (l'école et l'hôtel niv. 2 portent la fin).
    "Hotel5": (20, 540.00, 0.03),
}
HOTEL_OCC = 0.85  # occupation à 3 flocons (valeur validée DEC-066) ; v0.2 : varie avec les flocons (GUIDE ci-dessous)

# ---------------------------------------------------------------------------
# 1 bis. Guide des Neiges (CONTENU_V1 §3.10, version simple). Minutes de jeu ; centimes.
# ---------------------------------------------------------------------------
GUIDE_FIRST_START = 12.5 + 18.0  # 1re visite : 18 min de station ouverte après le 100e client (12:30) -> 30:30
GUIDE_VISIT = 3.0  # la visite dure 3 min ; la note tombe à la fin
GUIDE_PERIOD = 25.0  # prochaine visite 25 ± 5 min (station ouverte) après la fin de la précédente
GUIDE_CATCHUP = (5.0, 10.0)  # rattrapage : prochaine visite dans 5 à 10 min (mission 4.2 ou hôtel bloqué)
GUIDE_THRESHOLDS = (40, 60, 75, 90)  # note /100 -> flocons : < 40 : 1 ; < 60 : 2 ; < 75 : 3 ; < 90 : 4 ; sinon 5
GUIDE_PRIMES = {2: 150_000, 3: 200_000, 4: 300_000, 5: 450_000}  # une fois par niveau atteint pour la 1re fois
GUIDE_ATTR = 0.05  # + d'attractivité par flocon au-delà de 2 (note EN COURS) : 3 -> +0,05 ; 5 -> +0,15
GUIDE_OCC = (0.05, 0.75, 0.85)  # hôtel : occupation = 0,85 + 0,05 x (flocons - 3), bornée 0,75..0,85 (jamais plus :
# essai du 2026-12-08 à 0,95 au plafond -> 1,153 x la courbe à 4 h 14, contrôle G4 en échec ; à 0,90 -> 1,150, échec)
CH4_MISSION_42_OPEN = 41.0  # mission 4.2 ouverte (fin du chapitre 3 ≈ 36 min + mission 4.1 ≈ 5 min), hypothèse
# Trajectoires de note (HYPOTHÈSES : minute où la note tombe, flocons). La note monte d'au plus 1 flocon par visite.
#  soigneux  : dame chaque nuit, décore les 3 lieux, suit l'histoire (rattrapage de la mission 4.2) ;
#  central   : idem, mais 5 flocons seulement 2 visites après le bar d'altitude ;
#  negligent : ne dame jamais, peu de décor, ignore l'histoire (pas de rattrapage 4.2) ; 3 flocons grâce à l'école.
GUIDE_PROFILES = {
    "soigneux": [(33.5, 1), (51.5, 2), (79.5, 3), (107.5, 4), (135.5, 5)],
    "central": [(33.5, 1), (51.5, 2), (79.5, 3), (107.5, 4), (135.5, 4), (163.5, 5)],
    "negligent": [(33.5, 1), (61.5, 2), (89.5, 2), (117.5, 3), (145.5, 3), (173.5, 3)],
}


def flakes_at(profile, minute):
    f = 0
    for m, v in GUIDE_PROFILES[profile]:
        if m <= minute:
            f = v
    return f


def flake_time(profile, level):
    return next((m for m, v in GUIDE_PROFILES[profile] if v >= level), None)


def hotel_occ(flakes):
    if flakes is None:
        return HOTEL_OCC
    per, lo, hi = GUIDE_OCC
    return min(hi, max(lo, HOTEL_OCC + per * (flakes - 3)))

# Primes d'objectif V1 (centimes) et moment visé (min) : contrôle « 1 à 3 min de recettes »
PRIMES = [
    ("Trace une 3e piste depuis le télésiège", 80_000, 30),
    ("Ouvre ton école de ski", 250_000, None),
    ("Ouvre le bar d'altitude", 140_000, None),
    ("Ouvre ton hôtel", 600_000, None),
]

# Gains hors ligne (DEC-029 point 5 ; GRAND_CHALET.md : +30 min avec la baie)
OFF_RATE, OFF_PER_ROLE, OFF_MAX_RATE = 0.15, 0.05, 0.25
OFF_MAX_S, OFF_CHALET_EXTRA_S, OFF_MIN_S = 2 * 3600, 30 * 60, 5 * 60
REF_GUARD_NOW = 200_000  # Limits.MaxOfflineRefCents (2 000 €/min)
REF_GUARD_PROPOSED = 1_500_000  # 15 000 €/min

# Sauvegarde : un entier « v1 » (bits 0-13 plaques, 14 école site B, 15 hôtel site B, 16-17 bar site, 18-19 cabane
# site, 20 cabane : point d'apparition choisi) + offlineRefCents (entier) ; rangement de la cabane : déjà au schéma.
SAVE_NOW_WORST = 19_926  # SaveV8.spec, DEC-065
SAVE_BUDGET = 24_576


def config_mismatches():
    """K1 (2026-12-11) : Config/EconomyAlpha.V1 (lecture seule) = proposition simulée ici. Liste des écarts."""
    import re
    path = os.path.join(os.path.dirname(os.path.dirname(HERE)), "src", "shared", "Config", "EconomyAlpha.luau")
    with open(path, encoding="utf-8") as f:
        src = f.read()
    v1 = src[src.index("\tV1 = {"):]

    def block(name):
        m = re.search(r"\n\t\t" + name + r" = \{(.*?)\n\t\t\},", v1, re.S)
        assert m, f"bloc V1.{name} introuvable dans EconomyAlpha.luau"
        return m.group(1)

    def num(txt, key):
        m = re.search(r"\b" + key + r" = ([\d_.]+)", txt)
        return None if m is None else float(m.group(1).replace("_", ""))

    def steps(txt):
        return re.findall(r"\{\s*Plate = \"(\w+)\",\s*Price = ([\d_]+),?(?:\s*StudentsPerMin = ([\d.]+),\s*StudentShare = "
                          r"([\d.]+),\s*LessonCents = ([\d_]+),?)?\s*\}", txt)

    bad = []
    for name, pids in (("School", ("School1", "School2", "School3")), ("SchoolL2", ("School4", "School5"))):
        txt = block(name)
        got = steps(txt)
        if len(got) != len(pids):
            bad.append(f"{name} : {len(got)} étapes")
            continue
        for (plate, price, cap, part, lesson), pid in zip(got, pids):
            want = SCHOOL_STEPS[pid]
            if int(price.replace("_", "")) != P[pid][5] or float(cap) != want[0] or float(part) != want[1] \
                    or int(lesson.replace("_", "")) != round(want[2] * 100):
                bad.append(f"{plate} ≠ {pid}")
        gate = P[pids[0]][6][1]
        want_gate = gate[0] if P[pids[0]][6][0] == "niv2" else gate
        if num(txt, "UnlockSkiers") != want_gate:
            bad.append(f"{name}.UnlockSkiers {num(txt, 'UnlockSkiers')} ≠ {want_gate}")
    for name, pids, last in (("Hotel", ("Hotel1", "Hotel2", "Hotel3"), "Hotel3"), ("HotelL2", ("Hotel4", "Hotel5"), "Hotel5")):
        txt = block(name)
        got = steps(txt)
        if [int(g[1].replace("_", "")) for g in got] != [P[p][5] for p in pids]:
            bad.append(f"{name} : prix des étapes")
        rooms, price, arr = HOTEL[last]
        if num(txt, "Rooms") != rooms or num(txt, "NightCents") != round(price * 100) or num(txt, "ArrivalsBonus") != arr:
            bad.append(f"{name} : chambres, nuit ou arrivées")
        gate = P[pids[0]][6][1]
        want_gate = gate[0] if P[pids[0]][6][0] == "niv2" else gate
        if num(txt, "UnlockSkiers") != want_gate:
            bad.append(f"{name}.UnlockSkiers {num(txt, 'UnlockSkiers')} ≠ {want_gate}")
    return bad


def mmss(t):
    return U.mmss(t)


def eur(c):
    return U.eur(c)


# ---------------------------------------------------------------------------
# 2. Déblocages : n-ième client (courbe des clients servis du scénario, comme le village).
# ---------------------------------------------------------------------------
def client_times(scn, targets):
    out = {}
    cum = 0.0
    todo = sorted(set(targets))
    for t in range(0, 14 * 3600):
        cum += VS.served(t / 60.0, scn) / 60.0
        while todo and cum >= todo[0]:
            out[todo.pop(0)] = t
        if not todo:
            break
    return out


def unlock_at(pid, owned_t, ctimes, hotel_gate=None):
    kind, val = P[pid][6]
    if kind == "clients":
        u = ctimes.get(val)
        if pid == "Hotel1" and hotel_gate is not None and u is not None:
            return max(u, hotel_gate)  # v0.2 : l'hôtel demande aussi 3 flocons du Guide
        return u
    if kind == "niv2":
        a, b = ctimes.get(val[0]), owned_t.get(val[1])
        return None if a is None or b is None else max(a, b)
    return owned_t.get(val)


# ---------------------------------------------------------------------------
# 3. Achats : améliorations (moins chère d'abord) + porte-monnaie V1 séparé.
# ---------------------------------------------------------------------------
def simulate(lines, scn_name, side, with_v1, v1_share=V1_SHARE, horizon_s=14 * 3600, hotel_gate=None):
    scn = SIM.SCENARIOS[scn_name]
    ctimes = client_times(scn, [p[6][1] for p in PLATES if p[6][0] == "clients"] + [p[6][1][0] for p in PLATES if p[6][0] == "niv2"])
    st = U.State(lines)
    wallet, wallet_v1 = 0.0, 0.0
    buys, v1_buys = [], []
    owned_t = {}
    first_unlock = min(t for t in ctimes.values()) if with_v1 else None
    active = [ln for ln in lines if ln["pads"] < len(ln["prices"])]
    up_done = None
    for t in range(U.CARNET, horizon_s):
        inc = U.income(t / 60.0, scn) * 100 / 60.0
        share = 1.0
        for a, b, s in (side["looks"], side["chalet"], side["village"]):
            if a <= t < b:
                share -= s
        v1_open = with_v1 and t >= first_unlock and any(
            pid not in owned_t and (u := unlock_at(pid, owned_t, ctimes, hotel_gate)) is not None and u <= t
            for pid in IDS)
        if v1_open:
            share -= v1_share
            wallet_v1 += inc * v1_share
            while True:
                cands = [pid for pid in IDS if pid not in owned_t
                         and (u := unlock_at(pid, owned_t, ctimes, hotel_gate)) is not None and u <= t]
                if not cands:
                    break
                pid = min(cands, key=lambda x: (P[x][5], IDS.index(x)))
                if wallet_v1 + 1e-9 < P[pid][5]:
                    break
                wallet_v1 -= P[pid][5]
                owned_t[pid] = t
                v1_buys.append((t, pid, P[pid][5]))
        elif with_v1 and wallet_v1 > 0 and len(owned_t) == len(IDS):
            wallet += wallet_v1  # reste du porte-monnaie V1 rendu aux améliorations
            wallet_v1 = 0.0
        wallet += inc * share
        if up_done is None:
            while True:
                cands = [ln for ln in active if st.ok(ln, t)]
                prio = [ln for ln in cands if ln.get("priority")]
                if prio:
                    cands = prio
                if not cands:
                    break
                best = min(cands, key=lambda ln: (ln["prices"][st.n[ln["key"]]], ln["key"]))
                p = best["prices"][st.n[best["key"]]]
                if wallet + 1e-9 < p:
                    break
                wallet -= p
                st.n[best["key"]] += 1
                buys.append((t, best["key"], st.n[best["key"]], p))
            if all(st.n[ln["key"]] >= len(ln["prices"]) for ln in active):
                up_done = t
        if up_done is not None and (not with_v1 or len(owned_t) == len(IDS)):
            break
    return buys, owned_t, v1_buys, up_done, ctimes


# ---------------------------------------------------------------------------
# 4. Puissance avec le contenu V1.
# ---------------------------------------------------------------------------
def chair_capacity(lines, n):
    L = {ln["key"]: ln for ln in lines}
    return sum(sum(L[k]["amounts"][i] for i in range(n.get(k, 0))) for k in ("Chair/Sections", "Chair/Seats") if k in L)


def v1_state(owned_t, t, third_slope=True, flakes=None):
    have = {pid for pid, tb in owned_t.items() if tb <= t}
    s = dict(arr=0.0, school=None, bar=False, rooms=0.0, nights=0.0)
    if third_slope and t >= THIRD_SLOPE_AT_MIN * 60:
        s["arr"] += THIRD_SLOPE_ARR
    if flakes is not None and flakes >= 3:
        s["arr"] += GUIDE_ATTR * (flakes - 2) / 1.85  # même conversion que la 3e piste (attractivité ≈ 1,85)
    for pid, spec in SCHOOL_STEPS.items():
        last_of_block = pid in ("School3", "School5")
        if pid in have and (SCHOOL_STEP_EFFECTS or last_of_block):
            s["school"] = spec
    if "Bar2" in have:
        s["bar"] = True
    for done, (rooms, price, arr) in HOTEL.items():
        if done in have:
            s["rooms"] += rooms
            s["nights"] += rooms * hotel_occ(flakes) * price / DAY_MIN
            s["arr"] += arr
    return s


def implied_v1(pw, a0, base, chair, s):
    arr = pw["arrivals"] * a0 * (1 + s["arr"])
    students = 0.0
    lesson = 0.0
    if s["school"]:
        cap, part, lesson = s["school"]
        students = min(cap, part * arr)
    main = min(arr - students, pw["lifts"])
    total = students + main
    served = min(total, pw["counter"])
    k = served / total if total > 0 else 0.0
    students, main = students * k, main * k
    bar = main * (chair / pw["lifts"] if pw["lifts"] > 0 else 0.0) * BAR_SHARE * BAR_PRICE if s["bar"] else 0.0
    off = sum(min(rate, served * elig) * acc * price for rate, elig, acc, price in pw["offers"])
    inc = served * (base + pw["value"]) + students * lesson + bar + s["nights"] + off
    return inc, dict(arr=arr, lifts=pw["lifts"], counter=pw["counter"], students=students, served=served,
                     bar=bar, nights=s["nights"], lessons=students * lesson)


def ratio_at(lines, buys, owned_t, side, a0, base, m, with_v1, central, guide=None):
    t = m * 60
    n = U.owned_at(lines, buys, t)
    pw = U.power(lines, n, t, side)
    fl = flakes_at(guide, m) if guide else None
    s = v1_state(owned_t, t, flakes=fl) if with_v1 else v1_state({}, t, third_slope=False)
    inc, d = implied_v1(pw, a0, base, chair_capacity(lines, n), s)
    return inc / U.income(m, central), inc, d


# ---------------------------------------------------------------------------
# 5. Programme principal.
# ---------------------------------------------------------------------------
def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    cfg = U.PC.load_config()
    lines = U.catalog_before(cfg)  # Config actuelle (DEC-064 appliquée)
    central = SIM.SCENARIOS["central"]
    side = {s: U.side_runs(s) for s in ("central", "prudent", "rapide")}
    sc = side["central"]

    # AVANT : Config actuelle, sans contenu V1 ; APRÈS : + contenu V1
    b_buys, _, _, b_done, ctimes = simulate(lines, "central", sc, with_v1=False)
    a_buys, a_owned, a_v1, a_done, _ = simulate(lines, "central", sc, with_v1=True)

    # Calage (identique à economy_upgrades_sim : arrivées v4 à 25 min, dépense de base)
    n25 = U.owned_at(lines, b_buys, 25 * 60)
    pw25 = U.power(lines, n25, 25 * 60, sc)
    a0 = 34.1 / pw25["arrivals"]
    served25 = min(pw25["arrivals"] * a0, pw25["lifts"], pw25["counter"])
    base = (U.income(25, central) - sum(min(r, served25 * e) * a * p for r, e, a, p in pw25["offers"])) / served25 \
        - pw25["value"]

    print("Contenu V1 : AVANT (Config actuelle, DEC-064 appliquée) / APRÈS (+ contenu V1 proposé)\n")
    print(f"Porte-monnaie (central) : apparence 10 % {mmss(sc['looks'][0])}-{mmss(sc['looks'][1])} ; chalet 30 % "
          f"{mmss(sc['chalet'][0])}-{mmss(sc['chalet'][1])} ; village 30 % {mmss(sc['village'][0])}-"
          f"{mmss(sc['village'][1])} ; V1 {int(V1_SHARE * 100)} % de l'ouverture de l'école à la fin du contenu V1\n")
    print("Déblocages (clients accueillis, central) : " + " ; ".join(
        f"{n} -> {mmss(t)}" for n, t in sorted(ctimes.items())))

    print("\n=== Plaques V1 (scénario central) ===")
    print(f"  {'heure':>7}  {'plaque':<44} {'prix':>13}")
    for t, pid, price in a_v1:
        print(f"  {mmss(t):>7}  {P[pid][4]:<44} {eur(price):>13}")
    total_v1 = sum(p[5] for p in PLATES)
    print(f"  total {eur(total_v1)} ; contenu V1 fini à {mmss(a_v1[-1][0]) if len(a_v1) == len(IDS) else 'jamais'}")

    # Rentabilité de chaque bâtiment (gain de recette possible à l'instant de sa dernière étape)
    print("\n=== Rentabilité (prix du bloc / recette en plus à l'ouverture, central) ===")
    paybacks = {}
    blocks = {"Ecole": "School3", "Bar": "Bar2", "Hotel": "Hotel3", "Ecole2": "School5", "Hotel2": "Hotel5"}
    for blk, last in blocks.items():
        t = a_owned[last]
        n = U.owned_at(lines, a_buys, t)
        pw = U.power(lines, n, t, sc)
        chair = chair_capacity(lines, n)
        with_ = implied_v1(pw, a0, base, chair, v1_state(a_owned, t))[0]
        without = implied_v1(pw, a0, base, chair, v1_state({k: v for k, v in a_owned.items() if v < t
                                                            and P[k][1] != blk}, t))[0]
        price = sum(p[5] for p in PLATES if p[1] == blk) / 100.0
        gain = with_ - without
        paybacks[blk] = price / gain if gain > 0 else math.inf
        print(f"  {blk:<7} ouvert à {mmss(t):>7} : {price:>10,.0f} € pour +{gain:,.0f} €/min "
              f"-> rentable en {paybacks[blk]:.0f} min".replace(",", " "))

    # Puissance
    print("\n=== Puissance : recette possible / courbe centrale ===")
    print(f"  {'t':>7} {'courbe €/min':>12} {'AVANT':>6} {'APRÈS':>6}   APRÈS : arrivées · remontées · guichet · élèves "
          f"| cours · bar · nuits (€/min)")
    ratios = {}
    for m in CHECK_MIN:
        rb, _, _ = ratio_at(lines, b_buys, {}, sc, a0, base, m, False, central)
        ra, _, d = ratio_at(lines, a_buys, a_owned, sc, a0, base, m, True, central)
        ratios[m] = (rb, ra)
        print(f"  {mmss(m * 60):>7} {U.income(m, central):>12,.0f} {rb:>6.2f} {ra:>6.2f}   "
              f"{d['arr']:5.0f} · {d['lifts']:4.0f} · {d['counter']:4.0f} · {d['students']:3.0f} | "
              f"{d['lessons']:5.0f} · {d['bar']:4.0f} · {d['nights']:4.0f}".replace(",", " "))
    max_a, max_at = 0.0, 25
    for m in range(25, 601):
        r = ratio_at(lines, a_buys, a_owned, sc, a0, base, m, True, central)[0]
        if r > max_a:
            max_a, max_at = r, m

    # Rythme : tous les achats (station, village, chalet, apparence, V1) de 25 min à la fin du contenu V1
    end_all = a_done or 10 * 3600
    allt = sorted([b[0] for b in a_buys] + sc["side_buys"] + [b[0] for b in a_v1])
    allt = [x for x in allt if 25 * 60 <= x <= end_all]
    gaps = U.gaps_of([25 * 60] + allt)
    v1_gaps = []
    for blk in sorted({p[1] for p in PLATES}):
        bt = [t for t, pid, _ in a_v1 if P[pid][1] == blk]
        v1_gaps += U.gaps_of(bt)
    late = [b[0] for b in a_v1 if b[0] > end_all]
    late_gaps = U.gaps_of([end_all] + late)
    print(f"\nRythme APRÈS : {len(allt)} achats de 25 min à {mmss(end_all)} (améliorations finies) ; plus long écart sans "
          f"aucun achat {max(gaps):.1f} min ; entre deux étapes d'un même chantier : médiane {U.pct(v1_gaps, 0.5):.1f} min, "
          f"max {max(v1_gaps):.1f} min ; après {mmss(end_all)} : {len(late)} plaques V1, écarts "
          + (", ".join(f"{g:.0f}" for g in late_gaps) or "aucun") + " min")
    print(f"Améliorations toutes finies : AVANT {mmss(b_done)} ; APRÈS {mmss(a_done)}")

    # Autres profils
    other = {}
    for scn in ("prudent", "rapide"):
        bb, oo, vv, dd, _ = simulate(lines, scn, side[scn], with_v1=True)
        other[scn] = (vv[-1][0] if len(vv) == len(IDS) else None, dd)
        print(f"Profil {scn} : contenu V1 fini à {mmss(other[scn][0])} ; améliorations finies à {mmss(dd)}")

    # Hors ligne
    print("\n=== Gains hors ligne (DEC-029 point 5) ===")
    off_rows = []
    for m in (60, 180, 360, 600):
        ref = U.income(m, central)
        for rate, extra, label in ((OFF_RATE, 0, "15 %"), (OFF_MAX_RATE, 0, "25 %"),
                                   (OFF_MAX_RATE, OFF_CHALET_EXTRA_S, "25 % + chalet")):
            gain = ref * rate * (OFF_MAX_S + extra) / 60.0
            off_rows.append((m, label, gain, gain / ref))
            print(f"  référence {mmss(m * 60):>7} ({ref:,.0f} €/min), {label:<14}: absence longue -> {gain:,.0f} € "
                  f"= {gain / ref:.1f} min de jeu actif".replace(",", " "))
    guard_cross = next((m for m in range(25, 2000) if U.income(m, central) * 100 > REF_GUARD_NOW), None)
    guard_cross_p = next((m for m in range(25, 3000) if U.income(m, central) * 100 > REF_GUARD_PROPOSED), None)
    print(f"  garde-fou actuel Limits.MaxOfflineRefCents = {REF_GUARD_NOW / 100:,.0f} €/min : dépassé par la courbe à "
          f"{mmss(guard_cross * 60)} ; proposé {REF_GUARD_PROPOSED / 100:,.0f} €/min : dépassé à "
          f"{mmss(guard_cross_p * 60) if guard_cross_p else 'jamais (< 50 h)'}".replace(",", " "))

    # Primes
    print("\n=== Primes V1 (minutes de recettes au moment visé) ===")
    prime_ok = True
    open_t = {"Ouvre ton école de ski": a_owned.get("School3"), "Ouvre le bar d'altitude": a_owned.get("Bar2"),
              "Ouvre ton hôtel": a_owned.get("Hotel3")}
    for text, cents, at in PRIMES:
        t = at * 60 if at else open_t[text]
        mins = cents / 100.0 / U.income(t / 60.0, central)
        prime_ok = prime_ok and 1.0 <= mins <= 3.0
        print(f"  {text:<42} {eur(cents):>11} à {mmss(t):>7} = {mins:.1f} min")

    # Part du contenu V1 dans les recettes pendant sa fenêtre
    t0, t1 = a_v1[0][0], a_v1[-1][0]
    earned = sum(U.income(t / 60.0, central) for t in range(t0, t1 + 1)) / 60.0 * 100
    v1_part = total_v1 / earned

    # Sauvegarde
    v1_bits = 21
    v1_bytes = len("\"v1\":") + len(str(2 ** v1_bits - 1)) + 1
    ref_bytes = len("\"offlineRefCents\":") + len(str(REF_GUARD_PROPOSED)) + 1
    save_after = SAVE_NOW_WORST + v1_bytes + ref_bytes
    print(f"\nSauvegarde : + {v1_bytes} octets (v1) + {ref_bytes} octets (référence hors ligne) -> pire cas "
          f"{save_after} / {SAVE_BUDGET} octets")

    # Guide des Neiges (v0.2)
    print("\n=== Guide des Neiges (CONTENU_V1 §3.10 ; trajectoires de note = hypothèses) ===")
    for prof in GUIDE_PROFILES:
        print(f"  {prof:<10}: " + " ; ".join(f"{mmss(m * 60)} -> {f}" for m, f in GUIDE_PROFILES[prof]))
    hotel_rows = []
    for prof, scns in (("central", ("central", "prudent", "rapide")), ("soigneux", ("central", "rapide")),
                       ("negligent", ("central", "prudent", "rapide"))):
        gate = flake_time(prof, 3) * 60
        for scn in scns:
            ref_owned = a_owned if scn == "central" else None
            if ref_owned is None:
                ref_owned = simulate(lines, scn, side[scn], with_v1=True)[1]
            g_owned = simulate(lines, scn, side[scn], with_v1=True, hotel_gate=gate)[1]
            hotel_rows.append((prof, scn, ref_owned["Hotel1"], g_owned["Hotel1"], ref_owned["Hotel3"], g_owned["Hotel3"]))
            print(f"  hôtel ({prof}, revenus {scn}) : 3 flocons à {mmss(gate)} ; 1re plaque {mmss(ref_owned['Hotel1'])} "
                  f"-> {mmss(g_owned['Hotel1'])} ; ouvert {mmss(ref_owned['Hotel3'])} -> {mmss(g_owned['Hotel3'])}")
    g_primes = []
    for prof in ("soigneux", "central", "negligent"):
        for lvl, cents in GUIDE_PRIMES.items():
            m = flake_time(prof, lvl)
            if m is None:
                continue
            mins = cents / 100.0 / U.income(m, central)
            g_primes.append((prof, lvl, m, mins))
            print(f"  prime {lvl} flocons ({prof:<9}) {eur(cents):>11} à {mmss(m * 60):>7} = {mins:.1f} min de recettes")
    occ = {f: hotel_occ(f) for f in range(1, 6)}
    print("  hôtel par aube selon les flocons : " + " ; ".join(
        f"{f} -> {eur(round(24 * occ[f] * 13_500))}" for f in range(1, 6)))
    g_max, g_max_at = 0.0, 25
    for m in range(25, 601):
        r = ratio_at(lines, a_buys, a_owned, sc, a0, base, m, True, central, guide="soigneux")[0]
        if r > g_max:
            g_max, g_max_at = r, m
    g180 = ratio_at(lines, a_buys, a_owned, sc, a0, base, 180, True, central, guide="central")[0]
    print(f"  puissance avec les effets du Guide (soigneux) : max {g_max:.3f} à {mmss(g_max_at * 60)} ; "
          f"central à 3 h : {g180:.2f} (sans Guide {ratios[180][1]:.2f})")
    m42 = CH4_MISSION_42_OPEN + GUIDE_CATCHUP[1] + GUIDE_VISIT - CH4_MISSION_42_OPEN
    print(f"  mission 4.2 avec rattrapage : 2e note au plus {m42:.0f} min après son ouverture ; sauvegarde : champ `guide` "
          f"du schéma v8, déjà compté dans le pire cas (+0 octet)")

    # ----- Contrôles
    first_unlock = min(ctimes[p[6][1]] for p in PLATES if p[6][0] == "clients")
    dip = min(ratio_at(lines, a_buys, a_owned, sc, a0, base, m, True, central)[0] for m in range(60, 181))
    dip_b = min(ratio_at(lines, b_buys, {}, sc, a0, base, m, False, central)[0] for m in range(60, 181))
    check("1. recette possible / courbe à 3 h entre 0,95 et 1,10 (APRÈS)", 0.95 <= ratios[180][1] <= 1.10,
          f"AVANT {ratios[180][0]:.2f} -> APRÈS {ratios[180][1]:.2f}")
    check("1. de 1 h à 3 h : creux APRÈS >= creux AVANT - 0,05 (le chantier ne vide pas la station)",
          dip >= dip_b - 0.05, f"creux AVANT {dip_b:.2f}, APRÈS {dip:.2f}")
    check("1. de 2 h à 6 h : APRÈS >= 0,90 (la courbe est portée)", all(ratios[m][1] >= 0.90 for m in
                                                                        (120, 150, 180, 240, 300, 360)),
          ", ".join(f"{ratios[m][1]:.2f}" for m in (120, 150, 180, 240, 300, 360)))
    check("1. ne s'emballe pas : APRÈS <= 1,15 x courbe de 25 min à 10 h", max_a <= 1.15, f"max {max_a:.3f} à {mmss(max_at * 60)}")
    check("1. au-delà de 6 h : APRÈS à 8 h >= AVANT + 0,10", ratios[480][1] >= ratios[480][0] + 0.10,
          f"8 h {ratios[480][0]:.2f} -> {ratios[480][1]:.2f}")
    check("2. rien ne change avant la 1re ouverture V1 (mêmes achats aux mêmes secondes)",
          [b for b in a_buys if b[0] < first_unlock] == [b for b in b_buys if b[0] < first_unlock],
          f"1re ouverture à {mmss(first_unlock)}, 1re plaque à {mmss(a_v1[0][0])}")
    check("3. village complet et grand chalet complet inchangés (porte-monnaie séparés)",
          abs(sc["village_done"] - (2 * 3600 + 56 * 60)) <= 120 and abs(sc["chalet_done"] - (6 * 3600 + 8 * 60)) <= 120,
          f"{mmss(sc['village_done'])} ; {mmss(sc['chalet_done'])}")
    check("4. école ouverte avant 1 h 45, bar avant 2 h 30, hôtel avant 4 h (central)",
          a_owned["School3"] <= 105 * 60 and a_owned["Bar2"] <= 150 * 60 and a_owned["Hotel3"] <= 240 * 60,
          f"{mmss(a_owned['School3'])}, {mmss(a_owned['Bar2'])}, {mmss(a_owned['Hotel3'])}")
    check("4. contenu V1 complet entre 6 h 30 et 9 h (central) : du contenu après les améliorations",
          6.5 * 3600 <= a_v1[-1][0] <= 9 * 3600, mmss(a_v1[-1][0]))
    check("4. améliorations toutes finies au plus 45 min après AVANT (DEC-064 : ≈ 6 h)",
          a_done is not None and a_done - b_done <= 45 * 60, f"{mmss(b_done)} -> {mmss(a_done)}")
    check("5. rythme : jamais plus de 4 min sans aucun achat de 25 min à la fin des améliorations", max(gaps) <= 4.0,
          f"max {max(gaps):.2f} min")
    check("5. entre deux étapes d'un même chantier : au plus 50 min (chantier jamais oublié)", max(v1_gaps) <= 50,
          f"max {max(v1_gaps):.1f} min")
    check("6. rentabilité : école 15-60 min ; bar et hôtel <= 120 min ; agrandissements (fin de contenu) <= 180 min",
          15 <= paybacks["Ecole"] <= 60 and all(paybacks[k] <= 120 for k in ("Bar", "Hotel"))
          and all(paybacks[k] <= 180 for k in ("Ecole2", "Hotel2")),
          ", ".join(f"{k} {v:.0f}" for k, v in paybacks.items()))
    check("7. contenu V1 <= 25 % des recettes pendant sa fenêtre", v1_part <= 0.25 + 1e-9, f"{v1_part:.1%}")
    check("8. hors ligne : 2 h d'absence <= 30 min de jeu actif au taux max, <= 37,5 min avec le chalet",
          all(r[3] <= (37.5 if "chalet" in r[1] else 30.0) + 1e-9 for r in off_rows))
    check("8. hors ligne : garde-fou proposé jamais atteint par la courbe avant 20 h",
          guard_cross_p is None or guard_cross_p >= 20 * 60,
          f"actuel dépassé à {mmss(guard_cross * 60)}")
    blk_price = {"Ouvre ton école de ski": "Ecole", "Ouvre le bar d'altitude": "Bar", "Ouvre ton hôtel": "Hotel"}
    half_ok = all(c <= 0.5 * sum(p[5] for p in PLATES if p[1] == blk_price[txt]) for txt, c, _ in PRIMES
                  if txt in blk_price)
    check("9. primes V1 entre 1 et 3 min de recettes, et <= 50 % du prix du bâtiment", prime_ok and half_ok)
    check("10. sauvegarde : pire cas <= budget 24 Ko (DEC-065)", save_after <= SAVE_BUDGET, f"{save_after}")
    check("11. prudent : contenu V1 fini avant 14 h ; rapide : pas avant 4 h",
          other["prudent"][0] is not None and other["prudent"][0] <= 14 * 3600
          and other["rapide"][0] is not None and other["rapide"][0] >= 4 * 3600,
          f"prudent {mmss(other['prudent'][0])}, rapide {mmss(other['rapide'][0])}")

    check("G1. Guide : l'hôtel (6 000e client ET 3 flocons) ouvre à la même heure (profils central et soigneux)",
          all(r[3] == r[2] and r[5] == r[4] for r in hotel_rows if r[0] in ("central", "soigneux")),
          ", ".join(f"{r[0]}/{r[1]} {mmss(r[5])}" for r in hotel_rows if r[0] != "negligent"))
    check("G2. Guide : joueur négligent, hôtel retardé de 15 min au plus (revenus central et prudent)",
          all(r[3] - r[2] <= 15 * 60 for r in hotel_rows if r[0] == "negligent" and r[1] != "rapide"),
          ", ".join(f"{r[1]} +{(r[3] - r[2]) / 60:.1f} min" for r in hotel_rows if r[0] == "negligent"))
    check("G3. Guide : chaque prime vaut 1 à 3 min de recettes au moment où le niveau est atteint (D11)",
          all(1.0 <= x[3] <= 3.0 for x in g_primes), f"de {min(x[3] for x in g_primes):.1f} à "
          f"{max(x[3] for x in g_primes):.1f} min")
    check("G4. Guide : avec ses effets (soigneux), la station ne s'emballe pas (<= 1,15 x courbe, 25 min à 10 h)",
          g_max <= 1.15, f"max {g_max:.3f} à {mmss(g_max_at * 60)}")
    check("G5. Guide : la mission 4.2 tient en 15 min avec le rattrapage (5 à 10 min + visite de 3 min)",
          GUIDE_CATCHUP[1] + GUIDE_VISIT <= 15, f"{GUIDE_CATCHUP[1] + GUIDE_VISIT:.0f} min")

    k1 = config_mismatches()
    check("K1. Config/EconomyAlpha.V1 (école, école niv. 2, hôtel, hôtel niv. 2) = valeurs simulées ici", not k1,
          "; ".join(k1) or "école, hôtel et agrandissements identiques")

    if VERBOSE:
        print("\nAchats des améliorations APRÈS (central) :")
        for t, k, i, p in a_buys:
            print(f"  {mmss(t):>8} {k:<26} {i:>2}  {eur(p)}")

    print("\nContrôles :")
    for ok, name, detail in checks:
        print(f"  {'OK ' if ok else 'ÉCHEC '}{name}" + (f" ({detail})" if detail else ""))
    n_ok = sum(1 for c in checks if c[0])
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if n_ok == len(checks) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({n_ok}/{len(checks)})")
    return 0 if n_ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
