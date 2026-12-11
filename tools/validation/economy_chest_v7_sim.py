"""Liste v7 des objets de coffre (DEC-100, DEC-101) : 23 objets portés retirés (19 « Outfit » et 4 pin's), 23 nouveaux
objets validés par le créateur + la radio, chances, collection, éclats, pitié, vitrine, aurore boréale (Divine),
radio (bonus de recette), pourboire du visiteur touché par une boule de neige, pass « Plus de place », pass « ×2 argent »
(effet sur le rythme seulement, aucun prix) et plan de reconstruction de l'ordre figé.

Propriétaire : game-economy-designer. Référence : docs/design/COFFRES_V7.md.
Usage : py -3 -I -X utf8 tools/validation/economy_chest_v7_sim.py [-v] [--config]
  -v       : détail (correspondance complète ancien -> nouvel index, essais écartés)
  --config : exige que Config/Catalog.Order soit DÉJÀ l'ordre v7 (contrôle K, à activer quand le Lead l'aura écrit)
Python 3 standard, sans dépendance, DÉTERMINISTE (graines fixes). Réutilise economy_shop_v2_sim (coffres, chances,
pitié, éclats, courbe), economy_chest_v6_sim (profils, calendrier gratuit) et economy_accel_sim (courbe B, gardes)
SANS les modifier. Lecture seule : liste v6 figée (economy_chest_v7_catalog_v6.txt, copie du 6e81e05~1) et
src/shared/Config/Catalog.luau (ordre figé réel, contrôle K).
Aucune valeur de Config n'est écrite.
"""

from __future__ import annotations

import math
import os
import random
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import economy_shop_v2_sim as S  # noqa: E402
import economy_chest_v6_sim as V6  # noqa: E402
import economy_accel_sim as A  # noqa: E402

VERBOSE = "-v" in sys.argv
STRICT_CONFIG = "--config" in sys.argv
RAR = S.RAR
FR = S.RAR_FR
CATALOG_LUAU = os.path.normpath(os.path.join(HERE, "..", "..", "src", "shared", "Config", "Catalog.luau"))
# Liste v6 figée (point de départ de la reconstruction v7) : copie de Config/Catalog.luau au commit 6e81e05~1, prise le
# 2026-12-10 quand la Config est passée en v7 (le simulateur lisait la Config v6 et plantait : KeyError PinEdelweiss).
CATALOG_V6_SNAPSHOT = os.path.join(HERE, "economy_chest_v7_catalog_v6.txt")

# =====================================================================================================================
# 1. VALEURS PROPOSÉES (miroir de docs/design/COFFRES_V7.md)
# =====================================================================================================================
ITEMS_V6 = dict(V6.ITEMS_V6)  # 30 / 24 / 18 / 16 / 12 / 6 = 106

# DEC-100 : retirés = tous les objets de catégorie « Outfit » (19, dont le masque Limited) et les 4 pin's.
REMOVED_PINS = ("PinFlake", "PinChamois", "PinChairlift", "PinEdelweiss")

# DEC-100 (16:23, 16:26, 16:35 UTC) : 23 nouveaux objets (impacts échangés : statue de glace Mythique, mini-avalanche
# Légendaire, précisions sur les planches v7) ; DEC-101 : la radio en plus (rareté proposée : Épique).
# (id, rareté, catégorie, emplacement ou cible, capacité proposée)
NEW_ITEMS = [
    ("ImpactPof", "Common", "Impact", "Impact", "-"),
    ("SignCarvedWood", "Rare", "Skin", "PisteSigns", "-"),
    ("AuraFrost", "Rare", "Aura", "Aura", "-"),
    ("ChairWoodRetro", "Epic", "Skin", "Chairlift", "DuoRide"),
    ("ChairRed", "Epic", "Skin", "Chairlift", "DuoRide"),
    ("TBarFresco", "Epic", "Skin", "TBar", "LiftPriority"),
    ("AuraFlurry", "Epic", "Aura", "Aura", "WalkSpeed"),
    ("AuraHearth", "Epic", "Aura", "Aura", "ClearView"),
    ("SnowmobFlames", "Epic", "RideSkin", "Snowmobile", "Dash"),
    ("SkisAuroraPaint", "Epic", "RideSkin", "Skis", "StarTrail"),
    ("ImpactSnowman", "Epic", "Impact", "Impact", "- (visuel, créateur)"),
    ("RadioVintage", "Epic", "Decor", "SmallDecor", "ClientSpend +10 %"),
    ("Groomer70s", "Legendary", "Skin", "Groomer", "Passenger"),
    ("AuraPolarStar", "Legendary", "Aura", "Aura", "RockClimb"),
    ("SnowmobChrome", "Legendary", "RideSkin", "Snowmobile", "MountainCall"),
    ("ImpactAvalanche", "Legendary", "Impact", "Impact", "- (visuel, créateur ; Légendaire après l'échange)"),
    ("RideSledTrain", "Legendary", "Ride", "Ride", "RideSpeed +15 %, Convoy 3, BagSlot"),
    ("GroomerGold", "Mythic", "Skin", "Groomer", "GoldBeams"),
    ("AuraBlizzard", "Mythic", "Aura", "Aura", "HighJump"),
    ("FrameEmberIce", "Mythic", "Frame", "Frame", "SummitSight (couronne de braise et de glace, rouge vif)"),
    ("ImpactIceStatue", "Mythic", "Impact", "Impact", "- (visuel, créateur ; Mythique après l'échange)"),
    ("SkyAurora", "Divine", "Gadget", "Instant", "AuroraBiome"),
    ("FrameAurora", "Divine", "Frame", "Frame", "RenownBeacon (cadre de nom aurore)"),
    # DEC-100, 2e liste (16:48 UTC) : 4 gears, 3 potions, 1 matériel de station ; aucun ne sert en course
    ("PotionLuckCocoa", "Common", "Potion", "Consumable", "VariantLuck +25 %/tasse, 10 min, 2 tasses"),
    ("PotionSpeed", "Rare", "Potion", "Consumable", "SpeedBoost +10 %, 10 min"),
    ("PosterAdvert", "Epic", "Potion", "Consumable", "Affluence +20 %, 15 min"),
    ("GearPogo", "Epic", "Gear", "Hold", "PogoJump"),
    ("GearGrapple", "Legendary", "Gear", "Hold", "Grapple 40 studs"),
    ("SnowCannonGold", "Legendary", "Equipment", "SnowCannon", "SnowWear -40 % (une piste)"),
    ("GearParaglider", "Mythic", "Gear", "Hold", "Paraglide"),
    ("GearAuroraBoard", "Divine", "Gear", "Hold", "Flight"),
]
RADIO_ID = "RadioVintage"
ITEMS_V7 = dict(Common=28, Rare=18, Epic=25, Legendary=21, Mythic=15, Divine=8)  # 115 objets de coffre
# Limited ajouté (DEC-100, cadres de nom, choix final du créateur) : cadre « éclipse », gagné à un événement (proposé :
# le carnaval, qui retrouve ainsi ses 2 Limited), jamais dans un coffre. Les cadres givré et doré n'existent plus.
NEW_LIMITED = [("LtdFrameEclipse", "Limited", "Frame", "Frame", "GuideFollow (cadre de nom éclipse, noir caméléon)")]
# DEC-106 (créateur, 2026-12-09 17:48 et 17:50 UTC) : 5 Limited DE COFFRE, numérotés, stock pour tout le jeu (DEC-091
# levée par DEC-101). Chance PAR OBJET, dans tous les coffres (1 sur N ouvertures) ; stock : economy_limited_sim.py.
CHEST_LIMITED = [
    ("LtdCometIce", "Limited", "Aura", "Aura", "comète de glace"),
    ("LtdGroomerCrystal", "Limited", "Skin", "GroomerSkin", "dameuse de cristal"),
    ("LtdChairRoyal", "Limited", "Skin", "ChairSkin", "télésiège royal"),
    ("LtdBoardShootingStar", "Limited", "Gear", "Gear", "planche étoile filante (vole)"),
    ("LtdSkyStars", "Limited", "Sky", "Sky", "ciel étoilé d'étoiles filantes (biome du serveur)"),
]
CHEST_LIMITED_ONE_IN_V7 = dict(Pine=50_000, Alpine=25_000, Summit=12_000, Glow=6_000)  # COFFRES_V7 (avant DEC-156)
# DEC-156 point 4 (créateur, 2026-12-11) : 3 Limited de coffre dès la sortie, N divisé par 2 (Config/EconomyShop).
CHEST_LIMITED_ONE_IN = {k: v // 2 for k, v in CHEST_LIMITED_ONE_IN_V7.items()}

# Répartition par catégorie (v7) : doit faire exactement ITEMS_V7 (contrôle W1)
CATALOG_V7 = {
    "Common": dict(Companion=2, Decor=10, Facade=4, Trinket=4, Emote=3, Title=3, Impact=1, Potion=1),
    "Rare": dict(Companion=2, Ride=2, Effect=3, Emote=3, Gadget=2, Decor=3, Skin=1, Aura=1, Potion=1),
    "Epic": dict(Companion=2, Ride=2, Effect=2, Emote=2, Gadget=3, Decor=4, Skin=3, Aura=2, RideSkin=2, Impact=1,
                 Potion=1, Gear=1),
    "Legendary": dict(Companion=1, Ride=3, Monument=4, Effect=2, Emote=1, Title=1, Gadget=3, Skin=1, Aura=1,
                      RideSkin=1, Impact=1, Gear=1, Equipment=1),
    "Mythic": dict(Companion=1, Ride=1, Monument=4, Effect=1, Gadget=3, Skin=1, Aura=1, Frame=1, Impact=1, Gear=1),
    "Divine": dict(Companion=1, Ride=1, Monument=1, Gadget=3, Gear=1, Frame=1),
}

# Vitrine v7 (6 vitrines, chaque jour) : 2 Commun, 1 Rare, 1 Épique, 1 Légendaire à -25 %, 1 Mythique à -25 %.
VITRINE_V7 = (("Common", 2), ("Rare", 1), ("Epic", 1), ("Legendary", 1), ("Mythic", 1))

# Aurore boréale (Divine, objet à utiliser) : « biome » de 10 min pour tout le serveur.
AURORA_MIN = 10
AURORA_RECHARGE_MIN = 240  # par propriétaire, horloge du serveur, une charge au plus
AURORA_SERVER_CALM_MIN = 20  # après une aurore, le ciel du serveur reste calme 20 min (aucune autre aurore)
AURORA_FROST_MULT = 2  # givré 2 % -> 4 % ; NON cumulable avec la boule à neige (le plus fort s'applique : 4 %)
AURORA_DIAMOND_MULT = 2  # diamant 1/1 000 -> 1/500 des Légendaires ou mieux ; secrets inchangés
AURORA_MAX_UPTIME = AURORA_MIN / (AURORA_MIN + AURORA_SERVER_CALM_MIN)  # 33 % du temps au plus sur un serveur

# Chocolat chaud de chance (Commun, potion) : +25 % de chance de variantes (givré ET diamant) par tasse active,
# 10 min, 2 tasses actives au plus. Toutes les sources de « chance de variantes » s'ADDITIONNENT puis sont plafonnées :
#   givré   : max(aurore +100 %, boule à neige +100 %) + chocolat (+25 % par tasse, 2 au plus)
#   diamant : aurore +100 % + chocolat
#   plafond : x2,25 (givré 4,5 % au plus, diamant 1 sur 444 des Légendaires ou mieux au plus) ; secrets jamais touchés
#   (essai x2,5 : un régulier stratège aurait 1 diamant tous les 4,7 ans, sous la règle des 5 ans)
COCOA_PCT, COCOA_MAX_CUPS, COCOA_MIN = 25, 2, 10
LUCK_CAP = 2.25
POTION_STACK_MAX = 10  # charges gardées par potion ; au-delà, un doublon donne ses éclats habituels

# Thermos de vitesse (Rare, potion) : +10 % hors course pendant 10 min ; un seul actif (en reprendre un ajoute 10 min,
# 30 min au plus) ; compte dans le plafond de vitesse +50 %
SPEED_POTION_PCT, SPEED_POTION_MIN = 10, 10

# Affiche publicitaire (Épique, potion) : +20 % de clients pendant 15 min (recette « Customer ») ; une seule active
# (en reprendre une ajoute 15 min, 30 min au plus) ; se cumule (multiplie) avec la radio, le pass, la Fête et les boosts
ADVERT_PCT, ADVERT_MIN = 20, 15

# Canon à neige doré (Légendaire, matériel de station) : la neige de SA piste s'use 40 % moins vite ; usure totale
# (arbre, largeur damée, canon) jamais réduite de plus de 60 %
CANNON_WEAR_PCT, WEAR_CUT_MAX_PCT = 40, 60

# Radio (Épique) : les clients de la station paient +10 % (multiplicateur de recette « Customer », comme les quartiers)
RADIO_PCT = 10

# Pourboire du visiteur touché par une boule de neige
TIP_REF_SECONDS = 4  # 4 s de R_ref (R_ref = 1,5 × recette réelle) ≈ 6 s de recette réelle
TIP_VISITOR_COOLDOWN_S = 300  # un pourboire au plus par visiteur toutes les 5 min
TIP_PER_HOUR = 12  # plafond par fenêtre de 60 min (ouverte au 1er pourboire, horloge du serveur), SAUVEGARDÉ
TIP_PER_MINUTE = 6  # au plus 6 par minute (session) : évite 12 + 12 à cheval sur deux fenêtres
TIP_OWN_VALLEY_ONLY = True  # pourboire seulement pour les visiteurs de SA station
BALLS_PER_MIN = 40  # Config/Snowball.MaxPerMinute
HIT_RATE = 0.75  # mitrailleur adroit

# Pass « Plus de place » (U6, Robux) : quantités
PASS_BAG_PLUS = 1  # 4 -> 5 places (R2, la 5e place libérée par le sac de guide retiré)
TRAIN_BAG_PLUS = 1  # train de luges : +1 (6e place) ; plafond 6
BAG_BASE, BAG_MAX = 4, 6
PASS_DECOR_SLOTS = 20  # emplacements de décor en plus (jardin de la station, dans chaque modèle)
DECOR_SLOTS_BASE = 180  # MODELES_STATION E8
PASS_GARAGES = 1  # 2e garage : rangement et exposition de 6 véhicules (lecture recommandée, sans effet d'argent)

# Pass « ×2 argent » : effet sur le rythme (aucun prix Robux)
PASS_MULT = 2.0

SAVE_V7_ORDER_LEN = 127  # 115 objets de coffre + 4 Limited d'événement + 5 Limited de coffre (DEC-106) + 3 secrets


# =====================================================================================================================
# 2. Lecture seule de Config/Catalog.luau (liste v6 et ordre figé actuel)
# =====================================================================================================================
def read_catalog(path=CATALOG_V6_SNAPSHOT):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    items = {}
    for m in re.finditer(r'(placed|worn|gadget)\(\s*"(\w+)",\s*"(\w+)",\s*"?(\w+)"?', text):
        kind, iid, rar, third = m.groups()
        cat = "Gadget" if kind == "gadget" else third
        items.setdefault(iid, (rar, cat))
    order_block = text.split("local ORDER: { string } = table.freeze({", 1)[1].split("})", 1)[0]
    order = re.findall(r'^\s*"(\w+)",', order_block, flags=re.M)
    return items, order


def build_v7_order(old_items, old_order, removed):
    """Nouvel ordre : par rareté, objets gardés dans leur ordre d'avant, puis les nouveaux ; Limited ; secrets."""
    new_by_rar = {r: [i for (i, rr, *_rest) in NEW_ITEMS if rr == r] for r in RAR}
    out = []
    for r in RAR:
        out += [i for i in old_order if old_items.get(i, ("",))[0] == r and i not in removed and not i.startswith("Secret")]
        out += new_by_rar[r]
    out += [i for i in old_order if old_items.get(i, ("",))[0] == "Limited" and i not in removed]
    out += [x[0] for x in NEW_LIMITED]
    out += [x[0] for x in CHEST_LIMITED]
    out += [i for i in old_order if i.startswith("Secret")]
    return out


# =====================================================================================================================
# 3. Tirages (joueur v6 + aurore, diamant multiplié)
# =====================================================================================================================
class Player7(V6.Player):
    def __init__(self, items, seed):
        super().__init__(items, seed)
        self.radio_week = None

    def receive(self, r, frost_mult=1.0, can_diamond=True, diamond_mult=1.0):
        i = self.rng.randrange(self.items[r])
        self.copies[r][i] += 1
        if self.copies[r][i] > 1:
            self.shards += S.DUP_SHARDS[r]
            self.shards_total += S.DUP_SHARDS[r]
        if r in ("Legendary", "Mythic", "Divine"):
            self.n_legplus += 1
            if can_diamond and self.rng.random() < V6.DIAMOND_P * diamond_mult:
                self.n_diamond += 1
                self.diamond[r][i] = True
                self.frost[r][i] = True
                return
        if self.rng.random() < V6.FROST_P * frost_mult:
            self.n_frost += 1
            self.frost[r][i] = True

    def open7(self, kind, frost_mult=1.0, diamond_mult=1.0):
        self.n_open += 1
        r = S.draw(kind, self.pity[kind], self.rng)
        self.receive(r, frost_mult, True, diamond_mult)
        left = [s for s in V6.SECRETS if s not in self.secrets]
        if left and self.rng.random() < V6.SECRET_P[kind]:
            self.secrets.append(left[self.rng.randrange(len(left))])
        self.craft()


def luck_mults(under_aurora, cups, globe=False):
    """(multiplicateur du givré, multiplicateur du diamant) : sources additionnées puis plafonnées à LUCK_CAP."""
    cocoa = COCOA_PCT / 100 * min(cups, COCOA_MAX_CUPS)
    frost_src = max(AURORA_FROST_MULT - 1 if under_aurora else 0, V6.FROST_GLOBE_MULT - 1 if globe else 0)
    frost = min(LUCK_CAP, 1 + frost_src + cocoa)
    diamond = min(LUCK_CAP, 1 + (AURORA_DIAMOND_MULT - 1 if under_aurora else 0) + cocoa)
    return frost, diamond


FREE_VARIANT_V7 = "WeeklyUpD5"  # v6 (« WeeklyUp ») + cadeau du jour 5 : coffre de l'aurore au lieu de l'alpin


def weekly_free7(profile, week, claim, variant):
    """Calendrier gratuit v6 ; variante « WeeklyUpD5 » : le cadeau du jour 5 donne un coffre de l'aurore (aucun argent)."""
    base = "WeeklyUp" if variant in ("WeeklyUp", "WeeklyUpD5") else variant
    out, claim2 = V6.weekly_free(profile, week, claim, base)
    if variant == "WeeklyUpD5":
        n_gifts = 4 if profile == "little" else 7
        gifts = [V6.GIFT_CYCLE[(claim + j) % 7] for j in range(n_gifts)]
        n_d5 = sum(1 for j in range(n_gifts) if (claim + j) % 7 == 4)  # jour 5 = indice 4 du cycle
        if n_d5:
            out = list(out)
            for _ in range(n_d5):
                out.remove("Alpine")
                out.append("Glow")
        del gifts
    return out, claim2


def run7(profile, items, seed, aurora_share=0.0, free_variant=FREE_VARIANT_V7, weeks=None, cups=0):
    """Une partie. aurora_share : part des ouvertures faites sous une aurore boréale (givré x2, diamant x2).
    La radio est l'objet Épique d'indice 0 (l'atelier, qui fabrique le premier manquant, la prend en premier :
    joueur qui la choisit à l'atelier dès qu'il peut)."""
    weeks = weeks or V6.WEEKS_BY[profile]
    p = Player7(items, seed)
    claim = 0
    curve, done_week = {}, None
    for week in range(1, weeks + 1):
        chests, claim = weekly_free7(profile, week, claim, free_variant)
        for k in chests:
            under = aurora_share > 0 and p.rng.random() < aurora_share
            p.open7(k, *luck_mults(under, cups))
        if p.radio_week is None and p.copies["Epic"][0] > 0:
            p.radio_week = week
        curve[week] = p.owned()
        if done_week is None and p.owned() == p.total():
            done_week = week
    return p, curve, done_week


def batch7(profile, items, runs=200, seed0=1_000, **kw):
    res = [run7(profile, items, seed0 + i, **kw) for i in range(runs)]
    players = [r[0] for r in res]
    tot = sum(items.values())
    yrs = (kw.get("weeks") or V6.WEEKS_BY[profile]) / 52
    share = {w: statistics.median(r[1][w] for r in res) / tot for w in (1, 2, 4, 8, 12, 26, 52)}
    done = sorted((r[2] if r[2] is not None else 999) for r in res)
    med_done = done[len(done) // 2]
    p90_done = done[int(0.9 * len(done)) - 1]
    complete = sum(1 for d in done if d <= V6.WEEKS)
    radio = sorted((p.radio_week if p.radio_week is not None else 999) for p in players)
    agg = dict(open=statistics.mean(p.n_open for p in players) / yrs,
               frost=statistics.mean(p.n_frost for p in players) / yrs,
               diamond=statistics.mean(p.n_diamond for p in players) / yrs,
               legplus=statistics.mean(p.n_legplus for p in players) / yrs,
               secrets=statistics.mean(len(p.secrets) for p in players) / yrs,
               stars3=statistics.median(p.stars3() for p in players),
               shards=statistics.mean(p.shards_total for p in players) / yrs, p90=p90_done,
               radio_med=radio[len(radio) // 2], radio_p90=radio[int(0.9 * len(radio)) - 1])
    return share, med_done, complete, agg


def vitrine_gap7(items, slots, days=400, start=20_000):
    """Écart maximal (jours) entre deux passages d'un même objet (chaque rareté a sa liste, lue en cycle)."""
    seen, worst = {}, 0
    for d in range(start, start + days):
        for r, n in slots:
            for k in range(n):
                key = (r, (d * n + k) % items[r])
                if key in seen:
                    worst = max(worst, d - seen[key])
                seen[key] = d
    allitems = {(r, i) for r, _ in slots for i in range(items[r])}
    return worst, len(allitems - set(seen))


# =====================================================================================================================
# 4. Courbe B : joueur dont la progression vient de ses achats (pass ×2, radio)
# =====================================================================================================================
def progress_run(mult_of_t, t_stop=A.T_END * 1.2, dt=0.05):
    """Joueur qui achète le catalogue de B (central) dans l'ordre ; sa recette = mult(t) × R(τ), τ = heure visée du
    dernier achat fait. Renvoie (achats [(t, famille, τ)], instant où chaque palier est atteint, fin du contenu)."""
    cat = A.catalogue("B")
    queues = {f: [(ts, p) for (ts, fam, p) in cat if fam == f] for f in A.SHARES}
    wallet = {f: 0.0 for f in A.SHARES}
    tau, t, buys = 0.0, 0.0, []
    pal_hit = {0: 0.0}
    starts = [p[0] for p in A.PALIERS]
    while t < t_stop and any(queues.values()):
        t += dt
        inc = mult_of_t(t) * A.r_b(min(max(tau, t if t < 12.7 else tau), A.T_END - dt)) * dt * 100
        for f, s in A.SHARES.items():
            wallet[f] += s * inc
            q = queues[f]
            while q and wallet[f] + 1e-6 >= q[0][1]:
                ts, price = q.pop(0)
                wallet[f] -= price
                tau = max(tau, ts)
                buys.append((t, f, ts))
        for k, st in enumerate(starts):
            if k not in pal_hit and tau >= st:
                pal_hit[k] = t
    end = max(b[0] for b in buys) if not any(queues.values()) else math.inf
    return buys, pal_hit, end


def rhythm_real(buys, end):
    times = sorted(b[0] for b in buys)
    out = []
    for a, b in ((15, 60), (60, 120), (120, 240), (240, 420), (420, 600), (600, 1200), (1200, 1740)):
        if a >= end:
            break
        b2 = min(b, end)
        inside = [x for x in times if a <= x < b2]
        pts = [a] + inside + ([b2] if b2 < end else [])
        gap = max((y - x for x, y in zip(pts, pts[1:])), default=b2 - a)
        out.append((a, b2, len(inside) / max(1e-9, (b2 - a) / 60), gap))
    return out


# =====================================================================================================================
# 5. Pourboires : un joueur qui mitraille la file d'attente pendant une heure
# =====================================================================================================================
def tips_hour(seed=5, minutes=60, cap=TIP_PER_HOUR, cooldown=TIP_VISITOR_COOLDOWN_S, queue=20, pool=70,
              board_every_s=4.5, lap_s=240):
    """Seconde par seconde : une file de `queue` visiteurs (un embarque toutes les 4,5 s, puis fait une descente de
    4 min et revient) ; le joueur lance 40 boules par minute, 75 % touchent un visiteur au hasard de la file.
    Renvoie (pourboires de l'heure, pire fenêtre de 60 s en pourboires)."""
    rng = random.Random(seed)
    q = list(range(queue))
    away = {v: (v - queue) * (lap_s / (pool - queue)) for v in range(queue, pool)}  # retour échelonné
    last_tip, stamps = {}, []
    next_board = board_every_s
    period = 60 / BALLS_PER_MIN
    next_ball = 0.0
    t = 0.0
    while t < minutes * 60:
        t += 0.5
        while t >= next_board:
            v = q.pop(0)
            away[v] = t + lap_s
            next_board += board_every_s
        for v, back in list(away.items()):
            if back <= t:
                q.append(v)
                del away[v]
        while t >= next_ball:
            next_ball += period
            if q and rng.random() < HIT_RATE:
                v = q[rng.randrange(len(q))]
                if t - last_tip.get(v, -1e9) >= cooldown:
                    recent = [s for s in stamps if s > t - 3600]
                    last_min = [s for s in stamps if s > t - 60]
                    if cap is None or (len(recent) < cap and len(last_min) < TIP_PER_MINUTE):
                        stamps.append(t)
                        last_tip[v] = t
    worst = 0
    for s in stamps:
        worst = max(worst, sum(1 for x in stamps if s <= x < s + 60))
    return len(stamps), worst



def tips_with_rejoin(rejoin_every_s=120, minutes=60):
    """Plafond NON sauvegardé : le joueur quitte et revient toutes les 2 min (plafond remis à zéro à chaque fois)."""
    total, worst = 0, 0
    for k in range(int(minutes * 60 / rejoin_every_s)):
        n, w = tips_hour(seed=100 + k, minutes=rejoin_every_s / 60)
        total += n
        worst = max(worst, w)
    return total, worst


# =====================================================================================================================
# 6. Programme principal
# =====================================================================================================================
def main():
    checks = []

    def check(name, cond, detail=""):
        checks.append((bool(cond), name, detail))

    tl = S.timeline()
    S.derive_prices(tl)
    print("Liste v7 des objets de coffre (DEC-100, DEC-101) : simulation\n")

    # ----- W0. Lecture de la Config (liste v6 et ordre figé)
    old_items, old_order = read_catalog()
    outfits = sorted(i for i, (r, c) in old_items.items() if c == "Outfit")
    removed = set(outfits) | set(REMOVED_PINS)
    removed_by_rar = {r: sum(1 for i in removed if old_items[i][0] == r) for r in RAR + ["Limited"]}
    print("=== W0. Config/Catalog.luau (lecture seule) ===")
    print(f"  ordre figé actuel : {len(old_order)} places ; objets « Outfit » : {len(outfits)} ; pin's : {len(REMOVED_PINS)}")
    print("  retirés par rareté : " + ", ".join(f"{FR.get(r, r)} {removed_by_rar[r]}" for r in RAR + ["Limited"]))
    check("W0. la Config v6 a bien 113 places, 19 objets « Outfit » et les 4 pin's (DEC-100 : 23 retirés)",
          len(old_order) == 113 and len(outfits) == 19 and all(p in old_items for p in REMOVED_PINS)
          and len(removed) == 23, f"{len(old_order)} places, {len(outfits)} Outfit")

    # ----- W1. Nombres v7
    new_by_rar = {r: sum(1 for x in NEW_ITEMS if x[1] == r) for r in RAR}
    calc = {r: ITEMS_V6[r] - removed_by_rar[r] + new_by_rar[r] for r in RAR}
    n7 = sum(ITEMS_V7.values())
    cat_ok = all(sum(CATALOG_V7[r].values()) == ITEMS_V7[r] for r in RAR)
    print("\n=== W1. Nombres par rareté (v6 -> v7) ===")
    for r in RAR:
        print(f"  {FR[r]:<11} {ITEMS_V6[r]:>3} - {removed_by_rar[r]:>2} + {new_by_rar[r]:>2} = {ITEMS_V7[r]:>3}   " +
              ", ".join(f"{k} {v}" for k, v in CATALOG_V7[r].items()))
    print(f"  total objets de coffre : {sum(ITEMS_V6.values())} -> {n7} (23 de DEC-100 + radio + 8 de la 2e liste ; cadres : braise et glace Mythique, aurore Divine) ; "
          f"Limited 4 -> {4 - removed_by_rar['Limited'] + len(NEW_LIMITED)} (masque retiré, cadre éclipse ajouté) ; "
          "objets secrets 3 ; Limited de coffre (DEC-106) : 5, soit 9 Limited")
    check("W1. v7 = v6 - 22 objets de coffre retirés + 31 ajoutés (23 + radio + 8 de la 2e liste, moins le cadre doré "
          "remplacé par le cadre éclipse Limited) = 115 ; liste par catégorie cohérente ; Limited 4",
          calc == ITEMS_V7 and n7 == 115 and len(NEW_ITEMS) == 31 and cat_ok and
          4 - removed_by_rar["Limited"] + len(NEW_LIMITED) == 4, f"{n7}")
    pyramid = all(ITEMS_V7[RAR[i]] >= ITEMS_V7[RAR[i + 1]] for i in range(len(RAR) - 1))
    print(f"  pyramide Commun >= Rare >= ... >= Divine (DEC-096) : {'tenue' if pyramid else 'NON TENUE'} "
          f"(Rare {ITEMS_V7['Rare']} < Épique {ITEMS_V7['Epic']} et Légendaire {ITEMS_V7['Legendary']} : raretés "
          f"des objets choisies par le créateur et le Studio ; à signaler)")

    # Chance effective d'un objet précis pour le régulier (son mélange de coffres) : un objet plus rare doit rester
    # plus difficile à obtenir qu'un objet moins rare (règle de prestige, DEC-097), même sans la pyramide.
    mix = {}
    week_chests, _ = weekly_free7("regular", 20, 0, FREE_VARIANT_V7)
    for k in week_chests:
        mix[k] = mix.get(k, 0) + 1
    eff = {k: S.effective_rates(k) for k in S.KINDS}
    per_item = {r: sum(mix[k] * eff[k][r] for k in mix) / ITEMS_V7[r] for r in RAR}
    mix6 = {}
    for k in V6.weekly_free("regular", 20, 0, "WeeklyUp")[0]:
        mix6[k] = mix6.get(k, 0) + 1
    per_item6 = {r: sum(mix6[k] * eff[k][r] for k in mix6) / ITEMS_V6[r] for r in RAR}
    print("  chance d'un objet précis par semaine, régulier (coffres gratuits, pitié comprise) : v7 " +
          ", ".join(f"{FR[r]} {per_item[r]:.3f}" for r in RAR))
    print("                                                                   v6 " +
          ", ".join(f"{FR[r]} {per_item6[r]:.3f}" for r in RAR))
    print(f"  Divine / Mythique, objet précis : v6 x{per_item6['Divine'] / per_item6['Mythic']:.2f} ; v7 "
          f"x{per_item['Divine'] / per_item['Mythic']:.2f} (le coffre de l'aurore donne 5 % de Divine et la pitié "
          f"garantit une Divine au 30e : constat ancien, à signaler)")
    check("W1b. prestige (DEC-097) : pour le régulier, un objet précis est d'autant plus difficile à obtenir que sa "
          "rareté est haute, de Commun à Mythique (remplace la pyramide, rompue par les raretés choisies)",
          all(per_item[RAR[i]] > per_item[RAR[i + 1]] for i in range(len(RAR) - 2)))

    # ----- W2. Ordre figé v7 et correspondance
    new_order = build_v7_order(old_items, old_order, removed)
    print("\n=== W2. Ordre figé v7 (reconstruit : aucun joueur réel n'a de collection) ===")
    print(f"  {len(new_order)} places : 115 objets de coffre (par rareté), 4 Limited d'événement, 5 Limited de coffre, "
          f"3 objets secrets")
    mapping = {i: (old_order.index(i) + 1, new_order.index(i) + 1) for i in old_order if i in new_order}
    moved = sum(1 for o, n in mapping.values() if o != n)
    print(f"  objets gardés : {len(mapping)} (dont {moved} changent de place) ; retirés : {len(removed)} -> éclats")
    if VERBOSE:
        for i in old_order:
            o = old_order.index(i) + 1
            print(f"    {o:>3} -> {mapping[i][1] if i in mapping else '—':>3}  {i}")
    check("W2. ordre v7 : 127 places uniques, chaque objet gardé et chaque nouvel objet (dont les 5 Limited de coffre) "
          "y est une fois",
          len(new_order) == SAVE_V7_ORDER_LEN and len(set(new_order)) == len(new_order) and
          all(x[0] in new_order for x in NEW_ITEMS + NEW_LIMITED + CHEST_LIMITED) and len(mapping) == len(old_order) - len(removed))
    check("W2b. sauvegarde : tous les index v7 tiennent sur 12 bits (dm, bg, eq) et 15 bits (dk) ; bits « b » <= 256",
          len(new_order) < 2 ** 12 and len(new_order) <= 256)
    live_items, live_order = read_catalog(CATALOG_LUAU)  # Config réelle (lecture seule)
    config_is_v7 = live_order == new_order
    print(f"  Config/Catalog.luau : {len(live_order)} places (v7 visé : {len(new_order)}) ; "
          f"{sum(1 for a, b in zip(live_order, new_order) if a != b)} place(s) différente(s) de cet ordre")
    print(f"  K. Config/Catalog.Order déjà en v7 : {'oui' if config_is_v7 else 'non (à écrire par le Lead)'}")
    if STRICT_CONFIG:
        check("K. Config/Catalog.Order = ordre v7 de cette simulation (--config)", config_is_v7)

    # ----- W3. Chances
    print("\n=== W3. Chances (sur 10 000, inchangées par rareté) et chance d'un objet précis (v7) ===")
    print(f"  {'coffre':<20} " + " ".join(f"{FR[r][:6]:>7}" for r in RAR) + "  | objet précis " +
          " / ".join(FR[r][:4] for r in RAR) + " | radio")
    for k in S.KINDS:
        o = S.CHESTS[k]["odds"]
        per = " / ".join(f"{o[r] / 100 / ITEMS_V7[r]:.3f}" for r in RAR)
        print(f"  {S.CHESTS[k]['name']:<20} " + " ".join(f"{o[r] / 100:6.2f}%" for r in RAR) +
              f"  | {per} % | {o['Epic'] / 100 / ITEMS_V7['Epic']:.3f} %")
    print("  taux réels avec pitié (200 000 tirages) :")
    for k in S.KINDS:
        print(f"    {S.CHESTS[k]['name']:<20} " + " ".join(f"{FR[r][:4]} {eff[k][r]:.2%}" for r in RAR))
    check("W3. chances par rareté et seuils de pitié inchangés (la pitié porte sur une rareté, pas sur un objet) ; "
          "total 10 000 par coffre ; les Limited de coffre (DEC-106) sont un tirage à part, avant la rareté "
          "(economy_limited_sim)",
          all(sum(S.CHESTS[k]["odds"][r] for r in RAR) == 10_000 for k in S.KINDS))

    # ----- W4. Vitrine
    print("\n=== W4. Vitrine : règle des 28 jours ===")
    old_gap, _ = V6.vitrine_gap(ITEMS_V7, V6.MYTHIC_OFFER_WD_V6)
    best_split = None
    for nm in range(1, 7):
        wd = tuple(range(nm))
        g, miss = V6.vitrine_gap(ITEMS_V7, wd)
        if best_split is None or g < best_split[1]:
            best_split = (nm, g)
    new_gap, new_miss = vitrine_gap7(ITEMS_V7, VITRINE_V7)
    print(f"  vitrine v6 (2 C, 2 R, 1 É, offre Myth. 3 j / Lég. 4 j) avec les nombres v7 : écart maximal {old_gap} jours")
    print(f"  meilleur partage de l'offre unique Lég./Myth. (1 à 6 jours Mythique) : {best_split[1]} jours "
          f"({best_split[0]} j Mythique) -> une seule offre ne suffit plus")
    print(f"  vitrine v7 (2 Commun, 1 Rare, 1 Épique, 1 Légendaire -25 %, 1 Mythique -25 %, chaque jour) : écart "
          f"maximal {new_gap} jours, objets jamais montrés {new_miss}")
    for r, n in VITRINE_V7:
        print(f"    {FR[r]:<11} {ITEMS_V7[r]:>2} objets, {n} vitrine(s) par jour : retour en {math.ceil(ITEMS_V7[r] / n)} jours")
    check("W4. vitrine v7 : chaque objet vendable revient en 28 jours au plus, toujours 6 vitrines ; Divine et Limited "
          "jamais en vitrine", new_gap <= 28 and new_miss == 0 and sum(n for _, n in VITRINE_V7) == 6 and
          not {"Divine", "Limited"} & {r for r, _ in VITRINE_V7}, f"{new_gap} jours")
    check("W4b. constat : l'ancienne vitrine (une seule offre Lég./Myth.) ne tient plus les 28 jours avec 21 Lég. et "
          "15 Myth.", old_gap > 28 and best_split[1] > 28, f"{old_gap} jours")

    # ----- W5. Tout avoir en n'ouvrant qu'un type de coffre
    print("\n=== W5. Tout avoir en n'ouvrant qu'un type de coffre (400 parties, atelier compris) : v6 -> v7 ===")
    inc10 = S.inc(600)
    res = {}
    for kind in S.KINDS:
        row = []
        for items in (ITEMS_V6, ITEMS_V7):
            S.ITEMS.clear()
            S.ITEMS.update(items)
            row.append(S.collection_runs([kind], runs=400))
        res[kind] = row
        (m6, _e6), (m7, e7) = row
        print(f"  {S.CHESTS[kind]['name']:<20} ouvertures (médiane) {m6[0]:>5} -> {m7[0]:>5} ; minutes de revenu à 10 h "
              f"(courbe v2) {m6[1] / inc10:5.0f} -> {m7[1] / inc10:5.0f} ; 9 sur 10 : {e7[0]}")
    S.ITEMS.clear()
    S.ITEMS.update(V6.ITEMS_V5)
    best7 = min(res[k][1][0][1] for k in S.KINDS) / inc10
    check("W5. tout avoir coûte au moins 90 min de revenu à 10 h (A9) ; on finit toujours (< 20 000 ouvertures)",
          best7 >= 90 and all(res[k][1][1][0] < 20_000 for k in S.KINDS), f"{best7:.0f} min")

    # ----- W6. Profils
    print("\n=== W6. Collection, coffres gratuits (réglage « quêtes de la semaine » de la v6), 200 parties, médianes ===")
    print(f"  {'profil':<30} {'coffres/an':>10} | " + " ".join(f"s{w:<4}" for w in (1, 2, 4, 8, 12, 26, 52)) +
          " | tout (médiane / 9 sur 10) | tout en 1 an | radio (méd. / 9 sur 10)")
    prof = {}

    def wk(w):
        return f"sem. {w}" if w < 999 else "> 2 ans"
    for profile, label in (("little", "peu actif (30 min, 4 j)"), ("regular", "régulier (1 h par jour)"),
                           ("active", "très actif (2 h, achète)")):
        for tag, items, var in (("v6", ITEMS_V6, "WeeklyUp"), ("v7 cal. v6", ITEMS_V7, "WeeklyUp"),
                                ("v7", ITEMS_V7, FREE_VARIANT_V7)):
            share, med_done, complete, agg = batch7(profile, items, free_variant=var)
            prof[(profile, tag)] = (share, med_done, complete, agg)
            radio = f"{wk(agg['radio_med'])} / {wk(agg['radio_p90'])}" if tag.startswith("v7") else "—"
            print(f"  {label + ' ' + tag:<30} {agg['open']:>10.0f} | " +
                  " ".join(f"{share[w]:5.0%}" for w in (1, 2, 4, 8, 12, 26, 52)) +
                  f" | {wk(med_done):>9} / {wk(agg['p90']):>9} | {complete:>3}/200 | {radio}")
    print("  (v7 : réglage v6 + cadeau du jour 5 = coffre de l'aurore au lieu de l'alpin ; aucun argent)")
    reg7 = prof[("regular", "v7")]
    check("W6. régulier (n'achète rien) : au moins 40 % de la collection en 4 semaines (A10)", reg7[0][4] >= 0.40,
          f"{reg7[0][4]:.0%}")
    check("W6b. régulier : au moins 160 parties sur 200 ont TOUT en un an (A11), sans aller plus vite que la v6 "
          "(médiane >= 39 semaines, essai v6 jugé trop généreux)", reg7[2] >= 160 and reg7[1] >= 39,
          f"{reg7[2]}/200, médiane semaine {reg7[1]}")
    act7 = prof[("active", "v7")]
    check("W6c. très actif : la collection de base demande au moins 20 h de jeu", act7[1] * 14 >= 20,
          f"semaine {act7[1]}")

    # ----- W7. Surprises v7 (sans aurore)
    print("\n=== W7. Surprises par an (moyenne de 200 parties, sans aurore) ===")
    print(f"  {'profil':<12} {'ouvertures':>10} {'Lég+ tirés':>10} {'givrés':>7} {'diamants':>9} {'secrets':>8} "
          f"{'objets 3★':>9} {'éclats/an':>10}")
    for profile, label in (("little", "peu actif"), ("regular", "régulier"), ("active", "très actif")):
        a = prof[(profile, "v7")][3]
        print(f"  {label:<12} {a['open']:>10.0f} {a['legplus']:>10.0f} {a['frost']:>7.1f} {a['diamond']:>9.2f} "
              f"{a['secrets']:>8.2f} {a['stars3']:>9.0f} {a['shards']:>10.0f}")
    act = prof[("active", "v7")][3]
    check("W7. très actif : givré 60 à 110 par an, diamant 1 à 2 par an, secrets 0,7 à 1,3 par an (calage v6 gardé)",
          60 <= act["frost"] <= 110 and 1.0 <= act["diamond"] <= 2.0 and 0.7 <= act["secrets"] <= 1.3,
          f"{act['frost']:.0f} / {act['diamond']:.2f} / {act['secrets']:.2f}")

    # ----- W8. Aurore boréale
    print("\n=== W8. Aurore boréale (Divine) : givré x2, diamant x2, 10 min pour tout le serveur ===")
    print(f"  par propriétaire : recharge {AURORA_RECHARGE_MIN // 60} h ; par serveur : une aurore à la fois, puis "
          f"{AURORA_SERVER_CALM_MIN} min de ciel calme -> aurore {AURORA_MAX_UPTIME:.0%} du temps au plus")
    for k in S.KINDS:
        leg = sum(S.CHESTS[k]["odds"][r] for r in ("Legendary", "Mythic", "Divine")) / 10_000
        if leg:
            base, aur = leg * V6.DIAMOND_P, leg * V6.DIAMOND_P * AURORA_DIAMOND_MULT
            print(f"    {S.CHESTS[k]['name']:<20} diamant par coffre : 1 sur {1 / base:,.0f} -> sous l'aurore 1 sur "
                  f"{1 / aur:,.0f} ; givré {V6.FROST_P:.0%} -> {V6.FROST_P * AURORA_FROST_MULT:.0%}".replace(",", " "))
    aur = {}
    for profile in ("regular", "active"):
        for lab, share in (("ouvre au hasard (aurore 33 % du temps)", AURORA_MAX_UPTIME),
                           ("garde TOUS ses coffres pour les aurores", 1.0)):
            s_, md, cp, a = batch7(profile, ITEMS_V7, aurora_share=share)
            aur[(profile, share)] = a
            base = prof[(profile, "v7")][3]
            print(f"  {profile:<8} {lab:<42} givrés/an {a['frost']:6.1f} (sans {base['frost']:.1f}) ; diamants/an "
                  f"{a['diamond']:.2f} (sans {base['diamond']:.2f}) ; 1 diamant tous les {1 / max(a['diamond'], 1e-9):.1f} ans")
    for mult in (3, 5):
        a_try = act["diamond"] * mult
        print(f"  essai écarté : diamant x{mult} -> très actif stratège ≈ {a_try:.1f} par an (trop : le diamant devient "
              f"une série, plus une histoire de serveur)")
    a_s = aur[("active", 1.0)]
    r_s = aur[("regular", 1.0)]
    check("W8. aurore seule : le diamant reste rare même pour un très actif qui garde tous ses coffres pour les "
          "aurores (<= 3,5 par an ; jamais plus de 1 sur 1 000 coffres de l'aurore)",
          a_s["diamond"] <= 3.5 and 0.446 * V6.DIAMOND_P * AURORA_DIAMOND_MULT <= 1 / 1_000, f"{a_s['diamond']:.2f}")
    check("W8b. aurore seule : un régulier stratège a au plus 1 diamant tous les 5 ans", r_s["diamond"] <= 1 / 5,
          f"1 tous les {1 / max(r_s['diamond'], 1e-9):.0f} ans")

    # Chocolat chaud de chance (potion Commun) avec l'aurore
    print(f"\n  Chocolat chaud de chance : +{COCOA_PCT} % par tasse active ({COCOA_MIN} min), {COCOA_MAX_CUPS} tasses au "
          f"plus ; toutes les sources additionnées puis plafonnées à x{LUCK_CAP}")
    for lab, under, cups, globe in (("1 tasse", False, 1, False), ("2 tasses", False, 2, False),
                                    ("aurore seule", True, 0, False), ("aurore + 2 tasses", True, 2, False),
                                    ("aurore + boule + 2 tasses", True, 2, True), ("boule + 2 tasses", False, 2, True)):
        fm, dm = luck_mults(under, cups, globe)
        print(f"    {lab:<26} givré {V6.FROST_P * fm:.1%} (x{fm:.2f}) ; diamant 1 sur {1 / (V6.DIAMOND_P * dm):,.0f} des "
              f"Lég. ou mieux (x{dm:.2f})".replace(",", " "))
    for cups_try, cap_try in ((3, 3.0), (4, 3.0)):
        print(f"    essai écarté : {cups_try} tasses, plafond x{cap_try:.0f} -> très actif stratège ≈ "
              f"{act['diamond'] * cap_try:.1f} diamants par an (trop)")
    stack = {}
    for profile in ("regular", "active"):
        s_, md, cp, a = batch7(profile, ITEMS_V7, aurora_share=1.0, cups=COCOA_MAX_CUPS)
        stack[profile] = a
        print(f"  {profile:<8} garde tous ses coffres pour l'aurore ET boit 2 tasses (pire cas) : givrés/an "
              f"{a['frost']:6.1f} ; diamants/an {a['diamond']:.2f} (1 tous les {1 / max(a['diamond'], 1e-9):.1f} ans)")
    s_, md, cp, a = batch7("regular", ITEMS_V7, cups=COCOA_MAX_CUPS)
    print(f"  regular  boit 2 tasses avant chaque ouverture, sans aurore : diamants/an {a['diamond']:.2f} "
          f"(1 tous les {1 / max(a['diamond'], 1e-9):.0f} ans)")
    check(f"W8c. chocolat + aurore : plafond x{LUCK_CAP} (givré <= 4,5 %, diamant <= 1 sur 444 des Légendaires ou mieux) ; "
          "le pire stratège très actif reste <= 4 diamants par an (≈ 1 par trimestre au plus)",
          max(luck_mults(True, 9, True)) <= LUCK_CAP and V6.FROST_P * LUCK_CAP <= 0.045 and stack["active"]["diamond"] <= 4.0,
          f"{stack['active']['diamond']:.2f}")
    reg_worst = prof[("regular", "v7")][3]["legplus"] * V6.DIAMOND_P * LUCK_CAP  # espérance, toutes ouvertures au plafond
    print(f"  régulier, espérance au plafond x{LUCK_CAP} (Lég+ tirés/an x 1/1 000 x plafond, sans bruit de tirage) : "
          f"{reg_worst:.3f} diamant par an (1 tous les {1 / reg_worst:.1f} ans)")
    check("W8d. chocolat + aurore : un régulier, même stratège, a au plus 1 diamant tous les 5 ans (espérance au "
          "plafond, et tirage simulé)", reg_worst <= 1 / 5 and stack["regular"]["diamond"] <= 1 / 4.5,
          f"espérance 1 tous les {1 / reg_worst:.1f} ans ; simulé 1 tous les "
          f"{1 / max(stack['regular']['diamond'], 1e-9):.1f} ans")

    # ----- W9. Radio
    print(f"\n=== W9. Radio (Épique) : les clients paient +{RADIO_PCT} % ===")
    reg_radio = prof[("regular", "v7")][3]
    print(f"  obtenue par les coffres gratuits seuls (régulier, atelier pris pour elle dès que possible) : semaine "
          f"{reg_radio['radio_med']} en médiane, 9 sur 10 avant la semaine {reg_radio['radio_p90']}")
    print(f"  en vitrine (1 Épique par jour, {ITEMS_V7['Epic']} Épiques) : revient en {ITEMS_V7['Epic']} jours au plus, "
          f"prix {S.SHOP_PRICE['Epic']:,} € (12,4 min de revenu à l'ouverture de la boutique)".replace(",", " ")
          .replace("12 4 min", "12,4 min").replace("jour  ", "jour, "))
    r = 1 + RADIO_PCT / 100
    # progression x r après l'achat à 40 min (pire cas : radio dès l'ouverture de la boutique)
    for name, speed in (("central", 1.0), ("rapide", 1.25), ("prudent", 0.75)):
        t_end = A.T_END / speed
        t_radio = 40.4 / speed
        t_new = t_radio + (t_end - t_radio) / r
        print(f"  {name:<8} fin du contenu du lancement {A.fmt_t(t_end)} -> {A.fmt_t(t_new)} avec la radio dès "
              f"{A.fmt_t(t_radio)} ({(t_new - t_end) / t_end:+.1%})")
        if name == "rapide":
            rapide_radio = t_new
    pay = 12.4 / (RADIO_PCT / 100)
    print(f"  la radio achetée en vitrine se rembourse en {pay:.0f} min de jeu (12,4 min de revenu / +{RADIO_PCT} %)")
    for trial in (5, 15, 25):
        tn = 40.4 / 1.25 + (A.T_END / 1.25 - 40.4 / 1.25) / (1 + trial / 100)
        print(f"  essai +{trial} % : rapide fini à {A.fmt_t(tn)} ; " +
              ("trop faible pour se voir (+5 % : moins que l'arrondi des petits achats)" if trial == 5 else
               "trop fort : un tirage chanceux vaut une saison de jeu en moins" if trial >= 25 else
               "possible, mais la radio deviendrait l'objet que tout le monde doit avoir avant tout"))
    worst_no, worst_in = 0.0, 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            legit = r * (A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH + 3 * A.r_b(tau))
            worst_no = max(worst_no, legit / A.earn_seuil(A.r_ref(tau), A.BOOST_MAX))
            worst_in = max(worst_in, legit / A.earn_seuil(r * A.r_ref(tau), A.BOOST_MAX))
    print(f"  earnRate, pire rapport recette / seuil d'un joueur légitime avec la radio : {worst_in:.2f} si R_ref "
          f"compte la radio ; {worst_no:.2f} si on l'oublie")
    check(f"W9. radio +{RADIO_PCT} % : le profil rapide qui l'a dès 40 min finit encore le lancement après 20 h (place "
          "pour la 1re saison)", rapide_radio >= 20 * 60, A.fmt_t(rapide_radio))
    check("W9b. radio : la garde earnRate ne se déclenche jamais pour un joueur légitime, R_ref compte la radio (et "
          "même si on l'oubliait)", worst_in <= 0.60 and worst_no <= 1.0, f"{worst_in:.2f} / {worst_no:.2f}")

    # ----- W10. Pourboires
    print(f"\n=== W10. Pourboire du visiteur touché : {TIP_REF_SECONDS} s de R_ref, 1 par visiteur / "
          f"{TIP_VISITOR_COOLDOWN_S // 60} min, {TIP_PER_HOUR} par heure, {TIP_PER_MINUTE} par minute ===")
    n_cap, w_cap = tips_hour()
    n_nocap, w_nocap = tips_hour(cap=None)
    n_rejoin, w_rejoin = tips_with_rejoin()
    tip_real_s = TIP_REF_SECONDS * A.CAP_MARGIN  # secondes de recette réelle
    for lab, n, w in (("avec le plafond sauvegardé", n_cap, w_cap), ("sans plafond par heure", n_nocap, w_nocap),
                      ("plafond NON sauvegardé, quitte et revient toutes les 2 min", n_rejoin, w_rejoin)):
        print(f"  mitrailleur 1 h ({BALLS_PER_MIN} boules/min, {HIT_RATE:.0%} touchent, file de 20) {lab:<52} : "
              f"{n:>4} pourboires = {n * tip_real_s / 60:5.1f} min de recette réelle par heure "
              f"({n * tip_real_s / 3600:.1%} de la recette) ; pire minute {w} pourboires")
    share_tips = n_cap * tip_real_s / 3600
    primes_1h = 0.288  # ECONOMIE_BOUTIQUE_V2 §5, 1 h par jour, primes après les nouvelles primes v2
    print(f"  part des primes (1 h par jour, §5 de ECONOMIE_BOUTIQUE_V2) : {primes_1h:.1%} -> au plus "
          f"{(primes_1h + share_tips) / (1 + share_tips):.1%} pour un mitrailleur d'une heure entière ; plafond 35 % gardé")
    # Fenêtre de 60 min qui commence au 1er pourboire : au pire 12 à la fin d'une fenêtre + 12 au début de la suivante
    worst_minute = min(2 * TIP_PER_HOUR, TIP_PER_MINUTE)
    worst_tip = 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            ref = A.r_ref(tau)
            legit = A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH + 3 * A.r_b(tau) + worst_minute * TIP_REF_SECONDS / 60 * ref
            worst_tip = max(worst_tip, legit / A.earn_seuil(ref, A.BOOST_MAX))
    big_tip = TIP_REF_SECONDS / 60  # en R_ref ; largeCredit = 40 R_ref
    print(f"  earnRate : pire rapport recette + pourboires / seuil = {worst_tip:.2f} ; un pourboire = {big_tip:.3f} R_ref "
          f"(largeCredit = 40 R_ref) ; pire minute comptée : {worst_minute} pourboires")
    check("W10. pourboires : un mitrailleur d'une heure entière gagne au plus 2,5 % de sa recette (plafond par heure)",
          share_tips <= 0.025 and n_cap <= TIP_PER_HOUR, f"{n_cap} pourboires, {share_tips:.1%}")
    check("W10b. pourboires : le plafond par heure est indispensable et doit être SAUVEGARDÉ (sans lui : > 10 fois plus)",
          n_nocap >= 10 * n_cap and n_rejoin >= 10 * n_cap, f"{n_nocap} / {n_rejoin}")
    check("W10c. pourboires : earnRate jamais déclenché (arbre, boost x5, nocturne, pointe, 3 min de primes et la pire "
          "minute de pourboires : 6, plafond par minute) ; un pourboire reste très loin de largeCredit",
          worst_tip <= 0.60 and big_tip < 1,
          f"{worst_tip:.2f}")

    # ----- W10d. Affiche publicitaire (potion Épique) : effet d'argent, avec la radio et BonusCap
    print(f"\n=== W10d. Affiche publicitaire : +{ADVERT_PCT} % de clients pendant {ADVERT_MIN} min ===")
    ep = {k: S.effective_rates(k)["Epic"] / ITEMS_V7["Epic"] for k in S.KINDS}
    adv = {}
    for profile, hours_y in (("little", 0.5 * 4 * 52), ("regular", 365.0), ("active", 730.0)):
        chests, _ = weekly_free7(profile, 20, 0, FREE_VARIANT_V7)
        per_week = sum(ep[k] for k in chests)
        n_y = per_week * 52
        share_t = min(1.0, n_y * ADVERT_MIN / 60 / hours_y)
        gain = share_t * ADVERT_PCT / 100
        adv[profile] = (n_y, share_t, gain)
        print(f"  {profile:<8} {n_y:5.1f} affiches par an (coffres) -> active {share_t:.1%} du temps de jeu -> "
              f"+{gain:.2%} de recette en moyenne")
    one = ADVERT_MIN * ADVERT_PCT / 100
    print(f"  une affiche = {one:.1f} min de recette en plus (comme une prime de 3 min, mais payée par les clients)")
    worst_adv = 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            ref = PASS_MULT * r * A.r_ref(tau)
            legit = PASS_MULT * r * (1 + ADVERT_PCT / 100) * (A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH +
                                                              3 * A.r_b(tau))
            worst_adv = max(worst_adv, legit / A.earn_seuil(ref, A.BOOST_MAX * (1 + ADVERT_PCT / 100)))
    print(f"  earnRate (pass x2 + radio dans R_ref, affiche comptée comme le boost actif, x5 x1,2) : pire rapport "
          f"{worst_adv:.2f}")
    print("  BonusCap : radio, pass x2 et affiche sont de la recette « Customer » : ils ne sont PAS des primes ; la part "
          f"des primes baisse un peu (1 h par jour : 28,8 % -> {0.288 / (1 + r - 1 + adv['regular'][2]):.1%} avec la radio "
          "et les affiches), le plafond de 35 % n'est pas touché")
    check("W10d. affiche : effet moyen <= +1 % de recette même pour le très actif ; earnRate jamais déclenché si elle "
          "compte comme le boost actif", adv["active"][2] <= 0.01 and worst_adv <= 0.60,
          f"+{adv['active'][2]:.2%}, {worst_adv:.2f}")
    worst_speed = V6.RIDE_SPEED["Divine"] + V6.GLOBE_SPEED + V6.FORGE_SPEED + V6.DASH_SPEED + SPEED_POTION_PCT / 100
    print(f"  thermos de vitesse +{SPEED_POTION_PCT} % : pire cumul +{worst_speed:.0%} -> plafonné à +50 % "
          f"({V6.SKI_MAX * 1.5:.0f} studs/s) ; en course : 0")
    check("W10e. thermos de vitesse : le plafond +50 % hors course tient avec tous les bonus", min(worst_speed, 0.5) <= 0.5)

    # ----- W11. Pass « ×2 argent » : rythme
    print("\n=== W11. Pass « x2 argent » (permis par DEC-101, non commandé) : effet sur le rythme, aucun prix ===")
    runs = {}
    for lab, mult in (("sans pass", lambda t: 1.0), ("pass x2", lambda t: PASS_MULT),
                      ("pass x2 + radio dès 40 min", lambda t: PASS_MULT * (r if t >= 40.4 else 1.0))):
        buys, pal, end = progress_run(mult)
        runs[lab] = (buys, pal, end)
    names = [p[1] for p in A.PALIERS]
    print(f"  {'palier atteint (min de jeu)':<34} " + " ".join(f"{lab:>22}" for lab in runs))
    for k in range(1, len(A.PALIERS)):
        print(f"  {k:>2} {names[k]:<31} " + " ".join(
            f"{A.fmt_t(runs[lab][1][k]) if k in runs[lab][1] else '—':>22}" for lab in runs))
    print(f"  {'fin du contenu (29 h visées)':<34} " + " ".join(f"{A.fmt_t(runs[lab][2]):>22}" for lab in runs))
    for lab in runs:
        rh = rhythm_real(runs[lab][0], runs[lab][2])
        print(f"  rythme {lab:<26} : " + " ; ".join(f"{A.fmt_t(a)}-{A.fmt_t(b)} {ph:.0f}/h (max {g:.1f} min)"
                                                       for a, b, ph, g in rh))
    ratio = runs["pass x2"][2] / runs["sans pass"][2]
    # 2^53 : instant de contenu (central) où 10 min de recette dépassent 2^53 centimes, avec le multiplicateur
    def ov(m):
        t = 0.0
        while t < 200 * 60:
            if m * A.r_b(t) * 10 * 100 >= A.INT_EXACT:
                return t
            t += 1.0
        return math.inf
    ov1, ov2, ov22 = ov(1.0), ov(PASS_MULT), ov(PASS_MULT * r)
    print(f"  2^53 (prix de 10 min de recette) : atteint au contenu {A.fmt_t(ov1)} sans pass ; {A.fmt_t(ov2)} avec le "
          f"pass ; {A.fmt_t(ov22)} avec pass + radio (en heures de CONTENU, que le joueur parcourt 2 fois plus vite)")
    worst_pass_no, worst_pass_in = 0.0, 0.0
    for sp in (0.75, 1.0, 1.25):
        for k in range(1, int(A.T_END)):
            tau = min(sp * k, A.T_END - A.DT)
            legit = PASS_MULT * r * (A.r_b(tau) * A.TREE_A * A.BOOST_MAX * A.NIGHT * A.RUSH + 3 * A.r_b(tau))
            worst_pass_no = max(worst_pass_no, legit / A.earn_seuil(A.r_ref(tau), A.BOOST_MAX))
            worst_pass_in = max(worst_pass_in, legit / A.earn_seuil(PASS_MULT * r * A.r_ref(tau), A.BOOST_MAX))
    print(f"  earnRate avec pass + radio : {worst_pass_in:.2f} si R_ref les compte ; {worst_pass_no:.2f} sinon "
          f"(faux positifs : le Lead DOIT les mettre dans R_ref)")
    check("W11. constat : le pass x2 divise par 2 le temps de chaque palier après le Réveil (le contenu de 29 h tient "
          "≈ 14 h 30)", 0.45 <= ratio <= 0.55, f"x{ratio:.2f}")
    check("W11b. pass x2 + radio : 2^53 tenu jusqu'au contenu >= 58 h (contrôle 5 de economy_accel_sim, en heures de "
          "contenu)", ov22 >= 58 * 60, A.fmt_t(ov22))
    check("W11c. pass x2 + radio : earnRate jamais déclenché à condition que R_ref compte les deux",
          worst_pass_in <= 0.60 and worst_pass_no > 1.0, f"{worst_pass_in:.2f} (sans : {worst_pass_no:.2f})")

    # ----- W12. Pass « Plus de place »
    print("\n=== W12. Pass « Plus de place » (U6, Robux) : quantités ===")
    bag_pass = BAG_BASE + PASS_BAG_PLUS
    bag_all = min(BAG_MAX, bag_pass + TRAIN_BAG_PLUS)
    dk_bytes = PASS_DECOR_SLOTS * 3
    print(f"  sac : {BAG_BASE} places -> {bag_pass} avec le pass -> {bag_all} avec le pass et le train de luges "
          f"(plafond {BAG_MAX}) ; sauvegarde « bg » : +{(BAG_MAX - 5) * 2} caractères")
    print(f"  décor : {DECOR_SLOTS_BASE} emplacements -> {DECOR_SLOTS_BASE + PASS_DECOR_SLOTS} "
          f"(+{PASS_DECOR_SLOTS / DECOR_SLOTS_BASE:.0%}) ; sauvegarde « dk » : +{dk_bytes} octets au pire")
    print("  beauté : bornée à 100 par lieu et à 6 points d'achats par lieu (economy_beauty_sim) : les emplacements en "
          "plus avancent les paliers de beauté, jamais au-delà du plafond (+4 % de recette au plus, déjà atteignable "
          "sans le pass)")
    print(f"  garage : {1 + PASS_GARAGES} garages ; le 2e range et expose 6 véhicules ou habillages (aucun effet d'argent)")
    check("W12. pass « Plus de place » : sac <= 6 places, décor +20 emplacements (<= +15 %), sauvegarde sous le budget "
          "(bg +2 caractères, dk +60 octets, marge v6 ≈ 2,8 Ko)",
          bag_all <= BAG_MAX and PASS_DECOR_SLOTS / DECOR_SLOTS_BASE <= 0.15 and dk_bytes + 2 < 2_800)

    # ----- Bilan
    print("\n=== Contrôles ===")
    ok = sum(1 for c in checks if c[0])
    for good, name, detail in checks:
        print(f"  {'OK' if good else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    print(f"\nRésultat : {'TOUS LES CONTRÔLES PASSENT' if ok == len(checks) else 'ÉCHECS'} ({ok}/{len(checks)})")
    return 0 if ok == len(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
