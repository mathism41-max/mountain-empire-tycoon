"""Liste v6 des objets de coffre (DEC-097 points 12 à 20, DEC-098) : nombres par rareté, collection, givré, diamant
givré, objets secrets (lanterne d'Émile, boule à neige, clé de glace), boussole des sommets, étoiles des doublons,
vitrine, vitesses hors course et sauvegarde.

Propriétaire : game-economy-designer. Référence : docs/design/ECONOMIE_BOUTIQUE_V2.md §17.
Usage : py -3 -I -X utf8 tools/validation/economy_chest_v6_sim.py [-v]
Python 3 standard, sans dépendance, DÉTERMINISTE (graines fixes). Réutilise economy_shop_v2_sim (coffres, chances,
pitié, éclats, prix dérivés de la vraie courbe de revenu) SANS le modifier ; lecture seule de la Config (par ce module).
Aucune valeur de Config n'est écrite : la v6 est une proposition (Config/EconomyShop garde 96 objets, contrôle K1 du
simulateur v2 inchangé).

Profils de joueur (hypothèses écrites au §17.3 du document) :
 - peu actif   : 30 min par jour, 4 jours par semaine, n'achète aucun coffre ;
 - régulier    : 1 h par jour, tous les jours, n'achète aucun coffre (même calendrier que free_player du v2) ;
 - très actif  : 2 h par jour, tous les jours, met 15 % des recettes clients dans des coffres de l'aurore
                 (≈ 2 min de revenu chacun en moyenne sur la courbe B) : 63 coffres de l'aurore achetés par semaine.
"""

from __future__ import annotations

import math
import os
import random
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_shop_v2_sim as S  # noqa: E402

VERBOSE = "-v" in sys.argv
RAR = S.RAR
FR = S.RAR_FR

# =====================================================================================================================
# 1. VALEURS PROPOSÉES (miroir de ECONOMIE_BOUTIQUE_V2 §17)
# =====================================================================================================================
ITEMS_V5 = dict(Common=30, Rare=24, Epic=18, Legendary=12, Mythic=8, Divine=4)  # Config actuelle (DEC-096)
ITEMS_V6 = dict(Common=30, Rare=24, Epic=18, Legendary=16, Mythic=12, Divine=6)  # 106 objets de coffre

# Liste v6 par rareté et catégorie (doit faire exactement ITEMS_V6 ; contrôle V1)
CATALOG_V6 = {
    "Common": dict(Companion=2, Decor=10, Facade=4, Trinket=8, Emote=3, Title=3),
    "Rare": dict(Companion=2, Ride=2, Outfit=9, Effect=3, Emote=3, Gadget=2, Decor=3),
    "Epic": dict(Companion=2, Ride=2, Outfit=4, Effect=2, Emote=2, Gadget=3, Decor=3),
    "Legendary": dict(Companion=1, Ride=2, Monument=4, Outfit=2, Effect=2, Emote=1, Title=1, Gadget=3),
    "Mythic": dict(Companion=1, Ride=1, Monument=4, Outfit=2, Effect=1, Gadget=3),
    "Divine": dict(Companion=1, Ride=1, Monument=1, Outfit=1, Gadget=2),
}
GADGETS_V6 = 13  # DEC-097 point 17 : 13 objets à utiliser (contrôle V1)
MONUMENTS_V6 = 9  # point 19 : 4 Légendaires, 4 Mythiques, 1 Divine

# Vitrine v6 : offre -25 % Mythique 3 jours par semaine (dimanche, mercredi, samedi), Légendaire les 4 autres jours.
MYTHIC_OFFER_WD_V6 = (0, 3, 6)

# Surprises (sur chaque ouverture de coffre ; tirées par le serveur APRÈS l'objet, affichées avant l'ouverture)
FROST_P = 1 / 50  # givré : version givrée de l'objet tiré, toutes raretés
FROST_GLOBE_MULT = 2  # boule à neige : givré x2 pendant la chute de neige (jamais le diamant ni les secrets)
DIAMOND_P = 1 / 1_000  # diamant givré : seulement si l'objet tiré est Légendaire ou mieux
SECRET_P = dict(Pine=1 / 13_000, Alpine=1 / 9_300, Summit=1 / 5_100, Glow=1 / 3_600)  # ≈ même chance par minute payée
SECRETS = ("SecretLantern", "SecretSnowGlobe", "SecretIceKey")
STAR_MAX = 3  # un doublon = une étoile (jusqu'à 3) ET ses éclats habituels (atelier inchangé)

# Boule à neige de la vallée : 10 min, recharge 2 h (horloge du serveur), flocons dorés à attraper -> éclats
GLOBE_MIN, GLOBE_RECHARGE_MIN = 10, 120
GLOBE_FLAKES, GLOBE_SHARDS_PER_FLAKE = 5, 1  # 5 éclats au plus par chute de neige et par joueur (essais : 24 -> 30 %
# des éclats du régulier, 12 -> 18 %, 6 -> 10,1 % : trop)
GLOBE_USES_PER_WEEK = dict(little=4, regular=7, active=7)  # une chute par session (sessions < 2 h ou une par jour)
GLOBE_SPEED = 0.10

# Clé de glace : grotte de 5 coffres de glace par semaine (lundi 00:00 UTC), chacun « Légendaire ou mieux »
# (chances relatives du coffre de l'aurore sur Légendaire / Mythique / Divine), + 1 coffre de glace par ami invité et
# par semaine (pour l'AMI, au plus 1 par semaine quelle que soit la grotte).
KEY_CHESTS_PER_WEEK = 5
KEY_ODDS = dict(Legendary=2600, Mythic=1100, Divine=500)  # = coffre de l'aurore, Légendaire ou mieux
KEY_ODDS_ALT = "4 coffres du sommet + 1 coffre « Légendaire ou mieux »"  # variante B (RETENUE : « 5 coffres qui
# donnent au moins un Légendaire », lecture littérale ; la variante A raccourcit trop la collection d'un chanceux)

# Boussole des sommets (Mythique) : coffres cachés visibles par son seul propriétaire, remis chaque lundi
COMPASS_WEEKLY = ["Pine", "Pine", "Alpine"]  # essai 2 alpins + 1 sommet : -13 semaines, trop

# Lanterne d'Émile : une fois, 4 gravures, quête en 3 étapes, cache = 1 coffre de l'aurore
LANTERN_REWARD = ["Glow"]

# Vitesses hors course (part de la vitesse des skis offerts) ; en course : 0 pour tous
RIDE_SPEED = dict(Free=0.0, Rare=0.05, Epic=0.10, Legendary=0.15, Mythic=0.20, Divine=0.25)
FORGE_SPEED = 0.10  # forge de braise (Mythique) : affûtage 10 min, toi et tes amis proches
DASH_SPEED, DASH_S, DASH_RECHARGE_S = 0.20, 2, 15  # chamois de braise : élan
SPEED_CAP = 0.50  # plafond de tous les bonus de vitesse cumulés, hors course
SKI_MAX = 80  # studs/s, piste rouge ou noire (skis offerts, §8)

# Profils (coffres par semaine) ; calendrier gratuit = celui de economy_shop_v2_sim.free_player
GIFT_CYCLE = [S.GIFT_CHEST[d] for d in range(1, 8)]
ONCE = ["Alpine"] * 10 + ["Pine"] * 6 + ["Alpine"] * 4 + ["Summit"] * 3 + ["Glow"] * 2 + ["Summit"] * S.RACE_TRACKS
ACTIVE_BOUGHT_GLOW = 63  # 2 h x 7 j x 15 % / 2 min par coffre de l'aurore
WEEKS = 52
WEEKS_BY = dict(little=104, regular=104, active=52)  # horizon : 2 ans pour mesurer la fin de collection
# Réglage proposé pour les coffres gratuits (None = calendrier actuel) : "WeeklyUp" = quête de la semaine Moyenne ->
# coffre du sommet (au lieu d'alpin) et Difficile -> coffre de l'aurore (au lieu du sommet). Essais du 2026-12-09 :
# Difficile seule -> aurore : 111/200 en un an ; + cadeau du jour 5 -> aurore : 200/200, médiane 39 semaines (trop
# généreux, la v5 était à 46).
FREE_VARIANT_PROPOSED = "WeeklyUp"

# Sauvegarde
SAVE_V18_WORST = 23_035  # pire cas mesuré aujourd'hui (v18), budget DEC-065
SAVE_BUDGET, SAVE_MARGIN = 24_576, 1_024
SCHEMA_MAX_COSMETICS_NOW, SCHEMA_MAX_COSMETICS_V6 = 96, 256
OLD_ID_BYTES = 19  # "Identifiant16car", dans la liste collection.o


# =====================================================================================================================
# 2. Tirages
# =====================================================================================================================
def weekly_free(profile, week, claim_index, variant=None):
    """Coffres gratuits de la semaine. Renvoie (liste, nouvel indice du cadeau du jour)."""
    out = []
    if profile == "little":  # 4 cadeaux par semaine (le cycle avance à chaque cadeau réclamé), 2 quêtes Difficiles
        for _ in range(4):
            out.append(GIFT_CYCLE[claim_index % 7])
            claim_index += 1
        out += ["Pine"] * 2 + ["Pine", "Alpine"]  # quêtes du jour Difficiles ; semaine Facile + Moyenne (2 h cumulées)
        if week <= 20:
            out += ONCE[(week - 1) * 3 // 2:(week - 1) * 3 // 2 + 1] if (week - 1) * 3 // 2 < len(ONCE) else []
    else:
        out += GIFT_CYCLE + ["Pine"] * 7 + (["Pine", "Summit", "Glow"] if variant == "WeeklyUp" else
                                            ["Pine", "Alpine", "Summit"])
        if week <= 10:
            out += ONCE[(week - 1) * 3:(week - 1) * 3 + 3]
    if profile == "active":
        out += ["Glow"] * ACTIVE_BOUGHT_GLOW
    return out, claim_index


class Player:
    def __init__(self, items, seed):
        self.items = items
        self.rng = random.Random(seed)
        self.copies = {r: [0] * items[r] for r in RAR}  # exemplaires reçus par objet (1 = possédé, 2+ = doublons)
        self.frost = {r: [False] * items[r] for r in RAR}
        self.diamond = {r: [False] * items[r] for r in RAR}
        self.shards = 0
        self.shards_total = 0
        self.shards_from_globe = 0
        self.pity = {k: [0] * len(S.CHESTS[k]["pity"]) for k in S.KINDS}
        self.secrets = []
        self.n_open = 0
        self.n_frost = 0
        self.n_diamond = 0
        self.n_legplus = 0

    def owned(self):
        return sum(1 for r in RAR for c in self.copies[r] if c > 0)

    def total(self):
        return sum(self.items.values())

    def stars3(self):
        return sum(1 for r in RAR for c in self.copies[r] if c >= 1 + STAR_MAX)

    def craft(self):
        while True:
            missing = [r for r in RAR if 0 in self.copies[r]]
            if not missing:
                return
            top = missing[-1]
            if self.shards < S.CRAFT_SHARDS[top]:
                return
            self.shards -= S.CRAFT_SHARDS[top]
            self.copies[top][self.copies[top].index(0)] = 1

    def receive(self, r, frost_mult=1.0, can_diamond=True):
        i = self.rng.randrange(self.items[r])
        self.copies[r][i] += 1
        if self.copies[r][i] > 1:
            self.shards += S.DUP_SHARDS[r]
            self.shards_total += S.DUP_SHARDS[r]
        if r in ("Legendary", "Mythic", "Divine"):
            self.n_legplus += 1
            if can_diamond and self.rng.random() < DIAMOND_P:
                self.n_diamond += 1
                self.diamond[r][i] = True
                self.frost[r][i] = True
                return
        if self.rng.random() < FROST_P * frost_mult:
            self.n_frost += 1
            self.frost[r][i] = True

    def open(self, kind, frost_mult=1.0):
        self.n_open += 1
        r = S.draw(kind, self.pity[kind], self.rng)
        self.receive(r, frost_mult)
        left = [s for s in SECRETS if s not in self.secrets]
        if left and self.rng.random() < SECRET_P[kind]:
            self.secrets.append(left[self.rng.randrange(len(left))])
        self.craft()

    def open_key_chest(self):
        """Coffre de glace : Légendaire ou mieux, chances relatives du coffre de l'aurore ; ne touche aucune pitié."""
        self.n_open += 1
        tot = sum(KEY_ODDS.values())
        x = self.rng.random() * tot
        for r, w in KEY_ODDS.items():
            if x < w:
                break
            x -= w
        self.receive(r)
        self.craft()

    def add_globe_shards(self, n):
        self.shards += n
        self.shards_total += n
        self.shards_from_globe += n
        self.craft()


def run_profile(profile, items, seed, weeks=None, globe_from=None, key_from=None, compass_from=None,
                frost_mult_share=0.0, key_variant="B", free_variant=None, globe_shards=None):
    """Une partie d'un an. frost_mult_share : part des ouvertures faites sous la neige de la boule (givré x2).
    Renvoie (joueur, {semaine: objets possédés}, semaine de la collection complète ou None)."""
    weeks = weeks or WEEKS_BY[profile]
    per_use = GLOBE_FLAKES * GLOBE_SHARDS_PER_FLAKE if globe_shards is None else globe_shards
    p = Player(items, seed)
    claim = 0
    curve, done_week = {}, None
    for week in range(1, weeks + 1):
        chests, claim = weekly_free(profile, week, claim, free_variant)
        if compass_from is not None and week >= compass_from:
            chests += COMPASS_WEEKLY
        for k in chests:
            mult = FROST_GLOBE_MULT if (globe_from is not None and week >= globe_from and
                                        p.rng.random() < frost_mult_share) else 1.0
            p.open(k, mult)
        if key_from is not None and week >= key_from:
            if key_variant == "A":
                for _ in range(KEY_CHESTS_PER_WEEK):
                    p.open_key_chest()
            else:  # variante B : 4 coffres du sommet + 1 coffre « Légendaire ou mieux »
                for _ in range(KEY_CHESTS_PER_WEEK - 1):
                    p.open("Summit")
                p.open_key_chest()
        if globe_from is not None and week >= globe_from:
            p.add_globe_shards(GLOBE_USES_PER_WEEK[profile] * per_use)
        curve[week] = p.owned()
        if done_week is None and p.owned() == p.total():
            done_week = week
    return p, curve, done_week


def batch(profile, items, runs=200, seed0=1_000, **kw):
    res = [run_profile(profile, items, seed0 + i, **kw) for i in range(runs)]
    players = [r[0] for r in res]
    tot = sum(items.values())
    yrs = (kw.get("weeks") or WEEKS_BY[profile]) / 52  # moyennes ramenées à UN an
    share = {w: statistics.median(r[1][w] for r in res) / tot for w in (1, 2, 4, 8, 12, 26, 52)}
    done = sorted((r[2] if r[2] is not None else 999) for r in res)
    med_done = done[len(done) // 2]
    p90_done = done[int(0.9 * len(done)) - 1]
    complete = sum(1 for d in done if d <= WEEKS)
    agg = dict(open=statistics.mean(p.n_open for p in players) / yrs,
               frost=statistics.mean(p.n_frost for p in players) / yrs,
               diamond=statistics.mean(p.n_diamond for p in players) / yrs,
               legplus=statistics.mean(p.n_legplus for p in players) / yrs,
               secrets=statistics.mean(len(p.secrets) for p in players) / yrs,
               stars3=statistics.median(p.stars3() for p in players),
               shards=statistics.mean(p.shards_total for p in players) / yrs,
               globe=statistics.mean(p.shards_from_globe for p in players) / yrs, p90=p90_done)
    return share, med_done, complete, agg


def vitrine_gap(items, mythic_wd, days=400, start=20_000):
    """Écart maximal (jours) entre deux passages d'un même objet en vitrine (règle des 28 jours)."""
    seen, worst = {}, 0
    per_week = len(mythic_wd)
    leg_days = 7 - per_week
    for d in range(start, start + days):
        week, wd = divmod(d + 4, 7)
        show = []
        for k in range(2):
            show.append(("Common", (d * 2 + k) % items["Common"]))
            show.append(("Rare", (d * 2 + k) % items["Rare"]))
        show.append(("Epic", d % items["Epic"]))
        if wd in mythic_wd:
            show.append(("Mythic", (week * per_week + mythic_wd.index(wd)) % items["Mythic"]))
        else:
            nth = week * leg_days + sum(1 for x in range(wd) if x not in mythic_wd)
            show.append(("Legendary", nth % items["Legendary"]))
        for key in show:
            if key in seen:
                worst = max(worst, d - seen[key])
            seen[key] = d
    allitems = {(r, i) for r in ("Common", "Rare", "Epic", "Legendary", "Mythic") for i in range(items[r])}
    return worst, len(allitems - set(seen))


# =====================================================================================================================
# 3. Programme principal
# =====================================================================================================================
def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    tl = S.timeline()
    S.derive_prices(tl)
    print("Liste v6 des objets de coffre (DEC-097 points 12 à 20, DEC-098) : simulation\n")

    # ----- V1. Nombres
    n6 = sum(ITEMS_V6.values())
    cat_ok = all(sum(CATALOG_V6[r].values()) == ITEMS_V6[r] for r in RAR)
    gadgets = sum(CATALOG_V6[r].get("Gadget", 0) for r in RAR)
    monuments = sum(CATALOG_V6[r].get("Monument", 0) for r in RAR)
    print("=== V1. Nombres par rareté (v5 -> v6) ===")
    for r in RAR:
        print(f"  {FR[r]:<11} {ITEMS_V5[r]:>3} -> {ITEMS_V6[r]:>3}   " +
              ", ".join(f"{k} {v}" for k, v in CATALOG_V6[r].items()))
    print(f"  total objets de coffre : {sum(ITEMS_V5.values())} -> {n6} ; objets à utiliser {gadgets} ; monuments "
          f"{monuments} ; + 4 Limited + 3 objets secrets (hors coffres)")
    check("V1. la liste v6 fait exactement les nombres simulés par rareté (106), avec 13 objets à utiliser et 9 monuments",
          cat_ok and n6 == 106 and gadgets == GADGETS_V6 and monuments == MONUMENTS_V6,
          f"{n6} objets, {gadgets} à utiliser, {monuments} monuments")
    check("V1b. chaque rareté garde au moins autant d'objets que la suivante est rare (pyramide : Commun >= Rare >= ... >= "
          "Divine)", all(ITEMS_V6[RAR[i]] >= ITEMS_V6[RAR[i + 1]] for i in range(len(RAR) - 1)))

    # ----- Chances affichées
    print("\n=== Chances affichées avant l'ouverture (v6) : rareté, objet précis, givré, diamant givré, objet secret ===")
    print(f"  {'coffre':<20} " + " ".join(f"{FR[r][:6]:>7}" for r in RAR) + "  | objet précis Lég / Myth / Div | "
          "givré | diamant (par coffre) | secret")
    for k in S.KINDS:
        o = S.CHESTS[k]["odds"]
        leg = (o["Legendary"] + o["Mythic"] + o["Divine"]) / 10_000
        per = " / ".join(f"{o[r] / 100 / ITEMS_V6[r]:.3f} %" for r in ("Legendary", "Mythic", "Divine"))
        print(f"  {S.CHESTS[k]['name']:<20} " + " ".join(f"{o[r] / 100:6.2f}%" for r in RAR) +
              f"  | {per} | {FROST_P:.0%} | {leg * DIAMOND_P * 100:.4f} % (1 sur {1 / (leg * DIAMOND_P):,.0f}) | "
              f"1 sur {1 / SECRET_P[k]:,.0f}".replace(",", " "))
    per_min = {k: SECRET_P[k] / S.CHEST_PRICE_MIN[k] for k in S.KINDS}
    spread = max(per_min.values()) / min(per_min.values())
    print("  objet secret par minute de revenu payée (prix de référence) : " +
          ", ".join(f"{S.CHESTS[k]['name']} 1 sur {1 / per_min[k]:,.0f}".replace(",", " ") for k in S.KINDS))
    check("V2. objet secret : même chance par minute de revenu payée dans les 4 coffres (écart <= x1,25 : aucun coffre "
          "« ferme » à secrets)", spread <= 1.25, f"x{spread:.2f}")

    # ----- V3. Vitrine
    print("\n=== V3. Vitrine : règle des 28 jours avec 16 Légendaires et 12 Mythiques ===")
    for wd, label in (((0, 3), "Mythique 2 jours (actuel)"), (MYTHIC_OFFER_WD_V6, "Mythique 3 jours (proposé)")):
        g, miss = vitrine_gap(ITEMS_V6, wd)
        print(f"  {label:<28} : écart maximal {g} jours, objets jamais montrés {miss}")
        if wd == MYTHIC_OFFER_WD_V6:
            gap_v6, miss_v6 = g, miss
    check("V3. vitrine v6 : chaque objet vendable revient en 28 jours au plus (offre Mythique dimanche, mercredi et samedi ; "
          "Légendaire les 4 autres jours)", gap_v6 <= 28 and miss_v6 == 0, f"{gap_v6} jours")

    # ----- V4. Collection achetée (A8 / A9 du v2, nouveaux nombres)
    print("\n=== V4. Tout avoir en n'ouvrant qu'un type de coffre (400 parties, atelier compris) : v5 -> v6 ===")
    inc10 = S.inc(600)
    res = {}
    for kind in S.KINDS:
        row = []
        for items in (ITEMS_V5, ITEMS_V6):
            S.ITEMS.clear()
            S.ITEMS.update(items)
            med, p90 = S.collection_runs([kind], runs=400)
            row.append((med, p90))
        res[kind] = row
        (m5, e5), (m6, e6) = row
        print(f"  {S.CHESTS[kind]['name']:<20} ouvertures (médiane) {m5[0]:>5} -> {m6[0]:>5} ; minutes de revenu à 10 h "
              f"{m5[1] / inc10:6.0f} -> {m6[1] / inc10:6.0f} ; 9 sur 10 : {e6[0]}")
    S.ITEMS.clear()
    S.ITEMS.update(ITEMS_V5)
    best6 = min(res[k][1][0][1] for k in S.KINDS) / inc10
    check("V4. tout avoir coûte au moins 90 min de revenu à 10 h (A9 du v2, nombres v6)", best6 >= 90, f"{best6:.0f} min")
    never = all(res[k][1][1][0] < 20_000 for k in S.KINDS)
    check("V4b. on finit toujours par tout avoir (aucune partie bloquée avant 20 000 ouvertures, nombres v6)", never)

    # ----- V5. Profils : collection (régulier et peu actif sur 2 ans, très actif sur 1 an)
    print("\n=== V5. Collection, coffres gratuits (+ achats du très actif), 200 parties, médianes ===")
    print(f"  {'profil':<34} {'coffres/an':>10} | " + " ".join(f"s{w:<4}" for w in (1, 2, 4, 8, 12, 26, 52)) +
          " | tout (médiane / 9 sur 10) | tout en 1 an")
    prof = {}

    def label_done(w):
        return f"sem. {w}" if w < 999 else "> 2 ans"
    runs_list = [("little", "peu actif (30 min, 4 j)", None), ("regular", "régulier (1 h par jour)", None),
                 ("active", "très actif (2 h, achète)", None)]
    for profile, label, var in runs_list:
        for tag, items in (("v5", ITEMS_V5), ("v6", ITEMS_V6)):
            share, med_done, complete, agg = batch(profile, items, free_variant=var)
            prof[(profile, tag)] = (share, med_done, complete, agg)
            print(f"  {label + ' ' + tag:<34} {agg['open']:>10.0f} | " +
                  " ".join(f"{share[w]:5.0%}" for w in (1, 2, 4, 8, 12, 26, 52)) +
                  f" | {label_done(med_done):>9} / {label_done(agg['p90']):>9} | {complete}/200")
    for profile, label in (("little", "peu actif v6 + réglage"), ("regular", "régulier v6 + réglage")):
        share, med_done, complete, agg = batch(profile, ITEMS_V6, free_variant=FREE_VARIANT_PROPOSED)
        prof[(profile, "v6R")] = (share, med_done, complete, agg)
        print(f"  {label:<34} {agg['open']:>10.0f} | " + " ".join(f"{share[w]:5.0%}" for w in (1, 2, 4, 8, 12, 26, 52)) +
              f" | {label_done(med_done):>9} / {label_done(agg['p90']):>9} | {complete}/200")
    print("  (réglage : quête de la semaine Moyenne -> coffre du sommet au lieu d'alpin, Difficile -> coffre de l'aurore "
          "au lieu du sommet ; aucun argent, D11 non touchée ; le peu actif ne fait pas la Difficile)")
    reg6 = prof[("regular", "v6")]
    reg6r = prof[("regular", "v6R")]
    check("V5. régulier (n'achète rien) : au moins 40 % de la collection en 4 semaines (médiane), comme A10 du v2",
          reg6[0][4] >= 0.40, f"{reg6[0][4]:.0%}")
    check("V5b. régulier SANS réglage : tout en 18 mois au plus (médiane) ; la v6 allonge la collection (constat)",
          reg6[1] <= 78, f"semaine {reg6[1]}, 9 sur 10 : semaine {reg6[3]['p90']}")
    check("V5c. régulier AVEC le réglage proposé : au moins 80 % des parties ont TOUT en un an (A11 du v2 : 160 sur 200)",
          reg6r[2] >= 160, f"{reg6r[2]}/200")
    act6 = prof[("active", "v6")]
    check("V5d. très actif : la collection de base demande au moins 20 h de jeu (2 h par jour)", act6[1] * 14 >= 20,
          f"semaine {act6[1]} ≈ {act6[1] * 14} h")

    # ----- V6. Surprises : givré, diamant, secrets (calage sur le très actif)
    print("\n=== V6. Surprises par an (moyenne de 200 parties) ===")
    print(f"  {'profil':<26} {'ouvertures':>10} {'Lég+ tirés':>10} {'givrés':>7} {'diamants':>9} {'secrets':>8} "
          f"{'objets 3★':>9} {'éclats/an':>10}")
    for profile, label in (("little", "peu actif"), ("regular", "régulier"), ("active", "très actif")):
        a = prof[(profile, "v6")][3]
        print(f"  {label:<26} {a['open']:>10.0f} {a['legplus']:>10.0f} {a['frost']:>7.1f} {a['diamond']:>9.2f} "
              f"{a['secrets']:>8.2f} {a['stars3']:>9.0f} {a['shards']:>10.0f}")
    act = prof[("active", "v6")][3]
    reg = prof[("regular", "v6")][3]
    lit = prof[("little", "v6")][3]
    for label, a in (("peu actif", lit), ("régulier", reg), ("très actif", act)):
        print(f"  {label} : 1 diamant tous les {1 / max(a['diamond'], 1e-9):.1f} ans ; 1 objet secret tous les "
              f"{1 / max(a['secrets'], 1e-9):.1f} ans ; 1 givré tous les {52 / max(a['frost'], 1e-9):.1f} semaines")
    glow_leg = sum(S.effective_rates("Glow")[r] for r in ("Legendary", "Mythic", "Divine"))
    print(f"  ouvertures nécessaires en moyenne (tout coffre de l'aurore, pitié comprise : {glow_leg:.1%} de Légendaire "
          f"ou mieux) : diamant ≈ {1 / (glow_leg * DIAMOND_P):,.0f} coffres de l'aurore ; objet secret ≈ "
          f"{1 / SECRET_P['Glow']:,.0f} coffres de l'aurore ou {1 / SECRET_P['Pine']:,.0f} coffres en pin ; "
          f"givré = 1 ouverture sur {1 / FROST_P:.0f}".replace(",", " "))
    check("V6. givré : environ 1 ouverture sur 50 (calage : très actif 60 à 110 givrés par an)",
          60 <= act["frost"] <= 110, f"{act['frost']:.0f}")
    check("V6b. diamant givré : 1 ou 2 par an pour le très actif (moyenne entre 1,0 et 2,0)", 1.0 <= act["diamond"] <= 2.0,
          f"{act['diamond']:.2f}")
    check("V6c. objets secrets : environ 1 par an pour le très actif (0,7 à 1,3)", 0.7 <= act["secrets"] <= 1.3,
          f"{act['secrets']:.2f}")

    # ----- V7. Boule à neige
    print("\n=== V7. Boule à neige (boule reçue en semaine 1 : pire cas) ===")
    reg_base_done = prof[("regular", "v6")][1]
    for per_use in (24, 12, GLOBE_FLAKES * GLOBE_SHARDS_PER_FLAKE):
        s_, md, cp, a = batch("regular", ITEMS_V6, globe_from=1, globe_shards=per_use)
        tag = " <- retenu" if per_use == GLOBE_FLAKES * GLOBE_SHARDS_PER_FLAKE else ""
        print(f"  régulier, {per_use:>2} éclats par chute de neige : éclats des flocons {a['globe']:.0f} / an "
              f"({a['globe'] / a['shards']:.1%} des éclats) ; tout en semaine {md} (sans boule : {reg_base_done}){tag}")
        if tag:
            reg_globe = (md, a)
    for profile in ("regular", "active"):
        base = prof[(profile, "v6")]
        for share_label, share in (("ouvre au hasard (8 % sous la neige)", GLOBE_MIN / GLOBE_RECHARGE_MIN),
                                   ("garde tous ses coffres pour la neige", 1.0)):
            s_, md, cp, a = batch(profile, ITEMS_V6, globe_from=1, frost_mult_share=share)
            print(f"  {profile:<8} {share_label:<38} givrés/an {a['frost']:6.1f} (sans boule {base[3]['frost']:.1f}) ; "
                  f"diamants/an {a['diamond']:.2f} (sans {base[3]['diamond']:.2f})")
            if profile == "active" and share == 1.0:
                act_globe = (md, a)
    check("V7. boule à neige : les éclats des flocons font au plus 10 % des éclats du régulier et avancent sa collection "
          "complète de 4 semaines au plus", reg_globe[1]["globe"] / reg_globe[1]["shards"] <= 0.10 and
          reg_base_done - reg_globe[0] <= 4, f"{reg_globe[1]['globe'] / reg_globe[1]['shards']:.1%}, "
          f"semaine {reg_base_done} -> {reg_globe[0]}")
    check("V7b. boule à neige : le givré x2 ne touche ni le diamant ni les secrets (très actif : diamants inchangés à "
          "± 0,3 près)", abs(act_globe[1]["diamond"] - prof[("active", "v6")][3]["diamond"]) <= 0.3,
          f"{prof[('active', 'v6')][3]['diamond']:.2f} -> {act_globe[1]['diamond']:.2f}")

    # ----- V8. Clé de glace
    print("\n=== V8. Clé de glace (5 coffres de glace par semaine) ===")
    key_rows = {}
    for profile, kf in (("active", 4), ("active", 26), ("regular", 4), ("regular", 26)):
        for var in ("A", "B"):
            s, md, cp, a = batch(profile, ITEMS_V6, key_from=kf, key_variant=var, runs=200)
            key_rows[(profile, kf, var)] = (md, cp, a)
            base = prof[(profile, "v6")]
            print(f"  {profile:<8} clé dès la semaine {kf:>2}, variante {var} : collection complète semaine {md} "
                  f"(sans clé : {base[1]}) ; {cp}/200 en un an ; diamants/an {a['diamond']:.2f} "
                  f"(sans : {base[3]['diamond']:.2f}) ; éclats/an {a['shards']:,.0f}".replace(",", " "))
    print(f"  (variante A : 5 coffres « Légendaire ou mieux » ; variante B : {KEY_ODDS_ALT})")
    ka = key_rows[("active", 26, "B")]
    check("V8. clé de glace (variante B retenue) reçue en cours d'année : diamants du très actif <= 2,2 par an (reste « 1 ou 2 par an »)",
          ka[2]["diamond"] <= 2.2, f"{ka[2]['diamond']:.2f}")
    kr = key_rows[("regular", 4, "B")]
    base_reg = prof[("regular", "v6")][1]
    print(f"  régulier très chanceux (clé dès la semaine 4) : collection complète semaine {kr[0]} au lieu de {base_reg}")
    check("V8c. clé de glace (B) : même un régulier très chanceux (clé en semaine 4) ne finit pas la collection avant 26 "
          "semaines", kr[0] >= 26, f"semaine {kr[0]}")
    p_key26 = 1 - math.exp(-reg["secrets"] * 0.5 / 3)  # 1er secret tiré en 6 mois, et c'est la clé (1 sur 3)
    check("V8b. un objet secret n'est pas un raccourci : la probabilité qu'un régulier ait la clé avant 26 semaines est "
          "< 2 %", p_key26 < 0.02, f"{p_key26:.2%}")

    # ----- V9. Boussole
    print("\n=== V9. Boussole des sommets (3 coffres cachés par semaine : 2 en pin, 1 alpin) ===")
    for kf in (8, 26):
        s, md, cp, a = batch("regular", ITEMS_V6, compass_from=kf)
        print(f"  régulier, boussole dès la semaine {kf} : collection complète semaine {md} (sans : {base_reg}) ; "
              f"{cp}/200 en un an")
        if kf == 8:
            comp8 = md
    p_compass = 1 - (1 - 1 / ITEMS_V6["Mythic"]) ** (reg["legplus"] * 0.25)
    print(f"  probabilité qu'un régulier ait tiré la boussole en un an (≈ 25 % de ses Lég+ sont Mythiques) : "
          f"{p_compass:.0%}")
    check("V9. boussole : avance la collection complète du régulier de 6 semaines au plus", base_reg - comp8 <= 6,
          f"{base_reg} -> {comp8}")

    # ----- V10. Vitesses hors course
    print("\n=== V10. Vitesses hors course (part de la vitesse des skis offerts ; en course : 0 pour tous) ===")
    worst = RIDE_SPEED["Divine"] + GLOBE_SPEED + FORGE_SPEED + DASH_SPEED
    capped = min(worst, SPEED_CAP)
    for r in ("Rare", "Epic", "Legendary", "Mythic", "Divine"):
        v = RIDE_SPEED[r]
        print(f"  {FR[r]:<11} +{v:.0%} -> {SKI_MAX * (1 + v):.0f} studs/s au plus sur piste rouge ou noire")
    print(f"  pire cumul : glisse Divine {RIDE_SPEED['Divine']:.0%} + boule {GLOBE_SPEED:.0%} + forge {FORGE_SPEED:.0%} "
          f"+ élan {DASH_SPEED:.0%} = +{worst:.0%}, plafonné à +{capped:.0%} -> {SKI_MAX * (1 + capped):.0f} studs/s")
    check("V10. vitesses : chaque rareté de glisse va plus vite que la précédente, et le cumul de tous les bonus reste sous "
          "le plafond de +50 % (120 studs/s au plus)",
          all(RIDE_SPEED[RAR[i]] < RIDE_SPEED[RAR[i + 1]] for i in range(1, len(RAR) - 1)) and capped <= 0.50)

    # ----- V11. Sauvegarde
    print("\n=== V11. Sauvegarde (JSON compact estimé) ===")
    n = SCHEMA_MAX_COSMETICS_V6
    b64 = lambda bits: math.ceil(bits / 6)  # noqa: E731
    diamonds_cap = 40
    parts = {
        f"objets possédés : bits sur l'ordre figé du catalogue ({n} places)": len('"o":"",') + b64(n),
        f"étoiles : 2 bits par objet ({n})": len('"st":"",') + b64(2 * n),
        f"givré : 1 bit par objet ({n})": len('"fr":"",') + b64(n),
        f"diamants : {diamonds_cap} au plus, (indice 12 bits + numéro de série 24 bits) en base 64":
            len('"dm":"",') + diamonds_cap * 6,
        "sac (5 places avec le sac de guide, indices)": len('"bg":[255,255,255,255,255],'),
        "équipés : compagnon, glisse, objet tenu, titre, 4 émotes (indices)": len('"eq":[255,255,255,255,255,255,255,255],'),
        "lanterne d'Émile (étape 0-3, 4 gravures en bits)": len('"ln":63,'),
        "clé de glace (semaine, coffres ouverts, amis invités) + coffre d'ami reçu (semaine)":
            len('"ky":[999999,5,7],"kf":999999,'),
        "boule à neige (prochaine charge, horloge du serveur)": len('"gb":2000000000,'),
        "boussole (semaine, 3 coffres en bits) ; easter eggs (5 bits) ; carnet de nature (6 bits)":
            len('"bx":[999999,7],"ee":31,"cn":63,'),
    }
    added = sum(parts.values())
    for k, v in parts.items():
        print(f"  + {v:4d} octets  {k}")
    removed_list = SCHEMA_MAX_COSMETICS_NOW * OLD_ID_BYTES
    removed_old = len('"gd":"Identifiant16car",') + len('"sm":"Identifiant16car",')
    net_if_list_counted = SAVE_V18_WORST + added - removed_list - removed_old
    net_if_not = SAVE_V18_WORST + added
    keep_strings = SAVE_V18_WORST + (139 - SCHEMA_MAX_COSMETICS_NOW) * OLD_ID_BYTES + 3 * 22 * 40
    print(f"  ajouts : {added} octets")
    print(f"  pire cas v18 mesuré {SAVE_V18_WORST} ; format compact, liste « o » de {SCHEMA_MAX_COSMETICS_NOW} "
          f"identifiants remplacée (-{removed_list}) et « gd » / « sm » remplacés (-{removed_old}) : "
          f"{net_if_list_counted} octets")
    print(f"  même calcul si la liste n'était pas comptée dans les {SAVE_V18_WORST} : {net_if_not} octets")
    print(f"  sans format compact (identifiants en clair, 139 objets la 1re année, étoiles / givré / diamant en tables "
          f"par identifiant, 40 entrées chacune) : ≈ {keep_strings} octets")
    check("V11. sauvegarde v6 au format compact : pire cas <= 24 576 octets avec 1 Ko de marge (la liste « o » de 96 "
          "identifiants est comptée dans les 23 035 : SaveV8.spec la remplit au plafond)",
          net_if_list_counted <= SAVE_BUDGET - SAVE_MARGIN, f"{net_if_list_counted}")
    check("V11a. même si cette liste n'était pas comptée, le pire cas reste sous 24 576 octets (sans la marge)",
          net_if_not <= SAVE_BUDGET, f"{net_if_not}")
    check("V11b. le format actuel (identifiants en clair) NE tient PAS : le format compact est nécessaire",
          keep_strings > SAVE_BUDGET - SAVE_MARGIN, f"{keep_strings}")
    year1 = n6 + 4 + 26 + 3
    print(f"  objets de collection la 1re année : {n6} de coffre + 4 Limited + ≈ 26 exclusifs + 3 secrets = {year1} ; "
          f"+ 4 Limited par an -> {year1 + 16} à 5 ans ; Limits.SchemaMaxCosmetics {SCHEMA_MAX_COSMETICS_NOW} -> {n}")
    check("V11c. Limits.SchemaMaxCosmetics doit passer de 96 à 256 (la 1re année dépasse déjà 96)",
          year1 > SCHEMA_MAX_COSMETICS_NOW and year1 + 16 + 60 <= n, f"{year1} la 1re année")

    # ----- Bilan
    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
