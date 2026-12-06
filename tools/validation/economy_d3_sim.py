"""Simulation des premières minutes du prototype D3 (Mountain Empire Tycoon), règles D11.

Propriétaire : game-economy-designer. Référence : docs/GDD.md (sections 5 et 6), docs/Decisions.md (DEC-011 à DEC-013).
Usage (depuis n'importe quel dossier) : py -I tools/validation/economy_d3_sim.py
Python 3 standard, sans dépendance externe. Résultat déterministe (aucun tirage aléatoire).

Modèle (identique aux règles du GDD) :
- montants en CENTIMES ENTIERS (proposition : le solde est stocké en centimes entiers, D11 « euros et centimes ») ;
- D11 : aucun revenu continu sans clients (plus d'aide de la commune) ; l'argent vient des clients
  (forfait, location, chocolat chaud) et de primes d'objectif ponctuelles ; gains hors ligne = 0 (DEC-011, DEC-013) ;
- pas de temps de 1 s ; visiteurs simulés un par un (au plus sim_cap = 40 présents ; 15 au plus sont affichés) ;
- cycle : arrivée -> location (1 visiteur sur 2 n'a pas de matériel) -> forfait payé à la gare
  -> file du téléski -> montée -> descente (laps = 2 fois) -> café -> départ ;
- longueurs séparées (2026-12-06, jalon 5) : montée = longueur du téléski / 4 m/s, descente = longueur de la
  piste / 8 m/s. Référence = greybox vérifiée en jeu (piste ≈ 315,8 m, téléski ≈ 290 m, docs/TechnicalArchitecture.md
  §8 quater) ; l'ancien modèle « téléski = piste = 250 m » reste calculé pour comparaison ;
- miroir de src/shared/Utilities/VisitorRules.luau : arrondis identiques (floor(x + 0,5), ceil), visiteur reparti
  faute de location gardé 15 s (il compte dans les 40), bulle « Super piste ! » pendant la dernière descente si la
  satisfaction prévue >= 70 ; contrôle : les 3 mesures Studio du jalon 5 (85 € / 275 € / 291,50 €) sont rejouées ;
- aucun déplacement du joueur n'est compté en dehors des temps d'action (ACTION_TIME) ;
- sans location, un visiteur sans matériel repart déçu ; sans café, satisfaction réduite ;
- réputation = moyenne glissante des satisfactions au départ ; elle fixe le flux d'arrivées ;
- objectifs guidés séquentiels (un seul affiché à la fois) ; chacun verse une prime à sa réussite ;
- démolir rembourse 100 % du prix payé (0 € pour un objet offert) ; pendant un retraçage la station est fermée ;
- le joueur suit un plan d'achats ; chaque action prend un temps de réalisation (placement).
Les valeurs ci-dessous sont la proposition pour src/shared/Config/Economy (report par le Lead Luau).
"""

from __future__ import annotations

import math
import sys


def eur(x: float) -> int:
    """Euros -> centimes entiers."""
    return round(x * 100)


# ---------------------------------------------------------------------------
# Valeurs proposées (GDD, section 6). Montants en centimes entiers.
# ---------------------------------------------------------------------------
V = {
    "start_balance": eur(180),      # couvre exactement piste la plus longue + téléski (80 + 100 = 180 €)
    "piste_base": eur(40),          # coût piste = base + par_mètre x longueur (55 à 80 €)
    "piste_per_m": 10,              # centimes par mètre (longueur arrondie au mètre supérieur)
    "piste_len_min": 150, "piste_len_max": 400,
    "lift_cost": eur(100),          # téléski niveau 1 (prix fixe, longueur 150 à 350 m)
    "lift_speed": 4.0,              # m/s (accéléré par rapport au réel)
    "lift_interval": {1: 9, 2: 5},  # secondes entre deux perches
    "lift_up_cost": eur(150),       # téléski niveau 2
    "rental_cost": eur(45), "rental_up_cost": eur(120),
    "rental_service": {1: 10, 2: 6},
    "cafe_cost": eur(100), "cafe_up_cost": eur(100),
    "cafe_service": {1: 8, 2: 5},
    "price_pass": eur(5),           # forfait débutant
    "price_rental": eur(3),         # location de skis
    "price_cafe": {1: eur(2), 2: eur(2.5)},  # chocolat chaud, puis chocolat viennois (niv. 2)
    "deco": {"sapin": eur(3), "banc": eur(5), "lampadaire": eur(8)},
    "deco_sat_max": 10,             # +1 satisfaction par décoration, plafonné
    "ski_speed": 8.0,               # m/s en descente (PNJ)
    "walk_in": 20, "walk_out": 15,  # secondes
    "laps": 2,
    "sim_cap": 40, "visible_cap": 15,
    "arrival_base": 2.0, "arrival_per_rep": 0.04,   # skieurs/min = base + rep x coef
    "rep_start": 40.0, "rep_alpha": 0.05,
    "sat_base": 60, "sat_lost": 30,
    "sat_cafe_ok": 10, "sat_no_cafe": -5, "sat_up_bonus": 5,
    "wait_free": 30, "wait_step": 3, "wait_malus_max": 40,  # -1 par 3 s au-delà de 30 s
    "cafe_queue_skip": 6,
    "rep_stars": (50, 65, 80),      # paliers de réputation (récompense, jamais une porte, jamais perdus)
    "gifts_per_star": 1,            # décoration offerte par palier (la prochaine posée, au choix)
    "happy_bubble": 70,             # bulle « Super piste ! » si satisfaction prévue >= 70 (dernière descente)
    "demolish_refund": 1.0,         # part du prix payé rendue à la démolition
    "offline_rate": 0.0,            # DEC-011 / DEC-013 : aucun gain hors ligne avant l'alpha
}

# Objectifs guidés : un seul affiché à la fois (le premier non réussi de la liste), mais chacun est validé
# dès que sa condition est remplie, dans n'importe quel ordre (audit, idée 5 : pas d'ordre strict).
# Chaque objectif ne paie qu'une fois par sauvegarde. (identifiant, texte affiché, prime en centimes).
# Règle de taille : prime ≈ 1 à 3 min du revenu clients au moment où le parcours conseillé l'atteint.
OBJECTIVES = [
    ("piste", "Trace ta piste", eur(5)),
    ("open", "Installe le téléski et ouvre ta station", eur(10)),
    ("rental", "Plus personne ne repart : construis la location", eur(15)),
    ("cafe", "Réchauffe tes skieurs : construis le café", eur(30)),
    ("star1", "Atteins 1 étoile de réputation", eur(40)),
    ("lift_up", "Fais fondre la file : améliore le téléski", eur(40)),
    ("cocoa50", "Sers 50 chocolats chauds", eur(50)),
    ("star2", "Atteins 2 étoiles de réputation", eur(60)),
    ("star3", "Atteins 3 étoiles de réputation", eur(80)),
    ("guests100", "Accueille 100 skieurs", eur(90)),
]

ACTION_TIME = {  # secondes de jeu pour réaliser l'action une fois décidée
    "piste": 40, "lift": 40, "rental": 15, "cafe": 15,
    "lift_up": 5, "rental_up": 5, "cafe_up": 5, "deco": 5,
}
INTRO = 10  # arrivée + première consigne avant de pouvoir agir
# Greybox de référence (tracés vérifiés en jeu au jalon 4-5) ; ancien modèle : téléski = piste = 250 m.
REF_PISTE, REF_LIFT = 315.8, 290.0
OLD_PISTE, OLD_LIFT = 250.0, 250.0
EPS = 1e-9


def half_up(x: float) -> int:
    """Arrondi de VisitorRules (math.floor(x + 0.5)), pas l'arrondi bancaire de Python."""
    return math.floor(x + 0.5)


def piste_cost(length: float) -> int:
    return V["piste_base"] + V["piste_per_m"] * math.ceil(length - EPS)


def fmt(cents: int) -> str:
    """Affichage français : 1 234,50 €."""
    sign = "-" if cents < 0 else ""
    cents = abs(cents)
    whole = f"{cents // 100:,}".replace(",", " ")
    return f"{sign}{whole},{cents % 100:02d} €"


# ---------------------------------------------------------------------------
# Simulation
# ---------------------------------------------------------------------------
class Visitor:
    __slots__ = ("stage", "timer", "needs_rental", "laps", "wait", "sat_extra")

    def __init__(self, needs_rental: bool):
        self.stage = "walk_in"
        self.timer = V["walk_in"]
        self.needs_rental = needs_rental
        self.laps = V["laps"]
        self.wait = 0
        self.sat_extra = 0


class Sim:
    def __init__(self, plan: list[str], piste_len: float = REF_PISTE, label: str = "",
                 lift_len: float = REF_LIFT, built: dict[str, int] | None = None, rep: float | None = None,
                 stars: int = 0, auto_gift: bool = True):
        self.label = label
        self.plan = list(plan)
        self.piste_len = piste_len
        self.lift_len = lift_len
        self.auto_gift = auto_gift           # le joueur pose aussitôt la décoration offerte
        self.t = 0
        self.balance = V["start_balance"]
        self.built: dict[str, int] = dict(built or {})
        self.paid: dict[str, int] = {}       # prix payé par élément (remboursable à 100 %)
        self.decor = 0                       # décorations posées (achetées + offertes)
        self.decor_prices: list[int] = []    # prix payé de chaque décoration achetée (remboursable)
        self.rep = V["rep_start"] if rep is None else rep
        self.visitors: list[Visitor] = []
        self.arrival_acc = 0.0
        self.arrivals = 0
        self.lift_q: list[Visitor] = []
        self.lift_clock = 0
        self.rental_q: list[Visitor] = []
        self.rental_busy = 0
        self.cafe_q: list[Visitor] = []
        self.cafe_busy = 0
        self.cocoa = 0
        self.events: list[tuple[int, str]] = []
        self.minute_rows: list[tuple] = []
        self.minute_clients = 0
        self.minute_bonus = 0
        self.income_clients = 0
        self.income_bonus = 0
        self.lost = 0
        self.served = 0
        self.stars = stars
        self.first_too_long: int | None = None
        self.max_lift_queue = 0
        self.happy_log: list[tuple[int, bool]] = []  # (t, bulle « Super piste ! ») à chaque dernière descente
        self.queue_wait_log: list[tuple[int, int]] = []  # (t, attente cumulée au téléski) à chaque départ servi
        self.obj_done: set[str] = set()      # objectifs réussis (chacun paie une seule fois)
        self.obj_log: list[tuple[int, str, int, int]] = []  # (t, id, prime, revenu clients des 2 dernières min)
        self.action_until = INTRO
        self.pending: str | None = None
        self.purchases: list[tuple[int, str, int]] = []
        self.unaffordable_since: int | None = None
        self.max_unaffordable = 0
        self.min_balance = self.balance
        self.min_net_worth = self.balance
        self.client_history: list[int] = []  # revenu clients par seconde

    # --- coûts -------------------------------------------------------------
    def cost_of(self, item: str) -> int:
        if item == "piste":
            return piste_cost(self.piste_len)
        if item.startswith("retrace:"):
            return piste_cost(int(item[8:]))
        if item.startswith("deco:"):
            return V["deco"][item[5:]]
        return V[f"{item}_cost"]

    def opened(self) -> bool:
        return "piste" in self.built and "lift" in self.built

    def available_items(self) -> list[str]:
        """Achats proposés au joueur à cet instant (règles de déblocage du GDD)."""
        items = []
        if "piste" not in self.built:
            items.append("piste")
        if "lift" not in self.built:
            items.append("lift")
        if self.opened():
            items += [b for b in ("rental", "cafe") if b not in self.built]
            items += list(f"deco:{d}" for d in V["deco"])
            for b in ("lift", "rental", "cafe"):
                if self.built.get(b) == 1:
                    items.append(f"{b}_up")
        return items

    def net_worth(self) -> int:
        """Solde + tout ce que le joueur récupérerait en démolissant tout (100 % du prix payé)."""
        return self.balance + sum(self.paid.values()) + sum(self.decor_prices)

    # --- argent ------------------------------------------------------------
    def credit_client(self, amount: int) -> None:
        self.balance += amount
        self.minute_clients += amount
        self.income_clients += amount
        self.second_clients += amount

    def credit_bonus(self, amount: int) -> None:
        self.balance += amount
        self.minute_bonus += amount
        self.income_bonus += amount

    # --- objectifs ---------------------------------------------------------
    def objective_done(self, oid: str) -> bool:
        return {
            "piste": "piste" in self.built,
            "open": self.opened(),
            "rental": "rental" in self.built,
            "cafe": "cafe" in self.built,
            "cocoa50": self.cocoa >= 50,
            "star1": self.stars >= 1,
            "lift_up": self.built.get("lift") == 2,
            "guests100": self.arrivals >= 100,
            "star2": self.stars >= 2,
            "star3": self.stars >= 3,
        }[oid]

    def tick_objectives(self) -> None:
        for oid, text, prime in OBJECTIVES:
            if oid in self.obj_done or not self.objective_done(oid):
                continue
            self.obj_done.add(oid)
            recent = sum(self.client_history[-120:])  # revenu clients des 2 dernières minutes
            self.credit_bonus(prime)
            self.obj_log.append((self.t, oid, prime, recent))
            self.events.append((self.t, f"objectif « {text} » réussi : prime +{fmt(prime)}"))

    # --- joueur ------------------------------------------------------------
    def apply(self, item: str) -> None:
        cost = self.cost_of(item)
        assert self.balance >= cost, (self.label, item, self.balance, cost)
        self.balance -= cost
        self.purchases.append((self.t, item, cost))
        if item.startswith("deco:"):
            self.decor += 1
            self.decor_prices.append(cost)
        elif item.startswith("retrace:"):
            self.piste_len = float(item[8:])
            self.built["piste"] = 1
            self.paid["piste"] = cost
            self.events.append((self.t, "RÉOUVERTURE de la station"))
        elif item.endswith("_up"):
            self.built[item[:-3]] = 2
            self.paid[item[:-3]] += cost
        else:
            self.built[item] = 1
            self.paid[item] = cost
            if self.opened() and item in ("piste", "lift"):
                self.events.append((self.t, "OUVERTURE de la station"))
        self.events.append((self.t, f"achat {label(item)} (-{fmt(cost)})"))

    def tick_player(self) -> None:
        if self.t < self.action_until:
            return
        if self.pending is not None:
            item, self.pending = self.pending, None
            self.apply(item)
        if not self.plan:
            return
        item = self.plan[0]
        if item.startswith("retrace:"):
            if not self.opened():
                return
            # Démolition de la piste : remboursement immédiat de 100 % du prix payé, station fermée.
            refund = round(self.paid.pop("piste") * V["demolish_refund"])
            del self.built["piste"]
            self.balance += refund
            self.events.append((self.t, f"démolition piste, remboursement +{fmt(refund)} (station fermée)"))
            # Si le solde ne suffit pas pour la nouvelle piste, le joueur démolit des décorations achetées
            # (remboursées à 100 %) : la valeur nette garantit qu'il peut toujours rouvrir.
            while self.balance < self.cost_of(item) and self.decor_prices:
                back = round(self.decor_prices.pop() * V["demolish_refund"])
                self.decor -= 1
                self.balance += back
                self.events.append((self.t, f"démolition d'une décoration, remboursement +{fmt(back)}"))
            self.plan.pop(0)
            self.pending = item
            self.action_until = self.t + ACTION_TIME["piste"]
            return
        if item not in self.available_items():
            return
        if self.balance >= self.cost_of(item):
            self.plan.pop(0)
            self.pending = item
            kind = "deco" if item.startswith("deco:") else item
            self.action_until = self.t + ACTION_TIME[kind]

    def track_blocking(self) -> None:
        """Durée max pendant laquelle aucun achat proposé n'est abordable."""
        items = self.available_items()
        affordable = any(self.balance >= self.cost_of(i) for i in items) or not items
        if affordable or self.pending is not None:
            if self.unaffordable_since is not None:
                self.max_unaffordable = max(self.max_unaffordable, self.t - self.unaffordable_since)
            self.unaffordable_since = None
        elif self.unaffordable_since is None:
            self.unaffordable_since = self.t

    # --- visiteurs ---------------------------------------------------------
    def satisfaction(self, v: Visitor) -> int:
        piste_bonus = half_up(10 * (self.piste_len - V["piste_len_min"])
                              / (V["piste_len_max"] - V["piste_len_min"]))
        piste_bonus = max(0, min(10, piste_bonus))
        malus = 0
        if v.wait > V["wait_free"]:
            malus = min(V["wait_malus_max"], (v.wait - V["wait_free"]) // V["wait_step"])
        sat = V["sat_base"] + piste_bonus + min(self.decor, V["deco_sat_max"]) - malus + v.sat_extra
        return max(0, min(100, sat))

    def depart(self, v: Visitor, sat: int, remove: bool = True) -> None:
        self.rep = max(0.0, min(100.0, self.rep + (sat - self.rep) * V["rep_alpha"]))
        if remove:
            self.visitors.remove(v)
        while self.stars < len(V["rep_stars"]) and self.rep >= V["rep_stars"][self.stars]:
            self.stars += 1
            if self.auto_gift:
                self.decor += V["gifts_per_star"]  # palier : décoration offerte (remboursée 0 € si démolie)
            self.events.append((self.t, f"palier de réputation {self.stars} étoile(s) + décoration offerte"))

    def tick_visitors(self) -> None:
        if not self.opened():
            return  # station fermée : aucun visiteur, donc aucun revenu (D11)
        rate = V["arrival_base"] + V["arrival_per_rep"] * self.rep
        self.arrival_acc += rate / 60.0
        while self.arrival_acc >= 1.0:
            self.arrival_acc -= 1.0
            if len(self.visitors) < V["sim_cap"]:
                self.arrivals += 1
                self.visitors.append(Visitor(needs_rental=(self.arrivals % 2 == 0)))

        # Téléski : une perche toutes les N secondes.
        if self.lift_clock > 0:
            self.lift_clock -= 1
        if self.lift_clock == 0 and self.lift_q:
            v = self.lift_q.pop(0)
            v.stage, v.timer = "lift", max(1, math.ceil(self.lift_len / V["lift_speed"] - EPS))
            self.lift_clock = V["lift_interval"][self.built["lift"]]
        # Location et café : un guichet chacun, temps de service fixe.
        self.rental_busy, self.cafe_busy = max(0, self.rental_busy - 1), max(0, self.cafe_busy - 1)
        if self.rental_busy == 0 and self.rental_q:
            v = self.rental_q.pop(0)
            v.stage, v.timer = "renting", V["rental_service"][self.built["rental"]]
            self.rental_busy = v.timer
        if self.cafe_busy == 0 and self.cafe_q:
            v = self.cafe_q.pop(0)
            v.stage, v.timer = "cafe", V["cafe_service"][self.built["cafe"]]
            self.cafe_busy = v.timer

        for v in list(self.visitors):
            if v.stage in ("lift_queue", "rental_queue", "cafe_queue"):
                if v.stage == "lift_queue":
                    v.wait += 1
                    if v.wait > V["wait_free"] and self.first_too_long is None:
                        self.first_too_long = self.t  # 1re bulle « Trop d'attente… »
                continue
            v.timer -= 1
            if v.timer > 0:
                continue
            if v.stage == "walk_in":
                if v.needs_rental and "rental" not in self.built:
                    # Comme VisitorRules : effet immédiat sur la réputation, puis 15 s de marche avec la bulle
                    # « Pas de skis à louer ! » (le visiteur compte encore dans les 40 simulés).
                    self.lost += 1
                    self.depart(v, V["sat_lost"], remove=False)
                    v.stage, v.timer = "leave_lost", V["walk_out"]
                elif v.needs_rental:
                    v.stage = "rental_queue"
                    self.rental_q.append(v)
                else:
                    self.go_lift(v, first=True)
            elif v.stage == "renting":
                self.credit_client(V["price_rental"])
                if self.built["rental"] == 2:
                    v.sat_extra += V["sat_up_bonus"]
                self.go_lift(v, first=True)
            elif v.stage == "lift":
                v.stage, v.timer = "descent", max(1, math.ceil(self.piste_len / V["ski_speed"] - EPS))
                if v.laps <= 1:  # dernière descente : bulle « Super piste ! » si satisfaction prévue >= seuil
                    self.happy_log.append((self.t, self.satisfaction(v) >= V["happy_bubble"]))
            elif v.stage == "descent":
                v.laps -= 1
                if v.laps > 0:
                    self.go_lift(v, first=False)
                elif "cafe" in self.built and len(self.cafe_q) < V["cafe_queue_skip"]:
                    v.stage = "cafe_queue"
                    self.cafe_q.append(v)
                else:
                    v.sat_extra += V["sat_no_cafe"]
                    v.stage, v.timer = "walk_out", V["walk_out"]
            elif v.stage == "cafe":
                self.credit_client(V["price_cafe"][self.built["cafe"]])
                self.cocoa += 1
                v.sat_extra += V["sat_cafe_ok"] + (V["sat_up_bonus"] if self.built["cafe"] == 2 else 0)
                v.stage, v.timer = "walk_out", V["walk_out"]
            elif v.stage == "walk_out":
                self.served += 1
                self.queue_wait_log.append((self.t, v.wait))
                self.depart(v, self.satisfaction(v))
            elif v.stage == "leave_lost":
                self.visitors.remove(v)

    def go_lift(self, v: Visitor, first: bool) -> None:
        if first:
            self.credit_client(V["price_pass"])  # forfait payé à la gare aval
        v.stage = "lift_queue"
        self.lift_q.append(v)

    # --- boucle ------------------------------------------------------------
    def run(self, minutes: int) -> "Sim":
        for self.t in range(1, minutes * 60 + 1):
            self.second_clients = 0
            self.tick_visitors()
            self.tick_player()
            self.client_history.append(self.second_clients)
            self.tick_objectives()
            self.track_blocking()
            self.max_lift_queue = max(self.max_lift_queue, len(self.lift_q))
            self.min_balance = min(self.min_balance, self.balance)
            self.min_net_worth = min(self.min_net_worth, self.net_worth())
            if self.t % 60 == 0:
                self.minute_rows.append((
                    self.t // 60, self.balance, self.minute_clients, self.minute_bonus, len(self.visitors),
                    min(len(self.visitors), V["visible_cap"]), len(self.lift_q), self.rep, self.lost,
                ))
                self.minute_clients = 0
                self.minute_bonus = 0
        if self.unaffordable_since is not None:
            self.max_unaffordable = max(self.max_unaffordable, self.t - self.unaffordable_since)
        return self

    def happy_share(self, t0: int, t1: int) -> tuple[float, int]:
        """Part des dernières descentes avec la bulle « Super piste ! » entre t0 et t1 (secondes)."""
        window = [h for t, h in self.happy_log if t0 < t <= t1]
        return (sum(window) / len(window) if window else 0.0), len(window)

    def mean_wait(self, t0: int, t1: int) -> float:
        window = [w for t, w in self.queue_wait_log if t0 < t <= t1]
        return sum(window) / len(window) if window else 0.0

    def rep_at(self, minute: int) -> float:
        return self.minute_rows[minute - 1][7]

    def time_of_event(self, prefix: str) -> int | None:
        return next((t for t, e in self.events if e.startswith(prefix)), None)

    def time_of(self, item: str) -> int | None:
        return next((t for t, i, _ in self.purchases if i == item), None)

    def max_structural_gap(self) -> int:
        """Plus longue attente entre deux achats structurants (hors décorations), départ compris."""
        times = [0] + [t for t, i, _ in self.purchases if not i.startswith("deco:")]
        return max(b - a for a, b in zip(times, times[1:])) if len(times) > 1 else 0

    def core_done(self) -> int | None:
        times = [self.time_of(i) for i in ("piste", "lift", "rental", "cafe")]
        return None if None in times else max(times)

    def bonus_share_at(self, minute: int) -> float:
        rows = self.minute_rows[:minute]
        clients = sum(r[2] for r in rows)
        bonus = sum(r[3] for r in rows)
        return bonus / (clients + bonus) if clients + bonus else 0.0

    def earned_at(self, minute: int) -> tuple[int, int]:
        rows = self.minute_rows[:minute]
        return sum(r[2] for r in rows), sum(r[3] for r in rows)


# ---------------------------------------------------------------------------
# Affichage
# ---------------------------------------------------------------------------
NAMES = {"piste": "piste", "lift": "téléski", "rental": "location", "cafe": "café",
         "lift_up": "téléski niv. 2", "rental_up": "location niv. 2", "cafe_up": "café niv. 2"}


def label(item: str) -> str:
    if item.startswith("deco:"):
        return item[5:]
    if item.startswith("retrace:"):
        return f"piste retracée ({item[8:]} m)"
    return NAMES[item]


def mmss(seconds: int | None) -> str:
    if seconds is None:
        return "  jamais"
    return f"{seconds // 60:2d} min {seconds % 60:02d} s"


def print_minutes(sim: Sim) -> None:
    print(f"\n=== {sim.label} : minute par minute ===")
    print(f"{'min':>3} {'solde':>11} {'clients/min':>12} {'primes/min':>11} {'visiteurs':>9} {'affichés':>8} "
          f"{'file':>4} {'réput.':>6} {'repartis':>8}")
    for m, bal, cli, bon, pres, vis, q, rep, lost in sim.minute_rows:
        print(f"{m:>3} {fmt(bal):>11} {fmt(cli):>12} {fmt(bon):>11} {pres:>9} {vis:>8} {q:>4} {rep:>6.1f} {lost:>8}")
    print("Événements :")
    for t, text in sim.events:
        print(f"  {mmss(t)}  {text}")


def summary(sim: Sim) -> str:
    first = sim.purchases[0][0] if sim.purchases else None
    cli, bon = sim.earned_at(10)
    return (f"{sim.label:<36} 1er achat {mmss(first)} | ouverture {mmss(sim.time_of('lift'))} | "
            f"4 éléments {mmss(sim.core_done())} | solde min {fmt(sim.min_balance):>9} | "
            f"attente max structurante {mmss(sim.max_structural_gap())} | "
            f"rien d'abordable max {mmss(sim.max_unaffordable)} | gagné en 10 min : clients {fmt(cli)}, "
            f"primes {fmt(bon)}")


class patched:
    """Change temporairement des valeurs de V (variantes de sensibilité), puis les remet."""

    def __init__(self, **values):
        self.values, self.saved = values, {}

    def __enter__(self):
        for k, v in self.values.items():
            self.saved[k], V[k] = V[k], v

    def __exit__(self, *exc):
        V.update(self.saved)


# Mesures Studio du jalon 5 (docs/reports/point-jalon5-2026-12-06.md, TechnicalArchitecture §8 quinquies) :
# réputation 40, état vidé, 600 pas, piste ≈ 315,8 m et téléski ≈ 290 m, aucune décoration posée.
STUDIO_CASES = [
    ("sans location ni café", {"piste": 1, "lift": 1}, 0, 8500, 42.50, 0),
    ("location + café niv. 1", {"piste": 1, "lift": 1, "rental": 1, "cafe": 1}, 0, 27500, 61.33, 1),
    ("tout au niv. 2 (1 étoile)", {"piste": 1, "lift": 2, "rental": 2, "cafe": 2}, 1, 29150, 67.62, 1),
]


def studio_replay() -> list[tuple[str, bool]]:
    res = []
    for name, built, stars, cents, rep, gained in STUDIO_CASES:
        s = Sim([], label=name, built=built, rep=40.0, stars=stars, auto_gift=False).run(10)
        ok = s.income_clients == cents and abs(s.rep - rep) < 0.005 and s.stars - stars == gained
        res.append((f"Miroir du serveur, mesure Studio « {name} » : {fmt(s.income_clients)} (Studio {fmt(cents)}), "
                    f"réputation {s.rep:.2f} (Studio {rep:.2f}), étoiles gagnées {s.stars - stars}", ok))
    return res


# ---------------------------------------------------------------------------
# Scénarios
# ---------------------------------------------------------------------------
PLAN_TUTO = ["piste", "lift", "rental", "cafe", "deco:sapin", "deco:banc", "deco:sapin", "lift_up",
             "deco:lampadaire", "deco:sapin", "deco:banc", "cafe_up", "rental_up", "deco:lampadaire"]
PLAN_CAFE_FIRST = ["piste", "lift", "cafe", "rental", "deco:sapin", "deco:banc", "deco:sapin", "lift_up",
                   "cafe_up", "rental_up"]
PLAN_DECO_SPENDER = ["piste", "lift"] + ["deco:lampadaire"] * 4 + ["deco:banc"] * 4 + \
    ["rental", "cafe", "lift_up", "cafe_up", "rental_up"]
PLAN_PASSIVE = ["piste", "lift"]
# Le joueur n'améliore jamais le téléski : la file doit se voir, la 1re étoile rester atteignable.
PLAN_NO_LIFT_UP = [i for i in PLAN_TUTO if i != "lift_up"]
# Ruée sur les décorations : 10 sapins dès l'ouverture. Avec un objectif « 10 décorations » à 50 €, cette
# ouverture battait le parcours conseillé (plus rapide ET plus rentable) : l'objectif a été remplacé par
# « Sers 50 chocolats chauds », limité par le flux de clients. Le contrôle plus bas garde ce cas sous surveillance.
PLAN_DECO_RUSH = ["piste", "lift"] + ["deco:sapin"] * 10 + ["rental", "cafe", "lift_up", "cafe_up", "rental_up"]
# Retraçage : à l'ouverture, le joueur dépense tout en décorations, puis démolit sa piste de 150 m
# pour la retracer à 400 m (le cas le plus cher) : il doit toujours pouvoir rouvrir.
PLAN_RETRACE = ["piste", "lift"] + ["deco:sapin"] * 6 + ["retrace:400", "rental", "cafe"]


def checks(main: Sim, ext: Sim, others: list[Sim], passive: Sim, retrace: Sim) -> list[tuple[str, bool]]:
    res = []
    first = main.purchases[0][0]
    res.append((f"Premier achat < 1 min (parcours conseillé : {mmss(first)})", first < 60))
    done = main.core_done()
    res.append((f"Parcours conseillé : piste + téléski + location + café entre 7 et 10 min ({mmss(done)})",
                done is not None and 7 * 60 <= done <= 10 * 60))
    gap = ext.max_structural_gap()
    res.append((f"Parcours conseillé (40 min) : au plus 4 min entre deux achats structurants ({mmss(gap)})",
                gap <= 240))
    for s in others:
        d = s.core_done()
        # Dépensier : 14 min (13 avant D11). Sans aide continue, le joueur qui dépense tout en décorations
        # avant la location vit plus longtemps avec la moitié des clients ; il n'est jamais bloqué.
        limit = 14 if s.label.startswith("Dépensier") else 12
        res.append((f"[{s.label}] 4 éléments en {limit} min au plus ({mmss(d)})",
                    d is not None and d <= limit * 60))
    for s in [main, passive, retrace] + others:
        res.append((f"[{s.label}] solde jamais négatif (min {fmt(s.min_balance)})", s.min_balance >= 0))
        res.append((f"[{s.label}] jamais plus de 3 min sans achat abordable ({mmss(s.max_unaffordable)})",
                    s.max_unaffordable <= 180))
        need = piste_cost(V["piste_len_max"]) + V["lift_cost"]
        res.append((f"[{s.label}] valeur nette (solde + remboursements) >= piste max + téléski "
                    f"(min {fmt(s.min_net_worth)} >= {fmt(need)})", s.min_net_worth >= need))
    last = passive.minute_rows[9][2]
    res.append((f"[{passive.label}] sans aucune aide, les clients rapportent encore à 10 min "
                f"({fmt(last)}/min >= 5,00 €)", last >= eur(5)))
    res.append((f"[{retrace.label}] la station rouvre après le retraçage ({mmss(retrace.time_of('retrace:400'))})",
                retrace.time_of("retrace:400") is not None))
    res.append((f"Solde de départ couvre piste max + téléski "
                f"({fmt(piste_cost(V['piste_len_max']))} + {fmt(V['lift_cost'])} <= {fmt(V['start_balance'])})",
                piste_cost(V["piste_len_max"]) + V["lift_cost"] <= V["start_balance"]))
    # D11 : bonus minoritaires.
    for m in (10, 15, 20, 25, 40):
        share = ext.bonus_share_at(m)
        res.append((f"D11 : primes minoritaires dans les revenus à {m} min ({share:.0%} < 40 %)", share < 0.40))
    # D11 : chaque prime ≈ quelques minutes de revenu clients (de 1 à 3,5 min du revenu des 2 dernières minutes).
    for t, oid, prime, recent in ext.obj_log:
        if oid in ("piste", "open"):
            continue  # avant l'ouverture il n'y a pas encore de revenu de référence
        per_min = recent / 2
        ratio = prime / per_min if per_min else float("inf")
        res.append((f"Prime « {oid} » à {mmss(t)} : {fmt(prime)} = {ratio:.1f} min de revenu clients "
                    f"({fmt(round(per_min))}/min) — entre 1 et 3,5 min", 1.0 <= ratio <= 3.5))
    sims = [main, passive, retrace] + others
    res.append(("D11 : aucune source continue sans clients (pas d'aide de la commune ; 1re minute, station "
                "fermée : 0 € de clients dans tous les scénarios ; gains hors ligne = 0)",
                not any("commune" in k for k in V) and V["offline_rate"] == 0
                and all(s.minute_rows[0][2] == 0 for s in sims)))
    rush = next(s for s in others if s.label.startswith("Ruée"))
    rush_ext = Sim(PLAN_DECO_RUSH).run(25)
    adv_ext = Sim(PLAN_TUTO).run(25)
    faster = rush.core_done() is not None and rush.core_done() < main.core_done()
    richer = rush_ext.earned_at(25)[0] > adv_ext.earned_at(25)[0]
    res.append((f"Pas d'ouverture dominante : la ruée sur les décorations n'est pas à la fois plus rapide "
                f"({mmss(rush.core_done())} contre {mmss(main.core_done())}) et plus rentable à 25 min "
                f"(clients {fmt(rush_ext.earned_at(25)[0])} contre {fmt(adv_ext.earned_at(25)[0])})",
                not (faster and richer)))
    res.append((f"Chocolats servis en 10 min, parcours conseillé : {main.cocoa} (statistique)", True))
    peak = max(r[4] for s in [main, passive, retrace] + others for r in s.minute_rows)
    res.append((f"Visiteurs simulés <= {V['sim_cap']} (pic {peak}) ; affichés <= {V['visible_cap']}",
                peak <= V["sim_cap"]))
    return res


def jalon5_checks(ext: Sim, nolift: Sim) -> list[tuple[str, bool]]:
    """Valeurs provisoires du jalon 5 et « problème lisible » du téléski niv. 1 (GDD §4 et §5)."""
    res = studio_replay()
    star1, up = ext.time_of_event("palier de réputation 1"), ext.time_of("lift_up")
    res.append((f"Téléski niv. 1 (3,3 skieurs/min) : la file apparaît avant l'amélioration "
                f"(file max {nolift.max_lift_queue} sans amélioration, 1re bulle « Trop d'attente… » "
                f"{mmss(ext.first_too_long)}, amélioration {mmss(up)})",
                ext.first_too_long is not None and nolift.max_lift_queue >= 10 and up is not None))
    first_star_nolift = nolift.time_of_event("palier de réputation 1")
    res.append((f"Sans amélioration, la 1re étoile reste atteignable ({mmss(first_star_nolift)}) et la réputation "
                f"se stabilise sans s'effondrer (40 min : {nolift.rep_at(40):.1f} >= 50)",
                first_star_nolift is not None and nolift.rep_at(40) >= 50))
    res.append((f"Amélioration du téléski au plus 3 min après l'objectif affiché (1 étoile {mmss(star1)}, "
                f"amélioration {mmss(up)})", star1 is not None and up is not None and up - star1 <= 180))
    first_happy = next((t for t, h in ext.happy_log if h), None)
    early = ext.happy_share(0, 300)[0]
    res.append((f"Bulle « Super piste ! » (seuil {V['happy_bubble']}) : méritée, absente des 5 premières minutes "
                f"({early:.0%}), 1re apparition dans les 10 min ({mmss(first_happy)})",
                early == 0 and first_happy is not None and first_happy <= 600))
    late = nolift.happy_share(900, 1500)[0]
    res.append((f"Bulle « Super piste ! » : disparaît quand la file s'allonge (sans amélioration, 15-25 min : "
                f"{late:.0%})", late <= 0.1))
    return res


def compare_models() -> None:
    print("\n=== Ancien modèle (téléski = piste = 250 m) contre greybox de référence (piste 315,8 m, téléski 290 m) ===")
    for name, pl, ll in (("ancien 250/250", OLD_PISTE, OLD_LIFT), ("référence 316/290", REF_PISTE, REF_LIFT)):
        s = Sim(PLAN_TUTO, piste_len=pl, lift_len=ll).run(25)
        cli, bon = s.earned_at(10)
        print(f"  {name:<18} piste {fmt(piste_cost(pl))} | location {mmss(s.time_of('rental'))} | 4 éléments "
              f"{mmss(s.core_done())} | 1 étoile {mmss(s.time_of_event('palier de réputation 1'))} | "
              f"téléski niv. 2 {mmss(s.time_of('lift_up'))} | 1re « Trop d'attente » {mmss(s.first_too_long)} | "
              f"10 min : clients {fmt(cli)} + primes {fmt(bon)} | 25 min : clients {fmt(s.earned_at(25)[0])}")


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    print("Prototype D3 — simulation des premières minutes, règles D11 (valeurs : docs/GDD.md section 6)")
    print(f"Départ {fmt(V['start_balance'])} | aucune aide continue | forfait {fmt(V['price_pass'])} | "
          f"location {fmt(V['price_rental'])} | chocolat {fmt(V['price_cafe'][1])} | piste {REF_PISTE} m "
          f"= {fmt(piste_cost(REF_PISTE))} | téléski {REF_LIFT} m | téléski {fmt(V['lift_cost'])} | location {fmt(V['rental_cost'])} | "
          f"café {fmt(V['cafe_cost'])}")

    tuto = Sim(PLAN_TUTO, label="Parcours conseillé (tutoriel)").run(10)
    # Les autres scénarios tournent 16 min pour mesurer l'heure du 4e élément s'il dépasse 10 min.
    others = [
        Sim(PLAN_CAFE_FIRST, label="Café avant location").run(16),
        Sim(PLAN_DECO_SPENDER, label="Dépensier (8 décos d'abord)").run(16),
        Sim(PLAN_DECO_RUSH, label="Ruée (10 sapins d'abord)").run(16),
        Sim(PLAN_TUTO, piste_len=150, label="Conseillé, piste 150 m").run(16),
        Sim(PLAN_TUTO, piste_len=400, label="Conseillé, piste 400 m").run(16),
    ]
    passive = Sim(PLAN_PASSIVE, label="Passif (ouvre puis n'achète rien)").run(16)
    retrace = Sim(PLAN_RETRACE, piste_len=150, label="Retraçage 150 -> 400 m à sec").run(16)

    print_minutes(tuto)
    print("\n=== Comparaison des scénarios ===")
    for s in [tuto, passive, retrace] + others:
        print(summary(s))
    print(f"\nRetraçage : événements")
    for t, text in retrace.events:
        print(f"  {mmss(t)}  {text}")

    ext = Sim(PLAN_TUTO, label="Parcours conseillé prolongé").run(40)
    print("\n=== Au-delà de 10 min (parcours conseillé prolongé à 40 min) ===")
    for t, text in ext.events:
        if t > 600:
            print(f"  {mmss(t)}  {text}")
    for m in (10, 15, 20, 25, 40):
        row = ext.minute_rows[m - 1]
        cli, bon = ext.earned_at(m)
        print(f"  minute {m:2d} : solde {fmt(row[1]):>10}, clients {fmt(row[2]):>9}/min, file {row[6]:>2}, "
              f"réputation {row[7]:.1f} | cumul clients {fmt(cli)}, primes {fmt(bon)} "
              f"(part des primes {ext.bonus_share_at(m):.0%})")

    nolift = Sim(PLAN_NO_LIFT_UP, label="Sans amélioration du téléski").run(40)
    print("\n=== Sans amélioration du téléski (minute:file/réputation) ===")
    print("  " + " ".join(f"{r[0]}:{r[6]}/{r[7]:.0f}" for r in nolift.minute_rows))
    compare_models()

    print("\n=== Contrôles ===")
    ok_all = True
    for text, ok in checks(tuto, ext, others, passive, retrace) + jalon5_checks(ext, nolift):
        ok_all &= ok
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {text}")
    print("\nRésultat :", "tous les contrôles passent" if ok_all else "au moins un contrôle échoue")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
