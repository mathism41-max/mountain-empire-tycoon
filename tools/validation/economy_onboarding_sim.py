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

Section 5 (2026-12-11) : NOUVEAU DÉBUT (DEC-137, DEC-139, DEC-140), simulé à part (ns_*), avec la position du joueur,
la cinématique avant le téléski, Léa à 10-12 min et 3 profils ; contrôle Config <-> simulation de
src/shared/Config/EconomyNewStart.luau (lu seulement si Features.NewStart). Les fonctions ci-dessus ne changent pas.
Référence : docs/design/NOUVEAU_DEBUT_ECONOMIE.md.

DEC-162 (2026-12-12, test PS5 des cousins) : coup de pouce de l'ouverture (facteur sur la recette d'un client, lu au
niveau de l'arche : NS_PROPOSAL["welcome"] = Config/EconomyNewStart.WelcomeBoost), 7 prix de bâtiments et buvette
avancée ; avant/après contre NS_BEFORE_162 et contrôles « DEC-162 » (NOUVEAU_DEBUT_ECONOMIE §12).

DEC-163 (2026-12-12) : part automatique au guichet (NS_PROPOSAL["auto"] = Config/EconomyNewStart.AutoShare), versée à
l'arrivée, le reste à l'encaissement ; avant Léa, file plafonnée à 12 sans pause des arrivées ; 3 joueurs (sert tout,
la moitié, jamais) ; €/s par plaque (ns_pad_income = Config/EconomyNewStart.PadIncomePerSecond) ; avant/après contre
NS_BEFORE_163 et contrôles « DEC-163 » (NOUVEAU_DEBUT_ECONOMIE §13).

Léa vers 6 min (2026-12-12, demande du créateur : « un tout petit peu plus tôt », ni 2:30 ni 10:20) : Léa (HireTickets)
avancée après le comptoir du café et Welcome8, 7 000 € ; location niveau 2 à 9 500 € ; avant/après contre
NS_BEFORE_LEA6 et contrôles « Léa vers 6 min » (NOUVEAU_DEBUT_ECONOMIE §13.8).

DEC-165 (2026-12-12, test PS5 du créateur à midi : « 1re amélioration du téléski en plaque vers 2-3 min ») : TBar1
(« Perches rapprochées », 500 €, débit du téléski +25 %) avancée juste après Welcome2 ; location 5 000 -> 4 750 € et
2e guichet 13 000 -> 14 500 € (seule combinaison trouvée qui garde les 62 contrôles d'avant) ; avant/après contre
NS_BEFORE_165 et contrôles « DEC-165 » (NOUVEAU_DEBUT_ECONOMIE §13.9).

DEC-166 (créateur, 2026-12-12 13 h 27) : 2e guichet juste après le carnet ; TBar1 seule plaque du téléski, TBar2 à TBar8
hors de l'ordre (le jeu les coupe du Réveil : menu Améliorer de la fiche). Modèle : rangs de ligne (ns_line_prereq) et
joueur de référence qui ouvre la fiche quand la file du téléski atteint NS_MENU_REF skieurs (bornes : dès qu'il peut,
jamais) ; les 6 contrôles qui fixent l'heure du carnet comparent à leurs références mises dans la structure d'aujourd'hui
(ns_now) ; avant/après contre NS_BEFORE_166 et contrôles « DEC-166 » (NOUVEAU_DEBUT_ECONOMIE §13.10).
"""

from __future__ import annotations

import math
import os
import random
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


# ===========================================================================
# 5. NOUVEAU DÉBUT (DEC-137, DEC-139, DEC-140) : OpenSlope, Welcome1, café, guichet, cinématique, téléski
# ===========================================================================
# Ajouté le 2026-12-11 (game-economy-designer). Références : docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md §2 (positions) et
# §4 (heures) ; docs/design/NOUVEAU_DEBUT_ECONOMIE.md (choix et chiffres). La simulation historique ci-dessus (simulate,
# PROPOSAL, build_scenario) n'est PAS modifiée : 5 autres scripts l'importent, et c'est toujours le jeu tant que
# Features.NewStart = false.
#
# Différences de modèle avec la simulation historique :
# - le joueur a une POSITION (mètres du §2.1) et marche à 8 m/s (Movement.BaseWalkSpeed, 20 studs/s) avec 15 % de
#   détour (sapin, feu, file : HYPOTHÈSE) ; chaque achat coûte buy_s secondes (plaque ou fiche, plus la scène de 2 s) ;
# - les arrivées démarrent à Welcome1 (navette) ; les 4 skieurs de l'ouverture aussi (6, 14, 22, 38 s de marche) ;
# - la cinématique part au servedAfter-ième client encaissé après le café, au plus tard latestSecondsAfter s après le
#   café, et dans tous les cas à latestSessionSeconds ; OpenTBar est ACCORDÉ à sa fin (prime « Ouvre ta station ») ;
# - le téléski est fermé avant : les skieurs paient au guichet et attendent à la gare (aucun effet sur l'argent) ;
# - avant la location : skieurs sans skis « équipés » (forfait seul) ou qui repartent (variante) ;
# - Léa n'arrive qu'à sa place dans l'ordre conseillé (DEC-137 point 8 : 10-12 min ; vers 6 min depuis la demande du
#   créateur du 2026-12-12, §13.8) ; avant elle, file plafonnée à 12 (DEC-163) ; la Fête x2 (300 s) part à l'achat du
#   carnet (Daily.FirstPartyAtNotebook).
NS_SPOTS = {  # point où le joueur se tient pour agir (m) ; centres du §2.1, décalés vers la place pour les façades
    "Spawn": (20.0, -98.0), "OpenSlopePad": (20.0, -93.0), "SkiersPad": (8.5, -79.0), "Cafe": (41.0, -60.0),
    "CounterMat": (20.0, -34.0), "Rental": (36.0, -42.0), "LiftBottom": (20.0, -21.0), "Buvette": (-1.0, -60.0),
    "Bench": (13.0, -63.0),
}
NS_WALK_MPS, NS_DETOUR = 8.0, 1.15
NS_ARRIVE_S = 6          # apparition et réplique N1 de Marcel : le joueur bouge à 0:06
NS_CINE_S = 47           # maintien R2 3 s + « L'héritage » 44 s
NS_CINE_SKIP_S = 13      # joueur rapide : maintien 3 s, 10 s regardées, puis saut
NS_GRANT_S = 3           # OpenTBar accordé, réplique N6
NS_LOOK_AFTER_HIRE_S = 20
NS_PARTY_S = 300
NS_T_MAX = 25 * 60
NS_LEAD = {"OpenSlope": 8, "Welcome1": 12, "CafeCrepes": 56, "Counter": 93, "CinematicStart": 95, "LiftOpen": 142}
NS_LOC = {"OpenSlope": "OpenSlopePad", "Notebook": "Bench", "Buvette": "Buvette", "HireTickets": "CounterMat",
          "CashRegister": "CounterMat", "PayTerminal": "CounterMat", "SecondCounter": "CounterMat",
          "LookCounter": "CounterMat", "RentalCabin": "Rental", "NewSkis": "Rental", "RentalLevel2": "Rental",
          "CafeCrepes": "Cafe", "CafeCounter": "Cafe", "CafeStove": "Cafe", "Garage": "LiftBottom",
          "GroomerRestart": "LiftBottom"}
NS_LOC.update({f"Welcome{i}": "SkiersPad" for i in range(1, 11)})
NS_LOC.update({f"TBar{i}": "LiftBottom" for i in range(1, 9)})
# Buvette (plaque à droite, §2.1) = petit endroit EXISTANT MulledWineStand (SmallSpots : part 25 points, 400 € la vente) :
# aucun nouvel identifiant sauvegardé. Prix de pose : NS_PROPOSAL (Config actuelle : 30 000 €).
NS_BUVETTE_SHARE, NS_BUVETTE_PRICE = 25, 400
NS_PROFILES = {  # buy_s : secondes par achat ; speed : facteur de marche ; carousel ; cine : durée vécue ; think : pause
    "moyen": dict(buy_s=3, speed=1.0, carousel=20, cine=NS_CINE_S, think=0),
    "rapide": dict(buy_s=2, speed=1.0, carousel=5, cine=NS_CINE_SKIP_S, think=0),
    "flâneur": dict(buy_s=5, speed=0.75, carousel=20, cine=NS_CINE_S, think=3),
}
# Proposition retenue (NOUVEAU_DEBUT_ECONOMIE.md) : option a, prime du café lissée, skieurs équipés avant la location.
# DEC-162 (2026-12-12, test PS5 des cousins : « argent ×2 au début ») : coup de pouce de l'ouverture (« welcome »), prix
# de 7 bâtiments et buvette avancée après CafeCounter. NS_BEFORE_162 garde la proposition d'avant pour l'avant/après.
NS_PROPOSAL = {
    "start": 1000,                       # Economy.StartingBalance, inchangé (option c écartée)
    # DEC-163 (2026-12-12) : part AUTOMATIQUE de la recette d'un client, versée quand il arrive au guichet, même si
    # personne ne sert ; le service (joueur ou Léa) verse le reste. Avant Léa, la file ne met plus les arrivées en pause :
    # quand elle dépasse QUEUE_PAUSE (12), le plus ancien client part skier avec la seule part automatique.
    # Config/EconomyNewStart.AutoShare.
    "auto": 0.4,
    "auto_wait": 0,                      # 0 = file plafonnée (retenu) ; > 0 = délai d'attente (variante écartée)
    # DEC-162 : facteur sur la recette d'un client, par niveau de l'arche 0 à 10 (Welcome1 à Welcome10 achetées) ; 1 dès
    # le carnet. Il ne baisse qu'à l'achat d'une plaque de l'arche, qui garde un gain net >= +5 % (contrôle DEC-162).
    # Accélération du 2026-12-12 soir (créateur, après le test à 3 : « gagner plus dès le début ») : la baisse du coup de
    # pouce disparaît (×2 reste ×2 jusqu'au carnet puis après lui, voir "spend") ; avant : 2,0 -> 1,0 sur l'arche.
    "welcome": [2.0, 2.0, 1.9, 1.8, 1.72, 1.65, 1.5, 1.35, 1.2, 1.1, 1.0],
    # Accélération du 2026-12-12 soir : facteur PERMANENT ×2 sur la recette de chaque client (produit, avant et après le
    # carnet ; la Fête, le coup de pouce, le pourboire et le car doré s'appliquent par-dessus). Config/EconomyNewStart.
    # SpendFactor (champ nouveau, à brancher par le Lead dans CustomerSpend.Factor et CustomerSpend.Permanent).
    "spend": 2.0,
    # Café 2 500 -> 3 000 € (DEC-162 : 3 clients payés double au lieu de 5) ; buvette = MulledWineStand, 9 000 €
    # (DEC-143 point 1) -> 11 500 € (DEC-162) ; location, poêle, location niveau 2, Léa et 2e guichet : surplus du coup
    # de pouce absorbé pour garder le carnet à la même heure. Arche et pastilles de ligne : prix de la Config.
    # DEC-163 : location 2 500 -> 5 000 € (la part automatique arrive avant le service : le joueur qui sert a plus en
    # poche à la fin du carrousel ; salve <= 3 achats, carnet à l'heure) ; poêle 8 500 -> 8 000 € (garde l'attente
    # avant la buvette sous 45 s). Buvette 11 500 € inchangée (DEC-163 point 1).
    # Léa vers 6 min (créateur, 2026-12-12) : Léa 11 500 -> 7 000 € (le plus gros achat depuis le début : une vraie
    # étape) ; location niveau 2 10 000 -> 9 500 € (garde l'attente devant elle sous 45 s, 49 s sinon) ; 2e guichet
    # 14 500 -> 13 000 € (l'apparence du guichet, LookCounter, proposée 20 s après Léa, s'achète vers 6:16 au lieu de
    # 10:42 : l'attente devant le 2e guichet passait de 44 à 57 s ; 48 s ainsi, carnet toujours après 12:00). §13.8.
    # DEC-165 (2026-12-12, TBar1 avancée après Welcome2) : location 5 000 -> 4 750 € (paie la moitié des 500 € de TBar1
    # avancée) et 2e guichet 13 000 -> 14 500 € (sa valeur de DEC-162 ; sans lui, le flâneur, qui ne fait plus l'aller-
    # retour arche -> téléski -> arche, prend son carnet 43 s plus tôt que la référence d'avant DEC-162, tolérance 30 s).
    # Recherche sur grille (location 4 000-5 750, poêle 7 500-8 750, 2e guichet 13 000-15 000, location niv. 2
    # 9 000-10 500 ; buvette 11 500 et Léa 7 000 fixées par le créateur, jamais touchées) : seule combinaison qui passe
    # les 62 contrôles avec TBar1 avant 3:00 pour le joueur qui sert la moitié (NOUVEAU_DEBUT_ECONOMIE §13.9).
    "pad_prices": {"CafeCrepes": 3000, "Buvette": 11500, "RentalCabin": 4750, "CafeStove": 8000, "RentalLevel2": 9500,
                   "HireTickets": 7000, "SecondCounter": 14500},
    # Primes (Economy.Objectives) : le café passe de 4 000 à 1 500 € pour un nouveau départ (lissage de la salve) ;
    # les 2 500 € retirés vont à l'embauche de Léa (« Embauche ta 1re employée », nouvel objectif) : total inchangé.
    # Validé par le créateur (DEC-143 point 2).
    "primes": {"OpenSlope": 500, "LiftOpen": 1000, "RentalCabin": 500, "CafeCrepes": 1500, "HireTickets": 2500},
    # WelcomeRules.OpeningSkiers, déclenchés par Welcome1 au lieu d'OpenTBar ; 4e skieur 38 -> 36 s (creux de 16 s).
    "opening": [6, 14, 22, 36],
    # WelcomeRules.PadSkiers : Welcome3 inchangé ; + 1 skieur envoyé par la réparation du café (20 s de marche) : le
    # 1er client du café, qui déclenche la cinématique (2e client encaissé après le café).
    "bursts": {"Welcome3": [8], "CafeCrepes": [20]},
    # DEC-163 : 2 -> 3 clients encaissés après le café. La part automatique du 3e client de l'ouverture paie le café avant
    # qu'il soit servi : il est encaissé APRÈS le café et déclencherait la cinématique 10 s trop tôt (0:53).
    "trigger": {"servedAfter": 3, "latestSecondsAfter": 40, "latestSessionSeconds": 130},
    "equipped_before_rental": True,    # avant la location, les skieurs arrivent avec leurs skis (forfait seul)
    # Avant la fin de la cinématique, seules les 3 premières plaques existent (« before_lift ») : la Lueur mène ensuite
    # au guichet. Léa vers 6 min (créateur, 2026-12-12) : Léa (HireTickets) passe juste après le comptoir du café et
    # Welcome8 (avancée aussi), avant la buvette ; avant : après le 2e niveau de la location (10:21). §13.8.
    "before_lift": ["OpenSlope", "Welcome1", "CafeCrepes"],
    # DEC-165 : TBar1 (1re amélioration du téléski, plaque au sol à la gare aval) juste après Welcome2 (avant : après
    # Welcome3, 3:00 pour le moyen, 3:30 pour celui qui sert la moitié).
    # DEC-166 (créateur, 2026-12-12 13 h 27) : TBar1 est la SEULE plaque du téléski ; TBar2 à TBar8 (y compris la
    # réparation TBar7, TBar8, TBar6) sortent de l'ordre, toutes ensemble pour garder les rangs de ligne
    # (NewStartProgression les coupe du Réveil : menu Améliorer de la fiche, joueur NS_MENU_REF) ; 2e guichet
    # (SecondCounter) juste APRÈS le carnet (temps mort de 11 min, COURBE_EUROS_PAR_SECONDE §3). §13.10.
    "order": ["OpenSlope", "Welcome1", "CafeCrepes", "RentalCabin", "Welcome2", "TBar1", "Welcome3", "Welcome4",
              "Welcome5", "Welcome6", "Welcome7", "CafeCounter", "Welcome8", "HireTickets", "Buvette", "NewSkis",
              "CafeStove", "Welcome9", "RentalLevel2", "CashRegister", "PayTerminal", "Welcome10", "Notebook",
              "SecondCounter"],
    "after_notebook": ["Garage", "GroomerRestart"],   # « dameuse hors du début » (plan §1 point 13)
}
# Avant DEC-166 (Config du 2026-12-12 après DEC-165, commit 686484d9) : téléski TBar2 à TBar8 dans l'ordre, 2e guichet
# avant le carnet. Mêmes prix. Figé ici (référence de l'avant/après DEC-166).
NS_BEFORE_166 = {
    "order": ["OpenSlope", "Welcome1", "CafeCrepes", "RentalCabin", "Welcome2", "TBar1", "Welcome3", "Welcome4",
              "TBar2", "TBar3", "Welcome5", "TBar4", "Welcome6", "TBar5", "Welcome7", "CafeCounter", "Welcome8",
              "HireTickets", "Buvette", "NewSkis", "TBar7", "TBar8", "TBar6", "CafeStove", "Welcome9", "RentalLevel2",
              "CashRegister", "SecondCounter", "PayTerminal", "Welcome10", "Notebook"],
}
NS_LIFT_MENU_IDS = ("TBar2", "TBar3", "TBar4", "TBar5", "TBar6", "TBar7", "TBar8")
assert sorted(NS_BEFORE_166["order"]) == sorted(NS_PROPOSAL["order"] + list(NS_LIFT_MENU_IDS))


def ns_now(ref):
    """DEC-166 : une référence d'avant, mise dans la structure du jeu d'aujourd'hui (pastilles TBar2 à TBar8 hors de
    l'ordre, achetées par la fiche ; 2e guichet juste après le carnet). Ses prix, son coup de pouce, sa part automatique et
    la place de Léa restent les siens : les contrôles « la suite ne change pas » mesurent toujours l'effet de CETTE
    décision-là, dans le jeu tel qu'il est."""
    order = [p for p in ref.get("order", NS_PROPOSAL["order"]) if p not in NS_LIFT_MENU_IDS + ("SecondCounter",)]
    i = order.index("Notebook")
    return {**ref, "order": order[:i + 1] + ["SecondCounter"] + order[i + 1:]}
# Avant DEC-165 (Config du 2026-12-12 après « Léa vers 6 min », commit 73adde2f) : TBar1 après Welcome3, location
# 5 000 €, 2e guichet 13 000 €. Figé ici (référence de l'avant/après DEC-165).
NS_BEFORE_165 = {
    "pad_prices": {**NS_PROPOSAL["pad_prices"], "RentalCabin": 5000, "SecondCounter": 13000},
    "order": ["OpenSlope", "Welcome1", "CafeCrepes", "RentalCabin", "Welcome2", "Welcome3", "TBar1", "Welcome4",
              "TBar2", "TBar3", "Welcome5", "TBar4", "Welcome6", "TBar5", "Welcome7", "CafeCounter", "Welcome8",
              "HireTickets", "Buvette", "NewSkis", "TBar7", "TBar8", "TBar6", "CafeStove", "Welcome9", "RentalLevel2",
              "CashRegister", "SecondCounter", "PayTerminal", "Welcome10", "Notebook"],
}
assert sorted(NS_BEFORE_165["order"]) == sorted(NS_BEFORE_166["order"])
# Ordre de DEC-162 et DEC-163 (Config du 2026-12-12 jusqu'à « Léa vers 6 min ») : Léa après le 2e niveau de la location.
# Figé ici pour que les références historiques ci-dessous ne suivent pas l'ordre retenu.
NS_ORDER_163 = ["OpenSlope", "Welcome1", "CafeCrepes", "RentalCabin", "Welcome2", "Welcome3", "TBar1", "Welcome4",
                "TBar2", "TBar3", "Welcome5", "TBar4", "Welcome6", "TBar5", "Welcome7", "CafeCounter", "Buvette",
                "Welcome8", "NewSkis", "TBar7", "TBar8", "TBar6", "CafeStove", "Welcome9", "RentalLevel2",
                "HireTickets", "CashRegister", "SecondCounter", "PayTerminal", "Welcome10", "Notebook"]
assert sorted(NS_ORDER_163) == sorted(NS_BEFORE_166["order"])
# Avant DEC-162 (Config du 2026-12-11, DEC-143) : référence de l'avant/après et des contrôles « la suite ne change pas ».
NS_BEFORE_162 = {
    "spend": 1.0,   # aucun facteur permanent avant l'accélération du 12/12 au soir (idem NS_BEFORE_163, NS_BEFORE_SOIR)
    "welcome": None,
    "auto": None,
    "trigger": {"servedAfter": 2, "latestSecondsAfter": 40, "latestSessionSeconds": 130},
    "pad_prices": {"CafeCrepes": 2500, "Buvette": 9000},
    "order": [p for p in NS_ORDER_163 if p != "Buvette"][:21] + ["Buvette"]
    + [p for p in NS_ORDER_163 if p != "Buvette"][21:],
}
assert NS_BEFORE_162["order"][20:22] == ["TBar6", "Buvette"]
assert NS_BEFORE_162["order"][24:26] == ["RentalLevel2", "HireTickets"]
# Avant DEC-163 (Config du 2026-12-12 matin, DEC-162) : tout au service, file en pause à 12 avant Léa.
NS_BEFORE_163 = {
    "spend": 1.0,
    "auto": None,
    "pad_prices": {"CafeCrepes": 3000, "Buvette": 11500, "RentalCabin": 2500, "CafeStove": 8500, "RentalLevel2": 10000,
                   "HireTickets": 11500, "SecondCounter": 14500},
    "welcome": [2.0, 2.0, 1.9, 1.8, 1.72, 1.65, 1.5, 1.35, 1.2, 1.1, 1.0],
    "trigger": {"servedAfter": 2, "latestSecondsAfter": 40, "latestSessionSeconds": 130},
    "order": NS_ORDER_163,
}
# Avant « Léa vers 6 min » (Config du 2026-12-12 après DEC-163, commit c6831e45) : Léa à 11 500 € après le 2e niveau de
# la location (10:21 pour le joueur qui sert tout, 24:24 pour celui qui ne sert jamais). Le reste = NS_PROPOSAL.
NS_BEFORE_LEA6 = {
    # DEC-165 : location figée à 5 000 € (sa valeur de ce moment ; NS_PROPOSAL passe à 4 750 €).
    "pad_prices": {**NS_PROPOSAL["pad_prices"], "RentalCabin": 5000, "HireTickets": 11500, "RentalLevel2": 10000,
                   "SecondCounter": 14500},
    "order": NS_ORDER_163,
}


# Avant l'accélération du 2026-12-12 soir (Config du commit c5b04519) : aucun facteur permanent, coup de pouce 2,0 -> 1,0
# sur l'arche. Mêmes prix, même ordre. Référence de l'avant/après (ns_soir_checks). Les références NS_BEFORE_165,
# NS_BEFORE_166 et NS_BEFORE_LEA6 (sans "spend" ni "welcome") prennent l'accélération de ce soir : elles mesurent toujours
# l'effet de LEUR décision, dans le jeu tel qu'il est. NS_BEFORE_162 et NS_BEFORE_163 restent sans elle (spend 1,0).
NS_BEFORE_SOIR = {"spend": 1.0, "welcome": [2.0, 2.0, 1.9, 1.8, 1.72, 1.65, 1.5, 1.35, 1.2, 1.1, 1.0]}


def ns_dist(a, b):
    (x1, z1), (x2, z2) = NS_SPOTS[a], NS_SPOTS[b]
    return math.hypot(x2 - x1, z2 - z1) * NS_DETOUR


def ns_line_prereq(pads):
    """Pastilles d'AVANT sur la même ligne du même objet (PadRules.Rank) : une plaque de rang k achète la k-ième pastille
    de sa ligne. TBar7 (Poles, rang 3) demande TBar1 et TBar4 ; TBar8 (Cable, 2) demande TBar3 ; TBar6 (Motor, 3)
    demande TBar2 et TBar5. Pour les ordres où chaque ligne est déjà dans l'ordre de ses rangs, aucun effet."""
    seen, out = {}, {}
    for p in pads:
        if p.get("effect") == "Step" and p.get("line"):
            key = (p.get("target"), p["line"])
            out[p["id"]] = list(seen.get(key, []))
            seen.setdefault(key, []).append(p["id"])
    return out


# DEC-165 suite (créateur, 2026-12-12 13 h 27) : TBar2 à TBar5 ne sont plus dans l'ordre des plaques ; elles restent
# achetables par la flèche « Améliorer » de la fiche du téléski. Joueur de RÉFÉRENCE : il ouvre la fiche quand la file
# du téléski se voit (NS_MENU_REF skieurs ou plus qui attendent à la gare aval) et achète la pastille suivante s'il en a
# les moyens (après TBar1, plaque au sol à la gare, qui lui a montré la fiche). Borne pessimiste : menu = None (jamais
# par la fiche ; il les paie seulement quand la réparation les demande, rangs de ligne ci-dessus).
NS_MENU_REF = 6
NS_MENUS = (("file >= 4", 4), ("file >= 6 (référence)", 6), ("file >= 8", 8), ("jamais par la fiche", None))


def ns_scenario(pads, **over):
    """Scénario du nouveau début : NS_PROPOSAL, éventuellement modifié (variantes a, b, c, location)."""
    prop = {**NS_PROPOSAL, **{k: v for k, v in over.items() if k not in ("profile", "serve", "menu")}}
    by_id = {p["id"]: dict(p) for p in pads}
    by_id["Buvette"] = {"id": "Buvette", "lane": "Work", "effect": "Build", "target": "MulledWineStand", "price": 0}
    by_id["LookCounter"] = {"id": "LookCounter", "lane": "Work", "effect": "Look", "target": "Counter",
                            "price": PROPOSAL["look_cents"]}
    for pid, v in prop["pad_prices"].items():
        by_id[pid]["price"] = v
    planned = set(prop["order"]) | set(prop["after_notebook"])
    menu_ids = [p["id"] for p in pads if p.get("effect") == "Step" and p.get("target") == "TBar"
                and p["id"] not in planned]
    return {"prop": prop, "by_id": by_id, "profile": NS_PROFILES[over.get("profile", "moyen")],
            "serve": over.get("serve", "tout"), "menu": over.get("menu", NS_MENU_REF), "menu_ids": menu_ids,
            "prereq": ns_line_prereq(pads)}


def ns_simulate(sc):
    prop, by_id, pf = sc["prop"], sc["by_id"], sc["profile"]
    order = list(prop["order"]) + list(prop["after_notebook"])
    PR = prop["primes"]
    trig = prop["trigger"]
    st = {"money": prop["start"], "earned": 0, "primes": 0, "served": 0, "hand": 0, "after_cafe": 0, "auto": 0,
          "unserved": 0, "unserved_hire": None}
    auto = prop.get("auto")                 # DEC-163 : part automatique (None = avant DEC-163)
    auto_wait = prop.get("auto_wait") or 0  # secondes d'attente d'un client pas servi avant Léa, puis il va skier
    serve = sc.get("serve", "tout")
    pos = "Spawn"
    bought, log, ev, rewards = set(), [], {}, []
    acc, n_arr, walking, queue = 0.0, 0, [], []
    fx = {"arr": 1.0, "lift": 1.0, "rental": False, "rental_price": 300, "cafe_pts": 0, "cafe_price": 200,
          "buvette": False, "hired": False, "staff": 0, "equip": 1.0, "cafe_t": None, "look_ready": None,
          "look_done": False, "party_until": -1, "carnet": None, "arch": 0}
    staff_acc = 0.0
    tips, golden, rng = prop.get("tips"), prop.get("gold"), prop.get("rng")
    spend_f = prop.get("spend", 1.0)   # facteur permanent (SpendFactor) ; 1 = avant l'accélération du 12/12 au soir
    tipst = {"last": -10_000, "any": False}
    tip_log, served_t, gold_log = [], [], []
    gold_next = [golden["first_s"] + rng.uniform(-1, 1) * golden["jitter_s"]] if golden else [None]
    lift_open, lift_q, lift_acc, lift_q_max_after = False, 0, 0.0, 0
    lost_rental = 0
    cine_start = cine_end = None
    idle_until = NS_ARRIVE_S
    departures, rep, star1 = [], REP_START, False
    task, task_at, at_counter, manual_acc = None, 0, False, 0.0
    hoard = hoard_max = hoard_raw = hoard_raw_max = 0   # hoard : joueur libre qui ne VA PAS acheter ; raw : tout compris
    minutes, m_earned, m_served = [], 0, 0
    money_at, rate_at = {}, {}
    t = 0
    done = False   # tout l'ordre acheté : plus d'« attente ouverte » après le dernier achat (rien à attendre)

    def walk_s(a, b):
        return max(1, math.ceil(ns_dist(a, b) / (NS_WALK_MPS * pf["speed"])))

    def prime(key):
        if PR.get(key):
            st["money"] += PR[key]
            st["primes"] += PR[key]
            rewards.append(t)

    def client_parts(need):
        price = PASS_CENTS + (fx["rental_price"] if (need and fx["rental"]) else 0)
        price += round(fx["cafe_pts"] / 100 * fx["cafe_price"])
        price += round(NS_BUVETTE_SHARE / 100 * NS_BUVETTE_PRICE) if fx["buvette"] else 0
        # Accélération du 2026-12-12 soir (créateur) : facteur PERMANENT sur la recette de chaque client (produit, avant et
        # après le carnet ; Config/EconomyNewStart.SpendFactor, à brancher par le Lead). Les multiplicateurs du dessous
        # (coup de pouce, Fête, pourboire, car doré) s'appliquent par-dessus.
        price = round(price * spend_f * ns_padmult(prop, bought))   # pad_mult : option C de OPTIONS_ECONOMIE_RAPIDE (1,0 par défaut)
        # DEC-162 : coup de pouce de l'ouverture, facteur sur la recette du client lu au niveau de l'arche (Welcome1 à
        # Welcome10 achetées) ; « le plus fort s'applique » avec la Fête (un seul multiplicateur de dépense).
        mult = ns_welcome(prop, bought, t)
        if t < fx["party_until"]:
            mult = max(mult, 2)
        return price, mult

    def client_value(need):
        price, mult = client_parts(need)
        return round(price * mult)

    def tip_bonus(need, gold):
        """DEC-167 (2026-12-12, §14) : pourboire à paliers et car doré, tirés ICI (côté serveur dans le jeu), au moment où le
        client est SERVI (joueur ou Léa). « Le plus fort s'applique » : le multiplicateur du client devient
        max(coup de pouce ou Fête, pourboire, car doré) ; le bonus est la différence avec le client normal. Retourne
        (bonus, palier du pourboire ou 0)."""
        if not tips and not gold:
            return 0, 0
        price, mult0 = client_parts(need)
        eff, tier = mult0, 0
        if gold:
            eff = max(eff, golden["mult"])
        if tips and (t - tipst["last"]) >= tips["gap_s"]:
            u = rng.random()
            acc_p = 0.0
            for m, pr in tips["tiers"]:          # du plus rare au plus fréquent
                acc_p += pr
                if u < acc_p:
                    tier = m
                    break
            n_served = st["served"] + 1
            if n_served < tips["first_at"]:
                tier = 0                          # aucun pourboire avant le K-ième client servi (1er client = 1er moment)
            elif n_served == tips["first_at"] and not tipst["any"]:
                tier = max(tier, tips["first_mult"])   # le K-ième client servi donne toujours un pourboire (au moins ×5)
            # Plafond par palier, en minutes de recette théorique de la station : un palier trop gros pour le moment est
            # RÉTROGRADÉ au palier du dessous (jamais payé moins que son affichage : « ×25 » = 25 fois le client).
            for m in sorted(tips.get("caps", {}), reverse=True):
                if tier == m and round(price * max(eff, m)) - round(price * mult0) > tips["caps"][m] * theo_rate_per_min():
                    lower = [x for x, _p in tips["tiers"] if x < m]
                    tier = max(lower) if lower else 0
            if tier:
                eff = max(eff, tier)
                tipst["any"], tipst["last"] = True, t
        bonus = round(price * eff) - round(price * mult0)
        return max(0, bonus), tier

    def theo_rate_per_min():
        spend = (PASS_CENTS + (0.5 * fx["rental_price"] if fx["rental"] else 0) + fx["cafe_pts"] / 100 * fx["cafe_price"]
                 + (NS_BUVETTE_SHARE / 100 * NS_BUVETTE_PRICE if fx["buvette"] else 0))
        return (BASE_ARRIVALS * fx["arr"] if "Welcome1" in bought else 0) * spend * spend_f * ns_welcome(prop, bought, t)

    def by_plate_count(bonus):
        """Combien des prochaines plaques de l'ordre le bonus SEUL achèterait d'un coup (contrôle « pas plus de 2 »)."""
        n, left = 0, bonus
        for pid in order:
            if pid in bought:
                continue
            if by_id[pid]["price"] > left:
                break
            left -= by_id[pid]["price"]
            n += 1
        return n

    def credit(amount):
        nonlocal m_earned
        st["money"] += amount
        st["earned"] += amount
        m_earned += amount
        rewards.append(t)

    def pay():
        nonlocal lift_q, m_served
        need, rest, _w, gold = queue.pop(0)
        # DEC-163 : la part automatique est déjà versée à l'arrivée au guichet ; le service verse le reste (`rest`).
        # Sans part automatique (avant DEC-163) : tout au service, prix calculé à cet instant (comme avant).
        # DEC-167 : pourboire à paliers / car doré = bonus versé AVEC le service (jamais pour un client qui part sans).
        bonus, tier = tip_bonus(need, gold)
        credit((client_value(need) if rest is None else rest) + bonus)
        if bonus > 0:
            tip_log.append((t, tier, bonus, gold, round(theo_rate_per_min()), by_plate_count(bonus)))
        served_t.append(t)
        st["served"] += 1
        m_served += 1
        lift_q += 1
        departures.append(None)   # heure fixée à l'ouverture du téléski
        if fx["cafe_t"] is not None:
            st["after_cafe"] += 1
            if st["after_cafe"] == 1:
                ev.setdefault("Counter", t)

    def arrive_counter(need, gold=False):
        # DEC-163 : le client verse la part automatique (AutoShare) en arrivant au guichet ; le reste attend le service.
        if auto is None:
            queue.append([need, None, 0, gold])
            return
        full = client_value(need)
        part = round(full * auto)
        credit(part)
        st["auto"] += part
        queue.append([need, full - part, 0, gold])
        while not auto_wait and not fx["hired"] and len(queue) > QUEUE_PAUSE:
            leave_unserved(queue[0])

    def leave_unserved(q):
        # DEC-163 : client pas servi, il va skier avec la seule part automatique (départ normal, pas « perdu »).
        nonlocal lift_q
        queue.remove(q)
        st["unserved"] += 1
        lift_q += 1
        departures.append(None)

    def can_serve():
        # DEC-163 : 3 joueurs. « tout » sert dès qu'il ne va pas acheter (le modèle historique) ; « moitié » sert une
        # demi-minute sur deux ; « jamais » ne va jamais au guichet (le joueur perdu du test des cousins).
        if serve == "tout":
            return True
        if serve == "jamais":
            return False
        return (t // 30) % 2 == 0

    menu, menu_ids, prereq = sc.get("menu"), sc.get("menu_ids", []), sc.get("prereq", {})

    def menu_item():
        # DEC-165 suite : pastille du téléski hors de l'ordre, achetée par la fiche quand la file se voit.
        if menu is None or not lift_open or "TBar1" not in bought or lift_q < menu:
            return None
        m = next((p for p in menu_ids if p not in bought and all(q in bought for q in prereq.get(p, ()))), None)
        return m if m is not None and by_id[m]["price"] <= st["money"] else None

    def next_item():
        if not fx["look_done"] and fx["look_ready"] is not None and t >= fx["look_ready"]:
            return "LookCounter"
        nxt_ = next((p for p in order if p not in bought), None)
        if nxt_ is not None and "OpenTBar" not in bought and nxt_ not in prop["before_lift"]:
            return None   # avant la cinématique : aucune autre plaque, aucune flèche ; la Lueur mène au guichet
        m = menu_item()
        if m is not None:
            return m
        if nxt_ is not None:   # rangs de ligne : la pastille d'avant sur la même ligne passe d'abord
            nxt_ = next((q for q in prereq.get(nxt_, ()) if q not in bought), nxt_)
        return nxt_

    def buy(pid):
        p = by_id[pid]
        st["money"] -= p["price"]
        bought.add(pid)
        rewards.append(t)
        if pid.startswith("Welcome"):
            fx["arr"] *= 1 + PROPOSAL["arrivals"][pid]
            fx["arch"] += 1
        if pid.startswith("TBar"):
            fx["lift"] *= 1.25
        if pid == "Welcome1":
            walking.extend([w, False] for w in prop["opening"])
        walking.extend([w, False] for w in prop["bursts"].get(pid, ()))
        if pid == "RentalCabin":
            fx["rental"] = True
        if pid == "NewSkis":
            fx["rental_price"] = 350
        if pid == "RentalLevel2":
            fx["rental_price"] = 400
        if pid in CAFE:
            fx["cafe_pts"] += CAFE[pid][0]
            fx["cafe_price"] = CAFE[pid][1]
        if pid == "CafeCrepes":
            fx["cafe_t"] = t
        if pid == "Buvette":
            fx["buvette"] = True
        if pid == "HireTickets":
            fx["hired"], fx["staff"] = True, 1
            fx["look_ready"] = t + NS_LOOK_AFTER_HIRE_S
            st["unserved_hire"] = st["unserved"]
        if pid == "SecondCounter":
            fx["staff"] = 2
        if pid in COUNTER_EQUIP:
            fx["equip"] *= COUNTER_EQUIP[pid]
        if pid == "LookCounter":
            fx["look_done"] = True
        if pid == "Notebook":
            fx["carnet"] = t
            fx["party_until"] = t + NS_PARTY_S
        prime(pid)
        ev.setdefault(pid, t)
        log.append((t, pid, p["price"], st["money"], BASE_ARRIVALS * fx["arr"]))

    for t in range(0, NS_T_MAX + 1):
        # DEC-167 : car doré = un groupe de `size` skieurs arrive d'un coup (pris sur les arrivées normales : même nombre
        # de clients, jamais plus), tous payent le multiplicateur du car (le plus fort s'applique).
        if golden and gold_next[0] is not None and t >= gold_next[0] and "Welcome1" in bought and t >= idle_until:
            size = max(golden["size_min"], math.ceil(BASE_ARRIVALS * fx["arr"] / golden["size_div"]))
            gold_log.append((t, size))
            acc -= size
            for _ in range(size):
                n_arr += 1
                walking.append([WALK_IN_S, n_arr % 2 == 0 and (fx["rental"] or not prop["equipped_before_rental"]), True])
            gold_next[0] = t + golden["every_s"] + rng.uniform(-1, 1) * golden["jitter_s"]
        # Arrivées (accumulateur existant), à partir de Welcome1 (navette)
        if "Welcome1" in bought:
            # DEC-163, file plafonnée (auto_wait == 0) : plus de pause des arrivées ; le plus ancien client de la file
            # part skier avec la seule part automatique quand la file dépasse QUEUE_PAUSE (voir arrive_counter).
            if fx["hired"] or (auto is not None and not auto_wait) or len(queue) + len(walking) < QUEUE_PAUSE:
                acc += BASE_ARRIVALS * fx["arr"] / 60
                while acc >= 1:
                    acc -= 1
                    n_arr += 1
                    # 1 skieur sur 2 sans matériel ; avant la location (option retenue) : tous arrivent avec leurs skis
                    need = n_arr % 2 == 0 and (fx["rental"] or not prop["equipped_before_rental"])
                    walking.append([WALK_IN_S, need])
        for w in list(walking):
            w[0] -= 1
            if w[0] <= 0:
                walking.remove(w)
                if w[1] and not fx["rental"]:
                    lost_rental += 1
                else:
                    arrive_counter(w[1], len(w) > 2 and w[2])
        # DEC-163 : avant Léa, un client pas servi attend `auto_wait` s puis va skier avec la seule part automatique
        # (il ne bloque pas la file : sinon les arrivées s'arrêtent à 12 pour le joueur qui ne sert jamais). Le compte
        # est suspendu pendant la cinématique et le carrousel (le joueur ne peut pas servir).
        if auto is not None and auto_wait and not fx["hired"]:
            in_cine = cine_start is not None and cine_start <= t < idle_until
            for q in list(queue):
                if not in_cine:
                    q[2] += 1
                if q[2] >= auto_wait:
                    leave_unserved(q)
        if fx["hired"]:
            rate = LEA_PER_MIN * fx["staff"] * fx["equip"] / 60
            staff_acc = min(staff_acc + rate, max(1.0, rate))
            while staff_acc >= 1 and queue:
                staff_acc -= 1
                pay()
        # Téléski : fermé jusqu'à la fin de la cinématique
        if lift_open:
            cap = LIFT_PER_MIN * fx["lift"] / 60
            lift_acc = min(lift_acc + cap, 1 + cap)
            while lift_acc >= 1 and lift_q > 0:
                lift_acc -= 1
                lift_q -= 1
            if t >= cine_end + 90:
                lift_q_max_after = max(lift_q_max_after, lift_q)
            for i, d in enumerate(departures):   # départs 150 s après l'encaissement, jamais avant l'ouverture
                if d is None:
                    departures[i] = t + DEPART_AFTER_S
            while departures and departures[0] <= t:
                departures.pop(0)
                rep += REP_SMOOTH * (SAT - rep)
                if not star1 and rep >= STAR1:
                    star1 = True
                    st["money"] += STAR1_PRIME
                    st["primes"] += STAR1_PRIME
                    rewards.append(t)
                    ev["Star1"] = t
        if t > 0 and t % 60 == 0:
            minutes.append((t // 60, BASE_ARRIVALS * fx["arr"] if "Welcome1" in bought else 0.0,
                            LIFT_PER_MIN * fx["lift"] if lift_open else 0.0,
                            round(LEA_PER_MIN * fx["staff"] * fx["equip"]) if fx["hired"] else 0, m_served, m_earned))
            m_earned = m_served = 0
        if t in (60, 120, 180, 300, 600):
            money_at[t] = st["money"]
        if t in (120, 300, 600):   # DEC-162 : recette « théorique » par minute (arrivées × dépense d'un client × facteur)
            spend = (PASS_CENTS + (0.5 * fx["rental_price"] if fx["rental"] else 0) + fx["cafe_pts"] / 100 * fx["cafe_price"]
                     + (NS_BUVETTE_SHARE / 100 * NS_BUVETTE_PRICE if fx["buvette"] else 0))
            rate_at[t] = round((BASE_ARRIVALS * fx["arr"] if "Welcome1" in bought else 0) * spend * spend_f
                               * ns_welcome(prop, bought, t) * ns_padmult(prop, bought))
        # Cinématique (CinematicTrigger) : elle attend la fin d'un achat en cours, sauf au garde-fou de session
        if cine_start is None:
            ct = fx["cafe_t"]
            fire = (ct is not None and (st["after_cafe"] >= trig["servedAfter"] or t >= ct + trig["latestSecondsAfter"]))
            if (fire and (task is None or task[0] != "buy")) or t >= trig["latestSessionSeconds"]:
                cine_start = t
                ev["CinematicStart"] = t
                money_at["cine_start"] = st["money"]
                task, at_counter = None, False
                cine_end = t + pf["cine"]
                idle_until = cine_end + NS_GRANT_S + pf["carousel"]
        if cine_end is not None and t == cine_end:
            lift_open = True
            bought.add("OpenTBar")
            prime("LiftOpen")
            ev["LiftOpen"] = t
        if cine_end is not None and t == idle_until:
            money_at["after_carousel"] = st["money"]
        # Argent qui dort : joueur libre (hors arrivée, cinématique, carrousel), avant le carnet
        free = t >= idle_until
        nxt = next_item()
        rich = free and t >= 60 and nxt is not None and fx["carnet"] is None and st["money"] >= by_id[nxt]["price"] + 1000
        acting = task is not None and task[0] in ("buy", "done") and not at_counter
        hoard_raw = hoard_raw + 1 if rich else 0
        hoard_raw_max = max(hoard_raw_max, hoard_raw)
        hoard = hoard + 1 if (rich and not acting) else 0
        hoard_max = max(hoard_max, hoard)
        if all(p in bought for p in order) and t >= 660:   # DEC-162 : au moins 11 min mesurées (recette à 10 min)
            done = True
            break
        if not free:
            continue
        # Joueur
        if task is not None:
            if t < task_at:
                continue
            kind, pid = task
            task = None
            # Un achat par la fiche décidé reste décidé (la file a pu baisser pendant la marche).
            if kind == "buy" and by_id[pid]["price"] <= st["money"] and pid not in bought and (
                    pid == next_item() or (pid in menu_ids and all(q in bought for q in prereq.get(pid, ())))):
                buy(pid)
                task, task_at = ("done", None), t + pf["buy_s"] + pf["think"]
                continue
            if kind == "counter":
                at_counter, manual_acc = True, 0.0
        if at_counter and not can_serve():
            at_counter = False
        if at_counter:
            manual_acc += 1 / PROPOSAL["manual_s"]
            while manual_acc >= 1 and queue:
                manual_acc -= 1
                st["hand"] += 1
                pay()
            manual_acc = min(manual_acc, 1.0)
            nxt = next_item()
            if queue and not ((fx["hired"] or auto is not None) and nxt is not None and by_id[nxt]["price"] <= st["money"]):
                continue
            at_counter = False
        nxt = next_item()
        if nxt is not None and by_id[nxt]["price"] <= st["money"]:
            task, task_at = ("buy", nxt), t + walk_s(pos, NS_LOC[nxt])   # la Lueur mène à ce qui est payable
            pos = NS_LOC[nxt]
            continue
        if not can_serve():
            continue   # il ne sert pas : il attend sur place l'achat suivant
        if queue:
            task, task_at = ("counter", None), t + walk_s(pos, "CounterMat")
            pos = "CounterMat"
            continue
        if pos != "CounterMat" and not fx["hired"]:
            task, task_at = ("done", None), t + walk_s(pos, "CounterMat")   # rien à payer : il attend au guichet
            pos = "CounterMat"
    gaps3 = ns_gaps(rewards, ev.get("OpenSlope", 0), 180, cine_start, idle_until)
    lo = ev.get("LiftOpen")
    salve = [tt for tt, *_ in log if lo is not None and lo <= tt <= idle_until + 30]
    return {"log": log, "ev": ev, "rewards": rewards, "money_at": money_at, "served": st["served"],
            "hand": st["hand"], "lost_rental": lost_rental, "lost_counter": 0, "hoard_max": hoard_max,
            "hoard_raw_max": hoard_raw_max,
            "carnet": fx["carnet"], "minutes": minutes, "gaps3": gaps3, "salve": len(salve), "arr_mult": fx["arr"],
            "bought": bought, "lift_q_max_after": lift_q_max_after, "earned": st["earned"], "primes": st["primes"],
            "idle_until": idle_until, "rate_at": rate_at, "auto": st["auto"], "unserved": st["unserved"],
            "unserved_hire": st["unserved_hire"], "serve": serve, "done": done, "tip_log": tip_log,
            "served_t": served_t, "gold_log": gold_log, "t_end": t, "ev_final": dict(ev),
            "rate_end": round(theo_rate_per_min())}   # recette théorique/min à la fin (station figée ensuite, sans Fête)


def ns_padmult(prop, bought):
    """Option C (docs/design/OPTIONS_ECONOMIE_RAPIDE.md, simulation seulement) : facteur composé sur la recette d'un client,
    produit des facteurs de `prop["pad_mult"]` ({identifiant de plaque: facteur}) pour les plaques déjà achetées. Aucun
    facteur dans NS_PROPOSAL : 1,0, et rien ne change pour les autres scénarios."""
    pm = prop.get("pad_mult")
    if not pm:
        return 1.0
    out = 1.0
    for pid in bought:
        out *= pm.get(pid, 1.0)
    return out


def ns_welcome(prop, bought, t=0):
    """DEC-162 : coup de pouce de l'ouverture sur la recette d'un client, lu au niveau de l'arche (nombre de plaques
    Welcome achetées, 0 à 10) ; 1 dès le carnet et sans proposition (avant DEC-162). `t` : inutilisé (aucun temps)."""
    wp = prop.get("welcome_pow")   # option B « qui s'éteint » (OPTIONS_ECONOMIE_RAPIDE) : (B0, produit des arrivées de l'arche, bêta)
    if wp:
        b0, a_tot, beta = wp
        arr = 1.0
        for pid in bought:
            if pid.startswith("Welcome"):
                arr *= 1 + PROPOSAL["arrivals"][pid]
        return min(b0, max(1.0, (a_tot / arr) ** beta)) if arr > 1 else b0
    wb = prop.get("welcome")
    if not wb or "Notebook" in bought:
        return 1.0
    arch = sum(1 for p in bought if p.startswith("Welcome"))
    return wb[min(arch, len(wb) - 1)]


def ns_gaps(rewards, start, end, cine_start, idle_until):
    """Attentes (s) entre deux récompenses de `start` à `end`, sans compter la cinématique et le carrousel."""
    ts = sorted(set(x for x in rewards if start <= x <= end))
    out = []
    for a, b in zip(ts, ts[1:]):
        if cine_start is not None and a <= cine_start and b >= idle_until:
            out.extend([cine_start - a, b - idle_until])
        elif cine_start is not None and a <= cine_start < b:
            out.append(cine_start - a)
        elif cine_start is not None and cine_start <= a < idle_until:
            out.append(max(0, b - idle_until))
        else:
            out.append(b - a)
    return out


def ns_purchase_gaps(res, start, end):
    ts = [t for t, *_ in res["log"] if start <= t <= end]
    return [b - a for a, b in zip(ts, ts[1:])]


def ns_config_values():
    """Valeurs de src/shared/Config/EconomyNewStart.luau (lecture seule, par motif) ; None si le fichier est absent."""
    import re
    path = os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyNewStart.luau")
    try:
        src = open(path, encoding="utf-8").read()
    except OSError:
        return None

    def num(key):
        m = re.search(r"\b" + key + r"\s*=\s*([\d_]+)", src)
        return int(m.group(1).replace("_", "")) if m else None

    def names(key):
        m = re.search(r"\b" + key + r"\s*=\s*\{([^}]*)\}", src)
        return re.findall(r'"([A-Za-z0-9]+)"', m.group(1)) if m else None

    m = re.search(r"\bOpeningSkiers\s*=\s*\{([^}]*)\}", src)
    eq = re.search(r"\bEquippedBeforeRental\s*=\s*(true|false)", src)
    ps = re.search(r"\bPadSkiers\s*=\s*\{((?:[^{}]|\{[^{}]*\})*)\}", src)
    # DEC-162 : tout le bloc PadPrices (MulledWineStand = la plaque « Buvette » de la simulation) et WelcomeBoost.
    pp = re.search(r"\bPadPrices\s*=\s*\{([^}]*)\}", src)
    pad_prices = ({("Buvette" if k == "MulledWineStand" else k): int(v.replace("_", ""))
                   for k, v in re.findall(r"^\s*([A-Za-z0-9]+)\s*=\s*([\d_]+)", pp.group(1), re.M)} if pp else None)
    au = re.search(r"\bAutoShare\s*=\s*(\d+(?:\.\d+)?)", src)
    sf = re.search(r"\bSpendFactor\s*=\s*(\d+(?:\.\d+)?)", src)
    wb = re.search(r"\bWelcomeBoost\s*=\s*\{([^}]*)\}", src)
    welcome = [float(x) for x in re.findall(r"\d+(?:\.\d+)?", wb.group(1))] if wb else None
    bursts = ({k: [int(x) for x in re.findall(r"\d+", v)]
               for k, v in re.findall(r"([A-Za-z0-9]+)\s*=\s*\{([^}]*)\}", ps.group(1))} if ps else None)
    return {"start": num("StartingBalance"),
            "pad_prices": pad_prices, "welcome": welcome, "auto": float(au.group(1)) if au else None,
            "spend": float(sf.group(1)) if sf else None,
            "primes": {"OpenSlope": num("TraceSlope"), "LiftOpen": num("OpenStation"), "RentalCabin": num("BuildRental"),
                       "CafeCrepes": num("BuildCafe"), "HireTickets": num("HireFirst")},
            "opening": [int(x) for x in re.findall(r"\d+", m.group(1))] if m else None,
            "trigger": {"servedAfter": num("ServedAfter"), "latestSecondsAfter": num("LatestSecondsAfter"),
                        "latestSessionSeconds": num("LatestSessionSeconds")},
            "equipped_before_rental": (eq.group(1) == "true") if eq else None, "bursts": bursts,
            "before_lift": names("BeforeLift"), "order": names("Order"), "after_notebook": names("AfterNotebook")}


NS_PLAN_TRIGGER = {"servedAfter": 1, "latestSecondsAfter": 45, "latestSessionSeconds": 130}
NS_OLD_PRIMES = {**NS_PROPOSAL["primes"], "CafeCrepes": 4000, "HireTickets": 0}
# Le plan du Lead tel quel : prix et primes d'aujourd'hui, skieurs de l'ouverture d'aujourd'hui, pas de client du café.
NS_PLAN_BASE = dict(NS_BEFORE_162, primes=NS_OLD_PRIMES, trigger=NS_PLAN_TRIGGER, opening=[6, 14, 22, 38],
                    bursts={"Welcome3": [8]})
NS_ORDER_BUVETTE_LATE = [p for p in NS_PROPOSAL["order"] if p != "Buvette"]
NS_VARIANTS = [
    ("a", "a  : plan du Lead, prix et primes d'aujourd'hui (café 2 500 €, prime 4 000 €)", dict(NS_PLAN_BASE)),
    ("b1", "b1 : café offert (0 €), sinon comme a",
     dict(NS_PLAN_BASE, pad_prices={**NS_BEFORE_162["pad_prices"], "CafeCrepes": 0})),
    ("b2", "b2 : café à 900 €, sinon comme a",
     dict(NS_PLAN_BASE, pad_prices={**NS_BEFORE_162["pad_prices"], "CafeCrepes": 900})),
    ("c", "c  : départ 2 600 €, sinon comme a", dict(NS_PLAN_BASE, start=2600)),
    ("R", "DEC-143 : a + prime café 1 500 € (2 500 € à Léa) + client du café + 2e client", dict(NS_BEFORE_162)),
    ("D", "RETENUE DEC-162 : DEC-143 + coup de pouce x2 (arche) + 7 prix + buvette avancée", {}),
    ("R0", "retenue sans l'objectif de Léa (prime du café 1 500 €, 2 500 € supprimés)",
     dict(primes={**NS_PROPOSAL["primes"], "HireTickets": 0})),
    ("Rb", "retenue, buvette à 30 000 € après le carnet (repli sans changement de prix)",
     dict(order=NS_ORDER_BUVETTE_LATE, after_notebook=["Buvette", "Garage", "GroomerRestart"],
          pad_prices={**NS_PROPOSAL["pad_prices"], "Buvette": 30000})),
    ("R-", "retenue, mais les skieurs sans skis repartent avant la location", dict(equipped_before_rental=False)),
]


NS_LINE_PADS = ("Welcome", "TBar", "CashRegister", "PayTerminal", "CafeCounter", "NewSkis")   # pastilles de ligne


def ns_waits(res, end=600):
    """Attentes (s) entre deux achats, du 1er achat à `end`, cinématique et carrousel retirés (DEC-162)."""
    ts = [t for t, *_ in res["log"]]
    cs, iu = res["ev"].get("CinematicStart"), res["idle_until"]
    out = []
    for a, b in zip(ts, ts[1:]):
        if a >= end:
            break
        out.append((max(0, b - iu) if (cs is not None and a <= cs < b) else b - a, a))
    return out


def ns_dec162_checks(pads, chk, prof):
    """DEC-162 (test PS5 des cousins, 2026-12-12) : argent x2 au début, rythme des achats gardé, la suite ne change pas."""
    before = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_162)) for k in NS_PROFILES}
    r, b = prof["moyen"], before["moyen"]
    print("\n--- DEC-162 : avant / après (joueur moyen ; recette théorique = arrivées x dépense d'un client x coup de pouce) ---")
    tb, ta = {p: t for t, p, *_ in b["log"]}, {p: t for t, p, *_ in r["log"]}
    print(f" {'achat':<14} | {'avant':>6} | {'après':>6} | {'prix avant':>10} | {'prix après':>10}")
    pb, pa = ns_scenario(pads, **NS_BEFORE_162)["by_id"], ns_scenario(pads)["by_id"]
    for pid in NS_PROPOSAL["order"]:
        print(f" {pid:<14} | {mmss(tb.get(pid)):>6} | {mmss(ta.get(pid)):>6} | {pb[pid]['price']:>8} € | "
              f"{pa[pid]['price']:>8} €")
    for k in NS_PROFILES:
        print(f" {k:<8} recette/min à 2:00, 5:00, 10:00 : avant " + ", ".join(f"{before[k]['rate_at'][t]} €" for t in (120, 300, 600))
              + " -> après " + ", ".join(f"{prof[k]['rate_at'][t]} €" for t in (120, 300, 600))
              + " | recette des clients 0-10 min : " + f"{sum(m[5] for m in before[k]['minutes'][:10])} € -> "
              f"{sum(m[5] for m in prof[k]['minutes'][:10])} € | plus longue attente sans achat (0-10 min) "
              f"{max(ns_waits(before[k]))[0]} s -> {max(ns_waits(prof[k]))[0]} s")
    ratio = {t: r["rate_at"][t] / b["rate_at"][t] for t in (120, 300, 600)}
    cum = sum(m[5] for m in r["minutes"][:10]) / sum(m[5] for m in b["minutes"][:10])
    chk("DEC-162 : recette par minute x1,9 au moins à 2:00, x1,4 à 5:00, x1,2 à 10:00 ; recette des clients des 10 premières "
        "minutes x1,5 au moins (moyen)",
        ratio[120] >= 1.9 and ratio[300] >= 1.4 and ratio[600] >= 1.2 and cum >= 1.5,
        " ; ".join(f"{mmss(t)} x{v:.2f}" for t, v in ratio.items()) + f" ; 0-10 min x{cum:.2f}")
    w = {k: max(ns_waits(v)) for k, v in prof.items()}
    wb = {k: max(ns_waits(v)) for k, v in before.items()}
    chk("DEC-162 : 0-10 min, jamais plus de 45 s sans achat (moyen, cinématique et carrousel retirés) ; rapide et flâneur "
        "jamais pires qu'avant DEC-162",
        w["moyen"][0] <= 45 and all(w[k][0] <= wb[k][0] for k in ("rapide", "flâneur")),
        " ; ".join(f"{k} {w[k][0]} s (à {mmss(w[k][1])} ; avant {wb[k][0]} s)" for k in NS_PROFILES))
    wl = NS_PROPOSAL["welcome"]
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : « 2 au départ » devient
    # « coup de pouce x facteur permanent >= 2 au départ » (le x2 du début vient maintenant de SpendFactor).
    arr = [1.0] + [1 + PROPOSAL["arrivals"][f"Welcome{i}"] for i in range(1, 11)]
    nets = [arr[a] * wl[a] / wl[a - 1] - 1 for a in range(2, 11)]
    chk("DEC-162 : coup de pouce 2 au départ, 1 au niveau 10 de l'arche (et au carnet), jamais en hausse ; chaque plaque de "
        "l'arche garde au moins +5 % de recette (le compteur par minute ne recule jamais)",
        len(wl) == 11 and wl[0] * NS_PROPOSAL.get("spend", 1.0) >= 2.0 and wl[-1] == 1.0
        and all(y <= x for x, y in zip(wl, wl[1:]))
        and min(nets) >= 0.05, "Welcome2-10 : " + " ".join(f"+{n * 100:.0f} %" for n in nets))
    # DEC-166 (recalage) : la référence d'avant DEC-162 est mise dans la structure d'aujourd'hui (ns_now : téléski par la
    # fiche, 2e guichet après le carnet) ; mêmes tolérances. Seul changement : l'argent du flâneur est borné d'un côté
    # (pas plus riche que la référence + 1 500 €) : sa référence (prix d'avant DEC-162, bien plus bas) garde 12 k€ en
    # poche quand le 2e guichet ne passe plus avant le carnet ; être moins riche au carnet n'accélère pas la courbe B.
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : comparaison faite SANS
    # l'accélération (NS_BEFORE_SOIR : facteur 1, coup de pouce d'avant), pour mesurer DEC-162 seule comme avant ; avec
    # l'argent x2, les montants d'une référence aux prix d'avant DEC-162 ne se comparent plus. ns_soir_checks mesure ce soir.
    bnow = {k: ns_simulate(ns_scenario(pads, profile=k, **ns_now(NS_BEFORE_162))) for k in NS_PROFILES}
    p1x = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_SOIR)) for k in NS_PROFILES}
    dc = {k: p1x[k]["carnet"] - bnow[k]["carnet"] for k in NS_PROFILES}
    cash = {k: ns_cash_at_carnet(p1x[k]) - ns_cash_at_carnet(bnow[k]) for k in NS_PROFILES}
    chk("DEC-162 : la suite ne change pas : carnet à ±30 s d'avant DEC-162 (structure DEC-166) et argent au carnet à "
        "±1 500 € (moyen, rapide ; flâneur : au plus +1 500 €) ; coup de pouce éteint au carnet",
        all(abs(v) <= 30 for v in dc.values()) and abs(cash["moyen"]) <= 1500 and abs(cash["rapide"]) <= 1500
        and cash["flâneur"] <= 1500 and ns_welcome(NS_PROPOSAL, {"Notebook"}) == 1.0,
        " ; ".join(f"{k} {dc[k]:+d} s, {cash[k]:+d} €" for k in NS_PROFILES)
        + " (sans recalage : " + ", ".join(f"{prof[k]['carnet'] - before[k]['carnet']:+d} s" for k in NS_PROFILES) + ")")
    bad = [p for p in NS_PROPOSAL["pad_prices"] if p.startswith(NS_LINE_PADS)]
    chk("DEC-162 : aucun prix d'une pastille de ligne ni de l'arche dans PadPrices (Welcome, TBar, CashRegister, "
        "PayTerminal, CafeCounter, NewSkis : les lignes gardent leurs prix)", not bad, ", ".join(bad) or "aucun")


NS_SERVES = ("tout", "moitié", "jamais")


def ns_cash_at_carnet(res):
    return [m for _t, p, _pr, m, _a in res["log"] if p == "Notebook"][0]


def ns_waits_open(res, end=600, upto=None):
    """Attentes (s) entre deux achats commencées avant `end`, cinématique et carrousel retirés, ATTENTE OUVERTE comprise
    (de la dernière plaque achetée à la suivante, ou à la fin de la simulation) ; `upto` : arrêt à cet instant."""
    ts = [t for t, *_ in res["log"] if upto is None or t <= upto]
    cs, iu = res["ev"].get("CinematicStart"), res["idle_until"]
    out = []
    # Tout l'ordre acheté (« done ») : la dernière attente n'est pas ouverte (DEC-166 : carnet possible avant 10:00).
    tail = [] if (upto is None and res.get("done")) else [NS_T_MAX if upto is None else upto]
    for a, b in zip(ts, ts[1:] + tail):
        if a >= end:
            break
        out.append((max(0, b - iu) if (cs is not None and a <= cs < b) else b - a, a))
    return out


NS_PAYBACK_MAX_S = 600   # au-delà de 10 min de remboursement, la plaque montre son prix seul (« +1,1 €/s » décourage)


def ns_pad_income(prop=None, prices=None, payback_max=NS_PAYBACK_MAX_S):
    """DEC-163 : €/s qu'ajoute chaque plaque de l'ordre (Config/EconomyNewStart.PadIncomePerSecond), joueur moyen qui
    suit la Lueur, SANS coup de pouce : recette théorique = arrivées/min × dépense d'un client (forfait + moitié des
    clients à la location + part café × prix + part buvette × prix), en euros (unité stockée, UnitsPerEuro = 1) par
    seconde, au dixième. Welcome1 lance la navette (de 0 au débit de base) ; Léa (HireTickets) = la part du guichet qui
    devient automatique, (1 - AutoShare) × recette ; plaques sans recette directe (téléski, guichet, apparence, carnet) :
    absentes (0). Retour du Play (2026-12-12) : avec `prices`, une plaque remboursée en plus de `payback_max` s
    (prix / gain, sans coup de pouce) est retirée : un « +1,1 €/s » sous 3 000 € dit « ça ne vaut rien ». Effets
    indirects vérifiés : café (satisfaction +10 contre -5 sans café : 1re étoile plus tôt = prime unique, pas un débit ;
    étoiles 4 et 5 seulement pour les arrivées) et location (avant elle, les skieurs arrivent équipés : aucun client perdu
    à rattraper) : aucun gain par seconde en plus."""
    prop = prop or NS_PROPOSAL
    s = {"arr": 0.0, "rental": False, "rp": 300, "pts": 0, "cp": 200, "buv": False}

    def rate():
        spend = (PASS_CENTS + (0.5 * s["rp"] if s["rental"] else 0) + s["pts"] / 100 * s["cp"]
                 + (NS_BUVETTE_SHARE / 100 * NS_BUVETTE_PRICE if s["buv"] else 0))
        return BASE_ARRIVALS * s["arr"] * spend * prop.get("spend", 1.0)

    out = {}
    for pid in prop["order"]:
        before = rate()
        if pid == "Welcome1":
            s["arr"] = 1.0
        if pid.startswith("Welcome"):
            s["arr"] *= 1 + PROPOSAL["arrivals"][pid]
        if pid == "RentalCabin":
            s["rental"] = True
        if pid == "NewSkis":
            s["rp"] = 350
        if pid == "RentalLevel2":
            s["rp"] = 400
        if pid in CAFE:
            s["pts"] += CAFE[pid][0]
            s["cp"] = CAFE[pid][1]
        if pid == "Buvette":
            s["buv"] = True
        gain = (rate() - before) / 60
        if pid == "HireTickets" and prop.get("auto") is not None:
            gain = (1 - prop["auto"]) * rate() / 60
        if gain > 0 and (prices is None or prices[pid] / gain <= payback_max):
            out[pid] = round(gain, 1)
    return out


def ns_dec163_checks(pads, chk, prof):
    """DEC-163 (2026-12-12) : l'argent rentre tout seul dès la 1re plaque ; servir au guichet devient un bonus."""
    a = NS_PROPOSAL["auto"]
    runs = {s: ns_simulate(ns_scenario(pads, serve=s)) for s in NS_SERVES}
    ref = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_163)) for k in NS_PROFILES}
    print("\n--- DEC-163 : part automatique au guichet, 3 joueurs (profil moyen ; avant = DEC-162, tout au service) ---")
    print(f" part automatique {a:.0%} : un client servi rapporte x{1 / a:.2f} sa part automatique ; avant Léa, la file ne "
          "met plus les arrivées en pause, au-delà de 12 le plus ancien part skier sans le reste")
    order = NS_PROPOSAL["order"]
    tb = {p: t for t, p, *_ in ref["moyen"]["log"]}
    ts = {s: {p: t for t, p, *_ in r["log"]} for s, r in runs.items()}
    print(f" {'achat':<14} | {'prix':>7} | {'DEC-162':>7} | {'sert tout':>9} | {'la moitié':>9} | {'jamais':>7}")
    pa = ns_scenario(pads)["by_id"]
    for pid in order:
        print(f" {pid:<14} | {pa[pid]['price']:>5} € | {mmss(tb.get(pid)):>7} | {mmss(ts['tout'].get(pid)):>9} | "
              f"{mmss(ts['moitié'].get(pid)):>9} | {mmss(ts['jamais'].get(pid)):>7}")
    for s, r in [("DEC-162", ref["moyen"])] + list(runs.items()):
        w = max(ns_waits_open(r))
        print(f" {s:<9} : recette des clients 0-10 min {sum(m[5] for m in r['minutes'][:10]):>6} € ; plus longue attente "
              f"sans achat (0-10 min, attente ouverte comprise) {w[0]:>3} s à {mmss(w[1])} ; servis {r['served']}, partis "
              f"sans le reste {r['unserved']} ; Léa {mmss(r['ev'].get('HireTickets'))}, carnet {mmss(r['carnet'])}")
    # Variantes étudiées (même modèle, profil moyen) : part 30 à 50 %, et délai d'attente de 45 s au lieu de la file plafonnée.
    print("\n Variantes (profil moyen) : plus longue attente 0-10 min / Léa / carnet pour sert tout | la moitié | jamais")
    for name, over in (("30 %", dict(auto=0.3)), ("35 %", dict(auto=0.35)), ("40 % (retenue)", {}),
                       ("50 %", dict(auto=0.5)), ("40 %, délai 45 s (file en pause à 12)", dict(auto_wait=45)),
                       ("100 % (aucun avantage à servir)", dict(auto=1.0))):
        cells = []
        for s in NS_SERVES:
            r = ns_simulate(ns_scenario(pads, serve=s, **over))
            cells.append(f"{max(ns_waits_open(r))[0]:>3} s {mmss(r['ev'].get('HireTickets')):>5} {mmss(r['carnet']):>5}")
        print(f"   {name:<38} : " + " | ".join(cells))

    chk("DEC-163 : part automatique dans la fourchette du créateur (30 à 40 %) ; servir un client rapporte au moins x2 sa "
        "part automatique", 0.30 <= a <= 0.40 and 1 / a >= 2, f"{a:.0%} : x{1 / a:.2f}")
    e = {s: sum(m[5] for m in r["minutes"][:10]) for s, r in runs.items()}
    chk("DEC-163 : servir vaut le coup : sur 0-10 min, le joueur qui sert tout gagne au moins x2 celui qui ne sert jamais",
        e["tout"] >= 2 * e["jamais"], f"{e['tout']} € contre {e['jamais']} € (x{e['tout'] / e['jamais']:.2f}) ; "
        f"la moitié {e['moitié']} €")
    # DEC-166 (recalage) : référence d'avant DEC-163 mise dans la structure d'aujourd'hui (ns_now), mêmes tolérances.
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : comparaison SANS l'accélération
    # (NS_BEFORE_SOIR des deux côtés) : DEC-163 seule, comme avant.
    rnow = {k: ns_simulate(ns_scenario(pads, profile=k, **ns_now(NS_BEFORE_163))) for k in NS_PROFILES}
    rr = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_SOIR)) for k in NS_PROFILES}
    r, b = rr["moyen"], rnow["moyen"]
    cash = ns_cash_at_carnet(r) - ns_cash_at_carnet(b)
    chk("DEC-163 : joueur moyen (sert tout) : carnet à ±60 s de DEC-162 (structure DEC-166), argent au carnet à ±1 500 € "
        "(la courbe B part du même endroit)", abs(r["carnet"] - b["carnet"]) <= 60 and abs(cash) <= 1500,
        f"{mmss(r['carnet'])} contre {mmss(b['carnet'])} ({r['carnet'] - b['carnet']:+d} s), {cash:+d} €")
    chk("DEC-163 : rapide et flâneur (servent tout) : carnet à ±60 s de DEC-162 (structure DEC-166)",
        all(abs(rr[k]["carnet"] - rnow[k]["carnet"]) <= 60 for k in NS_PROFILES),
        " ; ".join(f"{k} {rr[k]['carnet'] - rnow[k]['carnet']:+d} s" for k in NS_PROFILES))
    chk("DEC-163 : après Léa, 100 % automatique : plus aucun client ne part sans le reste (sert tout et jamais)",
        all(runs[s]["unserved_hire"] == runs[s]["unserved"] for s in ("tout", "jamais") if runs[s]["unserved_hire"] is not None)
        and runs["jamais"]["unserved_hire"] is not None,
        " ; ".join(f"{s} {runs[s]['unserved_hire']} -> {runs[s]['unserved']}" for s in ("tout", "jamais")))
    lea_j = runs["jamais"]["ev"].get("HireTickets")
    wj = max(ns_waits_open(runs["jamais"], end=NS_T_MAX, upto=lea_j)) if lea_j else (NS_T_MAX, 0)
    chk("DEC-163 : le joueur qui ne sert jamais n'est jamais bloqué : il achète au moins une plaque toutes les 4 min et "
        "embauche Léa (100 % automatique) avant 25 min",
        lea_j is not None and lea_j <= NS_T_MAX and wj[0] <= 240,
        f"Léa {mmss(lea_j)} ; plus longue attente avant Léa {wj[0]} s à {mmss(wj[1])}")
    wj10 = max(ns_waits_open(runs["jamais"]))
    tag = "atteint" if wj10[0] <= 60 else "NON ATTEINT (à trancher, voir NOUVEAU_DEBUT_ECONOMIE §13)"
    print(f" [OBJECTIF {tag}] joueur qui ne sert jamais : un achat toutes les 60 s au plus de 0 à 10 min : {wj10[0]} s à "
          f"{mmss(wj10[1])} (avec 100 % automatique : "
          f"{max(ns_waits_open(ns_simulate(ns_scenario(pads, serve='jamais', auto=1.0))))[0]} s)")
    prices = {k: v["price"] for k, v in ns_scenario(pads)["by_id"].items()}
    full = ns_pad_income()
    inc = ns_pad_income(prices=prices)
    print(" Retirées (remboursement > 10 min sans coup de pouce, prix seul) : " + ", ".join(
        f"{k} {full[k]:g} €/s pour {prices[k]} € ({prices[k] / full[k] / 60:.0f} min)" for k in full if k not in inc))
    print(" €/s ajoutés par plaque (PadIncomePerSecond, sans coup de pouce) : "
          + ", ".join(f"{k} {v:g}" for k, v in inc.items()))
    cfg_inc = ns_config_pad_income()
    if cfg_inc is None:
        print(" [EN ATTENTE] Config/EconomyNewStart.PadIncomePerSecond absente : valeurs seulement proposées")
    else:
        diff = sorted(set(inc) ^ set(cfg_inc)) + [k for k in inc if k in cfg_inc and abs(inc[k] - cfg_inc[k]) > 1e-9]
        chk("Config ↔ simulation : EconomyNewStart.PadIncomePerSecond = gains simulés (€/s, unité stockée, au dixième)",
            not diff, "identiques" if not diff else f"différent : {diff}")


def ns_lea6_checks(pads, chk, prof):
    """Léa vers 6 min (créateur, 2026-12-12 : « un tout petit peu plus tôt », ni 2:30 ni 10:20) : avant/après contre
    NS_BEFORE_LEA6 pour les 3 joueurs (profil moyen) et les 3 profils (servent tout)."""
    before = {s: ns_simulate(ns_scenario(pads, serve=s, **NS_BEFORE_LEA6)) for s in NS_SERVES}
    after = {s: ns_simulate(ns_scenario(pads, serve=s)) for s in NS_SERVES}
    bp = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_LEA6)) for k in NS_PROFILES}
    print("\n--- Léa vers 6 min : avant (Léa 11 500 € après la location niv. 2) / après (7 000 € après Welcome8) ---")
    print(f" {'joueur':<8} | {'Léa':>13} | {'buvette':>13} | {'carnet':>13} | {'+ longue attente 0-10 min':>25} | "
          f"{'recette 0-10 min':>19}")
    for s in NS_SERVES:
        b, a = before[s], after[s]
        wb, wa = max(ns_waits_open(b)), max(ns_waits_open(a))
        print(f" {s:<8} | {mmss(b['ev'].get('HireTickets')):>5} -> {mmss(a['ev'].get('HireTickets')):>5} | "
              f"{mmss(b['ev'].get('Buvette')):>5} -> {mmss(a['ev'].get('Buvette')):>5} | "
              f"{mmss(b['carnet']):>5} -> {mmss(a['carnet']):>5} | {wb[0]:>4} s -> {wa[0]:>3} s (à {mmss(wa[1])}) | "
              f"{sum(m[5] for m in b['minutes'][:10]):>7} -> {sum(m[5] for m in a['minutes'][:10]):>7} €")
    print(" Profils (servent tout) : " + " ; ".join(
        f"{k} Léa {mmss(bp[k]['ev'].get('HireTickets'))} -> {mmss(prof[k]['ev'].get('HireTickets'))}, carnet "
        f"{mmss(bp[k]['carnet'])} -> {mmss(prof[k]['carnet'])}" for k in NS_PROFILES))
    lm, lh, lj = (after[s]["ev"].get("HireTickets") for s in NS_SERVES)
    # DEC-166 (recalage) : 7:00-8:00 -> 6:30-8:00 pour le joueur qui sert la moitié. Il ne paie plus les 4 pastilles du
    # téléski (5 430 €) avant Léa : 7:17 -> 6:40. Sens gardé : plus tard que le moyen (fenêtre 5:30-6:30), jamais après 8:00.
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : 6:30-8:00 -> 5:30-7:30 pour
    # le joueur qui sert la moitié (toujours après le moyen, qui passe à 4:30-5:30).
    chk("Léa vers 6 min : le joueur qui sert la moitié l'embauche entre 5:30 et 7:30, après le moyen ; celui qui ne sert "
        "jamais avant 15:00 (puis tout est automatique)",
        lh is not None and 330 <= lh <= 450 and lm is not None and lh > lm and lj is not None and lj <= 900,
        f"sert tout {mmss(lm)} ; la moitié {mmss(lh)} ; jamais {mmss(lj)} (avant : "
        + ", ".join(mmss(before[s]["ev"].get("HireTickets")) for s in NS_SERVES) + ")")
    # DEC-166 (recalage) : référence d'avant « Léa vers 6 min » mise dans la structure d'aujourd'hui (ns_now).
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : comparaison SANS l'accélération
    # des deux côtés (NS_BEFORE_SOIR) : effet de « Léa vers 6 min » seule, comme avant.
    bnow = {k: ns_simulate(ns_scenario(pads, profile=k, **ns_now({**NS_BEFORE_LEA6, **NS_BEFORE_SOIR})))
            for k in NS_PROFILES}
    p1x = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_SOIR)) for k in NS_PROFILES}
    dc = {k: p1x[k]["carnet"] - bnow[k]["carnet"] for k in NS_PROFILES}
    cash = ns_cash_at_carnet(p1x["moyen"]) - ns_cash_at_carnet(bnow["moyen"])
    chk("Léa vers 6 min : la suite ne change pas : carnet à ±60 s d'avant (structure DEC-166, 3 profils, servent tout) et "
        "argent au carnet à ±1 500 € (moyen) : la courbe B part du même endroit",
        all(abs(v) <= 60 for v in dc.values()) and abs(cash) <= 1500,
        " ; ".join(f"{k} {dc[k]:+d} s" for k in NS_PROFILES) + f" ; argent au carnet {cash:+d} €")
    r = prof["moyen"]
    prices = {pid: price for _t, pid, price, _m, _a in r["log"]}
    i = NS_PROPOSAL["order"].index("HireTickets")
    prev = max(prices.get(p, 0) for p in NS_PROPOSAL["order"][:i])
    lea_t = r["ev"]["HireTickets"]
    per_min = next((m[5] for m in r["minutes"] if m[0] == lea_t // 60 + 1), None)
    chk("Léa reste une vraie étape : sa propre plaque, plus chère que toute plaque achetée avant elle",
        prices["HireTickets"] > prev,
        f"{prices['HireTickets']} € contre {prev} € au plus avant ; recette des clients de sa minute {per_min} €")
    # Après l'embauche, plus personne n'attend le joueur : la cadence du guichet (Léa, caisse, terminal, 2e guichet)
    # doit suivre les arrivées jusqu'au carnet, sinon la file grossit (patience de 60 s après l'embauche).
    owned, worst = set(), None
    for _t, pid, _pr, _m, arr in r["log"]:
        owned.add(pid)
        if pid == "Notebook":
            break
        if "HireTickets" not in owned:
            continue
        cap = (LEA_PER_MIN * (2 if "SecondCounter" in owned else 1)
               * math.prod(COUNTER_EQUIP[p] for p in owned if p in COUNTER_EQUIP))
        if worst is None or arr / cap > worst[0]:
            worst = (arr / cap, pid, arr, cap)
    gb = {k: max(ns_purchase_gaps(v, v["ev"]["LiftOpen"], v["carnet"])) for k, v in (("avant", bp["moyen"]), ("après", r))}
    chk("Léa vers 6 min : de l'ouverture du téléski au carnet, jamais plus de 60 s sans achat (moyen ; 0-10 min : 45 s, "
        "contrôle DEC-162)", gb["après"] <= 60, f"plus long {gb['après']} s (avant : {gb['avant']} s)")
    chk("après Léa : le guichet suit les arrivées jusqu'au carnet (arrivées/min <= cadence, moyen)",
        worst is not None and worst[0] <= 1.0,
        f"le plus serré après {worst[1]} : {worst[2]:.1f} arrivées/min pour {worst[3]:.1f}/min" if worst else "—")


def ns_tbar1_checks(pads, chk, prof):
    """DEC-165 (créateur, test PS5 de midi, 2026-12-12) : « 1re amélioration du téléski en plaque vers 2-3 min » :
    TBar1 (Perches rapprochées, 500 €, débit du téléski +25 %) juste après Welcome2. Avant/après contre NS_BEFORE_165."""
    before = {s: ns_simulate(ns_scenario(pads, serve=s, **NS_BEFORE_165)) for s in NS_SERVES}
    after = {s: ns_simulate(ns_scenario(pads, serve=s)) for s in NS_SERVES}
    bp = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_165)) for k in NS_PROFILES}
    print("\n--- DEC-165 : 1re amélioration du téléski (TBar1) : avant (après Welcome3) / après (après Welcome2) ---")
    print(f" {'joueur':<8} | {'TBar1':>13} | {'Léa':>13} | {'carnet':>13} | {'+ longue attente 0-10 min':>25}")
    for s in NS_SERVES:
        b, a = before[s], after[s]
        wb, wa = max(ns_waits_open(b)), max(ns_waits_open(a))
        print(f" {s:<8} | {mmss(b['ev'].get('TBar1')):>5} -> {mmss(a['ev'].get('TBar1')):>5} | "
              f"{mmss(b['ev'].get('HireTickets')):>5} -> {mmss(a['ev'].get('HireTickets')):>5} | "
              f"{mmss(b['carnet']):>5} -> {mmss(a['carnet']):>5} | {wb[0]:>4} s -> {wa[0]:>3} s (à {mmss(wa[1])})")
    print(" Profils (servent tout) : " + " ; ".join(
        f"{k} TBar1 {mmss(bp[k]['ev'].get('TBar1'))} -> {mmss(prof[k]['ev'].get('TBar1'))}, Léa "
        f"{mmss(bp[k]['ev'].get('HireTickets'))} -> {mmss(prof[k]['ev'].get('HireTickets'))}, carnet "
        f"{mmss(bp[k]['carnet'])} -> {mmss(prof[k]['carnet'])}" for k in NS_PROFILES))
    tm, th = after["tout"]["ev"].get("TBar1"), after["moitié"]["ev"].get("TBar1")
    tp = {k: prof[k]["ev"].get("TBar1") for k in NS_PROFILES}
    # Fenêtre du créateur 2:00-3:00 pour le moyen (sert tout ou la moitié) ; rapide et flâneur : ×0,75 de 2:00 et
    # ×1,25 de 3:00 (1:30-3:45), règle des profils de la skill d'équilibrage.
    chk("DEC-165 : 1re amélioration du téléski (TBar1) vers 2-3 min : moyen qui sert tout et qui sert la moitié entre "
        "2:00 et 3:00 ; rapide et flâneur entre 1:30 et 3:45",
        tm is not None and th is not None and 120 <= tm <= 180 and 120 <= th <= 180
        and all(v is not None and 90 <= v <= 225 for v in tp.values()),
        f"tout {mmss(tm)} ; moitié {mmss(th)} ; " + " ; ".join(f"{k} {mmss(v)}" for k, v in tp.items())
        + f" (avant : tout {mmss(before['tout']['ev'].get('TBar1'))}, moitié "
        f"{mmss(before['moitié']['ev'].get('TBar1'))})")
    order = NS_PROPOSAL["order"]
    first_lift = min(order.index(p) for p in order if p.startswith("TBar"))
    chk("DEC-165 : TBar1 est la 1re amélioration du téléski de l'ordre, après l'ouverture du téléski (pas avant la "
        "cinématique)", order[first_lift] == "TBar1" and "TBar1" not in NS_PROPOSAL["before_lift"],
        f"place {order.index('TBar1') + 1} sur {len(order)}, après {order[order.index('TBar1') - 1]}")
    # DEC-166 (recalage) : référence d'avant DEC-165 mise dans la structure d'aujourd'hui (ns_now), mêmes ±30 s.
    bnow = {k: ns_simulate(ns_scenario(pads, profile=k, **ns_now(NS_BEFORE_165))) for k in NS_PROFILES}
    dl = {k: prof[k]["ev"]["HireTickets"] - bnow[k]["ev"]["HireTickets"] for k in NS_PROFILES}
    dc = {k: prof[k]["carnet"] - bnow[k]["carnet"] for k in NS_PROFILES}
    chk("DEC-165 : la suite ne change pas : Léa et carnet à ±30 s d'avant DEC-165 (structure DEC-166, 3 profils, servent "
        "tout)",
        all(abs(v) <= 30 for v in dl.values()) and all(abs(v) <= 30 for v in dc.values()),
        " ; ".join(f"{k} Léa {dl[k]:+d} s, carnet {dc[k]:+d} s" for k in NS_PROFILES))


def ns_dec166_checks(pads, chk, prof):
    """DEC-166 (créateur, 2026-12-12 13 h 27) : 2e guichet juste après le carnet (temps mort de 11 min) ; TBar1 seule
    plaque du téléski, TBar2 à TBar8 par la fiche (joueur de référence : il achète quand la file du téléski atteint
    NS_MENU_REF skieurs). Avant/après contre NS_BEFORE_166 (Config après DEC-165)."""
    before = {s: ns_simulate(ns_scenario(pads, serve=s, **NS_BEFORE_166)) for s in NS_SERVES}
    after = {s: ns_simulate(ns_scenario(pads, serve=s)) for s in NS_SERVES}
    bp = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_166)) for k in NS_PROFILES}
    print("\n--- DEC-166 : 2e guichet après le carnet, téléski par la fiche : avant (Config après DEC-165) / après ---")
    print(f" {'joueur':<8} | {'TBar1':>13} | {'Léa':>13} | {'carnet':>13} | {'2e guichet':>13} | "
          f"{'+ longue attente 0-10 min':>25} | {'file téléski max':>16}")
    for s in NS_SERVES:
        b, a = before[s], after[s]
        wb, wa = max(ns_waits_open(b)), max(ns_waits_open(a))
        print(f" {s:<8} | {mmss(b['ev'].get('TBar1')):>5} -> {mmss(a['ev'].get('TBar1')):>5} | "
              f"{mmss(b['ev'].get('HireTickets')):>5} -> {mmss(a['ev'].get('HireTickets')):>5} | "
              f"{mmss(b['carnet']):>5} -> {mmss(a['carnet']):>5} | "
              f"{mmss(b['ev'].get('SecondCounter')):>5} -> {mmss(a['ev'].get('SecondCounter')):>5} | "
              f"{wb[0]:>4} s -> {wa[0]:>3} s (à {mmss(wa[1])}) | {b['lift_q_max_after']:>5} -> {a['lift_q_max_after']:>3}")
    print(" Profils (servent tout) : " + " ; ".join(
        f"{k} Léa {mmss(bp[k]['ev'].get('HireTickets'))} -> {mmss(prof[k]['ev'].get('HireTickets'))}, carnet "
        f"{mmss(bp[k]['carnet'])} -> {mmss(prof[k]['carnet'])}, 2e guichet {mmss(prof[k]['ev'].get('SecondCounter'))}"
        for k in NS_PROFILES))
    r = prof["moyen"]
    print(" Pastilles du téléski achetées par la fiche (moyen, file >= " + str(NS_MENU_REF) + ") : " + ", ".join(
        f"{pid} {mmss(t)} ({price} €)" for t, pid, price, *_ in r["log"] if pid in NS_LIFT_MENU_IDS) + " ; au carnet "
        f"débit du téléski x{1.25 ** sum(1 for p in r['bought'] if p.startswith('TBar')):.2f}")
    # Sensibilité au comportement du joueur devant la fiche (le jeu ne le guide plus) : 0 = dès qu'il peut (borne haute
    # des dépenses), None = jamais (borne basse ; débit du téléski de TBar1 seul).
    print(" Sensibilité (moyen qui sert tout) : comportement | Léa | carnet | + longue attente 0-10 min | file max | "
          "pastilles du téléski au carnet")
    for name, m in (("dès qu'il peut (file >= 0)", 0),) + NS_MENUS:
        v = ns_simulate(ns_scenario(pads, menu=m))
        print(f"   {name:<26} | {mmss(v['ev'].get('HireTickets')):>5} | {mmss(v['carnet']):>5} | "
              f"{max(ns_waits_open(v))[0]:>3} s | {v['lift_q_max_after']:>3} | "
              f"{sum(1 for p in v['bought'] if p.startswith('TBar'))}")
    never = {k: ns_simulate(ns_scenario(pads, profile=k, menu=None)) for k in NS_PROFILES}
    print(" [RISQUE] joueur qui n'ouvre jamais la fiche du téléski : file max " + ", ".join(
        f"{k} {v['lift_q_max_after']}" for k, v in never.items()) + " skieurs (débit 8,3/min contre 17,7 arrivées/min "
        "au carnet) ; l'argent ne change pas (les clients paient au guichet) : invite « Améliorer » à rendre visible.")

    order = NS_PROPOSAL["order"]
    lift = [p for p in order if p.startswith("TBar")]
    nb = order.index("Notebook")
    chk("DEC-166 : TBar1 seule pastille du téléski de l'ordre (TBar2 à TBar8 toutes retirées, rangs de ligne gardés) ; "
        "2e guichet juste après le carnet",
        lift == ["TBar1"] and not any(p in NS_LIFT_MENU_IDS for p in NS_PROPOSAL["after_notebook"])
        and order[nb + 1:nb + 2] == ["SecondCounter"] and "SecondCounter" not in order[:nb],
        f"téléski {lift} ; après le carnet : {order[nb + 1:]} + {NS_PROPOSAL['after_notebook']}")
    sc = {k: prof[k]["ev"].get("SecondCounter") for k in NS_PROFILES}
    chk("DEC-166 : 2e guichet acheté pendant la Fête x2, au plus 60 s après le carnet (3 profils)",
        all(sc[k] is not None and 0 <= sc[k] - prof[k]["carnet"] <= 60 for k in NS_PROFILES),
        " ; ".join(f"{k} +{sc[k] - prof[k]['carnet']} s" for k in NS_PROFILES))
    lea = r["ev"]["HireTickets"]
    wa = max(ns_purchase_gaps(r, lea, r["carnet"]))
    wb = max(ns_purchase_gaps(bp["moyen"], bp["moyen"]["ev"]["HireTickets"], bp["moyen"]["carnet"]))
    chk("DEC-166 : plus de temps mort entre Léa et le carnet : jamais plus de 45 s sans achat (moyen)", wa <= 45,
        f"plus long {wa} s (avant : {wb} s, devant le 2e guichet)")
    q = {k: prof[k]["lift_q_max_after"] for k in NS_PROFILES}
    q["moitié"] = after["moitié"]["lift_q_max_after"]
    chk(f"DEC-166 : joueur de référence (fiche ouverte quand la file atteint {NS_MENU_REF}) : file du téléski < 12 jusqu'au "
        "carnet (3 profils et joueur qui sert la moitié)", all(v < 12 for v in q.values()),
        " ; ".join(f"{k} {v}" for k, v in q.items()))


def ns_config_pad_income():
    import re
    path = os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyNewStart.luau")
    try:
        src = open(path, encoding="utf-8").read()
    except OSError:
        return None
    m = re.search(r"\bPadIncomePerSecond\s*=\s*\{([^}]*)\}", src)
    if not m:
        return None
    return {k: float(v) for k, v in re.findall(r"^\s*([A-Za-z0-9]+)\s*=\s*(\d+(?:\.\d+)?)", m.group(1), re.M)}


# ---------------------------------------------------------------------------
# DEC-167 (2026-12-12) : pourboire à paliers et car doré (NOUVEAU_DEBUT_ECONOMIE §14). VALEURS PROPOSÉES, rien dans la
# Config. Le hasard est tiré par le SERVEUR au moment où le client est servi, jamais payant (aucun lien avec les Robux) ;
# ici : random.Random(graine fixe), donc la sortie est reproductible.
# ---------------------------------------------------------------------------
NS_TIPS = {
    # (multiplicateur, chance PAR CLIENT SERVI), du plus rare au plus fréquent ; « le plus fort s'applique » avec le coup de
    # pouce, la Fête et le car doré (aucun produit des multiplicateurs).
    "tiers": [(120, 0.0001), (25, 0.0043), (5, 0.02)],
    "gap_s": 6,                       # au plus un pourboire toutes les 6 s (les effets ne se chevauchent pas)
    "first_at": 6, "first_mult": 5,   # aucun pourboire avant le 6e client servi ; le 6e en donne toujours un (au moins ×5)
    # Plafond par palier en minutes de recette théorique de la station (arrivées x dépense x coup de pouce) : un palier
    # qui vaudrait plus est RÉTROGRADÉ au palier du dessous. ×25 : plus de 1,6 min -> ×5 (avant ~3:00) ; ×120 : plus de
    # 5 min -> ×25 (jamais avant ~30 min de jeu, à 23,8 skieurs/min).
    "caps": {25: 1.6, 120: 5.0},
}
NS_GOLD = {
    "mult": 10, "first_s": 480, "every_s": 720, "jitter_s": 45,   # 1er car vers 8:00, puis toutes les 12 min (±45 s)
    "size_min": 3, "size_div": 5,     # passagers = max(3, arrivées par minute / 5) : ~2 min de recette par car
}
NS_SKIERS_10, NS_SKIERS_60 = 14, 52   # skieurs visibles par minute à 10 min et 1 h (ARGENT_QUI_ACCELERE §5.1)
NS_TIP_SEED = 20261212
NS_TIP_RUNS = {"moyen": 200, "rapide": 100, "flâneur": 100}


def ns_skiers_per_min(t_min):
    """Skieurs (= clients qui paient au guichet) par minute après le carnet : 14 à 10 min, 52 à 60 min, exponentielle."""
    return NS_SKIERS_10 * (NS_SKIERS_60 / NS_SKIERS_10) ** ((max(t_min, 10.0) - 10.0) / 50.0)


def ns_clients_between(a_min, b_min):
    """Clients servis entre a et b minutes (modèle de ns_skiers_per_min, intégrale exacte)."""
    if b_min <= a_min:
        return 0.0
    a_min = max(a_min, 10.0)
    k = math.log(NS_SKIERS_60 / NS_SKIERS_10) / 50.0
    return (ns_skiers_per_min(b_min) - ns_skiers_per_min(a_min)) / k if b_min > a_min else 0.0


def ns_tips_runs(pads, profile, serve, n, tips=NS_TIPS, gold=NS_GOLD, seed=NS_TIP_SEED):
    return [ns_simulate(ns_scenario(pads, profile=profile, serve=serve, tips=tips, gold=gold,
                                    rng=random.Random(seed + 7919 * i + 13 * len(profile) + len(serve))))
            for i in range(n)]


def ns_tips_analysis(runs, base):
    """Statistiques d'un lot de runs avec pourboires et car doré, contre la référence sans eux."""
    n = len(runs)

    def shift(key):
        g = (lambda r: r["carnet"]) if key == "carnet" else (lambda r: r["ev"].get(key))
        return sum(g(r) - g(base) for r in runs) / n

    firsts = sorted(min([x[0] for x in r["tip_log"] if x[1]] or [9999]) for r in runs)
    # Probabilités sur la durée : dans la simulation + le modèle de skieurs après sa fin (14 -> 52 skieurs/min).
    p25 = [t for m, t in NS_TIPS["tiers"] if m == 25][0]
    p120 = [t for m, t in NS_TIPS["tiers"] if m == 120][0]
    miss25 = sum((0 if any(x[1] == 25 and x[0] <= 900 for x in r["tip_log"]) else
                  (1 - (p25 + p120)) ** ns_clients_between(r["t_end"] / 60, 15) ) for r in runs) / n
    # ×120 : verrouillé tant qu'il vaut plus de caps[120] minutes de recette : (119 clients) / skieurs par minute.
    t120 = 10.0 + 50.0 * math.log(119 / NS_TIPS["caps"][120] / NS_SKIERS_10) / math.log(NS_SKIERS_60 / NS_SKIERS_10)
    n120 = ns_clients_between(t120, 60)
    gold_ev = [x for r in runs for x in r["tip_log"] if x[3]]
    cars = sum(len(r["gold_log"]) for r in runs)
    tip_ev = [x for r in runs for x in r["tip_log"] if x[1] and not x[3]]
    earned = sum(r["earned"] for r in runs)
    bonus = sum(x[2] for r in runs for x in r["tip_log"])
    return {
        "n": n, "lea": shift("HireTickets"), "carnet": shift("carnet"), "second": shift("SecondCounter"),
        "first_med": firsts[n // 2], "first_min": firsts[0], "first_max": firsts[-1],
        "p25_15": 1 - miss25, "t120": t120, "n120": n120, "p120_60": 1 - (1 - p120) ** n120,
        "bonus_share": bonus / earned, "uplift": bonus / (earned - bonus), "n5": sum(1 for x in tip_ev if x[1] == 5) / n,
        "n25": sum(1 for x in tip_ev if x[1] == 25) / n, "n120_sim": sum(1 for x in tip_ev if x[1] == 120),
        "cars": cars / n, "car_first": sorted(r["gold_log"][0][0] for r in runs if r["gold_log"])[
            len([1 for r in runs if r["gold_log"]]) // 2] if cars else None,
        "car_size_first": S_med([r["gold_log"][0][1] for r in runs if r["gold_log"]]) if cars else None,
        "car_min": (sum(x[2] for x in gold_ev) / max(1, cars)) / max(1, sum(x[4] for x in gold_ev) / max(1, len(gold_ev)))
        if gold_ev else 0.0,
        "plates25": max([x[5] for r in runs for x in r["tip_log"] if x[1] == 25 and not x[3]] or [0]),
        "plates_gold": max([x[5] for r in runs for x in r["tip_log"] if x[3]] or [0]),
        "tip_bonus_share": sum(x[2] for r in runs for x in r["tip_log"] if not x[3]) / earned,
        "gold_bonus_share": sum(x[2] for x in gold_ev) / earned,
    }


def S_med(xs):
    xs = sorted(xs)
    return xs[len(xs) // 2]


def ns_tips_section(pads, chk, prof):
    print("\n" + "=" * 110)
    print("=== DEC-167 : pourboire à paliers et car doré (NOUVEAU_DEBUT_ECONOMIE §14), valeurs proposées ===")
    print("=" * 110)
    print(f" Pourboire : {', '.join(f'x{m} {p:.4%}' for m, p in NS_TIPS['tiers'])} par client servi ; 6 s d'écart ; "
          f"1er pourboire (x5) au {NS_TIPS['first_at']}e client servi ; plafonds {NS_TIPS['caps']} min de recette.")
    print(f" Car doré : x{NS_GOLD['mult']}, 1er vers {mmss(NS_GOLD['first_s'])}, puis toutes les {NS_GOLD['every_s'] // 60} min "
          f"(+-{NS_GOLD['jitter_s']} s) ; passagers = max({NS_GOLD['size_min']}, arrivées/min / {NS_GOLD['size_div']}) ; "
          "pris sur les arrivées normales (aucun client en plus).")
    cases = [("moyen", "tout"), ("moyen", "moitié"), ("rapide", "tout"), ("flâneur", "tout"), ("moyen", "jamais")]
    base = {c: ns_simulate(ns_scenario(pads, profile=c[0], serve=c[1])) for c in cases}
    res = {}
    print(f"\n {'joueur':<16} | {'runs':>4} | {'Léa':>6} | {'carnet':>7} | {'2e guich.':>9} | {'1er pourb.':>10} | "
          f"{'x5':>4} | {'x25':>4} | {'cars':>4} | {'part':>5} | P(x25 15 min)")
    for c in cases:
        runs = ns_tips_runs(pads, c[0], c[1], NS_TIP_RUNS[c[0]] if c[1] != "jamais" else 40)
        a = ns_tips_analysis(runs, base[c])
        res[c] = a
        print(f" {c[0] + ' ' + c[1]:<16} | {a['n']:>4} | {a['lea']:+5.0f}s | {a['carnet']:+6.0f}s | {a['second']:+8.0f}s | "
              f"{mmss(a['first_med']):>10} | {a['n5']:>4.1f} | {a['n25']:>4.2f} | {a['cars']:>4.1f} | "
              f"{a['bonus_share']:>5.1%} | {a['p25_15']:>6.1%}")
    m = res[("moyen", "tout")]
    print(f"\n Joueur moyen qui sert : 1er pourboire {mmss(m['first_med'])} ; P(au moins un x25 en 15 min) "
          f"{m['p25_15']:.1%} ; x120 verrouillé jusqu'à {m['t120']:.1f} min de jeu, puis {m['n120']:.0f} clients avant 60 min : "
          f"P(x120 en 1 h) {m['p120_60']:.1%} (1 chance sur {1 / NS_TIPS['tiers'][0][1]:,.0f} par client).".replace(",", " "))
    print(f" Car doré : 1er vers {mmss(m['car_first'])}, {m['car_size_first']} passagers au 1er car, "
          f"{m['car_min']:.1f} min de recette par car (moyenne de la simulation) ; plus gros achat d'un car : "
          f"{m['plates_gold']} plaque(s) d'un coup. Part des gains : pourboires {m['tip_bonus_share']:.1%}, car "
          f"{m['gold_bonus_share']:.1%}.")
    print("\n Ce que rapporte un pourboire EN PLUS du client normal, en euros (et en minutes de recette de la station) :")
    print("  3 et 10 min : simulation (palier forcé à chaque client, sans plafond, joueur moyen) ; 30 et 60 min : modèle "
          f"({NS_SKIERS_10} -> {NS_SKIERS_60} skieurs/min ; courbe A' : {NS_EPS_30:.0f} EUR/s à 30 min, "
          f"{NS_EPS_60:.0f} EUR/s à 60 min)")
    forced = {}
    for mult in (5, 25, 120):
        runs = ns_tips_runs(pads, "moyen", "tout", 30, tips={"tiers": [(mult, 1.0)], "gap_s": 0, "first_at": 1,
                                                            "first_mult": mult, "caps": {}}, gold=None)
        forced[mult] = {w: [x for r in runs for x in r["tip_log"] if w * 60 <= x[0] < w * 60 + 60] for w in (3, 10)}
    rows = {}
    for mult in (5, 25, 120):
        row = []
        for w in (3, 10):
            ev = forced[mult][w]
            b = S_med([x[2] for x in ev]) / 100
            mins = S_med([x[2] / max(1, x[4]) for x in ev])
            row.append((b, mins))
        for tmin, eps in ((30, NS_EPS_30), (60, NS_EPS_60)):
            client = eps * 60 / ns_skiers_per_min(tmin)
            row.append(((mult - 1) * client, (mult - 1) / ns_skiers_per_min(tmin)))
        rows[mult] = row
    print(f"   {'':<6} | {'3 min':>22} | {'10 min':>22} | {'30 min':>22} | {'60 min':>22}")
    cap = NS_TIPS["caps"]
    for mult in (5, 25, 120):
        cells = []
        for (b, mins), tmin in zip(rows[mult], (3, 10, 30, 60)):
            lock = " verrouillé" if mult in cap and mins > cap[mult] + 0.05 else ""
            cells.append(f"{fmt_eur_short(b)} ({mins:.1f} min){lock}")
        print(f"   x{mult:<5} | " + " | ".join(f"{c:>22}" for c in cells))
    print("   Le palier verrouillé (au-dessus de son plafond en minutes de recette) est RÉTROGRADÉ au palier du dessous.")
    print(f"   x120 au plus : {fmt_eur_short(rows[120][2][0])} à 30 min ({rows[120][2][1]:.1f} min de recette), "
          f"{fmt_eur_short(rows[120][3][0])} à 60 min ({rows[120][3][1]:.1f} min).")
    res["table"] = rows
    return base, res


NS_EPS_30, NS_EPS_60 = 5_900.0, 133_500.0   # EUR/s du joueur moyen, courbe A' (COURBE_EUROS_PAR_SECONDE §5, non contrôlé ici)


def fmt_eur_short(v):
    for k, suf in ((1e9, " Md"), (1e6, " M"), (1e3, " k")):
        if v >= k:
            return f"{v / k:.1f}".replace(".", ",") + suf + " EUR"
    return f"{v:.0f} EUR"


def ns_tips_checks(pads, chk, prof):
    base, res = ns_tips_section(pads, chk, prof)
    m, mh, mr, mf, mj = (res[c] for c in (("moyen", "tout"), ("moyen", "moitié"), ("rapide", "tout"),
                                          ("flâneur", "tout"), ("moyen", "jamais")))
    chk("DEC-167 : 1er pourboire (x5) vers 2-3 min pour le joueur moyen (entre 2:00 et 3:00), rapide >= 1:30, moitié et "
        "flâneur <= 4:00", 120 <= m["first_med"] <= 180 and mr["first_med"] >= 90 and mh["first_med"] <= 240
        and mf["first_med"] <= 240,
        f"moyen {mmss(m['first_med'])}, rapide {mmss(mr['first_med'])}, moitié {mmss(mh['first_med'])}, flâneur "
        f"{mmss(mf['first_med'])}")
    chk("DEC-167 : un x25 dans les 15 premières minutes pour environ un joueur sur deux (45 % à 55 %, joueur moyen)",
        0.45 <= m["p25_15"] <= 0.55, f"{m['p25_15']:.1%}")
    chk("DEC-167 : un x120 pour environ 1 joueur sur 10 dans sa 1re heure (8 % à 12 %)", 0.08 <= m["p120_60"] <= 0.12,
        f"{m['p120_60']:.1%} ; verrouillé avant {m['t120']:.0f} min")
    rows = res["table"]
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : x25 au plus 4 -> 6 plaques
    # d'un coup : prix des plaques inchangés, recette x2, donc 1,6 min de recette paie plus de plaques. À REVOIR (plafond
    # du x25 en minutes) si DEC-167 est codé : valeurs encore seulement proposées, rien dans la Config.
    chk("DEC-167 plafonds : x120 jamais tiré avant 25 min de jeu (0 dans la simulation) et d'au plus 5 min de recette ; x25 d'au "
        "plus 1,6 min de recette et 6 plaques d'un coup avant le carnet (4 avant l'accélération du 12/12 soir)",
        m["t120"] >= 25 and all(a["n120_sim"] == 0 for a in res.values() if isinstance(a, dict) and "n120_sim" in a)
        and 119 / ns_skiers_per_min(m["t120"]) <= NS_TIPS["caps"][120] + 1e-6
        and max(a["plates25"] for a in res.values() if isinstance(a, dict) and "plates25" in a) <= 6,
        f"x120 débloqué à {m['t120']:.1f} min ({119 / ns_skiers_per_min(m['t120']):.1f} min de recette) ; x25 : "
        f"{max(a['plates25'] for a in res.values() if isinstance(a, dict) and 'plates25' in a)} plaque(s) au plus")
    chk("DEC-167 : x120 à 60 min = au plus 3 min de recette et x120 à 30 min = au plus 5,1 min (jamais un saut de palier)",
        rows[120][3][1] <= 3.0 and rows[120][2][1] <= 5.1, f"30 min {rows[120][2][1]:.2f} min, 60 min {rows[120][3][1]:.2f} min")
    chk("DEC-167 car doré : 1er car entre 7:15 et 8:45 (médiane) ; au plus 3 min de recette par car ; pas plus de 2 plaques "
        "d'un coup", 435 <= m["car_first"] <= 525 and m["car_min"] <= 3.0 and m["plates_gold"] <= 2,
        f"1er car {mmss(m['car_first'])}, {m['car_size_first']} passagers, {m['car_min']:.1f} min de recette, "
        f"{m['plates_gold']} plaque(s)")
    chk("DEC-167 effet moyen (joueur moyen qui sert) : Léa au plus 45 s plus tôt, carnet et 2e guichet au plus 90 s plus tôt ; "
        "carnet rapide jamais avant 6:00 (fenêtre de l'accélération du 12/12 soir ; 6:45 avant)",
        m["lea"] >= -45 and m["carnet"] >= -90 and m["second"] >= -90 and base[("rapide", "tout")]["carnet"] + mr["carnet"] >= 360,
        f"Léa {m['lea']:+.0f} s, carnet {m['carnet']:+.0f} s, 2e guichet {m['second']:+.0f} s ; rapide carnet "
        f"{mmss(base[('rapide', 'tout')]['carnet'] + mr['carnet'])}")
    chk("DEC-167 : pourboires + car <= 25 % des gains des clients (primes, D11 : minoritaires), 11 premières minutes",
        all(a["bonus_share"] <= 0.25 for a in (m, mr, mh)),
        f"moyen {m['bonus_share']:.1%}, rapide {mr['bonus_share']:.1%}, moitié {mh['bonus_share']:.1%}, flâneur "
        f"{mf['bonus_share']:.1%}")
    chk("DEC-167 : le joueur qui ne sert jamais n'a aucun pourboire avant Léa (seul un client servi donne un pourboire)",
        mj["first_med"] >= base[("moyen", "jamais")]["ev"]["HireTickets"] - 1, f"1er pourboire {mmss(mj['first_med'])}, "
        f"Léa {mmss(base[('moyen', 'jamais')]['ev']['HireTickets'])}")
    # Les valeurs par défaut ne changent rien : sans pourboire ni car, la simulation donne les mêmes heures qu'avant.
    r0 = ns_simulate(ns_scenario(pads))
    chk("DEC-167 : sans pourboire ni car (par défaut) la simulation est inchangée (Léa 5:34, carnet 9:38)",
        r0["ev"]["HireTickets"] == base[("moyen", "tout")]["ev"]["HireTickets"] and not r0["tip_log"],
        f"Léa {mmss(r0['ev']['HireTickets'])}, carnet {mmss(r0['carnet'])}")
    return res



def ns_section(cfg, pads, chk):
    print("\n" + "=" * 110)
    print("=== NOUVEAU DÉBUT (DEC-137) : OpenSlope, Welcome1, café, guichet, cinématique, téléski ===")
    print("=" * 110)
    runs = {}
    print(f"\n {'variante':<72} | {'piste':>5} | {'W1':>5} | {'café':>5} | {'guich.':>6} | {'ciné':>5} | "
          f"{'fin':>5} | {'en poche':>8} | {'salve':>5} | {'Léa':>5} | {'carnet':>6} | {'perdus':>6} | {'+long':>5}")
    for key, name, over in NS_VARIANTS:
        r = ns_simulate(ns_scenario(pads, **over))
        runs[key] = r
        e = r["ev"]
        print(f" {name:<72} | {mmss(e.get('OpenSlope')):>5} | {mmss(e.get('Welcome1')):>5} | "
              f"{mmss(e.get('CafeCrepes')):>5} | {mmss(e.get('Counter')):>6} | {mmss(e.get('CinematicStart')):>5} | "
              f"{mmss(e.get('LiftOpen')):>5} | {r['money_at'].get('after_carousel', 0):>6} € | {r['salve']:>5} | "
              f"{mmss(e.get('HireTickets')):>5} | {mmss(r['carnet']):>6} | {r['lost_rental'] + r['lost_counter']:>6} | "
              f"{max(r['gaps3']) if r['gaps3'] else 0:>3} s")
    print(" en poche = argent à la fin du carrousel ; salve = achats de l'ouverture du téléski à 30 s après le carrousel ;"
          "\n +long = plus longue attente entre deux récompenses de 0:08 à 3:00, cinématique et carrousel non comptés")

    prof = {k: ns_simulate(ns_scenario(pads, profile=k)) for k in NS_PROFILES}
    r = prof["moyen"]
    e = r["ev"]
    print("\n--- Proposition retenue, joueur moyen : chronologie jusqu'au carnet ---")
    print(f" {'temps':>6} | {'achat':<14} | {'prix':>7} | {'en poche après':>14} | {'arrivées/min':>12}")
    marks = [(e.get("Counter"), "   1er client encaissé après le café"),
             (e.get("CinematicStart"), "   cinématique « L'héritage » (3 s + 44 s)"),
             (e.get("LiftOpen"), "   OpenTBar accordé (+1 000 €), téléski ouvert ; puis carrousel (20 s)"),
             (e.get("Star1"), "   1re étoile (+4 000 €)")]
    rows = [(tt, 0, f" {mmss(tt):>6} | {pid:<14} | {price:>5} € | {money:>12} € | {arr:>12.1f}")
            for tt, pid, price, money, arr in r["log"]]
    rows += [(tt, 1, f" {mmss(tt):>6} | {txt}") for tt, txt in marks if tt is not None]
    for _, _, line in sorted(rows):
        print(line)
    ma = r["money_at"]
    print(f" servis {r['served']} (à la main {r['hand']}) ; perdus {r['lost_rental'] + r['lost_counter']} ; "
          f"en poche : 1:00 {ma.get(60)} €, 2:00 {ma.get(120)} €, 3:00 {ma.get(180)} €, 5:00 {ma.get(300)} €, "
          f"10:00 {ma.get(600)} €")
    print("\n Minute par minute (moyen) : min | arrivées/min | téléski/min | guichet/min (Léa) | servis | € des skieurs")
    for m, ar, li, gu, sv, eu in r["minutes"][:15]:
        print(f"   {m:>3} | {ar:>5.1f} | {li:>5.1f} | {gu if gu else 'joueur':>6} | {sv:>3} | {eu:>7} €")
    print("\n Profils : " + " ; ".join(
        f"{k} : café {mmss(v['ev'].get('CafeCrepes'))}, ciné {mmss(v['ev'].get('CinematicStart'))}-"
        f"{mmss(v['ev'].get('LiftOpen'))}, Léa {mmss(v['ev'].get('HireTickets'))}, carnet {mmss(v['carnet'])}"
        for k, v in prof.items()))

    print("\n=== Contrôles du nouveau début ===")
    diffs = {k: (e[k] - v if e.get(k) is not None else None) for k, v in NS_LEAD.items()}
    print(" Heures du §4 (plan du Lead) -> simulation, joueur moyen : " + " ; ".join(
        f"{k} {mmss(NS_LEAD[k])} -> {mmss(e.get(k))} ({d:+d} s)" for k, d in diffs.items()))
    ra = runs["a"]
    print(" Même comparaison, variante a (prix actuels, déclencheur du plan) : " + " ; ".join(
        f"{k} {mmss(ra['ev'].get(k))} ({ra['ev'][k] - v:+d} s)" for k, v in NS_LEAD.items()))
    chk("§4 : OpenSlope et Welcome1 à ±15 s du plan (0:08, 0:12) et dans leurs fenêtres",
        all(abs(diffs[k]) <= 15 for k in ("OpenSlope", "Welcome1")) and 3 <= e["OpenSlope"] <= 15
        and 8 <= e["Welcome1"] <= 25, f"{mmss(e['OpenSlope'])}, {mmss(e['Welcome1'])}")
    # DEC-162 (2026-12-12) : cible du café « vers 0:45-1:00 » (l'ancienne : ±15 s de 0:56 et 0:45-2:00) ; les heures du
    # 1er client après le café et de la cinématique avancent avec lui (anciens seuils : 1:00 et 1:10).
    chk("DEC-162 : café vers 0:45-1:00 (moyen entre 0:40 et 1:00 ; 3 profils au plus tard 1:00)",
        40 <= e["CafeCrepes"] <= 60 and all(v["ev"]["CafeCrepes"] <= 60 for v in prof.values()),
        " ; ".join(f"{k} {mmss(v['ev']['CafeCrepes'])}" for k, v in prof.items())
        + f" (avant DEC-162 : {mmss(runs['R']['ev']['CafeCrepes'])})")
    chk("§4 recalé (NOUVEAU_DEBUT_ECONOMIE §2, DEC-162) : 1er client après le café entre 0:45 et 1:30, <= 45 s après le café",
        45 <= e["Counter"] <= 90 and e["Counter"] - e["CafeCrepes"] <= 45, mmss(e["Counter"]))
    chk("§4 recalé (DEC-162) : cinématique entre 1:00 et 1:40 (au plus tard 2:10), téléski ouvert avant 3:00, 3 profils",
        60 <= e["CinematicStart"] <= 100 and all(v["ev"]["CinematicStart"] <= 130 and v["ev"]["LiftOpen"] < 180
                                                 for v in prof.values()),
        " ; ".join(f"{k} {mmss(v['ev']['CinematicStart'])}-{mmss(v['ev']['LiftOpen'])}" for k, v in prof.items()))
    chk("créateur : café dans les 2 à 3 premières minutes (moyen au plus tard 2:00 ; 3 profils au plus tard 3:00)",
        e["CafeCrepes"] <= 120 and all(v["ev"]["CafeCrepes"] <= 180 for v in prof.values()),
        " ; ".join(f"{k} {mmss(v['ev']['CafeCrepes'])}" for k, v in prof.items()))
    # Profils : temps du central x0,75 (rapide) et x1,25 (prudent), règle de la skill d'équilibrage (DEC-093).
    # Créateur, 2026-12-12 : « Léa un tout petit peu plus tôt », cible ~6 min pour le joueur moyen qui sert (remplace
    # « entre 10:00 et 12:00 » de DEC-137 point 8 ; 2:30 essayé avant, jugé trop tôt). Fenêtre du moyen 5:30-6:30 ;
    # rapide et flâneur : x0,75 de 5:30 et x1,25 de 6:30 (4:07-8:07).
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : 5:30-6:30 -> 4:30-5:30
    # (moyen) ; 4:07-8:07 -> 3:22-6:52 (x0,75 et x1,25). Plancher « pas avant ~4 min » : le moyen garde 4:30.
    chk("accélération du 12/12 soir : Léa vers 5:00 (moyen entre 4:30 et 5:30) ; entre 3:22 et 6:52 (rapide, flâneur : "
        "x0,75 et x1,25)",
        270 <= e["HireTickets"] <= 330 and all(202 <= v["ev"]["HireTickets"] <= 412 for v in prof.values()),
        " ; ".join(f"{k} {mmss(v['ev']['HireTickets'])}" for k, v in prof.items()))
    # DEC-166 (recalage, À CONFIRMER par le créateur) : 12:00-15:00 -> 9:00-12:00 (moyen), même largeur ; rapide et
    # flâneur x0,75 et x1,25 (6:45-15:00). Les 2 décisions du 12/12 retirent du chemin guidé avant le carnet 30 500 € sans
    # €/s (2e guichet 14 500 €, réparation du téléski 16 000 €) : le carnet avance de 2:34 (12:12 -> 9:38).
    # Accélération du 2026-12-12 soir (recalage, demande du créateur : « gagner plus dès le début ») : 9:00-12:00 -> 7:00-9:00
    # (moyen) ; 6:45-15:00 -> 6:00-11:15 (rapide, flâneur). Plancher du créateur « pas avant ~6 min » pour tous.
    chk("accélération du 12/12 soir : carnet et Fête x2 entre 7:00 et 9:00 (moyen) ; entre 6:00 et 11:15 (rapide, "
        "flâneur) (DEC-166 : 9-12)",
        420 <= r["carnet"] <= 540 and all(v["carnet"] is not None and 360 <= v["carnet"] <= 675
                                          for v in prof.values()),
        " ; ".join(f"{k} {mmss(v['carnet'])}" for k, v in prof.items()))
    # Seuil de 15 s de la v1.4 pour le moyen et le rapide ; flâneur (marche x0,75 et 3 s de pause par achat) : 20 s.
    chk("0:08-3:00 : aucune attente > 15 s entre deux récompenses (moyen, rapide ; flâneur 20 s), hors cinématique",
        max(prof["moyen"]["gaps3"]) <= 15 and max(prof["rapide"]["gaps3"]) <= 15 and max(prof["flâneur"]["gaps3"]) <= 20,
        " ; ".join(f"{k} {max(v['gaps3'])} s" for k, v in prof.items()) + f" (variante a : {max(ra['gaps3'])} s)")
    after_c = r["money_at"]["after_carousel"]
    # DEC-162 : les clients paient double à ce moment (coup de pouce au niveau 1 de l'arche) : seuil 4 000 € x facteur.
    w_c = NS_PROPOSAL["welcome"][1] if NS_PROPOSAL.get("welcome") else 1.0
    chk(f"salve lissée : au plus 4 000 € x {w_c:g} (coup de pouce, DEC-162) en poche à la fin du carrousel, au plus 3 "
        "achats d'affilée (x facteur permanent, accélération du 12/12 soir)",
        after_c <= 4000 * w_c * NS_PROPOSAL.get("spend", 1.0) and r["salve"] <= 3,
        f"{after_c} € et {r['salve']} achats (variante a : {ra['money_at']['after_carousel']} € et {ra['salve']})")
    pg = ns_purchase_gaps(r, e["LiftOpen"], r["carnet"])
    chk("de l'ouverture du téléski au carnet : jamais plus de 90 s sans achat (moyen)", max(pg) <= 90,
        f"plus long {max(pg)} s ; {len(pg) + 1} achats")
    # Nouveau modèle avec marche : les secondes où le joueur marche vers l'achat conseillé ou l'achète ne comptent pas
    # (« tout compris » affiché pour la transparence).
    chk("l'argent ne s'entasse pas : jamais plus de 10 s avec 1 000 € de plus que l'achat conseillé sans aller l'acheter",
        r["hoard_max"] <= 10, f"{r['hoard_max']} s ; tout compris (marche vers l'achat) {r['hoard_raw_max']} s ; "
        f"variante a : {ra['hoard_max']} s ; flâneur : {prof['flâneur']['hoard_max']} s")
    chk("aucun client perdu jusqu'au carnet (skieurs sans skis équipés tant que la location n'existe pas)",
        r["lost_rental"] + r["lost_counter"] == 0,
        f"0 ; s'ils repartaient (variante R-) : {runs['R-']['lost_rental']} perdus, Léa "
        f"{mmss(runs['R-']['ev'].get('HireTickets'))}, carnet {mmss(runs['R-']['carnet'])}")
    chk("téléski : file < 12 dès 90 s après son ouverture (capacité >= arrivées)", r["lift_q_max_after"] < 12,
        f"file max {r['lift_q_max_after']}")
    # DEC-166 : sauf les pastilles du téléski hors de l'ordre (menu Améliorer, à sa guise : achetées quand la file se voit).
    want = {p["id"] for p in pads if p["lane"] == "Work"} - set(NS_PROPOSAL["after_notebook"]) - set(NS_LIFT_MENU_IDS)
    base_prices = ns_scenario(pads)["by_id"]
    same = abs(r["arr_mult"] / math.prod(1 + v for v in PROPOSAL["arrivals"].values()) - 1) < 1e-9
    chk("au carnet (+ 2e guichet) : mêmes plaques Work qu'avant, sauf le téléski par la fiche (DEC-166) et la dameuse "
        "après le carnet ; mêmes prix sauf ceux de PadPrices",
        same and want <= (r["bought"] | {"OpenTBar"}) and all(base_prices[p["id"]]["price"] == p["price"]
                                                                for p in pads if p["id"] not in NS_PROPOSAL["pad_prices"]),
        f"arrivées x{r['arr_mult']:.4f} ; manquantes : {sorted(want - r['bought'] - {'OpenTBar'})}")
    arch = [p["price"] for p in pads if p["id"].startswith("Welcome")]
    chk("DEC-137 : prix de l'arche inchangés (Welcome1-10 lus dans la Config, aucun dans la proposition)",
        not any(k.startswith("Welcome") for k in NS_PROPOSAL["pad_prices"]) and len(arch) == 10,
        " ".join(str(v) for v in arch))
    tot = sum(NS_PROPOSAL["primes"].values())
    chk("primes du début : même total que la Config (500 + 1 000 + 500 + 4 000 = 6 000 €), seulement déplacées",
        tot == sum(PROPOSAL["primes"].values()), f"{tot} €")
    ns_dec162_checks(pads, chk, prof)
    ns_dec163_checks(pads, chk, prof)
    ns_lea6_checks(pads, chk, prof)
    ns_tbar1_checks(pads, chk, prof)
    ns_dec166_checks(pads, chk, prof)
    ns_tips_checks(pads, chk, prof)
    ns_soir_checks(pads, chk, prof)
    cv = ns_config_values()
    if cv is None:
        print(" [EN ATTENTE] src/shared/Config/EconomyNewStart.luau absent : valeurs seulement proposées")
    else:
        diff = [k for k in cv if cv[k] != NS_PROPOSAL[k]]
        chk("Config ↔ simulation : EconomyNewStart.luau = NS_PROPOSAL (lu seulement si Features.NewStart)", not diff,
            "identiques" if not diff else f"différent : {diff} ; Config {[cv[k] for k in diff]}")
    return runs, prof


def ns_soir_checks(pads, chk, prof):
    """Accélération du 2026-12-12 soir (créateur, après le test à 3 : « gagner plus dès le début ») : facteur permanent
    SpendFactor (x2, avant et après le carnet) et coup de pouce de l'arche recalé. Avant = NS_BEFORE_SOIR."""
    before = {k: ns_simulate(ns_scenario(pads, profile=k, **NS_BEFORE_SOIR)) for k in NS_PROFILES}
    keys = ("TBar1", "HireTickets", "Buvette", "Notebook", "SecondCounter")
    print("\n--- Accélération du 12/12 soir : avant -> après (servent tout) ; €/s = recette théorique, sans Fête ---")
    for k in NS_PROFILES:
        b, a = before[k], prof[k]
        print(f" {k:<8} " + " ; ".join(f"{p} {mmss(b['ev'].get(p))} -> {mmss(a['ev'].get(p))}" for p in keys)
              + " | €/s 5:00 " + f"{b['rate_at'][300] / 60:.0f} -> {a['rate_at'][300] / 60:.0f}, 10:00 "
              f"{b['rate_at'][600] / 60:.0f} -> {a['rate_at'][600] / 60:.0f}, après le carnet "
              f"{b['rate_end'] / 60:.0f} -> {a['rate_end'] / 60:.0f}")
    m, b = prof["moyen"], before["moyen"]
    chk("accélération du 12/12 soir : x2 après le carnet (recette de la station finie) ; au moins x1,4 à 5:00 et x1,9 à "
        "10:00 (moyen)", abs(m["rate_end"] / b["rate_end"] - NS_PROPOSAL["spend"]) < 0.01
        and m["rate_at"][300] >= 1.4 * b["rate_at"][300] and m["rate_at"][600] >= 1.9 * b["rate_at"][600],
        f"x{m['rate_end'] / b['rate_end']:.2f} ; 5:00 x{m['rate_at'][300] / b['rate_at'][300]:.2f} ; 10:00 "
        f"x{m['rate_at'][600] / b['rate_at'][600]:.2f}")
    gaps = {k: [v["ev"][q] - v["ev"][p] for p, q in (("HireTickets", "Buvette"), ("Buvette", "Notebook"))]
            for k, v in prof.items()}
    chk("accélération du 12/12 soir : scènes séparées : Léa -> buvette >= 30 s (menu Améliorations et son guide), "
        "buvette -> carnet >= 60 s (3 profils)",
        all(g[0] >= 30 and g[1] >= 60 for g in gaps.values()),
        " ; ".join(f"{k} {g[0]} s, {g[1]} s" for k, g in gaps.items()))
    chk("accélération du 12/12 soir : aucun achat suivi (TBar1, Léa, buvette, carnet, 2e guichet) plus tard qu'avant "
        "(3 profils)",
        all(prof[k]["ev"][p] <= before[k]["ev"][p] for k in NS_PROFILES for p in keys))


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
    ns_section(cfg, pads, chk)
    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
