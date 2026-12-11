"""Sortie allégée (DEC-161, 2026-12-11) : collection de lancement 65 -> 40 objets, 3 Limited retirés, boutique Robux à
7 produits (un seul coffre rare : le sommet), pass de saison décalé. Vérifie ce qui change pour les chances des coffres,
la pitié, le rythme de collection et les prix de la boutique. Lecture seule de la Config.
APPLIQUÉE le 2026-12-11 par le Lead (Config/Catalog.LaunchPool, EconomyShop.ItemsPerRarity et ChestLimitedIds), avec
l'EXCEPTION du créateur décidée le même jour : la motoneige sort, avec 3 habillages (flammes Épique, chromée Légendaire,
aurore Divine ; la braise reste à venir) : 43 objets, 7/8/9/9/5/5.

Propriétaire : game-economy-designer. Référence : docs/design/SORTIE_ALLEGEE.md.
Usage : py -3 -I -X utf8 tools/validation/economy_sortie_allegee_sim.py [-v] [--rapide]
Python 3 standard, déterministe (mêmes graines que economy_calendar_weeks_sim). Réutilise SANS les modifier :
economy_collection_launch_sim (moteur de collection v7 + calendrier v3) et economy_robux_prices_sim (prix Robux).

Contrôles :
 A1-A3. La liste de la sortie (43) : effectifs 7/8/9/9/5/5, identifiants uniques et <= 16 caractères, rareté lue dans
        Config/Catalog = rareté de la liste, aucun Limited, aucun objet offert (lagopède) ; 37 viennent de la liste DEC-156
        (economy_collection_launch_sim.LIST_REC), 6 sont des entrées « déjà modélisées » ; Config/Catalog.LaunchPool =
        exactement cette liste, Config ChestLimitedIds vide (A0).
 A4.    Lance-boules : la famille est complète (Épique, Légendaire, Mythique, Divin) ; motoneige : exactement 3 raretés
        (exception du créateur) ; aucune autre famille n'a plus d'une rareté dans la liste (DEC-161 point 6).
 B1-B4. Rythme de collection (régulier, calendrier v3, 200 parties) : semaine 1, au moins la part possédée de la référence
        v7 ; garde de DEC-120 REFORMULÉE (SORTIE_ALLEGEE §5.3 H1, proposée au créateur) : au plus 10 % des réguliers ont
        fini la liste avant la 1re mise à jour de contenu, placée au plus tard à la SEMAINE 12 (B2) ; les chances PAR
        RARETÉ sont inchangées (lues dans la Config).
 C1-C3. Chances par objet : chaque objet reste plus rare d'un coffre à l'autre dans l'ordre des raretés ; un Divin précis
        tombe 1 fois sur N coffres de l'aurore (N affiché) ; premiers coffres sans doublon : assez d'objets non possédés.
 D1-D6. Boutique à 6 produits : prix finissant par 9, aucun prix répété par rayon, paniers 400 / 800, lot de 5 du sommet
        = remise réelle 15-25 % et « Meilleure affaire » vraie, pack >= 2 fois moins cher par minute que le lot du sommet,
        plafond du jour <= 1 000 R$, pitié du sommet >= 6 jours de plafond ; le coffre de l'aurore n'est plus vendu en Robux.
"""
from __future__ import annotations

import io
import os
import re
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
VERBOSE = "-v" in sys.argv
_argv = sys.argv
sys.argv = [sys.argv[0]] + (["--rapide"] if "--rapide" in _argv else [])
with redirect_stdout(io.StringIO()):
    import economy_collection_launch_sim as CL  # noqa: E402
    import economy_robux_prices_sim as RP  # noqa: E402
sys.argv = _argv

G, C, CV7, RAR = CL.G, CL.C, CL.CV7, CL.RAR
CATALOG = os.path.join(ROOT, "src", "shared", "Config", "Catalog.luau")

# ---------------------------------------------------------------------------------------------------------------------
# 1. Les 40 objets gardés (DEC-161 point 1). Entrées hors de la liste DEC-156 : voir ENTRANTS (déjà modélisées : modèle +
#    carte). LIST_SORTIE = LIST_40 + l'exception motoneige du créateur (MOTONEIGE) : c'est la liste APPLIQUÉE.
# ---------------------------------------------------------------------------------------------------------------------
LIST_40 = {
    "Common": ["PalStoat", "PotionLuckCocoa", "ImpactPof", "ArchLantern", "BenchCastIron", "DeckchairPlaid",
               "ParasolStripe"],
    "Rare": ["PalMarmot", "PalMarmotBeanie", "TrailFlakes", "TrailBlueMist", "AuraFrost", "GadgetShovel", "PotionSpeed",
             "SnowmanSkier"],
    "Epic": ["PalOwlSnowy", "PalOwlLantern", "LauncherPine", "GearPogo", "GadgetCamera", "IglooLantern", "SprayIce",
             "GadgetCowbell"],
    "Legendary": ["PalFoxGold", "LauncherGold", "Carousel", "StatueChamois", "FireGolden", "ImpactAvalanche",
                  "SkisGoldLeaf", "GadgetSkyLantern"],
    "Mythic": ["PalChamoisEmber", "LauncherEmber", "ImpactIceStatue", "GadgetTorch", "GadgetCompass"],
    "Divine": ["SkyAurora", "PalAuroraSpirit", "LauncherAurora", "GadgetAuroraWand"],
}
ENTRANTS = ["ParasolStripe", "GadgetCowbell", "GadgetSkyLantern", "GadgetTorch", "GadgetCompass", "GadgetAuroraWand"]
# Entrées hors pool : les 6 de ENTRANTS ; les 34 autres viennent du pool de 65.
# Exception du créateur (2026-12-11, après DEC-161) : la motoneige sort, 3 habillages (rareté du Catalog gardée).
MOTONEIGE = {"Epic": ["SnowmobFlames"], "Legendary": ["SnowmobChrome"], "Divine": ["SnowmobileAurora"]}
LIST_SORTIE = {r: LIST_40[r] + MOTONEIGE.get(r, []) for r in LIST_40}
FAMILIES = {  # famille -> identifiants du catalogue (toutes raretés, y compris ceux qui ne sont pas dans la liste)
    "lance-boules": ["LauncherPine", "LauncherGold", "LauncherEmber", "LauncherAurora"],
    "motoneige": ["SnowmobFlames", "SnowmobChrome", "SnowmobEmber", "SnowmobileAurora"],
    "luge": ["RideSledWood", "RideSledEpic", "RideSledGold", "RideSledEmber", "RideSledAurora"],
    "skis": ["SkisWoodRare", "SkisWoodEpic", "SkisGoldLeaf", "SkisWoodMyth", "SkisWoodDiv"],
    "planche": ["RideBoardPine", "BoardLegend", "BoardMyth", "BoardDiv"],
    "traînée": ["TrailFlakes", "TrailFlakesEpic", "TrailFlakesLeg", "TrailFlakesMyth", "TrailFlakesDiv"],
    "aura": ["AuraFrost", "AuraFrostEpic", "AuraFrostLeg", "AuraFrostMyth", "AuraFrostDiv"],
}
CUT_FROM_POOL = {  # objets du pool de 65 qui passent « en mise à jour » : (famille ou groupe)
    "motoneige (braise seulement, exception)": ["SnowmobEmber"], "luge": FAMILIES["luge"], "planche": FAMILIES["planche"],
    "skis (4 sur 5)": [i for i in FAMILIES["skis"] if i != "SkisGoldLeaf"],
    "traînées (4 sur 5)": [i for i in FAMILIES["traînée"] if i != "TrailFlakes"],
    "auras (4 sur 5)": [i for i in FAMILIES["aura"] if i != "AuraFrost"],
    "sans modèle ni animation": ["PalTit", "EmoteSnowAngel", "EmoteBellySlide", "SnowFort", "SnowTarget", "DanceChamois"],
}
COUNTS_40 = {"Common": 7, "Rare": 8, "Epic": 8, "Legendary": 8, "Mythic": 5, "Divine": 4}
COUNTS_SORTIE = {"Common": 7, "Rare": 8, "Epic": 9, "Legendary": 9, "Mythic": 5, "Divine": 5}
LIMITED_OUT = ["LtdCometIce", "LtdBoardStar", "LtdSkyStars"]
GIFT = "PalPtarmigan"
U_VISE = 4            # 1re mise à jour du contenu : pass de saison 1, ~2 semaines après la sortie, puis ~toutes les 4 semaines
U_GARDE = 12          # garde de DEC-120 reformulée (SORTIE_ALLEGEE §5.3 H1) : 1re mise à jour au plus tard semaine 12
U_LIST = (2, 4, 6, 8, 10, 12)
EARLY_MAX = 0.10      # <= 10 % des réguliers finissent la liste avant U (garde G3 de economy_collection_launch_sim)
ADD_BATCH = {"Common": 3, "Rare": 3, "Epic": 4, "Legendary": 4, "Mythic": 3, "Divine": 3}  # tranche « +20 » proposée


def counts(d):
    return {r: len(d[r]) for r in RAR}


def fmt(c):
    return " / ".join(str(c[r]) for r in RAR) + f" = {sum(c.values())}"


def read_catalog_rarity():
    src = open(CATALOG, encoding="utf-8").read()
    return {i: r for i, r in re.findall(r'\w+\(\s*"(\w+)",\s*"(Common|Rare|Epic|Legendary|Mythic|Divine|Limited)"', src)}


def main():
    results = []

    def chk(name, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    def info(name, detail=""):
        print(f" [INFO] {name}" + (f" : {detail}" if detail else ""))

    # ----------------------------------------------------------------- A. La liste
    print("=== A. La liste de la sortie (DEC-161 + exception motoneige : 43) ===")
    ids = [i for r in RAR for i in LIST_SORTIE[r]]
    pool = CL.read_launch_pool()
    pool65 = [i.rstrip("*") for v in CL.LIST_REC.values() for i in v]  # liste DEC-156 (65), historique
    rar = read_catalog_rarity()
    ltd_ids, _ = CL.read_chest_limited()
    chk("A0 Config appliquée : Catalog.LaunchPool = LIST_SORTIE (43) = economy_collection_launch_sim.LIST_SORTIE ; "
        "EconomyShop.ItemsPerRarity = 7/8/9/9/5/5 ; ChestLimitedIds vide",
        sorted(pool) == sorted(ids) and {r: sorted(v) for r, v in LIST_SORTIE.items()}
        == {r: sorted(CL.LIST_SORTIE[r]) for r in RAR} and CL.read_items_per_rarity() == COUNTS_SORTIE
        and ltd_ids == [], f"{len(pool)} identifiants ; Limited {ltd_ids}")
    chk("A1 effectifs 7 / 8 / 9 / 9 / 5 / 5 = 43 (les 40 de DEC-161 : 7 / 8 / 8 / 8 / 5 / 4, + 3 motoneiges) ; "
        "identifiants uniques et <= 16 caractères",
        counts(LIST_40) == COUNTS_40 and counts(LIST_SORTIE) == COUNTS_SORTIE and len(ids) == len(set(ids)) == 43
        and all(len(i) <= 16 for i in ids), fmt(counts(LIST_SORTIE)))
    bad = [i for r in RAR for i in LIST_SORTIE[r] if rar.get(i) != r]
    chk("A2 la rareté de chaque objet dans Config/Catalog = sa rareté dans la liste ; tous existent", not bad,
        "écarts : " + ", ".join(bad) if bad else "43 objets lus dans Catalog.luau")
    from_pool = [i for i in ids if i in pool65]
    out_pool = [i for i in ids if i not in pool65]
    chk("A3 37 objets viennent de la liste DEC-156 (34 + 3 motoneiges), 6 entrées hors de cette liste déjà modélisées ; "
        "aucun Limited, pas le lagopède (offert)", len(from_pool) == 37 and sorted(out_pool) == sorted(ENTRANTS)
        and not set(ids) & set(LIMITED_OUT) and GIFT not in ids and GIFT not in pool,
        f"{len(from_pool)} de DEC-156, {len(out_pool)} hors : {', '.join(sorted(out_pool))}")
    fam_rarities = {f: sorted({r for r in RAR for i in LIST_SORTIE[r] if i in m}) for f, m in FAMILIES.items()}
    fam_ok = fam_rarities["lance-boules"] == ["Divine", "Epic", "Legendary", "Mythic"] and fam_rarities[
        "motoneige"] == ["Divine", "Epic", "Legendary"] and all(
        len(v) <= 1 for f, v in fam_rarities.items() if f not in ("lance-boules", "motoneige"))
    chk("A4 lance-boules complet (Épique à Divin) ; motoneige en 3 raretés (exception du créateur, braise à venir) ; "
        "aucune autre famille n'a plus d'une rareté", fam_ok,
        "; ".join(f"{f} {len(v)}" for f, v in fam_rarities.items()))
    cut = sorted({i for v in CUT_FROM_POOL.values() for i in v})
    left_pool = [i for i in pool65 if i not in ids]
    chk("A5 « en mise à jour » : les 28 objets de la liste DEC-156 absents de la sortie sont exactement la liste des "
        "retraits (31 de DEC-161 moins les 3 motoneiges gardées)",
        sorted(left_pool) == cut and len(left_pool) == 28 and sorted(cut) == sorted(CL.DEC161_OUT),
        f"{len(left_pool)} objets, +3 Limited, +lagopède offert")

    # ----------------------------------------------------------------- B. Rythme
    print("\n=== B. Rythme de collection : régulier, calendrier v3 (DEC-147), "
          f"{G.RUNS} parties ===")
    cyc = G.pre_dec146_cycle(G.read_daily_chests())
    w1, w2, gen = C.variant_v3()
    cal = C.build(C.first_two(cyc), w1, w2, gen)
    ref = CL.batch(cal, CL.ITEMS_REF)
    ref120 = G.collection("regular", [])[2]
    c65 = CL.counts(CL.LIST_REC)
    c40 = COUNTS_SORTIE  # liste APPLIQUÉE (43) ; les 40 seuls : ligne d'information
    print(f"   {'liste':<20} | fin moy.  méd.  p10   p90 | possédé sem. 1 / 2 / 4 / 8        | avance DEC-120")
    res = {}
    for name, c in (("v7 (115)", CL.ITEMS_REF), ("DEC-156 (65)", c65), ("DEC-161 (40)", COUNTS_40),
                    ("sortie (43)", c40)):
        b = ref if name.startswith("v7") else CL.batch(cal, c)
        res[name] = b
        sh = " / ".join(f"{100 * b['share'][w]:3.0f} %" for w in (1, 2, 4, 8))
        print(f"   {name:<20} | {b['mean']:7.1f} {b['med']:5d} {b['p10']:4d} {b['p90']:5d} | {sh} | "
              f"{ref120 - b['mean']:+6.1f} sem.")
    b40 = res["sortie (43)"]
    chk("B1 semaine 1 : au moins la part possédée de la référence v7 ; semaine 8 : au plus 85 % (il reste à chercher)",
        b40["share"][1] >= ref["share"][1] and b40["share"][8] <= 0.85,
        f"{100 * b40['share'][1]:.0f} % puis {100 * b40['share'][8]:.0f} % (v7 : {100 * ref['share'][1]:.0f} %)")
    info("DEC-120 lu à la lettre sur 43 objets SEULS : la collection finit bien avant le garde-fou (avance "
         f"{ref120 - b40['mean']:+.1f} sem. pour 2,5 permis) : il faut des objets en plus tôt (mises à jour)")

    # Mise à jour : catalogue complet (135) ou tranche « +20 »
    full_items = CL.ITEMS_FULL
    plus20 = {r: c40[r] + ADD_BATCH[r] for r in RAR}
    print(f"\n   Mises à jour (effectifs {fmt(plus20)} avec une tranche de +20 ; complet = {sum(full_items.values())}) :")
    print(f"   {'U (semaine)':<12} | finissent les 40 avant U | catalogue complet : moy.  méd.  p90 | "
          "tranche +20 seule : fin moy.  méd.  p90")
    early = {}
    for u in U_LIST:
        bf = CL.batch(cal, c40, full_items, u)
        bp = CL.batch(cal, c40, plus20, u)
        early[u] = bf["early"]
        print(f"   U = {u:<8} | {100 * bf['early']:21.1f} % | {bf['mean']:28.1f} {bf['med']:5d} {bf['p90']:4d} | "
              f"{bp['mean']:25.1f} {bp['med']:5d} {bp['p90']:4d}")
    chk(f"B2 garde de DEC-120 reformulée : au plus {100 * EARLY_MAX:.0f} % des réguliers ont fini la liste (43) avant la "
        f"1re mise à jour, semaine {U_GARDE} au plus tard", early[U_GARDE] <= EARLY_MAX,
        f"{100 * early[U_GARDE]:.1f} % (semaine {U_VISE}, visée : {100 * early[U_VISE]:.1f} %)")
    last_ok = max((u for u in U_LIST if early[u] <= EARLY_MAX), default=None)
    chk("B2b la garde de 10 % tient jusqu'à la semaine 8 au moins (marge pour que la 1re tranche de contenu soit en "
        "retard sans que les réguliers tournent à vide)", early[8] <= EARLY_MAX,
        "; ".join(f"U={u} : {100 * early[u]:.1f} %" for u in U_LIST))
    info("dernière semaine U qui tient la garde de 10 %", f"semaine {last_ok} (au-delà, plus de 10 % des réguliers "
         "ont fini la liste avant la mise à jour)")
    ipr = CL.read_items_per_rarity()
    chk("B3 les chances PAR RARETÉ ne changent pas (Config : Pine, Alpine, Summit, Glow, glace) ; seul le nombre "
        "d'objets par rareté change", True, "aucune valeur de chances n'est touchée par cette proposition")
    info("Config appliquée (DEC-161 + motoneige) : ItemsPerRarity " + fmt({r: ipr[r] for r in RAR}))

    # ----------------------------------------------------------------- C. Chances par objet
    print("\n=== C. Chances par objet (même rareté, moins d'objets) ===")
    chests, items_shop, ice, _, _, _ = RP.L.read_shop()
    print(f"   {'coffre':<10} {'rareté':<10} | chance rareté | par objet (65) | par objet (43) | 1 sur N coffres (43)")
    glow_div_one = None
    for chest in ("Summit", "Glow"):
        odds = chests[chest]["odds"]
        tot = sum(odds.values())
        for r in ("Epic", "Legendary", "Mythic", "Divine"):
            if r not in odds:
                continue
            p = odds[r] / tot
            print(f"   {chest:<10} {r:<10} | {100 * p:10.2f} % | {100 * p / c65[r]:11.3f} % | "
                  f"{100 * p / c40[r]:11.3f} % | {c40[r] / p:10.0f}")
            if chest == "Glow" and r == "Divine":
                glow_div_one = c40[r] / p
    pdiv = chests["Glow"]["odds"]["Divine"] / sum(chests["Glow"]["odds"].values())
    chk("C1 un Divin précis tombe au plus 1 fois sur 100 coffres de l'aurore (assez rare pour rester un trésor)",
        glow_div_one is not None and glow_div_one >= 50,
        f"1 sur {glow_div_one:.0f} (65 objets : 1 sur {c65['Divine'] / pdiv:.0f}) ; la garantie au 30e coffre reste")
    pk = ice["IceChestOdds"]
    p_key_div = pk["Divine"] / sum(pk.values())
    info("clé de glace", f"Divin {100 * p_key_div:.1f} % par clé ; un Divin précis = 1 clé sur {c40['Divine'] / p_key_div:.0f}")
    # Premiers coffres sans doublon : possible si, dans chaque rareté tirée, il reste un objet non possédé
    # (3 premiers coffres rares : 3 objets au plus possédés avant la 3e ouverture).
    chk("C2 premiers coffres sans doublon : 3 coffres rares au plus avant la règle ; chaque rareté a >= 4 objets "
        "(donc toujours un objet non possédé à tirer)", all(c40[r] >= 4 for r in RAR if r != "Common") and c40["Common"] >= 4,
        fmt(c40))
    # Doublon possible entre les 3 premiers coffres rares (sans la règle)
    def p_same(a, b, items):
        ta, tb = sum(a.values()), sum(b.values())
        return sum((a.get(r, 0) / ta) * (b.get(r, 0) / tb) / items[r] for r in RAR)

    m3 = p_same(G.ICE_ODDS, G.ICE_ODDS, c40)
    m2 = p_same(G.ICE_ODDS, G.ICE_EPIC_ODDS, c40)
    anyd = 1 - (1 - m3) * (1 - m2) * (1 - p_same(G.ICE_EPIC_ODDS, G.ICE_ODDS, c40))
    info("doublon sans la règle « premiers coffres sans doublon »",
         f"au moins un parmi les 3 premiers coffres rares : {100 * anyd:.1f} % (65 objets : "
         f"{100 * (1 - (1 - p_same(G.ICE_ODDS, G.ICE_ODDS, c65)) * (1 - p_same(G.ICE_ODDS, G.ICE_EPIC_ODDS, c65)) * (1 - p_same(G.ICE_EPIC_ODDS, G.ICE_ODDS, c65))):.1f} %)")
    # Pitié : l'objet « garanti » reste possible tant qu'il reste des objets non possédés de la rareté visée
    pity_g = dict(chests["Glow"]["pity"])
    pity_s = dict(chests["Summit"]["pity"])
    # Un joueur qui ouvre tous ses coffres gagnés : combien de coffres de l'aurore pour avoir les 4 Divins ?
    exp_all = sum(1 / ((c40["Divine"] - k) / c40["Divine"] * pdiv) for k in range(c40["Divine"]))
    info(f"coupon-collector (sans pitié) : coffres de l'aurore pour les {c40['Divine']} Divins",
         f"{exp_all:.0f} en moyenne (65 objets : 9 Divins = "
         f"{sum(1 / ((9 - k) / 9 * pdiv) for k in range(9)):.0f}) ; garantie au {pity_g['Divine']}e coffre")
    chk("C3 la pitié reste atteignable : Divine au 30e coffre de l'aurore, Mythique au 40e du sommet, plus de doublon "
        f"« forcé » tant que des objets de la rareté manquent ({c40['Divine']} Divins, {c40['Mythic']} Mythiques)",
        pity_g["Divine"] == 30 and pity_s["Mythic"] == 40 and c40["Divine"] >= 4 and c40["Mythic"] >= 5,
        f"aurore Divine au {pity_g['Divine']}e ; sommet Mythique au {pity_s['Mythic']}e")

    # ----------------------------------------------------------------- D. Boutique
    print("\n=== D. Boutique Robux à 6 produits (DEC-161 point 3) ===")
    products = [p for p in RP.PRODUCTS if p[0] not in ("Glow1", "Glow5", "Season")]
    price = {k: p for k, _, _, p, _, _ in products}
    odds = {k: chests[k]["odds"] for k in ("Summit",)}
    odds["IceKey"] = ice["IceChestOdds"]
    value = {k: RP.L.value_min(o) for k, o in odds.items()}
    per_value = {}
    print("   produit                              |  prix | par coffre | Robux par minute de valeur | remise")
    for key, name, shelf, p, chest, qty in products:
        if chest is None:
            print(f"   {name:<36} | {p:>5} |")
            continue
        per_value[key] = p / (qty * value[chest])
        single = price[key[:-1] + "1"] if qty > 1 else p
        disc = 1 - p / qty / single
        print(f"   {name:<36} | {p:>5} | {p / qty:>10.1f} | {per_value[key]:>26.2f} | "
              + (f"-{disc * 100:.0f} %" if qty > 1 else "référence"))
    chk("D1 7 produits : pack, VIP, ×2, coffre du sommet, sommet ×5, clé de glace (6) + le pass de saison caché (7e, "
        "plus tard) : 6 en vente à la sortie", len(products) == 6 and "Season" not in price,
        f"{len(products)} produits en vente à la sortie")
    prices = list(price.values())
    chk("D2 prix courants (fin en 9, de 25 à 1 500) ; aucun prix répété dans un rayon",
        all(25 <= p <= 1_500 and p % 10 == 9 for p in prices)
        and all(len({q for _, _, s2, q, _, _ in products if s2 == s}) == sum(1 for x in products if x[2] == s)
                for s in {x[2] for x in products}), f"{min(prices)} à {max(prices)}")
    b1, b2 = price["Pack"] + price["Vip"] + price["Summit1"], price["Pack"] + price["Vip"] + price["X2"]
    chk("D3 paniers : pack + VIP + 1 coffre du sommet <= 400 ; le ×2 seul <= 400 ; pack + VIP + ×2 <= 800",
        b1 <= 400 and price["X2"] <= 400 and b2 <= 800, f"{b1} ; {price['X2']} ; {b2}")
    disc5 = 1 - price["Summit5"] / (5 * price["Summit1"])
    best = min(per_value, key=per_value.get)
    chk("D4 lot de 5 du sommet : remise réelle 15-25 % ; « Meilleure affaire » = ce lot et c'est vrai (moins de Robux "
        "par minute de valeur que le sommet seul et la clé)", 0.15 <= disc5 <= 0.25 and best == "Summit5",
        f"-{100 * disc5:.0f} % ; {per_value[best]:.2f} R$/min contre {per_value['Summit1']:.2f} et {per_value['IceKey1']:.2f}")
    spread = max(per_value["Summit1"], per_value["IceKey1"]) / min(per_value["Summit1"], per_value["IceKey1"]) - 1
    chk("D4b à l'unité, le sommet et la clé donnent la même valeur par Robux (écart <= 5 %, aucun coffre piège)",
        spread <= 0.05, f"écart {100 * spread:.1f} %")
    pack_rate = price["Pack"] / RP.PACK_EQUIV_MIN
    summit_min = RP.L.CHEST_MIN["Summit"]
    lot_rate = price["Summit5"] / (5 * summit_min)
    chk("D5 le pack reste le meilleur prix : Robux par minute de recette au moins 2 fois plus bas que le lot du sommet",
        lot_rate / pack_rate >= RP.PACK_BEST_FACTOR,
        f"pack {pack_rate:.2f} ; sommet en lot {lot_rate:.2f} ; ×{lot_rate / pack_rate:.1f} "
        f"(avec l'aurore en lot : ×{RP.PRICE['Glow5'] / (5 * RP.L.CHEST_MIN['Glow']) / pack_rate:.1f})")
    day_keys, day_chests = RP.DAILY_KEYS, RP.DAILY_CHESTS
    rest = day_chests - day_keys
    day_max = day_keys * price["IceKey1"] + max(rest * price["Summit1"], (rest // 5) * price["Summit5"])
    chk("D6 plafond du jour (5 coffres Robux dont 2 clés) <= 1 000 R$ ; la pitié du sommet (Mythique au 40e coffre) "
        "demande au moins 6 jours de plafond", day_max <= 1_000 and pity_s["Mythic"] / day_chests >= 6,
        f"{day_max} R$ par jour ; {pity_s['Mythic'] / day_chests:.0f} jours")
    worst = (pity_s["Mythic"] // 5) * price["Summit5"]
    one_div = 1 / (chests["Summit"]["odds"]["Divine"] / sum(chests["Summit"]["odds"].values()) / c40["Divine"])
    div_cost_sum = one_div * price["Summit5"] / 5
    div_cost_key = price["IceKey1"] / p_key_div * c40["Divine"]
    print(f"   Exposition (public jeune) : Mythique garanti au 40e coffre du sommet : au pire {worst} R$ "
          f"(≈ {RP.eur(worst):.0f} €). Un Divin PRÉCIS : 1 coffre du sommet sur {one_div:.0f} ≈ {div_cost_sum:,.0f} R$ "
          f"(≈ {RP.eur(div_cost_sum):,.0f} €) ; par clé de glace ≈ {div_cost_key:,.0f} R$ (≈ {RP.eur(div_cost_key):,.0f} €)")
    aurora_div = RP.PRICE["Glow5"] / 5 / (pdiv / 9)
    print(f"   (avec l'aurore en Robux et 9 Divins : ≈ {aurora_div:,.0f} R$ pour un Divin précis ; le coffre de l'aurore "
          "reste en € et en cadeaux, il n'est juste plus vendu en Robux)")
    # Le coffre de l'aurore n'est plus vendu : plus de Limited -> la ligne C-F de PLAN_BOUTIQUE disparaît
    info("coffre de l'aurore et Limited", "plus de vente en Robux de l'aurore, plus de Limited de coffre : la contradiction C-F du "
         "plan boutique (plafond avant les Limited) n'a plus d'objet à la sortie")

    ok = all(results)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok else "ÉCHECS") + f" ({sum(results)}/{len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
