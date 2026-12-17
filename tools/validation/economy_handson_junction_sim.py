"""Raccord du nouveau début (boucle à la main, HandsOnStart) avec la suite du jeu (paliers 1 à 7) — SIMULATION SEULEMENT.

Décision de Mathis (17/12 18h06) : option B = on garde le nouveau début tel quel et on recale les prix de toute la suite
sur son rythme (pas de saut x13 à la jonction). L'option C (gros coup de pouce de l'hôtel) viendra plus tard.
Ce script ne touche à aucune Config : il part de la Config générée (economy_flux_sim.build_cfg, = EconomyMult) et compare
des variantes de recalage.

Jonction (mesures des simulateurs existants) :
  * nouveau début : economy_handson_start_sim.py, 37,65 €/s après Léa niveau 5, à 13:53 après la pose de la 1re piste ;
    + INTRO_S (cinématique, réparation du boulon, 1er client : estimation, à mesurer en Play) ;
  * ancien palier 0 : ems.pal0_items(), 480 €/s à 6:20. Facteur K = 480 / 37,65 = 12,75.

Variantes :
  A  « tout divisé » : tous les prix des paliers 1 à 7 (ouvreurs, étages du chalet compris) / K, et le plafond du guichet / K.
     Même jeu, mêmes écarts entre achats, chiffres 12,75 fois plus petits pour toujours.
  B  « rattrapage lent » : chaque achat gagne un petit bonus en plus (le même pour tous : la règle « jamais en baisse » tient),
     calé pour rattraper K sur tous les achats ; les prix montent du même pas (achat n : prix / K^(1 - n/N)).
     On part petit, on finit avec les mêmes chiffres qu'aujourd'hui.
  C  « rattrapage au palier bleu » : même idée, mais K est rattrapé à la fin des paliers 1 à 3 (vert + 1er bleu).
Commande : py -3 -I -X utf8 tools/validation/economy_handson_junction_sim.py
"""
from __future__ import annotations

import copy
import math
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_saved = sys.argv
sys.argv = [sys.argv[0]]
import economy_flux_sim as fx  # noqa: E402
import economy_multiplicative_sim as ems  # noqa: E402

sys.argv = _saved

HANDSON_END_S = 13 * 60 + 53   # economy_handson_start_sim : Léa niveau 5 (0:00 = 1re piste posée)
HANDSON_EPS = 37.65
INTRO_S = 60.0                 # avant la 1re piste : cinématique ~20 s, boulon, 1er client (estimation)
OLD_END_EPS = ems.pal0_items()[2]
K = OLD_END_EPS / HANDSON_EPS
MARKS = (10, 15, 20, 30, 45, 60, 90)


def scaled(cfg, catch_tiers):
    """Copie de la Config : prix / K^(1 - n/N) et bonus x K^(1/N) sur les N achats des paliers <= catch_tiers (0 = variante A)."""
    c = copy.deepcopy(cfg)
    tiers = c["tiers"]
    zone = [t for t in tiers if catch_tiers and t["tier"] <= catch_tiers]
    N = sum(t["count"] + (1 if t["opener"] > 0 else 0) for t in zone)
    extra = K ** (1.0 / N) if N else 1.0
    n = 0
    floors = {(f["tier"], f["rank"]): f for f in c.get("chalet", [])}
    for t in tiers:
        inzone = t in zone
        def s():
            if not catch_tiers:
                return 1.0 / K
            return K ** -(1.0 - min(n, N) / N) if N else 1.0
        if t["opener"] > 0:
            t["opener"] = ems.sig3(t["opener"] * s())
            if inzone:
                n += 1
        for i, key in enumerate(t["keys"]):
            t["prices"][i] = ems.sig3(t["prices"][i] * s())
            if inzone:
                t["gains"][key] = (1 + t["gains"][key]) * extra - 1
                n += 1
            f = floors.get((t["tier"], i + 1))
            if f:
                f["price"] = ems.sig3(f["price"] * s())
    return c, extra


def run(cfg, delay, hoard):
    ems.T0_START_S, ems.R_START = INTRO_S + HANDSON_END_S, HANDSON_EPS
    real = ems.pal0_items
    ems.pal0_items = lambda: ([], INTRO_S + HANDSON_END_S, HANDSON_EPS)
    try:
        return fx.simulate_cfg(cfg, delay, hoard, cap_scale=1.0 / K, horizon=3 * 3600.0)
    finally:
        ems.pal0_items = real


def tier_starts(o):
    out, seen = {}, set()
    for b in o["buys"]:
        if b[3] not in seen:
            seen.add(b[3])
            out[b[3]] = b[0]
    return out


def main():
    base = fx.build_cfg()
    print(f"Jonction : nouveau début {HANDSON_EPS} €/s à {fx.hms(INTRO_S + HANDSON_END_S)} ; ancien palier 0 {OLD_END_EPS:.0f} €/s"
          f" à {fx.hms(ems.pal0_items()[1])} ; K = {K:.2f}\n")
    print("Référence (jeu actuel, ancien début, joueur moyen) :")
    o = fx.simulate_cfg(base, 8.0, 1.0)
    print("   " + "  ".join(f"{m:>3} min {fx.fmt(fx.eps_at(o['pts'], m * 60)):>8}" for m in MARKS) + f" | fin {fx.hms(o['end'])}")
    variants = (("A tout divisé par K", 0), ("B rattrapage lent (paliers 1 à 7)", 7), ("C rattrapage au bleu (paliers 1 à 3)", 3))
    ok_all = True
    for name, catch in variants:
        cfg, extra = scaled(base, catch)
        print(f"\n{name} : bonus en plus par achat x{extra:.4f}")
        for t in cfg["tiers"]:
            g = [t["gains"][k] for k in t["keys"]]
            print(f"   palier {t['tier']} : {t['count']} achats, bonus +{g[0] * 100:.1f} % -> +{g[-1] * 100:.1f} %,"
                  f" prix {fx.fmt(t['prices'][0])} -> {fx.fmt(t['prices'][-1])} €")
        for pname, (delay, hoard) in fx.PROFILES.items():
            o = run(cfg, delay, hoard)
            row = "  ".join(f"{m:>3} min {fx.fmt(fx.eps_at(o['pts'], m * 60)):>8}" for m in MARKS)
            ts = tier_starts(o)
            print(f"  {pname[:6]} : {row} | fin {fx.hms(o['end']) if o['end'] else '> 3 h'}")
            print("           début des paliers : " + ", ".join(f"{p}:{fx.hms(t)}" for p, t in sorted(ts.items())))
            sel = [b for b in o["buys"] if b[3] >= 1 and b[2] > 0]
            pay = [b[1] / b[2] / 60 for b in sel]
            gaps = [y[0] - x[0] for x, y in zip(sel, sel[1:])]
            early = [y[0] - x[0] for x, y in zip(sel, sel[1:]) if x[0] < 30 * 60]
            print(f"           remboursement médian {statistics.median(pay):.1f} min, max {max(pay):.1f} min ;"
                  f" écart médian {statistics.median(gaps):.0f} s (avant 30 min : {statistics.median(early):.0f} s), max {max(gaps):.0f} s")
            if pname.startswith("moyen"):
                seq = [t["gains"][k] for t in cfg["tiers"] for k in t["keys"]]
                checks = [
                    ("jonction sans saut : 1er achat du palier 1 <= 4 min de recette", sel[0][1] / HANDSON_EPS / 60 <= 4.0),
                    ("bonus jamais en baisse (DEC-183, DEC-191)", all(b >= a - 1e-9 for a, b in zip(seq, seq[1:]))),
                    ("bonus entre +4 % et +12 %", all(0.04 <= x <= 0.12 for x in seq)),
                    ("fin du contenu (moyen) avant 1:45", o["end"] is not None and o["end"] <= 6300),
                    ("remboursement <= 7 min (moyen)", max(pay) <= 7.0),
                ]
                for cname, good in checks:
                    print(f"           [{'OK' if good else 'ÉCHEC'}] {cname}")
                    ok_all &= good if catch != 3 else True
    return 0


if __name__ == "__main__":
    sys.exit(main())
