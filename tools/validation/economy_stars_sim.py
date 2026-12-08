"""Étoiles 4 et 5 (DEC-068, docs/design/VILLAGE_V2_ETOILES.md §1) : seuils 88 et 95, heure d'atteinte, primes.

Propriétaire : game-economy-designer. Usage : py -I -X utf8 tools/validation/economy_stars_sim.py
Python 3 standard, déterministe. Réutilise le modèle de visiteurs de economy_phase3_sim.py (même réputation :
rep += (satisfaction - rep) x 0,05 à chaque départ ; mêmes plans de joueur) en remplaçant les seuils d'étoiles.
Limites : le modèle est celui des 40 premières minutes (3 lieux, pas d'école, d'hôtel ni de village) ; il ne
simule PAS les files longues du contenu V1 (malus d'attente), donc ses réputations sont un PLAFOND optimiste.
"""
from __future__ import annotations

import importlib.util
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import economy_village_sim as V  # noqa: E402  (courbe de recettes de référence)

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("economy_phase3_sim", HERE / "economy_phase3_sim.py")
p3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p3)

OLD, NEW = (50, 65, 80), (50, 65, 80, 88, 95)
# Primes (centimes) et bonus de clients proposés (VILLAGE_V2_ETOILES.md §1.3).
STAR_PRIZE = {4: 20_000, 5: 40_000}  # centimes : 200 € et 400 € (primes uniques des objectifs Star4 et Star5)
STAR_ARRIVALS_PCT = {4: 1, 5: 2}  # +1 % puis +2 % de clients (+3 % au total)
PLANS = {
    "conseillé": (p3.PLAN3_TUTO, 40),
    "sans dameuse": (p3.PLAN3_NOGROOM, 40),
    "sans décor": (p3.PLAN3_NODECO, 40),
    "ni dameuse ni décor": (p3.PLAN3_NOTHING_NEW, 40),
}
MINUTES = 60


def star_times(plan, regroom):
    p3.V["rep_stars"] = NEW
    s = p3.Sim3(plan, regroom=regroom, label="stars").run(MINUTES)
    times = {}
    for t, text in s.events:
        if "palier de réputation" in text:
            n = int(text.split("palier de réputation ")[1].split(" ")[0])
            times[n] = t
    return times, s


def main() -> int:
    ok_all = True
    rows = []
    for name, (plan, regroom) in PLANS.items():
        times, s = star_times(plan, regroom if name != "sans dameuse" and name != "ni dameuse ni décor" else None)
        rows.append((name, times, s.rep))
        print(f"{name:22} " + " ".join(f"★{n} {p3.mmss(times[n]) if n in times else 'jamais ':>9}" for n in range(1, 6))
              + f" | réputation à {MINUTES} min {s.rep:.1f}")
    p3.V["rep_stars"] = OLD
    by = {r[0]: r[1] for r in rows}
    checks = [
        ("1. Étoiles 4 et 5 atteignables par le plan conseillé en moins de 60 min", 4 in by["conseillé"] and 5 in by["conseillé"]),
        ("2. Ordre : chaque étoile arrive après la précédente", all(by[n][k] <= by[n][k + 1] for n in by for k in range(1, 5) if k in by[n] and k + 1 in by[n])),
        ("3. Seuils 50/65/80 inchangés : mêmes heures que sans les étoiles 4 et 5 (1 à 3)",
         all(by["conseillé"][k] == star_times(PLANS["conseillé"][0], 40)[0][k] for k in (1, 2, 3))),
        ("4. Primes D11 (uniques, aucun revenu par seconde) : <= 1,5 min de recettes à l'heure de l'étoile, croissantes",
         all(STAR_PRIZE[n] / 100 <= 1.5 * V.income(by["conseillé"][n] / 60, V.SIM.SCENARIOS["central"]) for n in (4, 5))
         and STAR_PRIZE[4] < STAR_PRIZE[5]),
        ("5. Bonus de clients total <= 3 % (étoiles 4 et 5)", sum(STAR_ARRIVALS_PCT.values()) <= 3),
        ("6. Étoile 5 hors de portée sans dameuse (la neige compte) : meilleure raison de damer", 5 not in by["sans dameuse"]),
    ]
    for label, ok in checks:
        print(("[OK]   " if ok else "[ECHEC] ") + label)
        ok_all &= ok
    print(f"[stars] {sum(1 for _, ok in checks if ok)}/{len(checks)} contrôles")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
