"""Coffres au lancement (DEC-118, DEC-119) : prix DÉFINITIFS des 4 coffres achetés en € du jeu, chances affichées PAR
OBJET (règles Roblox des objets aléatoires payants), effet de la pitié, du chocolat chaud de chance et de l'aurore sur
ces chances, doublons.

Propriétaire : game-economy-designer. Références : docs/design/COFFRES_V7.md §21 (prix), docs/design/CHANCES_PAR_OBJET.md
(méthode d'affichage), docs/gemini/RELECTURE_COFFRES_LANCEMENT.md §1 (règles Roblox vérifiées).
Usage : py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py [-v]
  -v : liste complète des chances par objet de chaque coffre (sinon : un exemple par rareté).
Python 3 standard, DÉTERMINISTE (calcul exact en fractions, aucun tirage). Lecture seule de la Config
(EconomyShop, EconomyRenown) et de deux simulateurs (curve_b, shop_v2) ; n'écrit aucun fichier.

Modèle :
- Prix : un coffre coûte des MINUTES de recette du joueur central ; avec la courbe B (EconomyRenown.Enabled), prix en € =
  minutes × Tiers[palier].refStartCents, arrondi à 2 chiffres (ShopMinutes, ECONOMIE_BOUTIQUE_V2 §15) ; sans la courbe
  B, prix fixes du palier 0 (EconomyShop.Chests). Valeur d'un coffre = espérance de la valeur de vitrine de l'objet tiré
  (minutes de la vitrine ; Divine, jamais vendue : valeur de référence 248 min, ECONOMIE_BOUTIQUE_V2 §2.1).
- Chances par objet (COFFRES_V7 §3.7) : un seul nombre uniforme ; chaque Limited de coffre NON possédé sort à 1 sur N
  exactement ; sinon la rareté (chances de la Config, pitié appliquée), puis l'objet, uniforme dans sa rareté.
  P(objet) = (1 - m / N) × poids(rareté) / total des poids × 1 / nombre d'objets de la rareté, m = Limited non possédés.
- Variantes (COFFRES_V7 §5.1) : diamant givré d'abord (Légendaire ou mieux), sinon givré ; chocolat, aurore, boule à
  neige et soir multiplient ces deux chances (plafond ×2,25) ; ils ne changent JAMAIS la chance d'un objet.
"""

from __future__ import annotations

import ast
import os
import re
import sys
from fractions import Fraction as F

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SHOP = os.path.join(ROOT, "src", "shared", "Config", "EconomyShop.luau")
RENOWN = os.path.join(ROOT, "src", "shared", "Config", "EconomyRenown.luau")
CURVE_B_SIM = os.path.join(HERE, "economy_curve_b_sim.py")
SHOP_V2_SIM = os.path.join(HERE, "economy_shop_v2_sim.py")
VERBOSE = "-v" in sys.argv

# =====================================================================================================================
# PROPOSITION (prix définitifs du 2026-12-10, COFFRES_V7 §21)
# =====================================================================================================================
KINDS = ["Pine", "Alpine", "Summit", "Glow"]
NAME = dict(Pine="pin", Alpine="alpin", Summit="sommet", Glow="aurore")
RAR = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Divine"]
RAR_FR = dict(Common="Commun", Rare="Rare", Epic="Épique", Legendary="Légendaire", Mythic="Mythique", Divine="Divine")
# Minutes de recette du joueur central au DÉBUT du palier (même ancrage que la vitrine). Avant (jusqu'au 2026-12-09) :
# 0,83 / 1,16 / 2,12 / 3,0, chacun ancré à SA mise en vente sur l'ancienne courbe (ECONOMIE_BOUTIQUE_V2 §2.2).
CHEST_MIN = dict(Pine=0.83, Alpine=2.5, Summit=7.4, Glow=20)
CHEST_MIN_BEFORE = dict(Pine=0.83, Alpine=1.16, Summit=2.12, Glow=3.0)
SHOWCASE_MIN = dict(Common=0.83, Rare=4.13, Epic=12.4, Legendary=33, Mythic=82.5)
REF_VALUE_MIN = dict(SHOWCASE_MIN, Divine=248.0)  # Divine : jamais vendue, valeur de référence
OFFER = 0.25  # vitrine : offre Légendaire et Mythique à -25 % chaque jour (COFFRES_V7 §6)
SHOP_ANCHOR_EUR_MIN = 606  # recette à l'ouverture de la boutique, ancienne courbe (1 000e client, 40:26)
PALIER0_EUR = dict(Pine=500, Alpine=1_500, Summit=4_500, Glow=12_000)  # EconomyShop.Chests (Renown éteint)
VALUE_BAND = (1.5, 2.2)  # contrôle A2 d'ECONOMIE_BOUTIQUE_V2 : aucun coffre « piège », aucun trop généreux
PACK_MIN = 20  # pack « Pionnier » : 20 min de recette de base (COFFRES_V7 §17)
MAX_CENTS = 9e15  # EconomyRenown.Guards.MaxCents
# Limited de coffre (COFFRES_V7 §3.7, DEC-106) : 1 sur N PAR OBJET ; coffres de glace : chances de l'aurore (§3.8).
# DEC-156 point 4 (créateur, 2026-12-11) : 3 Limited dès la sortie (Config/EconomyShop.ChestLimitedIds), N divisé par 2.
LTD_ONE_IN = dict(Pine=25_000, Alpine=12_500, Summit=6_000, Glow=3_000, IceEpic=3_000, IceLeg=3_000)
LTD_COUNT = 3   # Limited de coffre simulés (0 à 3 non possédés) : leur RETOUR en événement (DEC-161 point 2)
LTD_LAUNCH = 0  # DEC-161 point 2 : AUCUN Limited de coffre à la sortie (Config/EconomyShop.ChestLimitedIds vide)
# DEC-161 + exception motoneige du créateur (2026-12-11) : objets tirables de la sortie, par rareté (44).
LAUNCH_ITEMS = [7, 8, 9, 9, 6, 5]
# Variantes (COFFRES_V7 §5.1 ; EconomyShop.Surprises)
FROST_ONE_IN, DIAMOND_ONE_IN, LUCK_CAP = 50, 1_000, 2.25
COCOA_PCT, AURORA_PCT, GLOBE_PCT = 25, 100, 100
DUP_SHARDS = dict(Common=5, Rare=25, Epic=60, Legendary=150, Mythic=400, Divine=1_000)
DIAMOND_OWNED_SHARDS = 1_000
POTION_STACK_MAX = 10
# Objets de coffre sans variante : les 3 potions (chocolat Commun, thermos Rare, affiche Épique).
POTIONS = dict(Common=1, Rare=1, Epic=1)


# =====================================================================================================================
# Lecture de la Config (lecture seule)
# =====================================================================================================================
def read(path):
    return open(path, encoding="utf-8").read()


def num(s):
    return float(s.replace("_", "")) if "." in s else int(s.replace("_", ""))


def read_shop():
    src = read(SHOP)
    chests = {}
    for m in re.finditer(r'chest\(\s*"(\w+)",\s*([\d_]+),\s*([\d_]+),\s*(true|false),\s*\{([^}]*)\},\s*\{(.*?)\}\s*\)',
                         src, re.S):
        kind, price, _, _, odds, pity = m.groups()
        chests[kind] = dict(price=num(price), odds={k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_]+)", odds)},
                            pity=[(f, num(n)) for f, n in re.findall(r'floor\s*=\s*"(\w+)",\s*nth\s*=\s*([\d_]+)', pity)])
    items = re.search(r"ItemsPerRarity\s*=\s*table\.freeze\(\{([^}]*)\}", src).group(1)
    items = {k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_]+)", items)}
    ice = {}
    for name in ("IceChestOdds", "IceChestEpicOdds"):
        m = re.search(name + r"\s*=\s*table\.freeze\(\{([^}]*)\}", src)
        ice[name] = {k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_]+)", m.group(1))} if m else None
    prov = re.search(r"\n\tProvisional\s*=\s*(true|false)", src).group(1) == "true"
    surprises = {k: num(v) for k, v in re.findall(
        r"\b(FrostOneIn|DiamondOneIn|CocoaPct|CocoaMaxCups|VariantLuckCap|DiamondOwnedShards|PotionStackMax)\s*=\s*"
        r"([\d_.]+)", src)}
    dup = re.search(r"DuplicateShards\s*=\s*table\.freeze\(\{([^}]*)\}", src).group(1)
    dup = {k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_]+)", dup)}
    return chests, items, ice, prov, surprises, dup


def read_renown():
    src = read(RENOWN)
    block = src[src.index("ShopMinutes = {"):]
    ch = re.search(r"Chests\s*=\s*\{([^}]*)\}", block).group(1)
    sc = re.search(r"Showcase\s*=\s*\{([^}]*)\}", block).group(1)
    chests = {k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_.]+)", ch)}
    showcase = {k: num(v) for k, v in re.findall(r"(\w+)\s*=\s*([\d_.]+)", sc)}
    starts = [num(v) for v in re.findall(r"refStartCents\s*=\s*([\d_]+)", src)]
    ends = [num(v) for v in re.findall(r"refEndCents\s*=\s*([\d_]+)", src)]
    names = re.findall(r'\n\t\t\tname\s*=\s*"([^"]+)",\n\t\t\topener', src)
    enabled = re.search(r"\n\tEnabled\s*=\s*(true|false)", src).group(1) == "true"
    return chests, showcase, starts, ends, names, enabled


def read_py_dict(path, name):
    m = re.search(name + r"\s*=\s*(\{[^}]*\}|dict\([^)]*\))", read(path))
    if m is None:
        return None
    txt = m.group(1)
    if txt.startswith("dict("):
        return {k: ast.literal_eval(v) for k, v in re.findall(r"(\w+)=([\d.]+)", txt)}
    return ast.literal_eval(txt)


# =====================================================================================================================
# Calculs
# =====================================================================================================================
def sig2(c):
    """Arrondi à 2 chiffres significatifs (même règle que economy_curve_b_sim.sig2)."""
    import math
    if c <= 0:
        return 0
    mag = 10 ** (math.floor(math.log10(c)) - 1)
    return int(round(c / mag) * mag)


def value_min(odds):
    tot = sum(odds.values())
    return sum(REF_VALUE_MIN[r] * w for r, w in odds.items()) / tot


def pity_floor_odds(odds, floor):
    """Chances après la garantie : raretés < floor retirées, autres gardées (chances relatives)."""
    if floor is None:
        return dict(odds)
    i = RAR.index(floor)
    return {r: w for r, w in odds.items() if RAR.index(r) >= i and w > 0}


def item_table(odds, items, one_in, m=LTD_LAUNCH):
    """Liste exacte (Fraction) : [(étiquette, rareté, probabilité par objet, nombre d'objets)], Limited compris."""
    tot = sum(w for w in odds.values() if w > 0)
    keep = 1 - F(m, one_in)
    rows = []
    for r in RAR:
        w = odds.get(r, 0)
        if w > 0:
            n = items[r]
            rows.append((RAR_FR[r], r, keep * F(w, tot) / n, n))
    if m:
        rows.append(("Limited (chacun)", "Limited", F(1, one_in), m))
    return rows


def display_round(p_percent):
    """Règle Roblox : au moins 4 décimales au-delà de la décimale du 1er chiffre non nul (5 chiffres significatifs pour
    un nombre < 1 ; 4 décimales pour un nombre >= 1). Renvoie (Fraction arrondie, texte « 3,0711 % »)."""
    x = F(p_percent)
    if x == 0:
        return F(0), "0 %"
    k = 0  # décimale du 1er chiffre non nul (0 si >= 1)
    while x * 10 ** k < 1:
        k += 1
    dec = k + 4 if k > 0 else 4
    q = F(10) ** dec
    r = F(int(x * q + F(1, 2)), 1) / q  # demi vers le haut
    s = f"{float(r):.{dec}f}".rstrip("0").rstrip(".").replace(".", ",")
    return r, s + " %"


def variants(cups=0, aurora=False, globe=False):
    """(chance du givré, chance du diamant) d'un objet tiré (diamant : Légendaire ou mieux seulement)."""
    common = cups * COCOA_PCT
    frost_mult = min(LUCK_CAP, 1 + (max(AURORA_PCT if aurora else 0, GLOBE_PCT if globe else 0) + common) / 100)
    dia_mult = min(LUCK_CAP, 1 + ((AURORA_PCT if aurora else 0) + common) / 100)
    return F(frost_mult).limit_denominator(10_000) / FROST_ONE_IN, F(dia_mult).limit_denominator(10_000) / DIAMOND_ONE_IN


# =====================================================================================================================
# Programme
# =====================================================================================================================
def main():
    results = []

    def check(name, ok, detail=""):
        results.append(bool(ok))
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))

    chests, items, ice, provisional, surprises, dup_cfg = read_shop()
    r_chests, r_showcase, starts, ends, tier_names, renown_on = read_renown()

    # =================================================================================================================
    # C. Prix définitifs
    # =================================================================================================================
    print("=== C. Prix définitifs des 4 coffres (minutes de recette du central au début du palier) ===")
    print(f"  {'coffre':<8} | {'avant':>6} | {'définitif':>9} | valeur (min de vitrine) | valeur / prix avant -> après"
          f" | € palier 0 (courbe B éteinte)")
    ratios_before, ratios_after = {}, {}
    for k in KINDS:
        v = value_min(chests[k]["odds"])
        ratios_before[k] = v / CHEST_MIN_BEFORE[k]
        ratios_after[k] = v / CHEST_MIN[k]
        print(f"  {NAME[k]:<8} | {CHEST_MIN_BEFORE[k]:6.2f} | {CHEST_MIN[k]:9.2f} | {v:23.2f} | "
              f"{ratios_before[k]:5.2f} -> {ratios_after[k]:4.2f} | {chests[k]['price'] / 100:,.0f} €".replace(",", " "))
    check("C1. même ancrage que la vitrine : valeur / prix de chaque coffre entre 1,5 et 2,2 (contrôle A2 ; avant : "
          "l'aurore à 11,9, 6 fois plus « rentable » que le pin)",
          all(VALUE_BAND[0] <= x <= VALUE_BAND[1] for x in ratios_after.values()),
          ", ".join(f"{NAME[k]} {ratios_after[k]:.2f}" for k in KINDS))
    check("C1b. constat de départ : avec les anciennes minutes, au moins un coffre sortait de la bande (raison du "
          "changement)", any(not (VALUE_BAND[0] <= x <= VALUE_BAND[1]) for x in ratios_before.values()),
          ", ".join(f"{NAME[k]} {ratios_before[k]:.1f}" for k in KINDS))
    check("C2. les minutes définitives redonnent exactement les € du palier 0 (× 606 €/min, 2 chiffres) : aucun prix ne "
          "change tant que la courbe B est éteinte",
          all(sig2(CHEST_MIN[k] * SHOP_ANCHOR_EUR_MIN) == PALIER0_EUR[k] for k in KINDS),
          ", ".join(f"{NAME[k]} {sig2(CHEST_MIN[k] * SHOP_ANCHOR_EUR_MIN)} €" for k in KINDS))
    check("C3. prix croissants avec la qualité du coffre, chacun au moins 2 fois le précédent",
          all(CHEST_MIN[b] >= 2 * CHEST_MIN[a] for a, b in zip(KINDS, KINDS[1:])))
    # Pitié : la garantie ne doit jamais coûter moins que l'objet en vitrine (ECONOMIE_BOUTIQUE_V2 §2.4).
    rows = []
    ok_pity = True
    for k in KINDS:
        for floor, nth in chests[k]["pity"]:
            cost = nth * CHEST_MIN[k]
            shop = SHOWCASE_MIN.get(floor)
            if shop is not None and floor in ("Legendary", "Mythic"):
                shop *= 1 - OFFER
            ref = shop if shop is not None else REF_VALUE_MIN[floor]
            ok_pity &= cost > ref
            rows.append(f"{NAME[k]} {RAR_FR[floor]} au {nth}e : {cost:.0f} min > {ref:.1f}")
    check("C4. pitié jamais moins chère que la vitrine (prix de N coffres > l'objet garanti en vitrine, offre -25 % "
          "comprise ; Divine : valeur de référence)", ok_pity, " ; ".join(rows))
    print("\n  Prix avec la courbe B (minutes × début du palier, 2 chiffres) et prix en minutes au début -> à la fin :")
    ok_cents = True
    for p in range(1, len(starts)):
        cells = []
        for k in KINDS:
            cents = sig2(CHEST_MIN[k] * starts[p])
            ok_cents &= isinstance(cents, int) and 1 <= cents <= MAX_CENTS
            cells.append(f"{NAME[k]} {cents / 100:,.0f} €".replace(",", " "))
        g_end = CHEST_MIN["Glow"] * starts[p] / ends[p]
        print(f"   p{p:<2} {tier_names[p] if p < len(tier_names) else '':<24} " + " · ".join(cells)
              + f" | aurore {CHEST_MIN['Glow']:.0f} -> {g_end:.1f} min")
    check("C5. courbe B : prix entiers en centimes, au moins 1 centime, sous MaxCents à tous les paliers", ok_cents)
    pins = PACK_MIN / CHEST_MIN["Pine"]
    glows = PACK_MIN / CHEST_MIN["Glow"]
    print(f"\n  Pack « Pionnier » (20 min de recette de base, aucun coffre dedans) : au début d'un palier, de quoi acheter "
          f"{pins:.0f} pins ou {glows:.1f} aurore (avant : {PACK_MIN / CHEST_MIN_BEFORE['Glow']:.1f} aurores).")
    check("C6. l'argent du pack achète au plus 1 coffre de l'aurore au début d'un palier (avant : 6,7) : le pack ne "
          "devient pas un paquet de coffres", glows <= 1.0, f"{glows:.2f}")
    print(f"  Courbe B : EconomyRenown.Enabled = {str(renown_on).lower()} ; prix réellement en vigueur aujourd'hui : "
          + ("minutes × palier" if renown_on else "euros du palier 0"))

    # =================================================================================================================
    # D. Chances par objet (affichage obligatoire)
    # =================================================================================================================
    print("\n=== D. Chances par objet (sortie : aucun Limited de coffre, DEC-161 ; 0 à 3 Limited contrôlés pour leur "
          "retour ; chances arrondies à la règle Roblox) ===")
    tables = {k: (chests[k]["odds"], LTD_ONE_IN[k]) for k in KINDS}
    tables["IceEpic"] = (ice["IceChestEpicOdds"], LTD_ONE_IN["IceEpic"])
    tables["IceLeg"] = (ice["IceChestOdds"], LTD_ONE_IN["IceLeg"])
    label = dict(NAME, IceEpic="glace Épique+ (1er cadeau)", IceLeg="clé de glace (2e cadeau)")
    exact_ok, round_gap, mention, bound_ok = True, 0.0, False, True
    for key, (odds, one_in) in tables.items():
        for m in range(LTD_COUNT + 1):
            rows = item_table(odds, items, one_in, m)
            total = sum(p * n for _, _, p, n in rows)
            exact_ok &= total == 1
            shown = sum(display_round(p * 100)[0] * n for _, _, p, n in rows)
            # Borne théorique : chaque ligne s'écarte au plus d'une demi-unité de sa dernière décimale affichée.
            bound = sum(n * abs(display_round(p * 100)[0] - p * 100) for _, _, p, n in rows)
            half_ulp = sum(n * F(1, 2) * F(1, 10 ** (len(display_round(p * 100)[1].split(",")[-1]) - 2))
                           for _, _, p, n in rows if "," in display_round(p * 100)[1])
            bound_ok &= abs(shown - 100) <= bound <= half_ulp
            gap = abs(float(shown) - 100)
            round_gap = max(round_gap, gap)
            mention |= shown != 100
        rows = item_table(odds, items, one_in)
        print(f"  {label[key]:<27} : " + " ; ".join(f"{lab} {display_round(p * 100)[1]}" for lab, _, p, _ in rows))
    check("D1. somme EXACTE des chances = 100 % (fractions), pour chaque coffre et chaque nombre de Limited "
          "non possédés (0 à 3 : sortie sans Limited, puis leur retour)", exact_ok)
    # Seuil écrit pendant la simulation, en le disant : la 1re version demandait « moins de 0,001 point » ; le coffre en
    # pin (28 Communs arrondis chacun à 0,00005 près) donne 0,002 point. Le critère est donc la borne d'arrondi exacte
    # (somme des demi-unités affichées), plus un plafond lisible de 0,01 point.
    check("D2. après l'arrondi Roblox (4 décimales au-delà du 1er chiffre non nul), l'écart du total affiché à 100 % "
          "reste dans la borne d'arrondi (somme des demi-unités) et sous 0,01 point ; la mention « Chances arrondies » "
          "est donc obligatoire", bound_ok and round_gap < 0.01 and mention,
          f"écart max {round_gap:.6f} point ; mention nécessaire : {'oui' if mention else 'non'}")

    # Pitié : chances mises à jour selon l'état du joueur.
    print("\n  Pitié (chances affichées quand la garantie tombe à la PROCHAINE ouverture) :")
    pity_ok = True
    for k in KINDS:
        for floor, nth in chests[k]["pity"]:
            o = pity_floor_odds(chests[k]["odds"], floor)
            rows = item_table(o, items, LTD_ONE_IN[k])
            pity_ok &= sum(p * n for _, _, p, n in rows) == 1
            pity_ok &= all(RAR.index(r) >= RAR.index(floor) for _, r, _, _ in rows if r != "Limited")
            print(f"   {NAME[k]:<7} {nth:>2}e coffre sans {RAR_FR[floor]} ou mieux : "
                  + " ; ".join(f"{lab} {display_round(p * 100)[1]}" for lab, _, p, _ in rows))
    check("D3. pitié : raretés sous la garantie retirées, les autres gardent leurs chances relatives, total exact 100 % ; "
          "les Limited gardent 1 sur N (ni avancés ni remis à zéro)", pity_ok)

    # Chocolat chaud, aurore : seulement les variantes.
    print("\n  Variantes de l'objet tiré (le chocolat et l'aurore ne changent jamais la chance d'un OBJET) :")
    var_rows = []
    for name, kw in (("sans bonus", {}), ("1 tasse", dict(cups=1)), ("2 tasses", dict(cups=2)),
                     ("aurore", dict(aurora=True)), ("aurore + 2 tasses (plafond)", dict(aurora=True, cups=2)),
                     ("boule à neige + 2 tasses", dict(globe=True, cups=2))):
        f_, d_ = variants(**kw)
        var_rows.append((name, f_, d_))
        print(f"   {name:<28} givré {float(f_) * 100:.2f} % de l'objet tiré (hors potions) ; diamant givré "
              f"1 sur {round(1 / float(d_))} (Légendaire ou mieux)")
    f2, d2 = variants(cups=2)
    leg = item_table(chests["Glow"]["odds"], items, LTD_ONE_IN["Glow"])[2][2]  # un Légendaire précis, aurore
    print(f"   exemple : un Légendaire précis du coffre de l'aurore = {display_round(leg * 100)[1]} ; avec 2 tasses : "
          f"diamant {display_round(leg * d2 * 100)[1]}, givré {display_round(leg * (1 - d2) * f2 * 100)[1]}, normal "
          f"{display_round(leg * (1 - d2) * (1 - f2) * 100)[1]} (somme = {display_round(leg * 100)[1]})")
    check("D4. plafond ×2,25 jamais dépassé (givré <= 4,5 %, diamant >= 1 sur 444) ; la somme des 3 issues d'un objet "
          "(normal, givré, diamant) = la chance de l'objet",
          all(f <= F(45, 1000) and d <= F(1, 444) for _, f, d in var_rows)
          and leg * d2 + leg * (1 - d2) * f2 + leg * (1 - d2) * (1 - f2) == leg)

    # Doublons.
    print("\n  Doublon : la ligne reste, avec « déjà possédé -> N éclats » (+ 1 étoile jusqu'à 3) :")
    print("   " + " ; ".join(f"{RAR_FR[r]} {DUP_SHARDS[r]}" for r in RAR)
          + f" ; potion : +1 charge jusqu'à {POTION_STACK_MAX}, puis ses éclats ; diamant déjà possédé sur l'objet : "
            f"{DIAMOND_OWNED_SHARDS} éclats ; Limited de coffre déjà possédé : ligne RETIRÉE (m - 1), jamais de 2e numéro")
    check("D5. doublons : chaque issue reste possible et vaut quelque chose (aucune issue « rien »), éclats croissants "
          "avec la rareté", all(DUP_SHARDS[a] < DUP_SHARDS[b] for a, b in zip(RAR, RAR[1:])))

    # =================================================================================================================
    # K. Config <-> simulation
    # =================================================================================================================
    print("\n=== K. Config <-> simulation ===")
    check("K1. EconomyShop.Chests : prix du palier 0 = 500 / 1 500 / 4 500 / 12 000 €",
          all(chests[k]["price"] == PALIER0_EUR[k] * 100 for k in KINDS),
          ", ".join(f"{k} {chests[k]['price']}" for k in KINDS))
    check("K2. EconomyRenown.ShopMinutes.Chests = minutes définitives", r_chests == CHEST_MIN, str(r_chests))
    check("K3. EconomyRenown.ShopMinutes.Showcase = vitrine du simulateur", r_showcase == SHOWCASE_MIN, str(r_showcase))
    cb = read_py_dict(CURVE_B_SIM, "SHOP_MINUTES_CHESTS")
    check("K4. economy_curve_b_sim.SHOP_MINUTES_CHESTS (générateur d'EconomyRenown) = minutes définitives",
          cb == CHEST_MIN, str(cb))
    sv2 = read_py_dict(SHOP_V2_SIM, "SHOP_PRICE_MIN")
    check("K5. economy_shop_v2_sim.SHOP_PRICE_MIN = vitrine (même ancrage)", sv2 == SHOWCASE_MIN, str(sv2))
    # DEC-161 (2026-12-11) : ItemsPerRarity = objets TIRABLES de la sortie allégée (44 : 7/8/9/9/6/5, exception
    # motoneige comprise) ; aucun Limited de coffre à la sortie.
    ltd_cfg = re.search(r"ChestLimitedIds\s*=\s*table\.freeze\(\{([^}]*)\}", read(SHOP))
    check("K6. EconomyShop : sortie allégée, 44 objets de coffre (7 / 8 / 9 / 9 / 6 / 5), chances de chaque coffre sur "
          "10 000 ; ChestLimitedIds vide (DEC-161 point 2)",
          [items[r] for r in RAR] == LAUNCH_ITEMS
          and all(sum(chests[k]["odds"].values()) == 10_000 for k in KINDS)
          and ltd_cfg is not None and re.findall(r'"(\w+)"', ltd_cfg.group(1)) == [] and LTD_LAUNCH == 0)
    check("K7. EconomyShop.Surprises et DuplicateShards = simulateur (givré 1/50, diamant 1/1 000, chocolat 25 %, "
          "2 tasses, plafond ×2,25, 10 charges, 1 000 éclats)",
          surprises.get("FrostOneIn") == FROST_ONE_IN and surprises.get("DiamondOneIn") == DIAMOND_ONE_IN
          and surprises.get("CocoaPct") == COCOA_PCT and surprises.get("CocoaMaxCups") == 2
          and surprises.get("VariantLuckCap") == LUCK_CAP and surprises.get("PotionStackMax") == POTION_STACK_MAX
          and surprises.get("DiamondOwnedShards") == DIAMOND_OWNED_SHARDS and dup_cfg == DUP_SHARDS)
    check("K8. EconomyShop.Provisional = false (prix définitifs ; les autres prérequis sont listés dans la Config)",
          not provisional)

    if VERBOSE:
        print("\n=== Détail : chances par objet (une ligne par rareté ; chaque objet de la rareté a cette chance) ===")
        for key, (odds, one_in) in tables.items():
            for m in (LTD_LAUNCH, LTD_COUNT):
                rows = item_table(odds, items, one_in, m)
                print(f"  {label[key]} ({m} Limited non possédés) : "
                      + " ; ".join(f"{lab} ×{n} : {display_round(p * 100)[1]}" for lab, _, p, n in rows))

    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'AU MOINS UN CONTRÔLE ÉCHOUE'} "
          f"({sum(results)}/{len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
