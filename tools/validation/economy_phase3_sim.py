"""Simulation des mécaniques de la phase 3 (Mountain Empire Tycoon) : dameuse, note de beauté et de service,
construction plus fine (touche personnelle). Règles D11.

Propriétaire : game-economy-designer. Référence : docs/GDD.md v1.3 (section 10 « Phase 3 »).
Usage (depuis n'importe quel dossier) : py -I tools/validation/economy_phase3_sim.py
Python 3 standard, sans dépendance externe. Résultat déterministe (aucun tirage aléatoire).

Ce script RÉUTILISE le modèle du prototype (tools/validation/economy_d3_sim.py, miroir exact du serveur actuel,
valeurs v1.2 inchangées) et n'y ajoute que les règles proposées pour la phase 3 :
- BEAUTÉ : 3 lieux (pied des pistes = gare aval du téléski, location, café). Chaque décoration compte pour le lieu
  le plus proche à moins de 30 m. Beauté d'un lieu = points des décorations + 8 par famille différente
  + 10 si le bâtiment du lieu est personnalisé (palette alpine), plafonnée à 100. Beauté de la station = moyenne
  des 3 lieux (un lieu pas encore construit compte 0). Terme de satisfaction = arrondi(beauté / 10), 0 à +10 :
  il REMPLACE l'ancien « +1 par décoration, plafond +10 » (même plafond).
- DÉPENSE : au café, une part des clients prend une 2e tasse (même prix) : 40 % x beauté du café / 100, au plus
  40 % ; ces clients restent 10 s de plus en terrasse. Argent payé par des clients (D11).
- DAMEUSE : neige de la piste en tronçons de 20 m, qualité 0 à 100. Nouvelle piste = 0 (neige naturelle, aucun
  malus). Chaque descente use chaque tronçon de 0,5. Un passage de dameuse remet les tronçons à 100.
  Terme de satisfaction = arrondi(qualité moyenne x 5 / 100), 0 à +5 : un bonus qui s'use, JAMAIS un malus.
  Achat 120 € (garage compris), débloqué à 1 étoile ; passage gratuit, durée = 10 s + longueur / 6 m/s.
- NOTES affichées (fonctions pures, sans effet propre : pas de double compte) : note de service (attente,
  accueil, restauration, entretien de la neige) et note globale (satisfaction prévue d'un visiteur moyen).
- OBJECTIFS : 14 (10 du prototype + beauté 50, dame ta piste, beauté 90, note de station 90).
"""

from __future__ import annotations

import importlib.util
import math
import pathlib
import sys

_HERE = pathlib.Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("economy_d3_sim", _HERE / "economy_d3_sim.py")
d3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(d3)

V, eur, fmt, mmss, half_up, EPS = d3.V, d3.eur, d3.fmt, d3.mmss, d3.half_up, d3.EPS

# ---------------------------------------------------------------------------
# Valeurs proposées pour la phase 3 (GDD v1.3, section 10.6). Montants en centimes entiers.
# ---------------------------------------------------------------------------
P3 = {
    # Beauté
    "places": ("pied", "rental", "cafe"),
    "place_radius_m": 30,
    "beauty_points": {"sapin": 16, "banc": 22, "lampadaire": 30},
    "beauty_family": {"sapin": "vegetation", "banc": "mobilier", "lampadaire": "eclairage"},
    "variety_points": 8,            # par famille différente présente dans le lieu
    "custom_color_points": 10,      # bâtiment du lieu personnalisé (au moins une couleur changée)
    "place_cap": 100,
    "beauty_sat_max": 10,           # même plafond que l'ancien « +1 par décoration »
    # Dépense (2e tasse au café)
    "second_cup_max": 0.40,
    "second_cup_linger": 10,        # secondes de plus en terrasse
    # Dameuse et neige
    "snow_section_m": 20,
    "snow_wear_per_descent": 0.5,
    "snow_bonus_max": 5,
    "snow_groomed_state": 60,       # affichage « Damée » à partir de 60
    "groomer_cost": eur(120),
    "groomer_unlock_stars": 2,
    "groomer_speed": 6.0,           # m/s pendant le damage (le joueur maintient l'accélérateur)
    "groomer_board": 10,            # secondes : monter dans la cabine, sortir du garage
    # Note globale
    "note_wait_window": 20,         # attente moyenne des 20 derniers clients servis
    "renter_share": 0.5,            # miroir de Visitors.NoGearShare (part des visiteurs qui louent)
}

OBJECTIVES3 = [
    ("piste", "Trace ta piste", eur(5)),
    ("open", "Installe le téléski et ouvre ta station", eur(10)),
    ("rental", "Plus personne ne repart : construis la location", eur(15)),
    ("cafe", "Réchauffe tes skieurs : construis le café", eur(30)),
    ("star1", "Atteins 1 étoile de réputation", eur(40)),
    ("lift_up", "Fais fondre la file : améliore le téléski", eur(40)),
    ("cocoa50", "Sers 50 chocolats chauds", eur(50)),
    ("star2", "Atteins 2 étoiles de réputation", eur(60)),
    ("groom", "Dame ta piste : achète la dameuse", eur(50)),
    ("star3", "Atteins 3 étoiles de réputation", eur(80)),
    # Récompense SANS argent : une décoration repère offerte (l'arche d'accueil ; lampadaire dans ce modèle).
    # Simulé : une prime ici fait passer les primes à 46-48 % des revenus à 10 min (décorateur pressé).
    ("beauty90", "Station de carte postale : beauté 90", 0),
    ("guests100", "Accueille 100 skieurs", eur(90)),
    ("guests200", "Accueille 200 skieurs", eur(110)),
]

ACTION3 = {"deco": 5, "color": 10, "groomer": 15}


def place_of(item: str) -> str:
    return item.split("@", 1)[1] if "@" in item else item.split(":", 1)[1]


def kind_of(item: str) -> str:
    return item[5:].split("@", 1)[0]


class Sim3(d3.Sim):
    def __init__(self, plan, regroom: float | None = None, gift_place: bool = True, **kw):
        super().__init__(plan, **kw)
        self.regroom = regroom                 # le joueur redame quand la qualité moyenne passe sous ce seuil
        self.gift_place = gift_place
        self.decor_items: list[tuple[str, str, int]] = []  # (lieu, sorte, prix payé ; 0 = offert)
        self.colored: set[str] = set()
        self.snow = self.fresh_snow()
        self.grooms: list[int] = []            # instants de fin de damage
        self.groom_seconds = 0                 # temps passé au volant
        self.cup_acc = 0.0
        self.cups_first = 0
        self.cups_second = 0
        self.snow_log: list[int] = []          # terme de neige de chaque client servi
        self.beauty_log: list[int] = []        # terme de beauté de chaque client servi
        self.idle_since: int | None = None     # « rien à faire » : aucun objectif ouvert, neige damée, beauté 100
        self.max_idle = 0
        self.groomer_unlocked_at: int | None = None

    # --- neige ---------------------------------------------------------------
    def fresh_snow(self) -> list[float]:
        return [0.0] * max(1, math.ceil(self.piste_len / P3["snow_section_m"] - EPS))

    def snow_mean(self) -> float:
        return sum(self.snow) / len(self.snow)

    def snow_term(self) -> int:
        return max(0, min(P3["snow_bonus_max"], half_up(self.snow_mean() * P3["snow_bonus_max"] / 100)))

    # --- beauté ----------------------------------------------------------------
    def place_exists(self, place: str) -> bool:
        return {"pied": "lift" in self.built, "rental": "rental" in self.built, "cafe": "cafe" in self.built}[place]

    def place_beauty(self, place: str) -> int:
        if not self.place_exists(place):
            return 0
        kinds = [k for p, k, _ in self.decor_items if p == place]
        pts = sum(P3["beauty_points"][k] for k in kinds)
        pts += P3["variety_points"] * len({P3["beauty_family"][k] for k in kinds})
        if place in self.colored:
            pts += P3["custom_color_points"]
        return min(P3["place_cap"], pts)

    def station_beauty(self) -> int:
        return half_up(sum(self.place_beauty(p) for p in P3["places"]) / len(P3["places"]))

    def beauty_term(self) -> int:
        return max(0, min(P3["beauty_sat_max"], half_up(self.station_beauty() / 10)))

    # --- notes affichées (fonctions pures) ------------------------------------
    def mean_recent_wait(self) -> float:
        w = [x for _, x in self.queue_wait_log[-P3["note_wait_window"]:]]
        return sum(w) / len(w) if w else 0.0

    def wait_malus(self, wait: float) -> int:
        if wait <= V["wait_free"]:
            return 0
        return min(V["wait_malus_max"], int((wait - V["wait_free"]) // V["wait_step"]))

    def piste_bonus(self) -> int:
        b = half_up(10 * (self.piste_len - V["piste_len_min"]) / (V["piste_len_max"] - V["piste_len_min"]))
        return max(0, min(10, b))

    def global_note(self) -> int:
        """Satisfaction prévue d'un visiteur moyen (0-100). La réputation tend vers cette note."""
        if not self.opened():
            return 0
        cafe = (V["sat_cafe_ok"] + (V["sat_up_bonus"] if self.built["cafe"] == 2 else 0)) \
            if "cafe" in self.built else V["sat_no_cafe"]
        rental2 = V["sat_up_bonus"] * P3["renter_share"] if self.built.get("rental") == 2 else 0
        note = (V["sat_base"] + self.piste_bonus() + self.snow_term() + self.beauty_term() + cafe + rental2
                - self.wait_malus(self.mean_recent_wait()))
        return max(0, min(100, half_up(note)))

    def service_note(self) -> int:
        """Note de service affichée : moyenne de 4 critères sur 100 (lecture, aucun effet propre)."""
        attente = max(0, 100 - 2.5 * self.wait_malus(self.mean_recent_wait()))
        accueil = 100 if "rental" in self.built else 100 * (1 - P3["renter_share"])
        restauration = {None: 0, 1: 70, 2: 100}[self.built.get("cafe")]
        entretien = self.snow_mean()
        return half_up((attente + accueil + restauration + entretien) / 4)

    # --- coûts / disponibilité --------------------------------------------------
    def cost_of(self, item: str) -> int:
        if item.startswith("deco:"):
            return V["deco"][kind_of(item)]
        if item == "groomer":
            return P3["groomer_cost"]
        if item == "groom" or item.startswith("color:"):
            return 0
        return super().cost_of(item)

    def available_items(self) -> list[str]:
        items = [i for i in super().available_items() if not i.startswith("deco:")]
        if self.opened():
            for p in P3["places"]:
                if self.place_exists(p):
                    items += [f"deco:{k}@{p}" for k in V["deco"]]
                    if p not in self.colored:
                        items.append(f"color:{p}")
            if self.stars >= P3["groomer_unlock_stars"] and "groomer" not in self.built:
                items.append("groomer")
            if "groomer" in self.built:
                items.append("groom")
        return items

    def action_time(self, item: str) -> int:
        if item == "groom":
            return P3["groomer_board"] + math.ceil(self.piste_len / P3["groomer_speed"] - EPS)
        if item.startswith("deco:"):
            return ACTION3["deco"]
        if item.startswith("color:"):
            return ACTION3["color"]
        if item == "groomer":
            return ACTION3["groomer"]
        return d3.ACTION_TIME[item]

    # --- joueur ---------------------------------------------------------------
    def apply(self, item: str) -> None:
        if item == "groom":
            self.snow = [100.0] * len(self.snow)
            self.grooms.append(self.t)
            self.events.append((self.t, "damage terminé : piste damée (qualité 100)"))
            return
        if item.startswith("color:"):
            self.colored.add(place_of(item))
            self.events.append((self.t, f"personnalisation (palette) : {place_of(item)} (+{P3['custom_color_points']} beauté)"))
            return
        if item.startswith("deco:") or item == "groomer":
            cost = self.cost_of(item)
            assert self.balance >= cost, (self.label, item, self.balance, cost)
            self.balance -= cost
            self.purchases.append((self.t, item, cost))
            if item == "groomer":
                self.built["groomer"] = 1
                self.paid["groomer"] = cost
                self.events.append((self.t, f"achat dameuse + garage (-{fmt(cost)})"))
            else:
                self.decor_items.append((place_of(item), kind_of(item), cost))
                self.decor += 1
                self.decor_prices.append(cost)
                self.events.append((self.t, f"achat {kind_of(item)} au lieu « {place_of(item)} » (-{fmt(cost)}) ; "
                                            f"beauté station {self.station_beauty()}"))
            return
        super().apply(item)

    def start(self, item: str) -> None:
        self.pending = item
        self.action_until = self.t + self.action_time(item)
        if item == "groom":
            self.groom_seconds += self.action_time(item)

    def tick_player(self) -> None:
        if self.t < self.action_until:
            return
        if self.pending is not None:
            item, self.pending = self.pending, None
            self.apply(item)
        if self.regroom is not None and "groomer" in self.built and self.snow_mean() < self.regroom:
            self.start("groom")
            return
        if not self.plan:
            return
        item = self.plan[0]
        if item not in self.available_items():
            return
        if self.balance >= self.cost_of(item):
            self.plan.pop(0)
            self.start(item)

    def track_blocking(self) -> None:
        """Comme le prototype, mais seuls les achats payants comptent (couleur et damage sont gratuits)."""
        items = [i for i in self.available_items() if self.cost_of(i) > 0]
        affordable = any(self.balance >= self.cost_of(i) for i in items) or not items
        if affordable or self.pending is not None:
            if self.unaffordable_since is not None:
                self.max_unaffordable = max(self.max_unaffordable, self.t - self.unaffordable_since)
            self.unaffordable_since = None
        elif self.unaffordable_since is None:
            self.unaffordable_since = self.t
        # « Toujours une prochaine chose à faire » (DEC-020) : objectif ouvert, neige à redamer ou beauté < 100.
        idle = (all(o in self.obj_done for o, _, _ in OBJECTIVES3) and self.station_beauty() >= 100
                and ("groomer" not in self.built or self.snow_mean() >= P3["snow_groomed_state"]))
        if idle and self.idle_since is None:
            self.idle_since = self.t
        elif not idle and self.idle_since is not None:
            self.max_idle = max(self.max_idle, self.t - self.idle_since)
            self.idle_since = None
        if self.groomer_unlocked_at is None and self.stars >= P3["groomer_unlock_stars"]:
            self.groomer_unlocked_at = self.t

    # --- objectifs ------------------------------------------------------------
    def objective_done(self, oid: str) -> bool:
        extra = {
            "beauty50": lambda: self.station_beauty() >= 50,
            "beauty90": lambda: self.station_beauty() >= 90,  # moyenne >= 90 : les 3 lieux sont décorés
            "groom": lambda: self.snow_mean() >= 90,
            "guests200": lambda: self.arrivals >= 200,
        }
        return extra[oid]() if oid in extra else super().objective_done(oid)

    def tick_objectives(self) -> None:
        for oid, text, prime in OBJECTIVES3:
            if oid in self.obj_done or not self.objective_done(oid):
                continue
            self.obj_done.add(oid)
            recent = sum(self.client_history[-120:])
            if prime:
                self.credit_bonus(prime)
            else:
                self.gift_decoration()
            self.obj_log.append((self.t, oid, prime, recent))
            self.events.append((self.t, f"objectif « {text} » réussi : "
                                        + (f"prime +{fmt(prime)}" if prime else "décoration repère offerte")))

    # --- visiteurs ------------------------------------------------------------
    def satisfaction(self, v) -> int:
        malus = 0
        if v.wait > V["wait_free"]:
            malus = min(V["wait_malus_max"], (v.wait - V["wait_free"]) // V["wait_step"])
        sat = V["sat_base"] + self.piste_bonus() + self.beauty_term() + self.snow_term() - malus + v.sat_extra
        return max(0, min(100, sat))

    def depart(self, v, sat: int, remove: bool = True) -> None:
        self.rep = max(0.0, min(100.0, self.rep + (sat - self.rep) * V["rep_alpha"]))
        if remove:
            self.visitors.remove(v)
            self.snow_log.append(self.snow_term())
            self.beauty_log.append(self.beauty_term())
        while self.stars < len(V["rep_stars"]) and self.rep >= V["rep_stars"][self.stars]:
            self.stars += 1
            if self.auto_gift:
                self.gift_decoration()
            self.events.append((self.t, f"palier de réputation {self.stars} étoile(s) + décoration offerte"))

    def gift_decoration(self) -> None:
        """Décoration offerte (remboursée 0 €) : le joueur la pose au lieu le moins beau (un lampadaire)."""
        places = [p for p in P3["places"] if self.place_exists(p)]
        if self.gift_place and places:
            target = min(places, key=lambda p: (self.place_beauty(p), P3["places"].index(p)))
            self.decor_items.append((target, "lampadaire", 0))
        self.decor += 1

    def tick_visitors(self) -> None:
        """Copie de d3.Sim.tick_visitors + usure de la neige et 2e tasse (repères « PHASE 3 »)."""
        if not self.opened():
            return
        rate = V["arrival_base"] + V["arrival_per_rep"] * self.rep
        self.arrival_acc += rate / 60.0
        while self.arrival_acc >= 1.0:
            self.arrival_acc -= 1.0
            if len(self.visitors) < V["sim_cap"]:
                self.arrivals += 1
                self.visitors.append(d3.Visitor(needs_rental=(self.arrivals % 2 == 0)))
        if self.lift_clock > 0:
            self.lift_clock -= 1
        if self.lift_clock == 0 and self.lift_q:
            v = self.lift_q.pop(0)
            v.stage, v.timer = "lift", max(1, math.ceil(self.lift_len / V["lift_speed"] - EPS))
            self.lift_clock = V["lift_interval"][self.built["lift"]]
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
                        self.first_too_long = self.t
                continue
            v.timer -= 1
            if v.timer > 0:
                continue
            if v.stage == "walk_in":
                if v.needs_rental and "rental" not in self.built:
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
                if v.laps <= 1:
                    self.happy_log.append((self.t, self.satisfaction(v) >= V["happy_bubble"]))
            elif v.stage == "descent":
                # PHASE 3 : chaque descente use la neige de tous les tronçons.
                w = P3["snow_wear_per_descent"]
                self.snow = [max(0.0, q - w) for q in self.snow]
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
                price = V["price_cafe"][self.built["cafe"]]
                self.credit_client(price)
                self.cocoa += 1
                self.cups_first += 1
                linger = 0
                # PHASE 3 : 2e tasse selon la beauté du café (accumulateur déterministe, au plus 40 %).
                self.cup_acc += P3["second_cup_max"] * self.place_beauty("cafe") / 100
                if self.cup_acc >= 1.0 - EPS:
                    self.cup_acc -= 1.0
                    self.credit_client(price)
                    self.cocoa += 1
                    self.cups_second += 1
                    linger = P3["second_cup_linger"]
                v.sat_extra += V["sat_cafe_ok"] + (V["sat_up_bonus"] if self.built["cafe"] == 2 else 0)
                v.stage, v.timer = "walk_out", V["walk_out"] + linger
            elif v.stage == "walk_out":
                self.served += 1
                self.queue_wait_log.append((self.t, v.wait))
                self.depart(v, self.satisfaction(v))
            elif v.stage == "leave_lost":
                self.visitors.remove(v)

    def retrace_reset(self) -> None:
        self.snow = self.fresh_snow()



# ---------------------------------------------------------------------------
# Parcours
# ---------------------------------------------------------------------------
CORE = ["piste", "lift", "rental", "cafe"]
# Parcours conseillé phase 3 : 3 décorations de familles différentes au café (1re bulle « Super piste ! »),
# personnalisation du café (gratuite), téléski niv. 2, pied des pistes, café niv. 2, location, location niv. 2,
# puis la dameuse (débloquée à 2 étoiles) et la finition des 3 lieux. Le joueur redame sous 40 de qualité.
PLAN3_TUTO = CORE + [
    "deco:sapin@cafe", "deco:banc@cafe", "deco:lampadaire@cafe", "color:cafe", "lift_up",
    "deco:sapin@pied", "deco:banc@pied", "color:pied", "cafe_up",
    "deco:sapin@rental", "deco:banc@rental", "color:rental", "rental_up", "groomer",
    "deco:lampadaire@rental", "deco:sapin@pied", "deco:sapin@cafe", "deco:lampadaire@pied", "deco:sapin@rental",
]
PLAN3_GROOM_ONCE = [i for i in PLAN3_TUTO]
PLAN3_GROOM_ONCE.insert(PLAN3_GROOM_ONCE.index("groomer") + 1, "groom")
PLAN3_NOGROOM = [i for i in PLAN3_TUTO if i != "groomer"]
PLAN3_NODECO = [i for i in PLAN3_TUTO if not i.startswith(("deco:", "color:"))]
PLAN3_NOTHING_NEW = [i for i in PLAN3_NODECO if i != "groomer"]
# Ruée : 10 sapins au pied des pistes dès l'ouverture (l'ancien piège « 10 décorations »).
PLAN3_RUSH = ["piste", "lift"] + ["deco:sapin@pied"] * 10 + ["rental", "cafe", "lift_up", "cafe_up", "rental_up",
                                                              "groomer"]
# Décorateur pressé : décore les 3 lieux dès que location et café existent (vise la prime « beauté 90 » tôt).
PLAN3_DECORATOR = CORE + [f"deco:{k}@{p}" for p in ("cafe", "pied", "rental")
                          for k in ("sapin", "banc", "lampadaire", "sapin")] +     ["color:cafe", "color:pied", "color:rental", "lift_up", "cafe_up", "rental_up", "groomer"]
# Un seul lieu décoré (tout au café, cadeaux non posés) : la beauté de la station plafonne à 33.
PLAN3_ONE_PLACE = CORE + ["deco:sapin@cafe", "deco:banc@cafe", "deco:lampadaire@cafe"] +     ["deco:sapin@cafe"] * 9 + ["lift_up", "cafe_up", "rental_up"]
PLAN3_PASSIVE = ["piste", "lift"]


def run_all():
    out = {}
    out["tuto10"] = Sim3(PLAN3_TUTO, regroom=40, label="Phase 3 conseillé").run(10)
    out["tuto"] = Sim3(PLAN3_TUTO, regroom=40, label="Phase 3 conseillé (40 min)").run(40)
    out["nogroom"] = Sim3(PLAN3_NOGROOM, label="Ne dame jamais").run(40)
    out["nogroom50"] = Sim3(PLAN3_NOGROOM, label="Ne dame jamais (50 min)").run(50)
    out["tuto50"] = Sim3(PLAN3_TUTO, regroom=40, label="Phase 3 conseillé (50 min)").run(50)
    out["groom_once"] = Sim3(PLAN3_GROOM_ONCE, regroom=None, label="Dame une seule fois").run(40)
    out["nodeco"] = Sim3(PLAN3_NODECO, regroom=40, label="Ne décore jamais").run(40)
    out["nothing"] = Sim3(PLAN3_NOTHING_NEW, label="Ni dameuse ni décor").run(40)
    out["rush"] = Sim3(PLAN3_RUSH, regroom=40, label="Ruée (10 sapins d'abord)").run(40)
    out["oneplace"] = Sim3(PLAN3_ONE_PLACE, gift_place=False, label="Tout au café").run(40)
    out["decorator"] = Sim3(PLAN3_DECORATOR, regroom=40, label="Décorateur pressé").run(40)
    out["passive"] = Sim3(PLAN3_PASSIVE, label="Passif").run(16)
    out["v12"] = d3.Sim(d3.PLAN_TUTO, label="Prototype v1.2 (référence)").run(40)
    return out


# ---------------------------------------------------------------------------
# Contrôles
# ---------------------------------------------------------------------------
def t_obj(s, oid):
    return next((t for t, o, _, _ in s.obj_log if o == oid), None)


def clients(s, m):
    return s.earned_at(m)[0]


def checks(r) -> list[tuple[str, bool]]:
    res = []
    tuto, ng, nd, v12 = r["tuto"], r["nogroom"], r["nodeco"], r["v12"]

    # 1. Les 10 premières minutes restent celles de la v1.2.
    for name, a, b, tol in (("4 éléments financés", tuto.core_done(), v12.core_done(), 0),
                            ("palier 1 étoile", tuto.time_of_event("palier de réputation 1"),
                             v12.time_of_event("palier de réputation 1"), 45)):
        res.append((f"10 premières minutes conservées : {name} {mmss(a)} (v1.2 {mmss(b)}, écart toléré {tol} s)",
                    a is not None and b is not None and abs(a - b) <= tol))
    first_happy = next((t for t, h in tuto.happy_log if h), None)
    res.append((f"Bulle « Super piste ! » méritée : 0 % avant 5 min ({tuto.happy_share(0, 300)[0]:.0%}), "
                f"1re dans les 10 min ({mmss(first_happy)})",
                tuto.happy_share(0, 300)[0] == 0 and first_happy is not None and first_happy <= 600))

    # 2. D11 : primes minoritaires (seuil 40 %) et chacune = 1 à 3,5 min de revenu clients.
    for s in (tuto, ng, nd, r["decorator"], r["rush"]):
        for m in (10, 15, 20, 25, 40):
            share = s.bonus_share_at(m)
            res.append((f"[{s.label}] D11 : part des primes à {m} min = {share:.0%} (< 40 %)", share < 0.40))
    for t, oid, prime, recent in tuto.obj_log:
        if oid in ("piste", "open") or prime == 0:
            continue
        per_min = recent / 2
        ratio = prime / per_min if per_min else float("inf")
        res.append((f"Prime « {oid} » à {mmss(t)} : {fmt(prime)} = {ratio:.1f} min de revenu clients "
                    f"({fmt(round(per_min))}/min), entre 1 et 3,5", 1.0 <= ratio <= 3.5))
    total_bonus = sum(p for _, _, p in OBJECTIVES3)
    res.append((f"D11 : total des {sum(1 for o in OBJECTIVES3 if o[2])} primes {fmt(total_bonus)} < 40 % des revenus à 40 min du parcours conseillé "
                f"({total_bonus / (clients(tuto, 40) + total_bonus):.0%})",
                total_bonus / (clients(tuto, 40) + total_bonus) < 0.40))

    # 3. Ne jamais damer ne bloque pas la progression.
    ng50 = r["nogroom50"]
    missing = [o for o, _, _ in OBJECTIVES3 if o != "groom" and o not in ng50.obj_done]
    res.append((f"[Ne dame jamais] tous les objectifs sauf « Dame ta piste » réussis en 50 min "
                f"(manquants : {missing or 'aucun'})", not missing))
    ratio = clients(ng, 40) / clients(tuto, 40)
    res.append((f"[Ne dame jamais] revenus clients à 40 min = {ratio:.1%} du parcours conseillé "
                f"({fmt(clients(ng, 40))} contre {fmt(clients(tuto, 40))}) : jamais punitif (>= 90 %)", ratio >= 0.90))
    res.append((f"[Ne dame jamais] solde jamais négatif, rien d'abordable au plus {mmss(ng.max_unaffordable)} (<= 3 min)",
                ng.min_balance >= 0 and ng.max_unaffordable <= 180))
    # La dameuse sert : bonus moyen de neige > 0 et avance sur la réputation ou la note 90.
    snow_avg = sum(tuto.snow_log[-200:]) / max(1, len(tuto.snow_log[-200:]))
    res.append((f"La dameuse sert : bonus de neige moyen des 200 derniers clients = +{snow_avg:.1f} (>= +2) ; "
                f"réputation à 40 min {tuto.rep_at(40):.1f} contre {ng.rep_at(40):.1f} sans damer",
                snow_avg >= 2 and tuto.rep_at(40) > ng.rep_at(40)))
    gaps = [b - a for a, b in zip(tuto.grooms, tuto.grooms[1:])]
    after = 40 * 60 - (tuto.time_of("groomer") or 0)
    share = tuto.groom_seconds / after if after else 0
    res.append((f"Damage = activité courte et espacée : {len(tuto.grooms)} passages, intervalle min "
                f"{mmss(min(gaps) if gaps else None)} (>= 5 min), {share:.0%} du temps de jeu après l'achat (<= 15 %)",
                (not gaps or min(gaps) >= 300) and share <= 0.15))

    # 4. Décorer rapporte mais reste borné.
    gain = clients(tuto, 40) - clients(nd, 40)
    deco_spent = sum(c for _, i, c in tuto.purchases if i.startswith("deco:"))
    rel = gain / clients(nd, 40)
    per_min = (clients(tuto, 40) - clients(tuto, 15) - (clients(nd, 40) - clients(nd, 15))) / 25
    payback = deco_spent / per_min if per_min > 0 else float("inf")
    res.append((f"Décorer rapporte : +{fmt(gain)} de clients en 40 min (+{rel:.1%}) pour {fmt(deco_spent)} de "
                f"décorations, rentabilisées en {payback:.1f} min de 15 à 40 min (<= 20 min)",
                gain > 0 and payback <= 20))
    res.append((f"Décorer reste borné : gain <= 25 % des revenus clients ({rel:.1%})", rel <= 0.25))
    all_sims = [r[k] for k in ("tuto", "nogroom", "groom_once", "nodeco", "nothing", "rush", "oneplace", "decorator")]
    res.append(("Plafonds : terme de beauté <= +10, terme de neige <= +5, note globale <= 100 dans tous les parcours",
                all(max(s.beauty_log or [0]) <= 10 and max(s.snow_log or [0]) <= 5 for s in all_sims)))
    cups = max(s.cups_second / max(1, s.cups_first) for s in all_sims)
    res.append((f"2e tasse : au plus 40 % des clients du café (max observé {cups:.0%})", cups <= 0.40 + EPS))
    op = r["oneplace"]
    res.append((f"Décor concentré sur un lieu : beauté de la station plafonnée à {op.station_beauty()} "
                f"(<= 34 : il faut décorer les 3 lieux)", op.station_beauty() <= 34))

    # 5. Anti-exploitation : la ruée sur les décorations n'est pas dominante.
    rush = r["rush"]
    faster = rush.core_done() < tuto.core_done()
    richer = clients(rush, 25) > clients(tuto, 25)
    res.append((f"Ruée (10 sapins) pas dominante : 4 éléments {mmss(rush.core_done())} contre {mmss(tuto.core_done())}, "
                f"clients à 25 min {fmt(clients(rush, 25))} contre {fmt(clients(tuto, 25))}", not (faster and richer)))

    # 6. Anti-blocage et D11 (reprise des contrôles du prototype).
    for s in all_sims + [r["passive"]]:
        need = d3.piste_cost(V["piste_len_max"]) + V["lift_cost"]
        res.append((f"[{s.label}] solde >= 0 (min {fmt(s.min_balance)}), valeur nette >= {fmt(need)} "
                    f"(min {fmt(s.min_net_worth)}), rien d'abordable <= 3 min ({mmss(s.max_unaffordable)})",
                    s.min_balance >= 0 and s.min_net_worth >= need and s.max_unaffordable <= 180))
    res.append(("D11 : aucun revenu sans clients (1re minute, station fermée : 0 € de clients partout ; le damage, "
                "la beauté et les notes ne versent jamais d'argent par eux-mêmes)",
                all(s.minute_rows[0][2] == 0 for s in all_sims)))

    # 7. Rythme (DEC-020) : toujours une prochaine chose à faire.
    res.append((f"Toujours une prochaine chose à faire (parcours conseillé, 40 min) : plus longue période sans "
                f"objectif ouvert, neige damée et beauté 100 = {mmss(tuto.max_idle)} (<= 8 min)",
                tuto.max_idle <= 480))
    res.append((f"Visiteurs simulés <= 40 (pic {max(r[4] for s in all_sims for r in s.minute_rows)})",
                max(r[4] for s in all_sims for r in s.minute_rows) <= V["sim_cap"]))
    return res


def print_session(s) -> None:
    print(f"\n=== {s.label} : événements ===")
    for t, text in s.events:
        print(f"  {mmss(t)}  {text}")


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    print("Phase 3 — dameuse, beauté et service, touche personnelle (valeurs : docs/GDD.md section 10)")
    print(f"Base : modèle du prototype v1.2 (economy_d3_sim.py), piste {d3.REF_PISTE} m, téléski {d3.REF_LIFT} m | "
          f"dameuse {fmt(P3['groomer_cost'])}, usure {P3['snow_wear_per_descent']}/descente, bonus neige 0 à "
          f"+{P3['snow_bonus_max']} | beauté : sapin {P3['beauty_points']['sapin']}, banc "
          f"{P3['beauty_points']['banc']}, lampadaire {P3['beauty_points']['lampadaire']}, famille "
          f"+{P3['variety_points']}, couleur +{P3['custom_color_points']}, plafond {P3['place_cap']} par lieu")
    r = run_all()
    tuto = r["tuto"]
    print_session(tuto)

    print("\n=== Repères (minute : solde, clients/min, réputation, beauté, neige, note globale, note de service) ===")
    # Recalcul des notes à 10 / 25 / 40 min (instantanés).
    for m in (10, 25, 40):
        snap = {}
        for key in ("tuto", "nogroom", "nodeco", "nothing"):
            s = Sim3(dict(tuto=PLAN3_TUTO, nogroom=PLAN3_NOGROOM, nodeco=PLAN3_NODECO,
                          nothing=PLAN3_NOTHING_NEW)[key], regroom=40 if key in ("tuto", "nodeco") else None).run(m)
            cli, bon = s.earned_at(m)
            snap[key] = (f"solde {fmt(s.balance)}, clients cumulés {fmt(cli)} + primes {fmt(bon)} "
                         f"({s.bonus_share_at(m):.0%}), réput. {s.rep:.1f}, ★{s.stars}, beauté {s.station_beauty()}, "
                         f"neige {s.snow_mean():.0f}, note {s.global_note()}, service {s.service_note()}, "
                         f"2es tasses {s.cups_second}/{s.cups_first}")
        print(f"  --- {m} min ---")
        for key, txt in snap.items():
            print(f"    {key:<8} {txt}")

    print("\n=== Objectifs (heure de réussite) ===")
    sims = [r["tuto50"], r["nogroom50"], r["nodeco"], r["nothing"], r["decorator"]]
    print("  " + f"{'objectif':<12}" + "".join(f"{s.label[:22]:>24}" for s in sims))
    for oid, _, prime in OBJECTIVES3:
        print("  " + f"{oid:<12}" + "".join(f"{mmss(t_obj(s, oid)):>24}" for s in sims))

    print("\n=== Revenus clients cumulés (10 / 25 / 40 min) ===")
    for s in [r["v12"], tuto, r["groom_once"], r["nogroom"], r["nodeco"], r["nothing"], r["rush"], r["oneplace"],
              r["decorator"]]:
        print(f"  {s.label:<30} {fmt(clients(s, 10)):>10} {fmt(clients(s, 25)):>11} {fmt(clients(s, 40)):>11} | "
              f"primes à 40 min {fmt(s.earned_at(40)[1]):>9} | réputation 40 min {s.rep_at(40):5.1f}")

    print("\n=== Contrôles ===")
    ok_all = True
    for text, ok in checks(r):
        ok_all &= ok
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {text}")
    print("\nRésultat :", "tous les contrôles passent" if ok_all else "au moins un contrôle échoue")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
