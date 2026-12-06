"""Simulation des 10 premières minutes du prototype D3 (Mountain Empire Tycoon).

Propriétaire : game-economy-designer. Référence : docs/GDD.md (sections 5 et 6).
Usage (depuis n'importe quel dossier) : py -I tools/validation/economy_d3_sim.py
Python 3 standard, sans dépendance externe. Résultat déterministe (aucun tirage aléatoire).

Modèle (identique aux règles du GDD) :
- pas de temps de 1 s ; aide de la commune versée en continu (partie entière, reste reporté) ;
- visiteurs simulés un par un (au plus sim_cap = 40 présents ; 15 au plus sont affichés en jeu) ;
- cycle : arrivée -> location (1 visiteur sur 2 n'a pas de matériel) -> forfait payé à la gare
  -> file du téléski -> montée -> descente (laps = 2 fois) -> café -> départ ;
- simplification : le téléski a la même longueur que la piste ; aucun déplacement du joueur
  n'est compté en dehors des temps d'action (ACTION_TIME) ;
- sans location, un visiteur sans matériel repart déçu ; sans café, satisfaction réduite ;
- réputation = moyenne glissante des satisfactions au départ ; elle fixe le flux d'arrivées ;
- le joueur suit un plan d'achats ; chaque action prend un temps de réalisation (placement).
Les valeurs ci-dessous sont la proposition pour src/shared/Config/Economy (report par le Lead Luau).
"""

from __future__ import annotations

import math
import sys

# ---------------------------------------------------------------------------
# Valeurs proposées (GDD, section 6). Montants en euros entiers.
# ---------------------------------------------------------------------------
V = {
    "start_balance": 1000,
    "commune_per_min": 10,          # aide de la commune : jamais nulle (anti-blocage)
    "piste_base": 200,              # coût piste = base + par_metre x longueur (275 à 400 €)
    "piste_per_m": 0.5,
    "piste_len_min": 150, "piste_len_max": 400,
    "lift_cost": 500,               # téléski niveau 1 (prix fixe, longueur 150 à 350 m)
    "lift_speed": 4.0,              # m/s (accéléré par rapport au réel)
    "lift_interval": {1: 9, 2: 5},  # secondes entre deux perches
    "lift_up_cost": 600,            # téléski niveau 2
    "rental_cost": 300, "rental_up_cost": 450,
    "rental_service": {1: 10, 2: 6},
    "cafe_cost": 450, "cafe_up_cost": 400,
    "cafe_service": {1: 8, 2: 5},
    "price_pass": 25, "price_rental": 15,
    "price_cafe": {1: 8, 2: 12},
    "deco": {"sapin": 15, "banc": 25, "lampadaire": 40},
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
    "rep_stars": (50, 65, 80),      # paliers de réputation (récompense, jamais une porte)
}

ACTION_TIME = {  # secondes de jeu pour réaliser l'action une fois décidée
    "piste": 40, "lift": 40, "rental": 15, "cafe": 15,
    "lift_up": 5, "rental_up": 5, "cafe_up": 5, "deco": 5,
}
INTRO = 10  # arrivée + première consigne avant de pouvoir agir


def piste_cost(length: int) -> int:
    return math.ceil(V["piste_base"] + V["piste_per_m"] * length)


# ---------------------------------------------------------------------------
# Simulation
# ---------------------------------------------------------------------------
class Visitor:
    __slots__ = ("stage", "timer", "needs_rental", "laps", "wait", "sat_extra", "served_cafe")

    def __init__(self, needs_rental: bool):
        self.stage = "walk_in"
        self.timer = V["walk_in"]
        self.needs_rental = needs_rental
        self.laps = V["laps"]
        self.wait = 0
        self.sat_extra = 0
        self.served_cafe = False


class Sim:
    def __init__(self, plan: list[tuple], piste_len: int = 250, label: str = ""):
        self.label = label
        self.plan = list(plan)
        self.piste_len = piste_len
        self.t = 0
        self.balance = V["start_balance"]
        self.carry = 0.0
        self.built: dict[str, int] = {}
        self.decor = 0
        self.rep = V["rep_start"]
        self.visitors: list[Visitor] = []
        self.arrival_acc = 0.0
        self.arrivals = 0
        self.lift_q: list[Visitor] = []
        self.lift_clock = 0
        self.rental_q: list[Visitor] = []
        self.rental_busy = 0
        self.cafe_q: list[Visitor] = []
        self.cafe_busy = 0
        self.events: list[tuple[int, str]] = []
        self.minute_rows: list[tuple] = []
        self.minute_income = 0
        self.lost = 0
        self.served = 0
        self.stars = 0
        self.action_until = INTRO
        self.pending: tuple | None = None
        self.purchases: list[tuple[int, str, int]] = []
        self.unaffordable_since: int | None = None
        self.max_unaffordable = 0
        self.min_balance = self.balance

    # --- coûts -------------------------------------------------------------
    def cost_of(self, item: str) -> int:
        if item == "piste":
            return piste_cost(self.piste_len)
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

    # --- argent ------------------------------------------------------------
    def credit(self, amount: int) -> None:
        self.balance += amount
        self.minute_income += amount

    def tick_commune(self) -> None:
        exact = V["commune_per_min"] / 60.0 + self.carry
        gained = math.floor(exact)
        self.carry = exact - gained
        if gained:
            self.credit(gained)

    # --- joueur ------------------------------------------------------------
    def tick_player(self) -> None:
        if self.t < self.action_until:
            return
        if self.pending is not None:
            item = self.pending
            self.pending = None
            cost = self.cost_of(item)
            assert self.balance >= cost
            self.balance -= cost
            self.purchases.append((self.t, item, cost))
            if item.startswith("deco:"):
                self.decor += 1
            elif item.endswith("_up"):
                self.built[item[:-3]] = 2
            else:
                self.built[item] = 1
                if self.opened() and item in ("piste", "lift"):
                    self.events.append((self.t, "OUVERTURE de la station"))
            self.events.append((self.t, f"achat {label(item)} (-{cost} €)"))
        if not self.plan:
            return
        item = self.plan[0]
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
        if affordable:
            if self.unaffordable_since is not None:
                self.max_unaffordable = max(self.max_unaffordable, self.t - self.unaffordable_since)
            self.unaffordable_since = None
        elif self.unaffordable_since is None:
            self.unaffordable_since = self.t

    # --- visiteurs ---------------------------------------------------------
    def satisfaction(self, v: Visitor) -> int:
        piste_bonus = round(10 * (self.piste_len - V["piste_len_min"])
                            / (V["piste_len_max"] - V["piste_len_min"]))
        malus = 0
        if v.wait > V["wait_free"]:
            malus = min(V["wait_malus_max"], (v.wait - V["wait_free"]) // V["wait_step"])
        sat = V["sat_base"] + piste_bonus + min(self.decor, V["deco_sat_max"]) - malus + v.sat_extra
        return max(0, min(100, sat))

    def depart(self, v: Visitor, sat: int) -> None:
        self.rep += (sat - self.rep) * V["rep_alpha"]
        self.visitors.remove(v)
        while self.stars < len(V["rep_stars"]) and self.rep >= V["rep_stars"][self.stars]:
            self.stars += 1
            self.decor += 1  # palier : une décoration offerte
            self.events.append((self.t, f"palier de réputation {self.stars} étoile(s) + décoration offerte"))

    def tick_visitors(self) -> None:
        if not self.opened():
            return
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
            v.stage, v.timer = "lift", math.ceil(self.piste_len / V["lift_speed"])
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
                continue
            v.timer -= 1
            if v.timer > 0:
                continue
            if v.stage == "walk_in":
                if v.needs_rental and "rental" not in self.built:
                    self.lost += 1
                    self.depart(v, V["sat_lost"])
                elif v.needs_rental:
                    v.stage = "rental_queue"
                    self.rental_q.append(v)
                else:
                    self.go_lift(v, first=True)
            elif v.stage == "renting":
                self.credit(V["price_rental"])
                if self.built["rental"] == 2:
                    v.sat_extra += V["sat_up_bonus"]
                self.go_lift(v, first=True)
            elif v.stage == "lift":
                v.stage, v.timer = "descent", math.ceil(self.piste_len / V["ski_speed"])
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
                self.credit(V["price_cafe"][self.built["cafe"]])
                v.sat_extra += V["sat_cafe_ok"] + (V["sat_up_bonus"] if self.built["cafe"] == 2 else 0)
                v.stage, v.timer = "walk_out", V["walk_out"]
            elif v.stage == "walk_out":
                self.served += 1
                self.depart(v, self.satisfaction(v))

    def go_lift(self, v: Visitor, first: bool) -> None:
        if first:
            self.credit(V["price_pass"])  # forfait payé à la gare aval
        v.stage = "lift_queue"
        self.lift_q.append(v)

    # --- boucle ------------------------------------------------------------
    def run(self, minutes: int) -> "Sim":
        for self.t in range(1, minutes * 60 + 1):
            self.tick_commune()
            self.tick_visitors()
            self.tick_player()
            self.track_blocking()
            self.min_balance = min(self.min_balance, self.balance)
            if self.t % 60 == 0:
                self.minute_rows.append((
                    self.t // 60, self.balance, self.minute_income, len(self.visitors),
                    min(len(self.visitors), V["visible_cap"]), len(self.lift_q), self.rep, self.lost,
                ))
                self.minute_income = 0
        if self.unaffordable_since is not None:
            self.max_unaffordable = max(self.max_unaffordable, self.t - self.unaffordable_since)
        return self

    def time_of(self, item: str) -> int | None:
        return next((t for t, i, _ in self.purchases if i == item), None)

    def max_structural_gap(self) -> int:
        """Plus longue attente entre deux achats structurants (hors décorations), départ compris."""
        times = [0] + [t for t, i, _ in self.purchases if not i.startswith("deco:")]
        return max(b - a for a, b in zip(times, times[1:])) if len(times) > 1 else 0

    def core_done(self) -> int | None:
        times = [self.time_of(i) for i in ("piste", "lift", "rental", "cafe")]
        return None if None in times else max(times)


# ---------------------------------------------------------------------------
# Affichage
# ---------------------------------------------------------------------------
NAMES = {"piste": "piste", "lift": "téléski", "rental": "location", "cafe": "café",
         "lift_up": "téléski niv. 2", "rental_up": "location niv. 2", "cafe_up": "café niv. 2"}


def label(item: str) -> str:
    return item[5:] if item.startswith("deco:") else NAMES[item]


def mmss(seconds: int | None) -> str:
    if seconds is None:
        return "  jamais"
    return f"{seconds // 60:2d} min {seconds % 60:02d} s"


def print_minutes(sim: Sim) -> None:
    print(f"\n=== {sim.label} : solde minute par minute ===")
    print(f"{'min':>3} {'solde':>8} {'gagné/min':>10} {'visiteurs':>9} {'affichés':>8} "
          f"{'file téléski':>12} {'réput.':>6} {'repartis':>8}")
    for m, bal, inc, pres, vis, q, rep, lost in sim.minute_rows:
        print(f"{m:>3} {bal:>6} € {inc:>8} € {pres:>9} {vis:>8} {q:>12} {rep:>6.1f} {lost:>8}")
    print("Événements :")
    for t, text in sim.events:
        print(f"  {mmss(t)}  {text}")


def summary(sim: Sim) -> str:
    first = sim.purchases[0][0] if sim.purchases else None
    return (f"{sim.label:<34} 1er achat {mmss(first)} | ouverture {mmss(sim.time_of('lift'))} | "
            f"4 éléments {mmss(sim.core_done())} | solde min {sim.min_balance:>4} € | "
            f"attente max entre 2 achats structurants {mmss(sim.max_structural_gap())} | "
            f"rien d'abordable max {mmss(sim.max_unaffordable)} | solde à 10 min {sim.minute_rows[9][1]:>5} €")


# ---------------------------------------------------------------------------
# Scénarios
# ---------------------------------------------------------------------------
PLAN_TUTO = ["piste", "lift", "rental", "cafe", "deco:sapin", "deco:banc", "lift_up",
             "cafe_up", "rental_up", "deco:lampadaire", "deco:sapin"]
PLAN_CAFE_FIRST = ["piste", "lift", "cafe", "rental", "deco:sapin", "lift_up", "cafe_up", "rental_up"]
PLAN_DECO_SPENDER = ["piste", "lift"] + ["deco:lampadaire"] * 4 + ["deco:banc"] * 4 + \
    ["rental", "cafe", "lift_up", "cafe_up", "rental_up"]
PLAN_PASSIVE = ["piste", "lift"]


def checks(main: Sim, ext: Sim, others: list[Sim], passive: Sim) -> list[tuple[str, bool]]:
    res = []
    first = main.purchases[0][0]
    res.append((f"Premier achat < 1 min (parcours conseillé : {mmss(first)})", first < 60))
    done = main.core_done()
    res.append((f"Parcours conseillé : piste + téléski + location + café entre 7 et 10 min ({mmss(done)})",
                done is not None and 7 * 60 <= done <= 10 * 60))
    gap = ext.max_structural_gap()
    res.append((f"Parcours conseillé (25 min) : au plus 4 min entre deux achats structurants ({mmss(gap)})",
                gap <= 240))
    for s in others:
        d = s.core_done()
        limit = 13 if s.label.startswith("Dépensier") else 12
        res.append((f"[{s.label}] 4 éléments en {limit} min au plus ({mmss(d)})",
                    d is not None and d <= limit * 60))
    for s in [main, passive] + others:
        res.append((f"[{s.label}] solde jamais négatif (min {s.min_balance} €)", s.min_balance >= 0))
        res.append((f"[{s.label}] jamais plus de 3 min sans achat abordable ({mmss(s.max_unaffordable)})",
                    s.max_unaffordable <= 180))
    last = passive.minute_rows[9][2]
    res.append((f"[{passive.label}] la station continue de rapporter à 10 min ({last} €/min >= 40)", last >= 40))
    res.append((f"Solde de départ couvre piste max + téléski "
                f"({piste_cost(V['piste_len_max'])} + {V['lift_cost']} <= {V['start_balance']})",
                piste_cost(V["piste_len_max"]) + V["lift_cost"] <= V["start_balance"]))
    peak = max(r[3] for s in [main, passive] + others for r in s.minute_rows)
    res.append((f"Visiteurs simulés <= {V['sim_cap']} (pic {peak}) ; affichés <= {V['visible_cap']}",
                peak <= V["sim_cap"]))
    return res


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    print("Prototype D3 — simulation des 10 premières minutes (valeurs : docs/GDD.md section 6)")
    print(f"Départ {V['start_balance']} € | aide commune {V['commune_per_min']} €/min | forfait "
          f"{V['price_pass']} € | location {V['price_rental']} € | café {V['price_cafe'][1]} € | piste 250 m "
          f"= {piste_cost(250)} € | téléski {V['lift_cost']} € | location {V['rental_cost']} € | "
          f"café {V['cafe_cost']} €")

    tuto = Sim(PLAN_TUTO, label="Parcours conseillé (tutoriel)").run(10)
    # Les autres scénarios tournent 13 min pour mesurer l'heure du 4e élément s'il dépasse 10 min.
    others = [
        Sim(PLAN_CAFE_FIRST, label="Café avant location").run(13),
        Sim(PLAN_DECO_SPENDER, label="Dépensier (8 décos d'abord)").run(13),
        Sim(PLAN_TUTO, piste_len=150, label="Conseillé, piste 150 m").run(13),
        Sim(PLAN_TUTO, piste_len=400, label="Conseillé, piste 400 m").run(13),
    ]
    passive = Sim(PLAN_PASSIVE, label="Passif (ouvre puis n'achète rien)").run(13)

    print_minutes(tuto)
    print("\n=== Comparaison des scénarios (solde relevé à 10 min) ===")
    for s in [tuto, passive] + others:
        print(summary(s))

    ext = Sim(PLAN_TUTO, label="Parcours conseillé prolongé").run(25)
    print("\n=== Au-delà de 10 min (parcours conseillé prolongé à 25 min) ===")
    for t, text in ext.events:
        if t > 600:
            print(f"  {mmss(t)}  {text}")
    for m in (10, 15, 20, 25):
        row = ext.minute_rows[m - 1]
        print(f"  minute {m:2d} : solde {row[1]:>5} €, gagné {row[2]:>4} €/min, file téléski {row[5]:>2}, "
              f"réputation {row[6]:.1f}")

    print("\n=== Contrôles ===")
    ok_all = True
    for text, ok in checks(tuto, ext, others, passive):
        ok_all &= ok
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {text}")
    print("\nRésultat :", "tous les contrôles passent" if ok_all else "au moins un contrôle échoue")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
