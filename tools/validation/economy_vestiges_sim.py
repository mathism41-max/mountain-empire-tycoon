"""Vestiges d'Émile et trouvailles des missions de l'histoire (Mountain Empire Tycoon, D13).

Propriétaire : game-economy-designer. Référence : docs/GDD.md v1.4, section 11 ; docs/Decisions.md DEC-030, DEC-031.
Usage (depuis n'importe quel dossier) : py -I tools/validation/economy_vestiges_sim.py
Python 3 standard, sans dépendance externe. Résultat déterministe : le hasard des trouvailles est traité par
énumération exacte de toutes les suites de tirages (probabilités pondérées), jamais par un tirage.

Ce script RÉUTILISE le modèle de la phase 3 (tools/validation/economy_phase3_sim.py, lui-même construit sur
economy_d3_sim.py, miroir du serveur) et n'y ajoute que :
- LA VIEILLE BUVETTE D'ÉMILE (DEC-031 point 4) : vestige de la vallée, réparable en café niv. 1 à sa place fixe,
  au choix du joueur ; réussit l'objectif « café » (prime 30 € une seule fois) ; niv. 2 identique au café.
- LE DÉGAGEMENT d'un vestige (DEC-030) : gratuit, remboursé 0 €, quelques secondes d'action.
- LES TROUVAILLES D'ÉMILE (DEC-031 point 2) : à la fin de chaque mission de l'histoire, une chance de trouver de
  l'argent, avec un compteur anti-malchance déterministe et deux plafonds (montant, part des primes D11).
- La NOTE DE SERVICE : comparaison des deux lectures du critère Attente (écart (a) signalé par le Lead).
- Le DÉLAI DE REPLI de la mission 1.3 (question E3 du chapitre 1).
"""

from __future__ import annotations

import importlib.util
import itertools
import math
import pathlib
import sys

_HERE = pathlib.Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("economy_phase3_sim", _HERE / "economy_phase3_sim.py")
p3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(p3)
d3 = p3.d3

V, P3, eur, fmt, mmss, half_up, EPS = d3.V, p3.P3, d3.eur, d3.fmt, d3.mmss, d3.half_up, d3.EPS

# ---------------------------------------------------------------------------
# Valeurs proposées (GDD v1.4, section 11). Montants en centimes entiers.
# ---------------------------------------------------------------------------
VEST = {
    "buvette_cost": eur(100),       # réparer la vieille buvette = prix du café neuf (réparer = prix du neuf)
    "buvette_action": 15,           # secondes : viser la buvette, « Réparer » (même temps que poser un café)
    "clear_action": 5,              # secondes : viser un vestige, « Dégager » (gratuit, remboursé 0 €)
}

LUCK = {
    "chance": 0.5,                  # chance de trouvaille d'argent à la fin d'une mission
    "pity_after_misses": 1,         # après 1 mission sans argent, la suivante en donne à coup sûr
    "minutes_of_revenue": 2,        # montant nominal = 2 min du revenu clients récent
    "revenue_window_s": 300,        # revenu clients récent = moyenne des 5 dernières minutes de station ouverte
    "round_to": 50,                 # arrondi inférieur à 0,50 €
    "min_amount": eur(1),           # en dessous : pas d'argent (souvenir seulement), compte comme « sans argent »
    "early_until_s": 25 * 60,       # avant 25 min de station ouverte cumulée : petite trouvaille
    "early_cap": eur(5),            # plafond d'une trouvaille avant 25 min
    "share_cap": 0.35,              # plafond D11 : jamais plus de 35 % de primes dans tout l'argent gagné
}

E3_FALLBACK_S = 5 * 60              # repli de la mission 1.3 : 5 min après l'objectif « 1 étoile »
M13_DELAY_S = 60                    # moment calme + cinématique « La première Lueur » (41 s) + dialogue
CHECKPOINTS = (10, 15, 20, 25, 40)

ACTION_EXTRA = {"buvette": VEST["buvette_action"], "clear": VEST["clear_action"]}


def swap_cafe(plan: list[str]) -> list[str]:
    return ["buvette" if i == "cafe" else i for i in plan]


class SimV(p3.Sim3):
    """Phase 3 + vestiges + missions du chapitre 1 + trouvailles."""

    def __init__(self, plan, luck_bits: tuple[int, ...] | None = None, secret_at: int | None = None,
                 trouvailles: bool = True, luck: dict | None = None,
                 extra_missions: list[tuple[str, int]] | None = None, **kw):
        super().__init__(plan, **kw)
        self.extra_missions = list(extra_missions or [])  # missions suivantes (chapitre 2) : (id, heure)
        self.luck = dict(LUCK, **(luck or {}))
        self.luck_bits = list(luck_bits) if luck_bits is not None else None  # None : toujours chanceux (pire D11)
        self.secret_at = secret_at          # heure visée pour finir la mission secrète 1.S (None : jamais)
        self.trouvailles = trouvailles
        self.t_open: int | None = None
        self.open_seconds = 0
        self.missions: dict[str, int] = {}  # mission -> heure de réussite
        self.finds: list[tuple[int, str, int, bool]] = []  # (t, mission, montant, chance forcée)
        self.prob = 1.0                     # probabilité de cette suite de tirages
        self.dry = 0                        # missions consécutives sans argent (compteur anti-malchance)
        self.sat_log: list[tuple[int, int, int]] = []  # (t, satisfaction, attente) de chaque client servi

    # --- vestiges -------------------------------------------------------------
    def cost_of(self, item: str) -> int:
        if item == "buvette":
            return VEST["buvette_cost"]
        if item.startswith("clear:"):
            return 0
        return super().cost_of(item)

    def available_items(self) -> list[str]:
        items = super().available_items()
        if self.opened() and "cafe" not in self.built:
            items.append("buvette")
        if self.opened():
            items += [i for i in ("clear:cloture",) if i not in self.built]
        return items

    def action_time(self, item: str) -> int:
        if item in ACTION_EXTRA:
            return ACTION_EXTRA[item]
        if item.startswith("clear:"):
            return ACTION_EXTRA["clear"]
        return super().action_time(item)

    def apply(self, item: str) -> None:
        if item == "buvette":
            cost = self.cost_of(item)
            assert self.balance >= cost and "cafe" not in self.built, (self.label, item)
            self.balance -= cost
            self.built["cafe"] = 1
            self.paid["cafe"] = cost
            self.purchases.append((self.t, "buvette", cost))
            self.events.append((self.t, f"réparation de la vieille buvette d'Émile = café niv. 1 (-{fmt(cost)})"))
            return
        if item.startswith("clear:"):
            self.built[item] = 1
            self.purchases.append((self.t, item, 0))
            self.events.append((self.t, f"dégagement {item[6:]} (0 €, remboursement 0 €)"))
            return
        super().apply(item)

    def core_done(self) -> int | None:
        times = [self.time_of(i) for i in ("piste", "lift", "rental")]
        cafe = self.time_of("cafe") or self.time_of("buvette")
        return None if None in times or cafe is None else max(times + [cafe])

    # --- satisfaction servie (pour la note de service) ---------------------------
    def depart(self, v, sat: int, remove: bool = True) -> None:
        if remove:
            self.sat_log.append((self.t, sat, v.wait))
        super().depart(v, sat, remove)

    # --- missions du chapitre 1 et trouvailles ----------------------------------
    def recent_revenue_per_min(self) -> float:
        window = min(self.luck["revenue_window_s"], self.open_seconds)
        if window <= 0:
            return 0.0
        return sum(self.client_history[-window:]) / (window / 60)

    def find_amount(self) -> int:
        lk = self.luck
        r = self.recent_revenue_per_min()
        amount = lk["minutes_of_revenue"] * r
        if self.open_seconds < lk["early_until_s"]:
            amount = min(amount, lk["early_cap"])
        s = lk["share_cap"]
        room = s / (1 - s) * self.income_clients - self.income_bonus
        amount = max(0.0, min(amount, room))
        amount = int(amount // lk["round_to"]) * lk["round_to"]
        return amount if amount >= lk["min_amount"] else 0

    def complete_mission(self, mid: str) -> None:
        self.missions[mid] = self.t
        if not self.trouvailles:
            return
        forced = self.dry >= self.luck["pity_after_misses"]
        if forced:
            hit = True
        elif self.luck_bits is None:
            hit = True
            self.prob *= self.luck["chance"]
        else:
            bit = self.luck_bits.pop(0) if self.luck_bits else 1
            hit = bool(bit)
            self.prob *= self.luck["chance"] if hit else 1 - self.luck["chance"]
        amount = self.find_amount() if hit else 0
        if amount > 0:
            self.credit_bonus(amount)
            self.dry = 0
            self.events.append((self.t, f"mission {mid} : trouvaille d'Émile +{fmt(amount)}"
                                        + (" (anti-malchance)" if forced else "")))
        else:
            self.dry += 1
        self.finds.append((self.t, mid, amount, forced))

    def tick_missions(self) -> None:
        done, m = self.obj_done, self.missions
        if "1.1" not in m and {"piste", "open", "rental"} <= done:
            self.complete_mission("1.1")
        if "1.1" in m and "1.2" not in m and {"cafe", "star1", "lift_up"} <= done:
            self.complete_mission("1.2")
        if "1.3" not in m:
            start = None
            if "1.2" in m:
                start = m["1.2"]
            star1 = p3.t_obj(self, "star1")
            if star1 is not None and "lift_up" not in done and self.t >= star1 + E3_FALLBACK_S:
                start = star1 + E3_FALLBACK_S if start is None else min(start, star1 + E3_FALLBACK_S)
            if start is not None and self.t >= start + M13_DELAY_S:
                self.complete_mission("1.3")
        if "1.S" not in m and "1.1" in m and self.secret_at is not None and self.t >= self.secret_at:
            self.complete_mission("1.S")
        for mid, at in self.extra_missions:
            if mid not in m and "1.3" in m and self.t >= at:
                self.complete_mission(mid)

    def run(self, minutes: int):
        for self.t in range(1, minutes * 60 + 1):
            self.second_clients = 0
            self.tick_visitors()
            self.tick_player()
            self.client_history.append(self.second_clients)
            if self.opened():
                self.open_seconds += 1
                if self.t_open is None:
                    self.t_open = self.t
            self.tick_objectives()
            self.tick_missions()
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


# ---------------------------------------------------------------------------
# Parcours (les 5 parcours de contrôle du GDD §10.7, en version café neuf et vieille buvette)
# ---------------------------------------------------------------------------
PATHS = {
    "conseillé": (p3.PLAN3_TUTO, 40),
    "sans damer": (p3.PLAN3_NOGROOM, None),
    "sans décor": (p3.PLAN3_NODECO, 40),
    "décorateur": (p3.PLAN3_DECORATOR, 40),
    "ruée": (p3.PLAN3_RUSH, 40),
}
NO_LIFT_UP = [i for i in p3.PLAN3_TUTO if i != "lift_up"]


def make(path: str, buvette: bool, minutes: int = 40, **kw) -> SimV:
    plan, regroom = PATHS[path]
    plan = swap_cafe(plan) if buvette else list(plan)
    lab = f"{path}, {'buvette' if buvette else 'café neuf'}"
    return SimV(plan, regroom=regroom, label=lab, **kw).run(minutes)


def shares(s) -> list[float]:
    return [s.bonus_share_at(m) for m in CHECKPOINTS]


CH2 = [("2.1", 28 * 60), ("2.2", 33 * 60), ("2.3", 38 * 60)]  # chapitre 2 indicatif (contenu du prototype)


def enumerate_luck(path: str, buvette: bool, secret_at: int | None, minutes: int = 40, extra=None):
    """Toutes les suites de tirages avec leur probabilité exacte (4 missions du chapitre 1 + extra)."""
    out = []
    for bits in itertools.product((0, 1), repeat=4 + len(extra or [])):
        s = make(path, buvette, minutes, luck_bits=bits, secret_at=secret_at, extra_missions=extra)
        # Une mission forcée (anti-malchance) ne consomme pas de tirage : les suites qui diffèrent seulement
        # par ces bits sont des doublons. On ne garde que la suite canonique (bits non consommés = 1).
        consumed = sum(1 for _, _, _, forced in s.finds if not forced)
        if any(b == 0 for b in bits[consumed:]):
            continue
        out.append((s.prob, s))
    return out


# ---------------------------------------------------------------------------
# Contrôles
# ---------------------------------------------------------------------------
def checks() -> list[tuple[str, bool]]:
    res: list[tuple[str, bool]] = []

    # A. Vieille buvette : la session des 10 premières minutes est inchangée, rien ne domine.
    base = make("conseillé", False, trouvailles=False)
    buv = make("conseillé", True, trouvailles=False)
    res.append((f"Buvette 100 € : 4 éléments {mmss(buv.core_done())} (café neuf {mmss(base.core_done())}), "
                f"1 étoile {mmss(p3.t_obj(buv, 'star1'))} ({mmss(p3.t_obj(base, 'star1'))}), téléski niv. 2 "
                f"{mmss(p3.t_obj(buv, 'lift_up'))} ({mmss(p3.t_obj(base, 'lift_up'))}) : écart <= 5 s",
                abs(buv.core_done() - base.core_done()) <= 5
                and abs(p3.t_obj(buv, "star1") - p3.t_obj(base, "star1")) <= 5))
    c_b, c_n = p3.clients(buv, 25), p3.clients(base, 25)
    res.append((f"Buvette 100 € non dominante : clients à 25 min {fmt(c_b)} contre {fmt(c_n)} (écart <= 1 %)",
                abs(c_b - c_n) <= 0.01 * c_n))
    cafe_primes = sum(p for _, o, p, _ in buv.obj_log if o == "cafe")
    res.append((f"Buvette : l'objectif café paie {fmt(cafe_primes)} une seule fois", cafe_primes == eur(30)))
    for path in PATHS:
        for buvette in (False, True):
            s = make(path, buvette, trouvailles=False)
            sh = shares(s)
            res.append((f"[{s.label}, sans trouvaille] primes à 10/15/20/25/40 min = "
                        + " / ".join(f"{x:.1%}" for x in sh) + " (< 40 %)", all(x < 0.40 for x in sh)))
            need = d3.piste_cost(V["piste_len_max"]) + V["lift_cost"]
            res.append((f"[{s.label}] solde >= 0 (min {fmt(s.min_balance)}), valeur nette >= {fmt(need)} "
                        f"(min {fmt(s.min_net_worth)}), rien d'abordable <= 3 min ({mmss(s.max_unaffordable)})",
                        s.min_balance >= 0 and s.min_net_worth >= need and s.max_unaffordable <= 180))
    # Dégager un vestige (clôture) avant la location : 5 s, 0 €.
    plan = list(p3.PLAN3_TUTO)
    plan.insert(plan.index("rental"), "clear:cloture")
    cl = SimV(plan, regroom=40, label="conseillé + dégage la clôture", trouvailles=False).run(25)
    ref25 = make("conseillé", False, 25, trouvailles=False)
    res.append((f"Dégager la clôture (0 €, remboursé 0 €) : 4 éléments {mmss(cl.core_done())} contre "
                f"{mmss(base.core_done())} (<= +10 s) ; solde à 25 min {fmt(cl.balance)} contre {fmt(ref25.balance)} "
                f"(aucun gain possible)", cl.core_done() - base.core_done() <= 10 and cl.balance <= ref25.balance))
    # Variantes de prix (information) : un prix plus bas avance le tutoriel mais doit garder la marge D11.
    for price in (80, 60, 50):
        old = VEST["buvette_cost"]
        VEST["buvette_cost"] = eur(price)
        try:
            s = make("conseillé", True, trouvailles=False)
            r = make("ruée", True, trouvailles=False)
        finally:
            VEST["buvette_cost"] = old
        sh = shares(s) + shares(r)
        res.append((f"(Variante écartée) buvette {price} € : 4 éléments {mmss(s.core_done())}, téléski niv. 2 "
                    f"{mmss(p3.t_obj(s, 'lift_up'))}, primes max {max(sh):.1%} sur conseillé + ruée ; "
                    f"buvette plus rentable que le café neuf de {fmt(p3.clients(s, 25) - c_n)} à 25 min "
                    f"(dominante si > 0) — information", True))

    # B. Pressions jusqu'à l'ouverture (DEC-018 : <= 6). Décompte statique du guide (TechnicalArchitecture §8 sexies).
    presses = {
        "chemin court (Triangle, R1 piste conseillée, Croix téléski conseillé)": 3,
        "chemin départ / arrivée (Triangle, Croix x 4)": 5,
    }
    story_extra = {"passer le prologue (facultatif)": 1, "fermer l'accueil de Marcel (fermé par Triangle)": 0,
                   "lettre d'Émile (rangée au journal, aucune pression)": 0,
                   "dégager un vestige (aucun sur le tracé ni le téléski conseillés)": 0}
    worst = max(presses.values()) + sum(story_extra.values())
    res.append((f"Station ouverte en <= 6 pressions avec l'histoire et les vestiges : pire cas {worst} "
                f"(5 + prologue passé 1 ; accueil, lettre et vestiges : 0)", worst <= 6))

    # C. Trouvailles : D11 tenue dans le pire cas (toujours chanceux), toutes les heures de la mission secrète.
    worst_share = 0.0
    worst_label = ""
    for path in PATHS:
        for buvette in (False, True):
            for secret in (None, 8 * 60, 12 * 60, 16 * 60, 20 * 60, 24 * 60, 30 * 60):
                s = make(path, buvette, luck_bits=None, secret_at=secret)
                sh = max(shares(s))
                if sh > worst_share:
                    worst_share, worst_label = sh, f"{s.label}, 1.S à {mmss(secret)}"
    res.append((f"Trouvailles, pire cas (chanceux à chaque mission, 5 parcours x 2 cafés x 7 heures de 1.S) : "
                f"primes max {worst_share:.2%} ({worst_label}) < 40 % à 10/15/20/25/40 min", worst_share < 0.40))
    # Valeur attendue au chapitre 1 (parcours conseillé, 1.S à 16 min).
    runs = enumerate_luck("conseillé", True, 16 * 60)
    total_p = sum(p for p, _ in runs)
    ev = sum(p * sum(a for _, _, a, _ in s.finds) for p, s in runs)
    res.append((f"Énumération exacte des tirages : probabilités totales = {total_p:.4f} (= 1)", abs(total_p - 1) < 1e-9))
    mx = max(sum(a for _, _, a, _ in s.finds) for _, s in runs)
    res.append((f"Chapitre 1 (conseillé, buvette, 1.S à 16 min) : trouvailles attendues {fmt(round(ev))}, au plus "
                f"{fmt(mx)} ; chaque trouvaille avant 25 min <= {fmt(LUCK['early_cap'])}",
                all(a <= LUCK["early_cap"] for _, s in runs for t, _, a, _ in s.finds if t < 25 * 60)))
    res.append(("Chapitre 1 (information) : la marge D11 du début est déjà prise par les primes d'objectif (140 € en "
                "11 min) ; 1.1, 1.2 et 1.3 donnent un souvenir, seule une mission secrète finie vers 15-20 min peut "
                "donner une petite trouvaille", True))

    # D. Repli de la mission 1.3 (E3).
    gaps = []
    for path in ("conseillé", "sans damer", "sans décor", "décorateur", "ruée"):
        s = make(path, True, trouvailles=False)
        a, b = p3.t_obj(s, "star1"), p3.t_obj(s, "lift_up")
        if a is not None and b is not None:
            gaps.append(b - a)
    nl = SimV(swap_cafe(NO_LIFT_UP), regroom=40, label="n'améliore jamais", secret_at=None).run(40)
    m13 = nl.missions.get("1.3")
    res.append((f"Repli 1.3 = {E3_FALLBACK_S // 60} min après « 1 étoile » : jamais avant un joueur qui améliore "
                f"(écart max étoile → téléski niv. 2 {mmss(max(gaps))}) ; chapitre fini à {mmss(m13)} pour qui "
                f"n'améliore jamais (<= 20 min)", max(gaps) < E3_FALLBACK_S and m13 is not None and m13 <= 20 * 60))

    # E. Note de service, critère Attente : malus de l'attente moyenne (code) ou moyenne des malus (GDD).
    res.extend(attente_checks())
    res.extend(base_anchor_checks())
    return res


def note_with(s: SimV, mean_of_malus: bool) -> int:
    last = s.queue_wait_log[-P3["note_wait_window"]:]
    if mean_of_malus:
        malus = sum(s.wait_malus(w) for _, w in last) / len(last) if last else 0.0
    else:
        malus = s.wait_malus(s.mean_recent_wait())
    cafe = (V["sat_cafe_ok"] + (V["sat_up_bonus"] if s.built["cafe"] == 2 else 0)) \
        if "cafe" in s.built else V["sat_no_cafe"]
    rental2 = V["sat_up_bonus"] * P3["renter_share"] if s.built.get("rental") == 2 else 0
    note = V["sat_base"] + s.piste_bonus() + s.snow_term() + s.beauty_term() + cafe + rental2 - malus
    return max(0, min(100, half_up(note)))


def attente_checks() -> list[tuple[str, bool]]:
    res = []
    rows = []
    for m in (12, 16, 20, 30, 40):
        s = SimV(swap_cafe(NO_LIFT_UP), regroom=40, label="file", trouvailles=False).run(m)
        real = s.sat_log[-P3["note_wait_window"]:]
        mean_sat = sum(x for _, x, _ in real) / len(real)
        rows.append((m, note_with(s, False), note_with(s, True), mean_sat, s.rep))
    err_code = sum(abs(a - r) for _, a, _, r, _ in rows) / len(rows)
    err_gdd = sum(abs(b - r) for _, _, b, r, _ in rows) / len(rows)
    gap = max(abs(a - b) for _, a, b, _, _ in rows)
    detail = " ; ".join(f"{m} min : {a} / {b} / réel {r:.1f}" for m, a, b, r, _ in rows)
    res.append((f"Note globale avec une file (n'améliore jamais) — malus de l'attente moyenne (code) / moyenne des "
                f"malus (ancien texte) / satisfaction réelle des 20 derniers : {detail}. Écart à la réalité "
                f"{err_code:.1f} contre {err_gdd:.1f} ; écart entre les deux lectures <= {gap} points (<= 3 : "
                f"négligeable, on garde le code)", gap <= 3))
    return res


# ---------------------------------------------------------------------------
# Pied des pistes : où mesurer le rayon de 30 m (écart (d) signalé par le Lead)
# ---------------------------------------------------------------------------
BUILD_ZONE = (-150.0, -112.0, 150.0, -3.0)   # Config/ValleyTemplate, mètres (min x, min z, max x, max z)
LIFT_ZONE_X = (40.0, 100.0)
DECOR_MARGIN = 1.2                             # le centre d'une décoration reste à ~1,2 m du bord de la zone
RADIUS = 30.0


def buildable_area(ax: float, az: float, step: float = 1.0) -> float:
    x0, z0, x1, z1 = BUILD_ZONE
    x0, z0, x1, z1 = x0 + DECOR_MARGIN, z0 + DECOR_MARGIN, x1 - DECOR_MARGIN, z1 - DECOR_MARGIN
    n = 0
    z = z0
    while z <= z1:
        if abs(z - az) <= RADIUS:
            x = x0
            while x <= x1:
                if (x - ax) ** 2 + (z - az) ** 2 <= RADIUS ** 2:
                    n += 1
                x += step
        z += step
    return n * step * step


def base_anchor_checks() -> list[tuple[str, bool]]:
    res = []
    last_ok = None
    min_proj = math.inf
    for gz in range(0, 283):
        for gx in LIFT_ZONE_X + (70.0,):
            a = buildable_area(gx, gz)
            if a > 0:
                last_ok = gz if last_ok is None or gz > last_ok else last_ok
            x0, z0, x1, z1 = BUILD_ZONE
            px, pz = min(max(gx, x0), x1), min(max(gz, z0), z1)   # projection sur la zone des bâtiments
            min_proj = min(min_proj, buildable_area(px, pz, 2.0))
    res.append((f"Ancre = gare aval (code actuel) : plus aucune case décorable au-delà de z ≈ {last_ok} m "
                f"(le téléski peut placer sa gare aval jusqu'à z = 282 m) — défaut constaté", last_ok is not None))
    res.append((f"Ancre = point de la zone des bâtiments le plus proche de la gare aval : surface décorable "
                f"minimale {min_proj:.0f} m² pour toute gare aval (>= 1 000 m², soit plus de 3 décorations)",
                min_proj >= 1000))
    return res


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    print("Vestiges d'Émile et trouvailles des missions (valeurs : docs/GDD.md section 11)")
    print(f"Buvette {fmt(VEST['buvette_cost'])} (café neuf {fmt(V['cafe_cost'])}) | trouvaille : chance "
          f"{LUCK['chance']:.0%}, anti-malchance après {LUCK['pity_after_misses']} mission sans argent, "
          f"{LUCK['minutes_of_revenue']} min du revenu récent, plafond {fmt(LUCK['early_cap'])} avant 25 min de station ouverte, "
          f"plafond D11 {LUCK['share_cap']:.0%} | repli 1.3 : {E3_FALLBACK_S // 60} min")

    print("\n=== Session des 10 premières minutes : café neuf / vieille buvette (sans trouvaille) ===")
    for buvette in (False, True):
        s = make("conseillé", buvette, 10, trouvailles=False)
        bal = " ; ".join(fmt(r[1]) for r in s.minute_rows)
        cli, bon = s.earned_at(10)
        print(f"  {s.label:<24} 4 éléments {mmss(s.core_done())}, 1 étoile {mmss(p3.t_obj(s, 'star1'))} | "
              f"clients {fmt(cli)} + primes {fmt(bon)} ({s.bonus_share_at(10):.1%})")
        print(f"    soldes fin de minute : {bal}")

    print("\n=== Trouvailles : parcours conseillé, vieille buvette, mission secrète à 16 min ===")
    runs = enumerate_luck("conseillé", True, 16 * 60)
    for p, s in sorted(runs, key=lambda x: -x[0]):
        detail = ", ".join(f"{mid} {mmss(t)} {fmt(a) if a else 'souvenir'}{' (garantie)' if f else ''}"
                           for t, mid, a, f in s.finds)
        print(f"  p = {p:6.1%} : {detail} | primes à 10/15/20/25 = "
              + " / ".join(f"{x:.1%}" for x in shares(s)[:4]))
    for sec in (12 * 60, 24 * 60):
        rs = enumerate_luck("conseillé", True, sec)
        ev = sum(p * sum(a for _, _, a, _ in x.finds) for p, x in rs)
        print(f"  (1.S à {mmss(sec)} : trouvailles attendues au chapitre 1 = {fmt(round(ev))})")

    print("\n=== Chapitre 2 indicatif (missions à 28, 33 et 38 min, contenu du prototype) : valeur attendue ===")
    runs2 = enumerate_luck("conseillé", True, 16 * 60, 40, CH2)
    ev_by: dict[str, float] = {}
    for p, x in runs2:
        for _, mid, a, _ in x.finds:
            ev_by[mid] = ev_by.get(mid, 0) + p * a
    print("  " + " ; ".join(f"{mid} {fmt(round(val))}" for mid, val in ev_by.items()))
    worst2 = max(max(x.bonus_share_at(m) for m in CHECKPOINTS) for _, x in runs2)
    print(f"  part des primes max (toutes suites de tirages) : {worst2:.2%} ; {len(runs2)} suites, "
          f"probabilité totale {sum(p for p, _ in runs2):.4f}")
    dry = make("conseillé", True, 40, luck_bits=(0,) * 7, secret_at=16 * 60, extra_missions=CH2)
    print("  toujours malchanceux : " + ", ".join(f"{mid} {fmt(a) if a else 'souvenir'}" for _, mid, a, _ in dry.finds))
    late = [a > 0 for t, _, a, _ in dry.finds if t >= 25 * 60]
    ch2_ok = worst2 < 0.40 and all(x or y for x, y in zip(late, late[1:]))

    print("\n=== Contrôles ===")
    ok_all = ch2_ok
    print(f"  [{'OK' if ch2_ok else 'ÉCHEC'}] Chapitre 2 indicatif : primes < 40 % dans toutes les suites de tirages "
          f"({worst2:.2%}) ; après 25 min, jamais 2 missions de suite sans argent (toujours malchanceux)")
    for text, ok in checks():
        ok_all &= ok
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {text}")
    print("\nRésultat :", "tous les contrôles passent" if ok_all else "au moins un contrôle échoue")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
