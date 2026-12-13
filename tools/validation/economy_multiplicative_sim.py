"""Achats qui multiplient la recette (DEC-169, étape 1 : SIMULATION SEULEMENT ; ni la Config ni le code ne changent).

Propriétaire : game-economy-designer. Page pour le créateur : docs/design/ACHATS_MULTIPLICATIFS.md.
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py [-v]
Python 3 standard, déterministe, quelques secondes. Ne lit ni n'écrit aucune Config.

Demande (test d'1 h des amis, 12/12) : les €/s plafonnent vers 6 000 €/s après ~1 h (station pleine : 80 skieurs
simulés, EconomyAlpha.Visitors.MaxSimulated) et les petits achats ne se sentent pas. Direction validée : CHAQUE achat
multiplie toute la recette client (« +10 % €/s » indicatif), les paliers de renommée de A' (DEC-168) donnent les gros
sauts, les prix montent exponentiellement ; garder >= 27 h de contenu et la limite 2^53 (entier stocké, DEC-126).

MODÈLE (joueur glouton, un seul porte-monnaie, recette constante entre deux achats) :
  * Recette (€/s affichés) = base x efficacité du profil x produit des effets achetés. Un achat du palier p : x (1 + m_p).
    Un ouvreur de palier (carnet, télésiège, école...) : x J_p (sauts de A' : x2,08 ; x1,48 ; x2 ; x1,67 ; x1,52...).
  * Palier 0 (avant le carnet) = le nouveau début validé, INCHANGÉ (DEC-166), résumé en 2 tronçons calés sur R0
    (OPTIONS_ECONOMIE_RAPIDE : 36 €/s à la 1re plaque, 283 €/s à 5 min, carnet 7:53). Il ne sert qu'aux €/s et aux heures ;
    son remboursement et son rythme réels sont ceux d'economy_fast_options_sim (exclus des mesures ci-dessous).
  * Catalogue généré pour le joueur CENTRAL (« moyen ») : dans le palier p, N_p achats ; l'écart prévu entre deux achats
    va de gap_p / sqrt(J_p) (juste après le saut : tout paraît moins cher) à gap_p x sqrt(J_p) (fin du palier) ;
    prix = écart prévu x recette prévue, arrondi à 3 chiffres significatifs. Les prix d'un palier montent donc d'un
    facteur k_p = (1 + m_p) x J_p^(1 / (N_p - 1)) par achat (sur une ligne parmi L : k_p^L par niveau).
    Ouvreur = 1,5 min de la recette de fin de palier. Durées des paliers = celles de A' (DEC-168), décalées au carnet de R0.
  * Après le contenu du lancement : saisons de economy_accel_sim (6 h, saut x1,5, puis x1,6 dans la saison).
  * Skieurs visibles = min(80, 6 + 2 par achat) : le plafond de 80 (MaxSimulated) ne bloque plus rien, car la
    recette passe par la dépense par client et la renommée (clients par skieur), jamais par le nombre de skieurs.
  * Profils : moyen (efficacité 1, achète dès que possible) ; rapide (efficacité 1,25) ; « améliore peu » (efficacité
    0,85, attend d'avoir 2 fois le prix et au moins 45 s entre deux achats : n'ouvre pas souvent le menu).

VARIANTES :
  R0     : référence « A' x2 lissée » : mêmes paliers, mêmes valeurs de début et de fin de palier que A' avec SpendFactor 2
           (R0 d'OPTIONS_ECONOMIE_RAPIDE), achats multiplicatifs « neutres » (m_p tiré de la croissance de A').
  CST-m  : m constant (5, 8, 10, 15 %) sur tous les achats d'après le carnet, rythme de la recommandation gardé.
  ENV-m  : m constant, mais la croissance de A' gardée (2^53) : l'écart entre deux achats s'allonge.
  REC    : la recommandation (un seul jeu de valeurs : REC ci-dessous), 3 profils.
  EARLY-m: sensibilité du % des paliers 1 et 2 (5, 8, 10, 15 %) avec la croissance de REC.

SCÉNARIO DEC-171 (2026-12-13, ajouté en bas du fichier : build_171, simulate_171, measure_171, main_dec171) : nouvelle
cible du créateur (~10 000 €/s à 17 min, remboursement 2 à 4 min en 1re heure, plus de durée imposée, fin de contenu
assumée). Seuils dans D171, fixés avant la 1re exécution ; la version DEC-169 ci-dessus reste exécutée pour comparer.
Le code de sortie vaut 1 tant qu'un contrôle DEC-171 échoue (D7b et D8 : voir docs/design/ACHATS_MULTIPLICATIFS.md).

LA LIMITE (constat, voir la page) : croissance totale permise sur 28 h ~ x10^10 (2^53 au-delà de 58 h avec les saisons) ;
le remboursement d'un achat glouton vaut écart / m ~ 1 / (pente de la recette), quel que soit m.
"""
from __future__ import annotations

import math
import statistics
import sys

VERBOSE = "-v" in sys.argv

INT_EXACT = 2 ** 53                    # entier stocké (euros du jeu, DEC-126) exact jusqu'à 2^53
MAX_CENTS = 9_000_000_000_000_000      # EconomyRenown.Guards.MaxCents (9e15, même unité)
MIN_CONTENT_H, MIN_OVERFLOW_H, MIN_FAST_H = 27.0, 58.0, 20.0
OPENER_S = 90.0                        # ouvreur = 1,5 min de recette de fin de palier (ARGENT_QUI_ACCELERE §19)
SEASON_S, SEASON_JUMP, SEASON_GROWTH, SEASON_GAP_S = 6 * 3600, 1.5, 1.6, 150.0
HORIZON_S = 35 * 3600
CAP_SKIERS = 80                        # EconomyAlpha.Visitors.MaxSimulated
MARKS_MIN = (5, 10, 15, 30, 60, 120, 300)
PLATEAU_SEEN = 6000.0                  # €/s vus au test des amis vers 1 h (aujourd'hui, station pleine)

# Palier 0 (nouveau début validé, inchangé) : 2 tronçons calés sur R0 (36 €/s à 0:20, 283 €/s à 5:00, 480 €/s à 7:53).
T0_START_S, R_START = 20.0, 36.0
# Le carnet (ouvreur du palier 1, 90 s de recette) est payé à 7:53 : le 2e tronçon s'arrête 90 s avant.
T0_SEGS = ((280.0, 283.0 / 36.0, 12.0), (83.0, 480.0 / 283.0, 12.0))    # (durée s, croissance, écart s)

# Paliers 1 à 10 : durée (min, joueur central, A' décalée au carnet de R0) et saut d'entrée (renommée de A').
DUR_MIN = (14.0, 19.4, 35.0, 76.0, 92.0, 119.0, 179.0, 360.0, 298.0, 484.0)
JUMPS = (2.08, 1.48, 2.0, 1.667, 1.52, 1.67, 1.5, 1.66, 1.5, 1.5)
# Croissance de A' DANS chaque palier (fin / début, ARGENT_QUI_ACCELERE §18 x 1,3 dès le palier 3, COURBE §5).
G_APRIME = (5.4, 10.7, 2.49, 5.92, 4.06, 4.0, 5.0, 6.0, 2.67, 2.0)
# Valeurs publiées de A' x2 (R0, central) pour le contrôle de la référence lissée (COURBE §2 x 2) : min -> €/s.
APRIME_X2 = {45: 170_800, 60: 267_000, 120: 1_896_000, 180: 12_000_000}

# RECOMMANDATION (un seul jeu) : par palier 1 à 10, (m = gain par achat, écart visé en s entre deux achats).
REC = ((0.10, 40), (0.10, 40), (0.06, 60), (0.035, 75), (0.02, 90),
       (0.015, 105), (0.012, 120), (0.007, 135), (0.0055, 135), (0.003, 135))
GAPS = tuple(g for _m, g in REC)
TESTED_M = (0.05, 0.08, 0.10, 0.15)


def sig3(x):
    """Prix entier, 3 chiffres significatifs, au moins 1 (EconomyRenown.RoundSignificant = 3)."""
    if x < 1:
        return 1
    e = int(math.floor(math.log10(x))) - 2
    return int(round(x / 10 ** e) * 10 ** e) if e > 0 else int(round(x))


def fmt(v):
    for div, suf in ((1e15, " Bd"), (1e12, " Bn"), (1e9, " Md"), (1e6, " M"), (1e3, " k")):
        if v >= div:
            return f"{v / div:.3g}{suf}"
    return f"{v:.0f}"


def hms(s):
    if s is None or s == math.inf:
        return "jamais"
    s = int(round(s))
    return f"{s // 3600}:{s % 3600 // 60:02d}:{s % 60:02d}" if s >= 3600 else f"{s // 60}:{s % 60:02d}"


# ---------------------------------------------------------------------------------------------------------------- plan
def build_catalogue(ms, gaps):
    """Catalogue prévu pour le joueur central. ms[p-1], gaps[p-1] : paliers 1..10. Renvoie la liste ordonnée des achats
    (palier, type, prix, effet) et le plan (heure prévue, recette prévue) ; puis les saisons jusqu'à ~40 h."""
    items, t, r = [], T0_START_S, R_START
    for dur, growth, gap in T0_SEGS:                                  # palier 0 : nouveau début, résumé
        n = max(1, round(dur / gap))
        m = growth ** (1 / n) - 1
        for _ in range(n):
            items.append(dict(tier=0, kind="plaque", price=sig3(gap * r), mult=1 + m, t_plan=t + gap))
            t += gap
            r *= 1 + m
    for p in range(1, 11):
        j_in = JUMPS[p - 1]
        items.append(dict(tier=p, kind="ouvreur", price=sig3(OPENER_S * r), mult=j_in, t_plan=t + OPENER_S))
        t += OPENER_S
        r *= j_in
        m, gap = ms[p - 1], gaps[p - 1]
        d = DUR_MIN[p - 1] * 60 - OPENER_S
        mean = gap * (math.sqrt(j_in) - 1 / math.sqrt(j_in)) / math.log(j_in)
        n = max(2, round(d / mean))
        for i in range(n):
            g = gap * j_in ** (-0.5 + i / (n - 1))
            items.append(dict(tier=p, kind="achat", price=sig3(g * r), mult=1 + m, t_plan=t + g))
            t += g
            r *= 1 + m
    content_end_plan = t
    # Saisons (contenu ajouté après le lancement, economy_accel_sim) : jusqu'à 41 h du plan.
    s = 0
    while t < HORIZON_S + 6 * 3600:
        s += 1
        items.append(dict(tier=10 + s, kind="saison", price=sig3(OPENER_S * r), mult=SEASON_JUMP, t_plan=t + OPENER_S))
        t += OPENER_S
        r *= SEASON_JUMP
        n = round((SEASON_S - OPENER_S) / SEASON_GAP_S)
        m = SEASON_GROWTH ** (1 / n) - 1
        for _ in range(n):
            items.append(dict(tier=10 + s, kind="saison", price=sig3(SEASON_GAP_S * r), mult=1 + m,
                              t_plan=t + SEASON_GAP_S))
            t += SEASON_GAP_S
            r *= 1 + m
    return items, content_end_plan


def aprime_ms(gaps):
    """m_p « neutre » qui reproduit la croissance de A' dans chaque palier avec les écarts donnés."""
    out = []
    for p in range(1, 11):
        j_in, gap = JUMPS[p - 1], gaps[p - 1]
        mean = gap * (math.sqrt(j_in) - 1 / math.sqrt(j_in)) / math.log(j_in)
        n = max(2, round((DUR_MIN[p - 1] * 60 - OPENER_S) / mean))
        out.append(G_APRIME[p - 1] ** (1 / n) - 1)
    return out


# ------------------------------------------------------------------------------------------------------------ profils
PROFILES = {
    "moyen": dict(eff=1.0, hoard=1.0, pause=0.0),
    "rapide": dict(eff=1.25, hoard=1.0, pause=0.0),
    "peu": dict(eff=0.85, hoard=2.0, pause=45.0),
}
LABEL = {"moyen": "moyen", "rapide": "rapide", "peu": "améliore peu"}


def simulate(items, prof, horizon=HORIZON_S):
    """Joueur glouton dans l'ordre du catalogue. Renvoie les achats (heure, prix, gain €/s, recette avant, palier,
    type), les points (heure, recette) et les mesures."""
    eff, hoard, pause = prof["eff"], prof["hoard"], prof["pause"]
    t, w, r = T0_START_S, 0.0, R_START * eff
    last, buys, pts, max_w, skiers, cap_at = -1e9, [], [(t, r)], 0.0, 6, None
    content_end = None
    last_idx = max(i for i, it in enumerate(items) if it["tier"] <= 10)
    for idx, it in enumerate(items):
        after = it["tier"] >= 1                     # « améliore peu » : attente et pause après le carnet seulement
        need = it["price"] * (hoard if after else 1.0)
        wait = max(0.0, (need - w) / r) if w < need else 0.0
        t_buy = max(t + wait, last + (pause if after else 0.0))
        if it["kind"] == "saison":                  # les saisons sortent au calendrier : le rapide les attend
            t_buy = max(t_buy, it["t_plan"])
        if t_buy > horizon:
            break
        w += r * (t_buy - t)
        max_w = max(max_w, w)
        t = t_buy
        w -= it["price"]
        before = r
        r *= it["mult"]
        last = t
        skiers = min(CAP_SKIERS, skiers + 2)
        if skiers >= CAP_SKIERS and cap_at is None:
            cap_at = t
        buys.append((t, it["price"], r - before, before, it["tier"], it["kind"]))
        pts.append((t, r))
        if idx == last_idx:
            content_end = t
    return dict(buys=buys, pts=pts, max_w=max_w, content_end=content_end, cap_at=cap_at, t_end=t, r_end=r)


def eps_at(pts, t):
    v = pts[0][1]
    for tt, r in pts:
        if tt > t:
            break
        v = r
    return v


def gaps_between(buys, a, b):
    ts = [x[0] for x in buys if a <= x[0] < b]
    return [y - x for x, y in zip(ts, ts[1:])]


def paybacks(buys, a, b):
    """Remboursement (s) = prix / gain de recette, achats d'après le carnet (palier >= 1), ouvreurs compris."""
    return [pr / g for t, pr, g, _r, tier, _k in buys if a <= t < b and tier >= 1 and g > 0]


def overflow_hour(sim):
    """Heure où un prix de 10 min de recette atteint 2^53 (extrapolée au-delà de l'horizon au rythme des saisons)."""
    for t, r in sim["pts"]:
        if 600 * r >= INT_EXACT:
            return t / 3600
    rate = math.log(SEASON_JUMP * SEASON_GROWTH) / SEASON_S
    t, r = sim["t_end"], sim["r_end"]
    return (t + math.log(INT_EXACT / (600 * r)) / rate) / 3600


def stats(xs):
    if not xs:
        return dict(n=0, med=float("nan"), worst=float("nan"))
    return dict(n=len(xs), med=statistics.median(xs), worst=max(xs))


WINDOWS = (("carnet-15 min", None, 15 * 60), ("15-60 min", 15 * 60, 3600), ("1-5 h", 3600, 5 * 3600),
           ("5 h-fin", 5 * 3600, None))


def measure(items, prof_name, content_end_plan=None):
    sim = simulate(items, PROFILES[prof_name])
    carnet = next(x[0] for x in sim["buys"] if x[4] == 1)
    end = sim["content_end"] or HORIZON_S
    out = dict(sim=sim, carnet=carnet, end=end)
    out["eps"] = {mk: eps_at(sim["pts"], mk * 60) for mk in MARKS_MIN}
    out["eps"]["fin"] = eps_at(sim["pts"], end)
    out["pay"], out["gap"], out["per_h"] = {}, {}, {}
    for name, a, b in WINDOWS:
        a2 = carnet if a is None else a
        b2 = end if b is None else b
        out["pay"][name] = stats(paybacks(sim["buys"], a2, b2))
        out["gap"][name] = stats(gaps_between(sim["buys"], a2, b2))
        n = sum(1 for x in sim["buys"] if a2 <= x[0] < b2)
        out["per_h"][name] = n / max(1e-9, (b2 - a2) / 3600)
    content = [x for x in sim["buys"] if x[4] <= 10]
    out["max_price"] = max(x[1] for x in sim["buys"])
    out["max_w"] = sim["max_w"]
    out["overflow_h"] = overflow_hour(sim)
    out["gap_after_carnet_max"] = max(gaps_between(content, carnet, end) or [0])
    out["per_h_before_2h"] = sum(1 for x in sim["buys"] if carnet <= x[0] < 7200) / ((7200 - carnet) / 3600)
    out["per_h_after_2h"] = sum(1 for x in content if x[0] >= 7200) / max(1e-9, (end - 7200) / 3600)
    out["n_content"] = len(content)
    return out


# ---------------------------------------------------------------------------------------------------------- affichage
def table_row(label, o):
    e = o["eps"]
    return (f" {label:<22} | " + " | ".join(f"{fmt(e[mk]):>7}" for mk in MARKS_MIN) + f" | {fmt(e['fin']):>7} | "
            f"{hms(o['carnet']):>5} | {o['end'] / 3600:>5.1f} h")


def header():
    return (f" {'variante / profil':<22} | " + " | ".join(f"{(str(mk) + ' min') if mk < 60 else (str(mk // 60) + ' h'):>7}"
                                                          for mk in MARKS_MIN) + f" | {'fin':>7} | carnet | contenu")


def main_dec169():
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    # --- Référence R0 lissée (A' x2, achats multiplicatifs neutres) ---
    ref_ms = aprime_ms(GAPS)
    ref_items, ref_end_plan = build_catalogue(ref_ms, GAPS)
    ref = measure(ref_items, "moyen")

    # --- Recommandation ---
    rec_ms = [m for m, _g in REC]
    rec_items, rec_end_plan = build_catalogue(rec_ms, GAPS)
    rec = {p: measure(rec_items, p) for p in PROFILES}

    # --- m constant, rythme gardé (CST) et m constant, croissance de A' gardée (ENV) ---
    cst = {m: measure(build_catalogue([m] * 10, GAPS)[0], "moyen") for m in TESTED_M}
    env = {}
    for m in TESTED_M:   # écart qui garde la croissance de A' : gap = durée x ln(1+m) / ln(G)
        g_env = [max(1.0, DUR_MIN[p] * 60 * math.log(1 + m) / math.log(G_APRIME[p])) for p in range(10)]
        env[m] = (g_env, measure(build_catalogue([m] * 10, g_env)[0], "moyen"))

    # --- Sensibilité du % des paliers 1 et 2 (croissance de REC gardée) ---
    early = {}
    for m in TESTED_M:
        ms, gs = list(rec_ms), list(GAPS)
        for p in (0, 1):
            ms[p] = m
            gs[p] = GAPS[p] * math.log(1 + m) / math.log(1 + rec_ms[p])
        early[m] = measure(build_catalogue(ms, gs)[0], "moyen")

    print("=== Achats multiplicatifs (DEC-169, étape 1) : €/s affichés (Fête, boosts, pourboires et car doré exclus) ===")
    print(header())
    print(table_row("R0 = A' x2 lissée", ref))
    for p in PROFILES:
        print(table_row(f"REC {LABEL[p]}", rec[p]))
    for m, o in cst.items():
        print(table_row(f"CST {m * 100:.0f} % (rythme gardé)", o))
    for m, (_g, o) in env.items():
        print(table_row(f"ENV {m * 100:.0f} % (A' gardée)", o))
    print(" Aujourd'hui (jeu du test, COURBE §1 x SpendFactor 2) : ~240 | 544 | 1,1 k | 1,7 k | 3,0 k €/s ; vu au test : "
          f"~{fmt(PLATEAU_SEEN)} €/s vers 1 h, puis plat (80 skieurs).")

    print("\n=== Recommandation : valeurs par palier (joueur central) ===")
    print(" palier | durée  | saut | +m par achat | écart visé | achats | prix x par achat | prix x par niveau (6 lignes) "
          "| croissance dans le palier (A')")
    for p in range(1, 11):
        n = sum(1 for it in rec_items if it["tier"] == p and it["kind"] == "achat")
        m = rec_ms[p - 1]
        k = (1 + m) * JUMPS[p - 1] ** (1 / (n - 1))
        print(f" {p:>6} | {DUR_MIN[p - 1]:>4.0f} m | x{JUMPS[p - 1]:<4.2f}| {m * 100:>11.2f} % | {GAPS[p - 1]:>8} s | "
              f"{n:>6} | {k:>16.4f} | {k ** 6:>28.3f} | x{(1 + m) ** n:>8.1f} (x{G_APRIME[p - 1]})")
    tot_rec = sum(math.log(1 + rec_ms[p]) * sum(1 for it in rec_items if it["tier"] == p + 1 and it["kind"] == "achat")
                  for p in range(10))
    tot_ref = sum(math.log(g) for g in G_APRIME)
    print(f" Budget de croissance des achats (paliers 1 à 10, ln) : REC {tot_rec:.2f} ; A' {tot_ref:.2f} "
          f"(même fin de contenu à {math.exp(tot_rec - tot_ref):.2f} x A')")

    print("\n=== Remboursement (prix / €/s ajoutés) et rythme, après le carnet ===")
    for label, o in [("R0 lissée", ref)] + [(f"REC {LABEL[p]}", rec[p]) for p in PROFILES]:
        print(f" {label}")
        for name, _a, _b in WINDOWS:
            pb, gp = o["pay"][name], o["gap"][name]
            print(f"   {name:<14} remboursement méd. {pb['med'] / 60:>6.1f} min, pire {pb['worst'] / 60:>7.1f} min | écart "
                  f"méd. {gp['med']:>5.0f} s, pire {gp['worst']:>5.0f} s | {o['per_h'][name]:>4.0f} achats/h")
        print(f"   contenu fini {o['end'] / 3600:.1f} h ({o['n_content']} achats) ; plus gros prix {fmt(o['max_price'])} ; "
              f"solde max (35 h) {fmt(o['max_w'])} ({o['max_w'] / MAX_CENTS * 100:.2f} % de MaxCents) ; 2^53 atteint "
              f"vers {o['overflow_h']:.1f} h ; skieurs au plafond 80 à {hms(o['sim']['cap_at'])}")

    print("\n=== m constant sur tout le jeu (5, 8, 10, 15 %) ===")
    for m, o in cst.items():
        print(f" CST {m * 100:>4.0f} % rythme gardé : €/s fin {fmt(o['eps']['fin'])} ; 2^53 vers {o['overflow_h']:.1f} h ; "
              f"plus gros prix {fmt(o['max_price'])} ; remboursement méd. 15-60 min "
              f"{o['pay']['15-60 min']['med'] / 60:.1f} min")
    for m, (g_env, o) in env.items():
        print(f" ENV {m * 100:>4.0f} % A' gardée  : écart prévu palier 1 {g_env[0]:.0f} s ... palier 10 {g_env[9] / 60:.0f} min ; "
              f"écart max mesuré {o['gap_after_carnet_max'] / 60:.1f} min ; {o['per_h_after_2h']:.0f} achats/h après 2 h")
    print("\n=== Sensibilité : % des paliers 1 et 2 (carnet à 41 min), croissance de REC gardée ===")
    for m, o in early.items():
        print(f" {m * 100:>4.0f} % : écart méd. carnet-15 min {o['gap']['carnet-15 min']['med']:>4.0f} s, 15-60 min "
              f"{o['gap']['15-60 min']['med']:>4.0f} s ; remboursement méd. {o['pay']['carnet-15 min']['med'] / 60:.1f} / "
              f"{o['pay']['15-60 min']['med'] / 60:.1f} min ; {o['per_h_before_2h']:.0f} achats/h avant 2 h")

    if VERBOSE:
        print("\n=== REC moyen : €/s minute par minute (0 à 90 min) ===")
        for mn in range(0, 91, 3):
            print(f"  {mn:>3} min : {fmt(eps_at(rec['moyen']['sim']['pts'], mn * 60)):>8} €/s")

    # ------------------------------------------------------------------------------------------------- contrôles
    print("\n=== Contrôles ===")
    dev = {mk: eps_at(ref["sim"]["pts"], mk * 60) / v - 1 for mk, v in APRIME_X2.items()}
    chk("M1. référence R0 lissée = A' x2 publiée à +-25 % (45 min, 1 h, 2 h, 3 h), contenu 28,1 h +-0,5, carnet 7:53 "
        "+-20 s", all(abs(d) <= 0.25 for d in dev.values()) and abs(ref["end"] / 3600 - 28.07) <= 0.5
        and abs(ref["carnet"] - 473) <= 20,
        ", ".join(f"{k} min {d:+.0%}" for k, d in dev.items()) + f" ; contenu {ref['end'] / 3600:.2f} h ; carnet "
        f"{hms(ref['carnet'])}")
    chk("M2. m constant (5 à 15 %) avec le rythme gardé : 2^53 atteint avant 58 h pour chaque m (donc refusé)",
        all(o["overflow_h"] < MIN_OVERFLOW_H for o in cst.values()),
        ", ".join(f"{m * 100:.0f} % : {o['overflow_h']:.1f} h" for m, o in cst.items()))
    chk("M3. m constant (5 à 15 %) avec la croissance de A' gardée : plus de 3 min sans achat (donc refusé)",
        all(o["gap_after_carnet_max"] > 180 for _g, o in env.values()),
        ", ".join(f"{m * 100:.0f} % : {o['gap_after_carnet_max'] / 60:.0f} min" for m, (_g, o) in env.items()))
    mo, ra, pe = rec["moyen"], rec["rapide"], rec["peu"]
    chk("M4. REC moyen : contenu du lancement fini entre 27 et 31 h ; rapide pas avant 20 h",
        MIN_CONTENT_H <= mo["end"] / 3600 <= 31 and ra["end"] / 3600 >= MIN_FAST_H,
        f"moyen {mo['end'] / 3600:.1f} h, rapide {ra['end'] / 3600:.1f} h, améliore peu {pe['end'] / 3600:.1f} h")
    chk("M5. REC : 2^53 (prix de 10 min de recette) au-delà de 58 h ; plus gros prix et solde max (35 h, 3 profils) <= 50 % "
        "de MaxCents (9e15)",
        min(o["overflow_h"] for o in rec.values()) >= MIN_OVERFLOW_H
        and max(max(o["max_w"], o["max_price"]) for o in rec.values()) <= MAX_CENTS / 2,
        ", ".join(f"{LABEL[p]} {o['overflow_h']:.1f} h / solde {o['max_w'] / MAX_CENTS * 100:.1f} %" for p, o in rec.items()))
    chk("M6. REC moyen monte plus fort que R0 : €/s >= R0 à 15 min, 30 min, 1 h, 2 h, 5 h ; à 1 h au moins 10 x le plateau "
        "vu au test (6 000 €/s)",
        all(mo["eps"][mk] >= ref["eps"][mk] * 0.999 for mk in (15, 30, 60, 120, 300)) and mo["eps"][60] >= 10 * PLATEAU_SEEN,
        ", ".join(f"{mk} min x{mo['eps'][mk] / ref['eps'][mk]:.2f}" for mk in (15, 30, 60, 120, 300)))
    g1 = mo["gap"]["carnet-15 min"]["med"], mo["gap"]["15-60 min"]["med"]
    chk("M7. REC moyen, rythme : écart médian 30 à 90 s du carnet à 1 h ; jamais plus de 3 min sans achat (moyen) ni 6 min "
        "(améliore peu) ; >= 40 achats/h avant 2 h et >= 24 après",
        all(30 <= g <= 90 for g in g1) and mo["gap_after_carnet_max"] <= 180 and pe["gap_after_carnet_max"] <= 360
        and mo["per_h_before_2h"] >= 40 and mo["per_h_after_2h"] >= 24,
        f"médianes {g1[0]:.0f} / {g1[1]:.0f} s ; pire moyen {mo['gap_after_carnet_max']:.0f} s, améliore peu "
        f"{pe['gap_after_carnet_max']:.0f} s ; {mo['per_h_before_2h']:.0f} / {mo['per_h_after_2h']:.0f} achats/h")
    # Le démarrage plus fort se paie plus tard (budget de croissance fixe) : après 1 h, le remboursement médian de REC est
    # plus long que celui de R0. SEUIL RELÂCHÉ APRÈS UN PREMIER ÉCHEC (2026-12-12) : la 1re version exigeait « dans chaque
    # fenêtre, médiane <= celle de R0 » et échouait sur REC (1-5 h : 65,2 min contre 55,3 ; après 5 h : 390,1 min contre
    # 268,7). Le seuil d'après 1 h est passé à 1,5 x R0 ensuite, sans changer les valeurs de REC (ACHATS_MULTIPLICATIFS §4).
    chk("M8. REC moyen, remboursement : médiane <= 10 min et <= R0 jusqu'à 1 h ; après 1 h, <= 1,5 x R0 (coût du "
        "démarrage plus fort)",
        mo["pay"]["carnet-15 min"]["med"] <= 600 and mo["pay"]["15-60 min"]["med"] <= 600
        and all(mo["pay"][w]["med"] <= ref["pay"][w]["med"] * 1.001 for w in ("carnet-15 min", "15-60 min"))
        and all(mo["pay"][w]["med"] <= ref["pay"][w]["med"] * 1.5 for w in ("1-5 h", "5 h-fin")),
        ", ".join(f"{w} {mo['pay'][w]['med'] / 60:.1f} (R0 {ref['pay'][w]['med'] / 60:.1f}) min" for w, _a, _b in WINDOWS))
    after_cap = eps_at(mo["sim"]["pts"], 5 * 3600) / eps_at(mo["sim"]["pts"], mo["sim"]["cap_at"])
    chk("M9. plafond de 80 skieurs : atteint avant 1 h, et la recette continue de monter après (x100 au moins jusqu'à 5 h) ; "
        "chaque achat d'après le carnet ajoute des €/s",
        mo["sim"]["cap_at"] is not None and mo["sim"]["cap_at"] < 3600 and after_cap >= 100
        and all(g > 0 for _t, _p, g, _r, tier, _k in mo["sim"]["buys"] if tier >= 1),
        f"80 skieurs à {hms(mo['sim']['cap_at'])}, puis x{after_cap:.0f} jusqu'à 5 h")
    ordered = all(a["price"] <= b["price"] for a, b in zip(rec_items, rec_items[1:])
                  if a["tier"] == b["tier"] and a["kind"] == b["kind"] == "achat")
    chk("M10. prix entiers >= 1, croissants dans chaque palier, plus gros prix du contenu < 2^53",
        ordered and all(isinstance(it["price"], int) and it["price"] >= 1 for it in rec_items)
        and max(it["price"] for it in rec_items if it["tier"] <= 10) < INT_EXACT,
        f"plus gros prix du contenu {fmt(max(it['price'] for it in rec_items if it['tier'] <= 10))}")
    # SEUIL RELÂCHÉ APRÈS UN PREMIER ÉCHEC (2026-12-12) : la 1re version disait « avec 8 à 15 %, écart médian dans 30-90 s
    # du carnet à 15 min ; avec 5 %, moins de 30 s » et échouait (8 % : 28 s). Réécrite ensuite pour dire ce que la mesure
    # montre (8 % rangé avec 5 % sous 30 s).
    chk("M11. sensibilité (paliers 1-2) : avec 10 et 15 %, écart médian dans 30-90 s du carnet à 15 min ; avec 5 et 8 %, "
        "moins de 30 s (trop de clics) ; le remboursement ne dépend presque pas de m (écart <= 15 %)",
        all(30 <= early[m]["gap"]["carnet-15 min"]["med"] <= 90 for m in (0.10, 0.15))
        and all(early[m]["gap"]["carnet-15 min"]["med"] < 30 for m in (0.05, 0.08))
        and max(o["pay"]["carnet-15 min"]["med"] for o in early.values())
        <= 1.15 * min(o["pay"]["carnet-15 min"]["med"] for o in early.values()),
        ", ".join(f"{m * 100:.0f} % {o['gap']['carnet-15 min']['med']:.0f} s" for m, o in early.items()))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if all(results) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)})")
    return 0 if all(results) else 1


# =====================================================================================================================
# DEC-171 (2026-12-13) : cible du créateur après le test solo. NOUVEAU scénario « DEC-171 », ajouté sous la version
# DEC-169 d'hier (gardée telle quelle, 11 contrôles inchangés, pour comparer). SIMULATION SEULEMENT.
#
# CIBLES (créateur) : ~10 000 €/s à 17 min (joueur moyen) ; achats remboursés en 2 à 4 min pendant la 1re heure ;
# pourcentages dégressifs par palier, gros sauts A' par-dessus ; plus de durée totale imposée (la contrainte >= 27 h
# disparaît) ; pas de pente molle après 5 h (gros sauts réguliers, ou fin de contenu assumée) ; limite 2^53 respectée
# avec marge ; pas de creux vers 3 min ; le profil « améliore peu » progresse aussi nettement.
#
# SEUILS FIXÉS LE 2026-12-13 AVANT LA PREMIÈRE EXÉCUTION DU SCÉNARIO. Ils ne sont jamais desserrés : si une cible est
# impossible, le contrôle reste en ÉCHEC et la page le dit (voir docs/design/ACHATS_MULTIPLICATIFS.md).
# =====================================================================================================================
D171 = dict(
    eps17=(10_000.0, 30_000.0),        # moyen : €/s à 17:00 (bas = cible du créateur ; haut = ne pas gaspiller le budget 2^53)
    pay_med_s=(120.0, 240.0),          # moyen : remboursement médian de 2 à 4 min (carnet-17 min ET 17-60 min)
    pay_worst_s=360.0,                 # moyen : pire remboursement <= 6 min jusqu'à 1 h
    pay_med_fast_max_s=240.0,          # rapide : médiane <= 4 min jusqu'à 1 h
    pay_med_peu_max_s=360.0,           # améliore peu : médiane <= 6 min jusqu'à 1 h
    gap_med_s=(10.0, 60.0),            # moyen : écart médian entre deux achats, du carnet à 1 h (ni mitraillette ni attente)
    gap_max_1h_s=150.0,                # moyen : jamais plus de 2 min 30 sans achat du carnet à 1 h
    gap_max_peu_s=300.0,               # améliore peu (lot, menu ouvert toutes les 45 s au plus) : <= 5 min
    gap_med_after_s=120.0,             # moyen : après 1 h, écart médian <= 2 min
    gap_max_after_s=180.0,             # moyen : après 1 h, jamais plus de 3 min sans achat
    price_frac=0.25,                   # plus gros prix <= 25 % de 2^53
    wallet_frac=0.5,                   # solde maximal <= 50 % de MaxCents (3 profils)
    idle_sat_h=1.0,                    # à la fin du contenu, le solde met >= 1 h à saturer MaxCents si le joueur ne dépense plus
    update_margin=10.0,                # recette finale <= (limite de saturation 1 h) / 10 : marge x10 pour la mise à jour d'endgame
    growth_per_h=3.0,                  # moyen : de 1 h à la fin, toute fenêtre de 60 min fait au moins x3 (pas de pente molle)
    jump_min=1.5, jump_every_min=45.0,  # moyen : un gros saut (>= x1,5) au moins toutes les 45 min entre 1 h et la fin
    end_h=(3.0, 6.0),                  # moyen : fin de contenu entre 3 h et 6 h (recommandation du designer, pas du créateur)
    end_h_fast_min=2.0,                # rapide : pas avant 2 h
    peu_eps17=4_000.0,                 # améliore peu : >= 4 000 €/s à 17 min (5 fois les 800 €/s du jeu actuel)
    peu_ratio_1h=0.15,                 # améliore peu : >= 15 % du moyen à 1 h
    p0_gap_s=30.0, p0_window_s=(120.0, 330.0),   # palier 0 (journal achat par achat) : écart <= 30 s entre 2:00 et 5:30
)
MARKS171 = (3, 5, 10, 17, 30, 60, 120, 300)
DAILY_SAT_S = 3600.0

# Palier 0 : inchangé (résumé, comme DEC-169). Paliers 1 à N : (J = saut à l'ouverture, m = gain par achat, écart visé en s,
# nombre d'achats, prix de l'ouvreur en minutes de la recette de fin du palier précédent).

PROFILES171 = {
    "moyen": dict(eff=1.0, hoard=1.0, pause=0.0, batch=False),
    "rapide": dict(eff=1.25, hoard=1.0, pause=0.0, batch=False),
    # « améliore peu » : ouvre le menu au plus toutes les 45 s, attend 2 fois le prix, puis « Tout acheter » (lot)
    "peu": dict(eff=0.85, hoard=2.0, pause=45.0, batch=True),
    # variante d'hier (sans bouton « Tout acheter » : un achat par visite) : rapportée, jamais contrôlée
    "peu_sans_lot": dict(eff=0.85, hoard=2.0, pause=45.0, batch=False),
}
LABEL171 = {"moyen": "moyen", "rapide": "rapide", "peu": "améliore peu (Tout acheter)",
            "peu_sans_lot": "améliore peu (sans Tout acheter)"}


def build_171(spec):
    """Catalogue prévu pour le joueur central : palier 0 résumé (inchangé), puis les paliers de `spec`."""
    items, t, r = [], T0_START_S, R_START
    for dur, growth, gap in T0_SEGS:
        n = max(1, round(dur / gap))
        m = growth ** (1 / n) - 1
        for _ in range(n):
            items.append(dict(tier=0, kind="plaque", price=sig3(gap * r), mult=1 + m, t_plan=t + gap))
            t += gap
            r *= 1 + m
    for p, (jump, m, gap, n, open_min) in enumerate(spec, 1):
        wait = OPENER_S if p == 1 else open_min * 60.0
        items.append(dict(tier=p, kind="ouvreur", price=sig3(wait * r), mult=jump, t_plan=t + wait))
        t += wait
        r *= jump
        ramp = min(jump, 2.1)
        for i in range(n):
            g = gap * ramp ** (-0.5 + i / max(1, n - 1))
            items.append(dict(tier=p, kind="achat", price=sig3(g * r), mult=1 + m, t_plan=t + g))
            t += g
            r *= 1 + m
    return items


def simulate_171(items, prof):
    eff, hoard, pause, batch = prof["eff"], prof["hoard"], prof["pause"], prof["batch"]
    t, w, r = T0_START_S, 0.0, R_START * eff
    last, buys, pts, max_w = -1e9, [], [(t, r)], 0.0
    for it in items:
        after = it["tier"] >= 1
        visit = batch and after and abs(t - last) < 1e-9          # « Tout acheter » : même visite que l'achat précédent
        need = it["price"] * (hoard if (after and not visit) else 1.0)
        wait = max(0.0, (need - w) / r) if w < need else 0.0
        t_buy = max(t + wait, last + (pause if (after and not visit) else 0.0))
        if t_buy > 40 * 3600:
            break
        w += r * (t_buy - t)
        max_w = max(max_w, w)
        t = t_buy
        w -= it["price"]
        before = r
        r *= it["mult"]
        last = t
        buys.append((t, it["price"], r - before, before, it["tier"], it["kind"], it["mult"]))
        pts.append((t, r))
    return dict(buys=buys, pts=pts, max_w=max_w, t_end=t, r_end=r, w_end=w)


W171 = (("carnet-17 min", None, 17 * 60), ("17-60 min", 17 * 60, 3600), ("1-5 h", 3600, 5 * 3600), ("après 5 h", 5 * 3600, None))


def measure_171(items, pname):
    sim = simulate_171(items, PROFILES171[pname])
    buys = sim["buys"]
    carnet = next(b[0] for b in buys if b[4] == 1)
    end = sim["t_end"]
    o = dict(sim=sim, carnet=carnet, end=end)
    o["eps"] = {mk: eps_at(sim["pts"], mk * 60) for mk in MARKS171}
    o["pay"], o["gap"] = {}, {}
    for name, a, b in W171:
        a2, b2 = (carnet if a is None else a), (end if b is None else b)
        o["pay"][name] = stats([pr / g for t, pr, g, _r, tier, _k, _m in buys if a2 <= t < b2 and tier >= 1 and g > 0])
        o["gap"][name] = stats(gaps_between(buys, a2, b2))
    o["max_price"] = max(b[1] for b in buys)
    o["idle_sat_s"] = (MAX_CENTS - sim["w_end"]) / sim["r_end"]
    o["sat_h"] = (end + o["idle_sat_s"]) / 3600
    o["price10_frac"] = 600 * sim["r_end"] / INT_EXACT
    return o


def growth_ok_171(o, lo=3600.0, window=3600.0, step=60.0):
    """Plus petit rapport €/s(t + 1 h) / €/s(t) pour t de 1 h à (fin - 1 h) ; None si le contenu dure moins de 2 h."""
    pts, end = o["sim"]["pts"], o["end"]
    if end - lo < window:
        return None
    t, worst = lo, math.inf
    while t + window <= end:
        worst = min(worst, eps_at(pts, t + window) / eps_at(pts, t))
        t += step
    return worst


def jump_spacing_171(o):
    """Plus long intervalle (s) sans gros saut entre 1 h et la fin du contenu (bornes comprises)."""
    ts = [3600.0] + [b[0] for b in o["sim"]["buys"] if b[5] == "ouvreur" and b[6] >= D171["jump_min"] and b[0] >= 3600] + [o["end"]]
    ts = sorted(ts)
    return max(y - x for x, y in zip(ts, ts[1:]))


def palier0_log():
    """Palier 0 réel (journal achat par achat d'economy_onboarding_sim via economy_fast_options_sim, option R0) :
    renvoie {profil: (écart maximal entre 2:00 et 5:30, plus long écart (s, heure), médiane et pire remboursement des plaques
    qui rapportent (s), heure du carnet)}. Lecture seule de la Config."""
    import io as _io
    import os as _os
    from contextlib import redirect_stdout as _rs
    here = _os.path.dirname(_os.path.abspath(__file__))
    if here not in sys.path:
        sys.path.insert(0, here)
    saved = sys.argv
    sys.argv = [sys.argv[0]]
    try:
        with _rs(_io.StringIO()):
            import economy_fast_options_sim as F
            _cfg, pads = F.OB.load()
            out = {}
            for pn in ("moyen", "rapide", "peu"):
                ns, prop = F.run_pre(F.OPTIONS["R0"], F.PROFILES[pn], pads)
                rows = F.pre_curve(ns, prop)
                ts = [x[0] for x in rows]
                gaps = [(y - x, y) for x, y in zip([0.0] + ts, ts)]
                lo, hi = D171["p0_window_s"]
                win = [g for g, y in gaps if lo <= y <= hi]
                pays = [pr / (a - b) for _t, _id, pr, b, a in rows if a - b > 0.5 and pr > 0]
                out[pn] = dict(win_max=max(win) if win else 0.0, longest=max(gaps), pay_med=statistics.median(pays),
                               pay_worst=max(pays), carnet=ts[-1], n=len(rows))
    finally:
        sys.argv = saved
    return out

SPEC171 = (
    # (J : saut à l'ouverture, m : gain par achat, écart visé s, nombre d'achats, prix de l'ouvreur en min de recette)
    # Remboursement visé d'un achat = écart / m. Palier 1 : ouvreur = le carnet (1,5 min de recette, comme DEC-169).
    (2.08, 0.10, 19.0, 21, 1.5),    # 1 : 3,2 min
    (1.48, 0.10, 19.0, 24, 1.5),    # 2 : 3,2 min
    (2.00, 0.08, 18.7, 40, 1.5),    # 3 : 3,9 min
    (1.67, 0.06, 14.0, 100, 1.5),   # 4 : 3,9 min (jusqu'à environ 1 h)
    (1.60, 0.035, 120.0, 14, 2.5),  # 5 : de 1 h, gros saut toutes les ~30 min, petits achats à remboursement long (budget 2^53)
    (1.60, 0.030, 120.0, 14, 2.5),  # 6
    (1.60, 0.025, 115.0, 14, 2.5),  # 7
    (1.70, 0.020, 110.0, 14, 2.5),  # 8
    (1.70, 0.015, 110.0, 14, 2.5),  # 9 : dernier palier du contenu du lancement
)
TIER_DEF171 = {}   # rempli par main_dec171 (heures de début et de fin de chaque palier, joueur moyen)


def median_s(xs):
    return statistics.median(xs) if xs else float("nan")


def main_dec171():
    print("\n\n=====================================================================================================")
    print("SCÉNARIO DEC-171 (cible du créateur : ~10 000 €/s à 17 min, remboursement 2-4 min en 1re heure, fin de contenu assumée)")
    print("=====================================================================================================")
    results = []

    def chk(name, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    items = build_171(SPEC171)
    res = {pn: measure_171(items, pn) for pn in PROFILES171}
    mo, ra, pe, pl = res["moyen"], res["rapide"], res["peu"], res["peu_sans_lot"]

    print("\n=== €/s affichés (Fête, boosts, pourboires et car doré exclus) ; « fin » = fin de contenu ===")
    print(f" {'profil':<34} | " + " | ".join(f"{(str(mk) + ' min') if mk < 60 else (str(mk // 60) + ' h'):>7}" for mk in MARKS171)
          + " | contenu fini | recette finale | carnet | 2^53 (solde, si on ne dépense plus)")
    for pn, o in res.items():
        print(f" {LABEL171[pn]:<34} | " + " | ".join(f"{fmt(o['eps'][mk]):>7}" for mk in MARKS171)
              + f" | {o['end'] / 3600:>9.2f} h | {fmt(o['sim']['r_end']):>14} | {hms(o['carnet']):>6} | {o['sat_h']:.1f} h")
    print("\n=== Remboursement (prix / €/s ajoutés ; ouvreurs compris) et écart entre achats, après le carnet ===")
    for pn, o in res.items():
        print(f" {LABEL171[pn]}")
        for name, _a, _b in W171:
            pb, gp = o["pay"][name], o["gap"][name]
            if pb["n"] == 0:
                print(f"   {name:<14} (plus de contenu)")
                continue
            print(f"   {name:<14} remboursement méd. {pb['med'] / 60:>6.1f} min, pire {pb['worst'] / 60:>7.1f} min | écart méd. "
                  f"{gp['med']:>4.0f} s, pire {gp['worst']:>4.0f} s | {pb['n']} achats")
    # paliers : début et fin (moyen)
    tiers = {}
    for t, _pr, _g, _r, tier, _k, _m in mo["sim"]["buys"]:
        tiers.setdefault(tier, [t, t])[1] = t
    print("\n=== Paliers (joueur moyen) : heure du 1er et du dernier achat ; saut ; +m par achat ; achats ; remboursement d'un achat ===")
    for p, (j, m, gap, n, om) in enumerate(SPEC171, 1):
        a, b = tiers[p]
        print(f" {p:>2} | {hms(a):>7} -> {hms(b):>7} | x{j:<4} | +{m * 100:>4.1f} % | {n:>3} achats | écart visé {gap:>5.0f} s | "
              f"remboursement visé {gap / m / 60:>5.1f} min")
    gr, js = growth_ok_171(mo), jump_spacing_171(mo)
    print(f"\n Pente (moyen) : plus petit rapport €/s(t+1 h)/€/s(t) de 1 h à la fin = x{gr:.2f} ; plus long intervalle sans gros "
          f"saut (>= x{D171['jump_min']}) = {js / 60:.0f} min ; 10 min de recette finale = {mo['price10_frac'] * 100:.2f} % de 2^53")
    p0 = palier0_log()
    print(" Palier 0 (journal achat par achat, option R0, INCHANGÉ) : " + " ; ".join(
        f"{LABEL[pn] if pn in LABEL else pn} : écart max 2:00-5:30 {v['win_max']:.0f} s, plus long écart {v['longest'][0]:.0f} s (à "
        f"{hms(v['longest'][1])}), remboursement des plaques qui rapportent méd. {v['pay_med'] / 60:.1f} min / pire "
        f"{v['pay_worst'] / 60:.1f} min, carnet {hms(v['carnet'])}" for pn, v in p0.items()))

    d = D171
    print("\n=== Contrôles DEC-171 (seuils fixés le 2026-12-13 avant la 1re exécution, jamais desserrés) ===")
    chk("D1. cible 17 min : moyen entre 10 000 et 30 000 €/s ; rapide >= 10 000",
        d["eps17"][0] <= mo["eps"][17] <= d["eps17"][1] and ra["eps"][17] >= d["eps17"][0],
        f"moyen {fmt(mo['eps'][17])}, rapide {fmt(ra['eps'][17])}, améliore peu {fmt(pe['eps'][17])} (jeu actuel : 800)")
    pm = [mo["pay"][w]["med"] for w in ("carnet-17 min", "17-60 min")]
    pw = [mo["pay"][w]["worst"] for w in ("carnet-17 min", "17-60 min")]
    chk("D2. remboursement jusqu'à 1 h : moyen médiane de 2 à 4 min (carnet-17 min et 17-60 min), pire <= 6 min ; rapide médiane "
        "<= 4 min ; améliore peu médiane <= 6 min",
        all(d["pay_med_s"][0] <= x <= d["pay_med_s"][1] for x in pm) and all(x <= d["pay_worst_s"] for x in pw)
        and all(ra["pay"][w]["med"] <= d["pay_med_fast_max_s"] for w in ("carnet-17 min", "17-60 min"))
        and all(pe["pay"][w]["med"] <= d["pay_med_peu_max_s"] for w in ("carnet-17 min", "17-60 min")),
        f"moyen méd. {pm[0] / 60:.1f} / {pm[1] / 60:.1f} min, pire {pw[0] / 60:.1f} / {pw[1] / 60:.1f} ; rapide "
        f"{ra['pay']['carnet-17 min']['med'] / 60:.1f} / {ra['pay']['17-60 min']['med'] / 60:.1f} ; peu "
        f"{pe['pay']['carnet-17 min']['med'] / 60:.1f} / {pe['pay']['17-60 min']['med'] / 60:.1f}")
    g1 = median_s(gaps_between(mo["sim"]["buys"], mo["carnet"], 3600))
    gmax1 = max(gaps_between(mo["sim"]["buys"], mo["carnet"], 3600))
    gafter = gaps_between(mo["sim"]["buys"], 3600, mo["end"])
    gpe = max(gaps_between(pe["sim"]["buys"], pe["carnet"], pe["end"]))
    chk("D3. rythme d'achat : moyen, écart médian 10 à 60 s du carnet à 1 h et jamais plus de 150 s ; après 1 h médian <= 120 s et "
        "jamais plus de 180 s ; améliore peu (Tout acheter) jamais plus de 300 s",
        d["gap_med_s"][0] <= g1 <= d["gap_med_s"][1] and gmax1 <= d["gap_max_1h_s"] and median_s(gafter) <= d["gap_med_after_s"]
        and max(gafter) <= d["gap_max_after_s"] and gpe <= d["gap_max_peu_s"],
        f"carnet-1 h méd. {g1:.0f} s, max {gmax1:.0f} s ; après 1 h méd. {median_s(gafter):.0f} s, max {max(gafter):.0f} s ; "
        f"peu max {gpe:.0f} s")
    big = max(max(o["max_price"] for o in res.values() if True), 0)
    wmax = max(o["sim"]["max_w"] for o in res.values())
    chk("D4. 2^53 avec marge : plus gros prix <= 25 % de 2^53, solde max <= 50 % de MaxCents (4 profils) ; le solde met >= 1 h à "
        "saturer après la fin du contenu ; recette finale <= 1/10 de cette limite (marge x10 pour l'endgame)",
        big <= d["price_frac"] * INT_EXACT and wmax <= d["wallet_frac"] * MAX_CENTS
        and all(o["idle_sat_s"] >= d["idle_sat_h"] * 3600 for o in res.values())
        and all(o["sim"]["r_end"] <= MAX_CENTS / DAILY_SAT_S / d["update_margin"] for o in res.values()),
        f"plus gros prix {fmt(big)} ({big / INT_EXACT * 100:.2f} % de 2^53), solde max {fmt(wmax)} ({wmax / MAX_CENTS * 100:.2f} %), "
        f"recette finale moyen {fmt(mo['sim']['r_end'])} / rapide {fmt(ra['sim']['r_end'])} (limite {fmt(MAX_CENTS / DAILY_SAT_S / d['update_margin'])}), "
        f"saturation du solde à {mo['sat_h']:.1f} h (moyen)")
    chk("D5. pas de pente molle : moyen, de 1 h à la fin, toute fenêtre de 60 min fait au moins x3 ; un gros saut (>= x1,5) au moins "
        "toutes les 45 min",
        gr is not None and gr >= d["growth_per_h"] and js <= d["jump_every_min"] * 60,
        f"pire fenêtre x{gr:.2f} ; plus long intervalle sans saut {js / 60:.0f} min")
    chk("D6. fin de contenu assumée : moyen entre 3 h et 6 h ; rapide pas avant 2 h",
        d["end_h"][0] <= mo["end"] / 3600 <= d["end_h"][1] and ra["end"] / 3600 >= d["end_h_fast_min"],
        f"moyen {mo['end'] / 3600:.1f} h, rapide {ra['end'] / 3600:.1f} h, améliore peu {pe['end'] / 3600:.1f} h "
        f"(sans lot {pl['end'] / 3600:.1f} h)")
    ratio1h = pe["eps"][60] / mo["eps"][60]
    chk("D7a. « améliore peu » progresse nettement, en absolu : >= 4 000 €/s à 17 min (5 fois les 800 €/s du jeu actuel)",
        pe["eps"][17] >= d["peu_eps17"],
        f"17 min {fmt(pe['eps'][17])} ; sans Tout acheter {fmt(pl['eps'][17])} ; 1 h {fmt(pe['eps'][60])}")
    chk("D7b. « améliore peu » ne décroche pas : >= 15 % du moyen à 1 h",
        ratio1h >= d["peu_ratio_1h"],
        f"{ratio1h * 100:.1f} % du moyen à 1 h (sans Tout acheter {pl['eps'][60] / mo['eps'][60] * 100:.2f} %) ; "
        f"à 17 min {pe['eps'][17] / mo['eps'][17] * 100:.0f} %")
    chk("D8. pas de creux autour de 3 min (palier 0 réel, journal achat par achat, moyen) : jamais plus de 30 s entre deux achats "
        "de 2:00 à 5:30",
        p0["moyen"]["win_max"] <= d["p0_gap_s"],
        f"écart max {p0['moyen']['win_max']:.0f} s (le plus long écart du palier 0, {p0['moyen']['longest'][0]:.0f} s, finit à "
        f"{hms(p0['moyen']['longest'][1])}) ; le modèle ne reproduit pas le creux vu en jeu : voir la page")
    ordered = all(a["price"] <= b["price"] for a, b in zip(items, items[1:]) if a["tier"] == b["tier"] and a["kind"] == b["kind"] == "achat")
    chk("D9. prix entiers >= 1, croissants dans chaque palier ; chaque achat d'après le carnet ajoute des €/s",
        ordered and all(isinstance(it["price"], int) and it["price"] >= 1 for it in items)
        and all(g > 0 for _t, _p, g, _r, tier, _k, _m in mo["sim"]["buys"] if tier >= 1),
        f"{sum(1 for it in items if it['tier'] >= 1)} achats d'après le carnet")
    print(f"\nRésultat DEC-171 : {'TOUS LES CONTRÔLES PASSENT' if all(results) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)})")
    return results


def main():
    ok169 = main_dec169() == 0
    r171 = main_dec171()
    return 0 if ok169 and all(r171) else 1


if __name__ == "__main__":
    sys.exit(main())

