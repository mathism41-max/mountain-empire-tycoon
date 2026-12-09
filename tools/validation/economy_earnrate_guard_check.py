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
 6. (QA m10, 2026-12-09) Facteur A du serveur : A = 1 + TreeMaxGain × part des nœuds jouables acquis
    (SkillTreeRules.PlayableShare), et non « 1 + gains de son arbre ». Pour chaque façon plausible de dépenser ses ❄
    (réparti, concentré, une branche en priorité, et un ADVERSAIRE glouton qui achète toujours le nœud qui rapporte le
    plus), à chaque instant de 10 min à 10 h : gain réel de l'arbre (economy_skilltree_feel_sim, jour, sans nocturne
    ni Heure de pointe, couverts par Nu et H) / A du serveur <= marge 1,25 ; avec 112 nœuds jouables (aujourd'hui) et
    128 (village ouvert, aucun nœud VIL acquis : pire cas). Lit TreeMaxGain et Margin dans Config/Economy.
 7. Bout à bout (scénario central) : recette × gain réel de l'arbre <= seuil(N, A du serveur), sans Fête ni signature.
 8. (QA m5, 2026-12-09, DEC-087) Idem × niveaux du village (part × prix, ×1,157 à 10 h) × paliers de beauté (profil
    « pressé », ×1,042) : recette <= seuil. Lit economy_village_levels_sim et economy_beauty_sim.
 9. (QA m5) D(N) couvre la dépense par skieur avec ces deux nouveautés (car d'Émile), central, 25 min à 10 h.
"""
from __future__ import annotations

import os
import re
import sys

VERBOSE = "-v" in sys.argv

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_upgrades_sim as US  # noqa: E402
import economy_skilltree_feel_sim as FS  # noqa: E402

R_PER_LEVEL = 60.0
D_BASE, D_PER_LEVEL = 15.0, 0.20
A_TREE, F_PARTY, NU_NIGHT, H_RUSH = 1.45, 2.0, 1.20, 1.20
BUS_SKIERS = 30
PRIMES = 580.0
MARGIN = 1.25
FLOOR = 700.0
TREE_MAX_GAIN = 0.441  # economy_skilltree_feel_sim : retenu DEC-074, 8 h et après
REPORTED = (100, 718.0)
ECONOMY_LUAU = os.path.join(HERE, "..", "..", "src", "shared", "Config", "Economy.luau")
PLAYABLE = (112, 128)  # nœuds jouables : 7 branches × 16 ; + Village (16) quand VillageAvailable devient vrai
MARKS = [10, 15, 20, 25, 30, 40, 50, 60, 75, 90, 120, 150, 180, 240, 300, 360, 480, 600]


def config_guard():
    """Lit TreeMaxGain et Margin dans Config/Economy.Guards.EarnRate (valeurs réellement branchées)."""
    src = open(ECONOMY_LUAU, encoding="utf-8").read()
    blk = src[src.index("EarnRate = {"):]
    blk = blk[:blk.index("}")]

    def get(k):
        return float(re.search(k + r"\s*=\s*([\d_.]+)", blk).group(1).replace("_", ""))
    return get("TreeMaxGain"), get("Margin")


# ---------------------------------------------------------------------------
# Facteur A du serveur contre gain réel de l'arbre (QA m10).
# ---------------------------------------------------------------------------
def timeline(st, sig, pick):
    """Même boucle que economy_skilltree_feel_sim.buy_timeline (mêmes ❄, niveaux, prérequis), choix par `pick`."""
    nodes = FS.nodes_for(sig)
    levels = st["levels_t"]
    ev = FS.point_events(st)
    owned, out = set(), []
    pts, ei, li, lvl = 0, 0, 0, 1
    for t in range(0, 600 * 60 + 5, 5):
        while ei < len(ev) and ev[ei][0] <= t:
            pts += ev[ei][1]
            ei += 1
        while li < len(levels) and levels[li][0] <= t:
            lvl = levels[li][1]
            li += 1
        if lvl < 3:
            continue
        while True:
            av = [x for x in nodes if x["id"] not in owned and (x["pre"] is None or x["pre"] in owned)
                  and lvl >= x["lvl"]]
            if not av:
                break
            sigs = [x for x in av if x["sig"]]
            x = sigs[0] if sigs else pick(av, owned, t)
            if pts < x["cost"]:
                break
            pts -= x["cost"]
            owned.add(x["id"])
            out.append((t, x["id"]))
    return out


def tree_share_check():
    tree_max, margin = config_guard()
    cfg = FS.PC.load_config()
    lines = US.catalog_before(cfg)
    sc = US.side_runs("central")
    buys, _ = US.simulate(lines, "central", sc)
    _, _, st, _ = SIM.simulate("central")
    # Calibrage identique à economy_skilltree_feel_sim.main (recette sans arbre = economy_upgrades_sim à 25 min).
    n25 = US.owned_at(lines, buys, 25 * 60)
    pw25 = FS.power_tree(lines, n25, 25 * 60, sc, FS.totals({}, set()))
    a0 = 34.1 / pw25["arrivals"]
    served25 = min(pw25["arrivals"] * a0, pw25["lifts"], pw25["counter"])
    base = (US.income(25, SIM.SCENARIOS["central"])
            - sum(min(r, served25 * e) * a * p for r, e, a, p in pw25["offers"])) / served25 - pw25["value"]
    cache = {}

    def gain(eff_kind, eff, owned, t):
        key = (eff_kind, frozenset(owned), t)
        if key in cache:
            return cache[key]
        nn = US.owned_at(lines, buys, max(t, US.CARNET))
        tr = FS.totals(eff, owned)
        for k in ("Night", "RushLever"):  # couverts par Nu et H quand ils jouent (signature acquise et en cours)
            tr.pop(k, None)
        r0 = FS.implied(FS.power_tree(lines, nn, t, sc, FS.totals({}, set())), a0, base, {})
        r1 = FS.implied(FS.power_tree(lines, nn, t, sc, tr), a0, base, tr)
        cache[key] = r1 / r0
        return r1 / r0

    def prog(owned):
        return {b: sum(1 for o in owned if o.startswith(b)) for b in FS.BR}

    def spread(av, owned, t):
        p = prog(owned)
        return min(av, key=lambda y: (y["cost"], y["i"], p[y["b"]], FS.BR.index(y["b"])))

    def focus(av, owned, t):
        p = prog(owned)
        return min(av, key=lambda y: (-p[y["b"]], FS.BR.index(y["b"]), y["i"]))

    def first(b):
        def pick(av, owned, t):
            p = prog(owned)
            return min(av, key=lambda y: (y["b"] != b, -p[y["b"]], FS.BR.index(y["b"]), y["i"]))
        return pick

    results = []
    for kind in ("retenu", "lot1"):
        eff = FS.make_effects(kind)

        def greedy(av, owned, t):
            g = {y["id"]: gain(kind, eff, owned | {y["id"]}, t) for y in av}
            best = max(g.values())
            return focus([y for y in av if g[y["id"]] >= best - 1e-9], owned, t)

        policies = [("réparti", spread), ("concentré", focus)] + [(f"{b} d'abord", first(b)) for b in FS.BR] \
            + [("glouton", greedy)]
        for name, pick in policies:
            tl = timeline(st, FS.SIG_RETAINED, pick)
            for m in MARKS:
                t = m * 60
                owned = FS.owned_at(tl, t)
                g = gain(kind, eff, owned, t)
                for total in PLAYABLE:
                    a = 1 + tree_max * len(owned) / total
                    results.append(dict(kind=kind, pol=name, m=m, k=len(owned), total=total, g=g, a=a, ratio=g / a))
    return results, tree_max, margin


def end_to_end(results):
    """Recette centrale × gain réel <= seuil sans Fête ni signature, avec l'A du serveur (112 et 128 nœuds)."""
    _, _, st, _ = SIM.simulate("central")
    worst = None
    for r in results:
        n = level_at(st["levels_t"], r["m"] * 60)
        inc = US.income(r["m"], SIM.SCENARIOS["central"]) * r["g"]
        thr = threshold(n, a=r["a"], f=1.0, nu=1.0, h=1.0, bus=False)
        if worst is None or thr / inc < worst[0]:
            worst = (thr / inc, r, n, inc, thr)
    return worst


def dec087_factors():
    """(QA m5, 2026-12-09) Facteurs des nouveautés DEC-087 à chaque repère, scénario central : niveaux du village
    (part × prix qui remplace, economy_village_levels_sim) et paliers de beauté (profil « pressé », le plus fort,
    economy_beauty_sim). Renvoie {minute: (facteur niveaux, facteur paliers)} en part de la recette du modèle V1."""
    import economy_beauty_sim as BS  # import tardif : modèle V1 complet, plus lent
    vl = BS.VL
    st = vl.Station()
    bea = BS.Beauty(st.sc["village_buys"])
    bought = {pid: t for t, pid in vl.buy_timeline("central")[0]}
    out = {}
    for m in MARKS:
        inc, d = st.at(m)
        owned = {pid for pid, tb in bought.items() if tb <= m * 60}
        levels = d["served"] * vl.delta_per_client(owned)
        tiers = BS.served_at(st, m) * sum(BS.per_client(st, bea, "pressé", m, {p for t, p in bea.levels if t <= m}).values())
        out[m] = (1 + levels / inc, 1 + tiers / inc)
    return out


def end_to_end_dec087(results, fac):
    """Comme end_to_end, recette × facteurs DEC-087 (niveaux du village et paliers de beauté)."""
    _, _, st, _ = SIM.simulate("central")
    worst = None
    for r in results:
        n = level_at(st["levels_t"], r["m"] * 60)
        lv, bt = fac[r["m"]]
        inc = US.income(r["m"], SIM.SCENARIOS["central"]) * r["g"] * lv * bt
        thr = threshold(n, a=r["a"], f=1.0, nu=1.0, h=1.0, bus=False)
        if worst is None or thr / inc < worst[0]:
            worst = (thr / inc, r, n, inc, thr, lv, bt)
    return worst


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

    print("\nFacteur A du serveur (1 + TreeMaxGain × part des nœuds acquis) contre gain réel de l'arbre (QA m10)")
    res, tree_max, margin = tree_share_check()
    print(f"  Config/Economy.Guards.EarnRate : TreeMaxGain = {tree_max}, Margin = {margin}")
    print(f"  {'arbre':<6} {'façon de dépenser':<18} {'pire rapport':>12} {'à':>8} {'nœuds':>8} {'gain réel':>9} {'A':>6}")
    for kind in ("retenu", "lot1"):
        for pol in dict.fromkeys(r["pol"] for r in res):
            rows = [r for r in res if r["kind"] == kind and r["pol"] == pol and r["total"] == PLAYABLE[0]]
            w = max(rows, key=lambda r: r["ratio"])
            if VERBOSE or pol in ("réparti", "concentré", "glouton") or w["ratio"] > 1.12:
                print(f"  {kind:<6} {pol:<18} {w['ratio']:>12.3f} {US.mmss(w['m'] * 60):>8} {w['k']:>4}/{w['total']}"
                      f" {(w['g'] - 1) * 100:>8.1f}% {w['a']:>6.3f}")
    for total in PLAYABLE:
        w = max((r for r in res if r["total"] == total), key=lambda r: r["ratio"])
        print(f"  pire cas, {total} nœuds jouables : {w['ratio']:.3f} ({w['kind']}, {w['pol']}, {US.mmss(w['m'] * 60)},"
              f" {w['k']} nœuds, gain {(w['g'] - 1) * 100:.1f} %, A {w['a']:.3f})")
    worst_all = max(res, key=lambda r: r["ratio"])
    chk(f"A du serveur : gain réel / A <= marge {margin} (11 façons de dépenser dont un glouton, 112 et 128 nœuds ;"
        f" pire {worst_all['ratio']:.3f})", worst_all["ratio"] <= margin,
        f"{worst_all['kind']} {worst_all['pol']} {worst_all['m']} min")
    slack, r, n, inc, thr = end_to_end(res)
    print(f"  bout à bout (central) : pire seuil / recette = {slack:.2f} ({r['kind']}, {r['pol']}, {US.mmss(r['m'] * 60)},"
          f" niveau {n}, recette {inc:,.0f} €/min, seuil {thr:,.0f} €)".replace(",", " "))
    chk("bout à bout : recette avec l'arbre <= seuil (A du serveur, sans Fête ni signature)", slack >= 1.0)

    print("\nNouveautés DEC-087 (QA m5) : niveaux du village et paliers de beauté, en plus de l'arbre (central)")
    fac = dec087_factors()
    print("  " + " · ".join(f"{US.mmss(m * 60)} ×{lv:.3f} ×{bt:.3f}" for m, (lv, bt) in fac.items()
                            if m in (60, 180, 300, 480, 600)) + "  (niveaux × paliers)")
    slack2, r, n, inc, thr, lv, bt = end_to_end_dec087(res, fac)
    print(f"  bout à bout avec DEC-087 : pire seuil / recette = {slack2:.2f} ({r['kind']}, {r['pol']}, "
          f"{US.mmss(r['m'] * 60)}, niveau {n}, recette {inc:,.0f} €/min dont niveaux ×{lv:.3f} et paliers ×{bt:.3f},"
          f" seuil {thr:,.0f} €)".replace(",", " "))
    chk("bout à bout avec les niveaux du village et les paliers de beauté : recette <= seuil (sans Fête ni signature)",
        slack2 >= 1.0)
    _, _, st_c, _ = SIM.simulate("central")
    worst_sp = []
    for m in MARKS:
        if m < 25:
            continue
        n = level_at(st_c["levels_t"], m * 60)
        lv, bt = fac[m]
        per = US.income(m, SIM.SCENARIOS["central"]) / US.served_curve(m, SIM.SCENARIOS["central"]) * lv * bt
        if per > spend(n):
            worst_sp.append((m, n, round(per, 2), spend(n)))
    chk("D(N) couvre la dépense par skieur avec les niveaux et les paliers (car d'Émile, central, 25 min à 10 h)",
        not worst_sp, worst_sp[:3])

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
