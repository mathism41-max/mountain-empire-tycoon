"""Dameuse améliorable : vitesse, largeur damée, confort de conduite (Plan Ultra, phase U2).

Propriétaire : game-economy-designer. Référence : docs/design/DAMEUSE_AMELIORABLE.md.
Usage : py -I -X utf8 tools/validation/economy_groomer_sim.py
Python 3 standard, sans dépendance, déterministe, LECTURE SEULE : lit src/shared/Config/Economy.luau (Groomer, Snow,
Satisfaction, Visitors), EconomyAlpha.luau (cycle jour/nuit), EconomyProgression.luau (arbre : branche Pistes,
plafonds ; Upgrades.Groomer s'il existe), src/shared/Utilities/GroomerRules.luau (FinishSeconds), et réutilise
skilltree_xp_sim (niveaux), economy_upgrades_sim (recettes, achats des pastilles), economy_skilltree_feel_sim (achat
des ❄ de l'arbre).

Ce que le script fait :
1. Durée d'un passage de dameuse (secondes) pour chaque niveau des 3 axes, avec et sans l'arbre (Pistes : dameuse
   +20 %, plafond 25 %).
2. Nuits de damage (5 min sur 20) : simulation seconde par seconde de la neige de chaque piste (usure à chaque
   descente, damage la nuit dans l'ordre du serveur : la piste la moins damée d'abord), pour 2 jeux de pistes :
   « lancement » (3 pistes : 316, 280, 350 m) et « U3 » (5 pistes : + rouge 450 m et noire 520 m déjà dessinées).
3. Achat des 12 pastilles : insérées dans economy_upgrades_sim (le joueur achète la pastille la moins chère dès
   qu'elle est ouverte), avec leur porte de niveau du joueur ; heure d'achat, effet sur le rythme des achats.
4. Rentabilité : argent des remontées arrêtées pendant le passage (hypothèse LOSS_SHARE), satisfaction moyenne
   (terme Neige) comparée au prix d'un point de satisfaction ailleurs dans le jeu (téléski niv. 3 et 4).

HYPOTHÈSES DU MODÈLE (pas un miroir du serveur ; à mesurer en Play) :
- skieurs servis/min = courbe de economy_upgrades_sim ; chaque skieur fait Visitors.Descents descentes, réparties à
  parts égales sur les pistes ; chaque descente use chaque tronçon de Snow.WearPerDescent × facteur d'usure.
- pendant un passage (sortie du garage → fin), les remontées n'embarquent personne (code du 2026-12-08). Part de la
  recette perdue : LOSS_SHARE (central 0,5 ; bornes 0 et 1) : les forfaits sont payés au guichet, la perte vient de la
  file qui sature (MaxSimulated) et du malus d'attente.
- le joueur dame chaque nuit tout ce qu'il peut démarrer avant la fin de la nuit (un passage commencé se termine).
- entre deux passages sans « Enchaînement », RESTART_S secondes (fondu, retour à pied, nouvel appui).
- la nuit, la recette vaut celle du jour (+20 % avec la signature Ski de nuit).

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) : voir la fin du fichier (11 contrôles).
"""
from __future__ import annotations

import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_upgrades_sim as US  # noqa: E402
import economy_skilltree_feel_sim as FS  # noqa: E402

ROOT = os.path.join(HERE, "..", "..")
CFG = os.path.join(ROOT, "src", "shared", "Config")


def read(name):
    return open(os.path.join(CFG, name), encoding="utf-8").read()


def num(src, block, key):
    blk = src[src.index(block):]
    m = re.search(r"\b" + key + r"\s*=\s*([\d_.]+)(\s*\*\s*([\d_.]+))?", blk)
    v = float(m.group(1).replace("_", ""))
    return v * float(m.group(3)) if m.group(3) else v


ECO = read("Economy.luau")
ALPHA = read("EconomyAlpha.luau")
PROG = read("EconomyProgression.luau")
RULES = open(os.path.join(ROOT, "src", "shared", "Utilities", "GroomerRules.luau"), encoding="utf-8").read()

SPEED0 = num(ECO, "Groomer = {", "SpeedMps")
BOARD0 = num(ECO, "Groomer = {", "BoardSeconds")
PASS_COST = num(ECO, "Groomer = {", "PassCost")
WEAR = num(ECO, "Snow = {", "WearPerDescent")
GROOMED = num(ECO, "Snow = {", "GroomedLabel")
SNOW_MAX = num(ECO, "Satisfaction = {", "SnowMax")
DESCENTS = num(ECO, "Visitors = {", "Descents")
DAY_S = num(ALPHA, "DayCycle = {", "DaySeconds")
NIGHT_S = num(ALPHA, "DayCycle = {", "NightSeconds")
FINISH_S = float(re.search(r"GroomerRules\.FinishSeconds\s*=\s*([\d.]+)", RULES).group(1))
CAPS_BLK = PROG[PROG.index("SnowWear = 0.30"):][:200] if "SnowWear = 0.30" in PROG else ""
TREE_SPEED_CAP = float(re.search(r"GroomerSpeed\s*=\s*([\d.]+)", CAPS_BLK).group(1)) if CAPS_BLK else 0.25
TREE_WEAR_CAP = 0.30 if CAPS_BLK else 0.30
CYCLE_S = DAY_S + NIGHT_S

# ---------------------------------------------------------------------------
# PROPOSITION (docs/design/DAMEUSE_AMELIORABLE.md §3). Prix en centimes, porte = niveau du joueur.
# Vitesse : m/s ajoutés à la vitesse de base (6,0). Largeur : studs de la bande damée, usure en moins (fraction).
# Confort : secondes de sortie du garage, fonction débloquée.
# ---------------------------------------------------------------------------
PROPOSAL = {
    "Speed": dict(prices=[10_000, 30_000, 70_000], gates=[16, 30, 55],
                  perStep=[0.8, 0.8, 0.8]),
    "Width": dict(prices=[6_000, 20_000, 45_000, 90_000], gates=[14, 27, 45, 70],
                  perStep=[0.075, 0.075, 0.075, 0.075], band=[16, 19, 22, 25]),
    "Comfort": dict(prices=[6_000, 25_000, 60_000, 150_000], gates=[8, 18, 32, 65],
                    board=[8, 6, 5, 4], features=["Cruise", "Chain", "Cab", "Panorama"]),
}
NS, NW, NC = (len(PROPOSAL[a]["prices"]) for a in ("Speed", "Width", "Comfort"))
TOP = (NS, NW, NC)
BAND0 = 13.6  # studs : largeur de la dameuse de l'Art (MET_Vehicle_Groomer_A, fiche d'import)
SPEED_MAX_MACHINE = 8.4  # m/s (plafond de la machine)
SPEED_MAX_TOTAL = 10.5  # m/s, machine × arbre (≈ 38 km/h)
WEAR_FLOOR_FACTOR = 0.50  # l'usure combinée (arbre × largeur) ne descend jamais sous la moitié
BOARD_MIN = 4
RESTART_S = 4.0  # sans enchaînement : fondu, retour devant le garage, nouvel appui
TRANSFER_S = 4.0  # avec enchaînement : fondu d'une piste à l'autre (remplace sortie du garage + fin + relance)
LOSS_SHARE = 0.5
SNOW_VALUE = 0.004  # part de la recette par point de terme Neige (phase 3 mesurée : 0,24 % ; borne haute 1 %)
REF_LEN = 316  # m, piste de référence du GDD (63 s ± 3 s)
SLOPE_SETS = {
    "lancement": [(0, 316), (18.5, 280), (30, 350)],  # (minute d'ouverture, longueur m)
    "U3": [(0, 316), (18.5, 280), (30, 350), (90, 450), (180, 520)],
}
FORBIDDEN = ("Money", "Cash", "Income", "Revenue", "Multiplier", "Xp", "Robux")


CONFIG_EFFECT = {"Speed": "GroomerSpeedMps", "Width": "GroomerWear", "Comfort": "GroomerBoardSeconds"}


def proposal_from_config():
    """Upgrades.Groomer de la Config s'il existe (sinon None), lu par le lecteur de Config d'economy_progression_check.

    Retour : {axe: {prices, gates, amounts, band, features, effect, family, xp, counts}} pour le contrôle 12."""
    import economy_progression_check as PCK  # import tardif : même lecteur que les autres simulations
    grm = PCK.load_config()["Upgrades"].get("Groomer")
    if not grm:
        return None
    out = {}
    for ln in grm["lines"]:
        out[ln["id"]] = dict(prices=list(ln["steps"]), gates=list(ln.get("playerLevels") or []),
                             amounts=list(ln["perStep"]), band=list(ln.get("bandStuds") or []),
                             features=list(ln.get("features") or []), effect=ln["effect"], family=grm["family"],
                             xp=grm.get("xp"), counts=ln["countsForLevel"], levels=len(grm["levels"]))
    return out


def config_matches_proposal(cfgp):
    """Contrôle 12 : chaque valeur de la Config = la proposition (prix, portes, effets, bandes, fonctions, D11)."""
    bad = []
    if set(cfgp) != set(PROPOSAL):
        return [f"lignes {sorted(cfgp)} au lieu de {sorted(PROPOSAL)}"]
    for a, p in PROPOSAL.items():
        c = cfgp[a]
        want = dict(prices=p["prices"], gates=p["gates"], amounts=p.get("perStep", p.get("board")),
                    band=p.get("band", []), features=p.get("features", []), effect=CONFIG_EFFECT[a])
        for k, v in want.items():
            got = c[k]
            same = (len(got) == len(v) and all(abs(x - y) < 1e-9 if isinstance(y, float) else x == y
                                                 for x, y in zip(got, v))) if isinstance(v, list) else got == v
            if not same:
                bad.append(f"{a}.{k} = {got} (proposition {v})")
        if c["family"] != "None" or c["xp"] is not False or c["counts"] or c["levels"]:
            bad.append(f"{a} : family/xp/countsForLevel/levels = {c['family']}/{c['xp']}/{c['counts']}/{c['levels']}"
                       " (attendu None/false/false/0)")
    return bad


# ---------------------------------------------------------------------------
# 1. Niveaux -> chiffres de la dameuse.
# ---------------------------------------------------------------------------
def machine(ns, nw, nc):
    """Vitesse machine (m/s), facteur d'usure de la largeur, bande (studs), sortie du garage (s), fonctions."""
    p = PROPOSAL
    speed = SPEED0 + sum(p["Speed"]["perStep"][:ns])
    wear = 1 - sum(p["Width"]["perStep"][:nw])
    band = p["Width"]["band"][nw - 1] if nw else BAND0
    board = p["Comfort"]["board"][nc - 1] if nc else BOARD0
    feats = set(p["Comfort"]["features"][:nc])
    return dict(speed=speed, wear=wear, band=band, board=board, feats=feats)


def pass_seconds(length, m, tree_speed=0.0):
    return m["board"] + length / (m["speed"] * (1 + min(tree_speed, TREE_SPEED_CAP))) + FINISH_S


def night_plan(lengths_q, m, tree_speed):
    """Passages d'une nuit. lengths_q : [(indice, longueur, qualité moyenne)]. Renvoie [(début, fin, indice)], le
    temps en cabine (remontées arrêtées) et le nombre d'appuis. Ordre du serveur : la moins damée, puis la plus
    longue (GroomerRules.PickSlope)."""
    order = sorted(lengths_q, key=lambda x: (round(x[2], 2), -x[1]))
    speed = m["speed"] * (1 + min(tree_speed, TREE_SPEED_CAP))
    t, out, cab, presses = 0.0, [], 0.0, 0
    chain = "Chain" in m["feats"]
    for k, (idx, length, q) in enumerate(order):
        if t >= NIGHT_S:
            break
        if chain and k > 0:
            start = t
            t += TRANSFER_S + length / speed
            out.append((start, t, idx))
            cab += t - start
        else:
            if k > 0:
                t += RESTART_S
                if t >= NIGHT_S:
                    break
            presses += 1
            start = t
            t += m["board"] + length / speed
            out.append((start, t, idx))
            cab += t - start
        if not chain:
            t += FINISH_S
            cab += FINISH_S
    if chain and out:  # une seule pause « Piste damée ! » à la fin de l'enchaînement
        cab += FINISH_S
    return out, cab, presses


# ---------------------------------------------------------------------------
# 2. Arbre (branche Pistes) à l'heure t : vitesse, usure, neige de culture, ski de nuit.
# ---------------------------------------------------------------------------
_, _, ST_C, _ = SIM.simulate("central")
TREE_TL = {pol: FS.buy_timeline(ST_C, FS.SIG_RETAINED, pol) for pol in ("réparti", "concentré")}


def tree_at(t_s, pol="réparti", tree=True):
    if not tree:
        return dict(speed=0.0, wear=1.0, floor=0.0, night=0.0)
    owned = FS.owned_at(TREE_TL[pol], t_s)
    sp = wr = 0.0
    floor = night = 0.0
    for i in owned:
        node = FS.CONFIG.get(i)
        if not node:
            continue
        sp += node["eff"].get("GroomerSpeed", 0)
        wr += node["eff"].get("SnowWear", 0)
        if node["rule"] == "ArtificialSnow":
            floor = GROOMED
        if node["rule"] == "NightSkiing":
            night = 0.20
    return dict(speed=min(sp, TREE_SPEED_CAP), wear=1 - min(wr, TREE_WEAR_CAP), floor=floor, night=night)


# ---------------------------------------------------------------------------
# 3. Neige sur plusieurs cycles à trafic figé (minute de jeu T).
# ---------------------------------------------------------------------------
def snow_run(t_min, slope_set, m, tr, scn="central", every=1, cycles=6, start_q=50.0):
    slopes = [ln for (op, ln) in SLOPE_SETS[slope_set] if op <= t_min]
    n = len(slopes)
    served = US.served_curve(t_min, SIM.SCENARIOS[scn])
    wear_factor = max(WEAR_FLOOR_FACTOR, tr["wear"] * m["wear"])
    rate = served * DESCENTS / n * WEAR * wear_factor / 60.0  # qualité perdue par seconde, par piste
    q = [start_q] * n
    floor = tr["floor"]
    step = 1.0
    total = int(cycles * CYCLE_S)
    plan = []
    stats = dict(term=0.0, q=0.0, samples=0, cab=0.0, nights=0, groomed_all=0, ok72=0, presses=0, hold=0.0,
                 damee_min=None)
    groom_at = {}
    for s in range(total):
        tc = s % CYCLE_S
        cyc = s // CYCLE_S
        if tc == DAY_S:  # début de la nuit
            plan = []
            if cyc % every == 0:
                plan, cab, presses = night_plan([(i, slopes[i], q[i]) for i in range(n)], m, tr["speed"])
                if cyc >= cycles // 2:
                    stats["cab"] += cab
                    stats["nights"] += 1
                    stats["presses"] += presses
                    stats["hold"] += 0 if "Cruise" in m["feats"] else sum(b - a for a, b, _ in plan)
                    if len(plan) == n:
                        stats["groomed_all"] += 1
            groom_at = {}
            for a, b, i in plan:
                groom_at.setdefault(int(DAY_S + b) % CYCLE_S if DAY_S + b >= CYCLE_S else int(DAY_S + b), []).append(i)
        for i in groom_at.get(tc, []):
            q[i] = 100.0
        q = [max(floor, x - rate * step) if x > floor else x for x in q]
        if cyc >= cycles // 2:
            stats["samples"] += 1
            stats["q"] += sum(q) / n
            stats["term"] += sum(math.floor(x * SNOW_MAX / 100 + 0.5) for x in q) / n
            if tc >= DAY_S and min(q) >= GROOMED:
                stats["ok72"] = 1
    stats["term"] /= max(1, stats["samples"])
    stats["q"] /= max(1, stats["samples"])
    stats["cab"] /= max(1, stats["nights"])
    stats["presses"] /= max(1, stats["nights"])
    stats["hold"] /= max(1, stats["nights"])
    stats["n"] = n
    stats["rate_min"] = rate * 60
    stats["damee_min"] = (100 - max(GROOMED, floor)) / (rate * 60) if rate > 0 and floor < GROOMED else math.inf
    return stats


# ---------------------------------------------------------------------------
# 4. Achats : 12 pastilles dans economy_upgrades_sim.
# ---------------------------------------------------------------------------
def level_time(levels, lvl):
    for t, lv in levels:
        if lv >= lvl:
            return t
    return math.inf


def groomer_lines(scn):
    _, _, st, _ = SIM.simulate(scn)
    lines = []
    for axis, spec in PROPOSAL.items():
        gates = [max(US.CARNET, level_time(st["levels_t"], g)) for g in spec["gates"]]
        lines.append(dict(key=f"Groomer/{axis}", fam="GROOMER", priority=False, prices=list(spec["prices"]),
                          effect=f"Groomer{axis}", amounts=list(spec.get("perStep", spec.get("board"))), pads=0,
                          req=[], gates=gates, counts=False))
    return lines, st


def run_buys(scn, with_groomer):
    cfg = FS.PC.load_config()
    lines = US.catalog_before(cfg)
    st = None
    if with_groomer:
        g, st = groomer_lines(scn)
        lines = lines + g
    side = US.side_runs(scn)
    buys, _ = US.simulate(lines, scn, side)
    return lines, buys, side, st


def gaps(buys, side, a=25 * 60, b=6 * 3600):
    times = sorted([t for t, *_ in buys] + list(side["side_buys"]))
    times = [t for t in times if a <= t <= b]
    g = sorted((y - x) / 60 for x, y in zip(times, times[1:]))
    return g


def owned_levels(buys, t):
    n = {"Speed": 0, "Width": 0, "Comfort": 0}
    for tb, key, idx, _ in buys:
        if key.startswith("Groomer/") and tb <= t:
            n[key.split("/")[1]] = idx
    return n


# ---------------------------------------------------------------------------
# 5. Programme principal.
# ---------------------------------------------------------------------------
def main():
    results = []

    def chk(label, ok, detail=None):
        results.append(ok)
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {label}" + ("" if ok or detail is None else f" : {detail}"))

    print("Valeurs lues dans la Config")
    print(f"  vitesse {SPEED0} m/s, sortie du garage {BOARD0:.0f} s, fin {FINISH_S} s, coût par passage {PASS_COST:.0f} ;"
          f" usure {WEAR} par descente, « Damée » >= {GROOMED:.0f}, terme Neige 0..{SNOW_MAX:.0f} ; nuit {NIGHT_S:.0f} s"
          f" sur {CYCLE_S:.0f} s ; arbre : dameuse <= +{TREE_SPEED_CAP * 100:.0f} %, usure <= −{TREE_WEAR_CAP * 100:.0f} %")
    cfgp = proposal_from_config()
    print("  Upgrades.Groomer dans la Config : " + ("présent" if cfgp else "absent (valeurs de la proposition)"))

    # --- Tableau 1 : durée d'un passage.
    print("\n1. Secondes pour damer la piste de référence (316 m), accélérateur tenu, fin comprise")
    print(f"  {'niveau':<8}{'vitesse':>9}{'sans arbre':>12}{'arbre +20 %':>13}   ressenti")
    feel = ["(aujourd'hui)", "chenilles à crampons acier, moteur plus aigu", "fraise haute vitesse, gerbe de neige",
            "moteur V8, double échappement chromé"]
    sec = []
    for ns in range(NS + 1):
        mm = machine(ns, 0, 0)
        a, b = pass_seconds(REF_LEN, mm), pass_seconds(REF_LEN, mm, 0.20)
        sec.append(a)
        print(f"  V{ns:<7}{mm['speed']:>7.1f} m/s{a:>9.1f} s{b:>11.1f} s   {feel[ns]}")
    full = machine(*TOP)
    print(f"  tout au max (V{NS}, confort {NC}, arbre +20 %) : {pass_seconds(REF_LEN, full, 0.20):.1f} s"
          f" ({full['speed'] * 1.2:.2f} m/s = {full['speed'] * 1.2 * 3.6:.0f} km/h)")

    print("\n2. Largeur damée : bande de stries derrière la dameuse et tenue de la neige (1 h de jeu, 3 pistes, sans arbre)")
    for nw in range(NW + 1):
        mm = machine(0, nw, 0)
        s = snow_run(60, "lancement", mm, tree_at(0, tree=False))
        print(f"  L{nw} : bande {mm['band']:>5.1f} studs, usure × {mm['wear']:.2f} : reste « Damée » {s['damee_min']:>5.1f} min"
              f" après un damage ; neige moyenne {s['q']:>5.1f} ; terme Neige moyen {s['term']:.2f} / {SNOW_MAX:.0f}")

    print("\n3. Confort : sortie du garage, appuis et secondes à tenir R2 par nuit (3 pistes, 1 h, sans arbre)")
    for nc in range(NC + 1):
        mm = machine(0, 0, nc)
        s = snow_run(60, "lancement", mm, tree_at(0, tree=False))
        print(f"  C{nc} : sortie {mm['board']:.0f} s, {s['presses']:.0f} appui(s), R2 tenu {s['hold']:>5.0f} s, en cabine"
              f" {s['cab']:>5.0f} s/nuit, fonctions : {', '.join(sorted(mm['feats'])) or '—'}")

    # --- Achats.
    print(f"\n4. Achat des {NS + NW + NC} pastilles (le joueur achète la moins chère dès qu'elle est ouverte)")
    runs = {}
    for scn in ("prudent", "central", "rapide"):
        lines0, buys0, side0, _ = run_buys(scn, False)
        lines1, buys1, side1, st = run_buys(scn, True)
        runs[scn] = (lines0, buys0, side0, lines1, buys1, side1, st)
        gb = [(t, k, i, p) for t, k, i, p in buys1 if k.startswith("Groomer/")]
        print(f"  {scn:<8} " + " · ".join(f"{k.split('/')[1][0]}{i} {US.mmss(t)}" for t, k, i, p in gb))
    lines0, buys0, side0, lines1, buys1, side1, st_c = runs["central"]

    # --- Rentabilité au moment de l'achat (central).
    print("\n5. Rentabilité de chaque pastille au moment de son achat (central, réparti ; pistes U3)")
    print(f"  {'':<4}{'achat':>8}{'prix':>11}{'min de recette':>15}{'gain':>30}{'retour':>12}")
    tbar = {k: t for t, k, i, p in buys1 if k in ("TBar/Level3", "TBar/Level4")}
    bench = []
    for key in ("TBar/Level3", "TBar/Level4"):
        if key in tbar:
            price = 300_000 if key.endswith("3") else 1_500_000
            bench.append(price / 100 / US.income(tbar[key] / 60, SIM.SCENARIOS["central"]))
    payback, payback_hi, width_cost, affordable, share = {}, {}, {}, [], {}
    gates_c = {ln["key"]: ln["gates"] for ln in lines1 if ln["key"].startswith("Groomer/")}
    for t, key, idx, price in [(t, k, i, p) for t, k, i, p in buys1 if k.startswith("Groomer/")]:
        axis = key.split("/")[1]
        tm = t / 60
        inc = US.income(tm, SIM.SCENARIOS["central"])
        tr = tree_at(t)
        before = owned_levels(buys1, t - 1)
        after = dict(before)
        after[axis] = idx
        m0, m1 = machine(before["Speed"], before["Width"], before["Comfort"]), machine(after["Speed"], after["Width"],
                                                                                         after["Comfort"])
        s0, s1 = snow_run(tm, "U3", m0, tr), snow_run(tm, "U3", m1, tr)
        night_inc = inc * (1 + tr["night"])
        saved_cab = s0["cab"] - s1["cab"]
        dterm = s1["term"] - s0["term"]
        cyc_min = CYCLE_S / 60
        per_min = (saved_cab / 60 * night_inc * LOSS_SHARE + dterm * SNOW_VALUE * inc * cyc_min) / cyc_min
        per_min_hi = (saved_cab / 60 * night_inc * 1.0 + max(0, dterm) * 0.01 * inc * cyc_min) / cyc_min
        pb = price / 100 / per_min if per_min > 0 else math.inf
        payback[(axis, idx)] = pb
        share[(axis, idx)] = per_min / inc
        payback_hi[(axis, idx)] = price / 100 / per_min_hi if per_min_hi > 0 else math.inf
        gate_t = gates_c[key][idx - 1]
        affordable.append((axis, idx, price / 100 / US.income(gate_t / 60, SIM.SCENARIOS["central"])))
        if axis == "Width":
            width_cost[idx] = (price / 100 / inc) / dterm if dterm > 1e-9 else math.inf
        gain = f"   cabine −{saved_cab:.0f} s/nuit, Neige {dterm:+.2f}"
        print(f"  {axis[0]}{idx:<3}{US.mmss(t):>8}{price / 100:>10,.0f} €{price / 100 / inc:>12.2f} min{gain:>30}"
              f"{(US.mmss(pb * 60) if pb < 1e6 else '—'):>12}".replace(",", " "))
    print("  retour = prix / (argent des remontées qui tournent en plus + valeur du terme Neige), hypothèses centrales ;"
          " confort : surtout du temps et des appuis en moins (voir tableau 3)")

    # --- Rythme.
    g0, g1 = gaps(buys0, side0), gaps(buys1, side1)
    last0 = max(t for t, *_ in buys0)
    last1 = max(t for t, k, *_ in buys1 if not k.startswith("Groomer/"))
    print(f"\n6. Rythme des achats 25 min - 6 h (central) : écart médian {g0[len(g0) // 2]:.2f} → {g1[len(g1) // 2]:.2f} min,"
          f" plus long {g0[-1]:.2f} → {g1[-1]:.2f} min ; dernière pastille des autres familles {US.mmss(last0)} →"
          f" {US.mmss(last1)}")

    # --- Poids total.
    t3 = 180
    tr3 = tree_at(t3 * 60)
    s_base = snow_run(t3, "U3", machine(0, 0, 0), tr3)
    s_full = snow_run(t3, "U3", machine(*TOP), tr3)
    inc3 = US.income(t3, SIM.SCENARIOS["central"])
    cyc_min = CYCLE_S / 60

    def weight(loss, snow):
        return ((s_base["cab"] - s_full["cab"]) / 60 * inc3 * (1 + tr3["night"]) * loss
                + (s_full["term"] - s_base["term"]) * snow * inc3 * cyc_min) / (inc3 * cyc_min)
    gain3, gain3_hi = weight(LOSS_SHARE, SNOW_VALUE), weight(1.0, 0.01)
    cost_base = s_base["cab"] / 60 * (1 + tr3["night"]) / cyc_min
    print(f"\n7. Poids des {NS + NW + NC} pastilles ensemble à 3 h (U3) : +{gain3 * 100:.2f} % de recette (central),"
          f" +{gain3_hi * 100:.2f} % (bornes hautes : perte 100 %, 1 % par point de Neige) ; cabine {s_base['cab']:.0f} →"
          f" {s_full['cab']:.0f} s/nuit ; nuits où toutes les pistes sont damées {s_base['groomed_all']}/{s_base['nights']}"
          f" → {s_full['groomed_all']}/{s_full['nights']}")
    print(f"  À SIGNALER : damer arrête les remontées ; sans amélioration, à 3 h avec 5 pistes, c'est {s_base['cab']:.0f} s"
          f" par cycle de {CYCLE_S / 60:.0f} min, soit jusqu'à {cost_base * 100:.0f} % de la recette si toute la file"
          f" est perdue (borne haute, à mesurer en Play).")

    # --- Jamais bloquant.
    print("\n8. Jamais bloquant (aucune amélioration de la dameuse)")
    m0 = machine(0, 0, 0)
    no_tree = tree_at(0, tree=False)
    launch_one = snow_run(60, "lancement", m0, no_tree)
    u3 = {tm: snow_run(tm, "U3", m0, tree_at(tm * 60)) for tm in (180, 300, 480)}
    u3_bare = {tm: snow_run(tm, "U3", m0, no_tree) for tm in (180, 300, 480)}
    u3_full = {tm: snow_run(tm, "U3", machine(*TOP), tree_at(tm * 60)) for tm in (180, 300, 480)}
    bare_full = {tm: snow_run(tm, "U3", machine(*TOP), no_tree) for tm in (180, 300, 480)}
    launch_72 = {tm: snow_run(tm, "lancement", m0, no_tree)["ok72"] for tm in (60, 180, 300, 480)}
    print("  lancement, mission 7.2 sans amélioration ni arbre : "
          + ", ".join(f"{US.mmss(tm * 60)} {'possible' if ok else 'IMPOSSIBLE'}" for tm, ok in launch_72.items()))
    print(f"  lancement (1 h, sans arbre) : {launch_one['groomed_all']}/{launch_one['nights']} nuits où les 3 pistes"
          f" sont damées ; en cabine {launch_one['cab']:.0f} s sur {NIGHT_S:.0f}")
    for tm in u3:
        print(f"  U3 à {US.mmss(tm * 60)} : sans amélioration (arbre réparti) {u3[tm]['groomed_all']}/{u3[tm]['nights']}"
              f" nuits complètes, mission 7.2 {'possible' if u3[tm]['ok72'] else 'IMPOSSIBLE'} ; sans arbre non plus :"
              f" 7.2 {'possible' if u3_bare[tm]['ok72'] else 'impossible'} ; tout au max : {u3_full[tm]['groomed_all']}/"
              f"{u3_full[tm]['nights']} nuits complètes, en cabine {u3_full[tm]['cab']:.0f} s ; tout au max sans arbre :"
              f" 7.2 {'possible' if bare_full[tm]['ok72'] else 'impossible'}")
    print("  Sans la Neige de culture (PIS-SA, plancher 60), 5 pistes à fort trafic ne restent pas toutes « Damées » d'une"
          " nuit à l'autre : la 7.2 dépend alors de la règle de la mission (voir la spec §8), pas des améliorations.")

    # --- Contrôles.
    print("\nContrôles")
    chk(f"1. base = Config : piste de référence damée en {sec[0]:.1f} s (GDD : 63 s ± 3 s, fin de 2,5 s non comptée)",
        abs(sec[0] - FINISH_S - 63) <= 3 and SPEED0 == 6 and BOARD0 == 10 and PASS_COST == 0)
    top = machine(*TOP)
    chk(f"2. plafonds : machine {top['speed']:.1f} <= {SPEED_MAX_MACHINE} m/s, avec l'arbre"
        f" {top['speed'] * (1 + TREE_SPEED_CAP):.2f} <= {SPEED_MAX_TOTAL} m/s, largeur −{(1 - top['wear']) * 100:.0f} %"
        f" d'usure (<= −{TREE_WEAR_CAP * 100:.0f} %, comme l'arbre), avec l'arbre × {(1 - TREE_WEAR_CAP) * top['wear']:.2f}"
        f" ramené au plancher {WEAR_FLOOR_FACTOR}, sortie >= {BOARD_MIN} s ;"
        f" {NS} + {NW} + {NC} pastilles",
        top["speed"] <= SPEED_MAX_MACHINE + 1e-9 and top["speed"] * (1 + TREE_SPEED_CAP) <= SPEED_MAX_TOTAL + 1e-9
        and 1 - top["wear"] <= TREE_WEAR_CAP + 1e-9 and (1 - TREE_WEAR_CAP) * top["wear"] >= WEAR_FLOOR_FACTOR - 0.02
        and top["board"] >= BOARD_MIN
        and (NS, NW, NC) == (3, 4, 4))
    sp_steps = [sec[i] - sec[i + 1] for i in range(NS)]
    sp_pct = [machine(i + 1, 0, 0)["speed"] / machine(i, 0, 0)["speed"] - 1 for i in range(NS)]
    dm = [snow_run(60, "lancement", machine(0, nw, 0), no_tree)["damee_min"] for nw in range(NW + 1)]
    w_steps = [dm[i + 1] - dm[i] for i in range(NW)]
    boards = [BOARD0] + PROPOSAL["Comfort"]["board"]
    chk(f"3. chaque pastille se sent : vitesse +{min(sp_pct) * 100:.1f} % et −{min(sp_steps):.1f} s au moins par niveau"
        f" (>= 10 %, >= 3,5 s), largeur +{min(w_steps):.1f} min « Damée » au moins (>= 1 min), confort : une fonction"
        f" nouvelle et −1 s de sortie au moins",
        min(sp_steps) >= 3.5 and min(sp_pct) >= 0.10 - 1e-9 and min(w_steps) >= 1
        and all(boards[i] - boards[i + 1] >= 1 for i in range(NC)))
    chk("4. jamais bloquant : sans aucune amélioration, les 3 pistes du lancement se dament chaque nuit et la mission"
        " 7.2 reste possible (1 h à 8 h, même sans arbre) ; avec les 5 pistes U3, 7.2 possible avec l'arbre réparti"
        " (3 h, 5 h, 8 h)",
        launch_one["groomed_all"] == launch_one["nights"] and all(launch_72.values())
        and all(u3[tm]["ok72"] for tm in u3))
    saved = min(u3[tm]["cab"] - u3_full[tm]["cab"] for tm in u3)
    chk(f"5. utile : tout au max, les 5 pistes U3 se dament chaque nuit, même sans arbre (la base sans arbre n'y arrive"
        f" pas) ; au moins 90 s de cabine en moins par nuit (3 h, 5 h, 8 h ; {saved:.0f} s)",
        all(u3_full[tm]["groomed_all"] == u3_full[tm]["nights"] for tm in u3_full)
        and all(bare_full[tm]["groomed_all"] == bare_full[tm]["nights"] for tm in bare_full)
        and any(u3_bare[tm]["groomed_all"] < u3_bare[tm]["nights"] for tm in u3_bare) and saved >= 90)
    sp_pb = {k: v for k, v in payback.items() if k[0] == "Speed"}
    worst_sp = max(sp_pb.values())
    chk(f"6. vitesse rentable : retour <= 60 min de jeu pour chaque niveau (hypothèse centrale ; pire"
        f" {worst_sp:.0f} min)", worst_sp <= 60)
    lo, hi = (min(bench), max(bench)) if bench else (0, math.inf)
    wc = list(width_cost.values())
    chk(f"7. largeur au prix du marché : minutes de recette par point de Neige moyen dans [1/3 ; 3] × téléski niv. 3-4"
        f" ({lo:.1f} à {hi:.1f} min/point) ; largeur {min(wc):.1f} à {max(wc):.1f}",
        bool(bench) and min(wc) >= lo / 3 and max(wc) <= hi * 3)
    worst_hi = min(payback_hi.values())
    best_share = max(share.values())
    chk(f"8. jamais dominant : aucune pastille remboursée en moins de 10 min même aux bornes hautes (pire"
        f" {worst_hi:.0f} min) ; chacune rapporte au plus une pastille de Publicité tardive (+1,5 % ; pire"
        f" +{best_share * 100:.2f} %) ; même au maximum, damer coûte encore des remontées arrêtées (pas une source"
        f" d'argent : {s_full['cab']:.0f} s par nuit)",
        worst_hi >= 10 and best_share <= 0.015 and s_full["cab"] > 0)
    chk(f"9. rythme DEC-043 : écart le plus long entre deux achats (25 min - 6 h) non allongé ({g0[-1]:.2f} →"
        f" {g1[-1]:.2f} min) et autres familles finies au plus 10 min plus tard ({US.mmss(last0)} → {US.mmss(last1)})",
        g1[-1] <= g0[-1] + 1e-9 and last1 - last0 <= 600)
    lo_a, hi_a = min(x[2] for x in affordable), max(x[2] for x in affordable)
    chk(f"10. prix abordables : chaque pastille vaut 0,1 à 1,5 min de recette quand elle s'ouvre (central :"
        f" {lo_a:.2f} à {hi_a:.2f})", lo_a >= 0.1 and hi_a <= 1.5)
    keys = ["GroomerSpeedMps", "GroomerWear", "GroomerBoardSeconds", "GroomerFeature"]
    chk("11. D11 : aucun effet d'argent, de multiplicateur, d'XP ni de Robux ; prix en euros du jeu, coût par passage 0",
        not any(f.lower() in k.lower() for k in keys for f in FORBIDDEN) and PASS_COST == 0)
    if cfgp:
        bad12 = config_matches_proposal(cfgp)
        chk("12. Config = proposition (Upgrades.Groomer : prix, portes de niveau, effets par pastille, bandes de"
            " stries, fonctions du confort ; famille None, sans XP, hors barre de niveau)"
            + ("" if not bad12 else " : " + " ; ".join(bad12)), not bad12)

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
