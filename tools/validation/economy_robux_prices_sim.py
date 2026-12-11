"""Grille de prix en Robux de la boutique (PROPOSITION du 2026-12-11, docs/design/PLAN_BOUTIQUE.md §3 et §8).

Propriétaire : game-economy-designer. Décisions : DEC-134 (coffres aussi en Robux), DEC-118 (pack, VIP, ×2), DEC-107
(pack « Pionnier » 99 Robux validé), DEC-101 (pass ×2 permis). AUCUN prix n'est validé sauf le pack ; aucun produit
n'existe ; le jeu lit ses prix avec GetProductInfo (jamais ce fichier).
Usage : py -3 -I -X utf8 tools/validation/economy_robux_prices_sim.py
Python 3 standard, DÉTERMINISTE (aucun tirage). Lecture seule de la Config (EconomyShop, Monetization) et de
economy_chest_launch_sim (chances, valeur d'un coffre en minutes de vitrine). N'écrit aucun fichier.

Ce que le script vérifie :
- G : la grille (paliers, prix distincts par rayon, paniers de 400 et 800 Robux, remise réelle des lots, aucun coffre
  « piège », badge « Meilleure affaire » vrai) ;
- M : aucun multiplicateur de gains en plus de ceux déjà décidés (pass ×2, ×2 de 30 min du pack) ; l'affiche
  publicitaire tirée d'un coffre payé en Robux n'est pas un chemin rentable vers de l'argent ;
- S : pass de saison 1 (DEC-148, 299 R$ ; contenu lu dans economy_season_pass_sim, docs/design/PASS_SAISON.md) : place
  sur l'échelle, coffres et valeur de la piste dorée, pas un produit d'argent, variante sans hasard (PolicyService) ;
  V : VIP plus fourni (A5) sans ombre sur le pass ;
- E : exposition d'un joueur (coût de la garantie, coût moyen d'une Divine, plafond par jour) ;
- K : Config <-> hypothèses du script.
Hypothèse marquée : 400 Robux ~ 5 EUR (ordre de grandeur, varie selon la plateforme et le pays ; NON vérifié).
"""

from __future__ import annotations

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_chest_launch_sim as L  # noqa: E402  (aucun effet à l'import : main() n'est pas appelé)

ROOT = os.path.dirname(os.path.dirname(HERE))
MONET = os.path.join(ROOT, "src", "shared", "Config", "Monetization.luau")

# =====================================================================================================================
# PROPOSITION (miroir de PLAN_BOUTIQUE §3)
# =====================================================================================================================
# (clé, nom, rayon, prix en Robux, coffre, quantité)
PRODUCTS = [
    ("Pack", "Pack Pionnier (une fois)", "Packs", 99, None, 0),  # validé (DEC-107)
    ("Vip", "Pass VIP", "Pass", 199, None, 0),
    ("X2", "Pass Argent ×2", "Pass", 399, None, 0),
    ("Summit1", "Coffre du sommet", "Coffres", 49, "Summit", 1),
    ("Summit5", "Coffre du sommet ×5", "Coffres", 199, "Summit", 5),
    ("Glow1", "Coffre de l'aurore", "Coffres", 129, "Glow", 1),
    ("Glow5", "Coffre de l'aurore ×5", "Coffres", 499, "Glow", 5),
    ("IceKey1", "Clé de glace (Légendaire ou mieux)", "Coffres", 249, "IceKey", 1),
    # DEC-148 point 2 (2026-12-11) : pass de saison 1, 299 R$, avec la saison 1 (mise à jour 1). PROPOSITION de contenu :
    # docs/design/PASS_SAISON.md, contenu lu dans economy_season_pass_sim (section S ci-dessous).
    ("Season", "Pass de saison 1 (piste dorée)", "Pass", 299, None, 0),
]
# Section S (pass de saison) et V (VIP plus fourni, A5). Prix de REPÈRE d'un cosmétique s'il était vendu à part : jamais
# affichés (« valeur : 500 R$ » est une pratique trompeuse, PLAN_BOUTIQUE §12), servent seulement à juger le pass.
# Base : habillage de motoneige 149 R$ (PLAN_BOUTIQUE §3.1) ; le reste sur l'échelle 49 / 99 / 149 / 199 / 249.
REF_COSM = {
    "habillage de motoneige « Givre »": 149,
    "habillage « Givre », version nuit": 49,
    "traînée de givre": 99,
    "traînée de givre, version or": 49,
    "enseigne de guichet « Givre »": 99,
    "sculpture de glace de la place": 199,
    "cadre de nom « Givre » (Mythique)": 149,
    "fanions « Givre » autour de la place": 99,
    "renard polaire de la saison 1": 249,
}
VIP_ITEMS = {"titre doré et tag « VIP »": 99, "traînée dorée": 99, "habillage de motoneige « Nuit d'or »": 149}  # A5
SEASON_VALUE_MIN = 3.0          # S3 : la piste dorée vaut au moins 3 fois son prix (« donne clairement envie »)
SEASON_CHEST_BAND = (1.0, 2.5)  # S2 : coffres de la piste dorée au prix de la boutique, en multiples du prix du pass
SEASON_NOT_MONEY = 5.0          # S4 : Robux par minute de recette au moins 5 fois plus cher que le pack
PRICE = {k: p for k, _, _, p, _, _ in PRODUCTS}
TIER_BOUNDS = (25, 1_500)  # demande du créateur : paliers de 25 à 1 500 Robux environ
ROBUX_PACKS = (400, 800)  # paquets de Robux courants : un panier « rond » doit y entrer
LOT_DISCOUNT = (0.15, 0.25)  # remise d'un lot par rapport à l'unité (référence réelle : l'unité est vendue)
VALUE_SPREAD_MAX = 0.05  # Robux par minute de valeur : écart max entre coffres à l'unité (aucun coffre piège)
PACK_EQUIV_MIN = 50  # pack : 20 min de recette + 30 min de ×2 (COFFRES_V7 §17, contrôle P4 de economy_robux_shop_sim)
PACK_BEST_FACTOR = 2.0  # le pack doit rester au moins 2 fois moins cher par minute que tout coffre
# Garde-fou proposé (question 3 au créateur) : coffres payés en Robux par jour et par joueur.
DAILY_CHESTS, DAILY_KEYS = 5, 2
ALT_DAILY_CHESTS, ALT_DAILY_KEYS = 10, 4
EUR_PER_400 = 5.0  # ordre de grandeur, NON vérifié
POSTER_MIN_GAIN = 15 * 0.20  # affiche : +20 % de clients pendant 15 min = 3 min de recette
ALLOWED_MONEY = {"Pack": "×2 pendant 30 min de jeu (DEC-107)", "X2": "×2 permanent (DEC-101, DEC-107 D)"}


def read_monet():
    src = open(MONET, encoding="utf-8").read()

    def one(pattern):
        m = re.search(pattern, src)
        return float(m.group(1)) if m else None

    return dict(
        ref_minutes=one(r"\n\t\tRefMinutes = ([\d.]+)"),
        boost_minutes=one(r"\n\t\tBoostPlayMinutes = ([\d.]+)"),
        window_hours=one(r"\n\t\tWindowHours = ([\d.]+)"),
        x2=one(r"X2 = \{ Multiplier = ([\d.]+)"),
        vip=one(r"Vip = \{ MoneyFactor = ([\d.]+)"),
        permanent=one(r"Budget = \{ Permanent = ([\d.]+)"),
    )


def eur(robux):
    return robux * EUR_PER_400 / 400


def sp(n):
    """Entier avec des espaces entre les milliers (« 15 968 »)."""
    return f"{n:,.0f}".replace(",", " ")


def main():
    results = []

    def check(code, text, ok, detail=""):
        results.append(ok)
        print(f"  {'OK' if ok else 'ÉCHEC'} {code}. {text}" + (f" ({detail})" if detail else ""))

    chests, items, ice, _, _, _ = L.read_shop()
    odds = {k: chests[k]["odds"] for k in ("Summit", "Glow")}
    odds["IceKey"] = ice["IceChestOdds"]
    value = {k: L.value_min(o) for k, o in odds.items()}  # minutes de vitrine attendues par coffre
    monet = read_monet()

    print("=== G. Grille de prix (Robux) ===")
    print("  produit                              |  prix | par coffre | Robux par minute de valeur | remise")
    per_value = {}
    for key, name, _, price, chest, qty in PRODUCTS:
        if chest is None:
            print(f"  {name:<36} | {price:>5} |")
            continue
        unit = price / qty
        per_value[key] = price / (qty * value[chest])
        single = PRICE[key[:-1] + "1"] if qty > 1 else price
        disc = 1 - unit / single
        print(f"  {name:<36} | {price:>5} | {unit:>10.1f} | {per_value[key]:>26.2f} | "
              + (f"-{disc * 100:.0f} %" if qty > 1 else "référence"))
    prices = [p for _, _, _, p, _, _ in PRODUCTS]
    check("G1", f"tous les prix entre {TIER_BOUNDS[0]} et {TIER_BOUNDS[1]} Robux et finissant par 9 (prix courants)",
          all(TIER_BOUNDS[0] <= p <= TIER_BOUNDS[1] and p % 10 == 9 for p in prices), f"{min(prices)} à {max(prices)}")
    by_shelf = {}
    for _, _, shelf, price, _, _ in PRODUCTS:
        by_shelf.setdefault(shelf, []).append(price)
    check("G2", "aucun prix répété dans un même rayon (chaque marche de l'échelle se voit)",
          all(len(v) == len(set(v)) for v in by_shelf.values()), str(by_shelf))
    b1 = PRICE["Pack"] + PRICE["Vip"] + PRICE["Summit1"]
    b2 = PRICE["Pack"] + PRICE["Vip"] + PRICE["X2"]
    check("G3", "paniers : pack + VIP + 1 coffre du sommet tient dans 400 Robux ; le pass ×2 seul aussi ; pack + VIP + "
          "×2 tient dans 800", b1 <= ROBUX_PACKS[0] and PRICE["X2"] <= ROBUX_PACKS[0] and b2 <= ROBUX_PACKS[1],
          f"{b1} ; {PRICE['X2']} ; {b2}")
    discs = {k: 1 - PRICE[k] / (5 * PRICE[k[:-1] + "1"]) for k in ("Summit5", "Glow5")}
    check("G4", "lots de 5 : remise réelle de 15 à 25 % par rapport à l'unité (jamais un faux prix barré)",
          all(LOT_DISCOUNT[0] <= d <= LOT_DISCOUNT[1] for d in discs.values()),
          ", ".join(f"{k} -{d * 100:.1f} %" for k, d in discs.items()))
    singles = {k: v for k, v in per_value.items() if k.endswith("1")}
    spread = max(singles.values()) / min(singles.values()) - 1
    check("G5", "à l'unité, le Robux achète la même valeur dans chaque coffre (aucun coffre piège)",
          spread <= VALUE_SPREAD_MAX, f"écart {spread * 100:.1f} %, " + ", ".join(f"{k} {v:.2f}" for k, v in singles.items()))
    best = min(per_value, key=per_value.get)
    check("G6", "badge « Meilleure affaire » des coffres = lot de 5 de l'aurore, et c'est vrai (moins de Robux par "
          "minute de valeur que tout autre coffre)", best == "Glow5", f"{best} {per_value[best]:.2f}")
    glow_min = L.CHEST_MIN["Glow"]  # prix en € du coffre de l'aurore : 20 min de recette (début de palier)
    pack_rate, glow_rate = PRICE["Pack"] / PACK_EQUIV_MIN, PRICE["Glow5"] / (5 * glow_min)
    check("G7", "le pack reste le meilleur prix de la boutique : Robux par minute de recette au moins 2 fois plus bas "
          "que le coffre le moins cher", glow_rate / pack_rate >= PACK_BEST_FACTOR,
          f"pack {pack_rate:.2f} ; aurore en lot {glow_rate:.2f} ; ×{glow_rate / pack_rate:.1f}")

    print("\n=== M. Multiplicateurs de gains ===")
    money = [k for k, _, _, _, _, _ in PRODUCTS if k in ALLOWED_MONEY]
    check("M1", "seuls le pack et le pass ×2 touchent la recette ; aucun nouveau facteur vendu (ni ×3, ni VIP payant, "
          "ni boost ×3 à ×5)", money == ["Pack", "X2"], "; ".join(f"{k} : {ALLOWED_MONEY[k]}" for k in money))
    p_epic = odds["Glow"]["Epic"] / sum(odds["Glow"].values())
    p_poster = p_epic / items["Epic"]
    cost_poster = (PRICE["Glow5"] / 5) / p_poster
    per_min = cost_poster / POSTER_MIN_GAIN
    check("M2", "affiche publicitaire (+20 % de clients, 15 min) tirée d'un coffre payé en Robux : au moins 100 fois "
          "plus chère par minute de recette que le pack (aucun chemin rentable vers de l'argent)",
          per_min >= 100 * pack_rate, f"1 affiche tous les {1 / p_poster:.0f} coffres ≈ {sp(cost_poster)} Robux, soit "
          f"{sp(per_min)} Robux par minute de recette ; pack {pack_rate:.2f}")

    print("\n=== S. Pass de saison 1 (DEC-148, PASS_SAISON.md) et V. VIP plus fourni (A5) ===")
    import io
    from contextlib import redirect_stdout
    with redirect_stdout(io.StringIO()):
        import economy_season_pass_sim as SP  # contenu des pistes (lecture seule)
    season = PRICE["Season"]
    gs = SP.gold_summary()
    unit = {"Summit": PRICE["Summit1"], "Glow": PRICE["Glow1"], "IceKey": PRICE["IceKey1"]}
    chest_r = sum(unit[c] for c in gs["chests"])
    r_per_vmin = sum(singles.values()) / len(singles)  # Robux par minute de vitrine, coffres à l'unité
    craft = SP.craft_shards()
    shard_r = gs["shards"] * L.REF_VALUE_MIN["Legendary"] / craft["Legendary"] * r_per_vmin
    money_min = gs["party_min"] + sum(SP.C.CHEST_MONEY[c] for c in gs["chests"])  # Fête ×2 : 1 min de Fête = 1 min
    party_r = gs["party_min"] * pack_rate
    missing = [nm for nm in gs["cosm"] if nm not in REF_COSM]
    cosm_r = sum(REF_COSM.get(nm, 0) for nm in gs["cosm"])
    total = chest_r + cosm_r + shard_r + party_r
    print(f"  piste dorée : {len(gs['chests'])} coffres = {chest_r} R$ au prix de la boutique ; {len(gs['cosm'])} "
          f"cosmétiques exclusifs = {cosm_r} R$ (repères) ; {gs['shards']} éclats ≈ {shard_r:.0f} R$ ; Fêtes "
          f"{gs['party_min']:.0f} min ≈ {party_r:.0f} R$ ; total ≈ {total:.0f} R$ = {total / season:.1f} × {season} R$")
    check("S1", "pass de saison : prix courant (fin en 9), entre le VIP et le pass ×2 sur l'échelle du rayon Pass",
          season % 10 == 9 and PRICE["Vip"] < season < PRICE["X2"], f"{PRICE['Vip']} < {season} < {PRICE['X2']}")
    check("S2", f"coffres de la piste dorée au prix de la boutique : entre {SEASON_CHEST_BAND[0]:g} et "
          f"{SEASON_CHEST_BAND[1]:g} fois le prix du pass (assez pour donner envie, pas au point de faire paraître la "
          "boutique chère)", SEASON_CHEST_BAND[0] * season <= chest_r <= SEASON_CHEST_BAND[1] * season,
          f"{chest_r} R$ = {chest_r / season:.2f} ×")
    check("S3", f"valeur de la piste dorée >= {SEASON_VALUE_MIN:g} fois son prix, et les cosmétiques exclusifs seuls >= "
          "son prix (le pass n'est pas qu'un lot de coffres) ; chaque cosmétique a un prix de repère",
          total >= SEASON_VALUE_MIN * season and cosm_r >= season and not missing,
          f"{total / season:.1f} × ; cosmétiques {cosm_r} R$" + (f" ; sans repère : {missing}" if missing else ""))
    check("S4", f"le pass n'est pas un produit d'argent : Robux par minute de recette au moins {SEASON_NOT_MONEY:g} fois "
          "plus cher que le pack", season / money_min >= SEASON_NOT_MONEY * pack_rate,
          f"{money_min:.1f} min de recette (Fêtes + bonus attendu des coffres) ; {season / money_min:.1f} R$ par minute "
          f"contre {pack_rate:.2f} pour le pack")
    fx = SP.fixed_ratio()
    check("S5", "joueur restreint (PolicyService) : chaque coffre doré a une variante SANS HASARD (éclats d'un objet de la "
          "rareté du nom, au choix) qui vaut 0,8 à 1,25 fois le coffre ; aucun chocolat, aucun boost ×3+ dans la piste "
          "dorée", all(0.8 <= v[0] <= 1.25 for v in fx.values()) and gs["cocoa"] == 0 and not gs["boosts"],
          ", ".join(f"{k} {v[0]:.2f}" for k, v in fx.items()))
    vip_r = sum(VIP_ITEMS.values())
    check("V1", "VIP plus fourni (A5) : cosmétique seulement (facteur d'argent 1, aucun coffre ni boost), aucun objet "
          "commun avec le pass, et ses repères restent sous la moitié des cosmétiques du pass (il ne lui fait pas "
          "d'ombre) ; le VIP reste sous le pass en prix", monet["vip"] == 1 and not set(VIP_ITEMS) & set(gs["cosm"])
          and vip_r < cosm_r / 2 and PRICE["Vip"] < season, f"VIP {vip_r} R$ de repères contre {cosm_r} R$")

    print("\n=== E. Exposition d'un joueur (public jeune) ===")
    pity = dict(chests["Glow"]["pity"])
    nth = pity["Divine"]
    p_div = odds["Glow"]["Divine"] / sum(odds["Glow"].values())
    mean_div = (1 - (1 - p_div) ** nth) / p_div  # nombre moyen de coffres jusqu'à la 1re Divine, garantie comprise
    worst = (nth // 5) * PRICE["Glow5"] + (nth % 5) * PRICE["Glow1"]
    mean_cost = mean_div * PRICE["Glow5"] / 5
    p_key = odds["IceKey"]["Divine"] / sum(odds["IceKey"].values())
    print(f"  Divine garantie au {nth}e coffre de l'aurore : au pire {worst} Robux (≈ {eur(worst):.0f} €) ; en moyenne "
          f"{mean_div:.1f} coffres ≈ {mean_cost:.0f} Robux (≈ {eur(mean_cost):.0f} €)")
    print(f"  clé de glace : Divine {p_key * 100:.1f} % par clé, sans garantie ; en moyenne {1 / p_key:.1f} clés ≈ "
          f"{PRICE['IceKey1'] / p_key:.0f} Robux (≈ {eur(PRICE['IceKey1'] / p_key):.0f} €)")
    one_divine = 1 / (p_div / items["Divine"])
    print(f"  UNE Divine précise (1 sur {items['Divine']}) : en moyenne {one_divine:.0f} coffres de l'aurore ≈ "
          f"{sp(one_divine * PRICE['Glow5'] / 5)} Robux (≈ {eur(one_divine * PRICE['Glow5'] / 5):.0f} €)")
    ltd = L.LTD_ONE_IN["Glow"]
    print(f"  plus tard, un Limited de coffre précis (1 sur {sp(ltd)}) : ≈ {sp(ltd * PRICE['Glow5'] / 5)} Robux "
          f"(≈ {sp(eur(ltd * PRICE['Glow5'] / 5))} €) : à ne JAMAIS laisser sans plafond")

    def day_max(n, keys):
        rest = n - keys
        return keys * PRICE["IceKey1"] + max(rest * PRICE["Glow1"], (rest // 5) * PRICE["Glow5"])

    for label, n, keys in (("proposé", DAILY_CHESTS, DAILY_KEYS), ("variante", ALT_DAILY_CHESTS, ALT_DAILY_KEYS)):
        d = day_max(n, keys)
        print(f"  plafond {label} : {n} coffres Robux par jour dont {keys} clés : au plus {d} Robux par jour "
              f"(≈ {eur(d):.0f} €), {sp(28 * d)} sur 28 jours (≈ {eur(28 * d):.0f} €)")
    check("E1", "la garantie a un coût maximal connu et affichable (Divine au 30e coffre de l'aurore)",
          worst == 6 * PRICE["Glow5"], f"{worst} Robux")
    check("E2", "plafond proposé : une journée ne dépasse pas 1 000 Robux de coffres",
          day_max(DAILY_CHESTS, DAILY_KEYS) <= 1_000, f"{day_max(DAILY_CHESTS, DAILY_KEYS)} Robux")
    check("E3", "avec le plafond proposé, la Divine garantie demande au moins 6 jours (jamais une seule séance)",
          nth / DAILY_CHESTS >= 6, f"{nth / DAILY_CHESTS:.0f} jours")

    print("\n=== K. Config <-> hypothèses ===")
    check("K1", "Monetization.Pack : 20 min de recette, ×2 de 30 min, fenêtre de 7 jours réels (168 h, DEC-135)",
          (monet["ref_minutes"], monet["boost_minutes"], monet["window_hours"]) == (20, 30, 168)
          and monet["ref_minutes"] + monet["boost_minutes"] == PACK_EQUIV_MIN, str(monet))
    check("K2", "Monetization : pass ×2 = 2, VIP sans effet d'argent (1), budget des permanents 2,20 (plein)",
          (monet["x2"], monet["vip"], monet["permanent"]) == (2, 1, 2.2))
    check("K3", "EconomyShop : chances du sommet, de l'aurore et de la clé de glace lues dans la Config ; Divine "
          "garantie au 30e coffre de l'aurore", sum(odds["Summit"].values()) == 10_000
          and sum(odds["Glow"].values()) == 10_000 and sum(odds["IceKey"].values()) == 4_200 and nth == 30,
          ", ".join(f"{k} {v:.2f} min" for k, v in value.items()))
    src = open(L.SHOP, encoding="utf-8").read()
    # DEC-156 point 4 (créateur, 2026-12-11) : 3 Limited de coffre dès la sortie. Leur valeur n'entre pas dans les
    # prix Robux (aucun éclat, jamais vendus) : la ligne E « Limited » reste hors du calcul.
    ltd = re.search(r"ChestLimitedIds = table\.freeze\(\{([^}]*)\}", src)
    check("K4", "EconomyShop.ChestLimitedIds = les 3 Limited de DEC-156 (comète de glace, planche étoile filante, ciel "
          "étoilé) ; hors de la valeur des coffres", ltd is not None and sorted(re.findall(r'"(\w+)"', ltd.group(1)))
          == ["LtdBoardShootingStar", "LtdCometIce", "LtdSkyStars"])

    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'ÉCHECS'} ({sum(results)}/{len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
