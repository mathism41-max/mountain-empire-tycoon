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

import math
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
# DEC-187 (Q1, 16/12) : Fête x2 ; durée du jeu (Config/EconomyProgression, 1er cadeau : partySeconds = 300), au lieu des
# 180 s d'avant. Mathis : « à la fin de la fête, il aura fait x4 par rapport au début » : x4 au moins garanti (F3).
PARTY_X, PARTY_S = 2.0, 300.0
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


# ---------------------------------------------------------------------------------------------------------------------
# DEC-183 (2026-12-15, Mathis) : (1) le bonus d'un achat MONTE doucement d'un achat à l'autre, jamais en baisse (rampe
# géométrique, points de passage RAMP_BP aux bords des paliers : +4,5 % au 1er achat, +12 % au dernier) ; (2) le grand chalet
# ne bloque plus : les paliers 4 à 7 s'ouvrent quand OPEN_SHARE des achats « hors chalet » du palier d'avant sont faits (saut
# Jump offert à l'ouverture), et ses 4 étages (CHALET) sont des achats à part, x CHALET_MULT chacun, au prix de
# CHALET_MINUTES minutes de recette à leur heure prévue (achat « de rêve », vers 25-30 min pour le 1er). Le saut de chaque palier
# absorbe le reste : la courbe D(a) (fin de palier) ne bouge pas.
# ---------------------------------------------------------------------------------------------------------------------
RAMP = (0.045, 0.058, 0.088)  # bonus du 1er achat, du 1er achat du palier 4, du dernier achat (géométrique entre les deux)
OPEN_SHARE = 0.8
SHARE_OPENED = (4, 5, 6, 7)  # paliers ouverts par la part d'achats (plus par un étage du chalet)
JUMP_MIN = 1.05  # saut offert minimal à l'ouverture d'un palier (rééquilibrage des paliers 4 à 7)
CHALET_MULT = 1.5
CHALET_MINUTES = 3.0
MAX_PRICE = 25_000_000_000_000  # EconomyMult.MaxPrice
# (clé, palier où il est vendu et acheté dans la simulation, rang d'insertion dans ce palier : après ses prérequis)
# DEC-183 (relecture du 15/12) : le toit passe du rang 50 au rang 25 du palier 4 : le x1,5 tombe au milieu du palier 4 (le
# creux 30 min -> 1 h disparaît, F2 revient dans x/÷ 2).
# DEC-184 : rez-de-chaussée au rang 20 du palier 3 et toit au rang 15 du palier 4 (le palier 3 s'ouvre un peu plus tard).
CHALET = (("GC:Ground", 3, 20), ("GC:Roof", 4, 15), ("GC:Lounge", 5, 13), ("GC:Suite", 7, 6))
CARRY_2_TO_3 = 1.5  # DEC-184 : saut déplacé du palier 2 vers le palier 3 (réglé pour retrouver la vitesse publiée)
# DEC-186 (Play de Mathis, 16/12 : « 1,3 M pour +2,1 K €/s, c'est ridicule », 5 min à tourner pour la section 3) : le
# palier 2 garde ses T2_KEEP premiers achats, à ~+10 % chacun (même produit total que ses 25 achats d'avant), prix x
# T2_PRICE_X ; ses derniers achats passent en tête du palier 3 (bonus du début du palier 3, prix x T2_MOVED_PRICE_X, le
# saut du palier 3 rend leur part) ; section 3 du télésiège (ouvreur du palier 3) à T3_OPENER. Réglages à retoucher après
# les gros chantiers (Mathis) : changer ces valeurs (jusqu à PAYBACK_MAX_BY_TIER) puis relancer --write.
T2_KEEP = 13
# DEC-191 (16/12 soir, Mathis : « pas de mur, pas de baisse, en attendant la vallée ») : plus de découpe du palier 2 (ses
# achats restent réguliers, comme les autres paliers : aucun bonus ne baisse d'un palier à l'autre) ; le mur est évité par
# le plafond de remboursement à 4 min aux paliers 2 et 3. T2_SPLIT = True rétablit DEC-186 (A+).
T2_SPLIT = False
T2_PRICE_X = 2.0
T2_MOVED_PRICE_X = 3.0
T3_OPENER = 4_000_000
T3_JUMP_X = 0.9  # DEC-186 (A+) : saut du palier 3 un peu réduit, sinon ses achats moins chers emballent la suite (F2)
PAYBACK_MAX_BY_TIER = {2: 4.0, 3: 4.0}  # DEC-186 / DEC-191 : aux paliers 2 et 3, aucun achat ne coûte plus de 4 min de recette (joueur moyen)
PAYBACK_MAX_MIN = 6.9  # aucun achat de l'échelle ne demande plus de 7 min de recette pour se rembourser (F5, joueur moyen)


def chalet_keys():
    return {k for k, _t, _r in CHALET}


def _tier_budgets(cfg, lad):
    """log du facteur que les achats + le saut doivent apporter à chaque palier (plan D(a), base et étages du chalet ôtés)."""
    _it, _t, r0 = ems.pal0_items()
    B, cap, state = r0, CAP0, {"speed": 0, "staff": STAFF0}
    floors = {}
    for _k, tier, _r in CHALET:
        floors[tier] = floors.get(tier, 0) + 1
    out = []
    for t, tl in zip(cfg["tiers"], lad):
        b_in = B
        for k in t["keys"]:
            cap *= cap_factor(k, state)
            B = min(B * FLOW_STEP, cap)
        g = B / b_in
        t["base_g"] = g
        out.append(math.log(tl["r_out"] / tl["r_in"] / g) - math.log(CHALET_MULT) * floors.get(t["tier"], 0))
    return out


def rebalance(cfg, lad):
    """Paliers 4 à 7 : la rampe 5,8 % -> 9 % doit tenir dans le budget de chaque palier avec un saut >= JUMP_MIN. Le palier 4
    (99 achats) en a trop : ses derniers achats passent en tête du palier 5, ceux du 5 en tête du 6, etc. (prix gardés)."""
    tiers = [t for t in cfg["tiers"] if t["tier"] >= 4]
    budgets = _tier_budgets(cfg, lad)[3:]
    n = sum(t["count"] for t in tiers)
    g = [RAMP[1] * (RAMP[2] / RAMP[1]) ** (k / (n - 1)) for k in range(n)]
    cum = [0.0]
    for x in g:
        cum.append(cum[-1] + math.log(1 + x))
    target, c, k0 = [], 0.0, 0
    for i, b in enumerate(budgets):
        c += b
        k = n if i == len(budgets) - 1 else max(kk for kk in range(k0, n + 1) if cum[kk] <= c - math.log(JUMP_MIN) * (i + 1))
        target.append(k - k0)
        k0 = k
    for i in range(len(tiers) - 1):  # cascade : excédent du palier i -> tête du palier i + 1
        extra = tiers[i]["count"] - target[i]
        if extra > 0:
            moved_k, moved_p = tiers[i]["keys"][-extra:], tiers[i]["prices"][-extra:]
            del tiers[i]["keys"][-extra:], tiers[i]["prices"][-extra:]
            tiers[i + 1]["keys"][0:0] = moved_k
            tiers[i + 1]["prices"][0:0] = moved_p
        elif extra < 0:
            take = -extra
            moved_k, moved_p = tiers[i + 1]["keys"][:take], tiers[i + 1]["prices"][:take]
            del tiers[i + 1]["keys"][:take], tiers[i + 1]["prices"][:take]
            tiers[i]["keys"].extend(moved_k)
            tiers[i]["prices"].extend(moved_p)
        for t in (tiers[i], tiers[i + 1]):
            t["count"] = len(t["keys"])


def ramp_all(cfg):
    """Bonus de chaque clé, dans l'ordre de l'échelle : 4,5 % -> 5,8 % sur les paliers 1 à 3, 5,8 % -> 9 % sur les paliers 4 à 7."""
    early = [t for t in cfg["tiers"] if t["tier"] < 4]
    late = [t for t in cfg["tiers"] if t["tier"] >= 4]
    for group, lo, hi, closed in ((early, RAMP[0], RAMP[1], False), (late, RAMP[1], RAMP[2], True)):
        n = sum(t["count"] for t in group)
        span = (n - 1) if closed else n
        i = 0
        for t in group:
            gl = [lo * (hi / lo) ** ((i + k) / span) for k in range(t["count"])]
            i += t["count"]
            t["gains"] = {k: round(x, 5) for k, x in zip(t["keys"], gl)}
            t["gain"] = round(sum(gl) / len(gl), 5)


def calibrate_cfg(cfg):
    """Bonus en rampe (un par clé) ; saut de chaque palier = ce qui reste pour retomber sur le plan D(a) en fin de palier."""
    lad = ladder()
    for _ in range(4):  # la base d'un palier change avec ses clés : on recale jusqu'à ce que les effectifs ne bougent plus
        before = [t["count"] for t in cfg["tiers"]]
        rebalance(cfg, lad)
        if [t["count"] for t in cfg["tiers"]] == before:
            break
    ramp_all(cfg)
    budgets = _tier_budgets(cfg, lad)
    for t, b in zip(cfg["tiers"], budgets):
        used = sum(math.log(1 + x) for x in t["gains"].values())
        t["jump"] = round(math.exp(b - used), 3)
        if t["tier"] in SHARE_OPENED:
            t["opener_key"] = None
            t["opener"] = 0
    # DEC-184 : une part du saut du palier 2 passe au palier 3 (début aussi lent que la version publiée, 17 min ~13,6 k €/s).
    tiers = {t["tier"]: t for t in cfg["tiers"]}
    tiers[2]["jump"] = round(tiers[2]["jump"] / CARRY_2_TO_3, 3)
    tiers[3]["jump"] = round(tiers[3]["jump"] * CARRY_2_TO_3, 3)
    split_tier2(tiers[2], tiers[3])
    cfg["chalet"] = [dict(key=k, tier=tier, rank=rank, price=1) for k, tier, rank in CHALET]
    for _ in range(6):  # prix des étages : CHALET_MINUTES minutes de recette à leur heure (joueur moyen), stable en 2-3 tours
        o = simulate_cfg(cfg, 8.0, 1.0)
        for c in cfg["chalet"]:
            c["price"] = min(sig3(CHALET_MINUTES * 60 * o["chalet_eps"][c["key"]]), MAX_PRICE)
        cap_paybacks(cfg, o)
    return cfg


def split_tier2(t2, t3):
    """DEC-186 : palier 2 en T2_KEEP achats plus forts (même produit total), ses derniers achats en tête du palier 3."""
    if not T2_SPLIT:  # DEC-191 : palier 2 régulier ; on garde la section 3 à T3_OPENER et le saut réduit du palier 3
        t3["opener"] = T3_OPENER
        t3["jump"] = round(t3["jump"] * T3_JUMP_X, 3)
        return
    keep = min(T2_KEEP, t2["count"])
    if keep >= t2["count"]:
        return
    total = sum(math.log(1 + t2["gains"][k]) for k in t2["keys"])
    moved_k, moved_p = t2["keys"][keep:], t2["prices"][keep:]
    t2["keys"], t2["prices"] = t2["keys"][:keep], [sig3(p * T2_PRICE_X) for p in t2["prices"][:keep]]
    base = [t2["gains"][k] for k in t2["keys"]]
    r = total / sum(math.log(1 + g) for g in base)
    t2["gains"] = {k: round((1 + g) ** r - 1, 5) for k, g in zip(t2["keys"], base)}
    t2["gain"] = round(sum(t2["gains"].values()) / keep, 5)
    g3 = min(t3["gains"].values())
    t3["keys"][0:0] = moved_k
    t3["prices"][0:0] = [sig3(p * T2_MOVED_PRICE_X) for p in moved_p]
    for k in moved_k:
        t3["gains"][k] = g3
    t3["jump"] = round(t3["jump"] / (1 + g3) ** len(moved_k) * T3_JUMP_X, 3)
    t3["opener"] = T3_OPENER
    t2["count"], t3["count"] = len(t2["keys"]), len(t3["keys"])


def cap_paybacks(cfg, o):
    """DEC-183 : un achat de fin de palier trop cher pour ce qu'il rapporte (> PAYBACK_MAX_MIN minutes, joueur moyen) est
    ramené à cette durée ; les prix d'avant dans le palier restent croissants (jamais au-dessus du suivant)."""
    pay = {}
    for x in o["buys"]:
        if len(x) > 4 and x[2] > 0:
            pay[x[4]] = x[1] / x[2] / 60
    for t in cfg["tiers"]:
        pr = t["prices"]
        cap = PAYBACK_MAX_BY_TIER.get(t["tier"], PAYBACK_MAX_MIN)
        for i, k in enumerate(t["keys"]):
            m = pay.get(k)
            if m is not None and m > cap:
                pr[i] = sig3(pr[i] * cap / m)
        for i in range(len(pr) - 2, -1, -1):
            if pr[i] > pr[i + 1]:
                pr[i] = pr[i + 1]


def build_cfg(cfg=None):
    import copy
    cfg = ems.gen_objects() if cfg is None else copy.deepcopy(cfg)
    for t in cfg["tiers"]:
        t["keys"] = list(t["keys"])
        t["prices"] = list(t["prices"])
    apply_moves(cfg["tiers"])
    return calibrate_cfg(cfg)


HEADER = (
    "-- DEC-181 / DEC-183 (2026-12-15, Mathis) : GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_flux_sim.py --write` (le contrôle R5\n"
    "-- d'economy_multiplicative_sim compare à cette sortie). €/s = BASE (clients servis/min x dépense, plafonnée par le guichet) x MULTIPLICATEUR.\n"
    "-- DEC-183 : le bonus garanti d'un achat (Gains[clé]) MONTE d'un achat à l'autre (+4,5 % au 1er, +8,8 % au dernier, jamais en baisse) ;\n"
    "-- les paliers 4 à 7 n'ont plus d'ouvreur : ils s'ouvrent quand OpenShare de leurs achats hors chalet (clés GC: et AC: exclues) du palier\n"
    "-- d'avant sont faits, et leur saut Jump est offert à l'ouverture. Les 4 étages du grand chalet (Chalet) multiplient la recette par\n"
    "-- Multiplier chacun, vendus à partir de SaleTier ; ils ne bloquent plus rien.\n"
)


def _render_tail(text):
    """Remplace les contrôles de forme d'ems (ouvreur obligatoire) par ceux de DEC-183."""
    head, _sep, _rest = text.partition("-- Contrôles de forme au chargement (un échec casse le require).")
    return head


def build_text(cfg=None):
    cfg = build_cfg() if cfg is None else cfg
    num = ems._num
    L = []
    L.append("\tTiers = {")
    for t in cfg["tiers"]:
        L.append("\t\t{")
        L.append(f"\t\t\tTier = {t['tier']},")
        L.append(f"\t\t\tJump = {num(float(t['jump']))},")
        L.append(f"\t\t\tGain = {num(float(t['gain']))},")
        L.append(f"\t\t\tRealGain = {num(float(t['real']))},")
        L.append(f"\t\t\tPurchases = {t['count']},")
        L.append(f"\t\t\tOpenerPrice = {num(t['opener'])},")
        if t.get("opener_key"):
            L.append(f"\t\t\tOpener = \"{t['opener_key']}\",")
        else:
            L.append(f"\t\t\tOpenShare = {num(float(OPEN_SHARE))},")
        L.append("\t\t\tPrices = {")
        pr = t["prices"]
        for i in range(0, len(pr), 6):
            L.append("\t\t\t\t" + ", ".join(num(x) for x in pr[i:i + 6]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t\tKeys = {")
        ks = t["keys"]
        for i in range(0, len(ks), 3):
            L.append("\t\t\t\t" + ", ".join(f'"{k}"' for k in ks[i:i + 3]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t\tGains = {")
        gs = [f'["{k}"] = {num(float(t["gains"][k]))}' for k in ks]
        for i in range(0, len(gs), 3):
            L.append("\t\t\t\t" + ", ".join(gs[i:i + 3]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t},")
    L.append("\t},")
    L.append("\tChalet = { -- DEC-183 : étages du grand chalet (achats « de rêve », hors du chemin obligatoire)")
    for c in cfg["chalet"]:
        L.append(f"\t\t{{ Key = \"{c['key']}\", Price = {num(c['price'])}, Multiplier = {num(float(CHALET_MULT))}, SaleTier = {c['tier']} }},")
    L.append("\t},")
    L.append("}")
    L.append("")
    L.append("-- Contrôles de forme au chargement (un échec casse le require).")
    L.append("local seenKeys: { [string]: boolean } = {}")
    L.append("local previousGain = 0")
    L.append("for _, tier in EconomyMult.Tiers do")
    L.append("\tassert(#tier.Prices == tier.Purchases and #tier.Keys == tier.Purchases, \"[Config.EconomyMult] nombre de prix ou de clés\")")
    L.append("\tassert(tier.Jump >= 1 and tier.Gain > 0, \"[Config.EconomyMult] saut ou gain\")")
    L.append("\tif tier.Tier == 3 then")
    L.append("\t\tpreviousGain = 0 -- DEC-186 : seule baisse permise, du palier 2 (~+10 %) au palier 3 (+5 %)")
    L.append("\tend")
    L.append("\tassert((tier.Opener ~= nil) ~= (tier.OpenShare ~= nil), \"[Config.EconomyMult] ouvreur OU part d'achats\")")
    L.append("\tif tier.Opener then")
    L.append("\t\tassert(not seenKeys[tier.Opener], \"[Config.EconomyMult] clé en double (ouvreur)\")")
    L.append("\t\tseenKeys[tier.Opener] = true")
    L.append("\telse")
    L.append("\t\tassert(tier.OpenShare > 0 and tier.OpenShare <= 1, \"[Config.EconomyMult] part d'ouverture\")")
    L.append("\tend")
    L.append("\tlocal last = 0")
    L.append("\tfor index, price in tier.Prices do")
    L.append("\t\tassert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, \"[Config.EconomyMult] prix\")")
    L.append("\t\tlast = price")
    L.append("\t\tlocal key = tier.Keys[index]")
    L.append("\t\tassert(not seenKeys[key], \"[Config.EconomyMult] clé en double\")")
    L.append("\t\tseenKeys[key] = true")
    L.append("\t\tlocal gain = tier.Gains[key]")
    L.append("\t\tassert(gain ~= nil and gain >= previousGain, \"[Config.EconomyMult] gain de la clé (DEC-183 : jamais en baisse)\")")
    L.append("\t\tpreviousGain = gain")
    L.append("\tend")
    L.append("end")
    L.append("for _, floor in EconomyMult.Chalet do")
    L.append("\tassert(not seenKeys[floor.Key] and floor.Price > 0 and floor.Multiplier > 1, \"[Config.EconomyMult] étage du chalet\")")
    L.append("\tseenKeys[floor.Key] = true")
    L.append("end")
    L.append("")
    L.append("local function deepFreeze<T>(value: T): T")
    L.append("\tif typeof(value) == \"table\" and not table.isfrozen(value :: any) then")
    L.append("\t\tfor _, item in value :: any do")
    L.append("\t\t\tdeepFreeze(item)")
    L.append("\t\tend")
    L.append("\t\ttable.freeze(value :: any)")
    L.append("\tend")
    L.append("\treturn value")
    L.append("end")
    L.append("")
    L.append("return deepFreeze(EconomyMult)")
    base = ems.render_objects(cfg)
    lines = base.split("\n")
    lines[3:5] = [HEADER.rstrip("\n")]
    base = "\n".join(lines)
    head = base[: base.index("\tTiers = {")]
    return head + "\n".join(L) + "\n"


def simulate_cfg(cfg, delay, hoard, cap_scale=1.0, party=True, horizon=2 * 3600.0, chalet=True):
    """Joueur qui achète la Config dans l'ordre (prix et bonus réels de chaque clé), base plafonnée par le guichet ; DEC-183 :
    étages du chalet achetés à leur rang (chalet=False : jamais achetés), saut offert à l'ouverture d'un palier sans ouvreur."""
    items0, _t, _r = ems.pal0_items()
    t, w, B, M = ems.T0_START_S, 0.0, ems.R_START, 1.0
    cap = CAP0 * cap_scale
    cstate = {"speed": 0, "staff": STAFF0}
    pts, buys = [(t, B * M)], []
    party_end = None
    chalet_eps = {}
    floors = {}
    for c in cfg.get("chalet", []):
        floors.setdefault(c["tier"], []).append(c)
    st = {"t": t, "w": w}

    def income(t0, t1):
        if party_end is None or t0 >= party_end:
            return B * M * (t1 - t0)
        cut = min(t1, party_end)
        return B * M * ((cut - t0) * PARTY_X + max(0.0, t1 - cut))

    def buy(price, after):
        need = price * (hoard if after else 1.0)
        while st["w"] < need:
            step = 1.0 if party_end and st["t"] < party_end else max(1.0, (need - st["w"]) / (B * M))
            st["w"] += income(st["t"], st["t"] + step)
            st["t"] += step
            if st["t"] > horizon:
                return False
        if after and delay > 0:
            st["w"] += income(st["t"], st["t"] + delay)
            st["t"] += delay
        st["w"] -= price
        return True

    for it in items0:
        if not buy(it["price"], False):
            break
        before = B * M
        B *= it["mult"]
        buys.append((st["t"], it["price"], B * M - before, 0))
        pts.append((st["t"], B * M))
    pre_carnet = B * M
    t_carnet = st["t"]
    party_end = st["t"] + PARTY_S if party else None
    end = None
    ok = True
    for tc in cfg["tiers"]:
        if tc["opener"] > 0 and not buy(tc["opener"], True):
            ok = False
            break
        M *= tc["jump"]
        pts.append((st["t"], B * M))
        if tc["tier"] == 1:
            pre_carnet = B * M
        extra = {c["rank"]: c for c in floors.get(tc["tier"], [])} if chalet else {}
        for i in range(1, tc["count"] + 1):
            if not buy(tc["prices"][i - 1], True):
                ok = False
                break
            before = B * M
            key = tc["keys"][i - 1]
            cap *= cap_factor(key, cstate)
            B = min(B * FLOW_STEP, cap)
            M *= 1 + tc["gains"][key]
            buys.append((st["t"], tc["prices"][i - 1], B * M - before, tc["tier"], key))
            pts.append((st["t"], B * M))
            c = extra.get(i)
            if c is not None:
                chalet_eps[c["key"]] = B * M
                if c["price"] > 0:
                    if not buy(c["price"], True):
                        ok = False
                        break
                    before = B * M
                    M *= CHALET_MULT
                    buys.append((st["t"], c["price"], B * M - before, tc["tier"]))
                    pts.append((st["t"], B * M))
        if not ok:
            break
    if ok:
        end = st["t"]
    party_exit = max((r for tt, r in pts if tt <= t_carnet + PARTY_S), default=pre_carnet)
    return dict(pts=pts, buys=buys, end=end, pre=pre_carnet, party_exit=party_exit, t_carnet=t_carnet, B=B,
                chalet_eps=chalet_eps)


def main_cfg(write):
    cfg = build_cfg()
    text = build_text(cfg)
    if write:
        with open(ems.mult_path(), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(f"--write : {os.path.relpath(ems.mult_path())} écrit ({len(text)} caractères)")
    print("Config DEC-181 : bonus garanti par palier")
    for t in cfg["tiers"]:
        gl = [t["gains"][k] for k in t["keys"]]
        print(f"  palier {t['tier']} : saut x{t['jump']}{' (offert à ' + str(int(OPEN_SHARE * 100)) + ' %)' if not t.get('opener_key') else ''},"
              f" {t['count']} achats de +{gl[0] * 100:.1f} % à +{gl[-1] * 100:.1f} %, base x{t['base_g']:.2f}")
    for c in cfg["chalet"]:
        print(f"  étage {c['key']} : x{CHALET_MULT}, {fmt(c['price'])} € (vendu au palier {c['tier']})")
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
    # DEC-184 (Mathis, 15/12 20 h 37) : début à la vitesse de la version publiée : tolérance d'origine rétablie.
    ok.append(("F1 sans fête, 17 min dans 14,6 k +-25 %", abs(nf[2] / 14600 - 1) <= 0.25))
    # DEC-183 : tolérance d'origine (x/÷ 2) rétablie le 15/12 : le toit du chalet (x1,5) au milieu du palier 4 comble le creux.
    ok.append(("F2 sans fête, 1 h dans 1,4 Md x/÷ 2", 0.5 <= nf[4] / 1.4e9 <= 2.0))
    mid = res[1]
    ok.append(("F3 1re fête (moyen) x4 au moins, x8 au plus (DEC-187)", 4.0 <= mid["party_exit"] / mid["pre"] <= 8.0))
    ok.append(("F4 fin du contenu (moyen) entre 1:10 et 1:40", mid["end"] is not None and 4200 <= mid["end"] <= 6000))
    pays = [x[1] / x[2] / 60 for x in mid["buys"] if x[3] >= 1 and x[2] > 0]
    ok.append(("F5 remboursement de chaque achat <= 7 min (moyen)", max(pays) <= 7.0))
    ok.append(("F6 aucun achat à +0 % après le carnet", all(t["gain"] >= 0.03 for t in cfg["tiers"])))
    # DEC-186 : seule exception, le passage du palier 2 (~+10 %) au palier 3 (+5 %), adouci par le saut d'ouverture.
    # DEC-191 : plus d'exception (palier 2 régulier) ; avec T2_SPLIT (DEC-186), le palier 2 reste hors contrôle.
    seq = [t["gains"][k] for t in cfg["tiers"] if not (T2_SPLIT and t["tier"] == 2) for k in t["keys"]]
    ok.append(("F7 bonus jamais en baisse d'un achat à l'autre, d'un palier à l'autre compris (DEC-183, DEC-191)", all(b >= a for a, b in zip(seq, seq[1:]))))
    ok.append(("F8 saut d'ouverture >= 1 à chaque palier", all(t["jump"] >= 1.0 for t in cfg["tiers"])))
    tg = next(b[0] for b in mid["buys"] if b[1] == cfg["chalet"][0]["price"])
    ok.append(("F9 1er étage du chalet acheté entre 25 et 32 min (moyen)", 1500 <= tg <= 1920))
    nc = simulate_cfg(cfg, 8.0, 1.0, chalet=False)
    ok.append(("F10 sans le chalet, le contenu hors chalet s'achète quand même (moyen, < 2 h)",
               len([b for b in nc["buys"] if b[3] >= 1]) >= sum(t["count"] for t in cfg["tiers"]) - 10 or nc["end"] is not None))
    # DEC-185 (liste de nuit du 15/12, Mathis) : hors ligne = 10 % des €/s, 2 h puis +30 min par palier dès le 4, 4 h au plus
    # (Config/EconomyOffline). Une absence pleine vaut entre 10 et 30 min de jeu actif : utile sans remplacer le jeu.
    off = [(tc["tier"], min(7200 + max(0, tc["tier"] - 3) * 1800, 14400)) for tc in cfg["tiers"]]
    mins = [0.10 * sec / 60 for _t, sec in off]
    print("hors ligne (absence pleine, en minutes de jeu actif) : " + ", ".join(f"palier {t} {m:.0f} min" for (t, _s), m in zip(off, mins)))
    ok.append(("F11 hors ligne : une absence pleine vaut 10 à 30 min de jeu actif (DEC-185)", all(10 <= m <= 30 for m in mins)))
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
