"""Les 10 premières minutes (DEC-108) : chronologie seconde par seconde, avant et après le recalibrage.

Propriétaire : game-economy-designer. Référence : docs/design/ACCUEIL_10_MIN.md (DEC-108) et
docs/reports/point-tuto-scenario-2026-12-09.md §2 et §6.
Usage : py -3 -I -X utf8 tools/validation/economy_onboarding_sim.py [-v]
Python 3 standard, sans dépendance, déterministe (aucun tirage au hasard).

Ce que le script fait :
1. Lit les 43 plaques et les lignes d'amélioration dans src/shared/Config/EconomyProgression.luau (lecteur de
   economy_progression_check.py) : le scénario « AVANT » est la Config telle qu'elle est.
2. Applique la proposition « APRÈS » (ordre de la voie Work, prix des 3 pastilles du téléski, plaques du décor,
   cadeau du jour déplacé, clients de l'ouverture, cadence du guichet à la main) sans toucher au fichier Luau.
3. Rejoue un joueur qui suit le projecteur, seconde par seconde, jusqu'au carnet d'Émile (dernière plaque).
4. Imprime les chronologies (temps, plaque, prix, € cumulés), les temps des étapes de l'entonnoir, et des contrôles
   (achats en 3 min, Léa, grande réparation, aucun client perdu, courbe inchangée après 10 min).

Modèle (même modèle pour AVANT et APRÈS, pour que la comparaison soit juste) :
- Arrivées : 1,5 skieur/min × 1,28 par pastille « Faire venir du monde » (UpgradeRules.ArrivalsPerMinute,
  attractivité 1 avec une piste) ; accumulateur déterministe ; 1 skieur sur 2 sans matériel (VisitorRules.NeedsRental) ;
  20 s de marche (Economy.Visitors.WalkInSeconds) ; sans location, celui qui n'a pas de skis repart.
- Guichet : avant la 1re embauche, patience infinie et arrivées en pause à 12 (Patience.QueueVisibleMax) ; après,
  60 s de patience (Patience.AfterHireSeconds) ; employé = Staff.Tickets.BaseRatePerMinute × équipement × renfort.
- Prix payé : forfait 5 € + location (3 € ; 3,50 € après Skis neufs ; 4 € au niveau 2) ; buvette approchée par
  part × prix (crêpes 15 %, comptoir +40 %, poêle +5 % et 2,50 €).
- Primes d'objectifs (Config/Economy.Objectives, déclenchées par les plaques) : piste 5 €, station 10 €, location
  15 €, buvette 30 €, 1re étoile 40 €. Réputation : départ 40, lissage 0,05 par départ vers une satisfaction
  supposée de 70 (HYPOTHÈSE), départ 150 s après l'encaissement (remontée + descente).
- Joueur : 4 s par plaque, 3 s de marche plaque <-> guichet ; avant Léa il sert d'abord ceux qui attendent ; après
  Léa il achète dès qu'il peut et aide au guichet sinon (bonus : sa cadence s'AJOUTE à celle de Léa).
- Boosts gratuits (Fête, Coup de feu, vitesse) NON comptés : chiffres prudents.
"""

from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import economy_progression_check as PC  # noqa: E402  (lecteur de la Config)
import skilltree_xp_sim as XS  # noqa: E402  (courbe de niveaux et sources d'XP)

VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------
# 1. Constantes du modèle (lues dans le code ou la Config le 2026-12-09)
# ---------------------------------------------------------------------------
START_CENTS = 18_000
BASE_ARRIVALS = 1.5          # UpgradeRules.DEFAULT_BASE_ARRIVALS
WALK_IN_S = 20               # Economy.Visitors.WalkInSeconds
PASS_CENTS = 500             # Economy.Prices.LiftPass
QUEUE_PAUSE = 12             # Patience.QueueVisibleMax (avant la 1re embauche)
PATIENCE_AFTER_HIRE = 60     # Patience.AfterHireSeconds
LEA_PER_MIN = 15             # Staff.Tickets.BaseRatePerMinute (inchangé : la courbe après 10 min en dépend)
PAD_S, COUNTER_WALK_S = 4, 3
DEPART_AFTER_S = 150         # remontée (~80 s) + descente (~60 s) + sortie : hypothèse
SAT = 70                     # satisfaction moyenne supposée (HYPOTHÈSE, à mesurer en Play)
REP_START, REP_SMOOTH, STAR1 = 40, 0.05, 50
PRIMES = {"OpenSlope": 500, "OpenTBar": 1000, "RentalCabin": 1500, "CafeCrepes": 3000}  # Economy.Objectives
STAR1_PRIME = 4000
CAFE = {"CafeCrepes": (15, 200), "CafeCounter": (40, 200), "CafeStove": (5, 250)}  # (points de part, prix)
COUNTER_EQUIP = {"CashRegister": 4 / 3, "PayTerminal": 4 / 3}   # Counter.Equipment (+1/3 chacune)
T_MAX = 20 * 60
LIFT_PER_MIN = 60 / 9        # Economy.Lift.IntervalSeconds (niveau 1) ; × 1,25 par pastille « Téléski »

# ---------------------------------------------------------------------------
# 2. La proposition APRÈS (valeurs à reporter dans la Config par le Lead)
# ---------------------------------------------------------------------------
REPAIR = ("TBar7", "TBar8", "TBar6")
REPAIR_NAMES = {"TBar7": "pylône", "TBar8": "câble", "TBar6": "gare"}
WELCOME_FRONT = 0.45            # « Faire venir du monde » 1 à 3 : +33 % (v1.2) -> +45 % (v1.3, 2026-12-10)
WELCOME_COMP = 0.1062           # 4 et 5 : +25,92 % (v1.2) -> +10,62 % : 1,45³ × 1,1062² = 1,33³ × 1,2592² à 0,01 % près
WELCOME_REST = 0.2592           # 6 à 10 : +25,92 % ; produit des 10 = 11,810 contre 1,28¹⁰ = 11,806 (0,03 %)
# v1.3 (constat du Lead, 2026-12-10, 10 premières minutes « 20/20 ») : de Welcome3 à Léa, le joueur attendait chaque
# client 17 à 20 s (3,5 arrivées/min). Avec +45 % sur les 3 premiers panneaux : 4,6 arrivées/min après Welcome3, un
# client toutes les 13,1 s ; Welcome4 et Welcome5 compensent, la station est la même qu'en v1.2 dès Welcome5 (~3:40).
WELCOME_STEPS = {**{f"Welcome{i}": WELCOME_FRONT for i in (1, 2, 3)}, "Welcome4": WELCOME_COMP,
                 "Welcome5": WELCOME_COMP, **{f"Welcome{i}": WELCOME_REST for i in range(6, 11)}}
# v1.2 (DEC-110, Config du 2026-12-09) gardée pour la comparaison avant/après de la v1.3.
V12 = {"arrivals": {f"Welcome{i}": (0.33 if i <= 3 else 0.2592) for i in range(1, 11)}, "look_cents": 1000}
SMALL_IDS = ("DecorFir", "DecorBench", "DecorBunting", "DecorLantern", "DecorSled", "DecorFlagPole", "DecorDeckchair",
             "OldSign1", "StationFacade", "OldSign2")
# Plaques Work qui apprennent une base de l'accueil (demande du créateur, 2026-12-09) : plaque, encaisser, « Venir »,
# téléski (capacité), embaucher, améliorer, la quête. La cabane de location reste (achat 3 du scénario DEC-108).
TEACHING = {"OpenSlope": "plaque", "OpenTBar": "plaque", "RentalCabin": "plaque (le scénario §2)",
            "HireTickets": "embaucher", "TBar7": "quête", "TBar8": "quête", "TBar6": "quête"}
TEACHING.update({f"Welcome{i}": "« Venir » = plus de clients" for i in range(1, 11)})
TEACHING.update({f"TBar{i}": "téléski = capacité (1re partie de la quête)" for i in range(1, 6)})
PROPOSAL = {
    # Voie Work, dans l'ordre (mêmes 33 identifiants : rien ne change dans les sauvegardes). Avant la grande réparation,
    # seulement des plaques qui apprennent une base ; buvette, caisse, skis neufs, garage et dameuse passent après.
    "work": [
        "OpenSlope", "OpenTBar", "RentalCabin", "Welcome1", "Welcome2", "Welcome3", "HireTickets", "Welcome4",
        "TBar1", "TBar2", "TBar3", "Welcome5", "TBar4", "TBar5", "Welcome6", "Welcome7", "Welcome8",
        "TBar7", "TBar8", "TBar6",              # grande réparation : pylône, câble, gare (vers 6:40-8:20)
        "CafeCrepes", "CashRegister", "CafeCounter", "NewSkis", "CafeStove", "SecondCounter", "RentalLevel2",
        "Garage", "Welcome9", "PayTerminal", "GroomerRestart", "Welcome10", "Notebook",
    ],
    # Pastilles du téléski de la réparation, prix ronds (lignes toujours croissantes, +25 % chacune) :
    # Poles 3e 46,50 -> 35 € (pylône) ; Cable 2e 67,40 -> 50 € (câble) ; Motor 3e 32 -> 75 € (gare).
    "line_steps": {},
    # Prix de plaque changés (centimes). Plaques 1 et 2 « Offert » (0 €, cadeau d'Émile, départ à 10 €). Une plaque
    # Step écrit sa pastille dans sa ligne. Plaques payées : 929,80 € (v1.4 : 934,80 €, Welcome2 à 17 €).
    # v1.4 (2026-12-10) : Welcome2 12 -> 17 € (Ads 2) compense le 4e client de l'ouverture (5 €, voir "opening").
    "pad_prices": {"OpenSlope": 0, "OpenTBar": 0, "Welcome1": 600, "Welcome2": 1700,
                   "Welcome3": 2000, "Welcome4": 900, "TBar2": 700, "TBar3": 1000, "Welcome8": 2000, "Welcome9": 4000,
                   "TBar7": 3500, "TBar8": 5000, "TBar6": 7500, "Garage": 4300, "GroomerRestart": 4300},
    # Voie Small (décor, cosmétique) : cachée jusqu'à la fin de la grande réparation (« décore ta station »).
    "requires": {sid: ["TBar6"] for sid in SMALL_IDS},
    # Primes d'objectifs (Economy.Objectives, total 580 € inchangé) : BuildRental 15 -> 5 €, BuildCafe 30 -> 40 €
    # (une prime vaut au moins 1 centime, Config).
    "primes": {"OpenSlope": 500, "OpenTBar": 1000, "RentalCabin": 500, "CafeCrepes": 4000},
    # Clients déjà en route à l'ouverture (équipés) : secondes de marche restantes (WelcomeRules.OpeningSkiers, code du
    # Lead). v1.4 : 4e client à 38 s, il comble le creux de 0:42 à 1:07 (25 s -> 11 s + 14 s) ; payé par
    # Welcome2 à 17 € (au lieu de 12 €), pour que Welcome3 reste à 1:10.
    "opening": [6, 14, 22, 38],
    "manual_s": 2.5,           # 1 client toutes les 2,5 s à la main (24/min) ; Léa 15/min = 62,5 %
    "arrivals": dict(WELCOME_STEPS),
    "start_cents": 1000,       # plaques 1 et 2 « Offert » (cadeau d'Émile) : on démarre avec 10 € au lieu de 8,40 €
    "patience_after_onboarding": True,  # la patience de 60 s démarre à la fin de l'accueil (option 1), pas avec Léa
    # « 1re amélioration » (~2:45) : apparence v2 du guichet 25 € -> 10 € (v1.2) -> 20 € (v1.3 : absorbe les ~10 € de
    # clients en plus entre Welcome3 et Welcome5) -> 25 € (v1.4 : absorbe le client envoyé à l'achat de Welcome3).
    "look_cents": 2500,
    # Clients envoyés par un achat (équipés, secondes de marche ; code du Lead). v1.4 : 1 client à 8 s à l'achat de
    # Welcome3 (variante réduite de l'option b du Lead) : la 1re attente après Welcome3 passe de 16 s à 8 + 6 s.
    "bursts": {"Welcome3": [8]},
}
# v1.3 (Config du 2026-12-10 matin, commit 0005fa5) gardée pour la comparaison avant/après de la v1.4.
V13 = {"opening": [6, 14, 22], "bursts": {}, "look_cents": 2000,
       "pad_prices": {**PROPOSAL["pad_prices"], "Welcome2": 1200}}
V12 = {**V13, **V12}
# Référence AVANT (Config du 2026-12-09, avant DEC-108), figée : conditions des décors et prix de l'étude v4.
BEFORE_REQUIRES = {"DecorFir": ["RentalCabin"], "DecorBench": ["TBar1"], "DecorBunting": ["Welcome3"],
                   "DecorLantern": ["Welcome4"], "DecorSled": ["TBar5"], "DecorFlagPole": ["CashRegister"],
                   "DecorDeckchair": ["CafeStove"], "OldSign1": ["Welcome8"], "StationFacade": ["PayTerminal"],
                   "OldSign2": ["GroomerRestart"]}
FIRST_WALK_S = 6                # de l'apparition à la plaque 1 (faisceau doré), référence AVANT
FIRST_WALK_AFTER_S = 2          # Play du 2026-12-10 : apparition à 28 studs de la plaque (StartKit.ArrivalSpawnStuds), 1,4 s
MANUAL_S_BEFORE = 1.0           # aujourd'hui : seau de Net 0,25 s, ≈ 1 s par client en pratique (étude §4.3)
LOOK_AFTER_HIRE_S = 20          # le projecteur la montre 20 s après Léa
QUEST_CARD_S = 180              # carte « grande réparation 0/3 » à 3:00
PATIENCE_LATEST_S = 600         # la patience démarre au plus tard à 10:00 (joueur qui ne répare pas)
REPAIR_CINEMATIC_S = 21         # cinématique rejouée, passable (le joueur ne fait rien)
GIFT_CENTS = 2000               # FirstEverDay1Cents (inchangé)


def load():
    cfg = PC.load_config()
    pads = cfg["Pads"]
    return cfg, pads


def build_scenario(cfg, pads, after: bool, prop=None):
    prop = prop or PROPOSAL
    by_id = {p["id"]: dict(p) for p in pads}
    work = [p["id"] for p in pads if p["lane"] == "Work"]
    small = [p["id"] for p in pads if p["lane"] == "Small"]
    lines = {(k, ln["id"]): list(ln["steps"]) for k in cfg["Upgrades"] for ln in cfg["Upgrades"][k]["lines"]}
    if not after:
        # AVANT figé (parcours v4 de l'étude, Config du 2026-12-09) : reste la référence même après l'application
        # de la proposition dans la Config.
        v4 = dict(PC.V4_ORDER)
        work = [i for i, _ in PC.V4_ORDER if by_id[i]["lane"] == "Work"]
        for pid, req in BEFORE_REQUIRES.items():
            by_id[pid]["requires"] = req
    if after:
        work = list(prop["work"])
        for (k, lid, i), v in prop["line_steps"].items():
            lines[(k, lid)][i] = v
        for sid, req in prop["requires"].items():
            by_id[sid]["requires"] = req
        for pid, v in prop["pad_prices"].items():
            by_id[pid]["price"] = v
    # Prix des plaques Step = pastille suivante de leur ligne, dans l'ordre de la voie (contrôle 4 de la Config).
    taken = {}
    for pid in work + small:
        p = by_id[pid]
        if p["effect"] == "Step":
            key = (p["target"], p["line"])
            k = taken.get(key, 0)
            if after and pid in prop["pad_prices"]:
                lines[key][k] = prop["pad_prices"][pid]
            p["price"] = lines[key][k]
            taken[key] = k + 1
    if not after:
        for pid, price in PC.V4_ORDER:
            by_id[pid]["price"] = price
    return {"by_id": by_id, "work": work, "small": small, "lines": lines, "after": after,
            "primes": dict(prop["primes"]) if after else dict(PRIMES),
            "opening": list(prop["opening"]) if after else [], "start": prop["start_cents"] if after else START_CENTS,
            "patience_after_onboarding": prop["patience_after_onboarding"], "manual_s": prop["manual_s"] if after else MANUAL_S_BEFORE,
            "look_cents": prop["look_cents"] if after else 0,
            "bursts": dict(prop.get("bursts", {})) if after else {},
            "arrivals": dict(prop["arrivals"]) if after else {}}


# ---------------------------------------------------------------------------
# 3. Simulation seconde par seconde
# ---------------------------------------------------------------------------
def simulate(sc, verbose=False):
    after = sc["after"]
    by_id = sc["by_id"]
    manual_s = sc["manual_s"]
    LOOK = sc["look_cents"]
    PR = sc["primes"]
    money = sc["start"]
    patience_on = None if (after and sc["patience_after_onboarding"]) else 0   # heure où la patience de 60 s démarre
    max_hoard = hoard_streak = 0  # secondes d'affilée avec 10 € de plus que la plaque suivante (avant la réparation)
    nothing = []           # secondes où le joueur est libre et ne peut rien payer (aucune tête de voie abordable)
    earned_customers = 0
    primes = 0
    heads = {"Work": 0, "Small": 0}
    bought, log, events = set(), [], {}
    rewards = []           # instants de « petite récompense » : achat, client encaissé (« +5 € »), prime
    lift_q, lift_acc, lift_first_over = 0, 0.0, None
    minutes = []           # (minute, arrivées/min, capacité du téléski/min, débit du guichet/min, servis, € des skieurs, file max)
    m_served = m_earned = m_liftmax = 0
    arr_mult, rental_price, cafe_pts, cafe_price = 1.0, 300, 0, 200
    has_rental, hired, staff_count, equip = False, False, 0, 1.0
    lift_mult = 1.0
    acc, n_arrivals = 0.0, 0
    walking = []           # (secondes restantes, besoin de location)
    queue = []             # attente au guichet (secondes)
    staff_acc = 0.0
    served = served_hand = lost_counter = lost_rental = 0
    departures = []        # heures de départ
    rep, star1 = REP_START, False
    xp, lvl = 0, 1
    milestones = XS.revenue_milestones(10 ** 7)
    mi = 0
    busy_until = 0         # le joueur est occupé jusqu'à cette seconde
    at_counter = False
    manual_acc = 0.0
    look_done = not after
    look_ready_at = None
    repair_done_at = None
    cinematic_until = (6 + FIRST_WALK_AFTER_S) if after else (8 + FIRST_WALK_S)
    gift_at = 8 if not after else None
    open_at = None
    lost_before_5 = 0
    max_wait = 0
    spent = 0
    # Option (décision du créateur du 2026-12-10 soir : cadeau du jour 1 = Fête x2 pendant 5 min) : sc["gift_party_s"]
    # secondes de Fête x2 lancée à l'ouverture du cadeau du jour 1 (fin de l'accueil). Absent ou 0 : aucun boost compté
    # (comportement historique ; tous les contrôles de ce script restent calculés sans Fête).
    party_s = int(sc.get("gift_party_s", 0) or 0)
    party_until = -1       # la Fête x2 dure tant que t < party_until

    def add_xp(amount):
        nonlocal xp, lvl
        xp += amount
        while xp >= XS.R(lvl):
            xp -= XS.R(lvl)
            lvl += 1
            events.setdefault(f"niveau {lvl}", t)

    def pct_xp(p):
        return max(1, math.ceil(p * XS.R(lvl)))

    def pay_client(by_hand):
        nonlocal money, earned_customers, served, served_hand, lift_q, m_served, m_earned
        need = queue.pop(0)[1]
        price = PASS_CENTS + (rental_price if need else 0)
        price += round(cafe_pts / 100 * cafe_price)
        if t < party_until:
            price *= 2  # Fête x2 : crédit « Customer » doublé (BoostRules.SpendMultiplier)
        money += price
        earned_customers += price
        served += 1
        lift_q += 1
        m_served += 1
        m_earned += price
        rewards.append(t)
        departures.append(t + DEPART_AFTER_S)
        if by_hand:
            served_hand += 1
            add_xp(XS.XP["client_manual"])
            events.setdefault("1er encaissement", t)
        else:
            add_xp(XS.XP["client_staff"])

    def affordable():
        w = sc["work"][heads["Work"]] if heads["Work"] < len(sc["work"]) else None
        if w is not None and by_id[w]["price"] <= money:
            return w
        s = sc["small"][heads["Small"]] if heads["Small"] < len(sc["small"]) else None
        if s is not None and by_id[s]["price"] <= money and all(r in bought for r in (by_id[s].get("requires") or [])):
            return s
        return None

    def buy(pid):
        nonlocal money, arr_mult, rental_price, cafe_pts, cafe_price, has_rental, hired, staff_count, equip
        nonlocal lift_mult, primes, spent, open_at
        p = by_id[pid]
        money -= p["price"]
        spent += p["price"]
        rewards.append(t)
        heads[p["lane"]] += 1
        bought.add(pid)
        e = p["effect"]
        if e == "Step" and p["target"] == "WelcomeSign":
            arr_mult *= 1 + sc["arrivals"].get(pid, 0.28)
        if e == "Step" and p["target"] == "TBar":
            lift_mult *= 1.25
        if pid == "RentalCabin":
            has_rental = True
        if pid == "NewSkis":
            rental_price = 350
        if pid == "RentalLevel2":
            rental_price = 400
        if pid in CAFE:
            pts, pr = CAFE[pid]
            cafe_pts += pts
            cafe_price = pr
        if pid == "HireTickets":
            hired, staff_count = True, 1
        if pid == "SecondCounter":
            staff_count = 2
        if pid in COUNTER_EQUIP:
            equip *= COUNTER_EQUIP[pid]
        if pid == "OpenTBar":
            open_at = t
            for w in sc["opening"]:
                walking.append([w, False])
        for w in sc["bursts"].get(pid, ()):   # clients envoyés par l'achat (équipés), secondes de marche
            walking.append([w, False])
        if PR.get(pid):
            money += PR[pid]
            primes += PR[pid]
            add_xp(pct_xp(XS.XP["pct_objective"]))
        cat = PC.EFFECT_CATEGORY[e]
        add_xp({"small": pct_xp(XS.XP["pct_small"]), "step": pct_xp(XS.XP["pct_step"]),
                "build": pct_xp(XS.XP["pct_build"]), "lvl": pct_xp(XS.XP["pct_level_up_building"]),
                "free": 0}[cat])
        log.append((t, pid, p["price"], spent, earned_customers + primes + (GIFT_CENTS if gift_given else 0), money,
                    BASE_ARRIVALS * arr_mult if open_at is not None else 0))

    gift_given = False
    t = 0
    carnet_at = None
    for t in range(0, T_MAX + 1):
        # Cadeau du jour 1
        if gift_at is not None and t == gift_at and not gift_given:
            money += GIFT_CENTS
            gift_given = True
        # Arrivées
        if open_at is not None:
            waiting = len(queue) + len(walking)
            patient = hired and patience_on is not None and t >= patience_on
            paused = (not patient) and waiting >= QUEUE_PAUSE
            if not paused:
                acc += BASE_ARRIVALS * arr_mult / 60
                while acc >= 1:
                    acc -= 1
                    n_arrivals += 1
                    need = (n_arrivals % 2 == 0)
                    walking.append([WALK_IN_S, need])
        for w in list(walking):
            w[0] -= 1
            if w[0] <= 0:
                walking.remove(w)
                if w[1] and not has_rental:
                    lost_rental += 1
                else:
                    queue.append([0, w[1]])
        # Patience après l'embauche
        for q in list(queue):
            q[0] += 1
            max_wait = max(max_wait, q[0])
            if hired and patience_on is not None and t >= patience_on and q[0] >= PATIENCE_AFTER_HIRE:
                queue.remove(q)
                lost_counter += 1
                if t < 300:
                    lost_before_5 += 1
        # Léa
        if hired:
            staff_acc = min(staff_acc + LEA_PER_MIN * staff_count * equip / 60, max(1.0, LEA_PER_MIN * staff_count * equip / 60))
            while staff_acc >= 1 and queue:
                staff_acc -= 1
                pay_client(False)
        # Téléski (aucun effet sur l'argent : le client a déjà payé au guichet ; seulement la file et la satisfaction)
        lift_acc = min(lift_acc + LIFT_PER_MIN * lift_mult / 60, 1 + LIFT_PER_MIN * lift_mult / 60)
        while lift_acc >= 1 and lift_q > 0:
            lift_acc -= 1
            lift_q -= 1
        m_liftmax = max(m_liftmax, lift_q)
        if lift_first_over is None and lift_q >= 6:
            lift_first_over = t
        if t > 0 and t % 60 == 0:
            rate = LEA_PER_MIN * staff_count * equip if hired else 0
            minutes.append((t // 60, BASE_ARRIVALS * arr_mult if open_at is not None else 0, LIFT_PER_MIN * lift_mult,
                            rate, m_served, m_earned, m_liftmax))
            m_served = m_earned = m_liftmax = 0
        # Départs et réputation
        while departures and departures[0] <= t:
            departures.pop(0)
            rep += REP_SMOOTH * (SAT - rep)
            if not star1 and rep >= STAR1:
                star1 = True
                money += STAR1_PRIME
                primes += STAR1_PRIME
                events["1re étoile (+40 €)"] = t
                add_xp(pct_xp(XS.XP["pct_star"]) + pct_xp(XS.XP["pct_objective"]))
        # Argent qui dort : la plaque suivante de la voie Work est payable, mais pas encore achetée (secondes d'affilée)
        if repair_done_at is None and open_at is not None and t >= 60:  # 0:20-0:50 : il encaisse les 3 premiers clients
            w_head = sc["work"][heads["Work"]] if heads["Work"] < len(sc["work"]) else None
            if w_head is None or money >= by_id[w_head]["price"] + 1000:
                hoard_streak += 1
                max_hoard = max(max_hoard, hoard_streak)
            else:
                hoard_streak = 0
        # Paliers de recettes (XP)
        while mi < len(milestones) and earned_customers >= milestones[mi] * 100:
            add_xp(pct_xp(XS.XP["pct_revenue_milestone"]))
            mi += 1
        # Joueur
        if t < cinematic_until or (repair_done_at is not None and repair_done_at <= t < repair_done_at + REPAIR_CINEMATIC_S):
            continue
        if after and patience_on is None and ((repair_done_at is not None and t >= repair_done_at + REPAIR_CINEMATIC_S)
                                              or t >= PATIENCE_LATEST_S):
            patience_on = t
            events["patience de 60 s active"] = t
        if repair_done_at is not None and t == repair_done_at + REPAIR_CINEMATIC_S and after and not gift_given:
            money += GIFT_CENTS  # cadeau du jour 1 : à la fin de l'accueil (icône qui pulse, ouverte tout de suite)
            gift_given = True
            events["cadeau du jour (20 €)"] = t
            if party_s > 0:
                party_until = t + party_s
                events["Fête x2 du cadeau du jour 1"] = t
        if at_counter:
            manual_acc += 1 / manual_s
            while manual_acc >= 1 and queue:
                manual_acc -= 1
                pay_client(True)
            manual_acc = min(manual_acc, 1.0)
            look_wait = (not look_done) and look_ready_at is not None and t >= look_ready_at
            can_buy = (money >= LOOK) if look_wait else (affordable() is not None)
            if (not queue) or (hired and can_buy):
                at_counter = False
                busy_until = t + COUNTER_WALK_S
            continue
        if t < busy_until:
            continue
        if affordable() is None and not ((not look_done) and look_ready_at is not None and t >= look_ready_at
                                         and money >= LOOK):
            nothing.append(t)
        # Achat de l'apparence du guichet (« 1re amélioration »)
        if not look_done and hired and look_ready_at is not None and t >= look_ready_at and money >= LOOK:
            money -= LOOK
            spent += LOOK
            look_done = True
            events["1re amélioration (guichet)"] = t
            add_xp(pct_xp(XS.XP["pct_step"]))
            log.append((t, "LookCounter", LOOK, spent, earned_customers + primes + (GIFT_CENTS if gift_given else 0),
                        money, BASE_ARRIVALS * arr_mult))
            busy_until = t + PAD_S
            continue
        saving_for_look = (not look_done) and look_ready_at is not None and t >= look_ready_at
        if queue and not hired:
            at_counter = True
            manual_acc = 0.0
            busy_until = t + COUNTER_WALK_S
            continue
        pid = None if saving_for_look else affordable()
        if pid is not None:
            buy(pid)
            busy_until = t + PAD_S
            if pid == "HireTickets":
                events["Léa"] = t
                look_ready_at = t + LOOK_AFTER_HIRE_S
            if pid == "Notebook":
                carnet_at = t
                break
            if after and all(r in bought for r in REPAIR) and repair_done_at is None:
                repair_done_at = t + PAD_S
                events["téléski restauré"] = t
            continue
        if queue and hired:
            at_counter = True
            manual_acc = 0.0
            busy_until = t + COUNTER_WALK_S
    for i, (tt, pid, *_ ) in enumerate(log):
        if i == 0:
            events["achat 1"] = tt
        if i == 2:
            events["achat 3"] = tt
    if after:
        events["quête du téléski commencée"] = QUEST_CARD_S
        rs = [tt for tt, pid, *_ in log if pid in REPAIR]
        events["grande réparation 1/3, 2/3, 3/3"] = rs
    return {"log": log, "events": events, "carnet": carnet_at, "served": served, "hand": served_hand,
            "lost_counter": lost_counter, "lost_rental": lost_rental, "lost_before_5": lost_before_5,
            "max_wait": max_wait, "lvl": lvl, "rewards": rewards, "minutes": minutes, "lift_over": lift_first_over, "nothing": nothing, "max_hoard": max_hoard, "earned": earned_customers, "primes": primes,
            "money_end": money, "bought": bought, "arr_mult": arr_mult, "lift_mult": lift_mult,
            "rental_price": rental_price, "cafe": (cafe_pts, cafe_price), "staff": (staff_count, equip)}


def window_gaps(res):
    """Attentes (s) entre deux récompenses (achat, client encaissé, prime), de l'achat de Welcome3 à celui de Léa."""
    t3 = next((t for t, pid, *_ in res["log"] if pid == "Welcome3"), None)
    tl = next((t for t, pid, *_ in res["log"] if pid == "HireTickets"), None)
    if t3 is None or tl is None:
        return []
    ts = sorted(set(x for x in res["rewards"] if t3 <= x <= tl))
    return [y - x for x, y in zip(ts, ts[1:])]


def early_gaps(res, end=180):
    """Attentes (s) entre deux récompenses (achat, client encaissé, prime), du 1er achat à `end`."""
    a1 = next(t for t, pid, *_ in res["log"] if pid != "LookCounter")
    ts = sorted(set(x for x in res["rewards"] if a1 <= x <= end))
    return [y - x for x, y in zip(ts, ts[1:])]


def code_opening_skiers():
    """(WelcomeRules.OpeningSkiers, WelcomeRules.PadSkiers.Welcome3) lus par motif dans le code du Lead ; None si
    absent. Forme attendue (ACCUEIL_10_MIN §14) :
      WelcomeRules.OpeningSkiers = table.freeze({ 6, 14, 22, 38 })
      WelcomeRules.PadSkiers = table.freeze({ Welcome3 = table.freeze({ 8 }) })"""
    import re
    path = os.path.join(HERE, "..", "..", "src", "shared", "Utilities", "WelcomeRules.luau")
    try:
        src = open(path, encoding="utf-8").read()
    except OSError:
        return None, None
    m = re.search(r"WelcomeRules\.OpeningSkiers\s*=\s*table\.freeze\(\{([^}]*)\}\)", src)
    opening = [int(x) for x in re.findall(r"\d+", m.group(1))] if m else None
    b = re.search(r"WelcomeRules\.PadSkiers\s*=\s*table\.freeze\(\{\s*Welcome3\s*=\s*table\.freeze\(\{([^}]*)\}\)", src)
    burst = [int(x) for x in re.findall(r"\d+", b.group(1))] if b else None
    return opening, burst


def config_counter_look():
    """Prix v2 (centimes) de l'apparence du guichet dans la Config (LOOK_TARGETS, appel de fonction lu par motif)."""
    import re
    path = os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyProgression.luau")
    src = open(path, encoding="utf-8").read()
    m = re.search(r'look\("Counter",\s*"Fixture",\s*(\d+)', src)
    return int(m.group(1)) if m else None


def mmss(s):
    if s is None:
        return "—"
    if isinstance(s, list):
        return ", ".join(mmss(x) for x in s)
    return f"{int(s) // 60}:{int(s) % 60:02d}"


def eur(c):
    return f"{c / 100:,.2f} €".replace(",", " ").replace(".", ",")


def print_timed(res, sc, upto=600):
    print(f" {'temps':>6} | {'#':>2} | {'plaque':<16} | {'prix':>9} | {'en poche après':>14} | {'clients/min':>11} | "
          f"{'s sans rien d abordable avant':>29}")
    prev, nothing = 0, set(res["nothing"])
    for i, (t, pid, price, spent, gained, money, arr) in enumerate(res["log"], 1):
        if t > upto:
            break
        idle = sum(1 for x in range(prev, t) if x in nothing)
        name = pid + (f" ({REPAIR_NAMES[pid]})" if sc["after"] and pid in REPAIR_NAMES else "")
        print(f" {mmss(t):>6} | {i:>2} | {name:<16} | {eur(price):>9} | {eur(money):>14} | {arr:>11.1f} | {idle:>29}")
        prev = t
    tot3 = sum(1 for x in res["nothing"] if x <= 180)
    tot10 = sum(1 for x in res["nothing"] if x <= 600)
    print(f" secondes sans rien d'abordable (joueur libre) : {tot3} s avant 3:00, {tot10} s avant 10:00")


def print_log(res, sc, upto=600):
    print(f" {'temps':>6} | {'#':>2} | {'plaque':<16} | {'prix':>9} | {'dépensé cumulé':>15} | {'gagné cumulé':>13}")
    for i, (t, pid, price, spent, gained, *_ ) in enumerate(res["log"], 1):
        if t > upto:
            break
        name = pid + (f" ({REPAIR_NAMES[pid]})" if sc["after"] and pid in REPAIR_NAMES else "")
        print(f" {mmss(t):>6} | {i:>2} | {name:<16} | {eur(price):>9} | {eur(spent):>15} | {eur(gained):>13}")


def main():
    cfg, pads = load()
    before = build_scenario(cfg, pads, after=False)
    after = build_scenario(cfg, pads, after=True)
    v12 = build_scenario(cfg, pads, after=True, prop={**PROPOSAL, **V12})
    v13 = build_scenario(cfg, pads, after=True, prop={**PROPOSAL, **V13})
    rb, ra, r12, r13 = simulate(before), simulate(after), simulate(v12), simulate(v13)
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail else ""))

    for name, sc, r in (("AVANT (référence v4, Config du 2026-12-09)", before, rb), ("APRÈS (proposition DEC-108)", after, ra)):
        print(f"\n=== {name} : chronologie des 10 premières minutes ===")
        print_timed(r, sc)
        print(f" ... carnet d'Émile à {mmss(r['carnet'])} ; servis {r['served']} (à la main {r['hand']}) ; "
              f"perdus au guichet {r['lost_counter']}, faute de location {r['lost_rental']} ; attente max {r['max_wait']} s")
        ev = dict(sorted(r["events"].items(), key=lambda kv: kv[1] if not isinstance(kv[1], list) else kv[1][0]))
        print(" Étapes : " + " ; ".join(f"{k} {mmss(v)}" for k, v in ev.items()))
        if VERBOSE:
            print_log(r, sc, upto=T_MAX)

    def n_before(r, s):
        return sum(1 for t, *_ in r["log"] if t <= s)

    print("\n=== Minute par minute (APRÈS ; entre parenthèses : AVANT) ===")
    print(f" {'min':>3} | {'arrivées/min':>14} | {'téléski/min':>13} | {'guichet/min':>15} | {'servis':>9} | "
          f"{'€ des skieurs':>21} | {'file du téléski max':>19}")
    for (m, ar, li, gu, sv, eu, lq), (_, ar0, li0, gu0, sv0, eu0, lq0) in zip(ra["minutes"][:13], rb["minutes"][:13]):
        g1 = f"{gu:.0f}" if gu else "joueur"
        g0 = f"{gu0:.0f}" if gu0 else "joueur"
        print(f" {m:>3} | {ar:>5.1f} ({ar0:>5.1f}) | {li:>4.1f} ({li0:>5.1f}) | {g1:>6} ({g0:>6}) | {sv:>3} ({sv0:>3}) | "
              f"{eur(eu):>9} ({eur(eu0):>9}) | {lq:>8} ({lq0:>8})")

    print("\n=== Contrôles de la proposition ===")
    plates = [(t, pid) for t, pid, *_ in ra["log"] if pid != "LookCounter"]
    a1 = plates[0][0]
    chk("1er achat en 15 s au plus (payé par les 180 € du départ)", a1 <= 15, mmss(a1))
    n3 = sum(1 for t, _ in plates if t <= 180)
    n3b = sum(1 for t, pid, *_ in rb["log"] if t <= 180)
    chk("6 à 8 plaques achetées à 3:00 (sans la 1re amélioration)", 6 <= n3 <= 8, f"{n3} (avant : {n3b})")
    ts = sorted(set(x for x in ra["rewards"] if a1 <= x <= 180))
    gaps = [y - x for x, y in zip(ts, ts[1:])]
    avg = (ts[-1] - ts[0]) / max(1, len(ts) - 1)
    chk("0:12-3:00 : une petite récompense (achat ou « +€ » d'un client) toutes les 20 s en moyenne, jamais plus de 30 s",
        avg <= 20 and max(gaps) <= 30, f"moyenne {avg:.1f} s, plus long {max(gaps)} s")
    # v1.4 (2026-12-10) : seuil de temps mort de 15 s sur toutes les 3 premières minutes (v1.3 : 25 s de 0:42 à 1:07).
    g13 = early_gaps(r13)
    chk("1er achat -> 3:00 : aucune attente > 15 s entre deux récompenses (achat, client encaissé, prime)",
        max(gaps) <= 15, f"plus long {max(gaps)} s ; attentes > 12 s : {[g for g in gaps if g > 12]} "
        f"(v1.3 : plus long {max(g13)} s, {[g for g in g13 if g > 12]})")
    # Variantes de joueur (plus rapide, plus lent) : le 4e client arrive à heure fixe, le client de Welcome3 suit l'achat.
    rob = []
    saved = (PAD_S, COUNTER_WALK_S)
    for ps, cw in ((3, 2), (5, 4), (6, 5)):
        globals()["PAD_S"], globals()["COUNTER_WALK_S"] = ps, cw
        rv, rv13 = simulate(build_scenario(cfg, pads, after=True)), simulate(v13)
        rob.append((ps, cw, max(early_gaps(rv)), max(early_gaps(rv13)), rv["lost_counter"] + rv["lost_rental"]))
    globals()["PAD_S"], globals()["COUNTER_WALK_S"] = saved
    chk("variantes (plaque 3/5/6 s, marche 2/4/5 s) : aucune attente > 16 s avant 3:00, aucun client perdu",
        all(g <= 16 and lost == 0 for _, _, g, _, lost in rob),
        " ; ".join(f"{ps}/{cw} s : {g} s (v1.3 {g0} s)" for ps, cw, g, g0, _ in rob))
    lea = ra["events"].get("Léa")
    # v1.4 : 1:50 au lieu de 2:00. Le client envoyé à l'achat de Welcome3 apporte 5 € avant Léa (30 €, prix validé
    # DEC-110, inchangé) : Léa arrive 13 s plus tôt (2:10 -> 1:57). Aucun achat entre Welcome3 et Léa pour compenser.
    chk("Léa entre 1:50 et 2:30 (30 €)", lea is not None and 110 <= lea <= 150,
        f"{mmss(lea)} (avant : {mmss(rb['events'].get('Léa'))} ; v1.2 : {mmss(r12['events'].get('Léa'))} ; "
        f"v1.3 : {mmss(r13['events'].get('Léa'))})")
    # v1.3 (constat du Lead, 2026-12-10) : de Welcome3 à Léa, le joueur économise au guichet ; chaque attente entre deux
    # récompenses (client encaissé ou achat) doit rester sous le seuil de temps mort de 15 s. v1.4 : l'exception de la
    # 1re attente (16 s en v1.3) est supprimée grâce au client envoyé à l'achat de Welcome3.
    gw, gw12 = window_gaps(ra), window_gaps(r12)
    after_arr = BASE_ARRIVALS * math.prod(1 + PROPOSAL["arrivals"][f"Welcome{i}"] for i in (1, 2, 3))
    chk("après Welcome3 : un client toutes les 14 s au plus (arrivées ≥ 4,3/min)", 60 / after_arr <= 14,
        f"{after_arr:.2f}/min, un client toutes les {60 / after_arr:.1f} s (v1.2 : "
        f"{60 / (BASE_ARRIVALS * 1.33 ** 3):.1f} s)")
    chk("de Welcome3 à Léa : aucune attente > 15 s", bool(gw) and all(g <= 15 for g in gw),
        f"{gw} s (v1.3 : {window_gaps(r13)} s ; v1.2 : {gw12} s)")
    v5 = math.prod(1 + PROPOSAL["arrivals"][f"Welcome{i}"] for i in range(1, 6))
    chk("station identique à la v1.2 dès Welcome5 : 5 premiers panneaux = 1,33³ × 1,2592² à 0,01 % près",
        abs(v5 / (1.33 ** 3 * 1.2592 ** 2) - 1) <= 1e-4, f"{v5:.5f} contre {1.33 ** 3 * 1.2592 ** 2:.5f}")
    look_cfg = config_counter_look()
    chk("Config ↔ simulation : apparence v2 du guichet (LOOK_TARGETS Counter) = prix simulé",
        look_cfg == PROPOSAL["look_cents"], f"Config {look_cfg} centimes, simulation {PROPOSAL['look_cents']}")
    # v1.4 : les clients de l'ouverture et celui de Welcome3 sont du code (Lead). Tant qu'ils ne sont pas posés, la
    # ligne est affichée « EN ATTENTE » sans compter comme un échec ; une fois posés, elle devient un contrôle.
    code_open, code_burst = code_opening_skiers()
    if code_open == PROPOSAL["opening"] and code_burst == PROPOSAL["bursts"]["Welcome3"]:
        chk("code ↔ simulation : WelcomeRules.OpeningSkiers et PadSkiers.Welcome3 = clients simulés", True,
            f"{code_open} ; {code_burst}")
    elif code_open == [6, 14, 22] and code_burst is None:
        print(f" [EN ATTENTE du Lead] WelcomeRules.OpeningSkiers = {code_open} (simulation {PROPOSAL['opening']}) ; "
              f"PadSkiers.Welcome3 absent (simulation {PROPOSAL['bursts']['Welcome3']}) : ACCUEIL_10_MIN §14")
    else:   # posé à moitié ou avec d'autres valeurs : échec
        chk("code ↔ simulation : WelcomeRules.OpeningSkiers et PadSkiers.Welcome3 = clients simulés", False,
            f"code {code_open} ; {code_burst} ; simulation {PROPOSAL['opening']} ; {PROPOSAL['bursts']['Welcome3']}")
    ms = PROPOSAL["manual_s"]
    chk("Léa à 60-70 % de la cadence du joueur à la main", 0.60 <= LEA_PER_MIN / (60 / ms) <= 0.70,
        f"{LEA_PER_MIN} / {60 / ms:.0f} par min = {LEA_PER_MIN / (60 / ms):.1%} ; joueur au guichet : "
        f"{LEA_PER_MIN} + {60 / ms:.0f} = {LEA_PER_MIN + 60 / ms:.0f} clients/min")
    look = ra["events"].get("1re amélioration (guichet)")
    chk("1re amélioration (apparence du guichet) entre 2:20 et 3:00", look is not None and 140 <= look <= 180, mmss(look))
    rep = ra["events"].get("grande réparation 1/3, 2/3, 3/3") or []
    # v1.3 (2026-12-10) : seuil 6:30 -> 6:10. Des clients plus serrés entre Welcome3 et Welcome5 avancent la réparation
    # d'environ 20 s (6:34 -> 6:15, apparition à 28 studs comprise) malgré le guichet à 20 € ; la gare reste avant 8:00.
    chk("grande réparation vers 6-9 min : 1re plaque après 6:10, 3e avant 9:00", len(rep) == 3 and rep[0] >= 370
        and rep[-1] <= 540, f"{mmss(rep)} (v1.2 : {mmss(r12['events'].get('grande réparation 1/3, 2/3, 3/3'))} ; "
        f"v1.3 : {mmss(r13['events'].get('grande réparation 1/3, 2/3, 3/3'))})")
    rep13 = r13["events"].get("grande réparation 1/3, 2/3, 3/3") or []
    chk("v1.4 : réparation et carnet à ±5 s de la v1.3 (les 10 € des 2 clients ajoutés sont repris)",
        len(rep13) == 3 and all(abs(a - b) <= 5 for a, b in zip(rep, rep13)) and ra["carnet"] is not None
        and r13["carnet"] is not None and abs(ra["carnet"] - r13["carnet"]) <= 5,
        f"réparation {mmss(rep)} contre {mmss(rep13)} ; carnet {mmss(ra['carnet'])} contre {mmss(r13['carnet'])}")
    pre = after["work"][:after["work"].index(REPAIR[-1]) + 1]
    bad = [pid for pid in pre if pid not in TEACHING]
    chk("avant la fin de la réparation, la voie Work n'a que des plaques qui apprennent une base", not bad, ", ".join(bad))
    chk("voie Small (décor) cachée jusqu'à la fin de la réparation ; aucun décor acheté avant",
        all(after["by_id"][sid].get("requires") == [REPAIR[-1]] for sid in SMALL_IDS)
        and not any(pid in SMALL_IDS for t, pid, *_ in ra["log"] if t <= rep[-1]))
    pre_t = rep[-1] if rep else 600
    no_pre = [x for x in ra["nothing"] if x < pre_t]
    chk("de 1:00 à la réparation, l'argent ne s'entasse pas : jamais plus de 10 s avec 10 € de plus que la plaque suivante",
        ra["max_hoard"] <= 10, f"plus longue durée {ra['max_hoard']} s ; secondes sans rien d'abordable : {len(no_pre)}")
    chk("aucun client perdu au guichet avant 5:00 (capacité)", ra["lost_before_5"] == 0, f"{ra['lost_before_5']}")
    chk("aucun client perdu au guichet jusqu'au carnet ; débit du guichet > arrivées à chaque minute",
        ra["lost_counter"] == 0 and all(gu == 0 or gu > ar for _, ar, _, gu, *_ in ra["minutes"]),
        f"perdus {ra['lost_counter']}, attente max {ra['max_wait']} s")
    chk("aucun client perdu faute de location (clients de l'ouverture équipés)", ra["lost_rental"] == 0,
        f"{ra['lost_rental']} (avant : {rb['lost_rental']})")
    gift = ra["events"].get("cadeau du jour (20 €)")
    chk("cadeau du jour 1 (20 €) à la fin de l'accueil, après la cinématique de la réparation",
        gift is not None and bool(rep) and gift >= rep[-1] + REPAIR_CINEMATIC_S, mmss(gift))
    prod = math.prod(1 + v for v in PROPOSAL["arrivals"].values())
    chk("« Faire venir du monde » : produit des 10 plaques = 1,28¹⁰ à 0,05 % près", abs(prod / 1.28 ** 10 - 1) <= 5e-4,
        f"{prod:.4f} contre {1.28 ** 10:.4f}")
    same_state = all(ra[k] == rb[k] for k in ("rental_price", "cafe", "staff")) and \
        abs(ra["lift_mult"] - rb["lift_mult"]) < 1e-9 and ra["bought"] == rb["bought"] and \
        abs(ra["arr_mult"] / rb["arr_mult"] - 1) <= 5e-4
    chk("au carnet, la station est la même (43 plaques, arrivées à 0,05 % près, téléski, guichet, prix)", same_state)
    chk("carnet d'Émile à ±30 s de l'actuel (la courbe B démarre au même endroit)",
        ra["carnet"] is not None and rb["carnet"] is not None and abs(ra["carnet"] - rb["carnet"]) <= 30,
        f"{mmss(ra['carnet'])} contre {mmss(rb['carnet'])}")
    tot_a = sum(p["price"] for p in after["by_id"].values())
    tot_b = sum(p["price"] for p in before["by_id"].values())
    offered = [i for i in ("OpenSlope", "OpenTBar") if after["by_id"][i]["price"] == 0]
    # v1.4 : 929,80 € -> 934,80 € (Welcome2 12 -> 17 €, payée par le 4e client de l'ouverture).
    chk("plaques payées par le joueur = 934,80 € (929,80 € + 5 € sur Welcome2) ; plaques 1 et 2 offertes, départ 10 €",
        tot_a == 93480 and tot_b == 110140 and offered == ["OpenSlope", "OpenTBar"],
        f"{eur(tot_a)} ; coût des plaques offertes : {eur(PROPOSAL['start_cents'] - (START_CENTS - 17160))} de plus en poche")
    lines_ok = all(v == sorted(v) for v in after["lines"].values())
    chk("lignes d'amélioration toujours croissantes (Ads, Poles, Cable, Motor)", lines_ok)
    prm = PROPOSAL["primes"]
    chk("primes des objectifs : même total pendant l'accueil (déplacées, pas ajoutées)",
        sum(prm.values()) == sum(PRIMES.values()), f"{eur(sum(prm.values()))}")
    if VERBOSE:
        print("\n Lignes changées :")
        for key, v in after["lines"].items():
            if v != before["lines"][key]:
                print(f"   {key[0]}.{key[1]} : {before['lines'][key][:5]} -> {v[:5]}")
    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
