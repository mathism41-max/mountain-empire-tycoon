"""Prix du début de la « nouvelle boucle du début » (lot 5, 2026-12-17) : rejoue la boucle seconde par seconde.

Écrit par le Lead Luau Developer à la demande du Studio Director (zone du game-economy-designer : à relire par lui).
Lancement (racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_handson_start_sim.py

Ce que le script fait :
  1. lit src/shared/Config/HandsOnStart.luau (lecture seule) et vérifie que la Config est EXACTEMENT la proposition
     ci-dessous (PROPOSAL) : un écart est un échec ;
  2. rejoue la boucle (mêmes règles que Utilities/HandsOnRules : arrivées, groupes, tampon, skis, arrondi) avec un
     joueur qui achète dès qu'il peut, dans l'ordre de déblocage ;
  3. imprime l'heure de chaque achat, l'écart avec le précédent et les €/s après l'achat ;
  4. contrôle le rythme visé (un achat toutes les 50 à 70 s en moyenne avant Léa, Léa vers 7 à 8 min).

Modèle du joueur (hypothèses, PAS dans la Config) : il tamponne REACT s après l'arrivée du client à la fenêtre ; un
aller-retour au râtelier dure TRIP s (TRIP_NEAR avec le 2e râtelier) ; il achète au PC à la seconde où il a l'argent.
Unités : 1 = 1 € (Config/MoneyDisplay.UnitsPerEuro = 1), montants entiers.
"""

from __future__ import annotations

import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONFIG = os.path.join(ROOT, "src", "shared", "Config", "HandsOnStart.luau")

# Proposition du lot 5 (note du Studio Director du 17/12). La Config doit lui être égale.
PROPOSAL = {
    "StampCents": 25,
    "SkisCents": 35,
    "ArrivalSeconds": 20,
    "GroupAfterSeconds": 240,
    "GroupSize": 2,
    "LeaGroupSize": 3,
    "WalkInSeconds": 4,
    "AfterSlopeArrivalSeconds": 6,
    "SlopePriceCents": 0,
    "CarryPairs": 2,
    "CarryPairsMax": 4,
    "GreenBCents": 180,
    "GreenBFactor": 1.5,
    "Carry4Cents": 250,
    "NewSkisCents": 290,
    "NewSkisFactor": 1.4,
    "Rack2Cents": 360,
    "LeaUnlockServed": 20,
    "LeaHireCents": 1300,
    "LeaLevels": 5,
    "LeaForfaitStepCents": 10,
    "LeaStampSeconds": 2.5,
    "GreenCCents": 1200,
    "GreenCFactor": 1.35,
    "GreenCAfterLeaLevel": 1,
}
PROPOSAL_TRAIN = [920, 1500, 1900, 2100, 2400]
PROPOSAL_ORDER = ["GreenB", "Carry4", "NewSkis", "Rack2"]

# Hypothèses du joueur (secondes).
REACT = 2.0
TRIP = 8.0
TRIP_NEAR = 5.0
HORIZON = 30 * 60


def read_config() -> tuple[dict[str, float], list[int], list[str]]:
    with open(CONFIG, encoding="utf-8") as handle:
        text = handle.read()
    body = text.split("local Config: HandsOnStartConfig = table.freeze({", 1)[1]
    values: dict[str, float] = {}
    for name, raw in re.findall(r"^\t(\w+) = ([\d_\.]+),", body, flags=re.M):
        values[name] = float(raw.replace("_", ""))
    train = re.search(r"LeaTrainPrices = table\.freeze\(\{([^}]*)\}\)", body)
    order = re.search(r"ShopOrder = table\.freeze\(\{([^}]*)\}\)", body)
    prices = [int(x.replace("_", "")) for x in re.findall(r"[\d_]+", train.group(1))] if train else []
    ids = re.findall(r'"(\w+)"', order.group(1)) if order else []
    return values, prices, ids


def half_up(value: float) -> int:
    """Même arrondi que HandsOnRules : la moitié vers le haut, un millionième de marge pour la virgule flottante."""
    return math.floor(value + 0.5 + 1e-6)


def stamp_each(c: dict[str, float], bought: set[str], level: int) -> int:
    factor = (c["GreenBFactor"] if "GreenB" in bought else 1) * (c["GreenCFactor"] if "GreenC" in bought else 1)
    return half_up((c["StampCents"] + c["LeaForfaitStepCents"] * level) * factor)


def skis_each(c: dict[str, float], bought: set[str]) -> int:
    factor = (c["GreenBFactor"] if "GreenB" in bought else 1) * (c["GreenCFactor"] if "GreenC" in bought else 1)
    return half_up(c["SkisCents"] * (c["NewSkisFactor"] if "NewSkis" in bought else 1) * factor)


def clock(seconds: float) -> str:
    return f"{int(seconds // 60)}:{int(seconds % 60):02d}"


def simulate(c: dict[str, float], train: list[int], order: list[str]) -> list[tuple[str, int, int, float, int]]:
    bought: set[str] = set()
    hired = False
    level = 0
    served = 0
    balance = 0
    pending: list[tuple[float, str]] = []  # (heure, "stamp" | "skis") : paiements à venir
    next_arrival = c["AfterSlopeArrivalSeconds"]
    buys: list[tuple[str, int, int, float, int]] = []  # (nom, prix, heure, €/s après, par client après)

    def rate(now: int) -> tuple[float, int]:
        group = c["LeaGroupSize"] if hired else (c["GroupSize"] if now >= c["GroupAfterSeconds"] else 1)
        per_client = stamp_each(c, bought, level) + skis_each(c, bought)
        return group * per_client / c["ArrivalSeconds"], per_client

    def next_buy() -> tuple[str, int] | None:
        # Décision du créateur du 17/12 : Léa est achetable dès le 20e client servi, liste de la Carte finie ou non.
        # Le joueur simulé prend d'abord l'achat de la Carte s'il peut le payer, sinon Léa dès qu'il a son prix.
        lea = ("Léa (embauche)", int(c["LeaHireCents"])) if not hired and served >= c["LeaUnlockServed"] else None
        for item in order:
            if item not in bought:
                price = int(c[item + "Cents"])
                if lea is not None and balance < price and balance >= lea[1]:
                    return lea
                return item, price
        if not hired:
            return lea
        if level >= c["GreenCAfterLeaLevel"] and "GreenC" not in bought:
            return "GreenC", int(c["GreenCCents"])
        if level < c["LeaLevels"]:
            return f"Léa niveau {level + 1}", train[level]
        return None

    for t in range(0, HORIZON + 1):
        # Arrivée d'un groupe (la file de 6 places n'est jamais pleine à ce rythme : contrôlé plus bas).
        if t >= next_arrival:
            group = int(c["LeaGroupSize"]) if hired else (int(c["GroupSize"]) if t >= c["GroupAfterSeconds"] else 1)
            at_window = t + c["WalkInSeconds"]
            stamp_at = at_window + (c["LeaStampSeconds"] if hired else REACT)
            carry = int(c["CarryPairsMax"]) if "Carry4" in bought else int(c["CarryPairs"])
            trip = TRIP_NEAR if "Rack2" in bought else TRIP
            for k in range(group):
                pending.append((stamp_at, "stamp"))
                pending.append((stamp_at + trip * (k // carry + 1), "skis"))
            next_arrival = t + c["ArrivalSeconds"]
        due = [p for p in pending if p[0] <= t]
        pending = [p for p in pending if p[0] > t]
        for _, kind in due:
            if kind == "stamp":
                balance += stamp_each(c, bought, level)
            else:
                balance += skis_each(c, bought)
                if not hired:
                    served += 1  # le compteur ne compte que les clients servis en entier par le joueur
        # Achats : dès que possible, dans l'ordre.
        while True:
            offer = next_buy()
            if offer is None or balance < offer[1]:
                break
            name, price = offer
            balance -= price
            if name == "Léa (embauche)":
                hired = True
            elif name.startswith("Léa niveau"):
                level += 1
            else:
                bought.add(name)
            per_second, per_client = rate(t)
            buys.append((name, price, t, per_second, per_client))
    return buys


def main() -> int:
    values, train, order = read_config()
    failures: list[str] = []

    print("== 1. Config = proposition ==")
    for name, wanted in PROPOSAL.items():
        got = values.get(name)
        ok = got is not None and abs(got - wanted) < 1e-9
        print(f"  {'ok ' if ok else 'ÉCART'} {name} : Config {got}, proposition {wanted}")
        if not ok:
            failures.append(f"Config.{name} = {got}, attendu {wanted}")
    for label, got_list, wanted_list in (
        ("LeaTrainPrices", train, PROPOSAL_TRAIN),
        ("ShopOrder", order, PROPOSAL_ORDER),
    ):
        ok = got_list == wanted_list
        print(f"  {'ok ' if ok else 'ÉCART'} {label} : Config {got_list}, proposition {wanted_list}")
        if not ok:
            failures.append(f"Config.{label} = {got_list}, attendu {wanted_list}")
    if failures:
        print("\nÉCHEC : la Config ne correspond pas à la proposition simulée.")
        return 1

    print("\n== 2. Ce que paie un client (arrondi au plus proche, par part) ==")
    steps = [
        ("départ", set(), 0),
        ("+ verte B", {"GreenB"}, 0),
        ("+ skis neufs", {"GreenB", "NewSkis"}, 0),
        ("+ Léa niveau 1", {"GreenB", "NewSkis"}, 1),
        ("+ verte C", {"GreenB", "NewSkis", "GreenC"}, 1),
        ("+ Léa niveau 5", {"GreenB", "NewSkis", "GreenC"}, 5),
    ]
    for label, bought, level in steps:
        s, k = stamp_each(values, bought, level), skis_each(values, bought)
        print(f"  {label:<16} forfait {s:>3} € + skis {k:>3} € = {s + k:>3} € par client")

    print("\n== 3. Heure de chaque achat (0:00 = la 1re piste est posée) ==")
    print(f"  hypothèses du joueur : tampon {REACT:.0f} s après l'arrivée, aller-retour au râtelier {TRIP:.0f} s")
    print(f"  ({TRIP_NEAR:.0f} s avec le 2e râtelier), achat à la seconde où l'argent est là")
    buys = simulate(values, train, order)
    previous = 0
    for name, price, at, per_second, per_client in buys:
        print(
            f"  {clock(at):>5}  (+{at - previous:>3} s)  {name:<16} {price:>5} €   "
            f"-> {per_client:>3} € par client, {per_second:5.2f} €/s"
        )
        previous = at

    print("\n== 4. Contrôles ==")
    names = [b[0] for b in buys]
    expected = PROPOSAL_ORDER + ["Léa (embauche)", "Léa niveau 1", "GreenC"] + [f"Léa niveau {n}" for n in range(2, 6)]

    def check(ok: bool, text: str) -> None:
        print(f"  {'ok ' if ok else 'ÉCHEC'} {text}")
        if not ok:
            failures.append(text)

    check(names == expected, f"ordre des achats : {names}")
    by_name = {b[0]: b[2] for b in buys}
    early = [by_name[n] for n in PROPOSAL_ORDER if n in by_name]
    if len(early) == len(PROPOSAL_ORDER):
        gaps = [early[0]] + [b - a for a, b in zip(early, early[1:])]
        mean = sum(gaps) / len(gaps)
        check(50 <= mean <= 70, f"avant Léa : un achat toutes les {mean:.0f} s en moyenne (visé 50 à 70) ; écarts {gaps}")
        check(max(gaps) <= 90, f"avant Léa : jamais plus de 90 s sans achat (pire écart {max(gaps)} s)")
    hire = by_name.get("Léa (embauche)")
    check(hire is not None and 5.5 * 60 <= hire <= 6.5 * 60, f"Léa embauchée à {clock(hire) if hire else '?'} (visé 5:30 à 6:30, soit vers 8 min de partie : 2 min avant la piste ; créateur, 2026-12-19)")
    check(
        all(stamp_each(values, set(), n) == values["StampCents"] + values["LeaForfaitStepCents"] * n for n in range(6)),
        "chaque niveau de Léa : +10 € par forfait, avant les multiplicateurs",
    )
    # File : quand Léa arrive, le joueur porte déjà 4 paires et a le 2e râtelier (ordre de déblocage) : un groupe de
    # Léa doit être servi avant l'arrivée suivante, sinon la file de 6 places finit par se remplir.
    worst = (
        values["WalkInSeconds"]
        + values["LeaStampSeconds"]
        + TRIP_NEAR * math.ceil(values["LeaGroupSize"] / values["CarryPairsMax"])
    )
    check(worst <= values["ArrivalSeconds"], f"un groupe de Léa est servi en {worst:.1f} s (arrivées toutes les 20 s)")
    gaps_all = [b[2] - a[2] for a, b in zip(buys, buys[1:])]
    print(f"  note : plus long temps sans achat sur toute la liste : {max(gaps_all)} s (entre le 2e râtelier et Léa)")

    print()
    if failures:
        print(f"ÉCHEC : {len(failures)} contrôle(s) en échec.")
        return 1
    print("TOUS LES CONTRÔLES PASSENT")
    return 0


if __name__ == "__main__":
    sys.exit(main())
