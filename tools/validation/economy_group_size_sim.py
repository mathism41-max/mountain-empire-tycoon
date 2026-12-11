"""Taille des groupes de skieurs et dépense par personne après le passage ×100 (DEC-126, PRIX_REALISTES §4).

Propriétaire : game-economy-designer. Relecteur : lead-luau-developer.
Lancement (racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_group_size_sim.py [-v]   (≈ 1 min)

Ce script ne change AUCUNE valeur : il découpe la recette existante en deux morceaux pour l'affichage.
  recette d'un skieur visible = (clients du groupe G) × (dépense d'une personne pour son séjour P)
  - G = renommée × quartiers × affluence (points des niveaux sans fin) × après-chalet : exactement les facteurs que
    la couche B multiplie (ARGENT_QUI_ACCELERE §17 : « multiplicateur de clients par skieur visible »).
    G = 1 au palier 0 (« Vestiges de Steve ») : le skieur est seul (DEC-126, créateur).
  - P = couche de base validée (prix des clients × 100), divisée par les clients servis par minute de la couche de
    base (V4_SERVED de l'accueil, puis la loi illustrative economy_accel_sim.visible, plafond 230).
La recette (G × P × clients/min) est celle d'economy_curve_b_sim à l'arrondi près : contrôle 1.
Joueur central (glouton) d'economy_curve_b_sim, même calage (déterministe).
"""

from __future__ import annotations

import io
import os
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
VERBOSE = "-v" in sys.argv
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]
with redirect_stdout(io.StringIO()):
    import economy_curve_b_sim as CB  # noqa: E402
sys.argv = _saved_argv
A = CB.A

K = 100  # DEC-126 : facteur d'affichage (un entier sauvegardé = 1 €)

# Bornes de crédibilité (proposées, ordres de grandeur de PRIX_REALISTES §2, non vérifiés en ligne) pour une personne
# et un SÉJOUR d'une semaine : sans lit dans la station 400 à 1 500 € ; avec lits (auberges du village dès le
# palier 2, DEC-043 ; hôtel au palier 4) et services haut de gamme jusqu'à 10 000 €.
P_MIN_EUR, P_MAX_EUR_NO_BEDS, P_MAX_EUR = 400, 1_500, 10_000
BEDS_TIER = 2  # « Station du village » : le village ouvre (lits, gare), DEC-043

# Clientèle annoncée à chaque palier (affichage) : (nom, G maximal crédible pour ce nom, nombre affiché ?).
# Au-delà du palier 4, aucun nombre de personnes réel n'est crédible : on n'affiche plus de nombre (spec §4.4).
CLIENTELE = {
    0: ("seul", 1.0, True),
    1: ("duos et familles", 5.0, True),
    2: ("familles et clubs", 25.0, True),
    3: ("cars de clubs et de classes de neige", 60.0, True),
    4: ("trains de vacanciers", 750.0, True),
}
for _p in range(5, 11):
    CLIENTELE[_p] = ("la foule (renommée)", float("inf"), False)


def num(x, dec=1):
    """Nombre à la française : espace pour les milliers, virgule décimale."""
    return f"{x:,.{dec}f}".replace(",", " ").replace(".", ",")


def eur(x):
    return A.money_short(x * 100)


def clients_per_min(t):
    """Clients servis par minute dans la couche de base (accueil v4 puis loi illustrative, plafond 230)."""
    return float(A.V4_SERVED[int(t)]) if t < 25 else A.visible(t)


class Logged(CB.Player):
    """Joueur central d'economy_curve_b_sim ; la recette ne change qu'à l'achat : on note l'état après chaque achat."""

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.log = [(CB.CARNET_MIN, *self.parts())]

    def parts(self):
        base = self.m.base(self.n_station, self.owned_v)
        # DEC-144 : quartiers par l'arche (Model.visitors_q), et non plus par le palier.
        g = self.m.renown[self.tier] * self.m.visitors_q(self.tier, self.arch_level) * self.aff * self.ac_mult
        return base, g, self.tier, self.income() / self.eff

    def buy(self, o, t):
        super().buy(o, t)
        self._inc_cache = None
        self.log.append((t, *self.parts()))


def state_at(log, t):
    cur = log[0]
    for row in log:
        if row[0] <= t:
            cur = row
        else:
            break
    return cur


def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    cat = CB.build_catalogue()
    model = CB.Model(cat)
    with redirect_stdout(io.StringIO()):
        CB.calibrate_lambda(model)
    pl = Logged(model, 1.0, CB.DT_S).run(horizon=CB.T_END + 5)

    # 1. Identité de la recette (base × G = recette du simulateur de la courbe B) après chaque achat.
    worst = max(abs(b * g - inc) / inc for (_t, b, g, _p, inc) in pl.log)
    check("recette inchangée : base × G = recette d'economy_curve_b_sim après chaque achat (écart relatif < 1e-9)",
          worst < 1e-9, f"écart max {worst:.1e}")

    # 2. Seul au palier 0 ; le 1er groupe vient de la renommée du palier 1 (pas du temps qui passe).
    first_g = pl.log[0][2]
    check("palier 0 : un skieur visible = 1 personne jusqu'à la fin du Réveil ; le 1er groupe (palier 1) vient de la "
          "renommée seule", abs(first_g - model.mult[1]) < 1e-9 and model.mult[1] > 1,
          f"fin du Réveil {A.fmt_t(CB.CARNET_MIN)}, G au début du palier 1 = {num(first_g, 2)}")

    # 3. G ne baisse jamais (le groupe grandit avec la station, jamais l'inverse).
    gs = [row[2] for row in pl.log]
    drops = [i for i in range(1, len(gs)) if gs[i] < gs[i - 1] * (1 - 1e-12)]
    check("G ne diminue jamais avec les achats", not drops, f"{len(drops)} baisse(s)")

    # Dépense d'une personne pour son séjour, minute par minute (0 à 29 h).
    rows = []
    for t in range(0, CB.T_END + 1):
        if t < CB.CARNET_MIN:
            base, g, tier = CB.act(t), 1.0, 0
        else:
            _t, base, g, tier, _inc = state_at(pl.log, t)
        rows.append((t, tier, g, base * K / clients_per_min(t)))

    # 4 et 5. Dépense d'une personne crédible pour un séjour d'une semaine.
    p_all = [r[3] for r in rows]
    check(f"dépense d'une personne pour son séjour entre {num(P_MIN_EUR, 0)} € et {num(P_MAX_EUR, 0)} € de 0 à 29 h",
          P_MIN_EUR <= min(p_all) and max(p_all) <= P_MAX_EUR, f"min {eur(min(p_all))}, max {eur(max(p_all))}")
    no_beds = [r[3] for r in rows if r[1] < BEDS_TIER]
    check(f"avant le village (paliers 0 et 1, aucun lit) : séjour ≤ {num(P_MAX_EUR_NO_BEDS, 0)} €",
          max(no_beds) <= P_MAX_EUR_NO_BEDS, f"max {eur(max(no_beds))}")

    # 6. Nombre affiché crédible pour la clientèle annoncée (paliers 0 à 4).
    bad = []
    for p in range(0, 5):
        gmax = max((r[2] for r in rows if r[1] == p), default=0.0)
        if gmax > CLIENTELE[p][1] + 1e-9:
            bad.append(f"p{p} {num(gmax)} > {num(CLIENTELE[p][1], 0)}")
    check("paliers 0 à 4 : le nombre affiché reste crédible pour la clientèle annoncée (seul 1, familles ≤ 5, "
          "clubs ≤ 25, cars ≤ 60, trains ≤ 750)", not bad, "; ".join(bad) or "ok")

    # Tableau par palier.
    print("Groupes de skieurs et dépense d'une personne (joueur central, ×100, séjour d'une semaine)\n")
    print("  p  palier                    début    clients par skieur visible (G)   clientèle annoncée"
          "                     nombre        dépense d'une personne")
    starts = {0: 0.0}
    for p in range(1, 11):
        starts[p] = pl.tier_at.get(p, float("inf"))
    for p in range(0, 11):
        sel = [r for r in rows if r[1] == p]
        if not sel:
            continue
        shown = "affiché" if CLIENTELE[p][2] else "non affiché"
        print(f"  {p:<2} {CB.TIER_DEFS[p][0]:<25} {A.fmt_t(starts[p]):>7}   {num(sel[0][2]):>13} → {num(sel[-1][2]):>13}"
              f"   {CLIENTELE[p][0]:<38} {shown:<12}  {eur(sel[0][3]):>9} → {eur(sel[-1][3]):>9}")
    print()
    if VERBOSE:
        print("  repères   t   palier               G   dépense/personne   clients servis/min (base)")
        for t in (0, 5, 10, 12, 13, 20, 30, 45, 60, 90, 120, 180, 240, 300, 420, 600, 900, 1200, 1500, 1740):
            r = rows[t]
            print(f"       {A.fmt_t(t):>7}   {r[1]:>3}   {num(r[2]):>13}   {eur(r[3]):>14}   {num(clients_per_min(t)):>10}")
        print()

    print("Contrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print()
    if all(ok for ok, _n, _d in results):
        print("TOUS LES CONTRÔLES PASSENT")
        return 0
    print("DES CONTRÔLES ÉCHOUENT")
    return 1


if __name__ == "__main__":
    sys.exit(main())
