"""Simulation de progression de l'économie de la phase 1.

Propriétaire : economy-designer.
Usage (depuis la racine du projet) : py -I tools/validation/economy_sim.py

Lit les valeurs dans src/shared/Config/Economy.luau (expressions régulières simples,
le fichier doit garder son format : un niveau par ligne). Python 3 standard, sans dépendance.

Modèle (identique aux règles de docs/ECONOMY_DESIGN.md) :
- revenu/min = (revenu de base + somme des revenus des éléments) x produit des multiplicateurs ;
- versement toutes les IncomeIntervalSeconds : montant exact = revenu/min x intervalle / 60,
  crédit = partie entière, le reste fractionnaire est reporté au versement suivant ;
- un achat a lieu au premier versement où le solde couvre le coût (ou tout de suite si déjà couvert) ;
- tutoriel : le premier achat est toujours le guichet niveau 1.
Stratégies : gloutonne (meilleur gain de revenu/min par euro, puis cosmétiques), naïve (ordre de
la liste, élément par élément), naïve par niveaux (tous les niveaux 1 puis tous les niveaux 2),
et énumération exhaustive de tous les ordres d'achat possibles (modèle continu) pour détecter un
ordre dominant.
"""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / "src" / "shared" / "Config" / "Economy.luau"
TUTORIAL_FIRST = ("ticketBooth", 1)


# ---------------------------------------------------------------------------
# Lecture de la configuration Luau
# ---------------------------------------------------------------------------

def _scalar(text: str, key: str) -> float:
    match = re.search(rf"\b{key}\s*=\s*([0-9.]+)", text)
    if not match:
        raise SystemExit(f"Valeur introuvable dans Economy.luau : {key}")
    return float(match.group(1))


def load_config(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    order_block = re.search(r"ElementOrder\s*=\s*table\.freeze\(\{(.*?)\}\)", text, re.S)
    if not order_block:
        raise SystemExit("ElementOrder introuvable dans Economy.luau")
    order = re.findall(r'"(\w+)"', order_block.group(1))

    header_re = re.compile(
        r'(\w+)\s*=\s*table\.freeze\(\{\s*DisplayName\s*=\s*"([^"]+)",\s*Kind\s*=\s*"(\w+)"'
    )
    level_re = re.compile(
        r"\{\s*Cost\s*=\s*(\d+),\s*IncomePerMinute\s*=\s*(\d+)"
        r"(?:,\s*IncomeMultiplier\s*=\s*([0-9.]+))?\s*\}"
    )
    headers = list(header_re.finditer(text))
    elements = {}
    for idx, match in enumerate(headers):
        eid, name, kind = match.groups()
        end = headers[idx + 1].start() if idx + 1 < len(headers) else len(text)
        levels = [
            {"cost": int(c), "ipm": int(i), "mult": float(m) if m else 1.0}
            for c, i, m in level_re.findall(text[match.end():end])
        ]
        elements[eid] = {"name": name, "kind": kind, "levels": levels}

    if sorted(elements) != sorted(order):
        raise SystemExit(f"Éléments lus {sorted(elements)} != ElementOrder {sorted(order)}")
    for eid, el in elements.items():
        if not el["levels"]:
            raise SystemExit(f"Aucun niveau lu pour {eid}")

    return {
        "start": int(_scalar(text, "StartingBalance")),
        "base": _scalar(text, "BaseIncomePerMinute"),
        "interval": _scalar(text, "IncomeIntervalSeconds"),
        "offline_rate": _scalar(text, "Rate"),
        "offline_max": _scalar(text, "MaxSeconds"),
        "order": order,
        "elements": elements,
    }


# ---------------------------------------------------------------------------
# Modèle
# ---------------------------------------------------------------------------

def income_per_minute(cfg: dict, levels: dict) -> float:
    total, mult = cfg["base"], 1.0
    for eid, lvl in levels.items():
        if lvl > 0:
            data = cfg["elements"][eid]["levels"][lvl - 1]
            total += data["ipm"]
            mult *= data["mult"]
    return total * mult


def next_level(cfg: dict, levels: dict, eid: str):
    lvl = levels[eid]
    data = cfg["elements"][eid]["levels"]
    return (lvl + 1, data[lvl]) if lvl < len(data) else None


def all_purchases(cfg: dict) -> int:
    return sum(len(el["levels"]) for el in cfg["elements"].values())


def gain_after(cfg: dict, levels: dict, eid: str) -> float:
    after = dict(levels)
    after[eid] += 1
    return income_per_minute(cfg, after) - income_per_minute(cfg, levels)


def strategy_greedy(cfg: dict, levels: dict):
    best, best_score = None, -1.0
    for eid in cfg["order"]:
        nxt = next_level(cfg, levels, eid)
        if nxt is None or cfg["elements"][eid]["kind"] == "Cosmetic":
            continue
        score = gain_after(cfg, levels, eid) / nxt[1]["cost"]
        if score > best_score:
            best, best_score = eid, score
    if best is None:
        for eid in cfg["order"]:
            if next_level(cfg, levels, eid):
                return eid
    return best


def strategy_naive(cfg: dict, levels: dict):
    for eid in cfg["order"]:
        if next_level(cfg, levels, eid):
            return eid
    return None


def strategy_cheapest(cfg: dict, levels: dict):
    best, best_cost = None, math.inf
    for eid in cfg["order"]:
        nxt = next_level(cfg, levels, eid)
        if nxt and cfg["elements"][eid]["kind"] != "Cosmetic" and nxt[1]["cost"] < best_cost:
            best, best_cost = eid, nxt[1]["cost"]
    return best if best is not None else strategy_naive(cfg, levels)


def strategy_biggest_gain(cfg: dict, levels: dict):
    best, best_gain = None, -1.0
    for eid in cfg["order"]:
        nxt = next_level(cfg, levels, eid)
        if nxt and cfg["elements"][eid]["kind"] != "Cosmetic":
            gain = gain_after(cfg, levels, eid)
            if gain > best_gain:
                best, best_gain = eid, gain
    return best if best is not None else strategy_naive(cfg, levels)


def strategy_naive_by_level(cfg: dict, levels: dict):
    for wanted in (1, 2, 3):
        for eid in cfg["order"]:
            nxt = next_level(cfg, levels, eid)
            if nxt and nxt[0] == wanted:
                return eid
    return None


def simulate(cfg: dict, strategy) -> list[dict]:
    """Simulation par versements discrets (arrondi + report du reste)."""
    levels = {eid: 0 for eid in cfg["order"]}
    balance, carry, t, last_t = cfg["start"], 0.0, 0.0, 0.0
    log = []
    first = True
    while True:
        eid = TUTORIAL_FIRST[0] if first else strategy(cfg, levels)
        first = False
        if eid is None:
            break
        lvl, data = next_level(cfg, levels, eid)
        while balance < data["cost"]:
            t += cfg["interval"]
            exact = income_per_minute(cfg, levels) * cfg["interval"] / 60.0 + carry
            gained = math.floor(exact)
            carry = exact - gained
            balance += gained
        before = income_per_minute(cfg, levels)
        balance -= data["cost"]
        levels[eid] = lvl
        after = income_per_minute(cfg, levels)
        gain = after - before
        log.append({
            "t": t, "wait": t - last_t, "eid": eid, "lvl": lvl, "cost": data["cost"],
            "ipm_after": after, "payback": (data["cost"] / gain) if gain > 0 else None,
        })
        last_t = t
    return log


def enumerate_orders(cfg: dict):
    """Toutes les séquences d'achat valides (niveaux dans l'ordre, tutoriel en premier), modèle continu."""
    levels = {eid: 0 for eid in cfg["order"]}
    lvl1 = cfg["elements"][TUTORIAL_FIRST[0]]["levels"][0]
    levels[TUTORIAL_FIRST[0]] = 1
    results = []  # (temps total, séquence)
    seq = [TUTORIAL_FIRST[0]]

    def rec(t: float, balance: float):
        done = True
        ipm = income_per_minute(cfg, levels)
        for eid in cfg["order"]:
            nxt = next_level(cfg, levels, eid)
            if nxt is None:
                continue
            done = False
            cost = nxt[1]["cost"]
            wait = max(0.0, (cost - balance) / ipm * 60.0)
            levels[eid] += 1
            seq.append(eid)
            rec(t + wait, balance + wait / 60.0 * ipm - cost)
            seq.pop()
            levels[eid] -= 1
        if done:
            results.append((t, tuple(seq)))

    rec(0.0, cfg["start"] - lvl1["cost"])
    return results


# ---------------------------------------------------------------------------
# Affichage
# ---------------------------------------------------------------------------

def mmss(seconds: float) -> str:
    seconds = int(round(seconds))
    return f"{seconds // 60:3d} min {seconds % 60:02d} s"


def eur(value: float) -> str:
    return f"{int(round(value)):,}".replace(",", " ") + " €"


def print_run(cfg: dict, title: str, log: list[dict]) -> None:
    print(f"\n=== {title} ===")
    print(f"{'#':>2}  {'achat':<28} {'coût':>9}  {'attente':>12}  {'instant':>12}  {'€/min après':>11}  {'rentab.':>9}")
    for i, row in enumerate(log, 1):
        name = f"{cfg['elements'][row['eid']]['name']} N{row['lvl']}"
        pb = f"{row['payback']:6.1f} min" if row["payback"] else "  cosmét."
        print(f"{i:>2}  {name:<28} {eur(row['cost']):>9}  {mmss(row['wait'])}  {mmss(row['t'])}  "
              f"{row['ipm_after']:11.1f}  {pb:>9}")
    waits = [r["wait"] for r in log[1:]]
    first_paid = next((r for r in log[1:] if r["wait"] > 0), None)
    print(f"Total : {mmss(log[-1]['t'])} | attente max entre achats : {mmss(max(waits))} | "
          f"premier achat financé par le revenu : {mmss(first_paid['t']) if first_paid else 'n/a'}")


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    cfg = load_config(CONFIG_PATH)
    total_cost = sum(l["cost"] for el in cfg["elements"].values() for l in el["levels"])
    full = {eid: len(el["levels"]) for eid, el in cfg["elements"].items()}
    print(f"Config : {CONFIG_PATH.relative_to(ROOT)}")
    print(f"Départ {eur(cfg['start'])} | base {cfg['base']:.0f} €/min | versement toutes les {cfg['interval']:.0f} s | "
          f"hors ligne {cfg['offline_rate']:.0%} plafonné à {cfg['offline_max'] / 3600:.1f} h")
    print(f"{all_purchases(cfg)} achats, coût total {eur(total_cost)}, revenu final {income_per_minute(cfg, full):.1f} €/min")

    print("\n=== Rentabilité propre de chaque niveau (gain de revenu / coût) ===")
    for eid in cfg["order"]:
        el = cfg["elements"][eid]
        for i, l in enumerate(el["levels"], 1):
            if el["kind"] == "Income":
                prev = el["levels"][i - 2]["ipm"] if i > 1 else 0
                print(f"  {el['name']} N{i:<2} coût {eur(l['cost']):>9}  +{l['ipm'] - prev:4d} €/min  "
                      f"rentabilisé en {l['cost'] / (l['ipm'] - prev):5.1f} min")
            elif el["kind"] == "Multiplier":
                prev = el["levels"][i - 2]["mult"] if i > 1 else 1.0
                print(f"  {el['name']} N{i:<2} coût {eur(l['cost']):>9}  x{l['mult']:.2f}  "
                      f"rentable si revenu > {l['cost'] / 30 / (l['mult'] / prev - 1):6.0f} €/min avant (30 min)")

    runs = {
        "Gloutonne (meilleur gain/€)": simulate(cfg, strategy_greedy),
        "Naïve (ordre de la liste, élément par élément)": simulate(cfg, strategy_naive),
        "Naïve par niveaux (tous les N1 puis tous les N2)": simulate(cfg, strategy_naive_by_level),
        "Moins cher d'abord": simulate(cfg, strategy_cheapest),
        "Plus gros gain de revenu d'abord": simulate(cfg, strategy_biggest_gain),
    }
    for title, log in runs.items():
        print_run(cfg, title, log)

    results = enumerate_orders(cfg)
    results.sort()
    times = [r[0] for r in results]
    n = len(times)
    best_t = times[0]
    within5 = sum(1 for x in times if x <= best_t * 1.05) / n
    within10 = sum(1 for x in times if x <= best_t * 1.10) / n
    print(f"\n=== Tous les ordres d'achat possibles ({n} ordres, modèle continu) ===")
    print(f"Meilleur {mmss(best_t)} | 10e centile {mmss(times[n // 10])} | médiane {mmss(times[n // 2])} | "
          f"90e centile {mmss(times[9 * n // 10])} | pire {mmss(times[-1])}")
    print(f"Ordres à moins de 5 % du meilleur : {within5:.1%} | à moins de 10 % : {within10:.1%}")
    names = lambda s: " > ".join(s)  # noqa: E731
    print(f"Meilleur ordre : {names(results[0][1])}")
    print(f"Pire ordre     : {names(results[-1][1])}")
    near = [seq for t, seq in results if t <= best_t * 1.05]
    print(f"Débuts distincts (5 premiers achats) parmi les ordres à moins de 5 % : {len({s[:5] for s in near})}")
    print("5 meilleurs ordres :")
    for t, seq in results[:5]:
        print(f"  {mmss(t)}  {names(seq)}")
    for title, log in runs.items():
        t = log[-1]["t"]
        print(f"  {title} : {mmss(t)} ({(t / best_t - 1):+.1%} vs meilleur)")

    print("\n=== Revenus hors ligne (absence >= plafond) ===")
    greedy = runs["Gloutonne (meilleur gain/€)"]
    for minute in (5, 15, 30, 45):
        lv = {eid: 0 for eid in cfg["order"]}
        for row in greedy:
            if row["t"] <= minute * 60:
                lv[row["eid"]] = row["lvl"]
        ipm = income_per_minute(cfg, lv)
        gain = math.floor(cfg["offline_max"] / 60 * ipm * cfg["offline_rate"])
        print(f"  Départ après {minute:2d} min de jeu (glouton) : {ipm:6.1f} €/min -> {eur(gain):>10} "
              f"(= {gain / ipm:5.1f} min de jeu actif)")
    ipm = income_per_minute(cfg, full)
    gain = math.floor(cfg["offline_max"] / 60 * ipm * cfg["offline_rate"])
    print(f"  Station entièrement rénovée : {ipm:6.1f} €/min -> {eur(gain):>10}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
