"""Garde-fou « earnRate » proportionnel au niveau : formule et vérification (2026-12-09).

Propriétaire : game-economy-designer. Référence : docs/design/ARBRE_COMPETENCES_XP.md §4 ter.
Usage : py -I -X utf8 tools/validation/economy_earnrate_guard_check.py
Python 3 standard, déterministe, LECTURE SEULE (réutilise skilltree_xp_sim et economy_upgrades_sim).

Constat : le serveur signale « Anomalie earnRate » pour un joueur légitime niveau 100 (718 € en moins de 60 s ;
seuil fixe Economy.Guards.EarnedPerMinuteWarnCents = 700 €). Le seuil fixe date de la phase 3 (12 primes + 55 €/min).

Formule (euros par fenêtre de 60 s, N = niveau du joueur) :
  R(N)     = 60 € × N                       recette de référence par minute (enveloppe haute des 3 scénarios)
  D(N)     = 15 € + 0,20 € × N              dépense d'un skieur (enveloppe haute), pour le car d'Émile
  pointe   = R(N) × A × F × Nu × H + 30 × D(N) × A × F
  seuil(N) = max(700 €, 1,25 × pointe + 580 €)
  A  = 1,45 arbre (retenu v2 complet : +44,1 %, economy_skilltree_feel_sim) ; F = 2 Fête (max(Fête, Coup de feu)) ;
  Nu = 1,20 nocturne (+20 % d'arrivées) ; H = 1,20 Heure de pointe (+20 % de capacité) ; 30 = car d'Émile ;
  580 € = toutes les primes en argent dans la même minute (raison du seuil fixe de la phase 3) ; marge 1,25.
Variante appliquée (conseillée) : un facteur ne compte que s'il est vrai pour ce joueur à cet instant
  (A = 1 + somme de ses gains d'arbre bornée à 0,45 ; F = multiplicateur de dépense en cours ; Nu, H, car : seulement
  si la signature est acquise). Cela garde le seuil serré pour une petite station.

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) :
 1. R(N) >= recette par minute des 3 scénarios (prudent, central, rapide) à chaque minute de 1 à 600.
 2. D(N) >= dépense par skieur servi des 3 scénarios à chaque minute de 25 à 600.
 3. A >= 1 + gain maximal de l'arbre retenu (44,1 %).
 4. seuil(100) > 718 € (le cas signalé ne déclenche plus) et seuil(N) >= 700 € partout (jamais plus strict).
 5. seuil(N) croît avec N.
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_upgrades_sim as US  # noqa: E402

R_PER_LEVEL = 60.0
D_BASE, D_PER_LEVEL = 15.0, 0.20
A_TREE, F_PARTY, NU_NIGHT, H_RUSH = 1.45, 2.0, 1.20, 1.20
BUS_SKIERS = 30
PRIMES = 580.0
MARGIN = 1.25
FLOOR = 700.0
TREE_MAX_GAIN = 0.441  # economy_skilltree_feel_sim : retenu DEC-074, 8 h et après
REPORTED = (100, 718.0)


def ref(n):
    return R_PER_LEVEL * n


def spend(n):
    return D_BASE + D_PER_LEVEL * n


def peak(n, a=A_TREE, f=F_PARTY, nu=NU_NIGHT, h=H_RUSH, bus=True):
    return ref(n) * a * f * nu * h + (BUS_SKIERS * spend(n) * a * f if bus else 0.0)


def threshold(n, **kw):
    return max(FLOOR, MARGIN * peak(n, **kw) + PRIMES)


def level_at(levels, t):
    lvl = 1
    for tb, lv in levels:
        if tb <= t:
            lvl = lv
        else:
            break
    return lvl


def main():
    results = []

    def chk(label, ok, detail=None):
        results.append(ok)
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {label}" + ("" if ok or detail is None else f" : {detail}"))

    print("Recette par minute (simulations) et niveau atteint")
    worst_r, worst_d = [], []
    for sc in ("prudent", "central", "rapide"):
        _, _, st, _ = SIM.simulate(sc)
        levels = st["levels_t"]
        row = []
        for m in range(1, 601):
            n = level_at(levels, m * 60)
            inc = US.income(m, SIM.SCENARIOS[sc])
            if inc > ref(n):
                worst_r.append((sc, m, n, round(inc), ref(n)))
            if m >= 25:
                per = inc / US.served_curve(m, SIM.SCENARIOS[sc])
                if per > spend(n):
                    worst_d.append((sc, m, n, round(per, 2), spend(n)))
            if m in (10, 25, 60, 180, 300, 600):
                row.append(f"{US.mmss(m * 60)} niv {n} : {inc:,.0f} €/min".replace(",", " "))
        print(f"  {sc:<8} " + " · ".join(row))

    print("\nSeuil earnRate (€ par 60 s)")
    print(f"  {'niveau':>6} {'R(N)':>8} {'max théorique':>14} {'seuil':>9}   {'sans Fête ni signature':>22}")
    for n in (1, 5, 10, 13, 24, 40, 50, 60, 100, 150, 200):
        low = threshold(n, f=1.0, nu=1.0, h=1.0, bus=False)
        print(f"  {n:>6} {ref(n):>8,.0f} {peak(n):>14,.0f} {threshold(n):>9,.0f}   {low:>22,.0f}".replace(",", " "))

    print("\nContrôles")
    chk("R(N) = 60 € × N couvre la recette des 3 scénarios (1 à 600 min)", not worst_r, worst_r[:3])
    chk("D(N) = 15 € + 0,20 € × N couvre la dépense par skieur (25 à 600 min)", not worst_d, worst_d[:3])
    chk(f"A = {A_TREE} couvre le gain maximal de l'arbre retenu (+{TREE_MAX_GAIN * 100:.1f} %)", A_TREE >= 1 + TREE_MAX_GAIN)
    n0, eur = REPORTED
    low100 = threshold(n0, a=1.0, f=1.0, nu=1.0, h=1.0, bus=False)
    chk(f"cas signalé : niveau {n0}, {eur:.0f} € < seuil le plus serré ({low100:.0f} €)", eur < low100)
    chk("seuil >= 700 € à tous les niveaux (jamais plus strict qu'aujourd'hui)",
        all(threshold(n, a=1.0, f=1.0, nu=1.0, h=1.0, bus=False) >= FLOOR for n in range(1, 301)))
    chk("seuil croissant avec le niveau", all(threshold(n + 1) >= threshold(n) for n in range(1, 300)))

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
