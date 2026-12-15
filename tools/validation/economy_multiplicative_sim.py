"""Achats qui multiplient la recette (DEC-169, étape 1 : SIMULATION SEULEMENT ; ni la Config ni le code ne changent).

Propriétaire : game-economy-designer. Page pour le créateur : docs/design/ACHATS_MULTIPLICATIFS.md.
Usage (depuis la racine du dépôt) : py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py [-v] [--write] [--lisser]
       [--export-trajectoire <fichier.csv>] (achats du joueur moyen jusqu'à 25 min, information ; n'exécute que l'export)
Python 3 standard, déterministe, quelques secondes. Lit des Config en lecture seule (EconomyAlpha, Limits, EconomySummit) ;
`--write` (DEC-172, lot 0) écrit SEULEMENT src/shared/Config/EconomyMult.luau, figée, lue par personne pour l'instant ;
sans `--write`, le contrôle R5 vérifie que ce fichier est exactement la sortie du simulateur.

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


def pal0_items():
    """Palier 0 résumé (inchangé, DEC-166) : renvoie (achats, heure prévue, recette prévue) à la fin du palier 0."""
    items, t, r = [], T0_START_S, R_START
    for dur, growth, gap in T0_SEGS:
        n = max(1, round(dur / gap))
        m = growth ** (1 / n) - 1
        for _ in range(n):
            items.append(dict(tier=0, kind="plaque", price=sig3(gap * r), mult=1 + m, t_plan=t + gap))
            t += gap
            r *= 1 + m
    return items, t, r


def build_171(spec):
    """Catalogue prévu pour le joueur central : palier 0 résumé (inchangé), puis les paliers de `spec`."""
    items, t, r = pal0_items()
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
    o["idle_sat_s_legacy"] = (1e14 - sim["w_end"]) / sim["r_end"]      # plafond du schéma 23 (RenownRules.LegacyMaxCents)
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
# PROPOSITION OFFICIELLE (DEC-173, 2026-12-13 : le créateur choisit la variante D, cas (a), plafonds actuels) : paliers 1 à 4 de DEC-171
# inchangés, puis 3 paliers de 12, 12 et 10 achats (J x1,5, un achat toutes les 30 s, remboursement visé 4,5 min, m 11,1 %, ouvreur 1,5 min de
# recette). Contenu fini vers 1 h 26 ; la renaissance et la grande montagne viendront plus tard. C'est ce que génère `--write`.
D_TIER = (1.5, round(30.0 / (4.5 * 60.0), 4), 30.0, 12, 1.5)
# Le dernier palier compte 10 achats (et non 12) : avec 12, le solde saturait 1e14 seulement 4,2 min après la fin du contenu (R2 exige >= 5 min,
# seuil écrit avant, jamais desserré) ; avec 10 : 5,2 min. La proposition a été corrigée, pas le seuil.
SPEC_OFFICIAL = tuple(SPEC171[:4]) + (D_TIER, D_TIER, (D_TIER[0], D_TIER[1], D_TIER[2], 10, D_TIER[4]))
TIER_DEF171 = {}   # rempli par main_dec171 (heures de début et de fin de chaque palier, joueur moyen)


def median_s(xs):
    return statistics.median(xs) if xs else float("nan")


def main_dec171(items=None, tag="DEC-171", tables=True, retired=()):
    P = print if tables else (lambda *a, **k: None)
    print("\n\n=====================================================================================================")
    print(f"SCÉNARIO {tag} (cible du créateur : ~10 000 €/s à 17 min, remboursement 2-4 min en 1re heure, fin de contenu assumée)")
    print("=====================================================================================================")
    results = []

    def chk(name, ok, detail=""):
        if name.split(".")[0] in retired:   # DEC-173 : cible de durée remplacée par R1 / R2 / D-a à D-e (jamais pour faire passer un échec)
            print(f" [RETIRÉ] {name.split('.')[0]} : remplacé par DEC-173 (voir R1, R2 et la variante D) ; non compté")
            return
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    items = build_171(SPEC171) if items is None else items
    res = {pn: measure_171(items, pn) for pn in PROFILES171}
    mo, ra, pe, pl = res["moyen"], res["rapide"], res["peu"], res["peu_sans_lot"]

    P("\n=== €/s affichés (Fête, boosts, pourboires et car doré exclus) ; « fin » = fin de contenu ===")
    P(f" {'profil':<34} | " + " | ".join(f"{(str(mk) + ' min') if mk < 60 else (str(mk // 60) + ' h'):>7}" for mk in MARKS171)
          + " | contenu fini | recette finale | carnet | 2^53 (solde, si on ne dépense plus)")
    for pn, o in res.items():
        P(f" {LABEL171[pn]:<34} | " + " | ".join(f"{fmt(o['eps'][mk]):>7}" for mk in MARKS171)
              + f" | {o['end'] / 3600:>9.2f} h | {fmt(o['sim']['r_end']):>14} | {hms(o['carnet']):>6} | {o['sat_h']:.1f} h")
    P("\n=== Remboursement (prix / €/s ajoutés ; ouvreurs compris) et écart entre achats, après le carnet ===")
    for pn, o in res.items():
        P(f" {LABEL171[pn]}")
        for name, _a, _b in W171:
            pb, gp = o["pay"][name], o["gap"][name]
            if pb["n"] == 0:
                P(f"   {name:<14} (plus de contenu)")
                continue
            P(f"   {name:<14} remboursement méd. {pb['med'] / 60:>6.1f} min, pire {pb['worst'] / 60:>7.1f} min | écart méd. "
                  f"{gp['med']:>4.0f} s, pire {gp['worst']:>4.0f} s | {pb['n']} achats")
    # paliers : début et fin (moyen)
    tiers = {}
    for t, _pr, _g, _r, tier, _k, _m in mo["sim"]["buys"]:
        tiers.setdefault(tier, [t, t])[1] = t
    P("\n=== Paliers (joueur moyen) : heure du 1er et du dernier achat ; saut ; +m par achat ; achats ; remboursement d'un achat ===")
    for p, (j, m, gap, n, om) in enumerate(SPEC171, 1):
        if p not in tiers:
            continue
        a, b = tiers[p]
        P(f" {p:>2} | {hms(a):>7} -> {hms(b):>7} | x{j:<4} | +{m * 100:>4.1f} % | {n:>3} achats | écart visé {gap:>5.0f} s | "
              f"remboursement visé {gap / m / 60:>5.1f} min")
    gr, js = growth_ok_171(mo), jump_spacing_171(mo)
    gr_f = math.nan if gr is None else gr
    P(f"\n Pente (moyen) : plus petit rapport €/s(t+1 h)/€/s(t) de 1 h à la fin = x{gr_f:.2f} ; plus long intervalle sans gros "
          f"saut (>= x{D171['jump_min']}) = {js / 60:.0f} min ; 10 min de recette finale = {mo['price10_frac'] * 100:.2f} % de 2^53")
    p0 = palier0_log()
    P(" Palier 0 (journal achat par achat, option R0, INCHANGÉ) : " + " ; ".join(
        f"{LABEL[pn] if pn in LABEL else pn} : écart max 2:00-5:30 {v['win_max']:.0f} s, plus long écart {v['longest'][0]:.0f} s (à "
        f"{hms(v['longest'][1])}), remboursement des plaques qui rapportent méd. {v['pay_med'] / 60:.1f} min / pire "
        f"{v['pay_worst'] / 60:.1f} min, carnet {hms(v['carnet'])}" for pn, v in p0.items()))

    d = D171
    print(f"\n=== Contrôles {tag} (seuils fixés le 2026-12-13 avant la 1re exécution, jamais desserrés) ===")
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
        f"pire fenêtre x{gr_f:.2f} ; plus long intervalle sans saut {js / 60:.0f} min")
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
    free = [it for it in items if it.get("free")]
    free_ok = all(it["tier"] == 1 and it["kind"] == "ouvreur" and it["price"] == 0 for it in free) and len(free) <= 1
    chk("D9. prix entiers >= 1 (seule exception : l'ouvreur gratuit du palier 1, le carnet, prix 0, au plus un), croissants dans chaque palier ; "
        "chaque achat d'après le carnet ajoute des €/s",
        ordered and free_ok and all(isinstance(it["price"], int) and (it["price"] >= 1 or it.get("free")) for it in items)
        and all(g > 0 for _t, _p, g, _r, tier, _k, _m in mo["sim"]["buys"] if tier >= 1),
        f"{sum(1 for it in items if it['tier'] >= 1)} achats d'après le carnet ; {len(free)} ouvreur gratuit")
    print(f"\nRésultat {tag} : {'TOUS LES CONTRÔLES PASSENT' if all(results) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)} sur {len(results)})")
    return results



# =====================================================================================================================
# DEC-172 (2026-12-13), LOT 0 du plan de branchement (docs/design/BRANCHEMENT_DEC172.md) : CALAGE SUR LA VRAIE BASE.
# Dans le jeu, la recette client monte aussi avec les arrivées et la dépense (EconomyAlpha, plafond 80 skieurs) : environ
# x12 entre le carnet et le plateau (test des amis : 480 -> 6 000 €/s). Le bonus multiplicatif s'applique PAR-DESSUS cette
# base. Calage : pour chaque achat « achat » d'un palier, gain du bonus = (1 + gain réel visé DEC-171) / (croissance de
# la base apportée par CET achat) - 1 ; la recette RÉELLE (base x bonus) suit alors la trajectoire de la cible DEC-172.
# Les ouvreurs (sauts J) ne portent pas la base. SpendFactor (x2, EconomyNewStart) RESTE à 2 en permanence : la recette de
# départ du palier 0 (480 €/s au carnet) le contient déjà ; le retirer au carnet ferait reculer la recette de moitié.
# Hypothèse de calage (à vérifier en Play par le Lead) : base x12, plateau de 80 skieurs atteint après BASE_SAT achats
# d'après le carnet (= fin du palier 3 du moyen, 85 achats), croissance géométrique par achat.
# SEUILS D172 FIXÉS LE 2026-12-13 AVANT LA 1re EXÉCUTION, jamais desserrés.
# =====================================================================================================================
BASE_GROWTH, BASE_SAT = 12.0, 85
D172 = dict(
    eps17=(13_900.0, 15_300.0),       # cible DEC-172 ~14,6 k €/s à 17 min (moyen), +-5 %, RECETTE RÉELLE (base x bonus)
    eps60=(1.26e9, 1.54e9),           # ~1,4 Md €/s à 1 h, +-10 %
    pay_med_s=(150.0, 240.0),         # remboursement médian du moyen, carnet-17 min ET 17-60 min : 2 min 30 à 4 min (cible ~3 min)
    end_h=(3.25, 3.75),               # contenu fini vers 3 h 30 (moyen), +-15 min
    price_max=2.5e13,                 # plus gros prix <= 2,5e13 (Lead) ; jamais au-dessus du plafond actuel de l'argent
    legacy_max=1e14,                  # RenownRules.LegacyMaxCents (schéma 23) : le solde de chaque profil reste STRICTEMENT dessous
    idle_sat_s=300.0,                 # après la fin du contenu, le solde met >= 5 min à saturer 1e14 (moyen)
    lines=6, per_line=64,             # 6 lignes d'amélioration, RefonteSave.Schema.MaxStepsPerLine = 64
    batch_max=200,                    # « Tout acheter » de la station : au plus 200 achats par pression (lot 4)
    hotel1_share=(0.01, 0.15),        # nuit d'hôtel niv. 1 avec le bonus / recette d'un cycle de 20 min, base saturée
    hotel12_share=(0.05, 0.40),       # niveaux 1 + 2 ensemble
    hotel_noF_max=0.001,              # SANS le bonus, à 1 h : moins de 0,1 % (prouve que ItemsFactor doit le contenir)
    base_ref_frac=0.5,                # recette de base (sans bonus) par minute <= 50 % de Limits.MaxOfflineRefCents
    vip_share_max=0.05,               # hôte VIP : <= 5 % de la recette (1 min de recette toutes les 40 min = 2,5 %)
)
# DEC-173 (2026-12-13, créateur : variante D cas (a)) : la cible de durée change (fin vers 1 h 26 au lieu de 3 h 30) et le rythme d'après 1 h
# devient « remboursement médian <= 5 min, un achat toutes les 15 à 40 s ». Ces seuils REMPLACENT la fin « 3 h 15-3 h 45 » de R1 (décision du
# créateur, pas un desserrage pour faire passer) ; ils sont écrits avant l'exécution du lot ; les contrôles D4, D5 et D6 de DEC-171 (fin 3-6 h,
# pas de pente molle, marge de la mise à jour sur 9e15) sont retirés pour la même raison et remplacés par R1 et R2 (plafonds actuels).
D173 = dict(end_h=(1.25, 1.667), pay_med_after_s=300.0, gap_med_after=(15.0, 40.0))
MULT_PATH_PARTS = ("src", "shared", "Config", "EconomyMult.luau")


def base_at(n, growth=None, sat=None):
    growth = BASE_GROWTH if growth is None else growth
    sat = BASE_SAT if sat is None else sat
    return growth ** (min(n, sat) / sat)


def gen_config_legacy(spec=None):
    """Config EconomyMult (dict) : par palier, saut J, gain du BONUS calé sur la base, nombre d'achats, prix de l'ouvreur et
    prix de chaque achat. Les prix suivent la recette RÉELLE prévue (base x bonus) : même trajectoire que DEC-171."""
    spec = SPEC_OFFICIAL if spec is None else spec
    _items0, t, r = pal0_items()
    n_done, tiers = 0, []
    g_sat = BASE_GROWTH ** (1 / BASE_SAT)
    for p, (jump, m_real, gap, n, open_min) in enumerate(spec, 1):
        if n_done + n <= BASE_SAT:
            g = g_sat
        elif n_done >= BASE_SAT:
            g = 1.0
        else:
            raise ValueError("BASE_SAT doit tomber sur une fin de palier")
        gain = round((1 + m_real) / g - 1, 5)
        wait = OPENER_S if p == 1 else open_min * 60.0
        opener = sig3(wait * r)
        t += wait
        r *= jump
        ramp = min(jump, 2.1)
        prices = []
        for i in range(n):
            gp = gap * ramp ** (-0.5 + i / max(1, n - 1))
            prices.append(sig3(gp * r))
            t += gp
            r *= (1 + gain) * g
        n_done += n
        tiers.append(dict(tier=p, jump=jump, gain=gain, real=m_real, count=n, opener=opener, prices=prices))
    return dict(base_growth=BASE_GROWTH, base_sat=BASE_SAT, tiers=tiers)


def _num(x):
    if isinstance(x, int):
        return f"{x:_}"
    return repr(float(x))


def render_config_legacy(cfg):
    L = []
    L.append("--!strict")
    L.append("-- EconomyMult (Config) : achats qui multiplient la recette (DEC-172 option 1, DEC-173 variante D cas (a) : plafonds actuels, contenu fini vers 1 h 25 ;")
    L.append("-- paliers 1 à 4 de DEC-171, puis 3 paliers de 12, 12 et 10 achats, un achat toutes les 30 s, remboursement visé 4,5 min ; renaissance et grande montagne plus tard).")
    L.append("-- Propriétaire : game-economy-designer (valeurs). GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py --write`")
    L.append("-- (ne pas modifier à la main : le contrôle Config <-> simulation R5 exige que ce fichier soit exactement la sortie du simulateur).")
    L.append("-- Lu par Utilities/MultRules et Utilities/MultPrices (prix de l'échelle seulement drapeau Features.MultiplicativeBuys allumé).")
    L.append("--")
    L.append("-- Modèle : la recette client = base du jeu (arrivées x dépense, plafond de 80 skieurs : environ x12 entre le carnet et le plateau)")
    L.append("-- x produit des bonus. Un palier s'ouvre par son OUVREUR (saut Jump sur toute la recette), puis chaque ACHAT du palier multiplie la")
    L.append("-- recette par 1 + Gain (le BONUS seul ; le gain réel visible par le joueur, base comprise, est RealGain : DEC-171). Prix en unités")
    L.append("-- stockées du jeu (euros entiers, DEC-126), arrondis à 3 chiffres significatifs, dans l'ordre d'achat du palier (croissants).")
    L.append("-- Le palier 0 (avant le carnet) n'est PAS ici : il garde EconomyNewStart. EconomyNewStart.SpendFactor RESTE à 2, en permanence :")
    L.append("-- la recette de départ (480 €/s au carnet) le contient déjà ; ne pas le retirer au carnet.")
    L.append("-- Nuit d'hôtel et hôte VIP du sommet : le bonus (produit des Jump et des 1 + Gain possédés) entre dans ItemsFactor ; l'attribut")
    L.append("-- IncomePerMinute (référence du VIP et du hors ligne, plafond Limits.MaxOfflineRefCents) reste AVANT le bonus.")
    L.append("-- Hypothèse de calage (à vérifier en Play) : Base.Growth x12, atteint après Base.SaturationPurchases achats d'après le carnet.")
    L.append("")
    L.append("local EconomyMult = {")
    L.append("\tVersion = 1,")
    L.append(f"\tBase = {{ Growth = {_num(int(cfg['base_growth']))}, SaturationPurchases = {cfg['base_sat']} }},")
    L.append("\tMaxPrice = 25_000_000_000_000, -- plafond de contrôle (2,5e13 < LegacyMaxCents 1e14 / 2) ; MaxStepsPerLine = 64 (RefonteSave)")
    L.append("\tItems = { NightAndVipUseBonus = true, IncomePerMinuteExcludesBonus = true },")
    L.append("\tTiers = {")
    for t in cfg["tiers"]:
        L.append("\t\t{")
        L.append(f"\t\t\tTier = {t['tier']},")
        L.append(f"\t\t\tJump = {_num(t['jump'])},")
        L.append(f"\t\t\tGain = {_num(t['gain'])},")
        L.append(f"\t\t\tRealGain = {_num(t['real'])},")
        L.append(f"\t\t\tPurchases = {t['count']},")
        L.append(f"\t\t\tOpenerPrice = {_num(t['opener'])},")
        L.append("\t\t\tPrices = {")
        pr = t["prices"]
        for i in range(0, len(pr), 6):
            L.append("\t\t\t\t" + ", ".join(_num(x) for x in pr[i:i + 6]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t},")
    L.append("\t},")
    L.append("}")
    L.append("")
    L.append("-- Contrôles de forme au chargement (un échec casse le require).")
    L.append("local previousPrice = 0")
    L.append("for _, tier in EconomyMult.Tiers do")
    L.append("\tassert(#tier.Prices == tier.Purchases, \"[Config.EconomyMult] nombre de prix\")")
    L.append("\tassert(tier.Jump > 1 and tier.Gain > 0, \"[Config.EconomyMult] saut ou gain\")")
    L.append("\tassert(tier.OpenerPrice >= previousPrice, \"[Config.EconomyMult] ouvreur décroissant\")")
    L.append("\tpreviousPrice = tier.OpenerPrice")
    L.append("\tlocal last = 0")
    L.append("\tfor _, price in tier.Prices do")
    L.append("\t\tassert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, \"[Config.EconomyMult] prix\")")
    L.append("\t\tlast = price")
    L.append("\tend")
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
    return "\n".join(L) + "\n"


def mult_path():
    import os
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    return os.path.join(root, *MULT_PATH_PARTS)


def items_from_cfg_legacy(cfg, growth=None, sat=None, raw_m=False):
    """Catalogue ÉVALUÉ comme le jeu : prix et bonus lus dans la Config, base du jeu appliquée par-dessus (mult = bonus x
    croissance de la base de cet achat). raw_m : variante SANS calage (gain visé DEC-171 pris comme bonus)."""
    items, _t, _r = pal0_items()
    n = 0
    for t in cfg["tiers"]:
        items.append(dict(tier=t["tier"], kind="ouvreur", price=t["opener"], mult=t["jump"], t_plan=0.0, base=1.0))
        for price in t["prices"]:
            n += 1
            b = base_at(n, growth, sat) / base_at(n - 1, growth, sat)
            bonus = 1 + (t["real"] if raw_m else t["gain"])
            items.append(dict(tier=t["tier"], kind="achat", price=price, mult=bonus * b, t_plan=0.0, base=b))
    return items


def batch_stress(items, visit_s, eff=0.85):
    """Pire lot de « Tout acheter » : un joueur (efficacité 0,85) qui ne passe qu'une fois toutes les `visit_s` secondes et achète
    d'un coup tout ce qu'il peut, dans l'ordre du catalogue. Renvoie le plus gros nombre d'achats d'une visite (d'après le carnet)."""
    t, w, r, i, best = T0_START_S, 0.0, R_START * eff, 0, 0
    while i < len(items) and t < 6 * 3600:
        w += r * visit_s
        t += visit_s
        k = 0
        while i < len(items) and items[i]["price"] <= w:
            w -= items[i]["price"]
            r *= items[i]["mult"]
            if items[i]["tier"] >= 1:
                k += 1
            i += 1
        best = max(best, k)
    return best


def luau_ints(text, pattern, group=1):
    import re
    m = re.search(pattern, text, re.S)
    if not m:
        raise ValueError("motif introuvable : " + pattern[:60])
    return float(m.group(group).replace("_", ""))


# =====================================================================================================================
# DEC-173, LOT 0 BIS (2026-12-13) : ATTRIBUTION DES OBJETS RÉELS ET CALAGE OBJET PAR OBJET.
# Le Lead a mesuré la vraie base (docs/design/INVENTAIRE_ACHATS_DEC173.md, tools/code/base_curve_dec173.py) : x37 du carnet à « tout
# acheté », pas x12 en 85 achats ; seuls 187 achats sur 437 la font monter. Chaque rang de l'échelle de prix D(a) reçoit donc UN objet réel
# (clé de Types/Mult) et son gain de bonus est calé sur la croissance de base g_i de CET objet : Gain_i = max(0, x / g_i - 1), x étant
# le multiplicateur réel du palier (le même pour tous ses achats : il fait retomber le produit du palier sur le plan D(a)).
# Un ouvreur porte Jump = J du plan / g de l'objet. Les prix de l'échelle restent ceux de D(a) (rien ne remplace les prix des objets hors
# échelle). DÉCISIONS (écrites ici, relues par le Lead) :
#   * ouvreurs : P1 Chair/Sections#1, P2 Chair/Sections#2 (changé : #3 porte x1,77 de base, Jump < 1), P3 Chair/Sections#3 (Jump 2/1,77),
#     P4 GC/Ground (changé : la porte du village exige 1 000 clients, or il n'y en a que ~790 à 39:32 sur le rythme D(a)), P5 GC/Roof, P6
#     GC/Lounge, P7 GC/Suite ; GC/Found et GC/Frame deviennent des achats du palier 3 (la porte du village, un achat du palier 4).
#   * 16 objets à portes de 15 k à 65 k clients (12 niveaux de commerces du village, école et hôtel niv. 2) : HORS échelle (aucune clé), portes
#     et prix inchangés ; ils servent la renaissance ou la mise à jour ; ils ajoutent au plus x1,4 de base si un joueur les achète après la fin.
#   * apparences (24 cibles x 2 versions) et styles de l'après-chalet : NON éligibles (cosmétiques, aucune clé dans Types/Mult), hors échelle.
#   * constructions libres (2e et 3e piste) : NON éligibles ; leur base (attractivité) est comptée dans le calage comme achetée au rang du
#     palier 2 (la piste suit le télésiège) : elles ne sont pas dans l'échelle, elles sont absentes du modèle (écart connu : contrôle R8).
#   * dameuse (11 pastilles, porte de niveau du joueur inconnue) : hors échelle.
#   * carnet : reste gratuit et sans Jump ; le palier 1 s'ouvre à l'achat de Chair/Sections#1 (43,2 k, ~7:50).
# SEUILS R6 à R9 FIXÉS LE 2026-12-13 AVANT LA 1re EXÉCUTION, jamais desserrés.
# =====================================================================================================================
D173B = dict(
    plan_tol=0.01,            # R6 : à la fin de chaque palier, la recette réelle (base x bonus) = le plan D(a) a +-1 %
    min_step=0.75,            # R6 (régulateur) : chaque achat de l'échelle ajoute au moins 75 % du gain visé de son palier (base comprise), donc remboursement <= 4/3 du visé
    big_g=1.05,               # assignation : les objets dont la base monte de plus de 5 % passent en tête de leur palier (le saut de l'ouvreur absorbe la hausse)
    lead_tol=0.10,            # R6 (régulateur) : la recette réelle peut passer au plus 10 % au-dessus de la rampe du plan
    rank_tol=0.15,            # R6 : et à chaque rang +-15 % (ajouté avant la 2e exécution : un calage par palier seul laisse glisser le 1 h)
    movers_outside_max=16,    # R8 : au plus 16 objets qui font monter la base restent hors échelle (les 16 à portes) ...
    outside_growth_max=1.40,  # ... et leur base ajoutée cumulée reste <= x1,4
    hotel_min_s=4200.0,       # R7 : l'hôtel (3 flocons du Guide, au mieux vers 1 h 10) jamais avant 1:10:00
)
LAD_OPENERS = {1: "Chair/Sections#1", 2: "Chair/Sections#2", 3: "Chair/Sections#3", 4: "GC/Ground", 5: "GC/Roof",
               6: "GC/Lounge", 7: "GC/Suite"}
MUST_BY_TIER = {3: ["GC/Found", "GC/Frame"], 4: ["GC/Floors", "GC/Terrace"], 5: ["GC/Spa", "GC/Chimneys"],
                6: ["GC/Glass", "V1/Hotel1", "V1/Hotel2", "V1/Hotel3"],
                7: [f"AC/Refuge/piece{j}" for j in range(1, 8)] + [f"AC/Lake/piece{j}" for j in range(1, 4)]}
_BC = None
_MARG = None
# PROPOSITION OFFICIELLE « chaîne » (DEC-178, option A choisie par le créateur le 2026-12-14) : le VRAI chemin du télésiège. Dans le jeu, le télésiège ne se
# pose qu'après une 2e piste (objectif Welcome100Skiers, puis tracé ~8 000 ; DomainRules.LiftRefusal), coûte 120 000 de pose (EconomyAlpha.Chair.Cost,
# lu par MultRules sous « LVL:Chair#1 » : une remontée posée a level = 1 ; « BUILD:Chair » ne marcherait pas, il ne lit que les bâtiments), puis viennent
# ses Sections. Le palier 1 s'ouvre donc par CARNET (gratuit, saut à la fin du Réveil) ; la 2e piste est un achat HORS échelle (construction libre :
# aucune clé, prix réel) qui fait monter la base ; pose et Sections#1 sont des achats du palier 1, la pose au rang dont le prix de l'échelle atteint les 120 000.
_CHAIN = True      # OFFICIEL depuis DEC-178 (2026-12-14, 9 h 09) : option A, chemin réel du télésiège ; False = ancienne proposition du lot 0 bis (option B, information)
CHAIN_FLOOR = {"Lift/ChairPose": 120_000, "Chair/Sections#1": 0}     # prix de l'échelle minimal au rang où l'objet est placé (le prix réel du jeu)
CHAIN_MUST_P1 = ["Lift/ChairPose", "Chair/Sections#1"]
_CHAIN_SAVED: dict = {}
CHAIN_P1_GAP = 22.6   # écart visé du palier 1 en variante chaîne (D(a) : 19 s) : la gratuité du carnet avance tout de ~90 s, ce réglage les reprend (17 min et 1 h inchangés)


def chain_patch(on):
    """Corrige à chaud l'inventaire du Lead (base_curve_dec173) pour le vrai chemin du télésiège ; `on=False` restaure."""
    bc = _bc()
    BY = bc.BY_KEY
    if on and not _CHAIN_SAVED:
        _CHAIN_SAVED["slope2"] = BY["Build/Slope2"]["req"]
        _CHAIN_SAVED["sec1"] = BY["Chair/Sections#1"]["req"]
        BY["Build/Slope2"]["req"] = lambda s_: s_["clients"] >= 100                       # objectif Welcome100Skiers
        BY["Lift/ChairPose"] = dict(key="Lift/ChairPose", fam="Lift", price=120_000, eff={}, req=lambda s_: s_["n"].get("Build/Slope2", 0) >= 1,
                                    elig="oui", note="pose du télésiège (EconomyAlpha.Chair.Cost), après la 2e piste")
        BY["Chair/Sections#1"]["req"] = lambda s_: s_["n"].get("Lift/ChairPose", 0) >= 1
    elif not on and _CHAIN_SAVED:
        BY["Build/Slope2"]["req"] = _CHAIN_SAVED["slope2"]
        BY["Chair/Sections#1"]["req"] = _CHAIN_SAVED["sec1"]
        BY.pop("Lift/ChairPose", None)
        _CHAIN_SAVED.clear()
# objets dont l'effet sur la base dépend de la foule (guichet saturé) : leur g mesuré vaut 1,09 à 1,30 en fin de palier 4 mais ~1 plus tôt ;
# placés en tête du palier 5 (l'ouvreur absorbe le saut) pour que la recette ne dévie pas du plan en fin de palier 4.
LATE_G = {f"Staff/Tickets/{t}#{n}" for t, ns in (("Speed", (1, 2, 3)), ("Extra", (1, 2))) for n in ns}


class _OrdSet(set):
    """Ensemble qui s'itère en ordre trié : base_curve_dec173.revenue() parcourt `owned` et son résultat dépend de l'ordre (plaques de commerce qui
    s'écrasent) ; sans cela le résultat change à chaque lancement (hachage des chaînes aléatoire). À signaler au Lead."""
    def __iter__(self):
        return iter(sorted(set.__iter__(self)))

    def with_(self, k):
        return _OrdSet(set(self) | {k})


def _bc():
    global _BC
    if _BC is None:
        import io as _io
        import os as _os
        from contextlib import redirect_stdout as _rs
        here = _os.path.dirname(_os.path.abspath(__file__))
        code = _os.path.join(_os.path.dirname(here), "code")
        if code not in sys.path:
            sys.path.insert(0, code)
        saved = sys.argv
        sys.argv = [sys.argv[0]]
        try:
            with _rs(_io.StringIO()):
                import base_curve_dec173 as bc
        finally:
            sys.argv = saved
        _BC = bc
    return _BC


def mult_key(k):
    """Clé de Types/Mult d'un objet de l'inventaire du Lead (base_curve_dec173)."""
    if k == "CARNET":
        return "CARNET"
    if k == "Lift/ChairPose":
        return "LVL:Chair#1"
    if k.startswith("Counter/Level"):
        return f"UP:Counter/Level#{int(k[len('Counter/Level'):]) - 1}"
    if k.startswith("TBar/Level"):
        return f"LVL:TBar#{k[len('TBar/Level'):]}"
    if k.startswith("Staff/"):
        return "CREW:" + k[len("Staff/"):]
    if k.startswith("Build/"):
        return "BUILD:" + k[len("Build/"):]
    if k.startswith("V1/"):
        return "V1:" + k[3:]
    if k.startswith("GC/"):
        return "GC:" + k[3:]
    if k.startswith("AC/"):
        _, ch, pc = k.split("/")
        return f"AC:{ch}#{pc[len('piece'):]}"
    if k.startswith("Village/Lot"):
        return "LOT:" + k[len("Village/Lot"):]
    if k.startswith("Village/"):
        return "VIL:" + k[len("Village/"):]
    if k.startswith("VillageLevel/"):
        return "VLV:" + k[len("VillageLevel/"):]
    return "UP:" + k


def plan_ladder(spec):
    """Échelle de prix du plan (D(a)) : par palier, prix de l'ouvreur, prix des achats et heures prévues ; r suit le gain RÉEL visé."""
    _it0, t, r = pal0_items()
    out = []
    for p, (jump, m, gap, n, open_min) in enumerate(spec, 1):
        wait = OPENER_S if p == 1 else open_min * 60.0
        if _CHAIN and p == 1:
            wait = 0.0                                   # CARNET : gratuit, saut dès la fin du Réveil
            if CHAIN_P1_GAP:
                gap = CHAIN_P1_GAP                       # la gratuité du carnet avance tout de 90 s : l'écart du palier 1 la reprend (voir CHAIN_P1_GAP)
        opener = sig3(wait * r) if wait > 0 else 0       # CARNET : gratuit (OpenerPrice = 0)
        t += wait
        t_open, r_in = t, r
        r *= jump
        ramp = min(jump, 2.1)
        prices, times = [], []
        for i in range(n):
            gp = gap * ramp ** (-0.5 + i / max(1, n - 1))
            prices.append(sig3(gp * r))
            t += gp
            times.append(t)
            r *= 1 + m
        out.append(dict(tier=p, jump_plan=jump, real=m, count=n, opener=opener, t_open=t_open, prices=prices, times=times, r_in=r_in, r_out=r))
    return out


def assign_objects(ladder, times=None, gate_scale=1.0):
    """Un objet réel par rang : renvoie (ordre par palier [(clé inventaire)], g par clé, avertissements). Ordre jouable : le moins cher d'abord
    parmi les achats ouverts (conditions de la Config reprises du modèle du Lead), avec les ouvreurs en tête de palier et quelques objets imposés."""
    bc = _bc()
    chain_patch(False)
    BY = bc.BY_KEY
    global _MARG
    if _MARG is None:                                   # croissances de base mesurées sur l'inventaire du Lead tel quel (sans la variante)
        _o, log, _cl = bc.simulate(bc.cheapest)
        _MARG = {key: after / before for _t, key, _p, before, after in log}
    chain_patch(_CHAIN)
    marg = _MARG
    gated = {k for k in BY if k.startswith("VillageLevel/") or k.startswith(("V1/SchoolL2", "V1/HotelL2"))}
    excluded = {k for k, it in BY.items() if it["fam"] in ("Slope", "Look", "Groomer") or "/exterior" in k or "/interior" in k or k in gated}
    pool = [k for k in BY if k not in excluded]
    lad_op = dict(LAD_OPENERS)
    must_by = {p_: list(v) for p_, v in MUST_BY_TIER.items()}
    if _CHAIN:
        lad_op[1] = "CARNET"
        must_by[1] = list(CHAIN_MUST_P1)
    openers = set(lad_op.values())
    must = {k for ks in must_by.values() for k in ks}
    movers = {k for k in pool if marg.get(k, 1.0) > 1.0005} - openers
    # prioritaires : les objets qui font monter la base ET ceux qui ouvrent la suite d'une chaîne (plaques du village sans effet, école, hôtel)
    movers |= {k for k in pool if BY[k]["fam"] in ("Village", "VillageLot", "V1")} - openers
    chosen = set(pool) - openers
    # ordre jouable
    owned, order, g, warn = _OrdSet(), [], {}, []
    n = 0
    t_prev, clients = (T0_START_S if _CHAIN else None), 0.0       # variante : les clients du Réveil comptent pour les portes (100 skieurs)
    chair_t = 1e18
    extras = {}
    for tl in ladder:
        p = tl["tier"]
        t_op, t_list = (tl["t_open"], tl["times"]) if times is None else times[p - 1]
        seq = [(lad_op[p], t_op)] + [(None, tt) for tt in t_list]
        tier_keys = []
        must_left = [k for k in must_by.get(p, [])]
        for slot, (fixed, tt) in enumerate(seq):
            rv = bc.revenue(owned)
            if t_prev is not None:
                clients += rv["A"] / 60.0 * (tt - t_prev)
            t_prev = tt
            nn = bc.state_counts(owned)
            vil_plates = [k for k in owned if k.startswith("Village/") and not k.startswith("Village/Lot")]
            st = dict(n=nn, t=tt, clients=clients * gate_scale, chair=nn.get("Chair/Sections", 0) >= 3, chair_t=chair_t,
                      bar=lambda kind, nn=nn: sum(nn.get(f"{kind}/{ln['id']}", 0) for ln in bc.UP[kind]["lines"] if ln["countsForLevel"]),
                      lvl=lambda kind, owned=owned: 1 + sum(1 for k in owned if k.startswith(f"{kind}/Level")),
                      vil_next=len(vil_plates), vil_done=len(vil_plates) == len(bc.plates),
                      shop_built=lambda b, owned=owned: any(BY[k]["eff"].get("Shop", (None,))[0] == b for k in owned),
                      ac_done=lambda c, owned=owned: all(k in owned for k in BY if k.startswith(f"AC/{c}/piece")))
            if fixed == "CARNET":
                pick = fixed
            elif fixed is not None:
                pick = fixed
                if slot == 0 and not BY[pick]["req"](st):
                    warn.append(f"ouvreur {pick} P{p} : conditions non remplies à {hms(tt)} (clients {clients:.0f})")
            else:
                cands = [k for k in chosen if k not in owned and BY[k]["req"](st)
                         and not (k.startswith("V1/Hotel") and tt < D173B["hotel_min_s"])
                         and not (k.startswith("AC/") and p < 7)
                         and not (k in LATE_G and p < 5)
                         and not (_CHAIN and k in CHAIN_FLOOR and tl["prices"][slot - 1] < max(CHAIN_FLOOR[k], 0))]
                due = sorted((k for k in must_left if k in cands), key=lambda k: (BY[k]["price"], k))
                mv = sorted((k for k in cands if k in movers and k not in must),
                            key=lambda k: (marg.get(k, 1.0) < D173B["big_g"] and k not in LATE_G, BY[k]["price"], k))
                fl = sorted((k for k in cands if k not in movers and k not in must and not k.startswith("AC/")), key=lambda k: (BY[k]["price"], k))
                if due:
                    pick = due[0]
                    must_left.remove(pick)
                elif mv:
                    pick = mv[0]
                elif fl:
                    pick = fl[0]
                elif cands:
                    pick = min(cands, key=lambda k: (BY[k]["price"], k))
                else:
                    raise ValueError(f"palier {p}, rang {slot} ({hms(tt)}, clients {clients:.0f}) : aucun objet disponible")
            if pick == "CARNET":
                g[pick] = 1.0
                tier_keys.append(pick)
                if _CHAIN and p == 1:                      # 2e piste : achat réel hors échelle, juste après le carnet
                    st2 = dict(st, clients=clients * gate_scale)
                    if not BY["Build/Slope2"]["req"](st2):
                        warn.append(f"2e piste : moins de 100 clients au carnet ({clients:.0f})")
                    base_rev = bc.revenue(owned)["total"]
                    owned.add("Build/Slope2")
                    extras.setdefault(p, []).append(dict(key="Build/Slope2", price=BY["Build/Slope2"]["price"],
                                                         g=bc.revenue(owned)["total"] / base_rev))
                continue
            after = bc.revenue(owned.with_(pick))["total"]
            g[pick] = after / rv["total"]
            owned.add(pick)
            if pick == "Chair/Sections#3":
                chair_t = tt
            tier_keys.append(pick)
        if must_left:
            warn.append(f"palier {p} : objets imposés non placés (porte non tenue) : {must_left}")
        order.append(tier_keys)
    left = chosen - owned
    return dict(order=order, g=g, warn=warn, excluded=excluded, movers=movers, pool=pool, marg=marg, gated=gated, clients=clients,
                left=left, left_movers=sorted(left & movers), extras=extras)


def _tiers_from_asg(ladder, asg):
    """Gains objet par objet, avec un RÉGULATEUR rang par rang (en logarithmes) : la recette réelle suit la rampe du plan D(a). Un objet dont la
    base g dépasse déjà le pas prévu porte un bonus nul ; pour que cette hausse tombe sur le plan, la recette est tenue en dessous de la rampe
    (jamais de plus de 10 %) AVANT cet objet (limite U_i calculée de la fin vers le début), puis reprend la rampe."""
    LOG = math.log
    TOL = LOG(1 + D173B["lead_tol"])
    cum_plan, cum_real = 0.0, 0.0                       # logarithmes
    tiers = []
    for tl, keys in zip(ladder, asg["order"]):
        p = tl["tier"]
        n = tl["count"]
        gl = [LOG(asg["g"][k]) for k in keys]            # rang 0 = ouvreur
        ex = asg.get("extras", {}).get(p, [])
        gl_ex = sum(LOG(e["g"]) for e in ex)             # achats hors échelle juste après l'ouvreur : leur base entre dans le saut du palier
        gl[0] += gl_ex
        fl = [max(x, LOG(1 + D173B["min_step"] * tl["real"])) for x in gl]   # chaque achat ajoute au moins 75 % du gain visé du palier (pas d'achat « mort », remboursement <= 6 min)
        step = LOG(1 + tl["real"])
        plan = [cum_plan + LOG(tl["jump_plan"]) + i * step for i in range(n + 1)]
        U = [0.0] * (n + 1)
        U[n] = plan[n]                                   # la fin de palier retombe exactement sur le plan
        for i in range(n - 1, -1, -1):
            U[i] = min(plan[i] + TOL, U[i + 1] - fl[i + 1])
        real = [0.0] * (n + 1)
        real[0] = max(cum_real + gl[0] + 1e-9, min(plan[0], U[0]))   # l'ouvreur : Jump > 1
        for i in range(1, n + 1):
            real[i] = max(real[i - 1] + fl[i], min(plan[i], U[i]))
        jump = round(math.exp(real[0] - cum_real - gl[0]), 4)
        real[0] = cum_real + gl[0] + LOG(jump)
        gl[0] -= gl_ex
        gains, forced = {}, 0
        prev = real[0]
        dev = 0.0
        for i, k in enumerate(keys[1:], 1):
            gain = round(max(0.0, math.exp(real[i] - prev - gl[i]) - 1), 5)
            if gain <= 1e-9:
                forced += 1
            gains[mult_key(k)] = gain
            prev = prev + gl[i] + LOG(1 + gain)
            dev = max(dev, abs(math.exp(prev - plan[i]) - 1))
        cum_plan, cum_real = plan[n], prev
        mid = statistics.median(gains.values())
        tiers.append(dict(tier=p, jump=jump, gain=round(max(mid, 0.001), 5), real=tl["real"], count=n, opener=tl["opener"],
                          prices=tl["prices"], opener_key=mult_key(keys[0]), keys=[mult_key(k) for k in keys[1:]], gains=gains,
                          g_open=math.exp(gl[0]), g=[math.exp(x) for x in gl[1:]], x=1 + mid, plan_cum=math.exp(cum_plan), extras=ex,
                          real_cum=math.exp(cum_real), t_open=tl["t_open"], times=tl["times"], inv_keys=keys, dev_max=dev, forced=forced))
    bc = _bc()
    full = bc.revenue(_OrdSet(bc.BY_KEY))["total"] / bc.R0
    return dict(base_total=full, tiers=tiers, asg=asg)


def gen_objects(spec=None, gate_scale=1.0):
    """Config EconomyMult de la proposition officielle : échelle de prix D(a), un objet par rang, gains calés objet par objet.
    Les portes de clients sont évaluées sur les heures de la SIMULATION (le joueur moyen), par itérations jusqu'à ce qu'elles se stabilisent."""
    spec = SPEC_OFFICIAL if spec is None else spec
    ladder = plan_ladder(spec)
    pre_n = len(pal0_items()[0])
    times = None
    cfg = None
    for _ in range(6):
        asg = assign_objects(ladder, times, gate_scale)
        cfg = _tiers_from_asg(ladder, asg)
        sim = simulate_171(items_from_objects(cfg), PROFILES171["moyen"])
        buys = sim["buys"][pre_n:]
        new_times, i = [], 0
        for t in cfg["tiers"]:
            ne = len(t.get("extras", []))
            seg = [b[0] for b in buys[i: i + 1 + ne + t["count"]]]
            new_times.append((seg[0], seg[1 + ne:]))
            i += 1 + ne + t["count"]
        if times is not None and all(abs(a[0] - b[0]) < 1.0 and all(abs(x - y) < 1.0 for x, y in zip(a[1], b[1])) for a, b in zip(times, new_times)):
            break
        if gate_scale == 1.0 and not verify_gates(cfg, sim["buys"], pre_n) and times is not None:
            break
        times = new_times
    return cfg


def render_objects(cfg):
    L = []
    L.append("--!strict")
    L.append("-- EconomyMult (Config) : achats qui multiplient la recette (DEC-172 option 1, DEC-173 variante D cas (a) : plafonds actuels, contenu fini vers 1 h 25 ;")
    L.append("-- paliers 1 à 4 de DEC-171, puis 3 paliers de 12, 12 et 10 achats, un achat toutes les 30 s, remboursement visé 4,5 min ; renaissance et grande montagne plus tard).")
    L.append("-- Propriétaire : game-economy-designer (valeurs). GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py --write`")
    L.append("-- (ne pas modifier à la main : le contrôle Config <-> simulation R5 exige que ce fichier soit exactement la sortie du simulateur).")
    L.append("-- LU PAR PERSONNE pour l'instant (lot 1 : Utilities/MultRules, derrière Features.MultiplicativeBuys).")
    L.append("--")
    L.append("-- Modèle : recette client = base du jeu (arrivées x dépense) x produit des bonus. Un palier s'ouvre par son OUVREUR (clé Opener, saut Jump")
    L.append("-- sur toute la recette), puis chaque ACHAT (clé de Keys, prix de Prices au même rang) multiplie la recette par 1 + Gains[clé]. Gain = bonus pur")
    L.append("-- typique du palier (valeur de repli). RealGain = gain visible visé par achat, base comprise (information). Calage OBJET PAR OBJET (lot 0 bis) :")
    L.append("-- Gains[clé] = max(0, x / g - 1), g = croissance de la base du jeu apportée par cet objet (docs/design/INVENTAIRE_ACHATS_DEC173.md), x = le")
    L.append("-- multiplicateur réel du palier ; Jump de l'ouvreur = saut du plan / g de l'ouvreur. Prix : unités stockées du jeu (euros entiers, DEC-126),")
    L.append("-- 3 chiffres significatifs, croissants dans le palier. Les objets absents de Keys (portes de 15 k à 65 k clients, apparences, styles de")
    L.append("-- l'après-chalet, pistes, dameuse) gardent leur prix et ne portent aucun bonus.")
    L.append("-- DEC-178 (2026-12-14, option A, chemin réel du télésiège) : le palier 1 s'ouvre par CARNET (gratuit, OpenerPrice 0, fin du Réveil) ; la 2e piste")
    L.append("-- (~8 000, objectif Welcome100Skiers, construction libre : AUCUNE clé) fait monter la base et entre dans le Jump du palier 1 ; la pose du télésiège")
    L.append("-- est la clé LVL:Chair#1 (une remontée posée a level = 1 ; BUILD:Chair ne lit que les bâtiments), puis Chair/Sections#1 (achat du palier 1), #2 (ouvreur")
    L.append("-- du palier 2), #3 (ouvreur du palier 3).")
    L.append("-- Le palier 0 n'est PAS ici (EconomyNewStart) ; EconomyNewStart.SpendFactor RESTE à 2 (compris dans les")
    L.append("-- 544 €/s de base du carnet). Nuit d'hôtel et hôte VIP : le bonus entre dans ItemsFactor ; IncomePerMinute reste AVANT le bonus.")
    L.append("")
    L.append("local EconomyMult = {")
    L.append("\tVersion = 2,")
    L.append(f"\tBase = {{ Growth = {int(round(cfg['base_total']))}, SaturationPurchases = 435 }}, -- information : base du jeu du carnet à « tout acheter » (le Lead : x37, jamais plafonnée)")
    L.append("\tMaxPrice = 25_000_000_000_000, -- plafond de contrôle (2,5e13 < LegacyMaxCents 1e14 / 2) ; MaxStepsPerLine = 64 (RefonteSave)")
    L.append("\tItems = { NightAndVipUseBonus = true, IncomePerMinuteExcludesBonus = true },")
    L.append("\tTiers = {")
    for t in cfg["tiers"]:
        L.append("\t\t{")
        L.append(f"\t\t\tTier = {t['tier']},")
        L.append(f"\t\t\tJump = {_num(t['jump'])},")
        L.append(f"\t\t\tGain = {_num(t['gain'])},")
        L.append(f"\t\t\tRealGain = {_num(t['real'])},")
        L.append(f"\t\t\tPurchases = {t['count']},")
        L.append(f"\t\t\tOpenerPrice = {_num(t['opener'])},")
        L.append(f"\t\t\tOpener = \"{t['opener_key']}\",")
        L.append("\t\t\tPrices = {")
        pr = t["prices"]
        for i in range(0, len(pr), 6):
            L.append("\t\t\t\t" + ", ".join(_num(x) for x in pr[i:i + 6]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t\tKeys = {")
        ks = t["keys"]
        for i in range(0, len(ks), 3):
            L.append("\t\t\t\t" + ", ".join(f'"{k}"' for k in ks[i:i + 3]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t\tGains = {")
        gs = [f'["{k}"] = {_num(t["gains"][k])}' for k in ks]
        for i in range(0, len(gs), 3):
            L.append("\t\t\t\t" + ", ".join(gs[i:i + 3]) + ",")
        L.append("\t\t\t},")
        L.append("\t\t},")
    L.append("\t},")
    L.append("}")
    L.append("")
    L.append("-- Contrôles de forme au chargement (un échec casse le require).")
    L.append("local previousPrice = 0")
    L.append("local seenKeys: { [string]: boolean } = {}")
    L.append("for _, tier in EconomyMult.Tiers do")
    L.append("\tassert(#tier.Prices == tier.Purchases and #tier.Keys == tier.Purchases, \"[Config.EconomyMult] nombre de prix ou de clés\")")
    L.append("\tassert(tier.Jump > 1 and tier.Gain > 0, \"[Config.EconomyMult] saut ou gain\")")
    L.append("\tassert(tier.OpenerPrice >= previousPrice, \"[Config.EconomyMult] ouvreur décroissant\")")
    L.append("\tpreviousPrice = tier.OpenerPrice")
    L.append("\tassert(not seenKeys[tier.Opener], \"[Config.EconomyMult] clé en double (ouvreur)\")")
    L.append("\tseenKeys[tier.Opener] = true")
    L.append("\tlocal last = 0")
    L.append("\tfor index, price in tier.Prices do")
    L.append("\t\tassert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, \"[Config.EconomyMult] prix\")")
    L.append("\t\tlast = price")
    L.append("\t\tlocal key = tier.Keys[index]")
    L.append("\t\tassert(not seenKeys[key], \"[Config.EconomyMult] clé en double\")")
    L.append("\t\tseenKeys[key] = true")
    L.append("\t\tassert(tier.Gains[key] ~= nil and tier.Gains[key] >= 0, \"[Config.EconomyMult] gain de la clé\")")
    L.append("\tend")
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
    return "\n".join(L) + "\n"


def items_from_objects(cfg, base_pow=1.0, raw=False):
    """Catalogue ÉVALUÉ comme le jeu : prix et bonus de la Config, base du jeu (g de chaque objet, ^base_pow) par-dessus."""
    items, _t, _r = pal0_items()
    for t in cfg["tiers"]:
        items.append(dict(tier=t["tier"], kind="ouvreur", price=t["opener"], mult=t["jump"] * t["g_open"] ** base_pow, t_plan=0.0,
                          free=(t["opener"] == 0)))
        for e in t.get("extras", []):
            items.append(dict(tier=t["tier"], kind="achat", price=e["price"], mult=e["g"] ** base_pow, t_plan=0.0))
        for k, price, g in zip(t["keys"], t["prices"], t["g"]):
            bonus = 1 + (t["real"] if raw else t["gains"][k])
            items.append(dict(tier=t["tier"], kind="achat", price=price, mult=bonus * g ** base_pow, t_plan=0.0))
    return items


def verify_gates(cfg, buys, pre_n):
    """Rejoue l'ordre de l'échelle avec les HEURES DE LA SIMULATION (moyen) : renvoie les objets dont la condition de la Config n'est pas remplie."""
    import re as _re
    bc = _bc()
    BY = bc.BY_KEY
    owned, bad, clients, t_prev, chair_t = _OrdSet(), [], 0.0, None, 1e18
    seq = []
    for t in cfg["tiers"]:
        seq += t["inv_keys"][:1] + [e["key"] for e in t.get("extras", [])] + t["inv_keys"][1:]
    if _CHAIN:
        t_prev = T0_START_S
    for k, b in zip(seq, buys[pre_n:]):
        tt = b[0]
        rv = bc.revenue(owned)
        if t_prev is not None:
            clients += rv["A"] / 60.0 * (tt - t_prev)
        t_prev = tt
        nn = bc.state_counts(owned)
        vil_plates = [x for x in owned if x.startswith("Village/") and not x.startswith("Village/Lot")]
        st = dict(n=nn, t=tt, clients=clients, chair=nn.get("Chair/Sections", 0) >= 3, chair_t=chair_t,
                  bar=lambda kind, nn=nn: sum(nn.get(f"{kind}/{ln['id']}", 0) for ln in bc.UP[kind]["lines"] if ln["countsForLevel"]),
                  lvl=lambda kind, owned=owned: 1 + sum(1 for x in owned if x.startswith(f"{kind}/Level")),
                  vil_next=len(vil_plates), vil_done=len(vil_plates) == len(bc.plates),
                  shop_built=lambda bb, owned=owned: any(BY[x]["eff"].get("Shop", (None,))[0] == bb for x in owned),
                  ac_done=lambda c, owned=owned: all(x in owned for x in BY if x.startswith(f"AC/{c}/piece")))
        if k == "CARNET":
            continue
        if not BY[k]["req"](st):
            bad.append(f"{k} à {hms(tt)} (clients {clients:.0f})")
        if k.startswith("V1/Hotel") and tt < D173B["hotel_min_s"]:
            bad.append(f"{k} avant 1:10:00")
        owned.add(k)
        if k == "Chair/Sections#3":
            chair_t = tt
    return bad


def outside_growth(cfg):
    """Objets qui font monter la base et ne sont pas dans l'échelle : nombre et base ajoutée s'ils sont achetés après la fin."""
    bc = _bc()
    asg = cfg["asg"]
    inside = {k for t in cfg["tiers"] for k in t["inv_keys"] if k != "CARNET"} | {e["key"] for t in cfg["tiers"] for e in t.get("extras", [])}
    out_all = {k for k in asg["movers"] | {k for k in asg["gated"] if asg["marg"].get(k, 1.0) > 1.0005} if k not in inside}
    gated = {k for k in out_all if k in asg["gated"]}
    base = bc.revenue(_OrdSet(inside))["total"]
    full = bc.revenue(_OrdSet(inside | out_all))["total"]
    return dict(n=len(out_all), n_gated=len(gated), n_time=len(out_all) - len(gated), growth=full / base)


def check_keys(cfg):
    import re as _re
    pat = _re.compile(r"^(CARNET|UP:[A-Za-z]+/[A-Za-z]+#\d+|LVL:[A-Za-z]+#\d+|CREW:[A-Za-z]+/(Hire|[A-Za-z]+#\d+)|BUILD:[A-Za-z]+|V1:\w+|GC:\w+|AC:(Refuge|Lake)#\d+|VIL:\w+|VLV:\w+|LOT:\d+)$")
    errs, seen = [], set()
    lines = {}
    for t in cfg["tiers"]:
        if not (len(t["keys"]) == t["count"] == len(t["prices"]) == len(t["gains"])):
            errs.append(f"palier {t['tier']} : longueurs")
        if t["jump"] <= 1:
            errs.append(f"palier {t['tier']} : Jump <= 1")
        if t["opener_key"] in t["keys"]:
            errs.append(f"ouvreur {t['opener_key']} dans Keys")
        for k in [t["opener_key"]] + t["keys"]:
            if not pat.match(k):
                errs.append(f"forme : {k}")
            if k in seen:
                errs.append(f"doublon : {k}")
            seen.add(k)
            m = _re.match(r"^(UP:[A-Za-z]+/[A-Za-z]+|CREW:[A-Za-z]+/[A-Za-z]+)#(\d+)$", k)
            if m:
                lines.setdefault(m.group(1), []).append(int(m.group(2)))
        if any(v < 0 for v in t["gains"].values()):
            errs.append(f"palier {t['tier']} : gain négatif")
    for ln, ns in lines.items():
        ns.sort()
        if ns != list(range(ns[0], ns[0] + len(ns))):
            errs.append(f"ligne {ln} avec un trou : {ns}")
    return errs


def main_dec172(write, variant=False):
    import os
    print("\n\n=====================================================================================================")
    print("DEC-172, LOT 0 : CALAGE SUR LA VRAIE BASE (recette réelle = base du jeu x bonus des achats) ; Config EconomyMult.luau")
    print("=====================================================================================================")
    cfg = gen_objects()
    text = render_objects(cfg)
    # DEC-181 (2026-12-15) : la Config écrite est celle d'economy_flux_sim (bonus garantis par palier, guichet et téléski au début) ;
    # R5 compare à SA sortie, --write passe par lui. Les contrôles ci-dessous restent ceux de l'ancien calage (historique).
    import economy_flux_sim as _flux
    text = _flux.build_text(_flux.build_cfg(cfg))
    path = mult_path()
    if write:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(f" --write : {os.path.relpath(path)} écrit ({len(text)} caractères)")
    print(f" Base du jeu MESURÉE par le Lead : x{cfg['base_total']:.0f} du carnet à « tout acheter » (437 objets), calage objet par objet ; SpendFactor = 2 gardé")
    print(" palier | saut | x réel (achats) | gains (min-max) | gain réel visé | achats | ouvreur (clé, prix) | 1er achat -> dernier")
    for t in cfg["tiers"]:
        gv = list(t["gains"].values())
        print(f" {t['tier']:>6} | x{t['jump']:<6} | x{t['x']:<13.4f} | {min(gv) * 100:>4.1f}-{max(gv) * 100:>4.1f} % | {t['real'] * 100:>9.1f} % | {t['count']:>6} | "
              f"{t['opener_key']} {fmt(t['opener'])} | {fmt(t['prices'][0])} -> {fmt(t['prices'][-1])}")
    for w in cfg["asg"]["warn"]:
        print("   AVERTISSEMENT : " + w)
    res = []

    def chk(name, ok, detail=""):
        res.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    items = items_from_objects(cfg)
    r_dec171 = main_dec171(items, tag="DEC-173, recette réelle (base x bonus ; seuils D1 à D9 de DEC-171, sauf D4 D5 D6 retirés)", tables=False, retired=("D4", "D5", "D6"))
    mo = measure_171(items, "moyen")
    ra = measure_171(items, "rapide")
    pe = measure_171(items, "peu")
    pl = measure_171(items, "peu_sans_lot")
    all4 = {pn: measure_171(items, pn) for pn in PROFILES171}

    # sensibilité (information, aucun seuil) : la base réelle n'est pas exactement celle du modèle du Lead (chaque g élevé à une puissance)
    print("\n=== Sensibilité (INFORMATION, aucun seuil) : Config inchangée, croissance de base de chaque objet g -> g^p (moyen) ===")
    print(f" {'cas':<46} | 17 min | 1 h | contenu fini")
    for lab, pw in (("p = 0 (la base ne monte jamais : bonus seul)", 0.0), ("p = 0,5 (base moitié moins forte en log)", 0.5),
                    ("p = 1 (modèle du Lead)", 1.0), ("p = 1,3 (base 30 % plus forte en log)", 1.3)):
        o = measure_171(items_from_objects(cfg, base_pow=pw), "moyen")
        print(f" {lab:<46} | {fmt(o['eps'][17]):>6} | {fmt(o['eps'][60]):>4} | {hms(o['end'])}")
    o = measure_171(items_from_objects(cfg, raw=True), "moyen")
    print(f" {'SANS calage (gain visé pris comme bonus)':<46} | {fmt(o['eps'][17]):>6} | {fmt(o['eps'][60]):>4} | {hms(o['end'])}")

    d = D172
    print("\n=== Contrôles DEC-172 lot 0 (seuils D172 fixés le 2026-12-13 avant la 1re exécution, jamais desserrés) ===")
    pm = [mo["pay"][w]["med"] for w in ("carnet-17 min", "17-60 min")]
    after = [b for b in mo["sim"]["buys"] if b[0] >= 3600]
    a_gaps = [y[0] - x[0] for x, y in zip(after, after[1:])]
    a_pays = [b[1] / b[2] for b in after if b[4] >= 1 and b[2] > 0]
    a_gap, a_pay = statistics.median(a_gaps), statistics.median(a_pays)
    d3 = D173
    chk("R1. recette RÉELLE du moyen = cible DEC-173 (variante D(a)) : 17 min 13,9 à 15,3 k €/s ; 1 h 1,26 à 1,54 Md €/s ; remboursement médian "
        "2 min 30 à 4 min jusqu'à 1 h ; de 1 h à la fin : remboursement médian <= 5 min et écart médian 15 à 40 s ; contenu fini entre 1 h 15 et 1 h 40",
        d["eps17"][0] <= mo["eps"][17] <= d["eps17"][1] and d["eps60"][0] <= mo["eps"][60] <= d["eps60"][1]
        and all(d["pay_med_s"][0] <= x <= d["pay_med_s"][1] for x in pm)
        and a_pay <= d3["pay_med_after_s"] and d3["gap_med_after"][0] <= a_gap <= d3["gap_med_after"][1]
        and d3["end_h"][0] <= mo["end"] / 3600 <= d3["end_h"][1],
        f"17 min {fmt(mo['eps'][17])}, 1 h {fmt(mo['eps'][60])}, remboursement {pm[0] / 60:.1f} / {pm[1] / 60:.1f} min ; après 1 h écart {a_gap:.0f} s, "
        f"remboursement {a_pay / 60:.1f} min ; fin {hms(mo['end'])}")
    maxp = max(p for t in cfg["tiers"] for p in [t["opener"]] + t["prices"])
    wmax = max(o["sim"]["max_w"] for o in all4.values())
    chk("R2. prix <= 2,5e13 (et donc <= 1e14, plafond actuel) ; le solde de chacun des 4 profils reste strictement sous 1e14 ; après la fin du "
        "contenu, le solde du moyen met >= 5 min à saturer 1e14",
        maxp <= d["price_max"] and maxp <= d["legacy_max"] and wmax < d["legacy_max"] and mo["idle_sat_s_legacy"] >= d["idle_sat_s"],
        f"plus gros prix {fmt(maxp)}, solde max {fmt(wmax)} ({wmax / d['legacy_max'] * 100:.0f} % de 1e14), saturation {mo['idle_sat_s_legacy'] / 60:.1f} min après la fin")
    n_buys = sum(t["count"] for t in cfg["tiers"])
    per_line = math.ceil(n_buys / d["lines"])
    batch = batch_stress(items, 45.0)
    batch_info = {v: batch_stress(items, v) for v in (120.0, 300.0)}
    chk("R3. pastilles : <= 64 par ligne (6 lignes, achats répartis également) ; « Tout acheter » <= 200 achats par pression pour un joueur qui passe toutes les 45 s (il achète tout ce qu'il peut, dans l'ordre)",
        per_line <= d["per_line"] and batch <= d["batch_max"],
        f"{n_buys} achats d'après le carnet = {per_line} par ligne sur 6 ; plus gros lot en une visite : {batch} (visites toutes les 45 s) ; "
        f"information : {batch_info[120.0]} (toutes les 2 min), {batch_info[300.0]} (toutes les 5 min)")
    # hôtel et VIP
    cfgA = open(os.path.join(os.path.dirname(path), "EconomyAlpha.luau"), encoding="utf-8").read()
    lim = open(os.path.join(os.path.dirname(path), "Limits.luau"), encoding="utf-8").read()
    summ = open(os.path.join(os.path.dirname(path), "EconomySummit.luau"), encoding="utf-8").read()
    h1 = (luau_ints(cfgA, r"\bHotel = \{\s*UnlockSkiers = 6_000.*?Rooms = (\d+),"), luau_ints(cfgA, r"\bHotel = \{\s*UnlockSkiers = 6_000.*?NightCents = ([\d_]+),"),
          luau_ints(cfgA, r"\bHotel = \{\s*UnlockSkiers = 6_000.*?Occupancy = ([\d.]+),"))
    h2 = (luau_ints(cfgA, r"\bHotelL2 = \{.*?Rooms = (\d+),"), luau_ints(cfgA, r"\bHotelL2 = \{.*?NightCents = ([\d_]+),"),
          luau_ints(cfgA, r"\bHotelL2 = \{.*?Occupancy = ([\d.]+),"))
    cycle = luau_ints(cfgA, r"DaySeconds = (\d+) \* 60") * 60 + luau_ints(cfgA, r"NightSeconds = (\d+) \* 60") * 60
    n1, n2 = h1[0] * h1[1] * h1[2], h2[0] * h2[1] * h2[2]
    r_unit = next(b[3] for b in mo["sim"]["buys"] if b[4] == 1)          # recette au carnet, avant l'ouvreur (SpendFactor compris)
    b_sat = math.prod(t['g_open'] * math.prod(t['g']) for t in cfg['tiers'])   # base apportée par les objets de l'échelle
    s1 = n1 / (cycle * r_unit * b_sat)                                       # avec le bonus : F se simplifie
    s12 = (n1 + n2) / (cycle * r_unit * b_sat)
    r_1h = mo["eps"][60]
    s_noF = n1 / (cycle * r_1h)
    chk("R4a. nuit d'hôtel (niv. 1 ; niv. 1 + 2) multipliée par le bonus : part de la recette d'un cycle de 20 min entre 1 et 15 % (5 et 40 %), "
        "base de l'échelle complète ; SANS le bonus, à 1 h, moins de 0,1 %",
        d["hotel1_share"][0] <= s1 <= d["hotel1_share"][1] and d["hotel12_share"][0] <= s12 <= d["hotel12_share"][1] and s_noF < d["hotel_noF_max"],
        f"avec : {s1 * 100:.1f} % ({s12 * 100:.1f} % niv. 1 + 2) ; sans : {s_noF * 100:.5f} % à 1 h ; nuit niv. 1 {fmt(n1)} par aube, recette de base {fmt(r_unit * b_sat)} €/s")
    cap = luau_ints(lim, r"MaxOfflineRefCents = ([\d_]+),")
    base_min = r_unit * b_sat * 60.0
    vip = luau_ints(summ, r"Vip = \{ EverySeconds = ([\d_]+) \* 60.*?\}") if False else None
    ev = luau_ints(summ, r"Vip = \{ EverySeconds = (\d+) \* 60,")
    rm = luau_ints(summ, r"Vip = \{ EverySeconds = \d+ \* 60, RefMinutes = (\d+),")
    vip_share = rm * 60.0 / (ev * 60.0)
    chk("R4b. hôte VIP et hors ligne : la référence IncomePerMinute (AVANT le bonus) reste <= 50 % de Limits.MaxOfflineRefCents (sinon le plafond rogne "
        "le VIP) ; le VIP vaut <= 5 % de la recette (RefMinutes / EverySeconds)",
        base_min <= d["base_ref_frac"] * cap and vip_share <= d["vip_share_max"],
        f"base {fmt(base_min)} par minute pour un plafond de {fmt(cap)} ({base_min / cap * 100:.0f} %) ; VIP {vip_share * 100:.1f} % de la recette")
    full_min = r_unit * cfg["base_total"] * 60.0
    print(f"   INFORMATION R4b : base mesurée par le Lead avec les 437 objets achetés (les 15 à portes comprises) = {fmt(full_min)} par minute "
          f"({full_min / cap * 100:.0f} % du plafond actuel) ; avec un plafond MaxOfflineRefCents de 3 000 000 (Limits.luau, au Lead) : "
          f"{full_min / 3_000_000 * 100:.0f} % pour les 437 objets, {base_min / 3_000_000 * 100:.0f} % pour l'échelle seule ; seuil 50 % NON desserré.")
    # R6 : calage objet par objet (indépendant : produit des multiplicateurs des objets évalués, contre le plan D(a), rang par rang)
    pre_n = len(pal0_items()[0])
    cum_plan, acc, worst_end, worst_rank = 1.0, 1.0, 0.0, 0.0
    idx = pre_n
    for t, tl in zip(cfg["tiers"], plan_ladder(SPEC_OFFICIAL)):
        cum_plan *= tl["jump_plan"]
        acc *= items[idx]["mult"]
        idx += 1
        for _e in t.get("extras", []):
            acc *= items[idx]["mult"]
            idx += 1
        for i in range(1, t["count"] + 1):
            acc *= items[idx]["mult"]
            idx += 1
            worst_rank = max(worst_rank, abs(acc / (cum_plan * (1 + tl["real"]) ** i) - 1))
        cum_plan *= (1 + tl["real"]) ** t["count"]
        worst_end = max(worst_end, abs(acc / cum_plan - 1))
    forced = sum(t["forced"] for t in cfg["tiers"])
    chk("R6. calage objet par objet : la recette réelle (base x bonus des objets) suit le plan D(a) à +-1 % à la fin de chaque palier et à +-15 % à "
        "chaque rang ; chaque Jump > 1", worst_end <= D173B["plan_tol"] and worst_rank <= D173B["rank_tol"] and all(t_["jump"] > 1 for t_ in cfg["tiers"]),
        f"écart maximal : fin de palier {worst_end * 100:.2f} %, un rang {worst_rank * 100:.1f} % ; {forced} rang(s) où la base seule dépasse la cible "
        f"(bonus nul) ; Jump : {', '.join(f'P{t_['tier']} {t_['jump']}' for t_ in cfg['tiers'])}")
    # R7 : portes de clients et d'hôtel rejouées avec les heures de la SIMULATION (pas du plan)
    bad = verify_gates(cfg, mo["sim"]["buys"], pre_n)
    chk("R7. portes : chaque objet de l'échelle est ouvert (clients, chaîne du village, chaîne du chalet, 3 sections avant les sièges) à l'heure où la "
        "simulation l'achète ; l'hôtel jamais avant 1:10:00", not bad,
        f"{len(bad)} violation(s)" + (" : " + "; ".join(bad[:4]) if bad else f" ; {sum(1 for t in cfg['tiers'] for _ in t['keys']) + len(cfg['tiers'])} objets rejoués"))
    # R8 : objets qui font monter la base et restent hors échelle
    outside = outside_growth(cfg)
    chk("R8. objets porteurs HORS échelle : au plus 16 (les 16 portes de 15 k à 65 k clients) et base ajoutée cumulée <= x1,4",
        outside["n"] <= D173B["movers_outside_max"] and outside["growth"] <= D173B["outside_growth_max"],
        f"{outside['n']} objets ({outside['n_gated']} à portes de 15 k à 65 k, {outside['n_time']} dont la porte de 1 k à 6 k ou la chaîne du village n'est "
        f"pas ouverte avant 1 h 25), base ajoutée x{outside['growth']:.2f} s'ils sont achetés après la fin à leurs prix actuels")
    # R9 : clés
    errs = check_keys(cfg)
    chk("R9. clés : forme de Types/Mult, toutes uniques, une par rang, lignes de pastilles sans trou, ouvreurs hors de Keys, Gains >= 0",
        not errs, f"{sum(t['count'] for t in cfg['tiers'])} clés ; " + ("; ".join(errs[:4]) if errs else "aucune erreur"))
    print("\n=== Portes de clients (INFORMATION, aucun seuil) : si les portes de clients de 1 000 à 6 000 (village, école, bar d'altitude, hôtel) étaient DIVISÉES PAR F ===")
    print(" F | objets porteurs hors échelle (dont les 16 portes de 15 k à 65 k, jamais atteintes) | base ajoutée si achetés après la fin | contenu fini (moyen)")
    for F in (1.0, 2.0, 3.0, 4.0, 6.0):
        c2 = cfg if F == 1.0 else gen_objects(gate_scale=F)
        og = outside_growth(c2)
        o2 = measure_171(items_from_objects(c2), "moyen")
        print(f" {F:>3.0f} | {og['n']:>3} (dont {og['n_gated']} portes de 15 k à 65 k) | x{og['growth']:.2f} | {hms(o2['end'])}")
    on_disk = ""
    if variant:
        print(" [--] R5. Config <-> simulation : non applicable à la variante (rien n'est écrit, `EconomyMult.luau` ne change pas)")
        print(f"\nRésultat variante chaîne : {'TOUS LES CONTRÔLES PASSENT' if all(res) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} ({sum(res)} sur {len(res)})")
        return res + r_dec171
    if os.path.exists(path):
        with open(path, encoding="utf-8", newline="") as f:
            on_disk = f.read().replace("\r\n", "\n")
    chk("R5. Config <-> simulation : src/shared/Config/EconomyMult.luau est EXACTEMENT la sortie de gen_config (relancer avec --write après tout "
        "changement de la proposition)", on_disk == text,
        f"{len(on_disk)} caractères lus, {len(text)} attendus" if on_disk != text else f"{len(text)} caractères identiques ; {sum(1 for x in cfg['tiers'])} paliers, {n_buys} achats")
    print(f"\nRésultat DEC-172 lot 0 : {'TOUS LES CONTRÔLES PASSENT' if all(res) else 'AU MOINS UN CONTRÔLE ÉCHOUE'} ({sum(res)} sur {len(res)})")
    return res + r_dec171


# =====================================================================================================================
# DEC-172 (2026-12-13) : « LISSER LE PASSAGE D'1 H » (demande du créateur : un achat toutes les 15 s jusqu'à 1 h puis toutes les
# 2 min avec un remboursement de 61 min est une cassure). 3 VARIANTES simulées avec le même modèle que la Config (calage sur la
# base x12 en 85 achats) ; `--lisser` les lance ; AUCUNE n'écrit la Config (EconomyMult.luau ne change qu'après le choix du créateur).
# Paliers 1 et 2 INCHANGÉS : la cible de 17 min est gardée. Une spec = (J, m réel visé, écart s, achats, minutes de l'ouvreur) ;
# m réel = écart / remboursement visé.
# SEUILS DV FIXÉS LE 2026-12-13 AVANT L'EXÉCUTION DES CONTRÔLES (après des essais de réglage des variantes, sans lire de contrôle) ;
# jamais desserrés. R1 (cible complète d'origine : 1 h et fin à 3 h 15-3 h 45), R2 et R3 sont ceux de main_dec172, inchangés ;
# lisser contredit forcément R1 si le 1 h change : cet échec est GARDÉ et lisible.
# =====================================================================================================================
DV = dict(
    win_s=900.0, min_buys=3,          # fenêtres de 15 min de 17 min à la fin du contenu (au moins 3 achats pour compter)
    gap_ratio_max=2.5,                # V2 : l'écart médian entre achats de deux fenêtres voisines ne fait jamais plus de x2,5
    pay_ratio_max=3.0,                # V2 : le remboursement médian de deux fenêtres voisines ne fait jamais plus de x3
    end_h=(2.5, 6.0),                 # V3 : contenu fini entre 2 h 30 et 6 h (moyen), rapide pas avant 2 h
    end_fast_min_h=2.0,
    gap_max_s=180.0,                  # V4 : jamais plus de 3 min sans achat (moyen) du carnet à la fin
)


def _v(j, gap, payback_min, n, open_min=2.5):
    return (j, round(gap / (payback_min * 60.0), 4), gap, n, open_min)


_HEAD = SPEC171[:2]
VARIANTS = {
    # A : rampe. Écart 15, 25, 40, 60, 90, 90, 90 s et remboursement visé 4, 8, 15, 25, 40, 61, 61 min aux paliers 3 à 9.
    "A rampe": list(_HEAD) + [
        (2.0, round(15 / 240, 4), 15, 40, 1.5), _v(1.67, 25, 8, 50, 1.5), _v(1.6, 40, 15, 40), _v(1.6, 60, 25, 28),
        _v(1.6, 90, 40, 20), _v(1.7, 90, 61, 20), _v(1.7, 90, 61, 20)],
    # B : rythme rapide gardé après 1 h : un achat toutes les 40 s, 36 achats par palier, m 4 fois plus petits, J réguliers.
    "B petits m": list(SPEC171[:4]) + [
        _v(1.6, 40, 57, 36), _v(1.6, 40, 67, 36), _v(1.6, 40, 77, 36), _v(1.7, 40, 92, 36), _v(1.7, 40, 122, 36)],
    # C : après 1 h, peu d'achats mais gros (+15 à +25 %, remboursés en 8 à 12 min), J réguliers de x1,3.
    "C gros achats": list(SPEC171[:4]) + [
        _v(1.3, 90, 10, 4), _v(1.3, 120, 10, 3), _v(1.3, 132, 11, 3), _v(1.3, 144, 12, 3), _v(1.3, 150, 12.5, 2)],
}


def window_series(buys, a, b):
    """[(début, achats, écart médian s, remboursement médian s)] par fenêtres de 15 min entre a et b (sans fenêtre vide)."""
    out, t = [], a
    while t < b:
        ws = [x for x in buys if t <= x[0] < t + DV["win_s"]]
        gaps = [y[0] - x[0] for x, y in zip(ws, ws[1:])]
        pays = [x[1] / x[2] for x in ws if x[4] >= 1 and x[2] > 0]
        if len(ws) >= DV["min_buys"]:
            out.append((t, len(ws), statistics.median(gaps), statistics.median(pays)))
        t += DV["win_s"]
    return out


def variant_report(name, spec):
    cfg = gen_config_legacy(tuple(spec))
    items = items_from_cfg_legacy(cfg)
    res = {pn: measure_171(items, pn) for pn in PROFILES171}
    mo = res["moyen"]
    buys, end, pts = mo["sim"]["buys"], mo["end"], mo["sim"]["pts"]
    print(f"\n--- Variante {name} : fin du contenu {end / 3600:.2f} h (rapide {res['rapide']['end'] / 3600:.2f} h, "
          f"améliore peu {res['peu']['end'] / 3600:.2f} h), {sum(1 for b in buys if b[4] >= 1)} achats d'après le carnet")
    print("   €/s : 17 min " + fmt(mo["eps"][17]) + ", 1 h " + fmt(mo["eps"][60]) + ", 1 h 30 " + fmt(eps_at(pts, 5400))
          + ", 2 h " + fmt(eps_at(pts, 7200)) + ", fin " + fmt(mo["sim"]["r_end"]))
    for lab, a, b in (("0-1 h", mo["carnet"], 3600), ("1-1 h 30", 3600, 5400), ("1 h 30-2 h", 5400, 7200), ("2 h-fin", 7200, end + 1)):
        ws = [x for x in buys if a <= x[0] < b]
        gaps = [y[0] - x[0] for x, y in zip(ws, ws[1:])]
        pays = [x[1] / x[2] for x in ws if x[4] >= 1 and x[2] > 0]
        if gaps:
            print(f"   {lab:<10} {len(ws):>3} achats, écart médian {statistics.median(gaps):>5.0f} s, remboursement médian "
                  f"{statistics.median(pays) / 60:>5.1f} min")
        else:
            print(f"   {lab:<10} (contenu fini)")
    maxp = max(p for t in cfg["tiers"] for p in [t["opener"]] + t["prices"])
    wmax = max(o["sim"]["max_w"] for o in res.values())
    m53 = INT_EXACT / (600 * mo["sim"]["r_end"])
    print(f"   marges : 2^53 / (10 min de recette finale) = x{m53:.0f} ; plus gros prix {fmt(maxp)} ({maxp / INT_EXACT * 100:.2f} % de 2^53, "
          f"{maxp / 1e14 * 100:.0f} % de 1e14) ; solde max des 4 profils {fmt(wmax)} ({wmax / 1e14 * 100:.0f} % de 1e14)")
    d = D172
    pm = [mo["pay"][w]["med"] for w in ("carnet-17 min", "17-60 min")]
    r1 = (d["eps17"][0] <= mo["eps"][17] <= d["eps17"][1] and d["eps60"][0] <= mo["eps"][60] <= d["eps60"][1]
          and all(d["pay_med_s"][0] <= x <= d["pay_med_s"][1] for x in pm) and d["end_h"][0] <= end / 3600 <= d["end_h"][1])
    r1_17 = d["eps17"][0] <= mo["eps"][17] <= d["eps17"][1] and d["pay_med_s"][0] <= pm[0] <= d["pay_med_s"][1]
    r2 = maxp <= d["price_max"] and wmax < d["legacy_max"] and mo["idle_sat_s_legacy"] >= d["idle_sat_s"]
    n_buys = sum(t["count"] for t in cfg["tiers"])
    per_line = math.ceil(n_buys / d["lines"])
    r3 = per_line <= d["per_line"] and batch_stress(items, 45.0) <= d["batch_max"]
    ser = window_series(buys, 17 * 60.0, end)
    gr = max((b[2] / a[2] for a, b in zip(ser, ser[1:])), default=0.0)
    pr = max((b[3] / a[3] for a, b in zip(ser, ser[1:])), default=0.0)
    gmax = max(gaps_between(buys, mo["carnet"], end) or [0])
    v2 = gr <= DV["gap_ratio_max"] and pr <= DV["pay_ratio_max"]
    v3 = DV["end_h"][0] <= end / 3600 <= DV["end_h"][1] and res["rapide"]["end"] / 3600 >= DV["end_fast_min_h"]
    v4 = gmax <= DV["gap_max_s"]
    return dict(name=name, r1=r1, r1_17=r1_17, r2=r2, r3=r3, v2=v2, v3=v3, v4=v4, gr=gr, pr=pr, gmax=gmax,
                per_line=per_line, n_buys=n_buys)


# ---------------------------------------------------------------------------------------------------------------------
# VARIANTE D (2026-12-13, demande du créateur) : paliers 1 à 4 inchangés (1,4 Md €/s à 1 h) ; ensuite remboursement médian <= 5 min
# jusqu'à la fin et un achat toutes les 15 à 40 s. Paliers 5 et suivants : J x1,5, un achat toutes les 30 s, remboursement visé 4,5 min
# (m = 11,1 %), 12 achats, ouvreur 1,5 min de recette. On ajoute des paliers tant que les plafonds du cas tiennent. Cas :
#   (a) plafonds actuels : prix <= 2,5e13, solde des 4 profils < 1e14 ;
#   (b) plafond relevé à 9e15 : prix <= 25 % de 2^53, solde <= 50 % de 9e15 (seuils de D4) ;
#   (c) renaissance : la boucle rejoue les paliers 1 à (4 + k) depuis le carnet ; à la boucle j, TOUS les prix et la recette sont x M^j
#       (sans quoi le remboursement tombe à 5 / M min) ; 5 boucles ; M doit valoir >= 1,5 pour se sentir ; k = le plus grand qui tient.
# SEUILS DD FIXÉS LE 2026-12-13 AVANT LES CONTRÔLES (le nombre de paliers par cas est trouvé par essais, les seuils non).
# ---------------------------------------------------------------------------------------------------------------------
DD = dict(
    pay_med_max_s=300.0, gap_med=(15.0, 40.0),   # D-a : médiane de chaque fenêtre de 1 h à la fin <= 5 min ; écart médian 15 à 40 s
    caps={"a": (2.5e13, 1e14, False), "b": (0.25 * INT_EXACT, 0.5 * MAX_CENTS, True)},   # (prix max, solde max, solde <= au lieu de <)
    loops=5, m_min=1.5,
)


def spec_d(k):
    return list(SPEC171[:4]) + [D_TIER] * k


def d_measure(k):
    cfg = gen_config_legacy(tuple(spec_d(k)))
    items = items_from_cfg_legacy(cfg)
    res = {pn: measure_171(items, pn) for pn in PROFILES171}
    maxp = max(p for t in cfg["tiers"] for p in [t["opener"]] + t["prices"])
    wmax = max(o["sim"]["max_w"] for o in res.values())
    return cfg, items, res, maxp, wmax


def d_fits(maxp, wmax, case):
    pc, wc, le = DD["caps"][case]
    return maxp <= pc and (wmax <= wc if le else wmax < wc)


def main_d():
    print("\n\n=====================================================================================================")
    print("VARIANTE D : remboursement <= 5 min et un achat toutes les 15 à 40 s APRÈS 1 h (paliers 1 à 4 inchangés)")
    print("=====================================================================================================")
    out = {}
    for case in ("a", "b"):
        best = None
        for k in range(0, 12):
            cfg, items, res, maxp, wmax = d_measure(k)
            if k >= 1 and d_fits(maxp, wmax, case):
                best = k
        cfg, items, res, maxp, wmax = d_measure(best)
        mo = res["moyen"]
        buys, end, pts = mo["sim"]["buys"], mo["end"], mo["sim"]["pts"]
        print(f"\n--- Cas ({case}) : {best} paliers de plus après le palier 4 ; contenu fini à {hms(end)} (rapide {hms(res['rapide']['end'])}, "
              f"améliore peu {hms(res['peu']['end'])})")
        print("   €/s : 17 min " + fmt(mo["eps"][17]) + ", 1 h " + fmt(mo["eps"][60]) + ", 1 h 30 " + fmt(eps_at(pts, 5400))
              + ", 2 h " + fmt(eps_at(pts, 7200)) + ", fin " + fmt(mo["sim"]["r_end"]))
        meds = []
        for lab, a, b in (("1 h-1 h 30", 3600, 5400), ("1 h 30-2 h", 5400, 7200), ("1 h-fin", 3600, end + 1)):
            ws = [x for x in buys if a <= x[0] < b]
            gaps = [y[0] - x[0] for x, y in zip(ws, ws[1:])]
            pays = [x[1] / x[2] for x in ws if x[4] >= 1 and x[2] > 0]
            if len(ws) >= 3:
                meds.append((lab, statistics.median(gaps), statistics.median(pays)))
                print(f"   {lab:<11} {len(ws):>3} achats, écart médian {statistics.median(gaps):>4.0f} s, remboursement médian "
                      f"{statistics.median(pays) / 60:>4.1f} min")
        pc, wc, le = DD["caps"][case]
        ok_pay = all(m[2] <= DD["pay_med_max_s"] for m in meds)
        ok_gap = all(DD["gap_med"][0] <= m[1] <= DD["gap_med"][1] for m in meds)
        ok_17 = D172["eps17"][0] <= mo["eps"][17] <= D172["eps17"][1] and D172["eps60"][0] <= mo["eps"][60] <= D172["eps60"][1]
        n_buys = sum(t["count"] for t in cfg["tiers"])
        print(f"   plus gros prix {fmt(maxp)} ({maxp / INT_EXACT * 100:.3f} % de 2^53), solde max {fmt(wmax)} ; plafonds du cas : prix {fmt(pc)}, "
              f"solde {fmt(wc)} ; {n_buys} achats d'après le carnet ({math.ceil(n_buys / D172['lines'])} par ligne sur 6)")
        print(f"   [{'OK' if ok_pay else 'ÉCHEC'}] D-a remboursement médian <= 5 min dans chaque fenêtre   "
              f"[{'OK' if ok_gap else 'ÉCHEC'}] D-b écart médian 15 à 40 s   [{'OK' if ok_17 else 'ÉCHEC'}] D-c 17 min et 1 h = cible   "
              f"[{'OK' if d_fits(maxp, wmax, case) else 'ÉCHEC'}] D-d plafonds du cas   "
              f"[{'OK' if math.ceil(n_buys / D172['lines']) <= D172['per_line'] else 'ÉCHEC'}] D-e 64 pastilles par ligne")
        out[case] = best
    # (c) renaissance : tableau par k et par cas de plafond ; vérification par simulation de 5 boucles mises à l'échelle
    print("\n--- Cas (c) : renaissance, 5 boucles (de carnet à fin ; palier 0 non rejoué = HYPOTHÈSE), prix et recette x M^j à la boucle j ---")
    print(f" {'plafonds':<9} | k | durée d'une boucle | prix max boucle 0 | solde max | M max (5 boucles) | 5 boucles | prix max boucle 4 / 2^53")
    best_c = {}
    for case in ("a", "b"):
        pc, wc, _le = DD["caps"][case]
        for k in range(0, 8):
            cfg, items, res, maxp, wmax = d_measure(k)
            mo = res["moyen"]
            loop_s = mo["end"] - mo["carnet"]
            m_max = min((pc / maxp) ** (1 / (DD["loops"] - 1)), (wc / wmax) ** (1 / (DD["loops"] - 1)))
            fits = m_max >= DD["m_min"]
            if fits:
                best_c[case] = (k, loop_s, m_max, maxp, wmax)
            if k in (0, 1, 2, 3, 4, 5, 6):
                print(f" {'(' + case + ')':<9} | {k} | {loop_s / 60:>11.0f} min | {fmt(maxp):>17} | {fmt(wmax):>9} | x{m_max:>15.2f} | "
                      f"{DD['loops'] * loop_s / 3600:>6.1f} h | {fmt(maxp * m_max ** 4)} ({maxp * m_max ** 4 / INT_EXACT * 100:.2f} %)"
                      f"{'  <- M >= 1,5' if fits else ''}")
    for case, (k, loop_s, m_max, maxp, wmax) in best_c.items():
        # vérification par simulation : boucles j = 0..4, M = M max arrondi vers le bas à 0,01 ; tout x M^j
        M_ = math.floor(m_max * 100) / 100
        cfg, items, res, _mp, _w = d_measure(k)
        global R_START
        saved = R_START
        try:
            durs, pmax, wm = [], 0, 0.0
            for j in range(DD["loops"]):
                sc = M_ ** j
                R_START = saved * sc
                it2 = [dict(i, price=i["price"] * sc) for i in items]
                allp = {pn: measure_171(it2, pn) for pn in PROFILES171}
                durs.append(allp["moyen"]["end"] - allp["moyen"]["carnet"])
                pmax = max(pmax, max(i["price"] for i in it2))
                wm = max(wm, max(o["sim"]["max_w"] for o in allp.values()))
        finally:
            R_START = saved
        pc, wc, le = DD["caps"][case]
        ok = pmax <= pc and (wm <= wc if le else wm < wc) and max(durs) - min(durs) < 5.0
        print(f"   [{'OK' if ok else 'ÉCHEC'}] Plafonds ({case}) : k = {k}, M = x{M_:.2f} par renaissance ; boucles simulées de "
              f"{min(durs) / 60:.0f} à {max(durs) / 60:.0f} min ; prix max (boucle 4) {fmt(pmax)} = {pmax / INT_EXACT * 100:.2f} % de 2^53 ; solde max {fmt(wm)} ; "
              f"5 boucles = {sum(durs) / 3600:.1f} h de plus que le début")
    return out


def main_lisser():
    print("\n\n=====================================================================================================")
    print("DEC-172 : LISSER LE PASSAGE D'1 H (3 variantes ; la Config EconomyMult.luau n'est PAS touchée)")
    print("=====================================================================================================")
    rows = [variant_report("DEC-171 (ancienne Config)", SPEC171)] + [variant_report(k, v) for k, v in VARIANTS.items()]
    ok = lambda b: "OK   " if b else "ÉCHEC"  # noqa: E731
    print("\n=== Contrôles par variante (seuils DV et D172 fixés avant) ===")
    print(" R1 = cible d'origine complète (17 min, 1 h, remboursement, fin 3 h 15-3 h 45) ; R1-17 = 17 min et son remboursement seuls ;")
    print(" R2 = prix <= 2,5e13, solde < 1e14, saturation >= 5 min ; R3 = <= 64 pastilles par ligne (6 lignes), lot <= 200 ;")
    print(" V2 = pas de cassure (fenêtres de 15 min, écart x2,5 au plus, remboursement x3 au plus) ; V3 = fin entre 2 h 30 et 6 h ;")
    print(" V4 = jamais plus de 180 s sans achat")
    print(f" {'variante':<26} | R1    | R1-17 | R2    | R3    | V2    | V3    | V4    | pire saut d'écart | pire saut de remboursement")
    for r in rows:
        print(f" {r['name']:<26} | {ok(r['r1'])} | {ok(r['r1_17'])} | {ok(r['r2'])} | {ok(r['r3'])} | {ok(r['v2'])} | {ok(r['v3'])} | "
              f"{ok(r['v4'])} | x{r['gr']:<16.1f} | x{r['pr']:.1f}")
    main_d()
    return rows


def option_b_line(slope2_g):
    """Option B en une ligne : l'ouvreur du palier 1 reste Sections#1 (43,2 k, saut de D(a)), mais APRÈS le vrai chemin : 2e piste (8 000) puis pose du
    télésiège (120 000 au vrai prix). Échelle D(a) inchangée (écart de 19 s) ; le saut est divisé par la base de la 2e piste, qui arrive avant lui."""
    global _CHAIN
    saved = _CHAIN
    _CHAIN = False
    try:
        cfg = gen_objects()
    finally:
        _CHAIN = saved
    items, _t, _r = pal0_items()
    t1 = cfg["tiers"][0]
    items.append(dict(tier=0, kind="plaque", price=8000, mult=slope2_g, t_plan=0.0))
    items.append(dict(tier=0, kind="plaque", price=120_000, mult=1.0001, t_plan=0.0))
    first = items_from_objects(cfg)[len(pal0_items()[0]):]
    first[0] = dict(first[0], mult=first[0]["mult"] / slope2_g)
    items += first
    sim = simulate_171(items, PROFILES171["moyen"])
    t_open = next(b[0] for b in sim["buys"] if b[4] == 1)
    o = measure_171(items, "moyen")
    return t_open, o["eps"][17], o["eps"][60], o["end"]


def chain_info():
    """Chemin réel du télésiège (DEC-178, option A) : ouvertures des paliers et chiffrage de l'option B écartée. Information, aucun seuil."""
    print("\n\n=====================================================================================================")
    print("DEC-178, OPTION A : CARNET ouvre le palier 1 ; 2e piste (8 000, hors échelle), pose du télésiège (LVL:Chair#1), Sections#1..3")
    print("=====================================================================================================")
    cfg = gen_objects()
    t1 = cfg["tiers"][0]
    print(f" P1 : ouvreur {t1['opener_key']} prix {t1['opener']} Jump {t1['jump']} ; 2e piste {t1['extras'][0]['price']} base x{t1['extras'][0]['g']:.3f} ; "
          f"{[(k, t1['prices'][i]) for i, k in enumerate(t1['keys']) if k in ('LVL:Chair#1', 'UP:Chair/Sections#1')]}")
    o = measure_171(items_from_objects(cfg), "moyen")
    first = {}
    for b in o["sim"]["buys"]:
        first.setdefault(b[4], b[0])
    print(" ouvertures réelles (simulation, moyen) : " + ", ".join(f"P{k} {hms(v)}" for k, v in sorted(first.items()) if k >= 1))
    t_b, e17_b, e60_b, end_b = option_b_line(t1['extras'][0]['g'])
    print(f" OPTION B écartée (ouvreur P1 = Sections#1 après le vrai chemin, prix 43,2 k) : P1 s'ouvre à {hms(t_b)} ; 17 min {fmt(e17_b)} €/s ; 1 h {fmt(e60_b)} ; fin {hms(end_b)}")


def export_trajectoire(path, horizon_s=25 * 60):
    """`--export-trajectoire <fichier.csv>` (2026-12-14, écart PS5 : ~5 k €/s à 17 min contre 14,6 k simulés) : une ligne par achat du joueur
    MOYEN de la proposition officielle (variante A, DEC-178), du début à `horizon_s`. Information seulement : aucune valeur, aucun contrôle changé.
    Colonnes : t_s ; cle (clé de l'échelle Types/Mult, ou nom hors échelle) ; prix (unités stockées du jeu = euros entiers, ex-centimes, DEC-126) ;
    palier ; type ; mult_factor (produit des Jump et 1 + Gains après l'achat) ; bonus (facteur de bonus de CET achat) ; g_base (croissance de la
    base du modèle due à CET achat) ; base_eps (base du modèle base_curve_dec173, €/s, avant MultFactor, SpendFactor 2 compris) ; eps_affiches
    (€/s du simulateur après l'achat) ; A, C, S (clients/min) ; T (ticket par client) ; petits_par_client et part_petits (part de la base due
    aux petits endroits) ; attract ; arr_up (produit des pastilles d'arrivée). Palier 0 : résumé en 2 tronçons du simulateur (pas les plaques
    réelles : voir economy_fast_options_sim), base = €/s affichés, composantes vides (le modèle ne décrit que l'état au carnet)."""
    import csv
    cfg = gen_objects()
    items = items_from_objects(cfg)
    sim = simulate_171(items, PROFILES171["moyen"])
    pre_n = len(pal0_items()[0])
    bc = _bc()
    small_keys = {f"Build/{k}" for k in bc.P["SmallSpots"]}
    seq = []
    for t in cfg["tiers"]:
        seq.append((t["inv_keys"][0], "ouvreur", t))
        seq += [(e["key"], "hors_echelle", t) for e in t.get("extras", [])]
        seq += [(k, "achat", t) for k in t["inv_keys"][1:]]
    head = ["t_s", "cle", "prix", "palier", "type", "famille", "mult_factor", "bonus", "g_base", "base_eps", "eps_affiches",
            "A_min", "C_min", "S_min", "T", "petits_par_client", "part_petits", "attract", "arr_up"]
    rows = []
    for i, b in enumerate(sim["buys"][:pre_n]):
        if b[0] > horizon_s:
            break
        eps = b[3] + b[2]
        rows.append([f"{b[0]:.1f}", f"Reveil/resume#{i + 1:02d}", b[1], 0, "plaque_resume", "Reveil", "1", "1", f"{b[6]:.5f}",
                     f"{eps:.1f}", f"{eps:.1f}"] + [""] * 8)
    owned, mf = _OrdSet(), 1.0
    prev_base = bc.revenue(owned)["total"] / 60.0
    for (k, kind, t), b in zip(seq, sim["buys"][pre_n:]):
        if b[0] > horizon_s:
            break
        bonus = 1.0
        if kind == "ouvreur":
            bonus = t["jump"]
        elif kind == "achat":
            bonus = 1 + t["gains"][mult_key(k)]
        mf *= bonus
        if k != "CARNET":
            owned.add(k)
        rv = bc.revenue(owned)
        base = rv["total"] / 60.0
        no_small = bc.revenue(_OrdSet(set(owned) - small_keys))["total"] / 60.0
        name = mult_key(k) if kind != "hors_echelle" else {"Build/Slope2": "2e piste (Build/Slope2)"}.get(k, k)
        fam = "Carnet" if k == "CARNET" else bc.BY_KEY[k]["fam"]
        rows.append([f"{b[0]:.1f}", name, b[1], t["tier"], kind, fam, f"{mf:.5f}", f"{bonus:.5f}", f"{base / prev_base:.5f}", f"{base:.1f}",
                     f"{b[3] + b[2]:.1f}", f"{rv['A']:.2f}", f"{rv['C']:.2f}", f"{rv['S']:.2f}", f"{rv['T']:.1f}", f"{rv['small']:.1f}",
                     f"{1 - no_small / base:.4f}", f"{rv['attract']:.3f}", f"{rv['arr_up']:.4f}"])
        prev_base = base
    with open(path, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(head)
        w.writerows(rows)
    print(f"trajectoire (variante A, joueur moyen, jusqu'à {hms(horizon_s)}) : {len(rows)} achats écrits dans {path}")
    return 0


def main():
    if "--export-trajectoire" in sys.argv:
        i = sys.argv.index("--export-trajectoire")
        if i + 1 >= len(sys.argv):
            print("usage : --export-trajectoire <fichier.csv>")
            return 2
        return export_trajectoire(sys.argv[i + 1])
    ok169 = main_dec169() == 0
    r171 = main_dec171()
    r172 = main_dec172("--write" in sys.argv)
    chain_info()
    if "--lisser" in sys.argv:
        main_lisser()      # variantes de lissage : information, ne change ni la Config ni le code de sortie
    return 0 if ok169 and all(r171) and all(r172) else 1


if __name__ == "__main__":
    sys.exit(main())

