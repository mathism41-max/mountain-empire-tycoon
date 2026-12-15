"""Recalage du 15/12 : base = flux de skieurs (lent, plafonné par le guichet), achats = multiplicateurs indépendants du flux.

Décisions de Mathis (2026-12-15) : skieurs/min = la BASE, qui monte doucement ; chaque achat = un multiplicateur garanti,
indépendant du flux (le +X €/s affiché est vrai tout de suite) ; une amélioration du guichet et du téléski dès le palier 1.
Cibles inchangées (DEC-173 + DEC-178) : ~14,6 k €/s à 17 min, ~1,4 Md €/s à 1 h, fin vers 1 h 25. 1re fête (x2, 180 s, au
carnet) : sortir à x4-x5 des €/s d'entrée.

Modèle (estimations, à mesurer en Play) :
  €/s = B x M.  B = base du jeu (clients servis/min x dépense), M = produit des sauts de palier et des bonus d'achat.
  * Palier 0 : inchangé (pal0_items du simulateur officiel, 36 -> ~480 €/s au carnet).
  * Après le carnet : chaque achat « d'arrivées » monte B de FLOW_STEP, jamais au-dessus du plafond du guichet CAP (mesuré :
    26,5 clients/min avec Léa = ~1 160 €/s de base le 14/12). Chaque amélioration du guichet monte CAP de CAP_STEP.
  * Bonus d'un achat = b du palier, le même pour tous ses achats, calé pour que B x M retombe sur le plan D(a) en fin de palier.
  Prix, sauts et nombre d'achats : ceux du plan officiel (plan_ladder(SPEC_OFFICIAL), chemin réel du télésiège).
Commande : py -3 -I -X utf8 tools/validation/economy_flux_sim.py
"""
from __future__ import annotations

import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
_saved = sys.argv
sys.argv = [sys.argv[0]]
import economy_multiplicative_sim as ems  # noqa: E402

sys.argv = _saved

ems._CHAIN = True
CAP0 = 1160.0          # base plafonnée par Léa seule (mesure du 14/12 : 1 159 €/s à Ads#7)
FLOW_STEP = 1.04       # un achat d'arrivées : +4 % de base tant que le guichet suit
CAP_STEP = 1.12        # une amélioration du guichet : +12 % de capacité
# rangs (1 = 1er achat du palier) des améliorations du guichet ; téléski : mêmes paliers, compté dans les bonus (pas de base)
GUICHET_RANKS = {1: (3, 12), 2: (6, 16), 3: (10, 26), 4: (20, 50, 80)}
PARTY_X, PARTY_S = 2.0, 180.0
MARKS = (5, 10, 17, 30, 60)
PROFILES = {  # (secondes perdues par achat après le carnet : marcher, ouvrir le menu ; facteur d'argent gardé avant d'acheter)
    "rapide (simulation parfaite)": (0.0, 1.0),
    "moyen (8 s par achat)": (8.0, 1.0),
    "lent (20 s par achat, garde 1,5x le prix)": (20.0, 1.5),
}


def ladder():
    return ems.plan_ladder(ems.SPEC_OFFICIAL)


def base_path(lad, cap0=CAP0, r_carnet=None):
    """B avant et après chaque achat de l'échelle (ordre du plan), et la croissance de B par palier."""
    _it, _t, r0 = ems.pal0_items()
    B = r_carnet or r0
    cap = cap0
    growth = {}
    for tl in lad:
        b_in = B
        for i in range(1, tl["count"] + 1):
            if i in GUICHET_RANKS.get(tl["tier"], ()):
                cap *= CAP_STEP
            B = min(B * FLOW_STEP, cap)
        growth[tl["tier"]] = B / b_in
    return growth


def calibrate(lad):
    g = base_path(lad)
    out = {}
    for tl in lad:
        ratio = tl["r_out"] / tl["r_in"]
        b = (ratio / (tl["jump_plan"] * g[tl["tier"]])) ** (1.0 / tl["count"]) - 1.0
        out[tl["tier"]] = max(0.0, b)
    return out, g


def simulate(lad, bonus, delay, hoard, cap_scale=1.0, horizon=2 * 3600.0, party=True):
    items0, _t, _r = ems.pal0_items()
    t, w, B, M = ems.T0_START_S, 0.0, ems.R_START, 1.0
    cap = CAP0 * cap_scale
    cstate = {"speed": 0, "staff": STAFF0}
    pts, buys = [(t, B * M)], []
    party_end = None

    def income(t0, t1):
        if party_end is None or t0 >= party_end:
            return B * M * (t1 - t0)
        cut = min(t1, party_end)
        return B * M * ((cut - t0) * PARTY_X + max(0.0, t1 - cut))

    def buy(price, after):
        nonlocal t, w
        need = price * (hoard if after else 1.0)
        while w < need:  # pas d'une seconde (la fête change le débit)
            step = 1.0 if party_end and t < party_end else max(1.0, (need - w) / (B * M))
            w += income(t, t + step)
            t += step
            if t > horizon:
                return False
        if after and delay > 0:  # marcher jusqu'à la plaque, ouvrir le menu : l'argent continue de rentrer
            w += income(t, t + delay)
            t += delay
        w -= price
        return True

    for it in items0:
        if not buy(it["price"], False):
            break
        before = B * M
        B *= it["mult"]
        buys.append((t, it["price"], B * M - before, 0))
        pts.append((t, B * M))
    pre_carnet = B * M
    t_carnet = t
    party_end = t + PARTY_S if party else None
    end = None
    for tl in lad:
        if tl["opener"] > 0 and not buy(tl["opener"], True):
            break
        M *= tl["jump_plan"]
        pts.append((t, B * M))
        if tl["tier"] == 1:
            pre_carnet = B * M  # €/s affichés au début de la fête (saut du carnet compris)
        for i in range(1, tl["count"] + 1):
            if not buy(tl["prices"][i - 1], True):
                end = None
                break
            before = B * M
            if "keys" in tl:
                cap *= cap_factor(tl["keys"][i - 1], cstate)
            elif i in GUICHET_RANKS.get(tl["tier"], ()):
                cap *= CAP_STEP
            B = min(B * FLOW_STEP, cap)
            M *= 1 + bonus[tl["tier"]]
            buys.append((t, tl["prices"][i - 1], B * M - before, tl["tier"]))
            pts.append((t, B * M))
        else:
            end = t
            continue
        break
    party_exit = max((r for tt, r in pts if tt <= t_carnet + PARTY_S), default=pre_carnet)
    return dict(pts=pts, buys=buys, end=end, pre=pre_carnet, party_exit=party_exit, t_carnet=t_carnet, B=B)


def eps_at(pts, t):
    r = pts[0][1]
    for tt, rr in pts:
        if tt > t:
            break
        r = rr
    return r


def fmt(v):
    for unit, d in (("Bn", 1e12), ("Md", 1e9), ("M", 1e6), ("k", 1e3)):
        if v >= d:
            return f"{v / d:.3g} {unit}".replace(".", ",")
    return f"{v:.0f}"


def hms(s):
    s = int(s)
    return f"{s // 3600}:{s % 3600 // 60:02d}:{s % 60:02d}" if s >= 3600 else f"{s // 60}:{s % 60:02d}"


def windows(buys, a, b):
    sel = [x for x in buys if a <= x[0] < b and x[3] >= 1]
    gaps = [y[0] - x[0] for x, y in zip(sel, sel[1:])]
    pay = [x[1] / x[2] / 60 for x in sel if x[2] > 0]
    return gaps, pay


# ---------------------------------------------------------------------------------------------------------------------
# GÉNÉRATION DE LA CONFIG (DEC-181, 2026-12-15) : on part de la Config officielle (ems.gen_objects : mêmes objets, mêmes prix par
# rang), on remonte le guichet et le téléski au début (décision 4 de Mathis), puis on recale les bonus : un bonus UNIQUE par palier,
# garanti, indépendant du flux, et le saut du plan (le flux est plafonné par le guichet : la base des ouvreurs n'est plus comptée).
# ---------------------------------------------------------------------------------------------------------------------
# clé -> (palier, rang visé après insertion, 1 = 1er achat du palier)
MOVES = {
    "CREW:Tickets/Speed#1": (1, 3),
    "UP:TBar/Motor#4": (1, 8),
    "CREW:Tickets/Speed#2": (1, 14),
    "CREW:Tickets/Speed#3": (2, 8),
    "CREW:Tickets/Speed#4": (3, 12),
}
SPEED_PER_STEP = 0.25   # EconomyProgression.Staff.Tickets.SpeedPerStep : débit x (1 + 0,25 x pastilles)
STAFF0 = 3              # base_curve_dec173 : 2 + renforts (le 1er renfort est pris au palier 0)


def cap_factor(key, state):
    """Hausse du plafond du guichet apportée par cette clé (débit de CrewRules.PostRate)."""
    if key.startswith("CREW:Tickets/Speed#"):
        k = state["speed"]
        state["speed"] = k + 1
        return (1 + SPEED_PER_STEP * (k + 1)) / (1 + SPEED_PER_STEP * k)
    if key.startswith("CREW:Tickets/Extra#"):
        n = state["staff"]
        state["staff"] = n + 1
        return (n + 1) / n
    return 1.0


def sig3(x):
    return ems.sig3(x)


def apply_moves(tiers):
    for key, (dest, rank) in MOVES.items():
        src = next(t for t in tiers if key in t["keys"])
        i = src["keys"].index(key)
        src["keys"].pop(i)
        src["prices"].pop(i)
        src["count"] -= 1
        dst = next(t for t in tiers if t["tier"] == dest)
        j = rank - 1
        pr = dst["prices"]
        lo = pr[j - 1] if j > 0 else pr[0] * 0.9
        hi = pr[j] if j < len(pr) else pr[-1] * 1.1
        price = sig3((lo * hi) ** 0.5)
        dst["keys"].insert(j, key)
        dst["prices"].insert(j, price)
        dst["count"] += 1


def calibrate_cfg(cfg):
    """Bonus unique garanti par palier : B x M retombe sur le plan D(a) en fin de palier (même base B que simulate_cfg)."""
    lad = ladder()
    _it, _t, r0 = ems.pal0_items()
    B, cap, state = r0, CAP0, {"speed": 0, "staff": STAFF0}
    for t, tl in zip(cfg["tiers"], lad):
        b_in = B
        for k in t["keys"]:
            cap *= cap_factor(k, state)
            B = min(B * FLOW_STEP, cap)
        g = B / b_in
        ratio = tl["r_out"] / tl["r_in"]
        b = max(0.001, (ratio / (tl["jump_plan"] * g)) ** (1.0 / t["count"]) - 1.0)
        t["jump"] = tl["jump_plan"]
        t["gain"] = round(b, 5)
        t["gains"] = {k: round(b, 5) for k in t["keys"]}
        t["base_g"] = g
    return cfg


def build_cfg(cfg=None):
    import copy
    cfg = ems.gen_objects() if cfg is None else copy.deepcopy(cfg)
    for t in cfg["tiers"]:
        t["keys"] = list(t["keys"])
        t["prices"] = list(t["prices"])
    apply_moves(cfg["tiers"])
    return calibrate_cfg(cfg)


HEADER = (
    "-- DEC-181 (2026-12-15, Mathis) : GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_flux_sim.py --write` (le contrôle R5 d'economy_multiplicative_sim\n"
    "-- compare à cette sortie). €/s = BASE (clients servis/min x dépense, plafonnée par le guichet, monte doucement) x MULTIPLICATEUR. Chaque achat\n"
    "-- d'un palier porte le MÊME bonus garanti (Gain = Gains[clé]), indépendant du flux ; Jump = saut du plan D(a). Guichet (Léa, Rapidité #1-#4)\n"
    "-- et téléski (Moteur #4) remontés aux paliers 1 à 3. Les lignes « Calage OBJET PAR OBJET » ci-dessous décrivent l'ancien calage (historique).\n"
)


def build_text(cfg=None):
    cfg = build_cfg() if cfg is None else cfg
    text = ems.render_objects(cfg)
    lines = text.split("\n")
    lines[3:5] = [HEADER.rstrip("\n")]
    return "\n".join(lines)


def simulate_cfg(cfg, delay, hoard, cap_scale=1.0, party=True, horizon=2 * 3600.0):
    """Joueur qui achète la Config dans l'ordre (prix et bonus réels de la Config), base plafonnée par le guichet."""
    lad = ladder()
    tiers = []
    for t, tl in zip(cfg["tiers"], lad):
        tiers.append(dict(tier=t["tier"], jump_plan=t["jump"], opener=t["opener"], count=t["count"], prices=t["prices"],
                          keys=t["keys"], r_in=tl["r_in"], r_out=tl["r_out"]))
    bonus = {t["tier"]: t["gain"] for t in cfg["tiers"]}
    return simulate(tiers, bonus, delay, hoard, cap_scale=cap_scale, party=party, horizon=horizon)


def main_cfg(write):
    cfg = build_cfg()
    text = build_text(cfg)
    if write:
        with open(ems.mult_path(), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(f"--write : {os.path.relpath(ems.mult_path())} écrit ({len(text)} caractères)")
    print("Config DEC-181 : bonus garanti par palier")
    for t in cfg["tiers"]:
        print(f"  palier {t['tier']} : saut x{t['jump']}, {t['count']} achats à +{t['gain'] * 100:.1f} %, base x{t['base_g']:.2f}"
              f" ; guichet/téléski : {[k for k in t['keys'] if k in MOVES]}")
    res = []
    for name, (delay, hoard) in PROFILES.items():
        o = simulate_cfg(cfg, delay, hoard)
        row = "  ".join(f"{fmt(eps_at(o['pts'], m * 60)):>9}" for m in MARKS)
        print(f"{name} : {row} | fin {hms(o['end']) if o['end'] else '> 2 h'} | fête x{o['party_exit'] / o['pre']:.1f}")
        for a, b in ((0, 600), (600, 1800), (1800, 3600), (3600, 7200)):
            gaps, pay = windows(o["buys"], a, b)
            if gaps:
                print(f"   {a // 60:>3}-{b // 60:<3} min : écart médian {statistics.median(gaps):.0f} s, max {max(gaps):.0f} s ;"
                      f" remboursement médian {statistics.median(pay):.1f} min, max {max(pay):.1f} min")
        res.append(o)
    o = simulate_cfg(cfg, 0.0, 1.0, party=False)
    nf = [eps_at(o["pts"], m * 60) for m in MARKS]
    print("sans fête (rapide)    : " + "  ".join(f"{fmt(v):>9}" for v in nf))
    # contrôles (seuils écrits avant l'exécution, 2026-12-15)
    ok = []
    ok.append(("F1 sans fête, 17 min dans 14,6 k +-25 %", abs(nf[2] / 14600 - 1) <= 0.25))
    ok.append(("F2 sans fête, 1 h dans 1,4 Md x/÷ 2", 0.5 <= nf[4] / 1.4e9 <= 2.0))
    mid = res[1]
    ok.append(("F3 1re fête (moyen) x4 à x6", 4.0 <= mid["party_exit"] / mid["pre"] <= 6.0))
    ok.append(("F4 fin du contenu (moyen) entre 1:10 et 1:40", mid["end"] is not None and 4200 <= mid["end"] <= 6000))
    pays = [x[1] / x[2] / 60 for x in mid["buys"] if x[3] >= 1 and x[2] > 0]
    ok.append(("F5 remboursement de chaque achat <= 7 min (moyen)", max(pays) <= 7.0))
    ok.append(("F6 aucun achat à +0 % après le carnet", all(t["gain"] >= 0.03 for t in cfg["tiers"])))
    for name, good in ok:
        print(f" [{'OK' if good else 'ÉCHEC'}] {name}")
    return 0 if all(g for _n, g in ok) else 1


def main():
    if "--config" in sys.argv or "--write" in sys.argv:
        return main_cfg("--write" in sys.argv)
    lad = ladder()
    bonus, g = calibrate(lad)
    print("Bonus garanti par achat (indépendant du flux) et croissance de la base par palier :")
    for tl in lad:
        p = tl["tier"]
        print(f"  palier {p} : saut x{tl['jump_plan']}, {tl['count']} achats à +{bonus[p] * 100:.1f} % chacun, base x{g[p]:.2f}")
    print()
    head = "  ".join(f"{m:>2} min" for m in MARKS)
    for name, (delay, hoard) in PROFILES.items():
        o = simulate(lad, bonus, delay, hoard)
        row = "  ".join(f"{fmt(eps_at(o['pts'], m * 60)):>9}" for m in MARKS)
        print(f"{name}")
        print(f"   €/s à {head}")
        print(f"          {row}")
        print(f"   fin du contenu : {hms(o['end']) if o['end'] else 'après 2 h'} ; base finale {fmt(o['B'])} €/s"
              f" ({o['B'] / CAP0 * 26.5:.0f} clients/min)")
        print(f"   1re fête (carnet à {hms(o['t_carnet'])}) : {fmt(o['pre'])} -> {fmt(o['party_exit'])} €/s"
              f" (x{o['party_exit'] / o['pre']:.1f})")
        for a, b in ((0, 600), (600, 1800), (1800, 3600), (3600, 7200)):
            gaps, pay = windows(o["buys"], a, b)
            if gaps:
                print(f"   {a // 60:>3}-{b // 60:<3} min : écart médian {statistics.median(gaps):.0f} s, max {max(gaps):.0f} s ;"
                      f" remboursement médian {statistics.median(pay):.1f} min, max {max(pay):.1f} min")
        print()
    print("Sans la fête (joueur rapide, comparable au plan DEC-173) :")
    o = simulate(lad, bonus, 0.0, 1.0, party=False)
    print("          " + "  ".join(f"{fmt(eps_at(o['pts'], m * 60)):>9}" for m in MARKS))
    print("Sensibilité (joueur moyen) : si le guichet sert 25 % de moins que prévu")
    o = simulate(lad, bonus, 8.0, 1.0, cap_scale=0.75)
    print("          " + "  ".join(f"{fmt(eps_at(o['pts'], m * 60)):>9}" for m in MARKS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
