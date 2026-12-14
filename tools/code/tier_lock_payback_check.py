"""Contrôle du test PS5 du 14/12 (option A cachée) : remboursement des clés de l'échelle quand elles deviennent achetables.

Propriétaire : lead-luau-developer. LECTURE SEULE : rejoue la simulation officielle (tools/validation/economy_multiplicative_sim.py,
joueur « moyen », Config/EconomyMult inchangée) et ne modifie rien.
Usage (racine du dépôt) : py -3 -I -X utf8 tools/code/tier_lock_payback_check.py [-v]

Règle du créateur (14/12) : une clé dont le palier n'est pas ouvert n'est ni vendue ni affichée. Contrôles :
  C1 (au moment de l'achat) : chaque clé se rembourse en <= 5 min aux €/s du simulateur juste avant son achat
     (remboursement = prix / €/s ajoutés, comme measure_171).
  C2 (à l'ouverture du palier, INFORMATION) : remboursement de chaque clé du palier aux €/s de l'ouverture ; les clés
     tardives d'un palier ne se remboursent pas en 5 min à l'ouverture (elles sont faites pour la fin du palier).
Code de sortie : 1 si C1 échoue.
"""
from __future__ import annotations

import importlib.util
import io
import os
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
LIMIT_S = 300.0
VERBOSE = "-v" in sys.argv


def load_sim():
    path = os.path.join(ROOT, "tools", "validation", "economy_multiplicative_sim.py")
    spec = importlib.util.spec_from_file_location("economy_multiplicative_sim", path)
    mod = importlib.util.module_from_spec(spec)
    saved = sys.argv
    sys.argv = [path]
    try:
        with redirect_stdout(io.StringIO()):
            spec.loader.exec_module(mod)
    finally:
        sys.argv = saved
    return mod


def main() -> int:
    sim_mod = load_sim()
    with redirect_stdout(io.StringIO()):
        cfg = sim_mod.gen_objects()
    items = sim_mod.items_from_objects(cfg)
    pre_n = len(sim_mod.pal0_items()[0])
    run = sim_mod.simulate_171(items, sim_mod.PROFILES171["moyen"])
    buys = run["buys"]
    # Étiquettes dans l'ordre de items_from_objects : ouvreur, extras, puis les clés du palier.
    labels = []
    for t in cfg["tiers"]:
        labels.append((t["tier"], t["opener_key"], "ouvreur"))
        for e in t.get("extras", []):
            labels.append((t["tier"], e.get("key", "extra"), "hors échelle"))
        for k in t["keys"]:
            labels.append((t["tier"], k, "achat"))
    worst, over, count = 0.0, [], 0
    opening = {}
    for (tier, key, kind), b in zip(labels, buys[pre_n:]):
        t, price, gain = b[0], b[1], b[2]
        opening.setdefault(tier, t)
        if kind != "achat" or gain <= 0:
            continue
        count += 1
        pay = price / gain
        worst = max(worst, pay)
        if pay > LIMIT_S:
            over.append((tier, key, t, pay))
        if VERBOSE:
            print(f"  P{tier} {key:<32} {sim_mod.hms(t)} prix {sim_mod.fmt(price):>8} remboursé en {pay / 60:5.2f} min")
    ok = not over
    print(f"[{'OK' if ok else 'ÉCHEC'}] C1. au moment de l'achat (moyen) : {count} clés, pire remboursement {worst / 60:.2f} min, "
          f"{len(over)} au-delà de 5 min" + ("" if ok else " : " + ", ".join(f"P{a} {k} ({p / 60:.1f} min à {sim_mod.hms(t)})" for a, k, t, p in over[:12])))
    print("INFORMATION C2. à l'ouverture de chaque palier, clés qui se remboursent en <= 5 min aux €/s de l'ouverture :")
    for t in cfg["tiers"]:
        p = t["tier"]
        t_open = opening.get(p)
        if t_open is None:
            continue
        eps = sim_mod.eps_at(run["pts"], t_open)
        fits = sum(1 for k, price in zip(t["keys"], t["prices"]) if price / (eps * max(1e-9, t["real"])) <= LIMIT_S)
        print(f"  P{p} ouvert à {sim_mod.hms(t_open)} ({sim_mod.fmt(eps)} €/s) : {fits} / {len(t['keys'])}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
