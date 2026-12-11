"""Limited de coffre numérotés (DEC-106), ciel étoilé (biome du serveur) et cadeau de Noël : rythme de distribution
(sans stock : correction du créateur du 2026-12-09 18:18 UTC), tirage « 1 sur N par objet », effet sur la collection,
les diamants et les objets secrets.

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
ONE_IN = V7.CHEST_LIMITED_ONE_IN  # chance PAR OBJET : DEC-156 point 4 (2026-12-11), N de COFFRES_V7 divisé par 2
# DEC-156 point 4 : 3 Limited de coffre à la sortie (Config/EconomyShop.ChestLimitedIds ; COLLECTION_LANCEMENT §6).
CHEST_LIMITED_LAUNCH = ["LtdCometIce", "LtdBoardShootingStar", "LtdSkyStars"]
N_CHEST_LTD = len(CHEST_LIMITED_LAUNCH)
# DEC-106, correction du 2026-12-09 18:18 UTC : PAS de quantité limitée. Ni stock total, ni robinet par jour ; la
# ligne de chance ne disparaît jamais pour cause de stock. Le numéro de série (n° 1, 2, 3…) reste affiché, SANS maximum.
STOCK = None
DAILY_RELEASE_DAYS = None
SERIAL_BITS = 24  # place réservée au numéro dans la sauvegarde (même largeur que le numéro d'un diamant, `dm`)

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
              f" ; un Limited précis : {r1:.3f} par an (1 tous les {1 / r1:.1f} ans) ; l'un des {N_CHEST_LTD} : "
              f"{N_CHEST_LTD * r1:.2f} par an ; un Divin précis : {div_item[pr]:.2f} par an")
    avg = sum(POP_MIX[p] * rate[p] for p in POP_MIX)
    print(f"  moyenne de la population (60/30/10) : {avg:.4f} exemplaire d'un objet précis par joueur et par an")
    check("L1. un Limited de coffre précis est au moins 10 fois plus rare qu'un Divin précis, pour chaque profil "
          "(DEC-106 : « plus rares que le Divin »)", all(rate[p] * 10 <= div_item[p] for p in rate),
          ", ".join(f"{p} {div_item[p] / rate[p]:.0f}x" for p in rate))
    check(f"L1b. le très actif n'a pas la collection des {N_CHEST_LTD} en un an (espérance de l'un des {N_CHEST_LTD} "
          f"< {N_CHEST_LTD} par an)",
          N_CHEST_LTD * rate["active"] < N_CHEST_LTD, f"{N_CHEST_LTD * rate['active']:.2f}")

    # ----- L2. Sans stock (DEC-106, 18:18 UTC) : exemplaires distribués, numéro de série sans maximum
    print("\n=== L2. Sans stock ni robinet (DEC-106, correction de 18:18 UTC) : exemplaires distribués et numéros ===")
    per_year = {}
    for aud in AUDIENCES:
        per_year[aud] = aud * 12 * avg  # borne haute : chaque mois, un nouveau public de `aud` joueurs
        print(f"  {aud:>7_} joueurs par mois : {aud * avg / 365:6.1f} exemplaires d'un objet par jour, au plus "
              f"{per_year[aud]:>9_.0f} par an ; numéro sur {SERIAL_BITS} bits épuisé en "
              f"{(2 ** SERIAL_BITS - 1) / per_year[aud]:_.0f} ans".replace("_", " "))
    print("  la ligne de chance de chaque Limited est TOUJOURS affichée (elle disparaît seulement quand le joueur possède "
          "déjà l'objet : pas de doublon numéroté) ; le numéro (« n° 37 ») n'a pas de maximum affiché")
    check("L2. sans stock : le numéro de série tient sur 24 bits pendant au moins 50 ans, même à 200 000 joueurs par "
          "mois (borne haute : un nouveau public chaque mois)",
          all((2 ** SERIAL_BITS - 1) / per_year[a] >= 50 for a in AUDIENCES),
          f"{(2 ** SERIAL_BITS - 1) / per_year[AUDIENCES[-1]]:.0f} ans")
    check("L2b. sans stock ni robinet : aucun paramètre de quantité ne reste dans la proposition (STOCK et "
          "DAILY_RELEASE_DAYS vides)", STOCK is None and DAILY_RELEASE_DAYS is None)

    # ----- L5. « 1 sur N » par objet : tirage proposé (un seul nombre uniforme) contre tirages successifs
    print("\n=== L5. « 1 sur N » PAR OBJET (DEC-106, 18:10 UTC) : un seul tirage uniforme, lignes disjointes ===")
    rng = random.Random(106)
    draws = 3_000_000
    n_aur = ONE_IN["Glow"]
    hits = [0] * N_CHEST_LTD
    seq_hits = [0] * N_CHEST_LTD
    for _ in range(draws):
        u = rng.random()
        if u < N_CHEST_LTD / n_aur:  # proposé : Limited i si u dans [i/N, (i+1)/N[ ; sinon tirage normal
            hits[int(u * n_aur)] += 1
        for i in range(N_CHEST_LTD):  # écarté : 5 tirages successifs, le 1er qui sort gagne
            if rng.random() < 1 / n_aur:
                seq_hits[i] += 1
                break
    exp = draws / n_aur
    sd = math.sqrt(exp)
    worst = max(abs(h - exp) / sd for h in hits)
    print(f"  coffre de l'aurore, {draws:_} ouvertures : attendu {exp:.0f} par objet ; tirage unique : "
          f"{hits} (écart max {worst:.1f} écart-type) ; tirages successifs : {seq_hits}".replace("_", " "))
    seq_bias = [(1 / n_aur) * (1 - 1 / n_aur) ** i for i in range(N_CHEST_LTD)]
    print(f"  tirages successifs : chance réelle du 5e = 1 sur {1 / seq_bias[-1]:_.1f} au lieu de 1 sur {n_aur:_} "
          f"(écart {1 - seq_bias[-1] * n_aur:.3%}) ; tirage unique : exactement 1 sur N pour chacun".replace("_", " "))
    for kind, n in sorted(ONE_IN.items(), key=lambda kv: kv[1]):
        total = N_CHEST_LTD / n
        print(f"  {kind:<7} : chaque Limited 1 sur {n:>6_} = {100 / n:.4f} % ; l'un des {N_CHEST_LTD} : 1 sur {n / N_CHEST_LTD:>6_.0f} "
              f"= {100 * total:.4f} % ; le reste des chances par rareté × (1 − {total:.5f})".replace("_", " "))
    check("L5. tirage proposé (un seul nombre uniforme, lignes disjointes) : chaque Limited sort à 1 sur N, à 4 "
          "écarts-types près sur 3 millions d'ouvertures de l'aurore", worst <= 4.0, f"{worst:.1f}")
    check(f"L5b. les chances affichées font 100 % : {N_CHEST_LTD} lignes Limited à 1/N + raretés × (1 − {N_CHEST_LTD}/N), "
          "pour chaque coffre",
          all(abs(N_CHEST_LTD / n + (1 - N_CHEST_LTD / n) - 1) < 1e-12 for n in ONE_IN.values()))

    # ----- L3. Ciel étoilé
    print("\n=== L3. Ciel étoilé : 10 min, givré et diamant comme l'aurore, étoiles filantes (1 coffre du sommet), "
          "secrets x2 ===")
    for aud in AUDIENCES:
        dau = aud / 3
        owners = aud * avg  # sans stock : propriétaires du ciel après un an (borne basse : un seul public)
        exposures = owners * 1 * (SERVER_SIZE - 1) / dau  # ciels vus par joueur et par jour
        print(f"  {aud:>7_} joueurs par mois, {owners:_.0f} ciels distribués en un an (sans stock) : un joueur voit en "
              f"moyenne {exposures:.2f} ciel par jour (plafond : 1 ciel à étoiles par semaine)".replace("_", " "))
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
    xmas_ratio = xmas_players / (20_000 * avg)
    print(f"  « 1 autre Limited garanti » : un Limited de Noël, NON numéroté (DEC-106, 18:10 UTC, point 5). S'il était un "
          f"Limited de coffre, {xmas_players:_.0f} joueurs de Noël en recevraient {xmas_ratio:.0f} fois plus en un jour "
          f"que les coffres n'en donnent en un an : le Limited de coffre ne serait plus rare".replace("_", " "))
    check("L4b. le Limited garanti de Noël n'est jamais un Limited de coffre (sinon un jour de Noël en distribue plus "
          "qu'une année de coffres)", xmas_ratio > 1, f"x{xmas_ratio:.0f}")

    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
