"""Boutique V2 : coffres (8 raretés, éclats, pitié), boutique du jour, album, quêtes, visiteurs légendaires, courses et
skis du joueur. Simulation calée sur la VRAIE courbe de revenu du joueur central (mêmes fonctions que les autres sims).

Propriétaire : game-economy-designer. Référence : docs/design/ECONOMIE_BOUTIQUE_V2.md (DEC-089).
Usage : py -3 -I -X utf8 tools/validation/economy_shop_v2_sim.py [-v]
Python 3 standard, sans dépendance, DÉTERMINISTE (hasard à graine fixe). Lecture seule de la Config (par
economy_upgrades_sim) ; aucun autre script n'est modifié.

Courbe de revenu (identique à economy_upgrades_sim / economy_v1_content_sim) : table v4 avant 25 min, puis
393 € x (t / 25) ^ i_exp par minute (central 0,9 ; prudent 0,7 ; rapide 1,1). Clients servis : 31 x (t / 25) ^ c_exp.
Moments de la partie (école, cabane, hôtel, clients accueillis) : economy_v1_content_sim.simulate (Config actuelle).

Ce que le script vérifie (section « Contrôles » en fin de sortie) :
 A. coffres : chances = 10 000 / 10 000, prix en minutes de revenu à chaque étape, valeur attendue, pitié (taux réels,
    jamais moins chère que la boutique), éclats, nombre d'ouvertures pour tout avoir ;
 B. boutique du jour : prix en minutes, offre -25 %, rotation (chaque objet revient en 28 jours au plus) ;
 C. primes (quêtes, visiteurs légendaires, courses) : chacune <= 10 min de revenu, part des primes D11 < 35 % pour
    chaque rythme de joueur (sessions de 30 min à 10 h par jour), marge de 2 points ;
 D. objectifs des quêtes recalés : durée attendue proche de la durée visée par le catalogue narratif ;
 E. skis du joueur avant les courses (3 profils) ;
 F. cosmétiques : 10 % des recettes dépensés en coffres ne retardent pas la station au-delà des tolérances (DEC-043,
    DEC-064) ;
 G. garde « earnRate » et « largeCredit » : quelles nouvelles primes doivent en être exclues (comme la prime du Guide) ;
 H. sauvegarde : estimation du pire cas sous 24 576 octets (DEC-065).
"""

from __future__ import annotations

import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_upgrades_sim as U  # noqa: E402
import economy_v1_content_sim as V  # noqa: E402

SIM, VS, GC, VT = U.SIM, U.VS, U.GC, U.VT
VERBOSE = "-v" in sys.argv
SCNS = ("prudent", "central", "rapide")
STAGES = [25, 40, 60, 90, 120, 180, 240, 360, 480, 600]  # minutes de jeu


def inc(m, scn="central"):
    """Revenu clients en € par minute au temps de jeu m (vraie courbe des autres sims)."""
    return U.income(max(0.0, m), SIM.SCENARIOS[scn])


def served(m, scn="central"):
    return U.served_curve(max(0.0, m), SIM.SCENARIOS[scn])


def mmss(s):
    return U.mmss(s)


def e(x):
    return f"{x:,.0f} €".replace(",", " ")


# =====================================================================================================================
# 1. VALEURS PROPOSÉES (miroir de docs/design/ECONOMIE_BOUTIQUE_V2.md ; montants en €, chances sur 10 000)
# =====================================================================================================================
RAR = ["Basic", "Common", "Rare", "Epic", "Legendary", "Mythic", "Celestial", "Aurora"]
RAR_FR = dict(Basic="Basique", Common="Commun", Rare="Rare", Epic="Épique", Legendary="Légendaire",
              Mythic="Mythique", Celestial="Céleste", Aurora="Aurore")
ITEMS = dict(Basic=12, Common=12, Rare=10, Epic=8, Legendary=6, Mythic=4, Celestial=2, Aurora=1)  # 55 objets
SHOP_PRICE = dict(Basic=300, Common=800, Rare=2_500, Epic=7_500, Legendary=20_000, Mythic=50_000)  # pas Céleste/Aurore
REF_VALUE = dict(SHOP_PRICE, Celestial=120_000, Aurora=300_000)  # valeur de référence (calcul de valeur attendue)
DUP_SHARDS = dict(Basic=5, Common=10, Rare=25, Epic=60, Legendary=150, Mythic=400, Celestial=1_000, Aurora=2_500)
CRAFT_SHARDS = {r: 4 * DUP_SHARDS[r] for r in RAR}  # atelier : 4 doublons de la même rareté = l'objet voulu

# Coffres : prix (€), ouverture à l'achat (moment), chances (sur 10 000), pitié [(rareté plancher, Nième coffre)]
CHESTS = {
    "Pine": dict(name="Coffre en pin", price=500, unlock=("clients", 1_000),
                 odds=dict(Basic=5600, Common=3000, Rare=1100, Epic=250, Legendary=45, Mythic=5, Celestial=0, Aurora=0),
                 pity=[("Epic", 50)]),
    "Alpine": dict(name="Coffre alpin", price=1_500, unlock=("clients", 4_000),
                   odds=dict(Basic=1500, Common=4000, Rare=3000, Epic=1100, Legendary=330, Mythic=60, Celestial=10,
                             Aurora=0),
                   pity=[("Legendary", 40), ("Epic", 10)]),
    "Summit": dict(name="Coffre du sommet", price=4_500, unlock=("plate", "Hotel3"),
                   odds=dict(Basic=0, Common=1500, Rare=4000, Epic=3000, Legendary=1100, Mythic=320, Celestial=70,
                             Aurora=10),
                   pity=[("Mythic", 40), ("Legendary", 10)]),
    "Glow": dict(name="Coffre de l'aurore", price=12_000, unlock=("clients", 30_000),
                 odds=dict(Basic=0, Common=0, Rare=2000, Epic=3800, Legendary=2600, Mythic=1100, Celestial=400,
                           Aurora=100),
                 pity=[("Celestial", 30), ("Mythic", 10)]),
}
KINDS = list(CHESTS)

# Boutique du jour : 6 vitrines, la 6e en offre -25 % (Légendaire ; Mythique le dimanche)
SHOP_SLOTS = [("BasicOrCommon", 2), ("Rare", 2), ("Epic", 1), ("Offer", 1)]
OFFER_DISCOUNT = 0.25
ROTATION_MAX_DAYS = 28

# Coffre gratuit : le cadeau du jour donne 1 coffre (en plus de son contenu actuel ; les jours 5 et 7 « décor »
# deviennent des coffres). Jours 1-4 et 6 : pin ; jour 5 : alpin ; jour 7 : sommet.
GIFT_CHEST = {1: "Pine", 2: "Pine", 3: "Pine", 4: "Pine", 5: "Alpine", 6: "Pine", 7: "Summit"}
GIFT_MONEY_MIN = {1: 3, 3: 5, 6: 5, 7: 10}  # minutes de revenu (Config/EconomyProgression.Daily, inchangé)

# Album : pages par rareté et par catégorie -> coffres ou éclats, JAMAIS d'argent (pas de boucle « acheter pour gagner »)
ALBUM_RARITY = dict(Basic=("Alpine", 1), Common=("Summit", 1), Rare=("Summit", 2), Epic=("Glow", 1),
                    Legendary=("Glow", 2), Mythic=("Glow", 3), Celestial=("shards", 2_500), Aurora=None)
ALBUM_CATEGORIES = 6  # décor, façades, tenues, skis, effets, enseignes et drapeaux : 1 coffre du sommet chacune

# Quêtes : récompense en minutes du revenu de référence (k), XP en part du niveau, coffre
# (k minutes d'argent, XP en part du niveau, coffre, éclats, durée visée en min de jeu actif)
# Quotidiennes : AUCUN argent (la marge D11 ne le permet pas, voir §6 du document) ; hebdomadaires : argent + coffre.
Q_REWARD = {
    ("Daily", "Easy"): (0.0, 0.10, None, 10, 5),
    ("Daily", "Medium"): (0.0, 0.20, None, 25, 15),
    ("Daily", "Hard"): (0.0, 0.30, "Pine", 0, 35),
    ("Weekly", "Easy"): (2.0, 0.30, "Pine", 0, 60),
    ("Weekly", "Medium"): (3.0, 0.50, "Alpine", 0, 120),
    ("Weekly", "Hard"): (5.0, 0.80, "Summit", 0, 210),
}
QUESTS_OPEN_MIN = 26.0  # chapitre 1 fini ET 25 min de station ouverte (QUETES_V2 §2 ; station ouverte vers 1 min)
REF_FLOOR_EUR, REF_CAP_PER_LEVEL = 20.0, 60.0  # revenu de référence borné : [20 €/min ; 60 € x niveau] (garde §4 ter)

# Visiteurs légendaires (k minutes à la 1re demande exaucée, coffre ; ensuite k_repeat)
VIP = dict(Remarkable=dict(n=6, k=1.0, chest="Pine", gate=("clients", 1_000)),
           Rare=dict(n=4, k=1.0, chest="Alpine", gate=("min", 90)),
           Epic=dict(n=3, k=1.5, chest="Summit", gate=("plate", "Hotel3")),
           Legendary=dict(n=2, k=2.0, chest="Glow", gate=("plate", "Hotel5")))
VIP_REPEAT_K = 0.0  # visites suivantes : aucune prime (le visiteur dépense comme 5 clients, recette « Customer »)
VIP_PERIOD_MIN, VIP_VISIT_MIN, VIP_SUCCESS = 25.0, 5.0, 0.70  # une visite / 25 min de station ouverte ; 70 % exaucées
VIP_SPEND_CLIENTS = 5  # il dépense comme 5 clients (recette « Customer », pas une prime)

# Courses : 2 pistes du haut (rouge, noire) ; prime à la 1re médaille de chaque niveau seulement
RACE_TRACKS = 2
RACE_K = dict(Bronze=0.5, Silver=1.0, Gold=2.0)
# {n} des demandes des visiteurs (CLIENTS_VIP_V2) : (visiteur, événement, n, porte d'arrivée)
VIP_ASKS = [("V04 Marius (locations)", "RentalServed", 35, ("clients", 1_000)),
            ("V05 Bastien (ventes du village)", "VillageSale", 20, ("clients", 1_000)),
            ("V08 Mme Lamarre (élèves)", "SchoolPupil", 12, ("plate", "School1")),
            ("V01 Papi Gaston (chocolats)", "ChocolateServed", 4, ("clients", 1_000))]
VIP_FIXED = {"V03 Odile : file du téléski <= n pendant 2 min": 6, "V06 Rosalie : décorations posées": 2}
RACE_OPEN = ("plate", "Tree2")  # chapitre 5 (cabane achevée) = pistes du haut (U3), proposition DEC-079
RACE_MEDAL_DELAY = dict(Bronze=10, Silver=40, Gold=150)  # min de jeu après l'ouverture (hypothèse joueur central)

# Skis du joueur : offerts par Marcel à la fin du chapitre 2 (Ch02M3) ; vitesses (studs/s), proposition au Lead
SKIS_AT_MIN = {"prudent": 41.0, "central": 38.0, "rapide": 36.0}  # fin du chapitre 2 (STORY_CH2_7 ; hypothèse)
SKI_SPEED = dict(flat=36, cruise=55, max_green_blue=70, max_red_black=80, uphill_walk=20)
WALK, SPRINT, EARLY_X2 = 20, 32, 40  # Config/Movement (codé) : marche, course, vitesse x2 du début

# Primes existantes (D11) : objectifs, Guide, trouvailles, cadeau du jour (pour la part des primes)
EARLY_OBJ = [(2, 5), (3, 10), (4, 15), (6, 30), (8, 40), (9, 40), (11, 50), (13, 60), (15, 50), (18, 80), (20, 90),
             (23, 110)]  # phase 3 (Config/Economy.Objectives, 580 €), moments approchés (GDD §10.7)
STAR45 = [(60, 200), (150, 400)]  # Star4, Star5 (economy_stars_sim : hypothèse 60 et 150 min)
# Missions de l'histoire avec trouvaille (chapitres 2 à 7 ; chapitre 1 : plafonné, ≈ 0 €) : moments approchés
MISSIONS = [28, 33, 38, 40, 45, 50, 55, 60, 65, 80, 95, 110, 120, 125, 140, 155, 170, 185, 235, 245, 255, 265,
            275, 280, 290, 300, 315, 330, 345]
FIND_EV, FIND_LUCKY = 2.0 * 2 / 3, 2.0  # 2 min de revenu, 2 missions sur 3 (anti-malchance)
SHARE_CAP, SHARE_TARGET = 0.35, 0.33  # D11 et cible avec 2 points de marge (primes non modélisées : village…)

# Sauvegarde (octets, codage JSON compact estimé ; base : dernier pire cas mesuré + lot village en cours)
SAVE_BASE, SAVE_BUDGET = 20_100 + 400, 24_576


# =====================================================================================================================
# 2. Moments de la partie (economy_v1_content_sim, Config actuelle)
# =====================================================================================================================
def timeline():
    cfg = U.PC.load_config()
    lines = U.catalog_before(cfg)
    out = {}
    for scn in SCNS:
        side = U.side_runs(scn)
        _, owned, _, done, _ = V.simulate(lines, scn, side, with_v1=True)
        ct = V.client_times(SIM.SCENARIOS[scn], [1_000, 4_000, 6_000, 30_000])
        out[scn] = dict(owned={k: v / 60 for k, v in owned.items()}, clients={k: v / 60 for k, v in ct.items()},
                        side=side, lines=lines, up_done=done)
    return out


def gate_min(gate, tl):
    kind, val = gate
    if kind == "clients":
        return tl["clients"][val]
    if kind == "plate":
        return tl["owned"][val]
    return float(val)


# =====================================================================================================================
# 3. Coffres
# =====================================================================================================================
def draw(kind, pity, rng):
    """Tirage avec pitié (compteurs par type de coffre). Renvoie la rareté ; met à jour `pity` (liste d'entiers)."""
    c = CHESTS[kind]
    forced = None
    for i, (floor_r, n) in enumerate(c["pity"]):  # du plus haut au plus bas
        if pity[i] >= n - 1:
            forced = floor_r
            break
    pool = [(r, w) for r, w in c["odds"].items() if w > 0 and (forced is None or RAR.index(r) >= RAR.index(forced))]
    tot = sum(w for _, w in pool)
    x = rng.random() * tot
    got = pool[-1][0]
    for r, w in pool:
        if x < w:
            got = r
            break
        x -= w
    for i, (floor_r, _) in enumerate(c["pity"]):
        pity[i] = 0 if RAR.index(got) >= RAR.index(floor_r) else pity[i] + 1
    return got


def effective_rates(kind, n=200_000, seed=7):
    rng = random.Random(seed)
    pity = [0] * len(CHESTS[kind]["pity"])
    cnt = {r: 0 for r in RAR}
    for _ in range(n):
        cnt[draw(kind, pity, rng)] += 1
    return {r: cnt[r] / n for r in RAR}


def ev(kind):
    return sum(CHESTS[kind]["odds"][r] / 10_000 * REF_VALUE[r] for r in RAR)


def complete_collection(kinds, rng, max_open=20_000):
    """Ouvre des coffres (cycle sur `kinds`) jusqu'à tout posséder ; atelier : éclats gardés pour la plus haute rareté
    manquante, fabriquée dès que possible. Renvoie (ouvertures, euros)."""
    have = {r: 0 for r in RAR}
    shards = 0
    pity = {k: [0] * len(CHESTS[k]["pity"]) for k in KINDS}
    euros = 0
    for i in range(max_open):
        k = kinds[i % len(kinds)]
        r = draw(k, pity[k], rng)
        euros += CHESTS[k]["price"]
        if have[r] < ITEMS[r] and rng.random() < (ITEMS[r] - have[r]) / ITEMS[r]:
            have[r] += 1
        else:
            shards += DUP_SHARDS[r]
        while True:
            missing = [x for x in RAR if have[x] < ITEMS[x]]
            if not missing:
                return i + 1, euros
            top = missing[-1]
            if shards >= CRAFT_SHARDS[top]:
                shards -= CRAFT_SHARDS[top]
                have[top] += 1
            else:
                break
    return max_open, euros


def collection_runs(kinds, runs=400, seed=11):
    rng = random.Random(seed)
    res = sorted(complete_collection(kinds, rng) for _ in range(runs))
    med, p90 = res[len(res) // 2], res[int(0.9 * len(res)) - 1]
    return med, p90


# =====================================================================================================================
# 4. Boutique du jour : rotation garantie (cycle mélangé par rareté, même vitrine pour tous)
# =====================================================================================================================
def vitrine(day):
    """Jour UTC `day` (jours depuis 1970) -> liste de (rareté, index d'objet, prix). Rotation : chaque liste est lue dans
    l'ordre d'une permutation fixe ; une vitrine prend les objets suivants (cycle), sans hasard au jour le jour."""
    sunday = (day + 4) % 7 == 0
    out = []
    bc = [("Basic", i) for i in range(ITEMS["Basic"])] + [("Common", i) for i in range(ITEMS["Common"])]
    random.Random(1).shuffle(bc)
    for k in range(2):
        r, i = bc[(day * 2 + k) % len(bc)]
        out.append((r, i, SHOP_PRICE[r]))
    for k in range(2):
        out.append(("Rare", (day * 2 + k) % ITEMS["Rare"], SHOP_PRICE["Rare"]))
    out.append(("Epic", day % ITEMS["Epic"], SHOP_PRICE["Epic"]))
    if sunday:
        week = day // 7
        out.append(("Mythic", week % ITEMS["Mythic"], round(SHOP_PRICE["Mythic"] * (1 - OFFER_DISCOUNT))))
    else:
        nth = day - (day + 4) // 7  # numéro du jour hors dimanche
        out.append(("Legendary", nth % ITEMS["Legendary"], round(SHOP_PRICE["Legendary"] * (1 - OFFER_DISCOUNT))))
    return out


def rotation_max_gap(days=400, start=20_000):
    seen = {}
    worst = 0
    for d in range(start, start + days):
        for r, i, _ in vitrine(d):
            if (r, i) in seen:
                worst = max(worst, d - seen[(r, i)])
            seen[(r, i)] = d
    allitems = {(r, i) for r in SHOP_PRICE for i in range(ITEMS[r])}
    return worst, allitems - set(seen)


# =====================================================================================================================
# 5. Quêtes : objectifs recalés (durée attendue au début du palier, profil le plus lent)
# =====================================================================================================================
# Taux par minute de jeu actif (hypothèses écrites dans le document §5.2)
def rate(event, m, scn):
    s = served(m, scn)
    return {
        "SkierWelcomed": s,
        "ChocolateServed": 0.20 * s,
        "RentalServed": 0.50 * s,
        "NightSkierWelcomed": 0.25 * 0.50 * s,  # 5 min de nuit sur 20 ; la nuit, moitié moins d'arrivées
        "PartySkierWelcomed": s,  # par minute de Fête (3 min par Fête)
        "SchoolPupil": None,  # voir school_rate
        "VillageSale": 0.25 * s,
        "CustomerCents": inc(m, scn),
    }[event]


def school_rate(m, scn, tl):
    cap, part = 0.0, 0.0
    for pid, (c, p, _) in V.SCHOOL_STEPS.items():
        if tl[scn]["owned"].get(pid, 1e9) <= m:
            cap, part = c, p
    return min(cap, part * served(m, scn))


# (id, diff, type, événement, objectifs P1/P2/P3 proposés par la narration, objectifs RETENUS P1/P2/P3/P4, durée
# visée en min de jeu actif). None = non tiré à ce palier ; ("k", x) = argent dynamique, x minutes de revenu de
# référence. P4 (nouveau) : 30 000 clients et plus (≈ 5 h 30), sinon les objectifs du P3 deviennent gratuits vers 10 h.
# Fêtes : durée visée = minutes de Fête nécessaires (3 min par Fête ; le cadeau du jour en donne 2 par semaine).
QUESTS = [
    ("QJ01", "Easy", "Daily", "SkierWelcomed", (100, 250, 600), (150, 180, 300, 450), 5),
    ("QJ02", "Easy", "Daily", "ChocolateServed", (15, 40, 80), (30, 35, 60, 90), 5),
    ("QJ10", "Medium", "Daily", "NightSkierWelcomed", (40, 100, 250), (50, 60, 100, 160), 15),
    ("QJ11", "Medium", "Daily", "RentalServed", (30, 60, 150), (200, 250, 400, 650), 15),
    ("QJ14", "Medium", "Daily", "PartySkierWelcomed", (60, 150, 400), (75, 90, 150, 230), 3),
    ("QJ15", "Medium", "Daily", "SchoolPupil", (None, 40, 100), (None, 200, 250, 320), 15),  # école ouverte (étape 3)
    ("QJ16", "Medium", "Daily", "VillageSale", (None, 50, 150), (None, 120, 200, 320), 15),
    ("QJ19", "Hard", "Daily", "SkierWelcomed", (600, 2000, 5000), (1_000, 1_200, 2_000, 3_000), 35),
    ("QJ20", "Hard", "Daily", "CustomerCents", ("k", 25), ("k", 30), 35),
    ("QJ27", "Hard", "Daily", "PartySkierWelcomed", (250, 600, 1500), (150, 180, 300, 460), 6),
    ("QH01", "Easy", "Weekly", "SkierWelcomed", (2000, 6000, 20000), (1_800, 2_000, 3_500, 5_500), 60),
    ("QH02", "Easy", "Weekly", "ChocolateServed", (150, 400, 1000), (350, 400, 700, 1_100), 60),
    ("QH07", "Medium", "Weekly", "NightSkierWelcomed", (400, 1200, 3000), (450, 500, 850, 1_300), 120),
    ("QH08", "Medium", "Weekly", "CustomerCents", ("k", 90), ("k", 100), 120),
    ("QH11", "Hard", "Weekly", "CustomerCents", ("k", 180), ("k", 200), 210),
    ("QH12", "Hard", "Weekly", "PartySkierWelcomed", (800, 2500, 6000), (225, 270, 450, 700), 9),
]
PALIERS = ("P1", "P2", "P3", "P4")
PALIER_START = {"P1": ("min", QUESTS_OPEN_MIN), "P2": ("clients", 1_000), "P3": ("clients", 6_000),
                "P4": ("clients", 30_000)}
PALIER_END = {"P1": ("clients", 1_000), "P2": ("clients", 6_000), "P3": ("clients", 30_000), "P4": ("min", 600)}


def quest_minutes(event, target, m0, scn, tl):
    """Minutes de jeu actif pour atteindre `target` à partir de m0 (taux qui grandit avec la partie)."""
    if target is None:
        return None
    acc, m = 0.0, m0
    while acc < target and m < m0 + 2_000:
        r = school_rate(m, scn, tl) if event == "SchoolPupil" else rate(event, m, scn)
        acc += r * 0.1
        m += 0.1
    return m - m0


# =====================================================================================================================
# 6. Part des primes (D11) selon le rythme de jeu : sessions de D minutes par jour pendant N jours
# =====================================================================================================================
def bonus_run(tl, minutes_per_day, scn="central", horizon=600.0, new=True, lucky=False):
    """Renvoie (série de (minute de jeu, part cumulée), totaux par source en €). Pas d'application du plafond : on
    mesure la part SANS plafond pour savoir s'il serait atteint."""
    t = tl[scn]
    fixed = list(EARLY_OBJ) + list(STAR45) + [(30, 800), (t["owned"]["School3"], 2_500), (t["owned"]["Bar2"], 1_400),
                                              (t["owned"]["Hotel3"], 6_000)]
    for lvl, cents in V.GUIDE_PRIMES.items():
        m = V.flake_time("central", lvl)
        fixed.append((m, cents / 100))
    fixed.sort()
    tot = dict(clients=0.0, objectives=0.0, finds=0.0, gift=0.0, quests=0.0, vip=0.0, races=0.0)
    series = []
    m, day = 0.0, 0
    fi, mi = 0, 0
    week_play, week_done = 0.0, set()
    vip_next = gate_min(VIP["Remarkable"]["gate"], t)
    vip_seen = {r: 0 for r in VIP}
    race_open = gate_min(RACE_OPEN, t)
    race_paid = set()
    while m < horizon:
        # cadeau du jour au début de la session (référence = revenu actuel)
        dnum = day % 7 + 1
        if dnum in GIFT_MONEY_MIN:
            tot["gift"] += max(GIFT_MONEY_MIN[dnum] * inc(m, scn), 20.0 if dnum == 1 else 30.0)
        if day % 7 == 0:
            week_play, week_done = 0.0, set()
        session_end = min(horizon, m + minutes_per_day)
        q_open_at = max(m, QUESTS_OPEN_MIN)
        day_done = set()
        step = 0.25
        while m < session_end - 1e-9:
            tot["clients"] += inc(m + step / 2, scn) * step
            m += step
            while fi < len(fixed) and fixed[fi][0] <= m:
                tot["objectives"] += fixed[fi][1]
                fi += 1
            while mi < len(MISSIONS) and MISSIONS[mi] <= m:
                tot["finds"] += (FIND_LUCKY if lucky else FIND_EV) * inc(m, scn)
                mi += 1
            if new and m >= QUESTS_OPEN_MIN:
                active = m - q_open_at
                week_play += step
                for diff in ("Easy", "Medium", "Hard"):
                    k, _, _, _, dur = Q_REWARD[("Daily", diff)]
                    if diff not in day_done and active >= dur:
                        day_done.add(diff)
                        tot["quests"] += k * inc(m, scn)
                    k, _, _, _, dur = Q_REWARD[("Weekly", diff)]
                    if diff not in week_done and week_play >= dur:
                        week_done.add(diff)
                        tot["quests"] += k * inc(m, scn)
            if new and m >= vip_next:
                avail = [r for r in VIP if gate_min(VIP[r]["gate"], t) <= m]
                firsts = [r for r in avail if vip_seen[r] < VIP[r]["n"]]
                r = firsts[-1] if firsts else avail[-1]
                if firsts:
                    vip_seen[r] += 1  # le 1er passage d'un visiteur jamais venu ; exaucé avec la proba VIP_SUCCESS
                    tot["vip"] += VIP_SUCCESS * VIP[r]["k"] * inc(m, scn)
                else:
                    tot["vip"] += VIP_SUCCESS * VIP_REPEAT_K * inc(m, scn)
                vip_next = m + VIP_PERIOD_MIN
            if new and m >= race_open:
                for medal, delay in RACE_MEDAL_DELAY.items():
                    if medal not in race_paid and m >= race_open + delay:
                        race_paid.add(medal)
                        tot["races"] += RACE_TRACKS * RACE_K[medal] * inc(m, scn)
            bonus = sum(v for k, v in tot.items() if k != "clients")
            series.append((m, bonus / (bonus + tot["clients"])))
        day += 1
    return series, tot


PROFILES = [("10 h d'affilée", 600), ("2 h par jour", 120), ("1 h par jour", 60), ("30 min par jour", 30),
            ("15 min par jour", 15)]


# =====================================================================================================================
# 7. Cosmétiques et rythme de construction : 10 % des recettes en coffres depuis l'ouverture de la boutique
# =====================================================================================================================
def with_cosmetics(share, start_min, fn):
    orig = (U.income, VS.income, GC.income_per_minute, VT.income_per_minute)

    def patched(f):
        return lambda t_min, scn: f(t_min, scn) * (1 - share if t_min >= start_min else 1.0)
    U.income, VS.income = patched(orig[0]), patched(orig[1])
    GC.income_per_minute, VT.income_per_minute = patched(orig[2]), patched(orig[3])
    try:
        return fn()
    finally:
        U.income, VS.income, GC.income_per_minute, VT.income_per_minute = orig


def construction_run(scn, lines):
    side = U.side_runs(scn)
    buys, owned, v1, done, _ = V.simulate(lines, scn, side, with_v1=True)
    allt = sorted([b[0] for b in buys] + side["side_buys"] + [b[0] for b in v1])
    allt = [x for x in allt if 25 * 60 <= x <= done]
    gaps = U.gaps_of([25 * 60] + allt)
    return dict(up_done=done, v1_done=v1[-1][0], hotel=owned["Hotel3"], village=side["village_done"],
                chalet=side["chalet_done"], max_gap=max(gaps), times=allt)


def cosmetic_buys(share, start_min, end_s, price):
    """Instants (s) où le joueur qui met `share` de ses recettes de côté achète un coffre de prix `price`."""
    out, wallet = [], 0.0
    for t in range(int(start_min * 60), int(end_s)):
        wallet += inc(t / 60.0) * share / 60.0
        if wallet >= price:
            wallet -= price
            out.append(t)
    return out


# =====================================================================================================================
# 8. Programme principal
# =====================================================================================================================
def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    tl = timeline()
    c = tl["central"]
    print("Boutique V2 : coffres, boutique du jour, album, quêtes, visiteurs légendaires, courses, skis (DEC-089)\n")
    print("Courbe de revenu (central, €/min) : " + " ; ".join(f"{mmss(m * 60)} {inc(m):,.0f}".replace(",", " ")
                                                              for m in STAGES))
    print("Moments (central) : 1 000e client " + mmss(c["clients"][1_000] * 60) + ", 4 000e " +
          mmss(c["clients"][4_000] * 60) + ", école " + mmss(c["owned"]["School3"] * 60) + ", cabane (chapitre 5) " +
          mmss(c["owned"]["Tree2"] * 60) + ", hôtel " + mmss(c["owned"]["Hotel3"] * 60) + ", 30 000e client " +
          mmss(c["clients"][30_000] * 60) + ", hôtel niv. 2 " + mmss(c["owned"]["Hotel5"] * 60))

    # ----- A. Coffres
    print("\n=== A. Coffres : prix en minutes de revenu (central ; « - » = pas encore en vente) ===")
    print(f"  {'coffre':<20} {'prix':>9} {'ouvre à':>8} | " + " ".join(f"{mmss(m * 60):>7}" for m in STAGES))
    unlock_mins = {}
    for k, ch in CHESTS.items():
        u = gate_min(ch["unlock"], c)
        unlock_mins[k] = u
        cells = [f"{ch['price'] / inc(m):7.2f}" if m >= u else f"{'-':>7}" for m in STAGES]
        print(f"  {ch['name']:<20} {e(ch['price']):>9} {mmss(u * 60):>8} | " + " ".join(cells))
    at_unlock = {k: CHESTS[k]["price"] / inc(unlock_mins[k]) for k in KINDS}
    for scn in ("prudent", "rapide"):
        print(f"  {scn} : prix à l'ouverture = " + ", ".join(
            f"{CHESTS[k]['name']} {CHESTS[k]['price'] / inc(gate_min(CHESTS[k]['unlock'], tl[scn]), scn):.2f} min"
            for k in KINDS))

    print("\n  Chances (sur 10 000, affichées en %) et valeur attendue (valeur de référence des objets) :")
    print(f"  {'coffre':<20} " + " ".join(f"{RAR_FR[r][:6]:>7}" for r in RAR) + "   total  valeur/prix")
    for k, ch in CHESTS.items():
        s = sum(ch["odds"].values())
        print(f"  {ch['name']:<20} " + " ".join(f"{ch['odds'][r] / 100:6.2f}%" for r in RAR) +
              f"  {s:>6}  {ev(k) / ch['price']:.2f}")
        check(f"A1. {ch['name']} : chances entières qui totalisent 10 000 (100 %)",
              s == 10_000 and all(isinstance(v, int) and v >= 0 for v in ch["odds"].values()), str(s))
    evr = [ev(k) / CHESTS[k]["price"] for k in KINDS]
    check("A2. valeur attendue / prix entre 1,5 et 2,2 pour chaque coffre (aucun coffre « piège », aucun trop généreux)",
          all(1.5 <= x <= 2.2 for x in evr), ", ".join(f"{x:.2f}" for x in evr))
    check("A3. prix à l'ouverture de la vente : 0,5 à 3 min de revenu (central), et jamais > 10 min (prudent)",
          all(0.5 <= x <= 3.0 for x in at_unlock.values()) and all(
              CHESTS[k]["price"] / inc(gate_min(CHESTS[k]["unlock"], tl["prudent"]), "prudent") <= 10 for k in KINDS),
          ", ".join(f"{x:.2f}" for x in at_unlock.values()))

    print("\n  Pitié (compteur par type de coffre ; « garanti au plus tard au Ne coffre ») et taux réels avec pitié :")
    for k, ch in CHESTS.items():
        er = effective_rates(k)
        base = {r: ch["odds"][r] / 10_000 for r in RAR}
        txt = []
        for floor_r, n in ch["pity"]:
            p_floor = sum(base[r] for r in RAR if RAR.index(r) >= RAR.index(floor_r))
            trig = (1 - p_floor) ** (n - 1)
            txt.append(f"{RAR_FR[floor_r]}+ au {n}e (moyenne sans pitié {1 / p_floor:.0f} ; pitié utile {trig:.0%})")
            check(f"A4. {ch['name']} : la garantie « {RAR_FR[floor_r]}+ » ne coûte jamais moins que l'offre -25 % de la "
                  f"boutique", n * ch["price"] >= (1 - OFFER_DISCOUNT) * REF_VALUE[floor_r],
                  f"{n} x {e(ch['price'])} = {e(n * ch['price'])} >= {e((1 - OFFER_DISCOUNT) * REF_VALUE[floor_r])}")
            check(f"A5. {ch['name']} : pitié « {RAR_FR[floor_r]}+ » = filet (seuil >= 1,4 x l'attente moyenne)",
                  n >= 1.4 * (1 / p_floor), f"{n} / {1 / p_floor:.1f}")
        print(f"  {ch['name']:<20} " + " ; ".join(txt))
        print(f"  {'':<20} taux réels : " + " ".join(f"{RAR_FR[r][:6]} {er[r] * 100:.2f}%" for r in RAR if er[r] > 0))
        lift = max(er[r] / base[r] for r in RAR if base[r] > 0)
        check(f"A6. {ch['name']} : la pitié change un taux de moins de x1,6 (chances affichées honnêtes)", lift < 1.6,
              f"x{lift:.2f}")

    print("\n  Éclats : doublon -> éclats ; atelier = 4 doublons de la rareté :")
    print("  " + " ; ".join(f"{RAR_FR[r]} {DUP_SHARDS[r]} -> {CRAFT_SHARDS[r]}" for r in RAR))
    for k in KINDS:
        sh = sum(CHESTS[k]["odds"][r] / 10_000 * DUP_SHARDS[r] for r in RAR)
        print(f"  {CHESTS[k]['name']:<20} : {sh:5.1f} éclats par coffre quand tout est doublon -> 1 Mythique fabriqué "
              f"= {CRAFT_SHARDS['Mythic'] / sh:5.0f} coffres ({e(CRAFT_SHARDS['Mythic'] / sh * CHESTS[k]['price'])})")
    sh_pine = sum(CHESTS["Pine"]["odds"][r] / 10_000 * DUP_SHARDS[r] for r in RAR)
    check("A7. atelier : fabriquer un Mythique avec des doublons du coffre en pin coûte plus que son prix en boutique",
          CRAFT_SHARDS["Mythic"] / sh_pine * CHESTS["Pine"]["price"] >= SHOP_PRICE["Mythic"])

    print("\n  Collection complète (55 objets ; 400 parties simulées, atelier compris) :")
    coll = {}
    for label, kinds in (("pin seul", ["Pine"]), ("alpin seul", ["Alpine"]), ("sommet seul", ["Summit"]),
                         ("aurore seul", ["Glow"]), ("sommet + aurore", ["Summit", "Glow"])):
        (o_med, eu_med), (o_90, eu_90) = collection_runs(kinds)
        coll[label] = (o_med, eu_med, o_90, eu_90)
        print(f"  {label:<16}: médiane {o_med:5d} ouvertures ({e(eu_med)} = {eu_med / inc(600):5.0f} min à 10 h) ; "
              f"9 joueurs sur 10 : {o_90:5d} ({e(eu_90)})")
    check("A8. on finit toujours par tout avoir (aucune partie bloquée avant 20 000 ouvertures)",
          all(v[2] < 20_000 for v in coll.values()))
    check("A9. tout avoir coûte au moins 90 min de revenu à 10 h, soit plus de 7 h de jeu en y mettant 20 % des recettes "
          "(collection de long terme)", min(v[1] for v in coll.values()) / inc(600) >= 90,
          f"{min(v[1] for v in coll.values()) / inc(600):.0f} min")

    # Joueur qui n'achète jamais : coffres gratuits
    print("\n  Joueur qui n'achète rien (1 h par jour) : coffres gratuits et collection")
    rng = random.Random(5)
    have = {r: 0 for r in RAR}
    shards, pity = 0, {k: [0] * len(CHESTS[k]["pity"]) for k in KINDS}
    once = ["Alpine"] * 6 + ["Alpine"] * 4 + ["Pine"] * 6 + ["Alpine"] * 4 + ["Summit"] * 3 + ["Glow"] * 2 + \
        ["Summit"] * RACE_TRACKS  # chapitres 2-7, Guide 2 à 5 flocons, visiteurs (1re fois), or des courses
    free_rows = []
    total_items = sum(ITEMS.values())

    def open_chest(k):
        nonlocal shards
        r = draw(k, pity[k], rng)
        if have[r] < ITEMS[r] and rng.random() < (ITEMS[r] - have[r]) / ITEMS[r]:
            have[r] += 1
        else:
            shards += DUP_SHARDS[r]
        missing = [x for x in RAR if have[x] < ITEMS[x]]
        while missing and shards >= CRAFT_SHARDS[missing[-1]]:
            shards -= CRAFT_SHARDS[missing[-1]]
            have[missing[-1]] += 1
            missing = [x for x in RAR if have[x] < ITEMS[x]]

    n_free = 0
    for week in range(1, 53):
        weekly = [GIFT_CHEST[d] for d in range(1, 8)] + ["Pine"] * 7 + ["Pine", "Alpine", "Summit"]
        if week <= 10:
            weekly += once[(week - 1) * 3:(week - 1) * 3 + 3]
        for k in weekly:
            open_chest(k)
            n_free += 1
        if week in (1, 2, 4, 8, 12, 26, 52):
            free_rows.append((week, n_free, sum(have.values())))
    for w, n, h in free_rows:
        print(f"    semaine {w:>2} : {n:4d} coffres gratuits ouverts, {h:2d} / {total_items} objets ({h / total_items:.0%})")
    check("A10. joueur qui n'achète rien : au moins 40 % de la collection en 4 semaines, 100 % en un an au plus",
          free_rows[2][2] / total_items >= 0.40 and free_rows[-1][2] == total_items,
          f"4 sem. {free_rows[2][2] / total_items:.0%}, 52 sem. {free_rows[-1][2] / total_items:.0%}")

    # ----- B. Boutique du jour
    print("\n=== B. Boutique du jour (6 vitrines, offre -25 %, aucun compte à rebours) ===")
    for r, p in SHOP_PRICE.items():
        cells = " ".join(f"{p / inc(m):6.1f}" for m in (40, 90, 180, 360, 600))
        print(f"  {RAR_FR[r]:<10} {e(p):>9} ; en minutes à 40 min / 1 h 30 / 3 h / 6 h / 10 h : {cells}")
    print(f"  offre du jour : Légendaire {e(SHOP_PRICE['Legendary'] * (1 - OFFER_DISCOUNT))} ; le dimanche Mythique "
          f"{e(SHOP_PRICE['Mythic'] * (1 - OFFER_DISCOUNT))}")
    gap, never = rotation_max_gap()
    print(f"  rotation : plus long écart entre deux passages d'un même objet {gap} jours ; jamais vus : {len(never)}")
    check("B1. rotation : chaque objet de la boutique revient en 28 jours au plus (rien ne punit un jour manqué)",
          gap <= ROTATION_MAX_DAYS and not never, f"{gap} j")
    check("B2. prix croissants avec la rareté ; Céleste et Aurore jamais en vitrine",
          all(SHOP_PRICE[a] < SHOP_PRICE[b] for a, b in zip(list(SHOP_PRICE), list(SHOP_PRICE)[1:]))
          and "Celestial" not in SHOP_PRICE and "Aurora" not in SHOP_PRICE)
    check("B3. la vitrine la moins chère vaut au plus 1 min de revenu à l'ouverture de la boutique (40 min)",
          SHOP_PRICE["Basic"] / inc(c["clients"][1_000]) <= 1.0, f"{SHOP_PRICE['Basic'] / inc(c['clients'][1_000]):.2f}")

    # ----- C. Primes : quêtes, visiteurs, courses ; part D11
    print("\n=== C. Récompenses en argent (minutes du revenu de référence) ===")
    for (typ, diff), (k, xp, chest, shards_q, dur) in Q_REWARD.items():
        print(f"  quête {typ:<6} {diff:<6}: {k:.1f} min + {xp:.2f} niveau d'XP" + (f" + {CHESTS[chest]['name']}"
                                                                                 if chest else "") +
              (f" + {shards_q} éclats" if shards_q else "") + f" (durée visée {dur} min)")
    for r, v in VIP.items():
        print(f"  visiteur {r:<10}: 1re demande exaucée {v['k']:.1f} min + {CHESTS[v['chest']]['name']} ; ensuite "
              f"{VIP_REPEAT_K:.1f} min ; arrive dès {mmss(gate_min(v['gate'], c) * 60)}")
    print("  courses : 1re médaille de chaque niveau, par piste : " + ", ".join(f"{m} {k:.1f} min" for m, k in
                                                                                RACE_K.items()) +
          f" ; {RACE_TRACKS} pistes, ouvertes à {mmss(gate_min(RACE_OPEN, c) * 60)}")
    all_k = [v[0] for v in Q_REWARD.values()] + [v["k"] for v in VIP.values()] + list(RACE_K.values())
    check("C1. chaque prime nouvelle vaut au plus 10 min de revenu de référence", max(all_k) <= 10, f"max {max(all_k)}")

    print("\n  Part des primes dans l'argent gagné (sans plafond appliqué ; central ; moyenne des trouvailles) :")
    print(f"  {'rythme':<17} {'à 1 h':>7} {'à 3 h':>7} {'à 6 h':>7} {'à 10 h':>7} {'max >= 1 h':>10}   AVANT (sans "
          "les nouvelles primes) max   nouvelles primes à 10 h")
    share_rows = []
    for label, mpd in PROFILES:
        ser, tot = bonus_run(tl, mpd)
        ser0, tot0 = bonus_run(tl, mpd, new=False)

        def at(sr, mm):
            return next((s for t_, s in sr if t_ >= mm - 1e-9), sr[-1][1])
        mx = max(s for t_, s in ser if t_ >= 60)
        mx0 = max(s for t_, s in ser0 if t_ >= 60)
        newb = tot["quests"] + tot["vip"] + tot["races"]
        share_rows.append((label, mpd, mx, mx0, tot))
        print(f"  {label:<17} {at(ser, 60):7.1%} {at(ser, 180):7.1%} {at(ser, 360):7.1%} {at(ser, 600):7.1%} "
              f"{mx:10.1%}   {mx0:7.1%}   quêtes {tot['quests'] / tot['clients']:.1%}, visiteurs "
              f"{tot['vip'] / tot['clients']:.1%}, courses {tot['races'] / tot['clients']:.1%} (= {newb / tot['clients']:.1%} "
              f"des recettes)")
    lucky = max(s for t_, s in bonus_run(tl, 60, lucky=True)[0] if t_ >= 60)
    print(f"  1 h par jour, toujours chanceux aux trouvailles : max {lucky:.1%}")
    check("C2. 1 h par jour et plus : part des primes <= 33 % (35 % D11 moins 2 points de marge) dès 1 h de jeu",
          all(r[2] <= SHARE_TARGET for r in share_rows if r[1] >= 60),
          ", ".join(f"{r[0]} {r[2]:.1%}" for r in share_rows if r[1] >= 60))
    short = [r for r in share_rows if r[1] < 60]
    check("C3. 30 et 15 min par jour : la part dépasse déjà 33 % SANS les nouvelles primes (cadeau du jour, trouvailles) ; "
          "le plafond du serveur s'applique, et les nouvelles primes ajoutent au plus 4 points avant plafond",
          all(r[2] - r[3] <= 0.04 for r in short), ", ".join(f"{r[0]} {r[3]:.1%} -> {r[2]:.1%}" for r in short))
    check("C4. 1 h par jour, toujours chanceux aux trouvailles : <= 35 % (le plafond du serveur ne mord pas)",
          lucky <= SHARE_CAP, f"{lucky:.1%}")
    r60 = [r for r in share_rows if r[1] == 60][0][4]
    check("C5. les nouvelles primes restent petites : <= 6 % des recettes clients (1 h par jour)",
          (r60["quests"] + r60["vip"] + r60["races"]) / r60["clients"] <= 0.06,
          f"{(r60['quests'] + r60['vip'] + r60['races']) / r60['clients']:.1%}")

    # XP des quêtes
    lv_per_min = 36 / 120.0  # central : 36 niveaux de 1 h à 3 h (skilltree_xp_sim)
    q_xp_day = sum(Q_REWARD[("Daily", d)][1] for d in ("Easy", "Medium", "Hard"))
    q_xp_week = sum(Q_REWARD[("Weekly", d)][1] for d in ("Easy", "Medium", "Hard"))
    xp30 = (q_xp_day + q_xp_week / 7) / (lv_per_min * 30)
    print(f"\n  XP des quêtes : {q_xp_day:.2f} niveau par jour + {q_xp_week:.2f} par semaine -> pour 30 min par jour, "
          f"{xp30:.0%} des niveaux gagnés (1 h par jour : {xp30 / 2:.0%})")
    check("C6. XP des quêtes <= 12 % des niveaux gagnés (30 min par jour)", xp30 <= 0.12, f"{xp30:.1%}")

    # Visiteurs : {n} des demandes, faisables pendant la visite
    print(f"\n  Visiteurs légendaires : demandes chiffrées (visite de {VIP_VISIT_MIN:.0f} min ; temps attendu à l'arrivée "
          "du visiteur, profil le plus lent)")
    vip_ok = True
    for name, ev_, n, gate in VIP_ASKS:
        worst = 0.0
        for scn in SCNS:
            m0 = gate_min(gate, tl[scn])
            worst = max(worst, quest_minutes(ev_, n, m0, scn, tl))
        vip_ok = vip_ok and worst <= 0.6 * VIP_VISIT_MIN
        print(f"    {name:<34} n = {n:>3} -> {worst:.1f} min")
    for name, n in VIP_FIXED.items():
        print(f"    {name:<50} n = {n} (à mesurer en Play)")
    check("C7. visiteurs : chaque demande chiffrée se fait en 60 % de la visite au plus, dès l'arrivée possible (3 profils)",
          vip_ok)

    # ----- D. Quêtes : objectifs recalés
    print("\n=== D. Objectifs des quêtes recalés (durée attendue en min de jeu actif : début du palier, profil le plus "
          "lent -> fin du palier, profil central) ===")
    d_ok, d_rows = True, []
    for qid, diff, typ, ev_, narr, kept, target in QUESTS:
        cells = []
        for pi, p in enumerate(PALIERS):
            obj = kept[pi] if kept[0] != "k" else None
            if kept[0] == "k":
                dur = kept[1]  # argent : k minutes de revenu ≈ k minutes de jeu (référence = revenu du moment)
                cells.append(f"{p} {kept[1]} min de revenu -> ≈ {dur} min")
                continue
            if obj is None:
                cells.append(f"{p} —")
                continue
            slow = max(quest_minutes(ev_, obj, gate_min(PALIER_START[p], tl[s]), s, tl) for s in SCNS)
            fast = quest_minutes(ev_, obj, gate_min(PALIER_END[p], tl["central"]) - 1, "central", tl)
            if ev_ == "SchoolPupil":  # tirée seulement quand l'école est ouverte (étape 3 posée)
                slow = max(quest_minutes(ev_, obj, max(gate_min(PALIER_START[p], tl[s]), tl[s]["owned"]["School3"]),
                                         s, tl) for s in SCNS)
            ok = slow <= 1.6 * target and fast >= 0.3 * target
            d_ok = d_ok and ok
            cells.append(f"{p} {obj} : {slow:.0f} -> {fast:.0f}" + ("" if ok else " (!)"))
        d_rows.append((qid, narr, kept))
        print(f"  {qid} {typ[:1]}{diff[:1]} vise {target:>3} min | " + " | ".join(cells))
    check("D1. objectifs chiffrés : au début du palier <= 1,6 x la durée visée ; à la fin du palier >= 0,3 x (jamais "
          "gratuit)", d_ok)

    # ----- E. Skis et courses
    print("\n=== E. Skis du joueur et courses ===")
    e_ok = True
    for scn in SCNS:
        ro = gate_min(RACE_OPEN, tl[scn])
        lead = ro - SKIS_AT_MIN[scn]
        e_ok = e_ok and lead >= 45
        print(f"  {scn:<8}: skis à {mmss(SKIS_AT_MIN[scn] * 60)}, courses à {mmss(ro * 60)} -> {lead:.0f} min pour "
              f"apprendre à skier")
    print(f"  vitesses proposées (studs/s) : plat {SKI_SPEED['flat']}, croisière {SKI_SPEED['cruise']}, max vert/bleu "
          f"{SKI_SPEED['max_green_blue']}, rouge/noir {SKI_SPEED['max_red_black']} ; à pied : marche {WALK}, course "
          f"{SPRINT}, x2 du début {EARLY_X2}")
    check("E1. skis donnés au moins 45 min avant l'ouverture des courses (3 profils)", e_ok)
    check("E2. les skis ne ralentissent jamais le joueur par rapport à la vitesse x2 qu'ils remplacent, sur la neige",
          SKI_SPEED["flat"] >= 0.9 * EARLY_X2 and SKI_SPEED["cruise"] > EARLY_X2,
          f"plat {SKI_SPEED['flat']} >= {0.9 * EARLY_X2:.0f}, croisière {SKI_SPEED['cruise']} > {EARLY_X2}")
    race_total = RACE_TRACKS * sum(RACE_K.values())
    check("E3. courses : au plus 12 min de revenu à vie, rien de répétable", race_total <= 12, f"{race_total:.0f} min")

    # ----- F. Cosmétiques et rythme de construction
    print("\n=== F. Joueur qui met une part de ses recettes en coffres dès l'ouverture de la boutique (central) ===")
    lines = c["lines"]
    before = construction_run("central", lines)
    runs_f = {sh: with_cosmetics(sh, c["clients"][1_000], lambda: construction_run("central", lines))
              for sh in (0.05, 0.10)}
    print(f"  {'':<22}  {'sans':>8}  {'5 %':>16}  {'10 %':>16}")
    for key, label in (("hotel", "hôtel ouvert"), ("village", "village complet"), ("up_done", "améliorations finies"),
                       ("chalet", "grand chalet"), ("v1_done", "contenu V1 fini")):
        print(f"  {label:<22}: {mmss(before[key]):>8}  " + "  ".join(
            f"{mmss(runs_f[sh][key]):>8} (+{(runs_f[sh][key] - before[key]) / 60:3.0f} min)" for sh in (0.05, 0.10)))
    print(f"  plus long écart sans achat de construction (25 min -> fin des améliorations) : {before['max_gap']:.2f} -> "
          f"{runs_f[0.05]['max_gap']:.2f} (5 %) / {runs_f[0.10]['max_gap']:.2f} min (10 %)")
    for sh in (0.05, 0.10):
        spent = sh * sum(inc(m + 0.5) for m in range(int(c["clients"][1_000]), 600))
        print(f"  {sh:.0%} : dépensé en coffres de 40 min à 10 h {e(spent)} = {spent / CHESTS['Pine']['price']:.0f} coffres "
              f"en pin ou {spent / CHESTS['Summit']['price']:.0f} du sommet")
    after = runs_f[0.10]
    mixed = {}
    for sh in (0.05, 0.10):
        cb = cosmetic_buys(sh, c["clients"][1_000], runs_f[sh]["up_done"], CHESTS["Pine"]["price"])
        pts = sorted([25 * 60] + runs_f[sh]["times"] + cb)
        mixed[sh] = max(U.gaps_of(pts))
    print(f"  en comptant les coffres en pin achetés avec cette part (le joueur achète quelque chose) : plus long écart "
          f"{mixed[0.05]:.2f} min (5 %) / {mixed[0.10]:.2f} min (10 %) ; sans coffre, les écarts > 4 min sont tous entre "
          "6 h 30 et 6 h 55, aux dernières améliorations")
    check("F1. collectionneur (10 %) : hôtel retardé de 15 min au plus, améliorations de 45 min au plus (DEC-064)",
          after["hotel"] - before["hotel"] <= 15 * 60 and after["up_done"] - before["up_done"] <= 45 * 60,
          f"+{(after['hotel'] - before['hotel']) / 60:.0f} / +{(after['up_done'] - before['up_done']) / 60:.0f} min")
    check("F2. rythme DEC-043 : jamais plus de 4 min sans aucun achat (constructions + coffres), à 5 % comme à 10 %",
          max(mixed.values()) <= 4.0, f"5 % {mixed[0.05]:.2f}, 10 % {mixed[0.10]:.2f} min")
    check("F3. sans compter les coffres : plus long écart entre deux constructions <= 4,6 min (+0,7 min au plus, et "
          "seulement après 6 h 30)", max(r["max_gap"] for r in runs_f.values()) <= 4.6,
          f"{before['max_gap']:.2f} -> {runs_f[0.05]['max_gap']:.2f} / {after['max_gap']:.2f} min")

    # ----- G. Gardes earnRate / largeCredit
    print("\n=== G. Gardes du serveur (EconomyService) ===")
    biggest = []
    for (typ, diff), (k, *_r) in Q_REWARD.items():
        if k > 0:
            biggest.append((f"quête {typ} {diff}", k))
    biggest += [(f"visiteur {r}", v["k"]) for r, v in VIP.items() if v["k"] > 0] + \
        [(f"course {m}", k) for m, k in RACE_K.items() if k > 0]
    lvl_at = {60: 24, 180: 60, 360: 100, 600: 168}  # niveaux (skilltree_xp_sim, central)
    need_excl = []
    for name, k in biggest:
        worst = max(k * inc(m) / (1.25 * 60 * lvl_at[m] + 580) for m in lvl_at)
        if worst > 0.5 or k * inc(60) > 300:
            need_excl.append(name)
    print(f"  largeCredit (300 €) et earnRate (seuil sans Fête ni signature = 1,25 x 60 € x niveau + 580 €) : "
          f"{len(need_excl)} / {len(biggest)} primes nouvelles dépassent 300 € ou la moitié du seuil -> à exclure des "
          "deux gardes, comme la prime du Guide (montant borné par la Config, payeur réservé)")
    check("G1. chaque prime nouvelle en argent dépasse 300 € dès 1 h : toutes passent par un payeur réservé exclu des deux "
          "gardes et compté dans bonusEarned (liste au Lead)", len(need_excl) == len(biggest),
          ", ".join(need_excl))
    check("G2. les coffres et la boutique ne créditent jamais d'argent (débits seulement ; album sans argent)",
          all(v is None or v[0] != "money" for v in ALBUM_RARITY.values()))

    # ----- H. Sauvegarde
    print("\n=== H. Sauvegarde (estimation, JSON compact) ===")
    n_items = sum(ITEMS.values())
    parts = {
        "collection : objets possédés (bits, 55)": len('"o":"') + math.ceil(n_items / 6) + 1,
        "collection : objet posé par emplacement (ids courts)": 220,
        "coffres en stock (4), éclats, pitié (7 compteurs)": len('"cs":[999,999,999,999],"sh":99999,"pi":[49,39,9,39,9,29,9]'),
        "boutique : jour, 6 bits achetés, pages d'album (14 bits)": len('"shop":{"d":20500,"b":63,"al":16383}'),
        "quêtes : jour, semaine, 6 ids, 6 progressions, objectifs, bits": 140,
        "visiteurs : 15 bits venus, 15 bits exaucés, prochain passage": len('"vip":{"s":32767,"x":32767,"n":99999}'),
        "courses : 2 pistes x (temps ms, médaille), compteur": len('"rc":[[999999,3],[999999,3]],"rn":9999'),
        "skis : obtenus, apparence portée": len('"sk":[1,"SK12"]'),
    }
    for k, v in parts.items():
        print(f"  + {v:4d} octets  {k}")
    total = SAVE_BASE + sum(parts.values())
    print(f"  pire cas estimé : {SAVE_BASE} + {sum(parts.values())} = {total} / {SAVE_BUDGET} octets")
    check("H1. sauvegarde : pire cas estimé <= 24 576 octets avec 1 Ko de marge", total <= SAVE_BUDGET - 1_024,
          f"{total}")

    if VERBOSE:
        print("\nQuêtes : objectifs narration -> retenus")
        for qid, narr, kept in d_rows:
            print(f"  {qid} {narr} -> {kept}")

    print("\nContrôles :")
    for ok, name, detail in checks:
        print(f"  {'OK ' if ok else 'ÉCHEC '}{name}" + (f" ({detail})" if detail else ""))
    n_ok = sum(1 for x in checks if x[0])
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if n_ok == len(checks) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({n_ok}/{len(checks)})")
    return 0 if n_ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
