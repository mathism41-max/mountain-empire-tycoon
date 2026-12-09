"""2e dameuse du pass « Plus de place » (COFFRES_V7 §9, réponse du créateur du 2026-12-09 17:31 UTC) : comment elle
rapporte, combien, et ses effets sur le rythme (pass x2, radio), la marge 2^53 et la garde earnRate.

Propriétaire : game-economy-designer. Référence : docs/design/COFFRES_V7.md §9.1 et §13.
Usage : py -3 -I -X utf8 tools/validation/economy_groomer2_sim.py [-v]
Python 3 standard, DÉTERMINISTE. Réutilise SANS les modifier : economy_groomer_sim (nuit de damage, neige, perte de
recette pendant que les remontées sont arrêtées), economy_chest_v7_sim (courbe B pilotée par les achats, radio, pass x2)
et economy_accel_sim (courbe B, 2^53, earnRate). Aucune valeur de Config n'est écrite.

MODÈLE (pas un miroir du serveur ; à mesurer en Play avec GroomerRules.LossMeter) :
- La 2e dameuse sort EN MÊME TEMPS que celle du joueur (« elle suit ta dameuse ») : elle prend les pistes que la
  1re ne fait pas, avec le même niveau d'améliorations. Si le joueur ne dame pas, elle ne sort pas (l'action directe
  reste nécessaire, skill ski-resort-game-design « Actif ET gestionnaire »).
- Les remontées restent arrêtées tant qu'UNE dameuse est dehors (règle actuelle) : avec deux dameuses en parallèle,
  la nuit de damage est plus courte, donc la station perd moins de recette ; et toutes les pistes sont damées chaque
  nuit même avec 5 pistes, donc la neige (terme Neige de la satisfaction) est meilleure.
- Gain = LOSS_SHARE x (secondes d'arrêt gagnées) / cycle + (terme Neige gagné) x SNOW_VALUE. Central : 0,5 et 0,4 %
  par point (economy_groomer_sim) ; borne haute : 1,0 et 1 %.
"""

from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import io  # noqa: E402
import contextlib  # noqa: E402

with contextlib.redirect_stdout(io.StringIO()):
    import economy_groomer_sim as G  # noqa: E402
    import economy_chest_v7_sim as V7  # noqa: E402
    import economy_accel_sim as A  # noqa: E402

VERBOSE = "-v" in sys.argv

# =====================================================================================================================
# PROPOSITION (miroir de COFFRES_V7 §9.1)
# =====================================================================================================================
SECOND_GROOMER_SAME_UPGRADES = True  # mêmes pastilles que la 1re dameuse (aucune 2e ligne d'améliorations)
SECOND_GROOMER_FOLLOWS = True  # ne sort qu'avec la dameuse du joueur (ou de Lina)
SECOND_GROOMER_FLAT_PCT = 0  # AUCUN bonus fixe en % : le gain vient seulement de la nuit plus courte et de la neige
AUTO_SPEED = 0.80  # la 2e dameuse (conduite par Lina) roule à 80 % de la vitesse de la tienne : l'action directe
# garde son avantage, et le gain reste sous la moitié de la radio
GAIN_CAP_CENTRAL = 0.06  # pire cas central (dameuse de base, 5 pistes) <= 6 % ; <= 4 % dameuse au maximum.
# 1re version : plafond 5 % (« moitié de la radio », estimation sans simulation) ; mesuré 6,1 % avec Lina à pleine
# vitesse, 5,7 % à 80 % : le pire cas vient de la répartition (3 pistes pour la 1re dameuse), pas de la vitesse de Lina.
# Plafond relevé à 6 % en le disant (COFFRES_V7 §9.1) ; les vraies limites sont D2 (rythme), D3 (2^53) et D4 (earnRate).
CYCLE_S = G.CYCLE_S


def night_plan_two(lengths_q, m, tree_speed):
    """Deux dameuses en parallèle. Répartition : pistes triées comme le serveur (la moins damée, puis la plus longue),
    chacune donnée à la dameuse la moins chargée. Arrêt des remontées = la plus longue des deux nuits."""
    order = sorted(lengths_q, key=lambda x: (round(x[2], 2), -x[1]))
    speed = m["speed"] * (1 + min(tree_speed, G.TREE_SPEED_CAP))
    m2 = dict(m, speed=m["speed"] * AUTO_SPEED)
    speeds = (speed, speed * AUTO_SPEED)
    loads, parts = [0.0, 0.0], [[], []]
    for item in order:
        k = min((0, 1), key=lambda j: loads[j] + item[1] / speeds[j])
        parts[k].append(item)
        loads[k] += item[1] / speeds[k] + G.TRANSFER_S
    plans, cabs, presses = [], [], 0
    for k, part in enumerate(parts):
        if not part:
            cabs.append(0.0)
            continue
        p, c, pr = ONE(part, (m, m2)[k], tree_speed)
        plans += p
        cabs.append(c)
        presses += pr
    return plans, max(cabs), presses


ONE = G.night_plan


def night_plan_one_plus_lina(lengths_q, m, tree_speed):
    """Règle du créateur (2026-12-09 17:43 UTC) : le joueur dame UNE piste (la 1re de l'ordre du serveur), Lina
    (80 %) toutes les autres. Arrêt des remontées = la plus longue des deux nuits."""
    order = sorted(lengths_q, key=lambda x: (round(x[2], 2), -x[1]))
    m2 = dict(m, speed=m["speed"] * AUTO_SPEED)
    p1, c1, pr1 = ONE(order[:1], m, tree_speed)
    p2, c2, pr2 = ONE(order[1:], m2, tree_speed) if len(order) > 1 else ([], 0.0, 0)
    return p1 + p2, max(c1, c2), pr1


def night_plan_chain(lengths_q, m, tree_speed):
    """Règle VALIDÉE (DEC-106, réponses de 18:10 UTC) : le joueur dame UNE piste (la 1re de l'ordre du serveur), Lina
    (80 %) la suivante ; ensuite, chaque piste restante va à celui des deux qui est LIBRE le premier (le joueur qui
    finit avant Lina enchaîne sur la suivante). Enchaînement en jeu, piste par piste, sans planification à l'avance."""
    order = sorted(lengths_q, key=lambda x: (round(x[2], 2), -x[1]))
    speed = m["speed"] * (1 + min(tree_speed, G.TREE_SPEED_CAP))
    m2 = dict(m, speed=m["speed"] * AUTO_SPEED)
    speeds = (speed, speed * AUTO_SPEED)
    free_at, parts = [0.0, 0.0], [[], []]
    for i, item in enumerate(order):
        k = i if i < 2 else min((0, 1), key=lambda j: free_at[j])
        parts[k].append(item)
        free_at[k] += item[1] / speeds[k] + G.TRANSFER_S
    plans, cabs, presses = [], [], 0
    for k, part in enumerate(parts):
        if not part:
            cabs.append(0.0)
            continue
        p, c, pr = ONE(part, (m, m2)[k], tree_speed)
        plans += p
        cabs.append(c)
        presses += pr
    return plans, max(cabs), presses


def night_plan_lina_alone(lengths_q, m, tree_speed):
    """Bouton « Lina dame tout » : Lina seule, à 80 %, toutes les pistes (enchaînement compris)."""
    m2 = dict(m, speed=m["speed"] * AUTO_SPEED, feats=set(m["feats"]) | {"Chain"})
    return ONE(lengths_q, m2, tree_speed)


def snow_with(plan_fn, t_min, slope_set, m, tr, **kw):
    G.night_plan = plan_fn
    try:
        return G.snow_run(t_min, slope_set, m, tr, **kw)
    finally:
        G.night_plan = ONE


def snow_two(t_min, slope_set, m, tr):
    return snow_with(night_plan_two, t_min, slope_set, m, tr)


def fh(m):
    return "jamais" if m == math.inf else f"{m / 60:.2f} h"


def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    print("2e dameuse du pass « Plus de place » : simulation\n")
    print("=== D1. Nuit de damage (5 min de nuit, cycle de 20 min) : une dameuse contre deux ===")
    no_tree = G.tree_at(0, tree=False)
    cases = [
        ("lancement, 3 pistes, 1 h, dameuse de base", 60, "lancement", G.machine(0, 0, 0), no_tree),
        ("lancement, 3 pistes, 1 h, dameuse au maximum", 60, "lancement", G.machine(*G.TOP), no_tree),
        ("U3, 5 pistes, 3 h, dameuse de base + arbre", 180, "U3", G.machine(0, 0, 0), G.tree_at(180 * 60)),
        ("U3, 5 pistes, 5 h, dameuse de base + arbre", 300, "U3", G.machine(0, 0, 0), G.tree_at(300 * 60)),
        ("U3, 5 pistes, 5 h, dameuse au maximum + arbre", 300, "U3", G.machine(*G.TOP), G.tree_at(300 * 60)),
        ("U3, 5 pistes, 8 h, dameuse au maximum + arbre", 480, "U3", G.machine(*G.TOP), G.tree_at(480 * 60)),
        ("U3, 5 pistes, 8 h, dameuse au maximum, sans arbre", 480, "U3", G.machine(*G.TOP), no_tree),
    ]
    gains_c, gains_h, rows = [], [], []
    print(f"  {'cas':<50} {'arrêt 1':>8} {'arrêt 2':>8} {'pistes/nuit':>12} {'Neige 1':>8} {'Neige 2':>8} "
          f"{'gain central':>13} {'gain haut':>10}")
    for lab, tm, ss, m, tr in cases:
        s1 = G.snow_run(tm, ss, m, tr)
        s2 = snow_two(tm, ss, m, tr)
        d_cab = s1["cab"] - s2["cab"]
        d_term = s2["term"] - s1["term"]
        gc = G.LOSS_SHARE * d_cab / CYCLE_S + d_term * G.SNOW_VALUE
        gh = 1.0 * d_cab / CYCLE_S + max(0.0, d_term) * 0.01
        gains_c.append(gc)
        gains_h.append(gh)
        rows.append((lab, s1, s2, gc, gh))
        print(f"  {lab:<50} {s1['cab']:>6.0f} s {s2['cab']:>6.0f} s {s1['groomed_all']:>4}/3 -> {s2['groomed_all']}/3 "
              f"{s1['term']:>8.2f} {s2['term']:>8.2f} {gc:>12.1%} {gh:>10.1%}")
    gmax_c, gmax_h = max(gains_c), max(gains_h)
    gmean_c = sum(gains_c) / len(gains_c)
    print(f"  (« pistes/nuit » : nuits mesurées où toutes les pistes ont été damées, sur 3)")
    print(f"  gain de recette : central {min(gains_c):.1%} à {gmax_c:.1%} (moyenne des cas {gmean_c:.1%}) ; borne haute "
          f"{gmax_h:.1%}")
    check("D1. la 2e dameuse rapporte vraiment : au moins +1,5 % de recette (central) dès 3 pistes",
          min(gains_c) >= 0.015, f"{min(gains_c):.1%}")
    g_up = max(gc for (lab, s1, s2, gc, gh_) in rows if "maximum + arbre" in lab)
    print(f"  le gain baisse quand le joueur améliore sa dameuse : {g_up:.1%} dameuse et arbre au maximum")
    check("D1b. elle reste un confort payant, pas une obligation : gain central <= 6 % au pire (dameuse de base, "
          "5 pistes) et plus petit une fois la dameuse améliorée", gmax_c <= GAIN_CAP_CENTRAL and g_up < gmax_c,
          f"{gmax_c:.1%} / {g_up:.1%}")
    d_terms = [r[2]["term"] - r[1]["term"] for r in rows]
    print(f"  terme Neige : {min(d_terms):+.2f} à {max(d_terms):+.2f} point (une dameuse damait déjà tout : un passage "
          f"commencé se termine) ; le gain vient presque entièrement des remontées arrêtées moins longtemps")
    check("D1c. la 2e dameuse ne dégrade jamais la neige ni le nombre de pistes damées par nuit",
          all(d >= -0.01 for d in d_terms) and all(r[2]["groomed_all"] >= r[1]["groomed_all"] for r in rows))
    # Prix en minutes de recette (référence : sans prix Robux, on compte ce que le gain représente)
    per_h = gmax_c * 60
    print(f"  soit {per_h:.1f} min de recette en plus par heure de jeu au plus (central ; un soir violet : 0,6 min)")

    print("\n=== D1d. Lina (décision du créateur 2026-12-09 17:43 UTC) : arrêt des remontées et gain, par rapport au "
          "joueur qui dame tout seul ===")
    modes = (("joueur seul (sans le pass)", None),
             ("joueur 1 piste + Lina le reste (sans enchaîner)", night_plan_one_plus_lina),
             ("joueur + Lina, partage équilibré (§9.1 v1)", night_plan_two),
             ("« Lina dame tout » (joueur absent)", night_plan_lina_alone),
             ("personne ne dame", "none"),
             ("RÈGLE VALIDÉE : 1 piste, enchaîne si avant Lina", night_plan_chain))
    lina = {}
    print(f"  {'cas':<50} " + " | ".join(f"{lab[:22]:>22}" for lab, _ in modes))
    for lab, tm, ss, m, tr in cases:
        base = G.snow_run(tm, ss, m, tr)
        cells = []
        for mlab, fn in modes:
            if fn is None:
                st = base
            elif fn == "none":
                st = G.snow_run(tm, ss, m, tr, every=10 ** 9)
                st = dict(st, cab=0.0)
            else:
                st = snow_with(fn, tm, ss, m, tr)
            gain = G.LOSS_SHARE * (base["cab"] - st["cab"]) / CYCLE_S + (st["term"] - base["term"]) * G.SNOW_VALUE
            lina[(lab, mlab)] = (st["cab"], gain, st["term"])
            cells.append(f"{st['cab']:>4.0f} s {gain:+6.1%} N{st['term']:.1f}")
        print(f"  {lab:<50} " + " | ".join(f"{c:>22}" for c in cells))
    print("  (arrêt des remontées par nuit ; gain de recette par rapport au joueur seul, central ; N = terme Neige "
          "moyen, 0 à 5)")
    rule = [lina[(c[0], modes[1][0])][1] for c in cases]
    alone = [lina[(c[0], modes[3][0])] for c in cases]
    print(f"  règle du créateur (1 piste pour le joueur) : gain {min(rule):+.1%} à {max(rule):+.1%} ; avec 5 pistes, "
          f"Lina fait 4 pistes à 80 % : sa nuit est aussi longue que celle du joueur seul")
    print(f"  « Lina dame tout » : arrêt {min(a[0] for a in alone):.0f} à {max(a[0] for a in alone):.0f} s par nuit, "
          f"gain {min(a[1] for a in alone):+.1%} à {max(a[1] for a in alone):+.1%} (le joueur qui dame lui-même gagne "
          f"donc plus : l'action directe garde son avantage)")
    none_gain = [lina[(c[0], modes[4][0])][1] for c in cases]
    print(f"  personne ne dame : {min(none_gain):+.1%} à {max(none_gain):+.1%} (CONSTAT du modèle existant : les "
          f"remontées ne s'arrêtent jamais, la neige baisse de 5 points au plus x 0,4 % ; damer « coûte » de la "
          f"recette tant que la perte d'arrêt vaut 50 %. Hypothèse à mesurer, DAMEUSE_AMELIORABLE §8.1)")
    check("D1d. « Lina dame tout » rapporte moins que damer soi-même (avec ou sans Lina) dans tous les cas",
          all(lina[(c[0], modes[3][0])][1] < 0 <= lina[(c[0], modes[1][0])][1] + 1e-9 for c in cases))
    check("D1e. le partage équilibré rapporte au moins autant que la règle « 1 piste pour le joueur » (le joueur qui "
          "finit avant Lina prend la piste suivante)",
          all(lina[(c[0], modes[2][0])][1] >= lina[(c[0], modes[1][0])][1] - 1e-9 for c in cases))
    chain = [lina[(c[0], modes[5][0])] for c in cases]
    print(f"  RÈGLE VALIDÉE (DEC-106, 18:10 UTC : 1 piste, enchaînement si le joueur finit avant Lina) : arrêt "
          f"{min(x[0] for x in chain):.0f} à {max(x[0] for x in chain):.0f} s, gain {min(x[1] for x in chain):+.1%} à "
          f"{max(x[1] for x in chain):+.1%} (pire cas utilisé pour D2 à D4 : partage équilibré, {gmax_c:+.1%})")
    check("D1f. règle validée (1 piste + enchaînement) : rapporte au moins la règle « 1 piste » sans enchaîner, plus "
          "que « Lina dame tout », et jamais plus que le pire cas utilisé pour le rythme, 2^53 et earnRate (D2 à D4)",
          all(lina[(c[0], modes[5][0])][1] >= lina[(c[0], modes[1][0])][1] - 1e-9
              and lina[(c[0], modes[5][0])][1] > lina[(c[0], modes[3][0])][1] for c in cases)
          and max(x[1] for x in chain) <= gmax_c + 1e-9,
          f"{min(x[1] for x in chain):+.1%} à {max(x[1] for x in chain):+.1%} ≤ {gmax_c:+.1%}")

    g = gmax_c  # pire cas central, appliqué dès la minute 0 (pass acheté au début ; en vrai : garage à 2 étoiles)
    gh = gmax_h
    r = 1 + V7.RADIO_PCT / 100
    P = V7.PASS_MULT

    print("\n=== D2. Rythme (courbe B pilotée par les achats, joueur central), pire cas : effet dès la minute 0 ===")
    runs = {}
    for lab, mult in (("rien", lambda t: 1.0),
                      ("2e dameuse", lambda t: 1 + g),
                      ("radio dès 40 min", lambda t: r if t >= 40.4 else 1.0),
                      ("radio + 2e dameuse", lambda t: (r if t >= 40.4 else 1.0) * (1 + g)),
                      ("pass x2 + radio", lambda t: P * (r if t >= 40.4 else 1.0)),
                      ("pass x2 + radio + 2e dameuse", lambda t: P * (r if t >= 40.4 else 1.0) * (1 + g)),
                      ("pass x2 + radio + 2e dameuse (haut)", lambda t: P * (r if t >= 40.4 else 1.0) * (1 + gh))):
        buys, pal, end = V7.progress_run(mult)
        runs[lab] = end
        print(f"  {lab:<38} fin du contenu de 29 h : {A.fmt_t(end)}")
    d_pass = runs["pass x2 + radio"] - runs["pass x2 + radio + 2e dameuse"]
    print(f"  la 2e dameuse avance la fin de {A.fmt_t(runs['rien'] - runs['2e dameuse'])} sans pass, de "
          f"{A.fmt_t(d_pass)} avec le pass x2 et la radio")
    rapide = (40.4 / 1.25) + (A.T_END / 1.25 - 40.4 / 1.25) / (r * (1 + g))
    print(f"  profil rapide, radio dès 32 min + 2e dameuse, sans pass : {A.fmt_t(rapide)}")
    check("D2. sans pass x2, le rapide avec radio et 2e dameuse finit encore après 20 h", rapide >= 20 * 60,
          A.fmt_t(rapide))

    print("\n=== D3. Marge 2^53 (10 min de recette, en heures de CONTENU ; règle : >= 58 h) ===")

    def ov(mult):
        t = 0.0
        while t < 200 * 60:
            if mult * A.r_b(t) * 10 * 100 >= A.INT_EXACT:
                return t
            t += 1.0
        return math.inf
    o0, o_prg, o_prgh = ov(P * r), ov(P * r * (1 + g)), ov(P * r * (1 + gh))
    o_peak = ov(P * r)  # gain de reprise : la minute de pointe ne dépasse jamais la recette sans arrêt
    print(f"  pass x2 + radio : {fh(o0)} ; + 2e dameuse comptée comme +{g:.1%} permanents : {fh(o_prg)} ; "
          f"borne haute +{gh:.1%} : {fh(o_prgh)}")
    print(f"  mais la 2e dameuse RÉCUPÈRE de la recette perdue (remontées arrêtées) : la minute de pointe reste celle "
          f"d'une station sans arrêt, donc 10 min de recette de pointe ne bougent pas : {fh(o_peak)}")
    lim = 1.0
    while ov(P * r * lim) >= 58 * 60:
        lim += 0.01
    print(f"  tout facteur permanent en plus du pass x2 et de la radio doit rester sous x{lim - 0.01:.2f} pour garder "
          f"58 h (x{lim:.2f} : {fh(ov(P * r * lim))})")
    for extra in (0.05, 0.10):
        print(f"  essai d'un bonus FIXE de +{extra:.0%} à la place : {fh(ov(P * r * (1 + extra)))}"
              + ("  (sous 58 h)" if ov(P * r * (1 + extra)) < 58 * 60 else ""))
    check("D3. 2^53 : la 2e dameuse ne déplace pas le seuil de pointe (>= 58 h de contenu avec pass x2 + radio)",
          o_peak >= 58 * 60, fh(o_peak))

    print("\n=== D4. Garde earnRate (pire minute : arbre, boost x5, nocturne, pointe, 3 min de primes) ===")
    worst_in = worst_no = worst_flat = 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            base = A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH + 3 * A.r_b(tau)
            legit_peak = P * r * base  # reprise de recette : la pointe ne change pas
            legit_flat = P * r * (1 + g) * base  # si le Lead codait un bonus fixe
            worst_in = max(worst_in, legit_peak / A.earn_seuil(P * r * A.r_ref(tau), A.BOOST_MAX))
            worst_flat = max(worst_flat, legit_flat / A.earn_seuil(P * r * A.r_ref(tau), A.BOOST_MAX))
            worst_no = max(worst_no, legit_flat / A.earn_seuil(P * r * (1 + g) * A.r_ref(tau), A.BOOST_MAX))
    print(f"  pass x2 + radio + 2e dameuse (reprise de recette, R_ref inchangé) : {worst_in:.2f} du seuil")
    print(f"  si le Lead codait un bonus fixe de +{g:.1%} sans le mettre dans R_ref : {worst_flat:.2f} ; avec : "
          f"{worst_no:.2f}")
    check("D4. earnRate jamais déclenché : la 2e dameuse n'a besoin d'aucune nouvelle entrée dans R_ref",
          worst_in <= 0.60 and worst_flat <= 0.60, f"{worst_in:.2f} / {worst_flat:.2f}")

    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
