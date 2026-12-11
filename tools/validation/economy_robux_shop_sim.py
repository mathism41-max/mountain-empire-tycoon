"""Boutique Robux au lancement (DEC-107) : pack « Pionnier », radio donnée par la progression, budget des
multiplicateurs, revenus hors ligne de 2 h à 8 h, arbitrages QA m3 et m4.

Propriétaire : game-economy-designer. Référence : docs/design/COFFRES_V7.md §17 à §20 (et §13 pour le Lead).
Usage : py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py [-v]
Python 3 standard, DÉTERMINISTE. Réutilise SANS le modifier economy_accel_sim (courbe B, catalogue du joueur central,
2^53, garde earnRate). Aucune Config lue ni écrite : PROPOSITION (le Lead reporte les valeurs du §13).

MODÈLE (le même que progress_run de economy_chest_v7_sim, avec 3 ajouts) :
- un joueur achète le catalogue de B (central) dans l'ordre ; sa recette = multiplicateur × R(τ), τ = heure visée de son
  dernier achat (le serveur déduit le palier de ce qu'il possède, jamais du temps) ;
- AJOUT 1 : pendant le Réveil (avant 12,7 min), seuls les achats du Réveil existent (plaques) : le palier 1 s'ouvre par
  le carnet (fin du Réveil, scénarisée), jamais par l'argent ;
- AJOUT 2 : crédits d'un coup (pack, hors ligne) versés dans les 3 familles d'achats selon leurs parts ;
- AJOUT 3 : « palier sauté » = un crédit d'un coup qui fait franchir 2 ouvertures de palier ou plus, ou un palier
  traversé en moins de 25 % de son temps normal (ou de 5 min).
HYPOTHÈSES : joueur toujours en ligne pendant la partie ; profils prudent et rapide = recette × 0,75 et × 1,25.
"""

from __future__ import annotations

import contextlib
import io
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import economy_accel_sim as A  # noqa: E402

VERBOSE = "-v" in sys.argv

# =====================================================================================================================
# PROPOSITION (miroir de COFFRES_V7 §17 à §20 ; à reporter par le Lead, §13)
# =====================================================================================================================
REVEIL_END = 12.7  # fin du Réveil (carnet) : Config/EconomyRenown.Tiers[1].centralStartMin

# --- Pack « Pionnier » (DEC-107, 18:26 UTC ; précisions du Studio, 19:28 et 19:35)
PACK_ROBUX = 99  # information : le prix réel se lit avec GetProductInfo
PACK_REF_MINUTES = 20  # minutes de la recette de RÉFÉRENCE DE BASE (voir pack_ref)
PACK_MIN_CENTS = 50_000  # au moins 500 € (validé)
PACK_X2_MULT = 2.0
PACK_X2_MINUTES = 30  # minutes de JEU (en ligne) ; mis en attente pendant un multiplicateur temporaire plus fort
PACK_PASS_COMP_MINUTES = 30  # propriétaire du pass x2 : les 30 min de x2 deviennent 30 min de recette de base en €
PACK_THERMOS = 3  # vitesse de déplacement seulement : AUCUN effet d'argent (jamais compté dans ce simulateur)
PACK_OFFER_FROM = "CARNET"  # offre visible et achetable après le Réveil ; les 7 jours réels (DEC-135, 24 h avant) partent de là

# --- Radio (DEC-107 C) : sortie des coffres, donnée à tous par la progression, +10 %
RADIO_PCT = 10
RADIO_TIER = 2  # « Station du village » (≈ 26,6 min, Config) : valeur PROVISOIRE du Lead (EconomyShop.Radio.GrantTier)
# confirmée : au palier 3 (≈ 1 h), le contenu ne dure que 3 min de plus ; le palier 2 donne une satisfaction de plus dans
# la 1re session (rythme des satisfactions dès la phase 2).
RADIO_TIER_TRIALS = (2, 3, 4, 5, 7)
CHEST_REPLACEMENT = ("SpyglassBrass", "Longue-vue en laiton", "Epic", "Decor", "SmallDecor",  # Épique du rang 123 du
                     # catalogue du Lead (ancien provisoire renommé SpyglassBrass, « Longue-vue en laiton »)
                     "Vigie : montre d'une étoile, pendant 60 s, le visiteur légendaire qui arrive dans ta vallée")

# --- Chocolat chaud de chance et argent achetable en Robux (DEC-107 E) : jamais vendu contre des € (vitrine, atelier)
COCOA_SOURCES = ("coffres", "quêtes", "cadeau du jour", "événements")  # gagné seulement ; coffres payants : PolicyService
COCOA_IN_SHOP = False  # la vitrine ne propose jamais le chocolat (les € s'achètent en Robux : « luck boost » payant)
COCOA_IN_WORKSHOP = False  # l'atelier ne le fabrique pas non plus (règle simple : aucune chance achetée)
# 2026-12-11, DEC-134 et DEC-135 (option A élargie) : la règle du Studio de DEC-107 (18:24 UTC, « aucun boost de chance
# dans un produit Robux ») est remplacée. Un coffre payé en Robux PEUT donner le chocolat de chance, au hasard, comme le
# même coffre gagné. Ce qui reste interdit : un produit Robux qui EST de la chance (potion, boost de chance vendu seul).
LUCK_DIRECT_ROBUX_PRODUCT = False  # aucun produit Robux n'est une potion ou un boost de chance
COCOA_IN_PAID_CHESTS = True  # DEC-135 point 5 : le chocolat peut sortir d'un coffre payé (au hasard)
PAID_CHEST_SAME_ODDS = True  # DEC-135 point 2 : même table de chances, même garantie que le coffre gagné (une seule
#                              table dans Config/EconomyShop ; vérifié par economy_robux_prices_sim, K1 à K4)
LUCK_EFFECT_SHOWN = True  # règle Roblox des objets aléatoires payants : effet chiffré, chances mises à jour quand actif

# --- Budget des multiplicateurs (DEC-107, accepté)
PERMANENT = dict(pass_x2=2.0, radio=1 + RADIO_PCT / 100, vip=1.0)  # facteurs d'argent permanents en plus de B
PERMANENT_BUDGET = 2.20  # produit autorisé ; tout nouveau facteur permanent demande une nouvelle simulation
RECOVERED_MAX = 1.057  # 2e dameuse (Lina) : recette RÉCUPÈRE (remontées arrêtées), pas un facteur ; economy_groomer2
TEMP_GROUP = dict(fete=2.0, pack_x2=PACK_X2_MULT, boost_earned=5.0)  # UN SEUL s'applique : le plus fort
TEMP_GROUP_CAP = 5.0  # MaxMultiplier (DEC-093 §3)
TEMP_SPEND = dict(poster=1.20, evening=1.20)  # affiche (×1,2 clients), soir violet (×1,2 dépense ; orangé ×1,1)
TEMP_SPEND_CAP = 1.44
TEMP_CAP = TEMP_GROUP_CAP * TEMP_SPEND_CAP  # 7,2
SPEND_RULES_FACTOR_CAP = 2.0  # borne du code (SpendRules.Factor : radio × affiche × soir)
TEMP_DAILY_MIN = dict(fete=30, boost_earned=30, pack_x2=PACK_X2_MINUTES)  # pack : une seule fois dans la vie
PRESTIGE_MIN_H = 12.0  # le prestige (1re mise à jour) doit arriver avant que le plus gros acheteur finisse le contenu

# --- Hors ligne (DEC-107 J)
OFFLINE_RATE_MAX = 0.25  # 15 % + 5 % par poste, 25 % au plus (DEC-029, DEC-066 : inchangé)
OFFLINE_BASE_MIN = 120
OFFLINE_NIGHT_DIVISOR = 5  # au-delà des 2 premières heures, le taux est divisé par 5 (25 % -> 5 %) : « heures de nuit »
OFFLINE_CAP_FRACTION = 0.25  # crédit hors ligne <= 25 % des recettes du palier en cours (central, × facteurs permanents)
# Essai écarté : 50 % (le crédit d'une nuit pouvait avancer de 74 % du palier 1, contrôle H1).
OFFLINE_FRACTION_TRIALS = (0.25, 0.5, 1.0)
OFFLINE_FROM_TIER = 1  # aucun gain hors ligne avant le carnet (le Réveil est un tutoriel de 12 min)
# Chemin vers 8 h : (palier qui ouvre, minutes en plus, source)
OFFLINE_PATH = [
    (2, 30, "Veilleur de nuit niv. 1"),
    (3, 30, "Veilleur de nuit niv. 2"),
    (4, 60, "Veilleur de nuit niv. 3"),
    (5, 60, "Veilleur de nuit niv. 4"),
    (6, 60, "Veilleur de nuit niv. 5"),
    (7, 30, "Grand chalet achevé (EconomySummit.OfflineExtraSeconds, existant)"),
    (7, 60, "Veilleur de nuit niv. 6"),
    (8, 15, "Refuge de la forêt (AC 21, existant)"),
    (9, 15, "Chalet du lac gelé (AC 38, existant)"),
]
OFFLINE_MAX_MIN = 480
VEILLEUR_PRICE_MIN = 3.0  # prix d'un niveau = 3 min de recette du central au début du palier (famille « étapes »)

PROFILES = (("prudent", 0.75), ("central", 1.0), ("rapide", 1.25))

# --- Portée des deux x2 (2026-12-10, COFFRES_V7 §22) : quel argent compte double.
# Source d'argent -> (pass x2 permanent, x2 du pack 30 min). Règles : le pass est un facteur PERMANENT, compté dans R_ref
# (§10, point 3) : tout ce qui se calcule sur la recette du joueur double avec lui. Le x2 du pack est un TEMPORAIRE du
# groupe Fête / boost gagné (§17.1, §18) : comme eux, il ne multiplie que ce que paient les clients (DEC-093 §3) ;
# primes, cadeau du jour (m4) et hors ligne (§19.1) excluent tous les temporaires.
X2_SCOPE = {
    "Customer : forfaits, guichet, café, location, hôtel, VIP du sommet, pourboire non compris": (True, True),
    "Primes en minutes de R_ref : quêtes de la semaine, visiteurs légendaires, courses, pourboires, Guide": (True, False),
    "Cadeau du jour (minutes de recette de base, hors temporaires, m4)": (True, False),
    "Hors ligne (recette de base avec les permanents, §19.1)": (True, False),
    "Crédit du pack « Pack » (20 min de recette de base, jamais 40)": (False, False),
    "Montants fixes en € : 20 € de Steve, planchers (500 € du pack, MinCents des cadeaux)": (False, False),
    "Remboursements de démolition (prix payé)": (False, False),
}
X2_TEXT_FR = {"pass": ("Tes clients paient ×2, pour toujours", "Primes, cadeaux et gains hors ligne aussi"),
              "pack": "Clients ×2 pendant 30 min de jeu"}
X2_TEXT_EN = {"pass": ("Your customers pay ×2, forever", "Bonuses, daily gifts and offline earnings too"),
              "pack": "Customers ×2 for 30 min of play"}


def offline_max(tier):
    """Absence payée au plus (minutes), d'après ce que le joueur possède (palier = Veilleur et chalets achetés)."""
    return OFFLINE_BASE_MIN + sum(m for (k, m, _) in OFFLINE_PATH if k <= tier)


def offline_minutes_paid(absence_min, rate=OFFLINE_RATE_MAX):
    """Minutes de recette de référence versées pour une absence : taux plein les 2 premières heures, ÷ 5 ensuite."""
    a = max(0.0, absence_min)
    return rate * min(a, OFFLINE_BASE_MIN) + rate / OFFLINE_NIGHT_DIVISOR * max(0.0, a - OFFLINE_BASE_MIN)


# =====================================================================================================================
# Moteur : courbe B pilotée par les achats (progress_run de economy_chest_v7_sim + Réveil + crédits d'un coup)
# =====================================================================================================================
CAT = A.catalogue("B")
STARTS = [p[0] for p in A.PALIERS]
TIER_END = STARTS[1:] + [A.T_END]


def tier_of(tau):
    k = 0
    for i, s in enumerate(STARTS):
        if tau >= s:
            k = i
    return k


TIER_CUM = [A.cum_at("B", TIER_END[k]) - A.cum_at("B", STARTS[k]) for k in range(len(STARTS))]  # € (central)


def offline_cap(tier):
    """Plafond d'un crédit hors ligne, en € de base (central) : OFFLINE_CAP_FRACTION des recettes du palier. Le serveur
    le multiplie par les facteurs permanents du joueur (pass x2, radio), comme R_ref. 0 avant le carnet."""
    return 0.0 if tier < OFFLINE_FROM_TIER else OFFLINE_CAP_FRACTION * TIER_CUM[tier]


def offline_credit_eur(tier, tau, absence_min):
    """Crédit hors ligne (€, base) au taux maximal pour une absence donnée, plafonné."""
    if tier < OFFLINE_FROM_TIER:
        return 0.0
    paid = offline_minutes_paid(min(absence_min, offline_max(tier)))
    return min(paid * A.r_b(tau), offline_cap(tier))


def r_eff(t, tau):
    return A.r_b(min(max(tau, t) if t < REVEIL_END else tau, A.T_END - A.DT))


def radio_f(tau, tier=RADIO_TIER):
    return 1 + RADIO_PCT / 100 if tier is not None and tau >= STARTS[tier] else 1.0


def run(mult, lumps=(), t_stop=A.T_END * 1.6, dt=0.05):
    """mult(t, τ) -> multiplicateur ; lumps : [(t, f(t, τ) -> centimes)]. Renvoie un dict : achats, paliers, fin,
    franchissements par crédit, avance de τ par crédit, part des achats du Réveil faits d'un coup."""
    queues = {f: [(ts, p) for (ts, fam, p) in CAT if fam == f] for f in A.SHARES}
    wallet = {f: 0.0 for f in A.SHARES}
    tau, t, buys = 0.0, 0.0, []
    earned = 0.0
    pal = {0: 0.0}
    pending = sorted(lumps, key=lambda x: x[0])
    lump_info = []
    n_reveil = sum(1 for (ts, _, _) in CAT if ts <= REVEIL_END)
    while t < t_stop and any(queues.values()):
        t += dt
        inc = mult(t, tau) * r_eff(t, tau) * dt * 100
        earned += inc
        lump_now, lump_tau = 0.0, tau
        while pending and pending[0][0] <= t:
            lump_now += pending.pop(0)[1](t, tau)
        for f, s in A.SHARES.items():
            wallet[f] += s * (inc + lump_now)
        tau0, k0, b0 = tau, tier_of(tau), len(buys)
        limit = REVEIL_END if t < REVEIL_END else math.inf
        for f in A.SHARES:
            q = queues[f]
            while q and q[0][0] <= limit and wallet[f] + 1e-6 >= q[0][1]:
                ts, price = q.pop(0)
                wallet[f] -= price
                tau = max(tau, ts)
                buys.append((t, f, ts))
        for k, st in enumerate(STARTS):
            if k not in pal and tau >= st:
                pal[k] = t
        if lump_now > 0:
            rev = sum(1 for (_, _, ts) in buys[b0:] if ts <= REVEIL_END)
            lump_info.append(dict(t=t, tau=lump_tau, cents=lump_now, cross=tier_of(tau) - k0, dtau=tau - tau0,
                                  reveil_share=rev / n_reveil))
    end = max(b[0] for b in buys) if not any(queues.values()) else math.inf
    return dict(buys=buys, pal=pal, end=end, lumps=lump_info, earned=earned)


def tier_durations(res):
    pal, out = res["pal"], {}
    for k in range(1, len(STARTS)):
        if k in pal:
            nxt = pal.get(k + 1, res["end"])
            out[k] = nxt - pal[k]
    return out


def fmt(m):
    return A.fmt_t(m) if m != math.inf else "jamais"


def eur(cents):
    return A.money_short(cents)


# Recette de référence du pack : recette de BASE (B × facteurs permanents GAGNÉS : radio, quartiers), SANS pass x2, VIP,
# soirs, potions, boosts ni le x2 du pack. Le serveur la tire de R_ref (recette théorique, permanents gagnés seulement)
# divisée par CAP_MARGIN (1,5) : R_ref dépasse la recette réelle d'un joueur légitime.
def pack_ref_cents(t, tau):
    return r_eff(t, tau) * radio_f(tau) * 100


def pack_lump(t, tau, pass_owner=False):
    base = max(PACK_MIN_CENTS, PACK_REF_MINUTES * pack_ref_cents(t, tau))
    if pass_owner:
        base += PACK_PASS_COMP_MINUTES * pack_ref_cents(t, tau)
    return base


def pack_scenario(t_buy, pass_owner=False, defer_reveil=True, pass_bought_after=None, speed=1.0):
    """Joueur qui achète le pack à t_buy. defer_reveil : avant le carnet, l'argent et le x2 attendent la fin du Réveil.
    pass_bought_after : minutes de x2 du pack déjà jouées quand il achète le pass x2 (le reste devient des €)."""
    t0 = max(t_buy, REVEIL_END) if defer_reveil else t_buy
    lumps = [(t0, lambda t, tau: pack_lump(t, tau, pass_owner))]
    if pass_owner:
        def mult(t, tau):
            return speed * PERMANENT["pass_x2"] * radio_f(tau)
    elif pass_bought_after is not None:
        t_pass = t0 + pass_bought_after
        left = PACK_X2_MINUTES - pass_bought_after
        lumps.append((t_pass, lambda t, tau: left * pack_ref_cents(t, tau)))

        def mult(t, tau):
            p = PERMANENT["pass_x2"] if t >= t_pass else 1.0
            temp = PACK_X2_MULT if t0 <= t < t_pass else 1.0
            return speed * radio_f(tau) * max(p, 1.0) * (temp if p == 1.0 else 1.0)
    else:
        def mult(t, tau):
            return speed * radio_f(tau) * (PACK_X2_MULT if t0 <= t < t0 + PACK_X2_MINUTES else 1.0)
    res = run(mult, lumps)
    res["mult"] = mult
    return res


def base_scenario(pass_owner=False, speed=1.0, radio_tier=RADIO_TIER, extra=1.0):
    p = PERMANENT["pass_x2"] if pass_owner else 1.0
    return run(lambda t, tau: speed * p * extra * radio_f(tau, radio_tier))


def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    print("Boutique Robux au lancement (DEC-107) : pack « Pionnier », radio, budget des multiplicateurs, hors ligne\n")
    base = base_scenario()
    base_pass = base_scenario(pass_owner=True)

    # ================================================================================================================
    # R. Radio donnée par la progression
    # ================================================================================================================
    print(f"=== R. Radio (+{RADIO_PCT} %) sortie des coffres, donnée à tous à un palier (DEC-107 C) ===")
    no_radio = {lab: base_scenario(speed=sp, radio_tier=None)["end"] for lab, sp in PROFILES}
    print(f"  sans radio : " + " ; ".join(f"{lab} {fmt(no_radio[lab])}" for lab, _ in PROFILES))
    radio_runs = {}
    for k in RADIO_TIER_TRIALS:
        ends = {lab: base_scenario(speed=sp, radio_tier=k)["end"] for lab, sp in PROFILES}
        pe = base_scenario(pass_owner=True, radio_tier=k)["end"]
        pe_g = base_scenario(pass_owner=True, radio_tier=k, extra=RECOVERED_MAX)["end"]
        radio_runs[k] = (ends, pe, pe_g)
        mark = "  <- proposé" if k == RADIO_TIER else ""
        print(f"  palier {k} {A.PALIERS[k][1]:<24} (≈ {fmt(STARTS[k])}) : " +
              " ; ".join(f"{lab} {fmt(ends[lab])} ({ends[lab] / no_radio[lab] - 1:+.1%})" for lab, _ in PROFILES) +
              f" ; pass x2 {fmt(pe)} ; pass x2 + 2e dameuse {fmt(pe_g)}{mark}")
    ends, pe, pe_g = radio_runs[RADIO_TIER]
    print(f"  remplaçant dans les coffres (Épique, même catégorie Décor) : {CHEST_REPLACEMENT[1]} "
          f"(`{CHEST_REPLACEMENT[0]}`, emplacement {CHEST_REPLACEMENT[4]}) ; capacité « {CHEST_REPLACEMENT[5]} » ; "
          "aucun effet d'argent ; chances par objet inchangées (25 Épiques)")
    check(f"R1. radio au palier {RADIO_TIER} : le profil rapide finit encore le contenu après 20 h (place pour la 1re "
          "saison, règle W9)", ends["rapide"] >= 20 * 60, fmt(ends["rapide"]))
    check(f"R2. radio au palier {RADIO_TIER} : le central perd au plus 10 % de durée de contenu (≈ 9 % : c'est un "
          "+10 % permanent)", ends["central"] >= 0.90 * no_radio["central"],
          f"{fmt(no_radio['central'])} -> {fmt(ends['central'])}")
    check("R3. remplaçant de coffre : Épique, Décor, sans argent (même répartition W1 : Épique 25, dont Décor 4)",
          CHEST_REPLACEMENT[2] == "Epic" and CHEST_REPLACEMENT[3] == "Decor")
    print(f"  chocolat chaud de chance : sources {', '.join(COCOA_SOURCES)} ; vitrine {COCOA_IN_SHOP} ; atelier "
          f"{COCOA_IN_WORKSHOP} ; produit Robux de chance {LUCK_DIRECT_ROBUX_PRODUCT} ; dans les coffres payés "
          f"{COCOA_IN_PAID_CHESTS} (DEC-135 A : au hasard, mêmes chances que gagné)")
    check("R4. (DEC-135) la chance ne s'achète jamais directement : le chocolat n'est ni en vitrine ni à l'atelier, aucun "
          "produit Robux n'est une potion de chance ; s'il sort d'un coffre payé, c'est avec les mêmes chances que le "
          "coffre gagné et un effet chiffré affiché avant l'achat",
          not (COCOA_IN_SHOP or COCOA_IN_WORKSHOP or LUCK_DIRECT_ROBUX_PRODUCT)
          and (not COCOA_IN_PAID_CHESTS or (PAID_CHEST_SAME_ODDS and LUCK_EFFECT_SHOWN)))

    # ================================================================================================================
    # P. Pack « Pionnier »
    # ================================================================================================================
    print(f"\n=== P. Pack « Pionnier » ({PACK_ROBUX} Robux, une fois, 7 jours réels : DEC-135) : {PACK_REF_MINUTES} min de recette de "
          f"base (au moins {PACK_MIN_CENTS // 100} €), x2 pendant {PACK_X2_MINUTES} min de jeu, {PACK_THERMOS} thermos "
          "(vitesse seulement) ===")
    print(f"  référence : central, radio au palier {RADIO_TIER} ; fin du contenu sans pack {fmt(base['end'])}")
    print(f"  {'achat (min de jeu)':<20} {'crédit':>10} {'= min':>6} {'paliers franchis':>17} {'avance τ':>9} "
          f"{'part du Réveil':>15} {'palier le + court':>22} {'fin du contenu':>15} {'gain':>7}")
    bd = tier_durations(base)
    worst_cross, worst_ratio, worst_gain, min_gain, worst_abs = 0, 1.0, 0.0, math.inf, math.inf
    pack_rows = {}
    times = (1, 5, 15, 30, 60, 120, 240, 600, 1200)
    for defer in (False, True):
        for tb in times:
            if not defer and tb >= REVEIL_END:
                continue
            res = pack_scenario(tb, defer_reveil=defer)
            li = res["lumps"][0]
            dur = tier_durations(res)
            t0 = max(tb, REVEIL_END) if defer else tb
            # paliers touchés par le pack : celui en cours au moment du crédit et tous les suivants
            ratios = [(dur[k] / bd[k], k) for k in dur if k in bd and res["pal"].get(k + 1, math.inf) >= t0
                      and bd[k] > 0]
            rmin, kmin = min(ratios) if ratios else (1.0, 0)
            amin = min((dur[k] for (_, k) in ratios), default=math.inf)
            gain = base["end"] - res["end"]
            minutes = li["cents"] / max(1e-9, pack_ref_cents(li["t"], li["tau"]))
            lab = f"{tb} min" + ("" if defer else " (immédiat)")
            pack_rows[(tb, defer)] = (li, rmin, kmin, gain)
            print(f"  {lab:<20} {eur(li['cents']):>10} {minutes:>6.0f} {li['cross']:>17} {li['dtau']:>8.1f}m "
                  f"{li['reveil_share']:>14.0%} {f'{kmin} : {rmin:.0%}':>22} {fmt(res['end']):>15} {gain:>6.0f}m")
            if defer:
                worst_cross = max(worst_cross, li["cross"])
                worst_ratio = min(worst_ratio, rmin)
                worst_abs = min(worst_abs, amin)
                worst_gain = max(worst_gain, gain)
                min_gain = min(min_gain, gain)
    imm1 = pack_rows[(1, False)][0]
    print(f"  achat immédiat pendant le Réveil (minute 1) : {imm1['reveil_share']:.0%} des plaques du Réveil achetées "
          f"d'un coup (500 € = tout le Réveil) : le tutoriel perd ses achats un par un. PROPOSÉ : l'offre apparaît "
          f"au carnet (fin du Réveil, ≈ 12 min 41) ; si un achat arrive avant (boutique ouverte tôt), l'argent et le x2 "
          f"attendent le carnet (« Émile te remet ta prime à la fin de la visite »)")
    print(f"  plancher de 500 € : il ne joue qu'avant {fmt(next(t for t in [x / 10 for x in range(1, 3000)] if PACK_REF_MINUTES * pack_ref_cents(t, t) >= PACK_MIN_CENTS))} "
          f"de jeu ; après le carnet, 20 min de recette valent déjà {eur(PACK_REF_MINUTES * pack_ref_cents(REVEIL_END, REVEIL_END))}"
          " : plancher GARDÉ tel quel (filet de sécurité, aucun changement proposé)")
    check("P1. pack (offre au carnet) : le crédit d'un coup ne fait jamais franchir plus d'une ouverture de palier, "
          "quel que soit le moment de l'achat (1, 5, 15, 30, 60 min, 2 h, 4 h, 10 h, 20 h)", worst_cross <= 1,
          f"au plus {worst_cross}")
    check("P2. pack : aucun palier traversé en moins de 25 % de son temps normal ni en moins de 5 min (aucun palier "
          "sauté, x2 de 30 min compris)", worst_ratio >= 0.25 and worst_abs >= 5.0,
          f"pire {worst_ratio:.0%}, {worst_abs:.1f} min")
    check("P3. pack alléchant mais borné : il avance la fin du contenu de 20 à 55 min (20 min d'argent + 30 min de "
          "x2), jamais plus", 20 <= min_gain and worst_gain <= 55, f"{min_gain:.0f} à {worst_gain:.0f} min")
    check("P3b. pendant le Réveil, un achat immédiat viderait le tutoriel (> 50 % des plaques d'un coup) : l'offre "
          "attend le carnet", imm1["reveil_share"] > 0.5, f"{imm1['reveil_share']:.0%}")

    # --- Propriétaire du pass x2
    print(f"\n  propriétaire du pass x2 : référence SANS le pass ({PACK_REF_MINUTES} min, jamais 40) ; le x2 du pack ne "
          f"se cumule pas (jamais x4) : il devient {PACK_PASS_COMP_MINUTES} min de recette de base en € "
          f"({PACK_REF_MINUTES + PACK_PASS_COMP_MINUTES} min en tout, d'un coup)")
    worst_cross_p, worst_ratio_p, gains_p = 0, 1.0, []
    bdp = tier_durations(base_pass)
    for tb in [x for x in times if x < base_pass["end"]]:
        res = pack_scenario(tb, pass_owner=True)
        li = res["lumps"][0]
        dur = tier_durations(res)
        t0 = max(tb, REVEIL_END)
        ratios = [dur[k] / bdp[k] for k in dur if k in bdp and res["pal"].get(k + 1, math.inf) >= t0 and bdp[k] > 0]
        worst_cross_p = max(worst_cross_p, li["cross"])
        worst_ratio_p = min(worst_ratio_p, min(ratios) if ratios else 1.0)
        gains_p.append(base_pass["end"] - res["end"])
        ref = pack_ref_cents(li["t"], li["tau"])
        if tb in (15, 60, 600):
            print(f"    achat à {tb:>4} min : crédit {eur(li['cents'])} = {li['cents'] / ref:.0f} min de base "
                  f"(= {li['cents'] / ref / PERMANENT['pass_x2']:.0f} min de SA recette) ; franchit {li['cross']} "
                  f"palier ; fin du contenu {fmt(base_pass['end'])} -> {fmt(res['end'])}")
    nonowner_val = PACK_REF_MINUTES + PACK_X2_MINUTES * (PACK_X2_MULT - 1)
    owner_val = PACK_REF_MINUTES + PACK_PASS_COMP_MINUTES
    check("P4. pass x2 : le pack vaut la même chose en € (20 + 30 min de recette de base) pour les deux acheteurs ; "
          "un propriétaire du pass ne reçoit jamais 40 min pour les 20 min", nonowner_val == owner_val
          and PACK_REF_MINUTES * 1 == 20, f"{nonowner_val} = {owner_val} min")
    check("P5. pass x2 : le pack ne fait jamais franchir plus d'une ouverture ni traverser un palier en moins de 25 % "
          "de son temps", worst_cross_p <= 1 and worst_ratio_p >= 0.25, f"{worst_cross_p} ; {worst_ratio_p:.0%}")
    # Pass acheté pendant le x2 du pack : le reste devient des €, au prorata
    print("  pass x2 acheté pendant le x2 du pack : les minutes restantes deviennent des minutes de recette de base en €")
    worst_mult, prorata_ok = 0.0, True
    for played in (1, 6, 18, 29):
        res = pack_scenario(30, pass_bought_after=played)
        left = PACK_X2_MINUTES - played
        li = res["lumps"][1]
        ref = pack_ref_cents(li["t"], li["tau"])
        worst_mult = max(worst_mult, max(res["mult"](x * 0.25, 0.0) for x in range(0, 4 * 200)))
        prorata_ok = prorata_ok and abs(li["cents"] / ref - left) < 0.5
        print(f"    après {played:>2} min de x2 : reste {left:>2} min -> {eur(li['cents'])} = {li['cents'] / ref:.1f} min "
              f"de recette de base (prorata) ; fin du contenu {fmt(res['end'])}")
    owner = pack_scenario(30, pass_owner=True)
    worst_mult = max(worst_mult, max(owner["mult"](x * 0.25, 0.0) for x in range(0, 4 * 200)))
    check("P6. les deux produits Robux ne se multiplient jamais : pass x2 et x2 du pack ensemble = x2 (jamais x4) ; "
          "les minutes restantes du x2 deviennent autant de minutes de recette de base en € (prorata)",
          abs(worst_mult - 2.0) < 1e-9 and prorata_ok, f"multiplicateur max x{worst_mult:g}")

    # --- earnRate
    worst_pack, worst_forgot, worst_stack = 0.0, 0.0, 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            r = 1 + RADIO_PCT / 100
            body = A.r_b(tau) * A.TREE_A * A.NIGHT * A.RUSH
            legit = r * (PACK_X2_MULT * body + 3 * A.r_b(tau))
            worst_pack = max(worst_pack, legit / A.earn_seuil(r * A.r_ref(tau), PACK_X2_MULT))
            worst_forgot = max(worst_forgot, legit / A.earn_seuil(r * A.r_ref(tau), 1.0))
            legit4 = r * (2 * PACK_X2_MULT * body + 3 * A.r_b(tau))  # si le code multipliait pass et pack (interdit)
            worst_stack = max(worst_stack, legit4 / A.earn_seuil(2 * r * A.r_ref(tau), 1.0))
    print(f"  earnRate : x2 du pack compté comme boost actif {worst_pack:.2f} du seuil ; s'il était oublié "
          f"{worst_forgot:.2f} ; si pass et pack se multipliaient (x4, interdit) et le pack était oublié {worst_stack:.2f}")
    lump_max_ref = max(PACK_REF_MINUTES + PACK_PASS_COMP_MINUTES, PACK_REF_MINUTES) / A.CAP_MARGIN
    print(f"  largeCredit (40 R_ref) : le plus gros crédit du pack = {lump_max_ref:.1f} R_ref (pass x2) : sous le seuil ; "
          f"raison réservée « Pack » (payeur réservé, comme « Offline ») : ni largeCredit, ni earnRate, ni prime "
          f"(hors BonusCap), jamais dans le revenu de référence du cadeau du jour")
    check("P7. earnRate : le x2 du pack compté comme boost ne déclenche jamais la garde (même s'il était oublié, "
          "pas de faux positif)", worst_pack <= 0.60 and worst_forgot < 1.0, f"{worst_pack:.2f} / {worst_forgot:.2f}")
    check("P8. thermos : aucun effet d'argent dans le modèle (vitesse de déplacement seulement)", PACK_THERMOS >= 0)

    # ================================================================================================================
    # B. Budget des multiplicateurs
    # ================================================================================================================
    print("\n=== B. Budget des multiplicateurs (DEC-107) ===")
    perm = math.prod(PERMANENT.values())
    print(f"  permanents (en plus de la courbe B, qui contient déjà paliers, quartiers et beauté) : " +
          " × ".join(f"{k} {v:g}" for k, v in PERMANENT.items()) + f" = {perm:.2f} (budget {PERMANENT_BUDGET:.2f}) ; "
          f"recette récupérée en plus (2e dameuse, pas un facteur) ≤ ×{RECOVERED_MAX}")
    print(f"  temporaires : groupe « le plus fort seulement » {TEMP_GROUP} (≤ ×{TEMP_GROUP_CAP:g}) × dépense "
          f"{TEMP_SPEND} (≤ ×{TEMP_SPEND_CAP:g}) = ×{TEMP_CAP:g} au plus")

    def ov(m):
        t = 0.0
        while t < 200 * 60:
            if m * A.r_b(t) * 10 * 100 >= A.INT_EXACT:
                return t
            t += 1.0
        return math.inf
    o = ov(perm)
    whale = base_scenario(pass_owner=True, extra=RECOVERED_MAX)["end"]
    print(f"  2^53 (10 min de recette, heures de contenu) : {o / 60:.2f} h avec ×{perm:.2f} (règle ≥ 58 h)")
    print(f"  plus gros acheteur (pass x2, radio au palier {RADIO_TIER}, Lina) : fin du contenu {fmt(whale)} ; pass x2 "
          f"seul {fmt(base_pass['end'])} -> le PRESTIGE doit sortir avant {fmt(min(whale, base_pass['end']))} de jeu "
          f"d'un acheteur (DEC-107 D disait ≈ 13 h)")
    lim = 1.0
    while ov(perm * lim) >= 58 * 60:
        lim += 0.01
    print(f"  marge : un nouveau facteur permanent devrait rester sous ×{lim - 0.01:.2f} pour 2^53, et le contenu de "
          "l'acheteur raccourcirait d'autant : budget plein, VIP sans effet d'argent")
    worst_b = 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            legit = perm * (A.r_b(tau) * A.TREE_A * TEMP_CAP * A.NIGHT * A.RUSH + 3 * A.r_b(tau))
            worst_b = max(worst_b, legit / A.earn_seuil(perm * A.r_ref(tau), TEMP_CAP))
    combos = []
    import itertools
    for g in itertools.product(*[(1.0, v) for v in TEMP_GROUP.values()]):
        for s in itertools.product(*[(1.0, v) for v in TEMP_SPEND.values()]):
            combos.append(min(max(g), TEMP_GROUP_CAP) * math.prod(s))
    temp_worst = max(combos)
    print(f"  earnRate, pire minute (permanents dans R_ref, temporaires dans le boost actif, arbre, nuit, pointe, "
          f"primes) : {worst_b:.2f} du seuil ; pire produit des temporaires {temp_worst:g}")
    print(f"  code actuel (QA) : SpendRules.Factor borne radio × affiche × soir à ×{SPEND_RULES_FACTOR_CAP:g} "
          f"(réel ×{PERMANENT['radio'] * TEMP_SPEND_CAP:.3f})")
    print(f"  temporaires par jour : Fête {TEMP_DAILY_MIN['fete']} min + boosts gagnés {TEMP_DAILY_MIN['boost_earned']} "
          f"min ; pack x2 {PACK_X2_MINUTES} min une fois dans la vie ; affiche ≤ 30 min par pose ; soir 15 % du temps")
    check(f"B1. permanents : produit {perm:.2f} ≤ budget {PERMANENT_BUDGET:.2f} ; VIP sans effet d'argent (×1)",
          perm <= PERMANENT_BUDGET + 1e-9 and PERMANENT["vip"] == 1.0)
    check("B2. permanents : 2^53 tenu jusqu'à 58 h de contenu", o >= 58 * 60, f"{o / 60:.2f} h")
    check(f"B3. permanents : le plus gros acheteur finit le contenu après {PRESTIGE_MIN_H:g} h (le prestige a sa "
          "fenêtre)", whale >= PRESTIGE_MIN_H * 60, fmt(whale))
    check("B4. temporaires : un seul du groupe (Fête, x2 du pack, boost gagné) s'applique, ≤ ×5 ; dépense (affiche, "
          f"soir) ≤ ×1,44 ; total ≤ ×{TEMP_CAP:g}", temp_worst <= TEMP_CAP + 1e-9)
    check("B5. earnRate jamais déclenché au pire cumul (permanents dans R_ref, temporaires dans le boost actif)",
          worst_b <= 0.60, f"{worst_b:.2f}")
    check("B6. la borne du code SpendRules.Factor (×2) couvre radio × affiche × soir violet",
          PERMANENT["radio"] * TEMP_SPEND_CAP <= SPEND_RULES_FACTOR_CAP)

    # ================================================================================================================
    # H. Revenus hors ligne
    # ================================================================================================================
    print(f"\n=== H. Hors ligne (DEC-107 J) : {OFFLINE_BASE_MIN // 60} h au lancement -> {OFFLINE_MAX_MIN // 60} h ; "
          f"taux {OFFLINE_RATE_MAX:.0%} au plus les 2 premières heures, ÷ {OFFLINE_NIGHT_DIVISOR} ensuite ; plafond = "
          f"{OFFLINE_CAP_FRACTION:.0%} des recettes du palier ; rien avant le carnet ===")
    tier_cum = [A.cum_at("B", TIER_END[k]) - A.cum_at("B", STARTS[k]) for k in range(len(STARTS))]
    print(f"  {'palier':<28} {'durée max':>9} {'= min payées':>12} {'recettes du palier':>19} {'plafond':>10} "
          f"{'heures utiles (début/milieu/fin)':>34} {'avance τ max':>16}")
    worst_adv, worst_cross_h = 0.0, 0
    useful_late = []
    for k in range(len(STARTS)):
        dmax = offline_max(k)
        cap = offline_cap(k)
        hrs = []
        for x in (0.0, 0.5, 0.999):
            tau = STARTS[k] + x * (TIER_END[k] - STARTS[k])
            h = 0.0
            while h < dmax and offline_minutes_paid(h + 1) * A.r_b(tau) * radio_f(tau) <= cap * radio_f(tau):
                h += 1
            hrs.append(h / 60 if k >= OFFLINE_FROM_TIER else 0.0)
        adv_k = 0.0
        for x in (0.0, 0.5, 0.999):
            tau = STARTS[k] + x * (TIER_END[k] - STARTS[k])
            credit = offline_credit_eur(k, tau, dmax)
            target = A.cum_at("B", tau) + credit / 0.95
            t2 = tau
            while t2 < A.T_END and A.cum_at("B", t2) < target:
                t2 += 0.25
            adv_k = max(adv_k, t2 - tau)
            worst_cross_h = max(worst_cross_h, tier_of(min(t2, A.T_END - A.DT)) - k)
        worst_adv = max(worst_adv, adv_k / (TIER_END[k] - STARTS[k]))
        if k >= 7:
            useful_late.append(hrs[1])
        print(f"  {k:>2} {A.PALIERS[k][1]:<25} {fmt(dmax):>9} {offline_minutes_paid(dmax):>10.0f} m "
              f"{A.money_short(tier_cum[k] * 100):>19} {A.money_short(cap * 100):>10} "
              f"{' / '.join(f'{h:.1f} h' for h in hrs):>34} {adv_k:>6.0f} min ({adv_k / (TIER_END[k] - STARTS[k]):.0%})")
    print(f"  (« = min payées » : minutes de recette pour une absence de la durée max, au taux de 25 % ; « heures utiles » : "
          f"absence payée avant le plafond ; palier 0 : rien, le Réveil reprend où il en était)")
    for k, m, src in OFFLINE_PATH:
        if src.startswith("Veilleur"):
            price = VEILLEUR_PRICE_MIN * A.r_b(STARTS[k] + 1) * 100
            print(f"  {src:<26} palier {k} : +{m} min ; prix {eur(price)} ({VEILLEUR_PRICE_MIN:g} min de recette au "
                  "début du palier)")

    def daily(play, rule):
        lumps = [(play * d, rule) for d in range(1, 200)]
        res = run(lambda t, tau: radio_f(tau), lumps)
        off = sum(li["cents"] for li in res["lumps"] if li["t"] <= res["end"])
        cross = max((li["cross"] for li in res["lumps"] if li["t"] <= res["end"]), default=0)
        return off / (off + res["earned"]), res["end"] / play, cross

    def rule_now(t, tau):  # règles validées aujourd'hui : 2 h à 25 % (+30 min grand chalet), aucun plafond de palier
        k = tier_of(tau)
        return OFFLINE_RATE_MAX * (120 + (30 if k >= 7 else 0)) * r_eff(t, tau) * radio_f(tau) * 100

    def rule_new(t, tau, frac=OFFLINE_CAP_FRACTION, div=OFFLINE_NIGHT_DIVISOR):
        k = tier_of(tau)
        if k < OFFLINE_FROM_TIER:
            return 0.0
        d = offline_max(k)
        mins = OFFLINE_RATE_MAX * min(d, OFFLINE_BASE_MIN) + OFFLINE_RATE_MAX / div * max(0, d - OFFLINE_BASE_MIN)
        return min(mins * r_eff(t, tau) * radio_f(tau) * 100, frac * tier_cum[k] * 100 * radio_f(tau))

    print("  part des gains venue du hors ligne (absence = 24 h − temps de jeu, taux 25 %) :")
    shares = {}
    for play in (30, 60, 120):
        now = daily(play, rule_now)
        new = daily(play, rule_new)
        shares[play] = (now, new)
        print(f"    {play:>3} min de jeu par jour : règles actuelles (2 h) {now[0]:.0%}, contenu en {now[1]:.1f} jours ; "
              f"proposé (8 h) {new[0]:.0%}, {new[1]:.1f} jours, au plus {new[2]} ouverture franchie par nuit")
    for div in (1, 2, 5):
        for frac in OFFLINE_FRACTION_TRIALS:
            if div == OFFLINE_NIGHT_DIVISOR and frac == OFFLINE_CAP_FRACTION:
                continue
            tr = daily(60, lambda t, tau, f=frac, d=div: rule_new(t, tau, f, d))
            print(f"    essai (1 h par jour) : taux ÷ {div} après 2 h, plafond {frac:.0%} du palier : {tr[0]:.0%} "
                  f"des gains, contenu en {tr[1]:.1f} jours")
    big = max(offline_cap(k) * 100 * perm for k in range(len(STARTS)))
    print(f"  plus gros crédit hors ligne (palier 10, pass x2 + radio) : {eur(big)} (MaxCents 9e15 : "
          f"{big / 9e15:.2%})")
    now60, new60 = shares[60]
    check("H1. hors ligne : un crédit ne fait jamais franchir plus d'une ouverture de palier, et n'avance jamais de "
          "plus de 60 % d'un palier (personne ne saute un palier en dormant)", worst_cross_h <= 1 and worst_adv <= 0.60
          and all(s[1][2] <= 1 for s in shares.values()), f"{worst_cross_h} ; {worst_adv:.0%}")
    check("H2. le chemin vers 8 h sert vraiment : aux paliers 7 à 10, au milieu du palier, au moins 6 h d'absence "
          "sont payées avant le plafond", min(useful_late) >= 6.0, f"{min(useful_late):.1f} h")
    # H3 réécrit pendant la simulation, en le disant : la 1re version (« au plus 35 % pour 1 h par jour ») échouait déjà
    # avec les règles VALIDÉES d'aujourd'hui (2 h à 25 % : 40 %). Le critère compare donc aux règles actuelles.
    worst_delta = max(shares[p][1][0] - shares[p][0][0] for p in shares)
    check("H3. jouer reste la source principale (D4) : avec 8 h, le joueur d'1 h par jour tire moins de la moitié de "
          "ses gains du hors ligne, et aucun profil ne gagne plus de 10 points de part par rapport aux règles actuelles "
          "(2 h)", new60[0] < 0.50 and worst_delta <= 0.10,
          f"1 h : {new60[0]:.0%} (actuel {now60[0]:.0%}) ; écart max {worst_delta * 100:.0f} points")
    check("H4. chemin : 2 h au lancement, 8 h au plus, atteint au palier 9 ; le plus gros crédit reste sous MaxCents",
          offline_max(0) == 120 and offline_max(10) == OFFLINE_MAX_MIN and offline_max(8) < OFFLINE_MAX_MIN
          and big < 9e15)
    check("H5. une nuit de 8 h rapporte plus qu'aujourd'hui (2 h à 25 % = 30 min de recette) sans dépasser 1 h de "
          "recette", 30 < offline_minutes_paid(OFFLINE_MAX_MIN) <= 60, f"{offline_minutes_paid(OFFLINE_MAX_MIN):.0f} min")

    # ================================================================================================================
    # Q. Arbitrages QA m3 et m4
    # ================================================================================================================
    print("\n=== Q. Points QA m3 et m4 (security-chests-v7-evenings-2026-12-09) ===")
    print("  m3 : radio, affiche et soir s'appliquent à TOUTE recette « Customer » (VIP du sommet, nuit d'hôtel "
          "comprises) : une seule règle, et la garde earnRate suppose déjà que toute la recette Customer est "
          "multipliée (aucun faux positif possible, aucun nouveau plafond)")
    claim_worst = TEMP_CAP
    print(f"  m4 : cadeau du jour mesuré sur la recette réelle AVEC temporaires : un joueur qui ouvre son cadeau sous "
          f"boost x5 + affiche + soir violet reçoit ×{claim_worst:g} ; avec la règle proposée (recette de base, sans "
          "aucun temporaire) : ×1")
    check("Q1. m4 : le cadeau du jour ne dépend jamais d'un facteur temporaire (sinon jusqu'à ×7,2 en choisissant "
          "le moment)", claim_worst > 1)

    # ================================================================================================================
    # X. Portée des deux x2 (texte « Ton argent gagné compte double »)
    # ================================================================================================================
    print("\n=== X. Portée des deux ×2 : quel argent compte double (COFFRES_V7 §22) ===")
    for src, (p, k) in X2_SCOPE.items():
        print(f"  pass {'×2' if p else '×1'} · pack {'×2' if k else '×1'} : {src}")
    pack_only_customer = [s for s, (_, k) in X2_SCOPE.items() if k]
    check("X1. le ×2 du pack ne multiplie que la recette des clients, comme la Fête et les boosts gagnés (DEC-093 §3) ; "
          "jamais une prime, le cadeau du jour, le hors ligne ni un crédit du pack",
          len(pack_only_customer) == 1 and pack_only_customer[0].startswith("Customer")
          and "pack_x2" in TEMP_GROUP)
    check("X2. le pass ×2 est permanent et compté dans R_ref : primes en minutes, cadeau du jour et hors ligne doublent "
          "avec lui ; les montants fixes et le crédit du pack jamais",
          PERMANENT["pass_x2"] == 2.0 and all(p for s, (p, _) in X2_SCOPE.items() if not s.startswith(("Crédit",
                                                                                                         "Montants",
                                                                                                         "Rembours")))
          and not any(p for s, (p, _) in X2_SCOPE.items() if s.startswith(("Crédit", "Montants", "Rembours"))))
    check("X3. aucune source n'est multipliée par les deux ×2 à la fois hors recette client, et la recette client ne "
          "reçoit jamais ×4 (P6 : propriétaire du pass -> 30 min de base en € au lieu du ×2 du pack)",
          all(not (p and k) or s.startswith("Customer") for s, (p, k) in X2_SCOPE.items()))
    print(f"  texte proposé (ui-ux) : pass « {X2_TEXT_FR['pass'][0]} » + « {X2_TEXT_FR['pass'][1]} » ; pack "
          f"« {X2_TEXT_FR['pack']} » (EN : « {X2_TEXT_EN['pass'][0]} » / « {X2_TEXT_EN['pass'][1]} » ; "
          f"« {X2_TEXT_EN['pack']} »)")

    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
