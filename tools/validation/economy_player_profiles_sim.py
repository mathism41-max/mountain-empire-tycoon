"""Profils de joueurs sur les 30 premières minutes : achats, argent en poche, temps morts, grands moments.

Propriétaire : game-economy-designer. Référence : docs/design/PROFILS_JOUEURS_30MIN.md (demande du créateur du
2026-12-09 : « il y a plusieurs styles de gameplay, il faut que tous soient agréables »).
Usage : py -3 -I -X utf8 tools/validation/economy_player_profiles_sim.py [-v] [--profil <id>]
  -v        : frise complète des achats de chaque profil, argent en poche minute par minute.
  --profil  : n'imprime le détail que de ce profil (attentiste, optimiseur, guichet, explorateur, histoire,
              decorateur, presse, hesitant, passif).
Python 3 standard, sans dépendance, déterministe (aucun tirage au hasard). Ne modifie aucun fichier.

Ce que le script fait :
1. Lit la Config (src/shared/Config/EconomyProgression.luau par economy_progression_check ; Economy.luau et
   EconomyAlpha.luau pour l'argent de départ, le forfait, la marche, les primes et le hors ligne) en lecture seule, et
   vérifie que ses constantes sont celles de la Config (contrôles « Config <-> sim »).
2. Deux scénarios :
   - ACTUEL : la Config telle qu'elle est (ordre des plaques, prix, conditions des petits plus) ;
   - PROPOSÉ : le recalibrage des 10 premières minutes validé par DEC-110 (ACCUEIL_10_MIN v1.1, commit 9274cf7) tel
     qu'il est écrit dans tools/validation/economy_onboarding_sim.py (PROPOSAL). Le script dit si la Config l'applique
     déjà. Différence voulue : la cinématique de la réparation dure 45 s (DEC-109) au lieu de 21 s.
3. Neuf profils de joueur (§3), chacun rejoué seconde par seconde de 0 à 30 min de jeu, sans ajustement puis avec
   les ajustements proposés (§2), un par un puis ensemble. Les ajustements S, B, W et N sont les techniques n° 2 et 9,
   4, 1 et 6 de DEC-110 ; R et P ont été testés et ne sont pas retenus.
4. Pour chaque profil : frise des achats, argent en poche, temps morts (secondes sans rien d'agréable à faire),
   attentes de plus de 20 s devant une plaque, moments de Léa, de la grande réparation, du carnet et des sections du
   télésiège (ouvreur du palier 2 de la courbe B).

Modèle (hypothèses écrites ; ce n'est PAS un miroir du serveur) :
- Avant le carnet d'Émile : même physique que economy_onboarding_sim (arrivées 1,5/min x effets « Faire venir du
  monde », 1 skieur sur 2 sans matériel, 20 s de marche, patience infinie avant Léa et file en pause à 12, Léa à
  15 clients/min, forfait 5 €, location, buvette approchée, primes des objectifs, 1re étoile).
- Après le carnet : recette = courbe v4 / 393 x (t/25)^0,9 de economy_upgrades_sim (joueur central), DÉCALÉE de
  l'avance ou du retard du profil au carnet et mise à l'échelle sur sa recette réelle au carnet ; achats dans le
  catalogue des sous-améliorations de economy_upgrades_sim (le moins cher d'abord ; les sections du télésiège d'Émile
  sont prioritaires : le joueur épargne pour elles, comme dans les simulations validées).
- Boosts gratuits (Fête, Coup de feu, vitesse), cadeaux de retour et coffres : NON comptés (prudent).
- « Agréable » : acheter (4 s), encaisser (un client dans la file ou servi il y a 4 s au plus), regarder une
  cinématique, lire une ligne d'histoire, explorer tant qu'il reste du nouveau à voir (budget de curiosité), poser un
  décor. « Neutre » : marcher vers un but, attendre devant une plaque qui sera payable dans 20 s au plus quand la
  jauge l'affiche. « Mort » : attendre devant une plaque, rester à un guichet vide, errer sans rien de nouveau, être
  perdu (enfant qui ne sait pas où aller). « Absent » (joueur passif) : ni compté agréable ni mort.
"""

from __future__ import annotations

import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import economy_progression_check as PC  # noqa: E402  (lecteur de Config/EconomyProgression)
import economy_upgrades_sim as U  # noqa: E402  (catalogue et recette après le carnet)
import skilltree_xp_sim as XS  # noqa: E402  (niveaux et sources d'XP)

try:  # proposition DEC-108 de l'autre agent économie (fichier peut-être pas encore commité)
    import economy_onboarding_sim as ONB  # noqa: E402
except Exception:  # pragma: no cover
    ONB = None

VERBOSE = "-v" in sys.argv
ONLY = sys.argv[sys.argv.index("--profil") + 1] if "--profil" in sys.argv else None

# ---------------------------------------------------------------------------
# 1. Constantes du modèle. Celles qui existent dans la Config sont CONTRÔLÉES (contrôles « Config <-> sim »).
# ---------------------------------------------------------------------------
START_CENTS = 18_000          # Economy.StartingBalance
PASS_CENTS = 500              # Economy.Prices.LiftPass
WALK_IN_S = 20                # Economy.Visitors.WalkInSeconds
QUEUE_PAUSE = 12              # EconomyProgression.Patience.QueueVisibleMax
PATIENCE_AFTER_HIRE = 60      # EconomyProgression.Patience.AfterHireSeconds
GUIDE_TO_COUNTER_S = 10       # EconomyProgression.Patience.GuideToCounterSeconds
LEA_PER_MIN = 15              # EconomyProgression.Staff.Tickets.BaseRatePerMinute
GIFT_CENTS = 2_000            # EconomyProgression.Daily.FirstEverDay1Cents
OFFLINE = dict(Rate=0.15, PerRole=0.05, MaxRate=0.25, MaxSeconds=7200, MinAbsenceSeconds=300,
               RefWindowSeconds=600)  # EconomyAlpha.Offline
OFFLINE_MIN_REF_S = 60        # Utilities/OfflineRules MIN_REF_SECONDS (référence : au moins 60 s de station ouverte)
BASE_ARRIVALS = 1.5           # UpgradeRules.DEFAULT_BASE_ARRIVALS (repris de economy_onboarding_sim)
OBJ_PAD = {"OpenSlope": "TraceSlope", "OpenTBar": "OpenStation", "RentalCabin": "BuildRental",
           "CafeCrepes": "BuildCafe"}  # plaque -> objectif de Config/Economy.Objectives qu'elle déclenche
STAR1_PRIME = 4_000           # Economy.Objectives Star1.reward (contrôlé)
REP_START, REP_SMOOTH, STAR1, SAT = 40, 0.05, 50, 70   # réputation : hypothèse de economy_onboarding_sim
DEPART_AFTER_S = 150
CAFE = {"CafeCrepes": (15, 200), "CafeCounter": (40, 200), "CafeStove": (5, 250)}
COUNTER_EQUIP = {"CashRegister": 4 / 3, "PayTerminal": 4 / 3}
REPAIR = ("TBar7", "TBar8", "TBar6")          # grande réparation (DEC-108) : pylône, câble, gare
REPAIR_NAMES = {"TBar7": "pylône", "TBar8": "câble", "TBar6": "gare"}
REPAIR_CINEMATIC_S = 45       # DEC-109 : « L'héritage d'Émile », ~45 s, passable (economy_onboarding_sim : 21 s)
QUEST_CARD_S = 180
LOOK_AFTER_HIRE_S = 20
PATIENCE_LATEST_S = 600
FIRST_WALK_S = 6
PAD_S, WALK_S = 4, 3          # 4 s par achat, 3 s de marche plaque <-> guichet (comme economy_onboarding_sim)
T_END = 30 * 60
PLEASANT_SERVE_S = 4          # au guichet, un client servi il y a 4 s au plus = agréable
LONG_WAIT_S = 20              # attente « longue » devant une plaque
CARNET_REF = U.CARNET         # 761 s : carnet de la courbe v4 (référence de la recette après le carnet)

# Exploration (HYPOTHÈSES, à mesurer en Play) : avant les skis (chapitre 2, au carnet), on marche (vitesse x2) ;
# 8 vestiges d'Émile (Config/Heritage) et 8 animaux (Config/Wildlife) à regarder.
EXPLORE_TRIP_S = 90                     # l'explorateur part 90 s, puis revient acheter
NOVELTY_WALK_S = {False: 180, True: 420}  # secondes de nouveauté à pied, sans / avec les curiosités (ajustement E)
NOVELTY_SKI_S = {False: 300, True: 600}   # à ski après le carnet, sans / avec (pistes chronométrées, animaux, trouvailles)
STORY_READ_S = 6                        # une ligne d'histoire (Émile, Léa) : 6 s
LOST_S = {"ACTUEL": 15, "PROPOSÉ": 8}   # enfant qui ne lit pas : temps pour trouver la plaque suivante (projecteur DEC-108 : 8 s)
DISTRACT_EVERY, DISTRACT_S = 4, 30      # 1 achat sur 4, il s'éloigne 30 s (20 s avec l'aide « Y aller », ajustement H)
AFK_FROM_HIRE_S, AFK_BACK_S = 60, 18 * 60   # joueur passif : part 60 s après Léa, revient à 18:00 (Roblox coupe à 20 min)
SESSION_S, ABSENCE_S = 300, 3 * 3600        # joueur pressé : sessions de 5 min, 3 h d'absence entre deux

# ---------------------------------------------------------------------------
# 2. Ajustements proposés (docs/design/PROFILS_JOUEURS_30MIN.md §4)
# ---------------------------------------------------------------------------
ADJ = {
    "J": "Jauge sur la plaque : l'argent s'y remplit à vue, « dans 25 s » ; au-delà de 20 s, le joueur va ailleurs",
    "P": "Un petit plus visible pendant une attente de plus de 20 s : NON RETENU (DEC-110 : avant la réparation, "
         "seulement des plaques qui apprennent une base ; effet mesuré presque nul)",
    "G": "Guichet : quand le joueur y est, il sert en priorité (Léa prend le surplus) et touche un pourboire",
    "R": "Clients par petits groupes de 3 (même moyenne) : TESTÉ, NON RECOMMANDÉ (allonge les guichets vides)",
    "E": "Curiosités de la vallée (vestiges, animaux, trouvailles d'Émile sans argent) et pistes à découvrir",
    "D": "2 vestiges d'Émile offerts à poser dès Léa (banc, lanterne : aucun effet d'argent)",
    "H": "Aide « Y aller » si aucun achat depuis 20 s alors que la plaque est payable",
    "O": "Hors ligne pendant le Réveil (avant le carnet) : absence comptée 30 min au plus au lieu de 2 h",
    "S": "DEC-110 n° 9 (point-techniques §5) : 5 secrets près du départ, ~10 s chacun, sans argent "
         "(la clé d'Émile, n° 2, est sur le chemin obligatoire vers 0:16 : elle ne comble aucune attente)",
    "B": "DEC-110 n° 4 : l'oiseau guide (l'enfant trouve la plaque en 5 s, l'oiseau vient le chercher au bout de 15 s)",
    "W": "DEC-110 n° 1 : la réparation se joue (R2 maintenu ~3 s sur le dernier boulon, pylônes qui s'allument)",
    "N": "DEC-110 n° 6 : navette de 20 clients d'un coup à l'achat de la grande navette (Transport 5), au plus tard 25:00",
    "M": "Variante de N : la navette 2 min après la section 2 du télésiège (entre 15:00 et 25:00), pour combler l'épargne",
}
OFFLINE_REVEIL_MAX_S = 30 * 60   # ajustement O
TIP_CENTS = 20                # pourboire d'un client servi à la main après Léa (D11 : payé par le client) ; 0,50 € testé : réparation −23 s, refusé
GROUP = 3                     # arrivées par groupes de 3 (même moyenne)
FREE_DECOR = 2                # ajustement D : 2 vestiges à poser, 20 s chacun
CURIO_SOUVENIRS, CURIO_SECRETS, CURIO_S = 0, 5, 10   # ajustement S (point-techniques §1 et §5 : 1 clé sur le chemin, 5 secrets)
SOUVENIR_BEFORE_S = 9 * 60
CURIO_AFTER_EMPTY_S = 10      # au guichet vide depuis 10 s, il va voir un secret (sauf le caissier)
BIRD_SEARCH_S, BIRD_FETCH_S = 5, 15
REPAIR_PLAY_S = 3             # ajustement W (point-techniques §2 : maintien de 3 s)
SHUTTLE_N, SHUTTLE_AFTER_S2 = 20, 120   # 15 à 20 clients : on simule le pire cas, 20
SHUTTLE_LINE, SHUTTLE_STEP = "WelcomeSign/Transport", 5   # « la grande navette » : 5e pastille Transport (169 €)
SHUTTLE_MIN_S, SHUTTLE_MAX_S = 15 * 60, 25 * 60
PLAYER_PER_MIN = 24           # cadence du joueur à la main (2,5 s, DEC-110 B)
DECOR_PLACE_S = 20
RECO = "JGSEDBHWMO"       # R et P exclus (testés, non retenus) ; navette : variante M recommandée (N = règle du Studio)

# ---------------------------------------------------------------------------
# 3. Profils
# ---------------------------------------------------------------------------
# idle : ce qu'il fait quand il ne peut rien acheter ; leave : quand il quitte le guichet pour acheter
PROFILES = {
    "attentiste": dict(nom="L'attentiste", idle="pad", leave="asap",
                       motiv="Économise devant la plaque et l'achète dès qu'il peut."),
    "optimiseur": dict(nom="L'optimiseur", idle="counter", leave="asap",
                       motiv="Achète tout de suite ce qui augmente les rentrées ; aide au guichet sinon."),
    "guichet": dict(nom="Le caissier", idle="counter", leave="batch",
                    motiv="Reste au guichet à encaisser ; ne part acheter que file vide et de quoi payer 2 plaques."),
    "explorateur": dict(nom="L'explorateur", idle="explore", leave="asap",
                        motiv="Part se balader 90 s, revient acheter, repart."),
    "histoire": dict(nom="Le lecteur d'histoire", idle="counter", leave="asap", story=True,
                     motiv="Suit le faisceau et la quête ; lit chaque ligne d'Émile ; attend devant l'étape de quête."),
    "decorateur": dict(nom="Le décorateur", idle="decor", leave="asap", decor=True,
                       motiv="Achète d'abord le décor et l'apparence ; pose et déplace ses objets."),
    "presse": dict(nom="Le pressé (mobile)", idle="counter", leave="asap", sessions=True,
                   motiv="Sessions de 5 min, 3 h d'absence entre deux : 6 sessions pour 30 min de jeu."),
    "hesitant": dict(nom="L'hésitant (enfant)", idle="counter", leave="asap", lost=True,
                     motiv="Ne lit pas ; met du temps à trouver la plaque suivante ; se laisse distraire."),
    "passif": dict(nom="Le passif (AFK)", idle="counter", leave="asap", afk=True,
                   motiv="Lance Léa puis laisse tourner le jeu 15 min sans y toucher."),
}

# ---------------------------------------------------------------------------
# 4. Lecture de la Config et scénarios
# ---------------------------------------------------------------------------
def _read(rel):
    return open(os.path.join(ROOT, rel), encoding="utf-8").read()


def economy_values():
    src = _read("src/shared/Config/Economy.luau")
    out = {"StartingBalance": int(re.search(r"\n\tStartingBalance = ([\d_]+)", src).group(1).replace("_", "")),
           "LiftPass": int(re.search(r"LiftPass = ([\d_]+)", src.split("Prices = {", 1)[1]).group(1).replace("_", "")),
           "WalkInSeconds": int(re.search(r"WalkInSeconds = (\d+)", src.split("Visitors = {", 1)[1]).group(1))}
    obj = src.split("\tObjectives = {", 1)[1]
    out["Objectives"] = {m.group(1): int(m.group(2).replace("_", "")) for m in
                         re.finditer(r'id = "(\w+)".*?reward = ([\d_]+)', obj, re.S)}
    alpha = _read("src/shared/Config/EconomyAlpha.luau")
    blk = alpha.split("\tOffline = {", 1)[1].split("}", 1)[0]
    vals = {}
    for k, v in re.findall(r"(\w+) = ([\d.]+(?: \* \d+)?)", blk):
        vals[k] = eval(v, {"__builtins__": {}}, {})  # noqa: S307 (nombres et « * » seulement)
    out["Offline"] = vals
    rules = _read("src/shared/Utilities/OfflineRules.luau")
    out["MinRefSeconds"] = int(re.search(r"MIN_REF_SECONDS = (\d+)", rules).group(1))
    return out


def dec108_applied(cfg):
    """Vrai quand la Config applique l'ordre de l'accueil recalibré (economy_onboarding_sim.PROPOSAL)."""
    return ONB is not None and hasattr(ONB, "PROPOSAL") and \
        [p["id"] for p in cfg["Pads"] if p["lane"] == "Work"] == ONB.PROPOSAL["work"]


def scenario_actuel(cfg, econ):
    if dec108_applied(cfg):
        # 2026-12-09 : la Config EST la proposition DEC-108. « ACTUEL » reste la référence d'avant (parcours v4 figé,
        # 180 € de départ, primes d'avant), celle d'economy_onboarding_sim (AVANT), pour garder la comparaison.
        sc = dict(ONB.build_scenario(cfg, cfg["Pads"], False))
        sc.update(name="ACTUEL", cine_s=8, gift_at=8)
        return sc
    pads = cfg["Pads"]
    by_id = {p["id"]: dict(p) for p in pads}
    obj = econ["Objectives"]
    return {"name": "ACTUEL", "by_id": by_id, "work": [p["id"] for p in pads if p["lane"] == "Work"],
            "small": [p["id"] for p in pads if p["lane"] == "Small"], "after": False,
            "primes": {pid: obj[o] for pid, o in OBJ_PAD.items() if o in obj}, "opening": [],
            "start": econ["StartingBalance"], "patience_after_onboarding": False, "manual_s": 1.0,
            "look_cents": 0, "arrivals": {}, "cine_s": 8, "gift_at": 8}


def scenario_propose(cfg):
    if ONB is None or not hasattr(ONB, "PROPOSAL"):
        return None
    sc = ONB.build_scenario(cfg, cfg["Pads"], True)
    sc = dict(sc)
    sc.update(name="PROPOSÉ", cine_s=6, gift_at=None)
    return sc


# ---------------------------------------------------------------------------
# 5. Simulation d'un profil
# ---------------------------------------------------------------------------
def mmss(s):
    if s is None:
        return "—"
    return f"{int(s) // 60}:{int(s) % 60:02d}"


def eur(c):
    return f"{c / 100:,.2f} €".replace(",", " ").replace(".", ",")


def run(sc, key, adj="", cfg=None, lines=None):
    P = PROFILES[key]
    A = set(adj)
    after = sc["after"]
    by_id, work, small = sc["by_id"], sc["work"], sc["small"]
    PR = sc["primes"]
    LOOK = sc["look_cents"]
    manual_s = sc["manual_s"]
    money = sc["start"]
    cat = ["?"] * (T_END + 1)          # catégorie de chaque seconde : ok / neutre / mort / absent
    why = [""] * (T_END + 1)
    buys = []                           # (t, id, prix, argent après)
    ev = {}
    heads = {"Work": 0, "Small": 0}
    bought = set()
    walking, queue, departures = [], [], []
    acc = 0.0
    n_arr = 0
    arr_mult, rental_price, cafe_pts, cafe_price = 1.0, 300, 0, 200
    has_rental = hired = False
    staff_count, equip = 0, 1.0
    staff_acc = manual_acc = 0.0
    open_at = None
    patience_on = None if (after and sc["patience_after_onboarding"]) else 0
    rep, star1 = REP_START, False
    xp, lvl = 0, 1
    milestones = XS.revenue_milestones(10 ** 7)
    mi = 0
    lost = 0
    tips = 0
    cust_log = []                       # (t, centimes) : recettes des clients (pour la référence et l'ETA)
    earned = 0
    look_done = not after
    look_ready = None
    repair_done = None
    cine_until = sc["cine_s"] + FIRST_WALK_S
    gift_at = sc.get("gift_at")
    gift_given = False
    mode, busy_until = "free", 0
    at_counter = False
    last_hand = -99
    novelty_walk = NOVELTY_WALK_S["E" in A] + (CURIO_S * (CURIO_SOUVENIRS + CURIO_SECRETS) if "S" in A and P["idle"] == "explore" else 0)
    if "S" in A and P["idle"] == "explore":
        pass  # l'explorateur trouve souvenirs et secrets pendant ses balades (ajoutés à sa nouveauté)
    novelty_ski = NOVELTY_SKI_S["E" in A]
    trip_until = None
    bored_trips = 0
    curio = {"souvenir": CURIO_SOUVENIRS if "S" in A else 0, "secret": CURIO_SECRETS if "S" in A else 0}
    empty_streak = 0
    shuttle = None
    stress = None                     # sorties sans rien de nouveau (au-delà, il revient au guichet)
    decor_left = 0                      # secondes de pose de décor à faire (agréable)
    free_decor_given = False
    n_buys = 0
    last_small_buy = -99
    carnet = None
    post = None                         # état après le carnet
    sessions = []
    offline_paid = []
    afk = None
    first_own = None                    # 1re satisfaction propre au profil
    story_beats = set()
    distract_left = 0
    lost_left = 0
    pending_lost = False
    last_buy_t = 0
    search_until = 0
    pad_wait = 0
    money_min = [None] * 31

    def add_xp(amount):
        nonlocal xp, lvl
        xp += amount
        while xp >= XS.R(lvl):
            xp -= XS.R(lvl)
            lvl += 1
            ev.setdefault(f"niveau {lvl}", t)

    def pct_xp(p):
        return max(1, math.ceil(p * XS.R(lvl)))

    def income_rate():
        """Centimes par seconde des clients sur les 60 dernières secondes (ou la courbe après le carnet)."""
        if post is not None:
            return post["rate"](t)
        s = sum(c for tt, c in cust_log if tt > t - 60)
        return s / 60.0

    def eta(price):
        r = income_rate()
        if money >= price:
            return 0
        return math.inf if r <= 0 else (price - money) / r

    def pay_client(by_hand):
        nonlocal money, earned, last_hand, tips, first_own
        need = queue.pop(0)[1]
        price = PASS_CENTS + (rental_price if need else 0) + round(cafe_pts / 100 * cafe_price)
        if by_hand and hired and "G" in A:
            price += TIP_CENTS
            tips += TIP_CENTS
        money += price
        earned += price
        cust_log.append((t, price))
        departures.append(t + DEPART_AFTER_S)
        if by_hand:
            last_hand = t
            if key == "guichet" and first_own is None:
                first_own = t
            add_xp(XS.XP["client_manual"])
            ev.setdefault("1er encaissement", t)
        else:
            add_xp(XS.XP["client_staff"])

    # --- têtes de voie et choix d'achat -------------------------------------------------------------------
    def work_head():
        return work[heads["Work"]] if heads["Work"] < len(work) else None

    def small_head(force=False):
        s = small[heads["Small"]] if heads["Small"] < len(small) else None
        if s is None:
            return None
        if force or all(r in bought for r in (by_id[s].get("requires") or [])):
            return s
        return None

    def choose():
        """Plaque à acheter maintenant (ou None)."""
        w, s = work_head(), small_head()
        if P.get("decor") and s is not None and by_id[s]["price"] <= money:
            return s
        if w is not None and by_id[w]["price"] <= money:
            return w
        if s is not None and by_id[s]["price"] <= money:
            return s
        # Ajustement P : pendant une attente de plus de 20 s (après Léa), le petit plus suivant devient visible
        if "P" in A and hired and w is not None and eta(by_id[w]["price"]) > LONG_WAIT_S and t - last_small_buy >= 30:
            s2 = small_head(force=True)
            if s2 is not None and by_id[s2]["price"] <= money:
                return s2
        return None

    def buy(pid):
        nonlocal money, arr_mult, rental_price, cafe_pts, cafe_price, has_rental, hired, staff_count, equip
        nonlocal open_at, n_buys, last_small_buy, carnet, first_own, decor_left, last_buy_t, look_ready
        p = by_id[pid]
        money -= p["price"]
        heads[p["lane"]] += 1
        bought.add(pid)
        n_buys += 1
        last_buy_t = t
        e = p["effect"]
        if e == "Step" and p["target"] == "WelcomeSign":
            arr_mult *= 1 + sc["arrivals"].get(pid, 0.28)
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
            ev["Léa"] = t
            look_ready = t + LOOK_AFTER_HIRE_S
        if pid == "SecondCounter":
            staff_count = 2
        if pid in COUNTER_EQUIP:
            equip *= COUNTER_EQUIP[pid]
        if pid == "OpenTBar":
            open_at = t
            for w in sc["opening"]:
                walking.append([w, False])
        for w in sc.get("bursts", {}).get(pid, ()):   # ACCUEIL_10_MIN §14 v1.4 : client envoyé par un achat (équipé)
            walking.append([w, False])
        if PR.get(pid):
            money += PR[pid]
            add_xp(pct_xp(XS.XP["pct_objective"]))
        if p["lane"] == "Small":
            last_small_buy = t
            if P.get("decor"):
                decor_left += DECOR_PLACE_S
                if first_own is None:
                    first_own = t
        if key == "optimiseur" and first_own is None and e == "Step" and p["target"] == "WelcomeSign":
            first_own = t
        if key in ("attentiste", "presse", "hesitant", "passif") and first_own is None:
            first_own = t
        add_xp(pct_xp({"small": XS.XP["pct_small"], "step": XS.XP["pct_step"], "build": XS.XP["pct_build"],
                       "lvl": XS.XP["pct_level_up_building"], "free": 0}[PC.EFFECT_CATEGORY[e]]))
        buys.append((t, pid, p["price"], money))
        if pid == "Notebook":
            carnet = t

    # --- après le carnet : recette de la courbe v4, décalée et mise à l'échelle -----------------------------
    def start_post():
        r_now = sum(c for tt, c in cust_log if tt > t - 120) / 200.0     # €/min réels de ce profil au carnet (2 min)
        base = U.income(CARNET_REF / 60.0, XS.SCENARIOS["central"])
        k = max(0.2, r_now / base) if base > 0 else 1.0
        shift = t - CARNET_REF
        st = U.State(lines)
        active = [ln for ln in lines if ln["pads"] < len(ln["prices"])]

        def rate(tt):
            return k * U.income(max(CARNET_REF, tt - shift) / 60.0, XS.SCENARIOS["central"]) * 100 / 60.0
        return {"k": k, "shift": shift, "st": st, "active": active, "rate": rate, "acc": 0.0}

    def post_target():
        st, shift = post["st"], post["shift"]
        cands = [ln for ln in post["active"] if st.ok(ln, t - shift)]
        if not cands:
            return None
        prio = [ln for ln in cands if ln.get("priority")]
        pool = prio or cands
        return min(pool, key=lambda ln: (ln["prices"][st.n[ln["key"]]], ln["key"]))

    def post_buy(ln):
        nonlocal money, n_buys, last_buy_t, last_small_buy
        st = post["st"]
        price = ln["prices"][st.n[ln["key"]]]
        money -= price
        st.n[ln["key"]] += 1
        n_buys += 1
        last_buy_t = t
        buys.append((t, ln["key"] + f" {st.n[ln['key']]}", price, money))
        if ln["key"] == "Chair/Sections":
            ev[f"télésiège section {st.n[ln['key']]}"] = t
        if ln["key"] == SHUTTLE_LINE and st.n[ln["key"]] >= SHUTTLE_STEP:
            ev.setdefault("grande navette achetée", t)

    def shuttle_sim(t0, with_player, n=SHUTTLE_N, solo=False):
        """Navette (DEC-110 n° 6) : 18 clients d'un coup au guichet, plus les arrivées normales ; 180 s de file."""
        st = post["st"]
        x = max(CARNET_REF, t0 - post["shift"]) / 60.0
        scn = XS.SCENARIOS["central"]
        normal = U.served_curve(x, scn) * post["k"] / 60.0              # clients/s habituels
        spend = U.income(x, scn) / U.served_curve(x, scn)                 # € par client à ce moment
        staff = 1 + st.n.get("Staff/Tickets/Extra", 0)
        speed = 1.25 ** st.n.get("Staff/Tickets/Speed", 0)
        if solo:                                                          # Léa seule, sans équipement
            staff, speed = 1, 1.0
        cap = LEA_PER_MIN * staff * ((16 / 9) if not solo else 1.0) * speed / 60 + (PLAYER_PER_MIN / 60 if with_player else 0)
        comfort = sum(st.lines["Counter/QueueComfort"]["amounts"][:st.n.get("Counter/QueueComfort", 0)])
        patience = PATIENCE_AFTER_HIRE + 10 * st.n.get("Staff/Tickets/Kindness", 0) + comfort
        q = [[0, True] for _ in range(n)]
        a = c = 0.0
        lost_s = lost_n = 0
        max_wait = clear = 0
        for sec in range(1, 181):
            a += normal
            while a >= 1:
                a -= 1
                q.append([0, False])
            c = min(c + cap, cap + 1)
            while c >= 1 and q:
                c -= 1
                q.pop(0)
            for item in list(q):
                item[0] += 1
                max_wait = max(max_wait, item[0])
                if item[0] >= patience:
                    q.remove(item)
                    lost_s += item[1]
                    lost_n += not item[1]
            if not clear and not any(i[1] for i in q):
                clear = sec
        extra = int((n - lost_s - lost_n) * spend * 100)
        return {"t": t0, "lost": lost_s + lost_n, "max_wait": max_wait, "clear": clear, "extra": extra,
                "patience": patience, "cap_min": cap * 60, "normal_min": normal * 60, "spend": spend,
                "player": with_player}

    def post_cheap_side(target_price):
        """Ajustement P après le carnet : une petite amélioration (≤ 0,5 min de recette) pendant une longue épargne."""
        st = post["st"]
        r_min = post["rate"](t) * 60
        cands = [ln for ln in post["active"] if st.ok(ln, t - post["shift"]) and not ln.get("priority")
                 and ln["prices"][st.n[ln["key"]]] <= min(money, 0.5 * r_min)]
        if not cands:
            return None
        return min(cands, key=lambda ln: ln["prices"][post["st"].n[ln["key"]]])

    # --- sessions (joueur pressé) et absence (passif) -----------------------------------------------------
    if P.get("sessions"):
        sessions = list(range(SESSION_S, T_END, SESSION_S))
    def mark(c, w):
        cat[t] = c
        why[t] = w

    def take_curio():
        """Un souvenir (avant 9:00) ou un secret près du départ, s'il en reste."""
        if curio["souvenir"] > 0 and t < SOUVENIR_BEFORE_S:
            curio["souvenir"] -= 1
            return "souvenir"
        if curio["secret"] > 0:
            curio["secret"] -= 1
            return "secret"
        return None

    t = 0
    for t in range(0, T_END + 1):
        # Fin de session (pressé) : la station s'arrête, gain hors ligne au retour (même seconde de jeu)
        if sessions and t == sessions[0]:
            sessions.pop(0)
            win = [c for tt, c in cust_log if tt > t - OFFLINE["RefWindowSeconds"]]
            open_s = min(OFFLINE["RefWindowSeconds"], t - (open_at or t))
            ref = (sum(win) * 60 / open_s) if open_s >= OFFLINE_MIN_REF_S else 0
            roles = 1 if hired else 0
            rate = min(OFFLINE["MaxRate"], OFFLINE["Rate"] + OFFLINE["PerRole"] * roles)
            cap_s = OFFLINE_REVEIL_MAX_S if ("O" in A and carnet is None) else OFFLINE["MaxSeconds"]
            gain = int(rate * ref * min(ABSENCE_S, cap_s) / 60)
            if post is not None:
                gain = int(rate * post["rate"](t) * 60 * min(ABSENCE_S, OFFLINE["MaxSeconds"]) / 60)
            money += gain
            offline_paid.append((t, gain))
            if after and not gift_given:          # DEC-110 A : les 20 € à la 2e session si l'accueil n'est pas fini
                money += GIFT_CENTS
                gift_given = True
            walking.clear()
            queue.clear()
            at_counter = False
            mode, busy_until = "free", t + 5     # 5 s de chargement et carte de retour
        if t % 60 == 0:
            money_min[t // 60] = money
        # Cadeau du jour 1
        if gift_at is not None and t == gift_at and not gift_given:
            money += GIFT_CENTS
            gift_given = True
        # Navette (ajustement N) : 2 min après la section 2 du télésiège, entre 15:00 et 25:00
        if ("N" in A or "M" in A) and post is not None and shuttle is None:
            ts = None
            if "M" in A:
                s2 = ev.get("télésiège section 2")
                if s2 is not None:
                    ts = min(max(s2 + SHUTTLE_AFTER_S2, SHUTTLE_MIN_S), SHUTTLE_MAX_S)
            else:
                g = ev.get("grande navette achetée")
                if g is not None:
                    ts = max(g, SHUTTLE_MIN_S)
            if ts is None and t >= SHUTTLE_MAX_S:
                ts = t
            if ts is not None and t >= ts:
                here = P["idle"] in ("counter", "pad") and not (afk and afk[0] <= t < afk[1])
                shuttle = shuttle_sim(t, here)
                shuttle["sans joueur"] = shuttle_sim(t, False)["lost"]
                money += shuttle["extra"]
                earned += shuttle["extra"]
                ev["navette"] = t
        # Recette après le carnet
        if post is not None:
            post["acc"] += post["rate"](t)
            inc = int(post["acc"])
            post["acc"] -= inc
            money += inc
            earned += inc
            cust_log.append((t, inc))
        # Arrivées et file (avant le carnet)
        if open_at is not None and post is None:
            patient = hired and patience_on is not None and t >= patience_on
            paused = (not patient) and (len(queue) + len(walking)) >= QUEUE_PAUSE
            if not paused:
                acc += BASE_ARRIVALS * arr_mult / 60
                g = GROUP if ("R" in A and hired) else 1
                while acc >= g:
                    acc -= g
                    for _ in range(g):
                        n_arr += 1
                        walking.append([WALK_IN_S, n_arr % 2 == 0])
            for w in list(walking):
                w[0] -= 1
                if w[0] <= 0:
                    walking.remove(w)
                    if not (w[1] and not has_rental):
                        queue.append([0, w[1]])
            for q in list(queue):
                q[0] += 1
                if hired and patience_on is not None and t >= patience_on and q[0] >= PATIENCE_AFTER_HIRE:
                    queue.remove(q)
                    lost += 1
            # Joueur au guichet (priorité au patron avec l'ajustement G), puis Léa
            player_serves = at_counter and mode == "counter"
            if player_serves and "G" in A:
                manual_acc = min(manual_acc + 1 / manual_s, 1.0 + 1 / manual_s)
                while manual_acc >= 1 and queue:
                    manual_acc -= 1
                    pay_client(True)
            if hired:
                rate_s = LEA_PER_MIN * staff_count * equip / 60
                staff_acc = min(staff_acc + rate_s, max(1.0, rate_s))
                floor_q = 1 if (player_serves and "G" in A) else 0   # Léa laisse au patron le client qu'il sert
                while staff_acc >= 1 and len(queue) > floor_q:
                    staff_acc -= 1
                    pay_client(False)
            if player_serves and "G" not in A:
                manual_acc = min(manual_acc + 1 / manual_s, 1.0)
                while manual_acc >= 1 and queue:
                    manual_acc -= 1
                    pay_client(True)
            while departures and departures[0] <= t:
                departures.pop(0)
                rep += REP_SMOOTH * (SAT - rep)
                if not star1 and rep >= STAR1:
                    star1 = True
                    money += STAR1_PRIME
                    ev["1re étoile"] = t
                    add_xp(pct_xp(XS.XP["pct_star"]) + pct_xp(XS.XP["pct_objective"]))
        while mi < len(milestones) and earned >= milestones[mi] * 100:
            add_xp(pct_xp(XS.XP["pct_revenue_milestone"]))
            mi += 1

        # ------------------------- le joueur -------------------------
        if t < cine_until:
            mark("ok", "cinématique")
            continue
        if repair_done is not None and repair_done <= t < repair_done + REPAIR_CINEMATIC_S:
            mark("ok", "cinématique")
            continue
        if after and patience_on is None and ((repair_done is not None and t >= repair_done + REPAIR_CINEMATIC_S)
                                              or t >= PATIENCE_LATEST_S):
            patience_on = t
        if after and repair_done is not None and t == repair_done + REPAIR_CINEMATIC_S and not gift_given:
            money += GIFT_CENTS
            gift_given = True
        # Passif : absent de AFK_FROM à AFK_BACK
        if P.get("afk") and hired and afk is None:
            afk = (ev["Léa"] + AFK_FROM_HIRE_S, AFK_BACK_S)
        if afk and afk[0] <= t < afk[1]:
            at_counter = False
            mode = "afk"
            mark("absent", "absent")
            continue
        if afk and t == afk[1]:
            ev["retour du passif"] = t
            ev["argent au retour"] = money
        if P.get("afk") and afk and t == afk[1]:
            mode, busy_until = "free", t
        # Ajustement D : 2 vestiges à poser dès Léa (décorateur seulement : les autres les posent en 5 s, non compté)
        if "D" in A and hired and not free_decor_given and P.get("decor"):
            free_decor_given = True
            decor_left += FREE_DECOR * DECOR_PLACE_S
            if first_own is None:
                first_own = t
        if t < busy_until:
            mark(*({"buy": ("ok", "achat"), "walk": ("neutre", "marche"), "read": ("ok", "histoire"),
                    "lost": ("mort", "distrait"), "search": ("neutre", "cherche la plaque"),
                    "curio": ("ok", "souvenir ou secret"), "fun": ("ok", "distrait sur un secret")}.get(mode, ("neutre", "marche"))))
            continue
        if mode in ("lost", "fun"):
            mode, busy_until = "search", t + (BIRD_SEARCH_S if "B" in A else LOST_S[sc["name"]])
            mark("neutre", "cherche la plaque")
            continue
        if mode in ("buy", "walk", "read", "search", "curio"):
            mode = "free"
        # Enfant : temps pour trouver la plaque suivante après chaque achat
        if pending_lost:
            pending_lost = False
            n_lost = 0
            if n_buys % DISTRACT_EVERY == 0:
                n_lost = DISTRACT_S
                if "H" in A:
                    n_lost = 20
                if "B" in A:
                    n_lost = min(n_lost, BIRD_FETCH_S)
            search_s = BIRD_SEARCH_S if "B" in A else LOST_S[sc["name"]]
            if n_lost and take_curio():
                mode, busy_until = "fun", t + n_lost       # il s'est éloigné... et il trouve un secret
                mark("ok", "distrait sur un secret")
                continue
            mode, busy_until = "lost", t + n_lost
            if n_lost == 0:
                mode, busy_until = "search", t + search_s
            mark(*(("mort", "distrait") if n_lost else ("neutre", "cherche la plaque")))
            continue
        # Histoire : lignes d'Émile aux moments clés
        if P.get("story"):
            beat = None
            if "Léa" in ev and "Léa" not in story_beats:
                beat = "Léa"
            elif after and t >= QUEST_CARD_S and "quête" not in story_beats:
                beat = "quête"
            elif carnet is not None and "carnet" not in story_beats:
                beat = "carnet"
            elif post is not None and (t - carnet) // 300 > sum(1 for b in story_beats if b.startswith("mission")):
                beat = f"mission {(t - carnet) // 300}"
            if beat:
                story_beats.add(beat)
                if first_own is None:
                    first_own = t
                mode, busy_until = "read", t + STORY_READ_S
                mark("ok", "histoire")
                continue
        # Passage au monde d'après le carnet
        if carnet is not None and post is None:
            post = start_post()
            ev["carnet"] = carnet
            if "N" in A or "M" in A:
                stress = shuttle_sim(t, False)
                stress["solo"] = shuttle_sim(t, False, solo=True)
                stress["solo15"] = shuttle_sim(t, False, n=15, solo=True)
            walking.clear()
            queue.clear()

        # Décor à poser (agréable)
        if decor_left > 0 and not (queue and not hired):
            decor_left -= 1
            at_counter = False
            mark("ok", "décor")
            continue

        # --- achats ---
        if post is None:
            # Explorateur en balade : il ne revient qu'à la fin de sa sortie
            if trip_until is not None and t < trip_until:
                if novelty_walk > 0:
                    novelty_walk -= 1
                    mark("ok", "exploration")
                    if first_own is None:
                        first_own = t
                else:
                    mark("mort", "errance")
                    ev.setdefault("nouveauté épuisée (à pied)", t)
                    if trip_until - t > EXPLORE_TRIP_S - 15 or why[t - 15] == "errance":
                        trip_until = t + 1     # 15 s sans rien de nouveau : il rentre
                continue
            if trip_until is not None and t >= trip_until:
                if novelty_walk <= 0:
                    bored_trips += 1
                trip_until = None
                mode, busy_until = "walk", t + 6
                mark("neutre", "marche")
                continue
            # 1re amélioration (apparence du guichet, proposé)
            if not look_done and hired and look_ready is not None and t >= look_ready and money >= LOOK:
                money -= LOOK
                look_done = True
                ev["1re amélioration"] = t
                buys.append((t, "LookCounter", LOOK, money))
                if P.get("decor") and first_own is None:
                    first_own = t
                mode, busy_until = "buy", t + PAD_S
                at_counter = False
                mark("ok", "achat")
                continue
            saving_look = (not look_done) and look_ready is not None and t >= look_ready
            # Au guichet
            if at_counter:
                serving = (t - last_hand) <= PLEASANT_SERVE_S or (bool(queue) and not hired)
                can = (money >= LOOK) if saving_look else (choose() is not None)
                if P["leave"] == "batch":
                    nxt = [by_id[i]["price"] for i in work[heads["Work"]:heads["Work"] + 2]]
                    go = can and not queue and (saving_look or money >= sum(nxt))
                else:
                    go = (not queue and (not hired or can)) or (hired and can)
                if not hired and not queue and not can and P["idle"] in ("counter", "decor"):
                    go = False
                if "J" in A and P["idle"] == "pad" and hired:
                    w = work_head()
                    if w is not None and eta(by_id[w]["price"]) <= LONG_WAIT_S:
                        go = True
                if go:
                    at_counter = False
                    mode, busy_until = "walk", t + WALK_S
                    mark("neutre", "marche")
                elif serving:
                    empty_streak = 0
                    mark("ok", "guichet")
                elif queue or any(w[0] <= 8 and not (w[1] and not has_rental) for w in walking):
                    mark("neutre", "Léa sert" if queue else "client en approche")
                else:
                    empty_streak += 1
                    if empty_streak >= CURIO_AFTER_EMPTY_S and P["leave"] != "batch" and hired:
                        kind = take_curio()
                        if kind:
                            at_counter = False
                            empty_streak = 0
                            mode, busy_until = "curio", t + CURIO_S
                            mark("ok", "souvenir ou secret")
                            continue
                    mark("mort", "guichet vide")
                continue
            # Avant Léa, des clients attendent : on y va (guidage après 10 s pour ceux qui ne regardent pas)
            if queue and not hired:
                oldest = max(q[0] for q in queue)
                if P["idle"] in ("counter", "decor") or oldest >= GUIDE_TO_COUNTER_S or choose() is None:
                    at_counter = True
                    mode = "counter"
                    manual_acc = 0.0
                    busy_until = t + WALK_S
                    mark("neutre", "marche")
                    continue
            pid = None if saving_look else choose()
            if pid is not None:
                pad_wait = 0
                buy(pid)
                mode, busy_until = "buy", t + PAD_S
                mark("ok", "achat")
                if P.get("lost"):
                    pending_lost = True
                if after and all(r in bought for r in REPAIR) and repair_done is None:
                    repair_done = t + PAD_S + (REPAIR_PLAY_S if "W" in A else 0)
                    busy_until = repair_done
                    ev["téléski restauré"] = t
                continue
            # Rien d'abordable : selon le profil
            idle = P["idle"]
            if P.get("story") and after and work_head() in REPAIR:
                idle = "pad"          # il attend devant l'étape de la quête
            if idle == "decor":
                idle = "counter"
            if idle == "pad":
                w = work_head()
                e_s = eta(by_id[w]["price"]) if w else math.inf
                if "J" in A and hired and e_s > LONG_WAIT_S:
                    idle = "counter"   # la jauge dit « dans 45 s » : il va aider au guichet en attendant
                elif "J" in A and hired and pad_wait >= LONG_WAIT_S:
                    idle = "counter"   # l'estimation s'est trompée : au bout de 20 s, il va au guichet
                elif e_s > LONG_WAIT_S and hired and take_curio():
                    mode, busy_until = "curio", t + CURIO_S   # un secret à deux pas de la plaque
                    mark("ok", "souvenir ou secret")
                    continue
                else:
                    pad_wait += 1
                    if "J" in A and e_s <= LONG_WAIT_S:
                        mark("neutre", "attente lisible")
                    else:
                        mark("mort", "plaque")
                    continue
            if idle == "explore" and bored_trips >= 1 and novelty_walk <= 0:
                idle = "counter"
            if idle == "explore":
                trip_until = t + EXPLORE_TRIP_S
                mode, busy_until = "walk", t + 6
                mark("neutre", "marche")
                continue
            if idle == "counter":
                at_counter = True
                mode = "counter"
                manual_acc = 0.0
                busy_until = t + WALK_S
                mark("neutre", "marche")
                continue
            mark("mort", "rien")
            continue

        # --- après le carnet ---
        if trip_until is not None and t < trip_until:
            if novelty_ski > 0:
                novelty_ski -= 1
                mark("ok", "ski")
            else:
                mark("mort", "errance")
                ev.setdefault("nouveauté épuisée (à ski)", t)
                if why[t - 15] == "errance":
                    trip_until = t + 1
            continue
        if trip_until is not None and novelty_ski <= 0:
            bored_trips += 1
        trip_until = None
        ln = post_target()
        if ln is not None and ln["prices"][post["st"].n[ln["key"]]] <= money:
            post_buy(ln)
            mode, busy_until = "buy", t + PAD_S
            mark("ok", "achat")
            continue
        price = ln["prices"][post["st"].n[ln["key"]]] if ln is not None else math.inf
        e_s = eta(price)
        if "P" in A and False:  # P après le carnet : retiré (retarde le télésiège, l'ouvreur du palier 2)
            side = post_cheap_side(price)
            if side is not None:
                last_small_buy = t
                post_buy(side)
                mode, busy_until = "buy", t + PAD_S
                mark("ok", "achat")
                continue
        idle = P["idle"]
        if idle == "decor":
            mark("ok", "décor")          # mode construction : il pose et déplace ses objets (gratuit)
            continue
        if idle == "explore" and novelty_ski <= 0 and bored_trips >= 2:
            idle = "counter"
        if idle == "explore":
            trip_until = t + EXPLORE_TRIP_S
            mark("neutre", "marche")
            continue
        if idle == "pad" and not ("J" in A and e_s > LONG_WAIT_S):
            mark("neutre" if ("J" in A and e_s <= LONG_WAIT_S) else "mort",
                 "attente lisible" if ("J" in A and e_s <= LONG_WAIT_S) else "plaque")
            continue
        mark("ok", "guichet")            # après le carnet : ~24 clients/min, le joueur en sert un toutes les ~7 s

    # --- résumé -----------------------------------------------------------------------------------------
    rep_t = [tt for tt, pid, *_ in buys if pid in REPAIR]
    waits = []
    run_len = 0
    for i in range(T_END + 1):
        if why[i] == "plaque":
            run_len += 1
        else:
            if run_len >= LONG_WAIT_S:
                waits.append((i - run_len, run_len))
            run_len = 0
    dead = [i for i in range(T_END + 1) if cat[i] == "mort"]
    longest = cur = 0
    for i in range(T_END + 1):
        cur = cur + 1 if cat[i] == "mort" else 0
        longest = max(longest, cur)
    pocket = money_min
    r30 = income_rate() * 60 / 100
    return {"buys": buys, "ev": ev, "cat": cat, "why": why, "dead": dead, "dead10": sum(1 for d in dead if d < 600),
            "dead30": len(dead), "longest": longest, "waits": waits, "repair": rep_t, "carnet": carnet,
            "lost": lost, "tips": tips, "earned": earned, "money_end": money, "first_own": first_own,
            "r30": r30, "offline": offline_paid, "n10": sum(1 for b in buys if b[0] <= 600), "n30": len(buys),
            "max_money": max(b[3] for b in buys) if buys else money, "pocket": pocket,
            "absent": sum(1 for c in cat if c == "absent"), "shuttle": shuttle, "stress": stress}


# ---------------------------------------------------------------------------
# 6. Impression
# ---------------------------------------------------------------------------
def frise(res, upto=T_END, short=True):
    out = []
    for t, pid, price, after in res["buys"]:
        if t > upto:
            break
        name = pid + (f" ({REPAIR_NAMES[pid]})" if pid in REPAIR_NAMES else "")
        out.append(f"{mmss(t)} {name} {eur(price)} -> {eur(after)}")
    return out


def summary_row(key, res):
    ev = res["ev"]
    rep = res["repair"]
    w = res["waits"]
    return (f" {PROFILES[key]['nom']:<22} | {res['dead10']:>4} | {res['dead30']:>4} | {res['longest']:>4} | "
            f"{len(w):>2} / {max((x[1] for x in w), default=0):>3} s | {mmss(ev.get('Léa')):>5} | "
            f"{mmss(rep[-1]) if len(rep) == 3 else '—':>5} | {mmss(res['carnet']):>5} | "
            f"{mmss(ev.get('télésiège section 3')):>5} | {res['n10']:>3} / {res['n30']:>3} | "
            f"{mmss(res['first_own']):>5}")


HEADER = (f" {'profil':<22} | {'mort':>4} | {'mort':>4} | {'plus':>4} | {'attentes':>9} | {'Léa':>5} | "
          f"{'répar':>5} | {'carnet':>5} | {'TS 3':>5} | {'achats':>9} | {'1er':>5}\n"
          f" {'':<22} | {'<10m':>4} | {'<30m':>4} | {'long':>4} | {'> 20 s':>9} | {'':>5} | "
          f"{'3/3':>5} | {'':>5} | {'':>5} | {'10m / 30m':>9} | {'plaisir':>5}")


def main():
    cfg = PC.load_config()
    econ = economy_values()
    lines = U.catalog_before(cfg)
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail else ""))

    print("=== 1. Contrôles Config <-> simulation ===")
    # DEC-108 appliqué (2026-12-09) : le départ de la Config est celui de la proposition (10 €) ; sinon START_CENTS.
    want_start = ONB.PROPOSAL["start_cents"] if dec108_applied(cfg) else START_CENTS
    chk("argent de départ = Economy.StartingBalance", econ["StartingBalance"] == want_start, eur(econ["StartingBalance"]))
    chk("forfait = Economy.Prices.LiftPass", econ["LiftPass"] == PASS_CENTS)
    chk("marche des visiteurs = Economy.Visitors.WalkInSeconds", econ["WalkInSeconds"] == WALK_IN_S)
    pat = cfg["Patience"]
    chk("patience = EconomyProgression.Patience (file 12, 60 s après Léa, guidage 10 s)",
        (pat["QueueVisibleMax"], pat["AfterHireSeconds"], pat["GuideToCounterSeconds"]) ==
        (QUEUE_PAUSE, PATIENCE_AFTER_HIRE, GUIDE_TO_COUNTER_S))
    chk("Léa = Staff.Tickets.BaseRatePerMinute", cfg["Staff"]["Tickets"]["BaseRatePerMinute"] == LEA_PER_MIN)
    # DEC-156 point 3 (créateur, 2026-12-11) : cagnotte retirée (Config = 0) et 1er cadeau au « moment du besoin »
    # (Config/EarlyMoments.FirstGift). Le modèle garde les 20 € à la fin de l'accueil, comme economy_onboarding_sim
    # (cohérence des deux modèles) : il est donc un peu plus généreux que la Config ; le nouveau moment est à modéliser
    # par le Game & Economy Designer.
    chk("cadeau du tout 1er jour = Daily.FirstEverDay1Cents (DEC-156 : 0 ; modèle à 20 €, plus généreux)",
        cfg["Daily"]["FirstEverDay1Cents"] == 0)
    chk("hors ligne = EconomyAlpha.Offline et OfflineRules (15 % + 5 %/poste, 25 % max, 2 h, 5 min, 10 min, 60 s)",
        all(abs(econ["Offline"].get(k, -1) - v) < 1e-9 for k, v in OFFLINE.items())
        and econ["MinRefSeconds"] == OFFLINE_MIN_REF_S, str(econ["Offline"]))
    chk("prime de la 1re étoile = Economy.Objectives Star1", econ["Objectives"].get("Star1") == STAR1_PRIME)

    act = scenario_actuel(cfg, econ)
    pro = scenario_propose(cfg)
    scen = [act] + ([pro] if pro else [])
    if pro:
        applied = [p["id"] for p in cfg["Pads"] if p["lane"] == "Work"] == pro["work"]
        print(f"\n Scénario PROPOSÉ : economy_onboarding_sim.PROPOSAL "
              f"({'déjà appliquée dans la Config' if applied else 'pas encore dans la Config'}).")
    else:
        print("\n Scénario PROPOSÉ absent (economy_onboarding_sim.py introuvable) : seul ACTUEL est simulé.")

    print("\n=== 2. Cohérence avec economy_onboarding_sim (même physique, joueur « optimiseur ») ===")
    if ONB is not None:
        for sc, after in ((act, False), (pro, True)):
            if sc is None:
                continue
            ref = ONB.simulate(ONB.build_scenario(cfg, cfg["Pads"], after))
            mine = run(sc, "optimiseur", "", cfg, lines)
            lea_ref, lea = ref["events"].get("Léa"), mine["ev"].get("Léa")
            chk(f"{sc['name']} : Léa à ±15 s de economy_onboarding_sim", lea and lea_ref and abs(lea - lea_ref) <= 15,
                f"{mmss(lea)} contre {mmss(lea_ref)}")
            if after:
                rr, mr = ref["events"].get("grande réparation 1/3, 2/3, 3/3") or [], mine["repair"]
                chk(f"{sc['name']} : grande réparation 3/3 à ±15 s de economy_onboarding_sim",
                    rr and len(mr) == 3 and abs(mr[-1] - rr[-1]) <= 15, f"{mmss(mr[-1]) if mr else '—'} contre {mmss(rr[-1]) if rr else '—'}")
            tol = 60 if after else 45   # proposé : cinématique de 45 s (DEC-109) au lieu de 21 s
            chk(f"{sc['name']} : carnet à ±{tol} s de economy_onboarding_sim", mine["carnet"] and ref["carnet"]
                and abs(mine["carnet"] - ref["carnet"]) <= tol, f"{mmss(mine['carnet'])} contre {mmss(ref['carnet'])}")
    else:
        print(" (sauté : economy_onboarding_sim absent)")

    table = {}
    for sc in scen:
        for label, adj in (("sans ajustement", ""), ("avec les ajustements recommandés", RECO)):
            print(f"\n=== 3. {sc['name']} — {label} ===")
            print(HEADER)
            for key in PROFILES:
                r = run(sc, key, adj, cfg, lines)
                table[(sc["name"], adj, key)] = r
                print(summary_row(key, r))
    # Effet de chaque ajustement seul (scénario le plus récent)
    base = scen[-1]
    print(f"\n=== 4. Effet de chaque ajustement seul ({base['name']}) : secondes mortes sur 30 min ===")
    print(f" {'profil':<22} | {'aucun':>5} | " + " | ".join(f"{k:>5}" for k in ADJ) + f" | {'tous':>5}")
    single = {}
    for key in PROFILES:
        row = [table[(base['name'], '', key)]["dead30"]]
        for k in ADJ:
            r = run(base, key, k, cfg, lines)
            single[(key, k)] = r
            row.append(r["dead30"])
        row.append(table[(base['name'], RECO, key)]["dead30"])
        print(f" {PROFILES[key]['nom']:<22} | " + " | ".join(f"{v:>5}" for v in row))
    for k, v in ADJ.items():
        print(f"   {k} : {v}")

    print(f"\n=== 5. Coût pour l'économie ({base['name']}, joueur optimiseur, ajustements seuls puis tous) ===")
    b0 = table[(base['name'], '', 'optimiseur')]
    print(f" {'ajustement':<10} | {'Léa':>5} | {'répar 3/3':>9} | {'carnet':>6} | {'TS 3':>5} | {'gagné 30 min':>13} | {'pourboires':>10}")
    for k in list(ADJ) + ["tous"]:
        r = table[(base['name'], RECO, 'optimiseur')] if k == "tous" else single[("optimiseur", k)]
        print(f" {k:<10} | {mmss(r['ev'].get('Léa')):>5} | {mmss(r['repair'][-1]) if len(r['repair']) == 3 else '—':>9} | "
              f"{mmss(r['carnet']):>6} | {mmss(r['ev'].get('télésiège section 3')):>5} | {eur(r['earned']):>13} | {eur(r['tips']):>10}")
    print(f" {'aucun':<10} | {mmss(b0['ev'].get('Léa')):>5} | {mmss(b0['repair'][-1]) if len(b0['repair']) == 3 else '—':>9} | "
          f"{mmss(b0['carnet']):>6} | {mmss(b0['ev'].get('télésiège section 3')):>5} | {eur(b0['earned']):>13} | {eur(b0['tips']):>10}")

    print(f"\n=== 5 bis. Navette de {SHUTTLE_N} clients ({base['name']}, tous les ajustements) ===")
    print(f" {'profil':<22} | {'heure':>5} | {'joueur':>6} | {'perdus':>6} | {'sans lui':>8} | {'attente max':>11} | "
          f"{'patience':>8} | {'guichet/min':>11} | {'€ en plus':>10} | {'rafale':>6}")
    for key in PROFILES:
        sh = table[(base['name'], RECO, key)]["shuttle"]
        if not sh:
            print(f" {PROFILES[key]['nom']:<22} | pas de navette avant 30:00 (carnet trop tard)")
            continue
        print(f" {PROFILES[key]['nom']:<22} | {mmss(sh['t']):>5} | {'oui' if sh['player'] else 'non':>6} | {sh['lost']:>6} | "
              f"{sh['sans joueur']:>8} | {sh['max_wait']:>9} s | {sh['patience']:>6} s | {sh['cap_min']:>11.1f} | {eur(sh['extra']):>10} | "
              f"{sh['clear']:>4} s")
    st_ = table[(base['name'], RECO, 'optimiseur')]["stress"]
    if st_:
        print(f" Test de résistance : navette juste au carnet ({mmss(st_['t'])}), sans le joueur ni amélioration du guichet "
              f"achetée : {st_['lost']} perdu(s), attente max {st_['max_wait']} s (patience {st_['patience']} s), "
              f"guichet {st_['cap_min']:.1f}/min contre {st_['normal_min']:.1f} arrivées/min ; navette servie en {st_['clear']} s.")
        for lbl, x in (("20 clients", st_["solo"]), ("15 clients", st_["solo15"])):
            print(f" Léa seule (15/min, sans 2e guichet ni équipement), {lbl} au carnet : {x['lost']} perdu(s), attente max "
                  f"{x['max_wait']} s, servis en {x['clear'] or '> 180'} s.")
    for k, lbl in (("N", "règle N du Studio (grande navette, sinon 25:00)"),):
        rows = []
        for key in ("attentiste", "optimiseur", "guichet", "explorateur"):
            r = run(base, key, RECO.replace("M", "") + k, cfg, lines)
            sh = r["shuttle"]
            rows.append(f"{PROFILES[key]['nom']} {mmss(sh['t']) if sh else '—'} ({sh['lost'] if sh else '—'} perdu)"
                        f" section 3 {mmss(r['ev'].get('télésiège section 3'))} morts {r['dead30']} s")
        print(f" {lbl} : " + " ; ".join(rows))

    print(f"\n=== 5 ter. Le pressé : gains hors ligne à chaque retour ({base['name']}) ===")
    for lbl, adj in (("sans ajustement", ""), ("avec O seul", "O"), ("tous", RECO)):
        r = table.get((base['name'], adj, 'presse')) or run(base, 'presse', adj, cfg, lines)
        per = []
        for k in range(6):
            a, b = k * SESSION_S, (k + 1) * SESSION_S
            per.append(sum(1 for x in r["buys"] if a <= x[0] < b))
        print(f" {lbl:<16} : hors ligne " + " · ".join(f"{mmss(t)} +{eur(g)}" for t, g in r["offline"]) +
              f" ; achats par session {per} ; carnet {mmss(r['carnet'])}")

    # Détails
    for sc in scen:
        for key in PROFILES:
            if ONLY and key != ONLY:
                continue
            if not VERBOSE and not ONLY:
                continue
            for adj in ("", RECO):
                r = table[(sc["name"], adj, key)]
                print(f"\n--- {sc['name']} · {PROFILES[key]['nom']} · {'ajustements ' + adj if adj else 'sans ajustement'} ---")
                print(" " + PROFILES[key]["motiv"])
                for line in frise(r):
                    print("   " + line)
                ev = dict(sorted(((k, v) for k, v in r["ev"].items() if k != "argent au retour"), key=lambda kv: kv[1]))
                print(" Moments : " + " ; ".join(f"{k} {mmss(v)}" for k, v in ev.items()))
                print(" En poche (min 0, 5, 10, 15, 20, 25, 30) : " +
                      " · ".join(eur(r["pocket"][m]) for m in (0, 5, 10, 15, 20, 25, 30)))
                if r["offline"]:
                    print(" Hors ligne : " + " · ".join(f"{mmss(t)} +{eur(g)}" for t, g in r["offline"]))
                if r["waits"]:
                    print(" Attentes > 20 s devant une plaque : " + " · ".join(f"{mmss(a)} ({d} s)" for a, d in r["waits"]))
                kinds = {}
                for i, c in enumerate(r["cat"]):
                    if c == "mort":
                        kinds[r["why"][i]] = kinds.get(r["why"][i], 0) + 1
                print(" Secondes mortes par cause : " + (", ".join(f"{k} {v}" for k, v in kinds.items()) or "aucune"))

    print("\n=== 6. Contrôles des cibles (proposées dans PROFILS_JOUEURS_30MIN.md §7) ===")
    if pro:
        nm = pro["name"]
        for key in PROFILES:
            if key == "passif":
                continue
            r = table[(nm, RECO, key)]
            chk(f"{PROFILES[key]['nom']} : au plus 60 s mortes sur 30 min, aucun temps mort de plus de 30 s d'affilée",
                r["dead30"] <= 60 and r["longest"] <= 30, f"{r['dead30']} s, plus long {r['longest']} s")
        for key in PROFILES:
            r = table[(nm, RECO, key)]
            chk(f"{PROFILES[key]['nom']} : aucune attente de plus de 20 s devant une plaque", not r["waits"],
                f"{len(r['waits'])}")
        r0, r1 = table[(nm, "", "optimiseur")], table[(nm, RECO, "optimiseur")]
        chk("coût : Léa et grande réparation à ±15 s, carnet à ±30 s (optimiseur, tous les ajustements)",
            abs(r1["ev"]["Léa"] - r0["ev"]["Léa"]) <= 15 and abs(r1["repair"][-1] - r0["repair"][-1]) <= 15
            and abs(r1["carnet"] - r0["carnet"]) <= 30,
            f"Léa {mmss(r0['ev']['Léa'])} -> {mmss(r1['ev']['Léa'])} ; réparation {mmss(r0['repair'][-1])} -> "
            f"{mmss(r1['repair'][-1])} ; carnet {mmss(r0['carnet'])} -> {mmss(r1['carnet'])}")
        rg = table[(nm, RECO, "guichet")]
        chk("coût : pourboires ≤ 5 % des recettes du caissier (le profil qui en touche le plus)",
            rg["tips"] <= 0.05 * rg["earned"], f"{eur(rg['tips'])} sur {eur(rg['earned'])}")
        chk("coût : télésiège section 3 (ouvreur du palier 2) à ±60 s pour l'optimiseur",
            abs(r1["ev"].get("télésiège section 3", 0) - r0["ev"].get("télésiège section 3", 0)) <= 60,
            f"{mmss(r0['ev'].get('télésiège section 3'))} -> {mmss(r1['ev'].get('télésiège section 3'))}")
        rp = table[(nm, RECO, "passif")]
        chk("passif : aucun client perdu pendant son absence", rp["lost"] == 0, f"{rp['lost']}")
        rd = table[(nm, RECO, "decorateur")]
        chk("décorateur : 1re satisfaction (décor ou apparence) avant 3:00", (rd["first_own"] or 9999) <= 180,
            mmss(rd["first_own"]))
    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
