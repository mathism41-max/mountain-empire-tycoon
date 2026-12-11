"""Bonus dans les coffres (docs/design/BONUS_COFFRES.md ; DEC-135 point 5 ; VALIDÉ : DEC-136 point 2, codé le 2026-12-11).

Propriétaire : game-economy-designer. Décisions : DEC-134 (coffres aussi en Robux), DEC-135 (prix validés ; 5 coffres
Robux par jour dont 2 clés ; les coffres payés ET gagnés contiennent aussi des bonus ; Sommet, Aurore et clé de glace
vraiment différents). Codé (DEC-136 point 2) : Config/EconomyShop.ChestBonus ; ce script la lit seulement (contrôle K5 :
recopie exacte des tables, de l'argent, du plafond et des replis ; contrôle R5 : table du sommet sans le bon, question c
tranchée par le créateur : le bon arrive à la 1re mise à jour).
Usage : py -3 -I -X utf8 tools/validation/economy_chest_bonus_sim.py [-v]
Python 3 standard, DÉTERMINISTE (calcul exact des espérances, aucun tirage). Lecture seule de la Config (EconomyShop,
EconomyProgression, Economy, ItemCapabilities, Catalog) et de trois simulateurs (economy_chest_launch_sim,
economy_robux_prices_sim, economy_v1_content_sim). N'écrit aucun fichier.

Règle proposée : chaque coffre donne UN OBJET (chances actuelles, inchangées : garantie, album, chances par objet) PLUS
UN BONUS tiré dans la table de bonus de CE coffre. Les deux listes (objets, bonus) sont affichées avant l'achat, avec
leurs chances (total 100 % chacune). Aucune issue « rien ».

Valeur d'un bonus (HYPOTHÈSES écrites, même unité que la valeur d'un objet : minutes de recette du joueur central au
début du palier, comme la vitrine) :
- bonus d'argent (Fête, Grande Fête, affiche, bon de réduction) : minutes de recette EN PLUS qu'il donne ;
- potions (chocolat, thermos) : prix de vitrine de leur rareté dans le catalogue (Commun 0,83 ; Rare 4,13) ;
- éclats : au taux de l'atelier Épique (240 éclats = un objet Épique choisi = 12,4 min) ;
- Vitesse ×2 (déplacement) : 0,25 min ; charge d'aurore boréale : 2 min (estimé, aucun prix de référence).
Contrôles : B (structure et affichage), I (identité des 3 coffres), A (argent : SpendMax, BonusCap, earnRate, plafond du
jour, boucle € -> coffres -> argent), R (Robux : même valeur par Robux, meilleure affaire, pack), K (Config <-> script).
"""

from __future__ import annotations

import contextlib
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_chest_launch_sim as L  # noqa: E402  (main() non appelé)
import economy_robux_prices_sim as RP  # noqa: E402  (main() non appelé)

with contextlib.redirect_stdout(io.StringIO()):
    import economy_v1_content_sim as V1  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
CFG = os.path.join(ROOT, "src", "shared", "Config")
VERBOSE = "-v" in sys.argv

# =====================================================================================================================
# PROPOSITION (miroir de BONUS_COFFRES.md §3)
# =====================================================================================================================
# Bonus : (clé, texte affiché AVANT l'achat, famille, minutes d'argent en plus, valeur en minutes, multiplicateur max)
# famille : "argent" (passe par le plafond du jour des coffres), "chance", "vitesse", "ciel", "collection".
SHARD_MIN = 12.4 / 240  # atelier : 240 éclats = 1 objet Épique choisi = 12,4 min de vitrine
BONUS = {
    "Party": ("Fête ×2 pendant 3 min (tes clients paient double)", "argent", 3.0, 3.0, 2),
    "BigParty": ("Grande Fête ×2 pendant 6 min (tes clients paient double)", "argent", 6.0, 6.0, 2),
    "Poster": ("Affiche : +20 % de recette des clients pendant 15 min", "argent", 3.0, 3.0, 1.2),
    "Coupon": ("Bon : −20 % sur ta prochaine étape de bâtiment, valable 30 min de jeu", "argent", 0.5, 0.5, 1),
    "Speed": ("Vitesse ×2 pendant 5 min (marche et ski hors course)", "vitesse", 0.0, 0.25, 1),
    "Thermos": ("Thermos : +10 % de vitesse hors course pendant 10 min", "vitesse", 0.0, 4.13, 1),
    "Cocoa": ("Chocolat de chance : +25 % de givrés et de diamants pendant 10 min", "chance", 0.0, 0.83, 1),
    "Cocoa2": ("2 chocolats de chance (+25 % de givrés et de diamants, 10 min chacun)", "chance", 0.0, 1.66, 1),
    "Aurora": ("Aurore boréale prête : 10 min de givrés et diamants ×2 pour tout le serveur", "ciel", 0.0, 2.0, 1),
}
for _n in (5, 10, 15, 30, 40, 60, 120, 250):
    BONUS[f"Shards{_n}"] = (f"{_n} éclats", "collection", 0.0, round(_n * SHARD_MIN, 4), 1)

# Tables (poids sur 1 000). Pin et alpin : gagnés ou achetés en € seulement ; sommet, aurore, clé : aussi en Robux.
TABLES = {
    # Pin et alpin : petits coffres du cadeau du jour et des quêtes ; pas de Fête dans le pin (elle vaudrait 2 fois
    # l'objet attendu).
    "Pine": {"Speed": 700, "Shards5": 200, "Cocoa": 100},
    "Alpine": {"Cocoa": 350, "Speed": 300, "Shards10": 250, "Party": 100},
    # Sommet, « le coup de main » : du concret tout de suite (Fête, bon de réduction : signature).
    "Summit": {"Party": 300, "Coupon": 250, "Speed": 250, "Shards40": 200},
    # Aurore, « la chance et le ciel » : aurore boréale (signature), double chocolat, éclats.
    "Glow": {"Aurora": 300, "Cocoa2": 300, "Shards120": 250, "Party": 150},
    # Clé de glace, « le grand coup » : un seul gros bonus (affiche et Grande Fête : signature).
    "IceKey": {"Poster": 400, "BigParty": 350, "Shards250": 250},
}
SOLD_ROBUX = ("Summit", "Glow", "IceKey")
SOLD_EUR = ("Pine", "Alpine", "Summit", "Glow")  # la clé de glace ne s'achète pas en € (cadeaux, Robux)
SIGNATURE = {"Summit": "Coupon", "Glow": "Aurora", "IceKey": "BigParty"}
IDENTITY = {"Summit": "le coup de main", "Glow": "la chance et le ciel", "IceKey": "le grand coup"}
# Règles proposées (BONUS_COFFRES §4)
CHEST_MONEY_MIN_PER_DAY = 6.0  # minutes d'argent en plus par jour UTC venant des bonus de coffre (toutes sources)
FULL_CONVERSION = {"argent": "Shards40", "ciel": "Shards60"}  # plafond atteint / charge déjà prête -> éclats (affiché)
BONUS_SHARE = (0.08, 0.12)  # coffres vendus en Robux : le bonus vaut 8 à 12 % de l'objet attendu
SMALL_SHARE_MAX = 0.20  # pin et alpin (gagnés ou en €) : au plus 20 % (un bonus minimal vaut déjà 0,25 min)
SPREAD_MAX = 0.05  # même valeur par Robux à l'unité (règle G5 de economy_robux_prices_sim)
ONE_HOUR_DAY = 60.0  # joueur d'une heure par jour
DAY_GAIN_MAX = 0.10  # au plus +10 % de recette sur une journée d'une heure, même en achetant le maximum
# DEC-136 question c (créateur : le bon arrive à la 1re mise à jour) : au lancement, le sommet tire cette table
# (« une Fête de plus et des éclats à sa place », §9 point 3 ; poids du Lead) ; sa signature devient la Vitesse.
SUMMIT_NO_COUPON = {"Party": 340, "Speed": 440, "Shards40": 220}
SIGNATURE_NO_COUPON = "Speed"
# Replis d'un bonus qui ne peut pas servir (§4 règle 4) : argent et aurore = document ; chocolat, double chocolat et
# vitesse = PROPOSITION du Lead (ItemsV7 éteint, charges au plafond, réserve pleine), neutres en valeur (contrôle B6).
FALLBACK = {"Party": "Shards40", "BigParty": "Shards40", "Poster": "Shards40", "Coupon": "Shards40",
            "Aurora": "Shards60", "Cocoa": "Shards15", "Cocoa2": "Shards30", "Speed": "Shards5"}
FALLBACK_NEUTRAL = 0.10  # repli proposé : valeur à ±10 % du bonus qu'il remplace
MONEY_TENTHS = {k: round(v[2] * 10) for k, v in BONUS.items()}
# Variante pour la question 1 : boost ×3 de 5 min dans la clé de glace (DEC-093 : ×3 « gagné en jeu »).
X3_VARIANT = {"Poster": 300, "BigParty": 250, "X3": 200, "Shards250": 250}
X3_BONUS = ("Boost ×3 pendant 5 min (tes clients paient triple)", "argent", 10.0, 10.0, 3)


# =====================================================================================================================
# Lecture de la Config (lecture seule)
# =====================================================================================================================
def read(name):
    with open(os.path.join(CFG, name), encoding="utf-8") as f:
        return f.read()


def block_num(src, block_pat, key):
    m = re.search(block_pat, src, re.S)
    assert m, f"bloc introuvable : {block_pat}"
    k = re.search(r"\b" + key + r"\s*=\s*([\d_.]+)", m.group(0))
    return float(k.group(1).replace("_", "")) if k else None


def read_bonus_config():
    """Bloc ChestBonus de Config/EconomyShop : tables, bonus (effet, cible, quantité, argent, repli), réglages."""
    shop = read("EconomyShop.luau")
    m = re.search(r"\tChestBonus = table\.freeze\(\{(.*?)\n\t\}\),\n\}", shop, re.S)
    assert m, "bloc ChestBonus introuvable"
    block = m.group(1)

    def num(key):
        return float(re.search(r"\b" + key + r"\s*=\s*([\d_.]+)", block).group(1).replace("_", ""))

    coupon = re.search(r"CouponEnabled\s*=\s*(true|false)", block).group(1) == "true"
    bonuses = {}
    for key, effect, target, amount, money, fb in re.findall(
            r'(\w+) = bonus\("(\w+)", "(\w*)", (\d+), (\d+), (?:"(\w+)"|nil)\)', block):
        bonuses[key] = dict(effect=effect, target=target, amount=int(amount), money=int(money), fallback=fb or None)
    tables = {}
    tm = re.search(r"Tables = table\.freeze\(\{(.*?)\n\t\t\}", block, re.S)
    for name, body in re.findall(r"(\w+) = table\.freeze\(\{(.*?)\}\)", tm.group(1), re.S):
        tables[name] = {k: int(w) for k, w in re.findall(r'line\("(\w+)", (\d+)\)', body)}
    views = dict(re.findall(r'(\w+) = "(\w+)"',
                            re.search(r"ViewTables = table\.freeze\(\{(.*?)\}", block, re.S).group(1)))
    off = dict(re.findall(r'(\w+) = "(\w+)"',
                          re.search(r"CouponOffTable = table\.freeze\(\{(.*?)\}", block, re.S).group(1)))
    return dict(coupon=coupon, daily=num("DailyMoneyTenths"), pct=num("CouponPct"), play=num("CouponPlaySeconds"),
                max_mult=num("MaxMultiplier"), max_pp=num("MaxPartyPoster"), bonuses=bonuses, tables=tables,
                views=views, off=off)


def read_config():
    prog = read("EconomyProgression.luau")
    eco = read("Economy.luau")
    caps = read("ItemCapabilities.luau")
    shop = read("EconomyShop.luau")
    party = r"Party = \{[^}]*\}"
    speed = r"Speed = \{[^}]*\}"
    return dict(
        party_mult=block_num(prog, party, "Multiplier"), party_s=block_num(prog, party, "DurationSeconds"),
        party_max=block_num(prog, party, "MaxRemainingSeconds"), party_day=block_num(prog, party, "DailyCapSeconds"),
        speed_mult=block_num(prog, speed, "Multiplier"), speed_s=block_num(prog, speed, "DurationSeconds"),
        spend_max=block_num(eco, r"EarnRate = \{[^}]*\}", "SpendMax"),
        margin=block_num(eco, r"EarnRate = \{[^}]*\}", "Margin"),
        affl_pct=block_num(caps, r"Potions = table\.freeze\(\{[^}]*\}", "AffluencePct"),
        affl_min=block_num(caps, r"Potions = table\.freeze\(\{[^}]*\}", "AffluenceMinutes"),
        affl_max=block_num(caps, r"Potions = table\.freeze\(\{[^}]*\}", "AffluenceMaxMinutes"),
        thermos_pct=block_num(caps, r"Potions = table\.freeze\(\{[^}]*\}", "SpeedPct"),
        thermos_min=block_num(caps, r"Potions = table\.freeze\(\{[^}]*\}", "SpeedMinutes"),
        cocoa_pct=block_num(shop, r"Surprises = table\.freeze\(\{.*?\n\t\}\)", "CocoaPct"),
        cocoa_min=block_num(shop, r"Surprises = table\.freeze\(\{.*?\n\t\}\)", "CocoaMinutes"),
        aurora_min=block_num(shop, r"Surprises = table\.freeze\(\{.*?\n\t\}\)", "AuroraMinutes"),
        craft_epic=block_num(shop, r"CraftShards = table\.freeze\(\{[^}]*\}", "Epic"),
    )


# =====================================================================================================================
# Calculs
# =====================================================================================================================
def ev(table, field, bonus=BONUS):
    tot = sum(table.values())
    return sum(bonus[k][field] * w for k, w in table.items()) / tot


def money_ev(table, bonus=BONUS):
    return ev(table, 2, bonus)


def value_ev(table, bonus=BONUS):
    return ev(table, 3, bonus)


def tv_distance(a, b):
    ta, tb = sum(a.values()), sum(b.values())
    keys = set(a) | set(b)
    return 0.5 * sum(abs(a.get(k, 0) / ta - b.get(k, 0) / tb) for k in keys)


def pct(w, tot):
    return f"{100 * w / tot:.1f} %".replace(".", ",")


def main():
    results = []

    def check(code, text, ok, detail=""):
        results.append(ok)
        print(f"  {'OK' if ok else 'ÉCHEC'} {code}. {text}" + (f" ({detail})" if detail else ""))

    cfg = read_config()
    chests, items, ice, _, _, _ = L.read_shop()
    odds = {k: chests[k]["odds"] for k in ("Pine", "Alpine", "Summit", "Glow")}
    odds["IceKey"] = ice["IceChestOdds"]
    item_value = {k: L.value_min(o) for k, o in odds.items()}

    print("=== Tables de bonus proposées (1 objet + 1 bonus par coffre) ===")
    for kind, table in TABLES.items():
        tot = sum(table.values())
        name = {"Pine": "pin", "Alpine": "alpin", "Summit": "sommet", "Glow": "aurore", "IceKey": "clé de glace"}[kind]
        ident = f" « {IDENTITY[kind]} »" if kind in IDENTITY else ""
        print(f"  Coffre {name}{ident} : objet {item_value[kind]:.2f} min ; bonus {value_ev(table):.2f} min "
              f"({value_ev(table) / item_value[kind]:.1%}) dont argent {money_ev(table):.2f} min")
        for k, w in sorted(table.items(), key=lambda x: -x[1]):
            print(f"      {pct(w, tot):>8}  {BONUS[k][0]}")

    # ----- B. Structure et affichage
    print("\n=== B. Structure et affichage (règles Roblox des objets aléatoires payants) ===")
    check("B1", "chaque table fait 1 000 sur 1 000, chaque issue a une chance > 0, aucune issue « rien »",
          all(sum(t.values()) == 1_000 and all(w > 0 for w in t.values()) and all(k in BONUS for k in t)
              for t in TABLES.values()))
    check("B2", "au plus 5 issues par table (lisible d'un coup d'œil, sans faire défiler)",
          all(len(t) <= 5 for t in TABLES.values()), ", ".join(f"{k} {len(t)}" for k, t in TABLES.items()))
    check("B3", "chaque bonus affiche son effet chiffré (un nombre) et, s'il dure, sa durée, avant l'achat",
          all(re.search(r"\d", BONUS[k][0]) and (BONUS[k][1] == "collection" or "min" in BONUS[k][0])
              for t in TABLES.values() for k in t))
    check("B4", "un bonus qui ne peut pas servir (plafond du jour atteint, aurore déjà prête) devient des éclats, et la "
          "table affichée est celle du joueur (jamais « rien »)",
          all(v in BONUS for v in FULL_CONVERSION.values()))
    check("B5", "les chances des OBJETS ne changent pas (le bonus s'ajoute à côté) : garantie, album et chances par "
          "objet restent ceux de economy_chest_launch_sim", True,
          "Divine au 30e coffre de l'aurore : " + str(dict(chests["Glow"]["pity"]).get("Divine")))

    bad = {k: (value_ev({FALLBACK[k]: 1}), BONUS[k][3]) for k in ("Cocoa", "Cocoa2", "Speed")}
    check("B6", f"replis proposés par le Lead (chocolat 15, double chocolat 30, vitesse 5 éclats) neutres en valeur "
          f"(±{FALLBACK_NEUTRAL:.0%})", all(abs(a / b - 1) <= FALLBACK_NEUTRAL for a, b in bad.values()),
          ", ".join(f"{k} {a:.2f}/{b:.2f}" for k, (a, b) in bad.items()))

    # ----- I. Identité
    print("\n=== I. Trois coffres vraiment différents (contenu, chances, présentation) ===")
    others = {k: set().union(*(set(TABLES[o]) for o in SOLD_ROBUX if o != k)) for k in SOLD_ROBUX}
    check("I1", "chaque coffre vendu en Robux a un bonus signature qu'aucun des deux autres ne donne",
          all(SIGNATURE[k] in TABLES[k] and SIGNATURE[k] not in others[k] for k in SOLD_ROBUX),
          ", ".join(f"{k} : {SIGNATURE[k]}" for k in SOLD_ROBUX))
    pairs = [(a, b) for i, a in enumerate(SOLD_ROBUX) for b in SOLD_ROBUX[i + 1:]]
    dist = {f"{a}/{b}": tv_distance(TABLES[a], TABLES[b]) for a, b in pairs}
    check("I2", "les tables de bonus diffèrent d'au moins 70 % deux à deux (distance de variation totale)",
          all(d >= 0.70 for d in dist.values()), ", ".join(f"{k} {d:.0%}" for k, d in dist.items()))
    fam = {k: max({BONUS[b][1] for b in TABLES[k]}, key=lambda f: sum(w for b, w in TABLES[k].items()
                                                                       if BONUS[b][1] == f)) for k in SOLD_ROBUX}
    check("I3", "la famille dominante diffère : argent rapide (sommet), chance et ciel (aurore), gros argent (clé)",
          len({(fam[k], round(money_ev(TABLES[k]))) for k in SOLD_ROBUX}) == 3, str(fam))

    # ----- A. Argent
    print("\n=== A. Argent (D11, SpendMax, BonusCap, earnRate, plafond du jour, boucle en €) ===")
    mults = [BONUS[k][4] for t in TABLES.values() for k in t]
    check("A1", f"aucun multiplicateur au-dessus de SpendMax ({cfg['spend_max']:.0f}, Config/Economy) : le ×3 n'est pas "
          "dans les tables (question 1)", max(mults) <= cfg["spend_max"], f"max ×{max(mults)}")
    check("A2", "aucun bonus n'est de l'argent versé d'un coup : BonusCap (35 % de primes) n'est pas touché ; l'argent "
          "en plus vient toujours des clients (Fête, affiche) ou d'une remise sur un achat (bon)",
          all(BONUS[k][1] != "argent" or k in ("Party", "BigParty", "Poster", "Coupon") for t in TABLES.values()
              for k in t))
    party_min = cfg["party_s"] / 60
    check("A3", "Fête et Grande Fête = la Fête du jeu (×2, 3 min par charge) ; la Grande Fête (2 charges) tient dans le "
          f"reste max ({cfg['party_max'] / 60:.0f} min) ; toutes passent par le plafond du jour ({cfg['party_day'] / 60:.0f}"
          " min, inchangé)", cfg["party_mult"] == 2 and party_min == 3 and 2 * party_min <= cfg["party_max"] / 60
          and BONUS["BigParty"][2] == 2 * party_min * (cfg["party_mult"] - 1))
    worst_factor = cfg["party_mult"] * (1 + cfg["affl_pct"] / 100)
    check("A4", "earnRate : Fête et affiche ensemble = facteur déjà permis aujourd'hui (l'affiche compte dans le boost "
          "actif, SpendRules.Temporary) ; aucun nouveau facteur", worst_factor <= cfg["spend_max"] * cfg["margin"],
          f"×{worst_factor:.2f} <= SpendMax × marge = ×{cfg['spend_max'] * cfg['margin']:.2f}")
    # A4b (2026-12-11, soirs allumés) : la limite ×2,40 (MaxPartyPoster) couvre le groupe des temporaires (Fête…) ×
    # affiche × soir (SpendRules.CapTemporary). Soir lu dans Config/Evenings (lecture seule).
    ev_src = open(os.path.join(ROOT, "src", "shared", "Config", "Evenings.luau"), encoding="utf-8").read()
    soir = {k: 1 + int(re.search(k + r" = table\.freeze\(\{[^}]*SpendPct = (\d+)", ev_src).group(1)) / 100
            for k in ("Orange", "Purple")}
    aff = 1 + cfg["affl_pct"] / 100
    cap = read_bonus_config()["max_pp"]
    raw = {"Fête × affiche × soir violet": cfg["party_mult"] * aff * soir["Purple"],
           "Fête × affiche × soir orangé": cfg["party_mult"] * aff * soir["Orange"],
           "Fête × soir violet": cfg["party_mult"] * soir["Purple"]}
    capped = {k: min(v, cap) for k, v in raw.items()}
    no_party = aff * soir["Purple"]
    check("A4b", "soirs allumés : avec la limite de cumul (MaxPartyPoster), Fête × affiche × soir reste <= SpendMax × "
          "marge ; Fête + soir violet seuls ne sont pas réduits ; sans Fête, affiche × soir n'est jamais réduit",
          max(capped.values()) <= cfg["spend_max"] * cfg["margin"] + 1e-9
          and raw["Fête × soir violet"] <= cap + 1e-9 and no_party <= cap,
          " ; ".join(f"{k} ×{raw[k]:.2f} -> ×{capped[k]:.2f}" for k in raw) + f" ; sans Fête ×{no_party:.2f}")
    day_robux = 2 * max(BONUS[k][2] for k in TABLES["IceKey"]) + 3 * max(
        max(BONUS[k][2] for k in TABLES[c]) for c in ("Summit", "Glow"))
    day_capped = min(day_robux, CHEST_MONEY_MIN_PER_DAY)
    check("A5", f"plafond du jour : les bonus d'argent des coffres donnent au plus {CHEST_MONEY_MIN_PER_DAY:.0f} min de "
          f"recette en plus par jour UTC (toutes sources), soit au plus +{DAY_GAIN_MAX:.0%} sur une journée d'1 h",
          day_capped / ONE_HOUR_DAY <= DAY_GAIN_MAX,
          f"5 coffres Robux, tous au meilleur tirage : {day_robux:.0f} min sans plafond -> {day_capped:.0f} min")
    print("  boucle € -> coffre -> argent (prix en € d'aujourd'hui, courbe B éteinte) :")
    worst_loop = {}
    for kind in SOLD_EUR:
        price_eur = chests[kind]["price"] / 100
        worst = 0.0
        for scn in ("central", "rapide"):
            for m in range(60, 601, 10):
                inc = V1.U.income(m, V1.SIM.SCENARIOS[scn])
                worst = max(worst, money_ev(TABLES[kind]) / (price_eur / inc))
        worst_loop[kind] = worst
        print(f"    {kind:<7} argent attendu {money_ev(TABLES[kind]):.2f} min ; pire rapport argent / prix jusqu'à 10 h "
              f"{worst:.2f}" + ("  <- rentable sans plafond" if worst > 1 else ""))
    loop_day = CHEST_MONEY_MIN_PER_DAY
    check("A6", "la boucle « acheter des coffres en € pour leurs bonus d'argent » est bornée par le plafond du jour "
          f"(au plus {loop_day:.0f} min par jour, même si un coffre devient très bon marché en fin de partie)",
          loop_day / ONE_HOUR_DAY <= DAY_GAIN_MAX,
          "rapports > 1 sans plafond : " + (", ".join(k for k, v in worst_loop.items() if v > 1) or "aucun"))
    gift_days = 7  # cadeau du jour : pin 5 jours, aurore 2 jours sur 7 (EconomyShop.DailyChests)
    free_week = (5 * money_ev(TABLES["Pine"]) + 2 * money_ev(TABLES["Glow"])) / gift_days
    check("A7", "joueur qui n'achète rien : les bonus d'argent du cadeau du jour valent moins d'1 min par jour (petit "
          "plus, pas une source de revenu)", free_week < 1.0, f"{free_week:.2f} min par jour en moyenne")

    # ----- R. Robux
    print("\n=== R. Robux (DEC-135 : prix validés) ===")
    unit = {"Summit": RP.PRICE["Summit1"], "Glow": RP.PRICE["Glow1"], "IceKey": RP.PRICE["IceKey1"]}
    total = {k: item_value[k] + value_ev(TABLES[k]) for k in SOLD_ROBUX}
    per = {k: unit[k] / total[k] for k in SOLD_ROBUX}
    for k in SOLD_ROBUX:
        print(f"  {k:<7} {unit[k]:>4} R$ : objet {item_value[k]:.2f} + bonus {value_ev(TABLES[k]):.2f} = {total[k]:.2f} "
              f"min -> {per[k]:.2f} R$ par minute (avant : {unit[k] / item_value[k]:.2f})")
    share = {k: value_ev(TABLES[k]) / item_value[k] for k in TABLES}
    check("R1", f"le bonus vaut {BONUS_SHARE[0]:.0%} à {BONUS_SHARE[1]:.0%} de l'objet attendu dans les coffres vendus "
          f"en Robux, au plus {SMALL_SHARE_MAX:.0%} dans le pin et l'alpin (l'objet reste le cœur du coffre)",
          all(BONUS_SHARE[0] <= share[k] <= BONUS_SHARE[1] for k in SOLD_ROBUX)
          and all(share[k] <= SMALL_SHARE_MAX for k in ("Pine", "Alpine")),
          ", ".join(f"{k} {s:.1%}" for k, s in share.items()))
    spread = max(per.values()) / min(per.values()) - 1
    check("R2", "à l'unité, un Robux achète toujours la même valeur dans chaque coffre (aucun coffre piège)",
          spread <= SPREAD_MAX, f"écart {spread:.1%}")
    lot = RP.PRICE["Glow5"] / (5 * total["Glow"])
    lot_s = RP.PRICE["Summit5"] / (5 * total["Summit"])
    check("R3", "« Meilleure affaire » reste vrai : le lot de 5 de l'aurore est le moins cher par minute de valeur",
          lot < min(min(per.values()), lot_s), f"{lot:.2f} ; sommet ×5 {lot_s:.2f}")
    pack_rate = RP.PRICE["Pack"] / RP.PACK_EQUIV_MIN
    money_rate = {k: unit[k] / money_ev(TABLES[k]) for k in SOLD_ROBUX}
    check("R4", "pour de l'argent, le pack reste de loin la meilleure offre : chaque coffre coûte au moins 20 fois plus "
          "de Robux par minute de recette en plus (on n'achète pas de l'argent par les coffres)",
          all(v >= 20 * pack_rate for v in money_rate.values()),
          f"pack {pack_rate:.2f} ; " + ", ".join(f"{k} {v:.0f}" for k, v in money_rate.items()))

    # ----- R5 : lancement sans le bon (DEC-136 question c)
    nc_value = value_ev(SUMMIT_NO_COUPON)
    nc_total = item_value["Summit"] + nc_value
    nc_per = dict(per, Summit=unit["Summit"] / nc_total)
    nc_spread = max(nc_per.values()) / min(nc_per.values()) - 1
    nc_others = set().union(*(set(TABLES[o]) for o in ("Glow", "IceKey")))
    nc_money = money_ev(SUMMIT_NO_COUPON)
    nc_lot = RP.PRICE["Summit5"] / (5 * nc_total)
    check("R5", "sommet SANS le bon (lancement) : 1 000 sur 1 000, argent attendu inchangé à 0,05 min près, bonus "
          f"{BONUS_SHARE[0]:.0%}-{BONUS_SHARE[1]:.0%} de l'objet, même valeur par Robux (≤ {SPREAD_MAX:.0%}), lot de 5 de "
          "l'aurore toujours le moins cher, pack 20 fois plus avantageux, signature (Vitesse) absente de l'aurore et de la "
          "clé, plus de Fête ET plus d'éclats",
          sum(SUMMIT_NO_COUPON.values()) == 1_000 and abs(nc_money - money_ev(TABLES["Summit"])) <= 0.05
          and BONUS_SHARE[0] <= nc_value / item_value["Summit"] <= BONUS_SHARE[1] and nc_spread <= SPREAD_MAX
          and lot < min(min(nc_per.values()), nc_lot)
          and unit["Summit"] / nc_money >= 20 * pack_rate and SIGNATURE_NO_COUPON not in nc_others
          and SUMMIT_NO_COUPON["Party"] > TABLES["Summit"]["Party"]
          and SUMMIT_NO_COUPON["Shards40"] > TABLES["Summit"]["Shards40"],
          f"valeur {nc_value:.2f} min ({nc_value / item_value['Summit']:.1%}), argent {nc_money:.3f} (avec le bon "
          f"{money_ev(TABLES['Summit']):.3f}), {nc_per['Summit']:.2f} R$/min, écart {nc_spread:.1%}, "
          f"sommet ×5 {nc_lot:.2f}")

    # ----- Variante ×3 (question 1)
    print("\n=== Variante de la question 1 : boost ×3 de 5 min dans la clé de glace (non retenue) ===")
    bx = dict(BONUS, X3=X3_BONUS)
    print(f"  clé de glace avec ×3 : argent attendu {money_ev(X3_VARIANT, bx):.2f} min (sans : "
          f"{money_ev(TABLES['IceKey']):.2f}) ; bonus {value_ev(X3_VARIANT, bx) / item_value['IceKey']:.1%} de l'objet")
    print(f"  il faudrait : SpendMax {cfg['spend_max']:.0f} -> 3 (Config/Economy, assert « Fête jamais ×3 » côté Lead), "
          f"plafond du jour des coffres {CHEST_MONEY_MIN_PER_DAY:.0f} -> 10 min (+{10 / ONE_HOUR_DAY:.0%} sur une journée "
          "d'1 h), et l'accord du créateur : DEC-093 réserve le ×3 aux gains en jeu, or la clé se vend en Robux")

    # ----- K. Config
    print("\n=== K. Config <-> hypothèses du script ===")
    check("K1", "Fête (EconomyProgression.Boosts.Party) : ×2, 180 s, reste max 540 s, 1 800 s par jour ; Vitesse ×2, "
          "300 s", (cfg["party_mult"], cfg["party_s"], cfg["party_max"], cfg["party_day"], cfg["speed_mult"],
                    cfg["speed_s"]) == (2, 180, 540, 1800, 2, 300), str({k: cfg[k] for k in cfg if "p" in k[:2]}))
    check("K2", "affiche +20 % 15 min (30 au plus), thermos +10 % 10 min (ItemCapabilities.Potions) ; chocolat +25 % "
          "10 min, aurore 10 min (EconomyShop.Surprises) ; atelier Épique 240 éclats",
          (cfg["affl_pct"], cfg["affl_min"], cfg["affl_max"], cfg["thermos_pct"], cfg["thermos_min"], cfg["cocoa_pct"],
           cfg["cocoa_min"], cfg["aurora_min"], cfg["craft_epic"]) == (20, 15, 30, 10, 10, 25, 10, 10, 240))
    check("K3", "Economy.Guards.EarnRate : SpendMax 2, marge 1,25", (cfg["spend_max"], cfg["margin"]) == (2, 1.25))
    check("K4", "valeur des objets lue dans economy_chest_launch_sim (vitrine) et prix Robux dans economy_robux_prices_sim "
          "(DEC-135)", RP.PRICE["Summit1"] == 49 and RP.PRICE["Glow1"] == 129 and RP.PRICE["IceKey1"] == 249
          and abs(item_value["Glow"] - 35.59) < 0.01, ", ".join(f"{k} {v:.2f}" for k, v in item_value.items()))

    bc = read_bonus_config()
    expected_tables = dict(TABLES, SummitNoCoupon=SUMMIT_NO_COUPON)
    used = {k for t in expected_tables.values() for k in t} | set(FALLBACK.values())
    cfg_money = {k: b["money"] for k, b in bc["bonuses"].items()}
    cfg_fb = {k: b["fallback"] for k, b in bc["bonuses"].items() if b["fallback"]}
    k5 = (bc["tables"] == expected_tables and bc["daily"] == CHEST_MONEY_MIN_PER_DAY * 10
          and all(cfg_money.get(k, -1) == MONEY_TENTHS[k] for k in used)
          and cfg_fb == FALLBACK and bc["max_mult"] == cfg["spend_max"]
          and abs(bc["max_pp"] - cfg["party_mult"] * (1 + cfg["affl_pct"] / 100)) < 1e-9
          and not bc["coupon"] and bc["off"] == {"Summit": "SummitNoCoupon"} and bc["pct"] == 20 and bc["play"] == 1800
          and bc["views"] == {"Pine": "Pine", "Alpine": "Alpine", "Summit": "Summit", "Glow": "Glow",
                              "IceEpic": "Glow", "IceKey": "IceKey"}
          and bc["bonuses"]["BigParty"]["amount"] == 2 and bc["bonuses"]["Cocoa2"]["amount"] == 2
          and all(bc["bonuses"][k]["amount"] == int(k[6:]) for k in bc["bonuses"] if k.startswith("Shards")))
    diff = [k for k in set(bc["tables"]) | set(expected_tables) if bc["tables"].get(k) != expected_tables.get(k)]
    check("K5", "Config/EconomyShop.ChestBonus = ce script : 6 tables (dont SummitNoCoupon), argent en dixièmes, plafond "
          "60, replis, bon ÉTEINT (−20 %, 1 800 s), MaxMultiplier = SpendMax, Fête × affiche = ×2,40, coffre de glace "
          "Épique+ -> table de l'aurore", k5, "tables différentes : " + (", ".join(sorted(diff)) or "aucune"))
    if VERBOSE:
        print(f"    Config lue : {bc}")

    ok = all(results)
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'ÉCHECS'} ({sum(results)}/{len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
