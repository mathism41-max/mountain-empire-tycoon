"""Pass de saison 1 (DEC-148 point 2, 299 R$) et bonus à deux (DEC-148 point 3, A2 : un coffre par jour pour les deux).

Propriétaire : game-economy-designer. Référence : docs/design/PASS_SAISON.md (v1, PROPOSITION : rien n'est branché,
aucune Config n'est changée, aucun produit Robux n'existe).
Usage : py -3 -I -X utf8 tools/validation/economy_season_pass_sim.py [-v] [--rapide]
  -v        : palier par palier, jour par jour, pour chaque profil.
  --rapide  : collection sur 60 parties au lieu de 200 (essais ; le document cite la version à 200 parties).
Python 3 standard, déterministe (graines fixes). LECTURE SEULE de la Config ; n'écrit aucun fichier.

Moteurs réutilisés (aucune valeur recopiée sans contrôle) :
- economy_calendar_weeks_sim (C) : calendrier v3 validé (DEC-147), argent d'un cadeau (C.money_of : recette, Fête,
  boosts gagnés de la Config, argent attendu du bonus des coffres borné à 6 min par jour), collection v7 ;
- economy_daily_gifts_sim (G) : 5 profils, recette au temps t, avance sur la courbe B, part d'un palier raccourcie.

Modèle de l'XP de saison (hypothèses écrites, à mesurer en Play) :
- 1 niveau de jeu gagné = 100 XP de saison (calcul en part du niveau en cours : XP gagnée / R(niveau) × 100). Rythme
  des niveaux du scénario central (ARBRE_COMPETENCES_XP §0 point 5 : niveau 24 à 1 h, 60 à 3 h, 168 à 10 h) ; après
  10 h, 15 niveaux par heure (HYPOTHÈSE : « un niveau toutes les 3 à 4 min », non simulé au-delà de 10 h).
- Plafond doux par jour : les 1 000 premières XP de saison venues des niveaux comptent en entier, le reste à 25 %.
- Quêtes : du jour 75 / 100 / 150 (Facile, Moyenne, Difficile), de la semaine 300 / 400 / 500 ; 3 + 3 tirées (QUETES_V2).
  Joueur de 15-20 min : 2 quêtes du jour et 1 de la semaine ; 30 min : 2,5 et 2 ; 1 h et plus : toutes.
- Rattrapage, gratuit pour tous : jours 22 à 28, toute l'XP de saison compte double.
- 20 paliers de 1 000 XP de saison ; saison de 28 jours ; le joueur qui joue depuis la sortie commence la saison 1 à son
  15e cadeau du jour (mise à jour 1, environ 2 semaines après la sortie, DEC-144 point 6).
- Récompense d'un palier : donnée au moment où le palier est franchi (interpolation dans la séance du jour).

Contrôles :
 X1 à X6 : rythme des paliers (joueur central, 15 min par jour, très actif, sensibilité, un jour sur deux, nouveau joueur).
 M1 : aucune récompense du pass (gratuite ou dorée, ni le rachat de toute la piste dorée d'un coup) ne raccourcit un
      palier de renommée de plus de 25 % ; aucun palier sauté (5 profils).
 M2 : la piste dorée (ce que les Robux ajoutent) avance le joueur central de moins de 1 % des 29 h.
 M3 : boosts : piste gratuite = boosts gagnés de la Config seulement, Fête <= 9 min par palier ; piste dorée : aucun
      boost ×3 ou plus, aucun chocolat de chance (DEC-107 ; l'exception DEC-138 ne couvre que le coffre de l'aurore).
 M4 : piste dorée : coffres « Épique minimum » (Sommet = Coffre Épique, Aurore = Coffre Légendaire, clé de glace =
      Coffre Mythique ; jamais le coffre de glace Épique+, dont la table de bonus donne de la chance), au moins une
      aurore ; aucun objet « Héritage de Steve » sur aucune piste (DEC-147).
 M5 : collection (DEC-120) : calendrier v3 + piste gratuite + coffre des amis (2 jours sur 7) : avance <= 2,5 semaines.
 F1 : variante sans hasard (joueur restreint par PolicyService) : chaque coffre doré remplacé par les éclats d'UN objet
      de la rareté de son nom, au choix ; valeur entre 0,8 et 1,25 fois celle du coffre ; aucun tirage.
 A1 : bonus à deux (A2, choix du créateur) : 1 Coffre Commun (pin) par jour au plus, sans argent ; effet sur les 29 h.
"""
from __future__ import annotations

import io
import os
import sys
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
with redirect_stdout(io.StringIO()):
    import economy_calendar_weeks_sim as C  # noqa: E402  (aucun effet : main() n'est pas appelé)
    import economy_chest_launch_sim as L  # noqa: E402

G = C.G
A = G.A
VERBOSE = "-v" in sys.argv

# =====================================================================================================================
# 1. PROPOSITION (miroir de docs/design/PASS_SAISON.md §2 à §4)
# =====================================================================================================================
PRICE_ROBUX = 299
TIERS, TIER_XP, SEASON_DAYS = 20, 1_000, 28
SEASON_START_GIFT = 15          # 1er jour de la saison = 15e cadeau du jour du joueur arrivé à la sortie
SEASON_PERIOD_DAYS = 35         # 4 semaines + 1 semaine de pause (guide Roblox) : hypothèse pour les saisons suivantes
LEVEL_XP = 100                  # XP de saison par niveau de jeu
DAILY_FULL = 1_000              # plafond doux : XP de saison des niveaux comptée en entier jusqu'ici, chaque jour
OVER_SHARE = 0.25               # au-delà
QUEST_DAILY = dict(Easy=75, Medium=100, Hard=150)
QUEST_WEEKLY = dict(Easy=300, Medium=400, Hard=500)
CATCHUP_FROM, CATCHUP_MULT = 22, 2
AFTER_10H_LEVELS_PER_H = 15     # HYPOTHÈSE (au-delà de la simulation de l'arbre)

# Familles de coffres et nom affiché proposé (PASS_SAISON §5 : coffres nommés par leur rareté ; identifiants inchangés).
CHEST_NAME = dict(Pine="Coffre Commun", Alpine="Coffre Rare", Summit="Coffre Épique", Glow="Coffre Légendaire",
                  IceEpic="Coffre Légendaire de glace", IceKey="Coffre Mythique")
GOLD_CHESTS_OK = ("Summit", "Glow", "IceKey")   # « Épique minimum » au sens des nouveaux noms
HERITAGE = ("skis de Steve", "traînée de Steve", "chien de Steve", "cabine-œuf")  # DEC-147 : calendrier seulement


def r(**kw):
    """Récompense d'un palier : forme de C.gift, plus éclats (shards) et cosmétiques (cosm : (famille, nom))."""
    shards = kw.pop("shards", 0)
    g = C.gift(**kw)
    g["shards"] = shards
    return g


X3 = C.X3  # boost gagné ×3 de 15 min (Config EconomyRenown.Boosts.Earned)

FREE = [  # piste gratuite, paliers 1 à 20
    r(chests=["Pine"]),                                                  # 1
    r(party=180),                                                        # 2  Fête 3 min
    r(cocoa=2),                                                          # 3  2 chocolats de chance
    r(chests=["Alpine"]),                                                # 4
    r(shards=60),                                                        # 5
    r(party=300),                                                        # 6  Fête 5 min
    r(shards=60),                                                        # 7
    r(cocoa=2, shards=40),                                               # 8
    r(chests=["Pine"], shards=40),                                       # 9
    r(boosts=[X3], chests=["Alpine"]),                                   # 10 mi-saison : ×3 15 min + Coffre Rare
    r(party=180, shards=60),                                             # 11
    r(cocoa=2),                                                          # 12
    r(shards=100),                                                       # 13
    r(party=300),                                                        # 14
    r(chests=["Summit"]),                                                # 15 un Coffre Épique sur la piste gratuite
    r(cocoa=2, chests=["Pine"]),                                         # 16
    r(shards=80),                                                        # 17
    r(party=300, shards=60),                                             # 18
    r(shards=100),                                                       # 19
    r(boosts=[X3], cosm=[("décor", "lanterne de la saison 1"), ("titre", "titre « Saison 1 »")]),  # 20
]

GOLD = [  # piste dorée, paliers 1 à 20 (toujours EN PLUS de la piste gratuite)
    r(cosm=[("motoneige", "habillage de motoneige « Givre »")]),          # 1
    r(chests=["Summit"]),                                                # 2
    r(shards=150),                                                       # 3
    r(cosm=[("traînée", "traînée de givre")]),                           # 4
    r(chests=["Summit"]),                                                # 5
    r(shards=150),                                                       # 6
    r(cosm=[("enseigne", "enseigne de guichet « Givre »")]),             # 7
    r(chests=["Glow"]),                                                  # 8
    r(cosm=[("motoneige", "habillage « Givre », version nuit")]),        # 9
    r(cosm=[("monument", "sculpture de glace de la place")]),            # 10
    r(chests=["Summit"]),                                                # 11
    r(shards=200),                                                       # 12
    r(cosm=[("cadre", "cadre de nom « Givre » (Mythique)")]),            # 13
    r(chests=["Glow"]),                                                  # 14
    r(party=300),                                                        # 15
    r(cosm=[("décor", "fanions « Givre » autour de la place")]),         # 16
    r(chests=["IceKey"]),                                                # 17
    r(cosm=[("traînée", "traînée de givre, version or")]),               # 18
    r(shards=300),                                                       # 19
    r(cosm=[("compagnon", "renard polaire de la saison 1")]),            # 20
]

# Variante sans hasard (joueur restreint par PolicyService, PASS_SAISON §4) : coffre -> éclats d'UN objet de la rareté
# de son nom (atelier : l'objet est choisi, rien n'est tiré) + bonus fixe sans chance.
FIXED = dict(Summit=("Epic", dict(shards=40)), Glow=("Legendary", dict(shards=120)),
             IceKey=("Mythic", dict(party=360)))  # clé : Grande Fête 6 min (signature de sa table)

# Bonus à deux (A2, choix du créateur, DEC-148 point 3) : 1 coffre par jour, pour chacun des deux joueurs.
FRIEND_CHEST = "Pine"
FRIEND_DAYS = dict(réaliste=(5, 6), abus=tuple(range(7)))   # jours de la semaine (0 = lundi) avec un ami présent

# Profils : ceux de G (nom, 1re séance, séances suivantes en min), plus « un jour sur deux » et « nouveau joueur ».
PROFILES = list(G.PROFILES)


# =====================================================================================================================
# 2. XP de saison
# =====================================================================================================================
def levels_at(t):
    """Niveau de jeu (continu) au temps de jeu t (min), scénario central de l'arbre."""
    pts = [(0, 0), (60, 24), (180, 60), (600, 168)]
    if t >= 600:
        return 168 + (t - 600) * AFTER_10H_LEVELS_PER_H / 60
    for (a, la), (b, lb) in zip(pts, pts[1:]):
        if t <= b:
            return la + (t - a) * (lb - la) / (b - a)
    return 168


def quests_of(per):
    if per <= 20:
        return QUEST_DAILY["Easy"] + QUEST_DAILY["Medium"], QUEST_WEEKLY["Easy"]
    if per < 60:
        return (QUEST_DAILY["Easy"] + QUEST_DAILY["Medium"] + QUEST_DAILY["Hard"] / 2,
                QUEST_WEEKLY["Easy"] + QUEST_WEEKLY["Medium"])
    return sum(QUEST_DAILY.values()), sum(QUEST_WEEKLY.values())


def season_days(first, per, every=1, fresh=False, level_mult=1.0):
    """Liste par jour de saison : (jour, début de séance t, durée, XP du jour, XP cumulée). every=2 : un jour sur deux.
    fresh : compte créé le 1er jour de la saison (tableau des quêtes ouvert après 25 min de station)."""
    if fresh:
        starts = {d: (d - 1) * per for d in range(1, SEASON_DAYS + 1)}
    else:
        times = G.open_times(first, per, SEASON_START_GIFT + SEASON_DAYS)
        starts = {d: times[SEASON_START_GIFT - 1 + d - 1] for d in range(1, SEASON_DAYS + 1)}
    played = [d for d in range(1, SEASON_DAYS + 1) if (d - 1) % every == 0]
    if fresh:  # temps de jeu cumulé du nouveau joueur : seulement les jours joués
        starts = {d: k * per for k, d in enumerate(played)}
    qd, qw = quests_of(per)
    last_of_week = {max(d for d in played if (d - 1) // 7 == w) for w in range(4) if any((d - 1) // 7 == w for d in played)}
    out, cum = [], 0.0
    for d in played:
        t0 = starts[d]
        lv = LEVEL_XP * (levels_at(t0 + per) - levels_at(t0)) * level_mult
        xp = min(lv, DAILY_FULL) + OVER_SHARE * max(0.0, lv - DAILY_FULL)
        quests_open = not fresh or t0 >= 25
        xp += (qd if quests_open else 0) + (qw if d in last_of_week and quests_open else 0)
        xp *= CATCHUP_MULT if d >= CATCHUP_FROM else 1
        out.append((d, t0, per, xp, cum + xp))
        cum += xp
    return out


def tier_times(days):
    """{palier: (jour, temps de jeu au franchissement)}."""
    res, prev = {}, 0.0
    for d, t0, per, xp, cum in days:
        for k in range(1, TIERS + 1):
            need = k * TIER_XP
            if k not in res and prev < need <= cum:
                res[k] = (d, t0 + per * (need - prev) / xp)
        prev = cum
    return res


def finish_day(tt):
    return tt[TIERS][0] if TIERS in tt else None


# =====================================================================================================================
# 3. Argent : calendrier v3 + récompenses du pass, sur la courbe B
# =====================================================================================================================
def v3_calendar(n):
    f2 = C.first_two(C.G.pre_dec146_cycle(C.G.read_daily_chests()))
    w1, w2, gen = C.variant_v3()
    return C.build(f2, w1, w2, gen, n=n)


def run_money(profile, tracks, tt, bulk_gold_at=None):
    """Avance (min) totale et due au pass ; pire part d'un palier raccourcie par UNE récompense du pass ; paliers sautés.
    tracks : listes de récompenses à donner aux paliers de tt ; bulk_gold_at : (t, liste) piste dorée d'un coup."""
    name, first, per = profile
    n = SEASON_START_GIFT + SEASON_DAYS + 7
    cal = v3_calendar(n)
    ev = [(t, 0, g) for t, g in zip(G.open_times(first, per, n), cal)]
    for track in tracks:
        for k, (d, t) in tt.items():
            ev.append((t, 1, track[k - 1]))
    if bulk_gold_at is not None:
        t, items = bulk_gold_at
        merged = C.gift(party=sum(g["party"] for g in items), chests=[c for g in items for c in g["chests"]],
                        boosts=[b for g in items for b in g["boosts"]])
        ev.append((t, 1, merged))
    ev.sort(key=lambda e: (e[0], e[1]))
    shift = adv = adv_pass = mins_pass = worst = 0.0
    skipped = 0
    for t, src, g in ev:
        tv = t + shift
        if tv >= A.T_END:
            continue
        mins, _ = C.money_of(g, tv)
        if src == 1:
            mins_pass += mins
        if not (A.PAL_EXT[1][0] <= tv < A.T_END) or mins <= 0:
            continue
        tau = G.advance(tv, mins * G.rate(tv))
        crossed, share = G.shortened(tv, tau)
        if src == 1:
            worst = max(worst, share)
            skipped += 1 if crossed >= 2 else 0
            adv_pass += tau
        shift += tau
        adv += tau
    return dict(adv=adv, adv_pass=adv_pass, mins_pass=mins_pass, worst=worst, skipped=skipped)


# =====================================================================================================================
# 4. Collection (DEC-120) : calendrier v3 + coffres du pass (saisons répétées) + coffre des amis
# =====================================================================================================================
def collection_cal(tt, tracks, friend_days=(), seasons=99):
    n = 7 * C.G.V6.WEEKS_BY["regular"] + 14
    cal = [dict(g, chests=list(g["chests"])) for g in v3_calendar(n)]
    start = SEASON_START_GIFT
    while start <= n and seasons > 0:
        seasons -= 1
        for track in tracks:
            for k, (d, _) in tt.items():
                gnum = start + d - 1
                if gnum <= n:
                    cal[gnum - 1]["chests"] += track[k - 1]["chests"]
        start += SEASON_PERIOD_DAYS
    for gnum in range(1, n + 1):
        if (gnum - 1) % 7 in friend_days:
            cal[gnum - 1]["chests"].append(FRIEND_CHEST)
    return cal


# =====================================================================================================================
# 5. Valeur (réutilisée par economy_robux_prices_sim, section S)
# =====================================================================================================================
def chest_value_min():
    chests, _, ice, _, _, _ = L.read_shop()
    odds = {k: chests[k]["odds"] for k in ("Summit", "Glow")}
    odds["IceKey"] = ice["IceChestOdds"]
    return {k: L.value_min(o) for k, o in odds.items()}


def craft_shards():
    src = open(G.SHOP, encoding="utf-8").read()
    blk = src[src.index("CraftShards = table.freeze({"):]
    blk = blk[: blk.index("})")]
    import re
    return {k: int(v.replace("_", "")) for k, v in re.findall(r"(\w+) = ([\d_]+)", blk)}


def fixed_ratio():
    """Valeur de la variante sans hasard / valeur du coffre, en minutes de vitrine (éclats au taux de l'atelier)."""
    val = chest_value_min()
    craft = craft_shards()
    per_shard = L.REF_VALUE_MIN["Legendary"] / craft["Legendary"]
    out = {}
    for k, (rar, extra) in FIXED.items():
        fixed = L.REF_VALUE_MIN[rar] + extra.get("shards", 0) * per_shard
        out[k] = (fixed / val[k], craft[rar], rar)
    return out


def gold_summary():
    chests = [c for g in GOLD for c in g["chests"]]
    cosm = [nm for g in GOLD for _, nm in g["cosm"]]
    return dict(chests=chests, cosm=cosm, shards=sum(g["shards"] for g in GOLD),
                party_min=sum(g["party"] for g in GOLD) / 60, boosts=[b for g in GOLD for b in g["boosts"]],
                cocoa=sum(g["cocoa"] for g in GOLD))


# =====================================================================================================================
def main():
    results, pending = [], []

    def chk(code, text, ok, detail=""):
        results.append(bool(ok))
        print(f" [{'OK' if ok else 'ÉCHEC'}] {code} {text}" + (f" : {detail}" if detail else ""))

    print(f"Pass de saison 1 : {PRICE_ROBUX} R$, {TIERS} paliers de {TIER_XP} XP de saison, {SEASON_DAYS} jours ; "
          f"rattrapage ×{CATCHUP_MULT} à partir du jour {CATCHUP_FROM}")

    # ---------------- X. Rythme des paliers
    print("\n=== X. Rythme des paliers (jour où le palier 5 / 10 / 15 / 20 est franchi) ===")
    tts = {}
    for name, first, per in PROFILES:
        tt = tier_times(season_days(first, per))
        tts[name] = tt
        print(f"  {name:<14} {per:>3} min/j | " + " / ".join(str(tt[k][0]) if k in tt else "-" for k in (5, 10, 15, 20))
              + f" | XP du 1er jour {season_days(first, per)[0][3]:.0f}")
    central = next(p for p in PROFILES if p[0] == "central")
    rapide = next(p for p in PROFILES if p[0] == "départ rapide")
    other = tier_times(season_days(central[1], central[2], every=2))
    fresh = tier_times(season_days(0, 30, fresh=True))
    slow = tier_times(season_days(central[1], central[2], level_mult=0.75))
    slow15 = tier_times(season_days(rapide[1], rapide[2], level_mult=0.75))
    x2 = tier_times(season_days(central[1], central[2], level_mult=1.25))
    print(f"  central, 1 jour sur 2 : palier {max(other) if other else 0} au jour 28 ; fini au jour {finish_day(other)}")
    print(f"  nouveau joueur (compte créé au 1er jour, 30 min/j) : fini au jour {finish_day(fresh)}")
    print(f"  sensibilité niveaux ×0,75 : central fini au jour {finish_day(slow)} ; 15 min/j : palier "
          f"{max(slow15) if slow15 else 0} au jour 28")
    print(f"  pass Argent ×2 (hypothèse : niveaux ×1,25) : central fini au jour {finish_day(x2)}")
    if VERBOSE:
        for name, first, per in PROFILES:
            print(f"   {name}: " + ", ".join(f"j{d}:{cum:.0f}" for d, _, _, _, cum in season_days(first, per)))
    fc = finish_day(tts["central"])
    chk("X1", "joueur central (30 min par jour) : 20 paliers entre le jour 15 et le jour 23 (environ 3 semaines)",
        fc is not None and 15 <= fc <= 23, f"jour {fc}")
    fr = finish_day(tts["départ rapide"])
    chk("X2", "joueur de 15 min par jour : 20 paliers avant la fin (jour 28), rattrapage compris",
        fr is not None and fr <= SEASON_DAYS, f"jour {fr}")
    fa = finish_day(tts["très actif"])
    chk("X3", "très actif (2 h par jour) : pas avant le jour 10 (plafond doux)", fa is not None and fa >= 10, f"jour {fa}")
    chk("X4", "sensibilité : niveaux 25 % plus lents, le joueur central finit quand même", finish_day(slow) is not None,
        f"jour {finish_day(slow)}")
    chk("X5", "joueur central qui joue un jour sur deux : au moins le palier 18 (le compagnon du palier 20 reste "
        "atteignable en jouant un peu plus)", max(other, default=0) >= 18, f"palier {max(other, default=0)}")
    chk("X6", "nouveau joueur arrivé au 1er jour de la saison (30 min par jour) : finit la saison",
        finish_day(fresh) is not None, f"jour {finish_day(fresh)}")

    # ---------------- M. Argent
    print("\n=== M. Argent et courbe B (avance due au pass, en minutes de jeu ; calendrier v3 en fond) ===")
    worst_all, skipped_all, rows = 0.0, 0, {}
    for prof in PROFILES:
        tt = tts[prof[0]]
        free = run_money(prof, [FREE], tt)
        both = run_money(prof, [FREE, GOLD], tt)
        last_t = max(t for _, t in tt.values())
        bulk = run_money(prof, [FREE], tt, bulk_gold_at=(last_t, GOLD))
        rows[prof[0]] = (free, both, bulk)
        worst_all = max(worst_all, free["worst"], both["worst"], bulk["worst"])
        skipped_all += free["skipped"] + both["skipped"] + bulk["skipped"]
        print(f"  {prof[0]:<14} | gratuite {free['mins_pass']:5.1f} min de recette -> avance {free['adv_pass']:5.1f} min"
              f" | + dorée {both['mins_pass'] - free['mins_pass']:5.1f} min -> avance "
              f"{both['adv_pass'] - free['adv_pass']:5.1f} min | pire palier {100 * max(free['worst'], both['worst'], bulk['worst']):4.1f} %")
    chk("M1", "aucune récompense du pass (ni toute la piste dorée rachetée d'un coup) ne raccourcit un palier de plus "
        "de 25 % ; aucun palier sauté (5 profils)", worst_all <= C.SHORT_MAX and skipped_all == 0,
        f"pire {100 * worst_all:.1f} %, sautés {skipped_all}")
    free_c, both_c, _ = rows["central"]
    gold_adv = both_c["adv_pass"] - free_c["adv_pass"]
    chk("M2", "piste dorée : le joueur central finit le contenu moins de 1 % plus tôt (29 h = 1 740 min)",
        gold_adv <= 0.01 * A.T_END, f"{gold_adv:.1f} min (piste gratuite : {free_c['adv_pass']:.1f} min)")
    party_cap = G.PC.load_config()["Boosts"]["Party"]["MaxRemainingSeconds"]
    free_ok = all(g["party"] <= party_cap and all((m, s) in C.EARNED.items() for m, s in g["boosts"])
                  and sum(s for _, s in g["boosts"]) <= C.BOOST_CAP_S and g["cocoa"] <= 2 for g in FREE)
    gs = gold_summary()
    gold_ok = all(g["party"] <= party_cap for g in GOLD) and not gs["boosts"] and gs["cocoa"] == 0
    chk("M3", "boosts : piste gratuite = boosts gagnés de la Config (×3 15 min), Fête <= 9 min, <= 2 chocolats par "
        "palier ; piste dorée : aucun boost ×3 ou plus, aucun chocolat de chance", free_ok and gold_ok,
        f"dorée : Fêtes {gs['party_min']:.0f} min, boosts {gs['boosts']}, chocolats {gs['cocoa']}")
    names = [nm for g in FREE + GOLD for _, nm in g["cosm"]]
    m4 = (all(c in GOLD_CHESTS_OK for c in gs["chests"]) and "Glow" in gs["chests"]
          and not any(h in nm for nm in names for h in HERITAGE) and len(names) == len(set(names)))
    chk("M4", "piste dorée : coffres Épique minimum (Coffre Épique, Légendaire, Mythique ; jamais le coffre de glace "
        "Épique+), au moins un coffre de l'aurore ; aucun objet de Steve ; chaque cosmétique donné une fois", m4,
        ", ".join(f"{gs['chests'].count(k)} × {CHEST_NAME[k]}" for k in GOLD_CHESTS_OK))

    # ---------------- A. Bonus à deux
    print("\n=== A. Bonus à deux (A2) : 1 Coffre Commun (pin) par jour pour chacun des deux joueurs ===")
    pine_money = C.CHEST_MONEY["Pine"]
    print(f"  argent attendu du bonus d'un coffre en pin : {pine_money:.2f} min de recette (table Pine : vitesse, "
          f"éclats, chocolat) ; 1 par jour au plus = {7 * pine_money:.2f} min par semaine")
    chk("A1", "le coffre des amis ne verse aucun argent : effet sur les 29 h nul (0 min)", pine_money == 0,
        f"{pine_money:.2f} min par coffre")

    # ---------------- Collection
    print(f"\n=== Collection (moteur v7, {G.RUNS} parties, joueur régulier ; saisons répétées tous les "
          f"{SEASON_PERIOD_DAYS} jours, même contenu : HYPOTHÈSE) ===")
    v7 = G.collection("regular", [])
    tt = tts["central"]
    variants = {
        "calendrier v3 seul": collection_cal(tt, []),
        "+ piste gratuite (saison 1 seule)": collection_cal(tt, [FREE], seasons=1),
        "+ piste gratuite": collection_cal(tt, [FREE]),
        "+ amis 2 j/7 (sans pass)": collection_cal(tt, [], FRIEND_DAYS["réaliste"]),
        "+ gratuite + amis 2 j/7": collection_cal(tt, [FREE], FRIEND_DAYS["réaliste"]),
        "+ gratuite + amis 7 j/7": collection_cal(tt, [FREE], FRIEND_DAYS["abus"]),
        "+ gratuite + dorée (acheteur)": collection_cal(tt, [FREE, GOLD]),
    }
    ahead = {}
    for name, cal in variants.items():
        med, full, mean = C.collection(cal)
        ahead[name] = v7[2] - mean
        print(f"  {name:<34} | médiane sem. {med:>3}, {full:>3}/{G.RUNS} en 1 an, moyenne {mean:5.1f} "
              f"(avance {ahead[name]:+.2f} sem.)")
    # M5 n'est PAS desserré : la garde de DEC-120 (2,5 semaines) est déjà prise à ~1,5 semaine par le calendrier v3, et
    # DEC-148 demande des coffres sur la piste gratuite et un coffre des amis. Contradiction signalée au créateur
    # (PASS_SAISON §8, question 1) : le contrôle reste affiché « À TRANCHER » et ne compte pas comme passé.
    m5 = ahead["+ gratuite + amis 2 j/7"] <= G.DEC120_MAX_AHEAD_WEEKS
    pending.append(("M5", m5))
    print(f" [{'OK' if m5 else 'À TRANCHER'}] M5 DEC-120 : calendrier v3 + piste gratuite (saisons répétées) + coffre "
          f"des amis (2 jours sur 7) : avance <= 2,5 semaines : {ahead['+ gratuite + amis 2 j/7']:+.2f} sem. "
          "(décision du créateur : garde de DEC-120 pour les saisons)")

    # ---------------- F. Variante sans hasard
    print("\n=== F. Variante sans hasard (joueur restreint par PolicyService) ===")
    fx = fixed_ratio()
    for k, (ratio, shards, rar) in fx.items():
        extra = FIXED[k][1]
        bonus = (f"{extra['shards']} éclats de bonus" if "shards" in extra else f"Grande Fête {extra['party'] // 60} min")
        print(f"  {CHEST_NAME[k]:<20} -> {shards} éclats (1 objet {L.RAR_FR[rar]} au choix) + {bonus} : "
              f"{ratio:.2f} × la valeur du coffre")
    chk("F1", "chaque coffre doré a une variante fixe (objet choisi à l'atelier, aucun tirage) qui vaut 0,8 à 1,25 fois "
        "le coffre", all(0.8 <= v[0] <= 1.25 for v in fx.values()),
        ", ".join(f"{k} {v[0]:.2f}" for k, v in fx.items()))

    ok = all(results)
    todo = [c for c, v in pending if not v]
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok else 'ÉCHECS'} ({sum(results)}/{len(results)})"
          + (f" ; à trancher par le créateur : {', '.join(todo)}" if todo else ""))
    return 0 if ok and not todo else 1


if __name__ == "__main__":
    sys.exit(main())
