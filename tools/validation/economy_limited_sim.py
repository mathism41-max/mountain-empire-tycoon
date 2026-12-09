"""Limited de coffre numérotés (DEC-106), ciel étoilé (biome du serveur) et cadeau de Noël : stock, rythme de
distribution, effet sur la collection, les diamants et les objets secrets.

Propriétaire : game-economy-designer. Référence : docs/design/COFFRES_V7.md §4.1, §16.1 à §16.3 et §13.
Usage : py -3 -I -X utf8 tools/validation/economy_limited_sim.py [-v]
Python 3 standard, DÉTERMINISTE (graines fixes). Réutilise SANS les modifier economy_chest_v7_sim (profils, coffres
gratuits et achetés, tirages, chance de variantes), economy_chest_v6_sim et economy_shop_v2_sim. Aucune Config écrite.

HYPOTHÈSES (à remplacer par les chiffres de l'analyste après le lancement) :
- population mensuelle : 60 % de joueurs « peu actifs », 30 % de « réguliers », 10 % de « très actifs » (profils v7) ;
- 6 joueurs par serveur (docs/TechnicalArchitecture.md, quotas) ;
- un propriétaire de ciel étoilé le lance une fois par jour de jeu (il joue 1 à 2 h, recharge 8 h).
"""

from __future__ import annotations

import contextlib
import io
import math
import os
import random
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import economy_chest_v7_sim as V7  # noqa: E402
    import economy_chest_v6_sim as V6  # noqa: E402
    import economy_shop_v2_sim as S  # noqa: E402

VERBOSE = "-v" in sys.argv
RUNS = 60

# =====================================================================================================================
# PROPOSITION (miroir de COFFRES_V7 §16.1 à §16.3)
# =====================================================================================================================
ONE_IN = V7.CHEST_LIMITED_ONE_IN  # chance PAR OBJET, validée par le créateur
N_CHEST_LTD = len(V7.CHEST_LIMITED)
STOCK = dict(LtdCometIce=1000, LtdGroomerCrystal=1000, LtdChairRoyal=1000, LtdBoardShootingStar=1000, LtdSkyStars=500)
DAILY_RELEASE_DAYS = 365  # robinet : au plus stock / 365 exemplaires par jour et par objet (le stock dure >= 1 an)

# Ciel étoilé (biome du serveur, au-dessus de l'aurore)
SKY_MIN = 10
SKY_RECHARGE_MIN = 480  # recharge du propriétaire (aurore : 240)
SKY_FROST_MULT = 2  # même source que l'aurore : max(aurore, ciel), jamais les deux
SKY_DIAMOND_MULT = 2
SKY_SECRET_MULT = 2
SKY_STARS_PER_PLAYER = 3  # étoiles filantes attrapées, 1 coffre du sommet chacune
SKY_STAR_WEEK_CAP = 1  # au plus UN ciel par semaine réelle donne des étoiles à un joueur (3 coffres du sommet)
# Essais : un ciel par jour (21 coffres par semaine) : collection du régulier en 16 semaines au lieu de 47, diamant
# tous les 1,9 an ; deux par semaine (6 coffres) : collection en 30 semaines (-36 %). Critère L3b : le ciel n'accélère
# pas la collection du régulier de plus de 25 % (semaine 36 au plus tôt), car à 20 000 joueurs par mois un régulier
# voit ≈ 2,7 ciels par semaine : le plafond est atteint par presque tout le monde.
SERVER_CALM_MIN = V7.AURORA_SERVER_CALM_MIN  # un seul biome à la fois, puis 20 min de calme (aurore et ciel)

# Noël (réponse du créateur 17:50 UTC) : en plus du cadeau de l'événement
XMAS_LEGENDARY = 2
XMAS_LEGPLUS_CHEST = 1  # « coffre légendaire » = coffre « Légendaire ou mieux » de la clé de glace (KEY_ODDS)

POP_MIX = dict(little=0.60, regular=0.30, active=0.10)
SERVER_SIZE = 6
AUDIENCES = (2_000, 20_000, 200_000)  # joueurs actifs par mois


# =====================================================================================================================
# Comptage des ouvertures par type de coffre
# =====================================================================================================================
_orig_open7 = V7.Player7.open7


def _counting_open7(self, kind, frost_mult=1.0, diamond_mult=1.0):
    self.by_kind = getattr(self, "by_kind", {})
    self.by_kind[kind] = self.by_kind.get(kind, 0) + 1
    return _orig_open7(self, kind, frost_mult, diamond_mult)


V7.Player7.open7 = _counting_open7


def opens_per_year(profile):
    tot = {}
    for i in range(RUNS):
        p, _, _ = V7.run7(profile, V7.ITEMS_V7, 5_000 + i, weeks=52)
        for k, n in p.by_kind.items():
            tot[k] = tot.get(k, 0) + n / RUNS
    return tot


def run_extra(profile, seed, summit_per_week=0, sky_luck=False, xmas_week=None, weeks=52, cups=0):
    """Partie v7 + coffres du sommet des étoiles filantes (ouverts sous le ciel si sky_luck) + cadeau de Noël."""
    p = V7.Player7(V7.ITEMS_V7, seed)
    claim, done = 0, None
    secrets_sky = 0
    for week in range(1, weeks + 1):
        chests, claim = V7.weekly_free7(profile, week, claim, V7.FREE_VARIANT_V7)
        for k in chests:
            p.open7(k, *V7.luck_mults(False, cups))
        for _ in range(summit_per_week):
            fm, dm = V7.luck_mults(sky_luck, cups)  # ciel = même source que l'aurore
            before = len(p.secrets)
            p.open7("Summit", fm, dm)
            # objets secrets x2 pendant le ciel : 2e tirage du secret à la même chance
            left = [x for x in V6.SECRETS if x not in p.secrets]
            if sky_luck and left and len(p.secrets) == before and p.rng.random() < V6.SECRET_P["Summit"] * (
                    SKY_SECRET_MULT - 1):
                p.secrets.append(left[p.rng.randrange(len(left))])
                secrets_sky += 1
        if xmas_week == week:
            for _ in range(XMAS_LEGENDARY):
                p.receive("Legendary")
            w = V6.KEY_ODDS
            for _ in range(XMAS_LEGPLUS_CHEST):
                x = p.rng.random() * sum(w.values())
                r = "Legendary" if x < w["Legendary"] else ("Mythic" if x < w["Legendary"] + w["Mythic"] else "Divine")
                p.receive(r)
            p.craft()
        if done is None and p.owned() == p.total():
            done = week
    return p, done


def batch_extra(profile, runs=RUNS, **kw):
    res = [run_extra(profile, 7_000 + i, **kw) for i in range(runs)]
    done = sorted((d if d is not None else 999) for _, d in res)
    return dict(done_med=done[len(done) // 2], complete=sum(1 for d in done if d <= 52) / len(done),
                diamond=statistics.mean(p.n_diamond for p, _ in res),
                legplus=statistics.mean(p.n_legplus for p, _ in res),
                secrets=statistics.mean(len(p.secrets) for p, _ in res),
                frost=statistics.mean(p.n_frost for p, _ in res))


def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    print("Limited de coffre numérotés, ciel étoilé et cadeau de Noël (DEC-106) : simulation\n")

    # ----- L1. Chance par joueur
    print("=== L1. Chance d'obtenir UN Limited de coffre précis (1 sur N par ouverture, par objet) ===")
    opens = {pr: opens_per_year(pr) for pr in POP_MIX}
    rate, div_item = {}, {}
    eff = {k: S.effective_rates(k) for k in S.KINDS}
    for pr, o in opens.items():
        div_item[pr] = sum(n * eff[k]["Divine"] for k, n in o.items()) / V7.ITEMS_V7["Divine"]
        r1 = sum(n / ONE_IN[k] for k, n in o.items())
        rate[pr] = r1
        print(f"  {pr:<8} ouvertures par an : " + ", ".join(f"{k} {n:.0f}" for k, n in sorted(o.items())) +
              f" ; un Limited précis : {r1:.3f} par an (1 tous les {1 / r1:.1f} ans) ; l'un des 5 : "
              f"{N_CHEST_LTD * r1:.2f} par an ; un Divin précis : {div_item[pr]:.2f} par an")
    avg = sum(POP_MIX[p] * rate[p] for p in POP_MIX)
    print(f"  moyenne de la population (60/30/10) : {avg:.4f} exemplaire d'un objet précis par joueur et par an")
    check("L1. un Limited de coffre précis est au moins 10 fois plus rare qu'un Divin précis, pour chaque profil "
          "(DEC-106 : « plus rares que le Divin »)", all(rate[p] * 10 <= div_item[p] for p in rate),
          ", ".join(f"{p} {div_item[p] / rate[p]:.0f}x" for p in rate))
    check("L1b. le très actif n'a pas la collection des 5 en un an (espérance de l'un des 5 < 5 par an)",
          N_CHEST_LTD * rate["active"] < 5, f"{N_CHEST_LTD * rate['active']:.2f}")

    # ----- L2. Stock : durée selon l'audience
    print("\n=== L2. Stock pour tout le jeu (numérotés n° 1 à n° stock) : combien de temps il dure ===")
    print(f"  {'joueurs actifs par mois':>24} | " + " | ".join(f"stock {n:>5} (sans robinet / avec)" for n in
                                                                (250, 500, 1000, 2000)))
    durations = {}
    for aud in AUDIENCES:
        per_day = aud * avg / 365
        cells = []
        for n in (250, 500, 1000, 2000):
            d_free = n / per_day
            d_tap = max(d_free, DAILY_RELEASE_DAYS)
            durations[(aud, n)] = (d_free, d_tap)
            cells.append(f"{d_free / 30:>8.1f} mois / {d_tap / 30:>5.1f} mois")
        print(f"  {aud:>24,} | ".replace(",", " ") + " | ".join(f"{c:>30}" for c in cells))
    for aud in AUDIENCES:
        print(f"  à {aud:,} joueurs par mois : {aud * avg / 365:.1f} exemplaires d'un objet par jour ; propriétaires après "
              f"un an sans limite de stock : {aud * avg:,.0f} ({min(1.0, avg):.1%} des joueurs de l'année)".replace(",", " "))
    print("  essais écartés : 250 (épuisé en moins de 2 semaines à 200 000 joueurs), 2 000 (à 2 000 joueurs par mois, "
          "jamais épuisé : la rareté du numéro ne se sent pas)")
    d1000 = durations[(20_000, 1000)]
    d500 = durations[(20_000, 500)]
    print(f"  proposition : 1 000 exemplaires par objet, 500 pour le ciel étoilé (biome du serveur : plus puissant), "
          f"avec un robinet de stock / 365 par jour ; à 20 000 joueurs : 1 000 durent {d1000[0] / 30:.1f} mois sans "
          f"robinet, {d1000[1] / 30:.1f} avec")
    check("L2. avec le robinet, aucun Limited de coffre n'est épuisé en moins d'un an, quelle que soit l'audience",
          all(durations[(a, n)][1] >= 365 for a in AUDIENCES for n in (500, 1000)))
    check("L2b. à 20 000 joueurs par mois, le stock proposé (1 000 ; ciel 500) s'épuise en 1 à 5 ans : rare, mais pas "
          "un objet que personne ne voit", 365 <= max(d1000[1], d500[1]) and min(d1000[0], d500[0]) <= 5 * 365,
          f"{d500[0] / 30:.1f} et {d1000[0] / 30:.1f} mois")
    tap = {n: n / DAILY_RELEASE_DAYS for n in set(STOCK.values())}
    print(f"  robinet : {', '.join(f'stock {n} -> {v:.1f} par jour' for n, v in sorted(tap.items()))} (cumulé et reporté "
          f"d'un jour sur l'autre ; quand il est vide pour la journée, la ligne disparaît jusqu'au lendemain 0 h UTC)")

    # ----- L3. Ciel étoilé
    print("\n=== L3. Ciel étoilé : 10 min, givré et diamant comme l'aurore, étoiles filantes (1 coffre du sommet), "
          "secrets x2 ===")
    owners = STOCK["LtdSkyStars"]
    for aud in AUDIENCES:
        dau = aud / 3
        exposures = owners * 1 * (SERVER_SIZE - 1) / dau  # ciels vus par joueur et par jour, stock tout distribué
        print(f"  {aud:>7,} joueurs par mois, les {owners} ciels distribués : un joueur voit en moyenne {exposures:.2f} "
              f"ciel par jour".replace(",", " "))
    base = {pr: batch_extra(pr) for pr in ("regular", "active")}
    out = {}
    for k in (3, 6, 21):
        for pr in ("regular", "active"):
            out[(pr, k)] = batch_extra(pr, summit_per_week=k, sky_luck=True)
    print(f"  {'':<34} {'collection finie (médiane)':>27} {'diamants/an':>12} {'secrets/an':>11} {'Lég.+/an':>9}")
    for pr in ("regular", "active"):
        b = base[pr]
        print(f"  {pr:<8} sans ciel {'':<15} {'semaine ' + str(b['done_med']):>27} {b['diamond']:>12.2f} "
              f"{b['secrets']:>11.2f} {b['legplus']:>9.1f}")
        for k in (3, 6, 21):
            o = out[(pr, k)]
            print(f"  {pr:<8} + {k:>2} coffres du sommet/semaine {'':<0} {'semaine ' + str(o['done_med']):>27} "
                  f"{o['diamond']:>12.2f} {o['secrets']:>11.2f} {o['legplus']:>9.1f}")
    capk = SKY_STARS_PER_PLAYER * SKY_STAR_WEEK_CAP
    regc, actc = out[("regular", capk)], out[("active", capk)]
    reg_diam_years = 1 / max(regc["diamond"], 1e-9)
    print(f"  plafond proposé : {SKY_STAR_WEEK_CAP} ciels à étoiles par semaine ({capk} coffres du sommet), ouverts sous "
          f"le ciel : régulier 1 diamant tous les {reg_diam_years:.1f} ans, collection semaine {regc['done_med']} ; "
          f"très actif {actc['diamond']:.2f} diamant par an")
    print(f"  essai écarté : un ciel à étoiles par jour (21 coffres par semaine) : régulier collection semaine "
          f"{out[('regular', 21)]['done_med']}, diamant tous les {1 / out[('regular', 21)]['diamond']:.1f} ans")
    check("L3. le ciel étoilé ne casse pas la règle du diamant : très actif <= 3,3 par an (pire cas de l'aurore + "
          "chocolat), régulier 1 tous les 4,5 ans au plus souvent", actc["diamond"] <= 3.33 and reg_diam_years >= 4.5,
          f"{actc['diamond']:.2f} / {reg_diam_years:.1f} ans")
    lim = math.ceil(base["regular"]["done_med"] * 0.75)
    print(f"  essai écarté : deux ciels à étoiles par semaine (6 coffres) : régulier collection semaine "
          f"{out[('regular', 6)]['done_med']}")
    check("L3b. le plafond (1 ciel à étoiles par semaine) n'accélère pas la collection du régulier de plus de 25 % "
          "(le plafond est atteint par presque tous à 20 000 joueurs par mois) ; 2 par semaine ou 1 par jour la "
          "casseraient", regc["done_med"] >= lim and out[("regular", 6)]["done_med"] < lim
          and out[("regular", 21)]["done_med"] < lim, f"semaine {regc['done_med']} (limite {lim})")
    no_cap = SKY_STARS_PER_PLAYER * 4 * 7
    print(f"  sans plafond (un joueur qui change de serveur pour suivre les ciels, 4 ciels par jour) : "
          f"{no_cap} coffres du sommet par semaine, plus que tout le calendrier gratuit du régulier : plafond "
          f"indispensable et SAUVEGARDÉ (semaine réelle et nombre de ciels à étoiles)")
    up = (SKY_MIN + SERVER_CALM_MIN)
    print(f"  serveur : un seul biome à la fois (aurore OU ciel), puis {SERVER_CALM_MIN} min de calme ; au plus "
          f"{SKY_MIN / up:.0%} du temps sous un biome ; le ciel passe avant l'aurore dans la file ; chance de variantes "
          f"= max(aurore, ciel) + chocolat, plafond x{V7.LUCK_CAP}")

    # ----- L4. Noël
    print("\n=== L4. Cadeau de Noël : 2 Légendaires garantis + 1 coffre « Légendaire ou mieux » (une fois par an) ===")
    xm = {pr: batch_extra(pr, xmas_week=1) for pr in ("little", "regular", "active")}
    base_l = batch_extra("little")
    base["little"] = base_l
    for pr in ("little", "regular", "active"):
        b, x = base[pr], xm[pr]
        print(f"  {pr:<8} Lég. ou mieux par an {b['legplus']:.1f} -> {x['legplus']:.1f} (+{x['legplus'] - b['legplus']:.1f}, "
              f"{(x['legplus'] - b['legplus']) / b['legplus']:+.0%}) ; collection finie : semaine {b['done_med']} -> "
              f"{x['done_med']} ; diamants/an {b['diamond']:.3f} -> {x['diamond']:.3f}")
    gain_reg = (xm["regular"]["legplus"] - base["regular"]["legplus"]) / base["regular"]["legplus"]
    check("L4. Noël : +3 Légendaires ou mieux, au plus +15 % des Légendaires ou mieux de l'année du régulier, "
          "collection avancée de 4 semaines au plus", gain_reg <= 0.15 and
          base["regular"]["done_med"] - xm["regular"]["done_med"] <= 4,
          f"{gain_reg:+.0%}, semaine {base['regular']['done_med']} -> {xm['regular']['done_med']}")
    xmas_players = 20_000 * 0.5
    print(f"  « 1 autre Limited garanti » : s'il venait du stock numéroté, {xmas_players:,.0f} joueurs de Noël (moitié de "
          f"20 000) videraient un stock de 1 000 dès le 1er jour : il doit être un Limited d'ÉVÉNEMENT (non numéroté, "
          f"lance-boules ou traîneau de Noël)".replace(",", " "))
    check("L4b. le Limited garanti de Noël ne puise jamais dans un stock numéroté (sinon stock vide en un jour)",
          xmas_players > max(STOCK.values()))

    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
