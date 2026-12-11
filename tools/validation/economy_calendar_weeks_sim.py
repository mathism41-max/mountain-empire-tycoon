"""Calendrier des cadeaux par semaines. v2 (DEC-146, variante A branchée) : plus d'argent, de boosts et de coffres.
v3 (proposition du 2026-12-11, retour du créateur) : l'argent, les boosts et les coffres de A, remis dans un ordre où
chaque jour vaut au moins la veille, plus des cosmétiques désirables à skins de rareté (skis de Steve : Rare, Épique,
Légendaire, Mythique au jour 7, Divin au jour 14 ; traînée de poudreuse de Steve ; cabine-œuf au jour 8 ; chien de
Steve au jour 14). Skins de rareté sur les COSMÉTIQUES seulement (jamais sur un bâtiment ni un objet de station), aucun
vêtement (DEC-100). Variante v3 : contrôles S1 à S5 de A, plus S6v3 (cosmétiques uniques, échelle des skins) et S7
(chaque jour au moins la veille).

Propriétaire : game-economy-designer. Référence : docs/design/CALENDRIER_SEMAINES.md (v2, PROPOSITION, rien n'est
branché avant l'accord du créateur) ; base = Config d'aujourd'hui (CALENDRIER_CADEAUX §11 : 1er cadeau 20 € + Fête de
5 min + pin, 2e coffre de glace Épique+, 3e clé de glace, 14e clé de glace DEC-120 ; cycle EconomyProgression.Daily).
Usage : py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py [-v] [--rapide]
Python 3 standard, déterministe (graines fixes). LECTURE SEULE de la Config ; n'écrit aucun fichier.

Modèle (celui de economy_daily_gifts_sim, mêmes 5 profils, mêmes hypothèses écrites dans son en-tête), plus :
- boosts gagnés offerts (×3 15 min, ×4 12 min, ×5 9 min : Config EconomyRenown.Boosts.Earned) : valeur =
  durée × (multiplicateur − 1) × recette, pris tout de suite (cas le plus fort, comme la Fête) ;
- bonus des coffres (DEC-136, BONUS_COFFRES) : chaque coffre du cadeau compte son ARGENT ATTENDU, lu dans
  EconomyShop.ChestBonus (tables, poids, dixièmes de minute ; bon éteint -> SummitNoCoupon ; coffre de glace Épique+ ->
  table de l'aurore), borné par DailyMoneyTenths (6 min) par cadeau. La Config est comptée de la même façon ;
- collection : moteur v7 de economy_daily_gifts_sim ; chaque cadeau remplace le coffre du cycle par ses coffres.

Contrôles (sur chaque variante marquée « tient tout » ; la variante « généreuse » est chiffrée, ses écarts listés) :
 S1. Aucun palier sauté ; aucun palier raccourci de plus de 25 % par un seul cadeau (5 profils, 120 cadeaux).
 S2. Plafonds des boosts (COFFRES_V7 §18, DEC-144 point 7) : Fête ×2 <= MaxRemainingSeconds (9 min) par cadeau et
     <= DailyCapSeconds (30 min) ; boosts gagnés de la Config seulement (×3, ×4, ×5), au plus DailyCapSeconds (30 min)
     par cadeau, multiplicateur <= MaxMultiplier (×5) ; aucun facteur permanent ; aucune vitesse invisible.
 S3. Chocolat de chance : au plus CocoaMaxCups (2) par cadeau, seulement gagné (jamais vendu, aucun prix).
 S4. Collection : avance moyenne du joueur régulier <= 2,5 semaines (garde-fou de DEC-120) ; K0 : le moteur redonne la
     Config (même avance que economy_daily_gifts_sim J8).
 S5. Pack « Pionnier » (7 jours, DEC-135) : la 1re semaine (argent + Fêtes + boosts + argent attendu des coffres) reste
     sous 60 % de la valeur du pack (20 min + 30 min de ×2 = 50 min), joueur central.
 S6. Objets de collection : seulement aux sommets (cadeaux 7 et 14), en option, jamais redonnés.
 K1 (DEC-146, 2026-12-11) : la Config appliquée (EconomyProgression.Daily.FirstWeek, SecondWeek, Days) = variante A,
     cadeau par cadeau ; la colonne « Config (aujourd'hui) » reste le calendrier d'avant DEC-146 (figé).
 Information : argent sur 30 cadeaux et avance sur la courbe B jusqu'à la fin du contenu (29 h), par profil.
"""
from __future__ import annotations

import io
import os
import re
import statistics
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_argv = sys.argv
sys.argv = [sys.argv[0]] + (["--rapide"] if "--rapide" in _argv else [])
with redirect_stdout(io.StringIO()):
    import economy_daily_gifts_sim as G  # noqa: E402
sys.argv = _argv
VERBOSE = "-v" in sys.argv
A = G.A
RENOWN = os.path.join(ROOT, "src", "shared", "Config", "EconomyRenown.luau")
N_GIFTS = 150            # assez pour couvrir la fin du contenu (29 h) des 5 profils
PACK_SHARE_MAX = 0.60    # S5
SHORT_MAX = 0.25         # S1
CHESTS_V7 = G.CHESTS_V7


# ---------------------------------------------------------------------------------------------------------------------
# 0. Lecture de la Config (lecture seule).
# ---------------------------------------------------------------------------------------------------------------------
def read_earned():
    src = open(RENOWN, encoding="utf-8").read()
    m = re.search(r"Earned = \{(.*?)\n\t\t\},", src, re.S)
    earned = {int(a): int(b) * int(c) for a, b, c in re.findall(
        r"multiplier = (\d+), seconds = (\d+) \* (\d+)", m.group(1))}
    cap = re.search(r"Boosts = \{.*?DailyCapSeconds = (\d+) \* (\d+)", src, re.S)
    mx = int(re.search(r"MaxMultiplier = (\d+)", src).group(1))
    return earned, int(cap.group(1)) * int(cap.group(2)), mx


def read_chest_money():
    """Argent attendu (minutes de recette) du bonus de chaque coffre, et plafond du jour (minutes)."""
    src = open(G.SHOP, encoding="utf-8").read()
    blk = src[src.index("ChestBonus = table.freeze({"):]
    money = {k: int(t) for k, t in re.findall(r'(\w+) = bonus\("\w+", "\w*", \d+, (\d+)', blk)}
    cap = int(re.search(r"DailyMoneyTenths = (\d+)", blk).group(1)) / 10
    coupon_on = re.search(r"CouponEnabled = (true|false)", blk).group(1) == "true"
    tables = {}
    for name, body in re.findall(r"(\w+) = table\.freeze\(\{((?:\s*line\([^)]*\),?)+)\s*\}\)", blk):
        lines = re.findall(r'line\("(\w+)", (\d+)\)', body)
        tot = sum(int(w) for _, w in lines)
        tables[name] = sum(int(w) * money.get(b, 0) for b, w in lines) / tot / 10
    exp = {"Pine": tables["Pine"], "Alpine": tables["Alpine"],
           "Summit": tables["SummitNoCoupon" if not coupon_on else "Summit"], "Glow": tables["Glow"],
           "IceEpic": tables["Glow"], "IceKey": tables["IceKey"]}
    return exp, cap


EARNED, BOOST_CAP_S, MAX_MULT = read_earned()
CHEST_MONEY, CHEST_CAP_MIN = read_chest_money()


# ---------------------------------------------------------------------------------------------------------------------
# 1. Cadeaux. chests : coffres du cadeau (Pine, Alpine, Summit, Glow, IceEpic, IceKey) ; boosts : [(multiplicateur,
#    secondes)] ; party : secondes de Fête ×2 ; m / floor : minutes de recette (au moins floor €) ; opt : objet de
#    collection en option (sommet seulement).
# ---------------------------------------------------------------------------------------------------------------------
def gift(m=0, floor=0.0, party=0, boosts=(), chests=(), cocoa=0, opt=None, speed=0, decor=None, cosm=()):
    """cosm : cosmétiques exclusifs du calendrier (v3), (famille, nom, rareté du skin ou None) ; aucun effet d'argent."""
    return dict(m=m, floor=floor, party=party, boosts=list(boosts), chests=list(chests), cocoa=cocoa, opt=opt,
                speed=speed, decor=decor, cosm=list(cosm))


X3, X4, X5 = (3, EARNED[3]), (4, EARNED[4]), (5, EARNED[5])


def from_g(g):
    """Cadeau de economy_daily_gifts_sim -> forme v2."""
    ch = [g["chest"]] if g.get("chest") else []
    ch += ["IceEpic"] * g.get("ice_epic", 0) + ["IceKey"] * g.get("ice", 0)
    return gift(m=g["m"], floor=g["floor"], party=g["party"], chests=ch, speed=g.get("speed", 0),
                decor=g.get("decor"))


def config_calendar(cyc, n=N_GIFTS):
    base = [from_g(g) for g in G.dec1012_calendar(cyc)]
    return [base[k] if k < len(base) else from_g(cyc[k % 7 + 1]) for k in range(n)]


def build(first_two, week1, week2, generated, n=N_GIFTS, milestone14=True):
    """first_two : cadeaux 1 et 2 (Config) ; week1 : cadeaux 3 à 7 ; week2 : 8 à 14 ; generated : semaine type (7)."""
    out = list(first_two) + list(week1) + list(week2)
    k = len(out)
    while len(out) < n:
        out.append(dict(generated[k % 7], boosts=list(generated[k % 7]["boosts"]),
                        chests=list(generated[k % 7]["chests"])))
        k += 1
    return out[:n]


# --- Cadeaux 1 et 2 : Config (CALENDRIER_CADEAUX §11), inchangés.
def first_two(cyc):
    cfg = config_calendar(cyc, 2)
    return cfg[0], cfg[1]


# --- A. « Tient tout » : toutes les contraintes demandées, pack compris (1re semaine < 60 % du pack).
def variant_a():
    w1 = [  # cadeaux 3 à 7 : l'argent est tenu par la règle du pack ; on donne des coffres et des chocolats
        gift(chests=["IceKey"]),                                              # 3 : clé de glace (Config)
        gift(chests=["Pine", "Alpine"], cocoa=2),                             # 4 : pin + alpin + 2 chocolats
        gift(chests=["Glow", "Pine"]),                                        # 5 : aurore + pin
        gift(m=5, floor=30, party=180, chests=["Alpine"]),                    # 6 : 5 min + Fête 3 min + alpin
        gift(m=10, floor=60, chests=["Glow", "Summit"], opt="décor Rare exclusif (option)"),  # 7 : sommet
    ]
    w2 = [  # cadeaux 8 à 14 : argent et Fêtes (un boost ×3 casserait la règle des 25 % pour les joueurs de 15-20 min)
        gift(party=300, chests=["Pine"]),                                     # 8 : Fête 5 min + pin
        gift(m=5, floor=30, party=180, chests=["Pine"]),                      # 9 : 5 min + Fête 3 min + pin
        gift(m=10, floor=60, chests=["Pine"]),                                # 10 : 10 min + pin
        gift(party=300, chests=["Pine", "Pine"], cocoa=2),                    # 11 : Fête 5 min + 2 pins + 2 chocolats
        gift(m=5, floor=30, chests=["Glow"]),                                 # 12 : 5 min + aurore
        gift(m=10, floor=60, party=180, chests=["Pine"]),                     # 13 : 10 min + Fête 3 min + pin
        gift(m=15, floor=90, chests=["Glow", "IceKey"],
             opt="compagnon ou monument exclusif (option)"),                  # 14 : sommet + clé (DEC-120)
    ]
    gen = [  # semaine générée (cadeaux 15 à 21, 22 à 28, ...) : jours 1 à 7
        gift(party=300, chests=["Pine"]),                                     # 1 : Fête 5 min + pin
        gift(m=5, floor=30, party=180, chests=["Pine"]),                      # 2 : 5 min + Fête 3 min + pin
        gift(m=10, floor=60, chests=["Pine"]),                                # 3 : 10 min + pin
        gift(boosts=[X3], chests=["Pine", "Pine"], cocoa=2),                  # 4 : boost ×3 15 min + 2 pins + 2 chocolats
        gift(m=5, floor=30, chests=["Glow"]),                                 # 5 : 5 min + aurore
        gift(m=10, floor=60, party=180, chests=["Pine"]),                     # 6 : 10 min + Fête 3 min + pin
        gift(boosts=[X3], chests=["Glow"]),                                   # 7 : boost ×3 15 min + aurore
    ]
    return w1, w2, gen


# --- B. « Généreuse » : boosts dès la 1re semaine, plus d'argent ; mêmes coffres que A (la collection tient) ; elle
#     dépasse la règle du pack et celle des 25 % (prix chiffrés par le simulateur).
def variant_b():
    w1, w2, gen = variant_a()
    w1 = [
        gift(chests=["IceKey"]),                                              # 3 : clé de glace (Config)
        gift(party=300, chests=["Pine", "Alpine"], cocoa=2),                  # 4 : Fête 5 min + pin + alpin + chocolats
        gift(boosts=[X3], chests=["Glow", "Pine"]),                           # 5 : boost ×3 15 min + aurore + pin
        gift(m=5, floor=30, party=180, chests=["Alpine"]),                    # 6 : 5 min + Fête 3 min + alpin
        gift(m=10, floor=60, boosts=[X3], chests=["Glow", "Summit"], opt="décor Rare exclusif (option)"),  # 7
    ]
    w2 = [
        gift(party=300, chests=["Pine"]),
        gift(m=5, floor=30, party=180, chests=["Pine"]),
        gift(m=10, floor=60, chests=["Pine"]),
        gift(boosts=[X3], chests=["Pine", "Pine"], cocoa=2),
        gift(m=5, floor=30, chests=["Glow"]),
        gift(m=10, floor=60, party=180, chests=["Pine"]),
        gift(m=10, floor=60, boosts=[X4], chests=["Glow", "IceKey"], opt="compagnon ou monument exclusif (option)"),
    ]
    gen = [
        gift(party=300, chests=["Pine"]),
        gift(m=5, floor=30, party=180, chests=["Pine"]),
        gift(boosts=[X3], chests=["Pine"]),
        gift(boosts=[X3], chests=["Pine", "Pine"], cocoa=2),
        gift(m=5, floor=30, chests=["Glow"]),
        gift(m=10, floor=60, party=180, chests=["Pine"]),
        gift(m=10, floor=60, boosts=[X4], chests=["Glow"]),
    ]
    return w1, w2, gen


# --- v3 (proposition) : argent, boosts et coffres de A, dans l'ordre « chaque jour au moins la veille » ; cosmétiques.
RARITY_RANK = {"Common": 0, "Rare": 1, "Epic": 2, "Legendary": 3, "Mythic": 4, "Divine": 5}
WORN = ("skis", "traînée", "compagnon")  # familles portées : seules à recevoir un skin de rareté (créateur)
SKIS, TRAIL, DOG, CABIN = "skis", "traînée", "compagnon", "monument"


def variant_v3():
    w1 = [  # cadeaux 3 à 7 (4 et 5 : contenu validé par le créateur, plus le skin du jour)
        gift(chests=["IceKey"]),                                              # 3 : clé de glace (Config)
        gift(chests=["Pine", "Alpine"], cocoa=2,
             cosm=[(SKIS, "skis en bois de Steve", "Rare")]),                 # 4 : validé + skis de Steve (bleu)
        gift(chests=["Glow", "Pine"], cosm=[(SKIS, "skin Épique des skis", "Epic")]),  # 5 : validé + skin violet
        gift(m=5, floor=30, chests=["Summit"], cocoa=2,
             cosm=[(SKIS, "skin Légendaire des skis", "Legendary")]),        # 6 : changé
        gift(m=10, floor=60, chests=["Glow", "Summit"],
             cosm=[(SKIS, "skin Mythique des skis", "Mythic")]),             # 7 : sommet
    ]
    w2 = [  # cadeaux 8 à 14 : l'argent de A, rangé du plus petit au plus grand
        gift(party=300, chests=["Pine"], cosm=[(CABIN, "cabine-œuf de Steve", None)]),      # 8
        gift(party=300, chests=["Pine", "Pine"], cocoa=2,
             cosm=[(TRAIL, "traînée de poudreuse de Steve", "Epic")]),                       # 9
        gift(m=5, floor=30, chests=["Glow"]),                                                # 10
        gift(m=5, floor=30, party=180, chests=["Pine"],
             cosm=[(TRAIL, "skin Légendaire de la traînée", "Legendary")]),                 # 11
        gift(m=10, floor=60, chests=["Pine"]),                                               # 12
        gift(m=10, floor=60, party=180, chests=["Pine"],
             cosm=[(TRAIL, "skin Mythique de la traînée", "Mythic")]),                      # 13
        gift(m=15, floor=90, chests=["Glow", "IceKey"],
             cosm=[(DOG, "chien de Steve", "Mythic"), (SKIS, "skin Divin des skis", "Divine"),
                   (TRAIL, "skin Divin de la traînée", "Divine")]),                         # 14 : sommet (DEC-147 : chien Mythique)
    ]
    gen = [  # semaine générée : l'argent de A, rangé ; les deux boosts ×3 en fin de semaine
        gift(party=300, chests=["Pine"]),
        gift(m=5, floor=30, chests=["Glow"]),
        gift(m=5, floor=30, party=180, chests=["Pine"]),
        gift(m=10, floor=60, chests=["Pine"]),
        gift(m=10, floor=60, party=180, chests=["Pine"]),
        gift(boosts=[X3], chests=["Pine", "Pine"], cocoa=2),
        gift(boosts=[X3], chests=["Glow"]),
    ]
    return w1, w2, gen


# ---------------------------------------------------------------------------------------------------------------------
# 2. Argent et avance sur la courbe B.
# ---------------------------------------------------------------------------------------------------------------------
def money_of(g, t):
    """(minutes de recette données, dont coffres) au temps de jeu t."""
    r = G.rate(t)
    cash = max(g["m"] * r, g["floor"]) / r
    party = g["party"] / 60 * (G.PARTY_MULT - 1)
    boost = sum(s / 60 * (mx - 1) for mx, s in g["boosts"])
    chest = min(CHEST_CAP_MIN, sum(CHEST_MONEY[k] for k in g["chests"]))
    return cash + party + boost + chest, chest


def run_profile(cal, first, per, n=N_GIFTS):
    """Comme economy_daily_gifts_sim.run_profile, avec boosts et bonus des coffres ; 30 cadeaux d'argent + avance
    jusqu'à la fin du contenu."""
    shift, tot30, adv, skipped, worst, worst_at = 0.0, 0.0, 0.0, 0, 0.0, None
    w1 = 0.0
    for k, (t, g) in enumerate(zip(G.open_times(first, per, n), cal), start=1):
        tv = t + shift
        if tv >= A.T_END and k > 30:
            break  # après la fin du contenu : le prestige (hors de cette étude)
        mins, _ = money_of(g, min(tv, A.T_END - 1))
        tau = 0.0
        if A.PAL_EXT[1][0] <= tv < A.T_END:
            tau = G.advance(tv, mins * G.rate(tv))
            crossed, share = G.shortened(tv, tau)
            skipped += 1 if crossed >= 2 else 0
            if share > worst:
                worst, worst_at = share, (k, round(tv), G.palier_of(tv))
        shift += tau
        adv += tau
        if k <= 30:
            tot30 += mins
        if k <= 7:
            w1 += mins
    return dict(tot30=tot30, adv=adv, skipped=skipped, worst=worst, worst_at=worst_at, w1=w1)


# ---------------------------------------------------------------------------------------------------------------------
# 3. Collection : le coffre du cycle de chaque cadeau est remplacé par les coffres du cadeau.
# ---------------------------------------------------------------------------------------------------------------------
def run_collection(cal, seed):
    V6, CV7 = G.V6, G.CV7
    p = CV7.Player7(CV7.ITEMS_V7, seed)
    claim, done = 0, None
    for week in range(1, V6.WEEKS_BY["regular"] + 1):
        chests, claim2 = CV7.weekly_free7("regular", week, claim, CV7.FREE_VARIANT_V7)
        chests = list(chests)
        gnums = range((week - 1) * 7 + 1, week * 7 + 1)
        extra, ice = [], []
        for gnum in gnums:
            g = cal[gnum - 1] if gnum <= len(cal) else cal[len(cal) - 7 + (gnum - len(cal) - 1) % 7]
            own = [k for k in g["chests"] if not k.startswith("Ice")]
            if own != [CHESTS_V7[(gnum - 1) % 7]]:  # même ordre que economy_daily_gifts_sim quand rien ne change (K0)
                chests.remove(CHESTS_V7[(gnum - 1) % 7])
                extra += own
            ice.append(sorted((k for k in g["chests"] if k.startswith("Ice")), key=lambda k: k != "IceEpic"))
        for k in chests + extra:
            p.open7(k, *CV7.luck_mults(False, 0))
        for kinds in ice:
            for k in kinds:
                p.receive(G.ice_draw(p.rng, G.ICE_EPIC_ODDS if k == "IceEpic" else None))
                p.craft()
        claim = claim2
        if done is None and p.owned() == p.total():
            done = week
    return done if done is not None else 999


def collection(cal):
    done = sorted(run_collection(cal, 1_000 + i) for i in range(G.RUNS))
    return done[len(done) // 2], sum(1 for d in done if d <= 52), statistics.mean(min(d, 104) for d in done)


# ---------------------------------------------------------------------------------------------------------------------
def label(g):
    p = []
    if g["m"]:
        p.append(f"{g['m']} min de recette")
    elif g["floor"]:
        p.append(f"{g['floor']:.0f} €")
    if g["party"]:
        p.append(f"Fête {g['party'] // 60} min")
    for mx, s in g["boosts"]:
        p.append(f"boost ×{mx} {s // 60} min")
    names = {"Pine": "pin", "Alpine": "alpin", "Summit": "sommet", "Glow": "aurore", "IceEpic": "glace Épique+",
             "IceKey": "clé de glace"}
    if g["chests"]:
        p.append("coffre " + " + ".join(names[k] for k in g["chests"]))
    if g["decor"]:
        p.append(f"décor {g['decor']} du catalogue")
    if g["speed"]:
        p.append("vitesse (invisible)")
    if g["cocoa"]:
        p.append(f"{g['cocoa']} chocolats")
    if g["opt"]:
        p.append(g["opt"])
    for fam, nm, r in g.get("cosm", []):
        p.append(nm + (f" [{r}]" if r and not nm.startswith("skin") else ""))
    return " + ".join(p) or "rien"


def main():
    results = []

    def chk(name, cond, detail=""):
        if name.startswith("INFO "):  # variante généreuse : chiffrée, pas contrôlée (son prix est l'écart)
            print(f" [INFO] {name[5:]}" + (f" : {detail}" if detail else ""))
            return
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    cfg = G.PC.load_config()
    # DEC-146 : la colonne « Config (aujourd'hui) » reste le calendrier d'AVANT DEC-146 (figé dans
    # economy_daily_gifts_sim) ; la Config appliquée est contrôlée par K1 ci-dessous.
    cyc = G.pre_dec146_cycle(G.read_daily_chests())
    party_cfg = cfg["Boosts"]["Party"]
    shop = open(G.SHOP, encoding="utf-8").read()
    cups = int(re.search(r"CocoaMaxCups\s*=\s*(\d+)", shop).group(1))
    f2 = first_two(cyc)

    cals = {"Config (aujourd'hui)": config_calendar(cyc)}
    for name, fn in (("A tient tout", variant_a), ("B généreuse", variant_b), ("v3 proposée", variant_v3)):
        w1, w2, gen = fn()
        cals[name] = build(f2, w1, w2, gen)

    print("Boosts gagnés (Config) : " + ", ".join(f"×{m} {s // 60} min" for m, s in EARNED.items())
          + f" ; plafond {BOOST_CAP_S // 60} min par jour ; ×{MAX_MULT} au plus")
    print("Argent attendu du bonus par coffre (min de recette) : "
          + ", ".join(f"{k} {v:.2f}" for k, v in CHEST_MONEY.items()) + f" ; plafond {CHEST_CAP_MIN:.0f} min par cadeau")
    print("\n=== Cadeaux 1 à 21, jour par jour ===")
    for k in range(21):
        if k % 7 == 0:
            print(f"  -- semaine {k // 7 + 1}{' (générée)' if k >= 14 else ''}")
        for name, cal in cals.items():
            g = cal[k]
            print(f"   {k + 1:>2} {name:<20} {label(g):<82} | {money_of(g, 30 + 30 * k)[0]:5.1f} min (central)")

    print("\n=== Argent (minutes de recette ; Fêtes et boosts pris tout de suite ; argent attendu des coffres) ===")
    runs = {name: {n: run_profile(cal, f, per) for n, f, per in G.PROFILES} for name, cal in cals.items()}
    ref = runs["Config (aujourd'hui)"]
    for name, rr in runs.items():
        print(f"  {name:<20} | 30 cadeaux : " + " | ".join(f"{n} {r['tot30']:6.1f}" for n, r in rr.items()))
        print(f"  {'':<20} | avance sur la courbe B jusqu'à 29 h (min) : " + " | ".join(
            f"{n} {r['adv']:6.1f} ({r['adv'] - ref[n]['adv']:+.1f})" for n, r in rr.items()))
        print(f"  {'':<20} | pire palier raccourci : " + " | ".join(
            f"{n} {100 * r['worst']:4.1f} % (cadeau {r['worst_at'][0] if r['worst_at'] else '-'})"
            for n, r in rr.items()) + f" ; paliers sautés {sum(r['skipped'] for r in rr.values())}")
        print(f"  {'':<20} | 1re semaine (central) : {rr['central']['w1']:.1f} min = "
              f"{100 * rr['central']['w1'] / (G.PACK_MONEY_MIN + G.PACK_X2_MIN):.0f} % du pack")

    print(f"\n=== Collection (moteur v7, {G.RUNS} parties, joueur régulier) ===")
    v7 = G.collection("regular", [])
    col = {name: collection(cal) for name, cal in cals.items()}
    for name, (med, full, mean) in col.items():
        print(f"  {name:<20} | médiane sem. {med:>3}, {full:>3}/{G.RUNS} en 1 an, moyenne {mean:5.1f} "
              f"(avance {v7[2] - mean:+.2f} sem.)")
    dg = G.collection("regular", [3] + G.ICE_KEY_MILESTONES, [2], (2, 3))
    chk("K0 moteur : la Config redonne l'avance de economy_daily_gifts_sim (J8)", abs(col["Config (aujourd'hui)"][2]
                                                                                    - dg[2]) < 1e-9,
        f"{v7[2] - dg[2]:+.2f} sem.")

    # K1 (DEC-147, 2026-12-11 ; avant : DEC-146 = variante A) : la Config appliquée (Daily.FirstWeek, SecondWeek, Days)
    # = v3 validée (chien Mythique), cadeau par cadeau (argent, plancher, Fête, boosts gagnés, coffres hors glace,
    # chocolats, cosmétiques : famille et rareté lues dans l'identifiant de Config/SteveLegacy) ; glace : FirstGiftIce
    # (2e, 3e) et IceKeyMilestones (14e).
    legacy_family = {"SteveSkis": SKIS, "SteveTrail": TRAIL, "SteveDog": DOG, "SteveEggCabin": CABIN}

    def legacy_of(cid):
        for prefix, fam in legacy_family.items():
            if cid.startswith(prefix):
                rest = cid[len(prefix):]
                return fam, (rest or None)
        return ("?", cid)
    def from_cfg(spec):
        boosts = [(spec["earnedBoost"], EARNED[spec["earnedBoost"]])] if spec.get("earnedBoost") else []
        return dict(m=spec.get("moneyMinutes", 0), floor=spec.get("moneyMinCents", 0) / 100,
                    party=spec.get("partySeconds", 0), boosts=boosts, chests=list(spec.get("chests", [])),
                    cocoa=spec.get("cocoa", 0), speed=spec.get("speedSeconds", 0), decor=spec.get("decor"),
                    cosm=[legacy_of(c) for c in spec.get("cosmetics", [])])

    def core(g):
        return dict(m=g["m"], floor=float(g["floor"]), party=g["party"], boosts=list(g["boosts"]),
                    chests=[k for k in g["chests"] if not k.startswith("Ice")], cocoa=g["cocoa"],
                    speed=g["speed"], decor=g["decor"],
                    cosm=sorted(((c[0], c[-1]) for c in g.get("cosm", [])), key=str))

    a_w1, a_w2, a_gen = variant_v3()
    daily_cfg = cfg["Daily"]
    want = {4 + i: g for i, g in enumerate(a_w1[1:])}
    want.update({8 + i: g for i, g in enumerate(a_w2)})
    got = {n: from_cfg(daily_cfg["FirstWeek"][n - 1]) for n in range(4, 8)}
    got.update({n: from_cfg(daily_cfg["SecondWeek"][n - 8]) for n in range(8, 15)})
    diffs = [n for n in want if core(want[n]) != core(got[n])]
    diffs += [f"générée {d + 1}" for d in range(7) if core(a_gen[d]) != core(from_cfg(daily_cfg["Days"][d]))]
    g1 = from_cfg(daily_cfg["FirstWeek"][0])
    # DEC-156 point 3 (créateur, 2026-12-11) : le 1er cadeau = Fête x2 + lagopède OFFERT (Catalog.GiftIds), sans coffre
    # en pin. Le modèle (f2) garde ce pin : la collection simulée est un peu PLUS rapide que la Config (marge prudente
    # pour les gardes « pas plus vite »).
    g1_items = list(daily_cfg["FirstWeek"][0].get("items", []))
    if not (g1["party"] == 300 and g1["chests"] == [] and g1_items == ["PalPtarmigan"] and g1["m"] == 0
            and core(f2[0])["chests"] == ["Pine"]):
        diffs.append(1)
    ice_ok = G.read_first_gift_ice() == {2: "Epic", 3: "Legendary"} and G.read_ice_key_milestones() == [14]
    chk("K1 Config Daily (DEC-147) = v3 validée (chien Mythique) : cadeaux 1 et 4 à 14 avec les cosmétiques, semaine "
        "générée ; glace aux 2e, 3e et 14e",
        not diffs and ice_ok and len(daily_cfg["Days"]) == 7,
        "écarts : " + ", ".join(str(d) for d in diffs) if diffs else "cadeau par cadeau")

    def boosts_ok(cal):
        return all(g["party"] <= min(party_cfg["MaxRemainingSeconds"], party_cfg["DailyCapSeconds"])
                   and sum(s for _, s in g["boosts"]) <= BOOST_CAP_S
                   and all((m, s) in EARNED.items() and m <= MAX_MULT for m, s in g["boosts"])
                   and g["speed"] == 0 and g["cocoa"] <= cups for g in cal[2:])

    for name in ("A tient tout", "B généreuse"):
        rr, cal = runs[name], cals[name]
        print(f"\n--- {name}")
        tag = "" if name.startswith("A") else " (B : prix)"
        pre = "" if not tag else "INFO "
        s1 = all(r["skipped"] == 0 and r["worst"] <= SHORT_MAX for r in rr.values())
        chk(f"{pre}S1{tag} aucun palier sauté ; aucun palier raccourci de plus de 25 % par un cadeau (5 profils)",
            s1, f"pire {100 * max(r['worst'] for r in rr.values()):.1f} %")
        chk(f"S2 plafonds des boosts : Fête <= {party_cfg['MaxRemainingSeconds']} s par cadeau ; boosts gagnés de la "
            f"Config seulement, <= {BOOST_CAP_S} s par cadeau, <= ×{MAX_MULT} ; aucune vitesse invisible",
            boosts_ok(cal))
        chk("S3 chocolat de chance : au plus CocoaMaxCups par cadeau, jamais vendu", all(g["cocoa"] <= cups for g in cal))
        ahead = v7[2] - col[name][2]
        chk(f"{pre}S4{tag} collection : avance du régulier <= {G.DEC120_MAX_AHEAD_WEEKS} sem. (DEC-120)",
            ahead <= G.DEC120_MAX_AHEAD_WEEKS, f"{ahead:+.2f} sem.")
        share = rr["central"]["w1"] / (G.PACK_MONEY_MIN + G.PACK_X2_MIN)
        chk(f"{pre}S5{tag} pack « Pionnier » : 1re semaine < {100 * PACK_SHARE_MAX:.0f} % du pack (central)",
            share < PACK_SHARE_MAX, f"{rr['central']['w1']:.1f} min = {100 * share:.0f} %")
        opts = [k + 1 for k, g in enumerate(cal) if g["opt"]]
        chk("S6 objets de collection seulement aux sommets 7 et 14, en option, une seule fois", opts == [7, 14],
            f"cadeaux {opts}")
    # v3 (proposition) : mêmes règles que A, plus l'échelle des cosmétiques et « chaque jour au moins la veille ».
    name = "v3 proposée"
    rr, cal = runs[name], cals[name]
    print(f"\n--- {name}")
    chk("S1 v3 aucun palier sauté ; aucun palier raccourci de plus de 25 % par un cadeau (5 profils)",
        all(r["skipped"] == 0 and r["worst"] <= SHORT_MAX for r in rr.values()),
        f"pire {100 * max(r['worst'] for r in rr.values()):.1f} % (cadeau "
        f"{max(rr.values(), key=lambda r: r['worst'])['worst_at'][0]})")
    chk("S2 v3 plafonds des boosts (Fête <= 9 min par cadeau, boosts gagnés de la Config, <= 30 min, <= ×5)",
        boosts_ok(cal))
    chk("S3 v3 chocolat de chance : au plus CocoaMaxCups par cadeau, jamais vendu", all(g["cocoa"] <= cups for g in cal))
    ahead = v7[2] - col[name][2]
    chk(f"S4 v3 collection : avance du régulier <= {G.DEC120_MAX_AHEAD_WEEKS} sem. (DEC-120) ; les cosmétiques du "
        "calendrier sont hors de la collection des coffres", ahead <= G.DEC120_MAX_AHEAD_WEEKS, f"{ahead:+.2f} sem.")
    share = rr["central"]["w1"] / (G.PACK_MONEY_MIN + G.PACK_X2_MIN)
    w1_top = max((RARITY_RANK[r] for g in cal[:7] for _, _, r in g["cosm"] if r), default=-1)
    chk(f"S5 v3 pack « Pionnier » : 1re semaine < {100 * PACK_SHARE_MAX:.0f} % du pack en argent ; le pack garde le seul "
        "Divin de la 1re semaine (motoneige Pionnier) : aucun cosmétique Divin du calendrier avant le cadeau 8",
        share < PACK_SHARE_MAX and w1_top < RARITY_RANK["Divine"],
        f"{rr['central']['w1']:.1f} min = {100 * share:.0f} % ; meilleur skin de la 1re semaine : rang {w1_top} (Mythique)")
    items = [(fam, nm) for g in cal for fam, nm, _ in g["cosm"]]
    ladders = {}
    for k, g in enumerate(cal):
        for fam, _, r in g["cosm"]:
            if r and fam in (SKIS, TRAIL):
                ladders.setdefault(fam, []).append((k + 1, RARITY_RANK[r]))
    asc = all(all(b[1] > a[1] for a, b in zip(v, v[1:])) for v in ladders.values())
    skin_ok = all(fam in WORN for g in cal for fam, _, r in g["cosm"] if r)
    top7 = [r for _, _, r in cal[6]["cosm"]]
    top14 = [r for _, _, r in cal[13]["cosm"]]
    chk("S6v3 cosmétiques : chacun donné une seule fois ; skins de rareté seulement sur les cosmétiques portés (skis, "
        "traînée, compagnon), jamais sur un bâtiment ; échelles des skins strictement croissantes ; jour 7 = skin Mythique,"
        " jour 14 = Divin ; rien après le cadeau 14 (semaines générées : argent, boosts, coffres)",
        len(items) == len(set(items)) and skin_ok and asc and "Mythic" in top7 and "Divine" in top14
        and not any(g["cosm"] for g in cal[14:]),
        "skis " + " -> ".join(f"{k}:{r}" for k, r in ladders.get(SKIS, [])) + " ; traînée "
        + " -> ".join(f"{k}:{r}" for k, r in ladders.get(TRAIL, [])))
    vals = [money_of(g, G.open_times(30, 30, len(cal))[k])[0] for k, g in enumerate(cal[:28])]
    week1_ok = all(cal[k]["cosm"] for k in range(3, 7))  # jours 4 à 7 : chaque jour, un skin de rang plus haut
    mono = all(vals[k + 1] >= vals[k] - 1e-9 for w in (1, 2, 3) for k in range(7 * w, 7 * w + 6))
    chk("S7 v3 chaque jour au moins la veille : semaines 2, 3 et 4, l'argent du jour (joueur moyen) ne baisse jamais "
        "d'un jour au suivant ; semaine 1 (argent tenu par le pack) : un skin de rang plus haut chaque jour, du 4 au 7",
        mono and week1_ok, "semaine 2 : " + ", ".join(f"{v:.1f}" for v in vals[7:14]) + " ; générée : "
        + ", ".join(f"{v:.1f}" for v in vals[14:21]))

    ok = all(results)
    print(f"\n{sum(results)}/{len(results)} contrôles OK")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
