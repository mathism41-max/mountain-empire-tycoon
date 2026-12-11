"""Collection de lancement (DEC-152, DEC-153, DEC-154 et les 4 familles « faciles » validées le 2026-12-11) : rythme de
collection du joueur régulier avec une liste d'objets RÉDUITE dans les tirages (objets « à venir » retirés), puis
arrivée du reste du catalogue à la mise à jour « trésors ». Garde-fou de DEC-120 (avance <= 2,5 semaines), pitié et
chances par rareté INCHANGÉES (seul le nombre d'objets par rareté change).

Propriétaire : game-economy-designer. Référence : docs/design/COLLECTION_LANCEMENT.md (proposition, aucune Config
modifiée). Usage : py -3 -I -X utf8 tools/validation/economy_collection_launch_sim.py [-v] [--rapide]
Python 3 standard, déterministe (graines fixes, celles de economy_calendar_weeks_sim). LECTURE SEULE de la Config.

Modèle : moteur v7 (economy_chest_v7_sim.Player7 : chances par rareté, pitié, givré, diamant, secrets, doublons ->
éclats, atelier = 4 doublons de la rareté, objet manquant le plus rare d'abord) et calendrier v3 validé (DEC-147,
economy_calendar_weeks_sim : cadeaux, coffres de glace des cadeaux 2, 3 et 14), joueur « régulier », 200 parties.
Seule différence : `items` (objets tirables par rareté). Un objet « à venir » n'est ni tiré, ni à l'atelier, ni en
vitrine : le tirage d'une rareté se fait parmi ses objets de lancement seulement (même chance de RARETÉ). À la mise à
jour « trésors » (semaine U), les objets « à venir » entrent dans les tirages et à l'atelier ; les éclats gardés
servent tout de suite.

Contrôles :
 K0. Moteur : avec la liste v7 (115) et sans mise à jour, on retrouve EXACTEMENT la collection v3 de
     economy_calendar_weeks_sim (même moyenne).
 K1. Config (DEC-161 appliquée le 2026-12-11, remplace la liste DEC-156) : EconomyShop.ItemsPerRarity = liste de la
     sortie allégée (7/8/9/9/5/5 : 40 objets + exception motoneige) et Config/Catalog.LaunchPool = exactement ses
     identifiants (LIST_SORTIE) ; AUCUN Limited de coffre à la sortie (ChestLimitedIds vide), N ÷ 2 gardé pour le retour.
     Les listes DEC-153 à DEC-156 restent simulées ci-dessous (historique, contrôles G et L).
 K2. Les listes proposées comptent exactement les objets nommés dans COLLECTION_LANCEMENT.md (par rareté).
 G1. DEC-120 lu à la lettre sur la liste de lancement SEULE (aucune mise à jour) : avance <= 2,5 semaines. Avec
     l'atelier actuel (4 doublons) : INFO (+4,8 et +7,2 sem.) ; contrôlé avec l'option B (atelier à 5 ou 6 doublons
     pendant le lancement seulement, §C). Les chances par rareté ne changent jamais.
 G2. DEC-120 sur la collection COMPLÈTE (lancement, puis catalogue complet à la semaine U) : avance <= 2,5 semaines
     pour U = 2, 4, 6 et 8 (le catalogue complet, 135 objets, est plus long que la v7).
 G3. Avant la mise à jour : moins de 10 % des réguliers finissent la liste de lancement avant la semaine U visée
     (U = 6 recommandé) : personne ne « tourne à vide » en attendant les trésors.
 G4. Plaisir : semaine 1, au moins la part possédée de la référence v7 ; semaine 8, au plus 85 % (il reste à chercher).
 L1-L3. Limited de coffre dès la sortie (3 objets, N divisé par 2) : un Limited précis >= 10 fois plus rare qu'un Divin
     précis (garde L1 de economy_limited_sim) ; le très actif n'a pas les 3 en un mois ; chances affichables (100 %).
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
VERBOSE = "-v" in sys.argv
_argv = sys.argv
sys.argv = [sys.argv[0]] + (["--rapide"] if "--rapide" in _argv else [])
with redirect_stdout(io.StringIO()):
    import economy_calendar_weeks_sim as C  # noqa: E402
sys.argv = _argv
G = C.G
CV7 = G.CV7
V6 = G.V6
RAR = ("Common", "Rare", "Epic", "Legendary", "Mythic", "Divine")
SHOP = os.path.join(ROOT, "src", "shared", "Config", "EconomyShop.luau")
MAX_AHEAD = G.DEC120_MAX_AHEAD_WEEKS  # 2,5 semaines
U_LIST = (2, 4, 6, 8)
U_RECOMMENDED = 6
EARLY_FINISH_MAX = 0.10  # G3
CRAFT_TRIES = (4, 5, 6, 8)  # §C : doublons de la rareté pour un objet choisi à l'atelier (Config : 4)
# §C, option B seulement (la recommandation garde l'atelier à 4 : voir G2/G3) : plus petit prix qui tient G1.
PROPOSED_CRAFT = {"validée (7 familles)": 5, "proposée (revue)": 6}
W1_MIN, W1_MAX = 0.40, 0.85  # G4

# ---------------------------------------------------------------------------------------------------------------------
# 1. Listes (miroir de docs/design/COLLECTION_LANCEMENT.md §1 et §4). Identifiants du Catalog ; « * » = identifiant
#    NEUF proposé (rang à la fin de Order, Lead), jamais un rang réutilisé.
# ---------------------------------------------------------------------------------------------------------------------
DEC153 = {
    "Common": ["PalPtarmigan", "PalStoat", "PalTit*", "EmoteSnowAngel*", "EmoteBellySlide*", "SnowFort*",
               "SnowTarget*", "PotionLuckCocoa", "ImpactPof", "ArchLantern", "BenchCastIron", "DeckchairPlaid"],
    "Rare": ["PalMarmot", "PalMarmotBeanie", "RideSledWood", "TrailFlakes", "TrailBlueMist", "AuraFrost",
             "GadgetShovel", "PotionSpeed", "SnowmanSkier", "DanceChamois"],
    "Epic": ["PalOwlSnowy", "PalOwlLantern", "RideBoardPine", "SprayIce", "IglooLantern", "SpyglassBrass",
             "SnowmobFlames", "GadgetCamera", "LauncherPine", "GearPogo"],
    "Legendary": ["PalFoxGold", "SkisGoldLeaf", "RideSledTrain", "Carousel", "StatueChamois", "FireGolden",
                  "GearGrapple"],
    "Mythic": ["PalChamoisEmber", "RideDogSled", "Montgolfiere", "GearParaglider", "ImpactIceStatue"],
    "Divine": ["SkyAurora", "PalAuroraSpirit", "SnowmobileAurora"],
}
# DEC-154 : 3 familles phares (lance-boules, motoneige, luge).
FAM154 = {
    "Legendary": ["LauncherGold", "SnowmobChrome", "RideSledGold*"],
    "Mythic": ["LauncherEmber", "RideSledEmber*"],
    "Divine": ["LauncherAurora", "RideSledAurora*"],
}
# 4 familles « faciles » validées (2026-12-11) : skis (Légendaire = SkisGoldLeaf, déjà dans la liste), planche
# (Épique = RideBoardPine, déjà), traînée de flocons (Rare = TrailFlakes, déjà), aura de givre (Rare = AuraFrost, déjà).
FAM_EASY = {
    "Rare": ["SkisWoodRare*"],
    "Epic": ["SkisWoodEpic*", "TrailFlakesEpic*", "AuraFrostEpic*"],
    "Legendary": ["BoardLegend*", "TrailFlakesLeg*", "AuraFrostLeg*"],
    "Mythic": ["SkisWoodMyth*", "BoardMyth*", "TrailFlakesMyth*", "AuraFrostMyth*"],
    "Divine": ["SkisWoodDiv*", "BoardDiv*", "TrailFlakesDiv*", "AuraFrostDiv*"],
}
# Revue (§3 de COLLECTION_LANCEMENT) : 6 retraits (5 capacités lourdes + la longue-vue, Épique qui risque de décevoir),
# 3 entrées : impact avalanche (Légendaire presque fini : rendu déjà codé dans Config/WornFx), luge Épique et
# motoneige de braise (Mythique) qui complètent les familles luge et motoneige (skin + effets, DEC-154).
# Le lagopède sort aussi des tirages : il est offert à tous au 1er cadeau (DEC-155), comme la radio (Catalog.Rewards).
CUT = ["RideSledTrain", "RideDogSled", "Montgolfiere", "GearGrapple", "GearParaglider", "SpyglassBrass", "PalPtarmigan"]
SWAP_IN = {"Epic": ["RideSledEpic*"], "Legendary": ["ImpactAvalanche"], "Mythic": ["SnowmobEmber*"]}


def merge(*lists):
    out = {r: [] for r in RAR}
    for d in lists:
        for r, ids in d.items():
            out[r] += ids
    return out


def minus(d, ids):
    return {r: [i for i in v if i not in ids] for r, v in d.items()}


LIST_153 = merge(DEC153)
LIST_154 = merge(DEC153, FAM154)
LIST_VALID = merge(DEC153, FAM154, FAM_EASY)              # liste validée par le créateur (7 familles)
LIST_REC = merge(minus(LIST_VALID, CUT), SWAP_IN)         # liste proposée par la revue (§3)
# Vague 3 du planning (§5) : sort des tirages si elle n'est pas finie au gel du 12/01 (scénario « 2 agents de code »).
WAVE3 = ["ArchLantern", "BenchCastIron", "DeckchairPlaid", "SnowmanSkier", "IglooLantern", "Carousel", "StatueChamois",
         "EmoteSnowAngel*", "EmoteBellySlide*", "DanceChamois", "FireGolden", "GadgetCamera", "GearPogo", "SprayIce"]
LIST_CORE = minus(LIST_REC, WAVE3)                        # socle sûr (vagues 1 et 2)
# DEC-161 (créateur, 2026-12-11 ; docs/design/SORTIE_ALLEGEE.md §1.1) : 40 objets = 34 de la liste DEC-156 + 6 entrées
# déjà modélisées ; EXCEPTION du créateur (même jour) : 3 habillages de motoneige gardés (la braise reste à venir) -> 43.
# Miroir explicite et contrôlé : economy_sortie_allegee_sim.LIST_SORTIE.
DEC161_OUT = ["PalTit", "EmoteSnowAngel", "EmoteBellySlide", "SnowFort", "SnowTarget", "DanceChamois",
              "RideSledWood", "RideSledEpic", "RideSledGold", "RideSledEmber", "RideSledAurora",
              "RideBoardPine", "BoardLegend", "BoardMyth", "BoardDiv",
              "SkisWoodRare", "SkisWoodEpic", "SkisWoodMyth", "SkisWoodDiv",
              "TrailFlakesEpic", "TrailFlakesLeg", "TrailFlakesMyth", "TrailFlakesDiv",
              "AuraFrostEpic", "AuraFrostLeg", "AuraFrostMyth", "AuraFrostDiv", "SnowmobEmber"]
DEC161_IN = {"Common": ["ParasolStripe"], "Epic": ["GadgetCowbell"], "Legendary": ["GadgetSkyLantern"],
             "Mythic": ["GadgetTorch", "GadgetCompass"], "Divine": ["GadgetAuroraWand"]}
LIST_SORTIE = merge({r: [i.rstrip("*") for i in v if i.rstrip("*") not in DEC161_OUT] for r, v in LIST_REC.items()},
                    DEC161_IN)


def counts(d):
    return {r: len(d[r]) for r in RAR}


ITEMS_REF = dict(CV7.ITEMS_V7)  # 28/18/25/21/15/8 = 115 (référence de DEC-120)
# Catalogue complet après la mise à jour « trésors » : v8 (effectifs v7 gardés, COLLECTION_V8_PROPOSITION §7.2) +
# identifiants NEUFS des familles (luges 3, skis 4, planches 3, traînées 4, auras 4).
NEW_FAMILY_IDS = {r: sum(1 for i in merge(FAM154, FAM_EASY, SWAP_IN)[r] if i.endswith("*")) for r in RAR}

# Limited de coffre dès la sortie (§6) : 3 des 5 de DEC-106, les plus spectaculaires et les moins chers à finir.
LIMITED_LAUNCH = ["LtdCometIce", "LtdSkyStars", "LtdBoardStar"]
# N de COFFRES_V7 avant DEC-156 (base des essais ; la Config vaut base ÷ LIMITED_RATE_PROPOSED depuis le 2026-12-11).
LIMITED_ONE_IN_NOW = dict(CV7.CHEST_LIMITED_ONE_IN_V7)  # Pine 50 000, Alpine 25 000, Summit 12 000, Glow 6 000
LIMITED_RATE_TRIES = (1, 2, 3)  # diviseur de N essayé (1 = Config)
LIMITED_RATE_PROPOSED = 2       # proposé : N divisé par 2 (pin 25 000, alpin 12 500, sommet 6 000, aurore 3 000)
LIMITED_MIN_RARER = 10          # garde de economy_limited_sim L1 : un Limited précis >= 10 fois plus rare qu'un Divin
# Hypothèses (à remplacer par les chiffres de l'analyste) : heures de jeu par semaine et population d'un serveur
# (mêmes parts que economy_limited_sim : 60 % peu actifs, 30 % réguliers, 10 % très actifs ; 6 joueurs par serveur).
HOURS_PER_WEEK = dict(little=2.0, regular=7.0, active=14.0)
POP_MIX = dict(little=0.60, regular=0.30, active=0.10)
SERVER_PLAYERS = 6
GIFT1_AT_MIN = 13.5  # DEC-155 : 1er cadeau au « moment du besoin », proposé vers 13:30 de jeu (à valider)
ITEMS_FULL = {r: ITEMS_REF[r] + NEW_FAMILY_IDS[r] for r in RAR}


# ---------------------------------------------------------------------------------------------------------------------
# 2. Moteur (copie de economy_calendar_weeks_sim.run_collection, avec la liste et la mise à jour en paramètres)
# ---------------------------------------------------------------------------------------------------------------------
def grow(p, full):
    """Mise à jour « trésors » : les objets à venir entrent (nouvelles cases vides), les éclats restent."""
    for r in RAR:
        add = full[r] - p.items[r]
        if add > 0:
            p.copies[r] += [0] * add
            p.frost[r] += [False] * add
            p.diamond[r] += [False] * add
    p.items = dict(full)


class LaunchPlayer(CV7.Player7):
    """Joueur v7 dont l'atelier coûte `craft_dups` doublons de la rareté tant que la mise à jour n'est pas arrivée
    (correction proposée §4.3 ; 4 = Config actuelle, aucun changement)."""

    def __init__(self, items, seed, craft_dups=4):
        super().__init__(items, seed)
        self.craft_dups = craft_dups

    def craft(self):
        while True:
            missing = [r for r in RAR if 0 in self.copies[r]]
            if not missing:
                return
            top = missing[-1]
            cost = self.craft_dups * CV7.S.DUP_SHARDS[top]
            if self.shards < cost:
                return
            self.shards -= cost
            self.copies[top][self.copies[top].index(0)] = 1


def run(cal, seed, items, full=None, update_week=None, weeks=None, craft_dups=4):
    p = LaunchPlayer(dict(items), seed, craft_dups) if craft_dups != 4 else CV7.Player7(dict(items), seed)
    claim = 0
    done_launch = done_full = None
    share = {}
    shards_at_update = None
    weeks = weeks or V6.WEEKS_BY["regular"]
    for week in range(1, weeks + 1):
        if update_week is not None and week == update_week + 1:
            shards_at_update = p.shards
            grow(p, full)
            if isinstance(p, LaunchPlayer):
                p.craft_dups = 4  # l'atelier retrouve son prix (Config) avec les trésors
            p.craft()
        chests, claim2 = CV7.weekly_free7("regular", week, claim, CV7.FREE_VARIANT_V7)
        chests = list(chests)
        gnums = range((week - 1) * 7 + 1, week * 7 + 1)
        extra, ice = [], []
        for gnum in gnums:
            g = cal[gnum - 1] if gnum <= len(cal) else cal[len(cal) - 7 + (gnum - len(cal) - 1) % 7]
            own = [k for k in g["chests"] if not k.startswith("Ice")]
            if own != [C.CHESTS_V7[(gnum - 1) % 7]]:
                chests.remove(C.CHESTS_V7[(gnum - 1) % 7])
                extra += own
            ice.append(sorted((k for k in g["chests"] if k.startswith("Ice")), key=lambda k: k != "IceEpic"))
        for k in chests + extra:
            p.open7(k, *CV7.luck_mults(False, 0))
        for kinds in ice:
            for k in kinds:
                p.receive(G.ice_draw(p.rng, G.ICE_EPIC_ODDS if k == "IceEpic" else None))
                p.craft()
        claim = claim2
        if week in (1, 2, 4, 8) and (update_week is None or week <= update_week):
            share[week] = p.owned() / p.total()
        if done_launch is None and (update_week is None or week <= update_week) and p.owned() == p.total():
            done_launch = week
        if p.owned() == p.total() and (update_week is None or week > update_week) and done_full is None:
            done_full = week
    return dict(launch=done_launch if done_launch is not None else 999,
                full=done_full if done_full is not None else 999, share=share, shards=shards_at_update)


def batch(cal, items, full=None, update_week=None, craft_dups=4):
    rs = [run(cal, 1_000 + i, items, full, update_week, craft_dups=craft_dups) for i in range(G.RUNS)]
    fulls = sorted(r["full"] for r in rs)
    launches = sorted(r["launch"] for r in rs)
    return dict(
        mean=statistics.mean(min(d, 104) for d in fulls), med=fulls[len(fulls) // 2],
        p10=fulls[len(fulls) // 10], p90=fulls[int(0.9 * len(fulls)) - 1],
        launch_mean=statistics.mean(min(d, 104) for d in launches), launch_p10=launches[len(launches) // 10],
        early=(sum(1 for d in launches if update_week is not None and d <= update_week) / len(rs)),
        share={w: statistics.median(r["share"][w] for r in rs) for w in (1, 2, 4, 8) if w in rs[0]["share"]},
        shards=(statistics.median(r["shards"] for r in rs) if update_week is not None else None))


def chest_counts(cal, profile, weeks=4):
    """Coffres ouverts pendant les `weeks` premières semaines (déterministe). Coffres de glace : N de l'aurore."""
    out = {k: 0 for k in ("Pine", "Alpine", "Summit", "Glow")}
    claim = 0
    for week in range(1, weeks + 1):
        chests, claim2 = CV7.weekly_free7(profile, week, claim, CV7.FREE_VARIANT_V7)
        chests = list(chests)
        if profile == "regular":
            for gnum in range((week - 1) * 7 + 1, week * 7 + 1):
                g = cal[gnum - 1]
                own = [k for k in g["chests"] if not k.startswith("Ice")]
                if own != [C.CHESTS_V7[(gnum - 1) % 7]]:
                    chests.remove(C.CHESTS_V7[(gnum - 1) % 7])
                    chests += own
                chests += ["Glow"] * sum(1 for k in g["chests"] if k.startswith("Ice"))
        for k in chests:
            out[k] += 1
        claim = claim2
    return out


def p_limited(counts_, m, one_in):
    """Probabilité d'au moins un Limited (m objets non possédés, chacun 1 sur N) sur ces coffres."""
    q = 1.0
    for k, n in counts_.items():
        q *= (1 - m / one_in[k]) ** n
    return 1 - q


def read_items_per_rarity():
    src = open(SHOP, encoding="utf-8").read()
    blk = src[src.index("ItemsPerRarity = table.freeze({"):]
    blk = blk[:blk.index("})")]
    return {r: int(n) for r, n in re.findall(r"(\w+) = (\d+)", blk) if r in RAR}  # Limited : hors tirage de rareté


CATALOG = os.path.join(ROOT, "src", "shared", "Config", "Catalog.luau")


def read_launch_pool():
    """Config/Catalog.luau : identifiants de LAUNCH_POOL (lecture seule)."""
    src = open(CATALOG, encoding="utf-8").read()
    blk = src[src.index("local LAUNCH_POOL"):]
    blk = blk[blk.index("{"):blk.index("})")]
    return re.findall(r'"(\w+)"', blk)


def read_chest_limited():
    """Config/EconomyShop.luau : ChestLimitedIds et ChestLimitedOneIn (lecture seule)."""
    src = open(SHOP, encoding="utf-8").read()
    ids = re.search(r"ChestLimitedIds\s*=\s*table\.freeze\(\{([^}]*)\}", src).group(1)
    one = re.search(r"ChestLimitedOneIn\s*=\s*table\.freeze\(\{([^}]*)\}", src).group(1)
    return re.findall(r'"(\w+)"', ids), {k: int(v.replace("_", "")) for k, v in re.findall(r"(\w+) = ([\d_]+)", one)}


def read_shards():
    src = open(SHOP, encoding="utf-8").read()
    out = {}
    for key in ("DuplicateShards", "CraftShards"):
        blk = src[src.index(f"{key} = table.freeze({{"):]
        blk = blk[:blk.index("})")]
        out[key] = {r: int(n.replace("_", "")) for r, n in re.findall(r"(\w+) = ([\d_]+)", blk)}
    return out


def fmt(c):
    return " / ".join(str(c[r]) for r in RAR) + f" = {sum(c.values())}"


# ---------------------------------------------------------------------------------------------------------------------
def main():
    results = []

    def chk(name, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {name}" + (f" : {detail}" if detail else ""))

    def info(name, detail=""):
        print(f" [INFO] {name}" + (f" : {detail}" if detail else ""))

    cyc = G.pre_dec146_cycle(G.read_daily_chests())
    w1, w2, gen = C.variant_v3()
    cal = C.build(C.first_two(cyc), w1, w2, gen)

    print(f"=== Collection de lancement : joueur régulier, calendrier v3 (DEC-147), {G.RUNS} parties ===")
    lists = (("référence v7 (DEC-120)", ITEMS_REF), ("DEC-153", counts(LIST_153)), ("DEC-153 + DEC-154", counts(LIST_154)),
             ("validée (7 familles)", counts(LIST_VALID)), ("proposée (revue)", counts(LIST_REC)),
             ("socle (vagues 1 et 2)", counts(LIST_CORE)))
    print("  Effectifs C / R / É / L / M / D :")
    for name, c in lists:
        print(f"   {name:<24} {fmt(c)}")
    print(f"   {'complet après « trésors »':<24} {fmt(ITEMS_FULL)}")

    ref = batch(cal, ITEMS_REF)
    v3 = C.collection(cal)
    chk("K0 moteur : liste v7 sans mise à jour = collection v3 de economy_calendar_weeks_sim (moyenne exacte)",
        abs(ref["mean"] - v3[2]) < 1e-9, f"{ref['mean']:.2f} contre {v3[2]:.2f} sem.")
    # Référence de DEC-120 : liste v7 SANS les coffres en plus des cadeaux (G.collection("regular", []), comme
    # economy_calendar_weeks_sim S4 et economy_daily_gifts_sim J8) ; le calendrier v3 en consomme déjà +1,55 sem.
    ref120 = G.collection("regular", [])[2]
    print(f"  Référence DEC-120 (v7, sans les coffres des cadeaux) : {ref120:.2f} sem. ; v3 : avance {ref120 - ref['mean']:+.2f}")
    ipr = read_items_per_rarity()
    chk("K1 Config EconomyShop.ItemsPerRarity = liste de la sortie allégée (DEC-161 + motoneige : 7/8/9/9/5/5)",
        ipr == counts(LIST_SORTIE), fmt(ipr))
    pool = read_launch_pool()
    sortie_ids = sorted(i for v in LIST_SORTIE.values() for i in v)
    chk("K1c Config Catalog.LaunchPool = identifiants de la sortie allégée (43, sans doublon)",
        sorted(pool) == sortie_ids and len(pool) == len(set(pool)) == sum(counts(LIST_SORTIE).values()) == 43,
        f"{len(pool)} identifiants")
    ltd_ids, ltd_one = read_chest_limited()
    want_one = {k: v // LIMITED_RATE_PROPOSED for k, v in LIMITED_ONE_IN_NOW.items()}
    chk("K1d Config Limited de coffre : AUCUN à la sortie (DEC-161 point 2) ; N ÷ 2 gardé pour leur retour (§D)",
        ltd_ids == [] and ltd_one == want_one, f"{ltd_ids} ; {ltd_one}")
    sh = read_shards()
    chk("K1b Config EconomyShop.DuplicateShards et CraftShards = moteur (doublon -> éclats ; atelier = 4 doublons)",
        sh["DuplicateShards"] == CV7.S.DUP_SHARDS and sh["CraftShards"] == CV7.S.CRAFT_SHARDS
        and all(CV7.S.CRAFT_SHARDS[r] == 4 * CV7.S.DUP_SHARDS[r] for r in RAR))
    expected = {"DEC-153": dict(Common=12, Rare=10, Epic=10, Legendary=7, Mythic=5, Divine=3),
                "DEC-153 + DEC-154": dict(Common=12, Rare=10, Epic=10, Legendary=10, Mythic=7, Divine=5),
                "validée (7 familles)": dict(Common=12, Rare=11, Epic=13, Legendary=13, Mythic=11, Divine=9),
                "proposée (revue)": dict(Common=11, Rare=11, Epic=13, Legendary=12, Mythic=9, Divine=9),
                "socle (vagues 1 et 2)": dict(Common=6, Rare=9, Epic=9, Legendary=9, Mythic=9, Divine=9)}
    allids = [i for d in (LIST_VALID, LIST_REC) for v in d.values() for i in v]
    chk("K2 listes : effectifs nommés = COLLECTION_LANCEMENT.md ; aucun doublon d'identifiant dans une liste ; "
        "identifiants <= 16 caractères",
        all(counts({"DEC-153": LIST_153, "DEC-153 + DEC-154": LIST_154, "validée (7 familles)": LIST_VALID,
                    "proposée (revue)": LIST_REC, "socle (vagues 1 et 2)": LIST_CORE}[k]) == v
            for k, v in expected.items())
        and all(len(set(sum(d.values(), []))) == len(sum(d.values(), [])) for d in (LIST_VALID, LIST_REC))
        and all(len(i.rstrip("*")) <= 16 for i in allids))

    print("\n=== A. Liste de lancement SEULE (aucune mise à jour) ===")
    print(f"   {'liste':<24} | moyenne  médiane  p10  p90 | possédé sem. 1 / 2 / 4 / 8 | avance DEC-120")
    alone = {}
    for name, c in lists:
        b = ref if name.startswith("référence") else batch(cal, c)
        alone[name] = b
        sh = " / ".join(f"{100 * b['share'][w]:3.0f} %" for w in (1, 2, 4, 8))
        print(f"   {name:<24} | {b['mean']:6.1f}  {b['med']:6d}  {b['p10']:4d} {b['p90']:4d} | {sh} | "
              f"{ref120 - b['mean']:+6.1f} sem.")
    for name in ("validée (7 familles)", "proposée (revue)"):
        b = alone[name]
        info(f"[{name}] DEC-120 à la lettre, atelier actuel (4 doublons) : avance {ref120 - b['mean']:+.1f} sem. "
             f"(garde-fou {MAX_AHEAD}) : correction §C")
        chk(f"G4 [{name}] plaisir : semaine 1, au moins la part de la référence v7 ({100 * ref['share'][1]:.0f} %) ; "
            f"semaine 8, au plus {100 * W1_MAX:.0f} % (il reste à chercher)",
            b["share"][1] >= ref["share"][1] and b["share"][8] <= W1_MAX,
            f"{100 * b['share'][1]:.0f} % puis {100 * b['share'][8]:.0f} %")

    print("\n=== C. Correction sans toucher aux chances : prix de l'atelier pendant le lancement (doublons par objet) ===")
    print(f"   {'liste':<24} {'atelier':>8} | moyenne  médiane  p10 | possédé sem. 1 / 8 | avance DEC-120")
    corr = {}
    for name in ("validée (7 familles)", "proposée (revue)"):
        c = counts(LIST_VALID if name.startswith("validée") else LIST_REC)
        for dups in CRAFT_TRIES:
            b = alone[name] if dups == 4 else batch(cal, c, craft_dups=dups)
            corr[(name, dups)] = b
            print(f"   {name:<24} {dups:>8} | {b['mean']:6.1f}  {b['med']:6d}  {b['p10']:4d} | "
                  f"{100 * b['share'][1]:3.0f} % / {100 * b['share'][8]:3.0f} % | {ref120 - b['mean']:+6.1f} sem.")
    for name, dups in PROPOSED_CRAFT.items():
        b = corr[(name, dups)]
        chk(f"G1 [{name}] DEC-120 à la lettre (liste de lancement seule) avec l'atelier à {dups} doublons pendant le "
            f"lancement : avance <= {MAX_AHEAD} sem.", ref120 - b['mean'] <= MAX_AHEAD,
            f"{ref120 - b['mean']:+.1f} sem.")

    print(f"\n=== B. Lancement, puis catalogue complet ({sum(ITEMS_FULL.values())}) à la mise à jour « trésors » "
          "(semaine U) ===")
    print(f"   {'liste':<24} {'U':>3} | collection complète : moyenne  médiane  p90 | avance DEC-120 | "
          "finissent le lancement avant U | éclats gardés (médiane)")
    full_alone = batch(cal, ITEMS_FULL)
    print(f"   {'complet dès le début':<24} {'-':>3} | {full_alone['mean']:31.1f} {full_alone['med']:8d} "
          f"{full_alone['p90']:4d} | {ref120 - full_alone['mean']:+10.1f} sem. |")
    for name in ("validée (7 familles)", "proposée (revue)"):
        c = counts(LIST_VALID if name.startswith("validée") else LIST_REC)
        for u in U_LIST:
            b = batch(cal, c, ITEMS_FULL, u)
            ahead = ref120 - b['mean']
            print(f"   {name:<24} {u:>3} | {b['mean']:31.1f} {b['med']:8d} {b['p90']:4d} | {ahead:+10.1f} sem. | "
                  f"{100 * b['early']:29.0f} % | {b['shards']:,.0f}".replace(",", " "))
            chk(f"G2 [{name}, U = {u}] collection complète : avance <= {MAX_AHEAD} sem. (DEC-120)", ahead <= MAX_AHEAD,
                f"{ahead:+.1f} sem.")
            if u == U_RECOMMENDED:
                chk(f"G3 [{name}, U = {u}] moins de {100 * EARLY_FINISH_MAX:.0f} % des réguliers finissent la liste "
                    "de lancement avant les trésors", b["early"] < EARLY_FINISH_MAX, f"{100 * b['early']:.0f} %")
    # Information : liste de lancement seule, quand le régulier la finit (pour choisir la date des trésors).
    for name in ("validée (7 familles)", "proposée (revue)"):
        b = alone[name]
        info(f"[{name}] liste seule : 10 % des réguliers la finissent avant la semaine {b['p10']} ; moitié à "
             f"{b['med']} : la mise à jour « trésors » doit arriver avant la semaine {b['p10']}")
    print(f"\n=== D. Limited de coffre dès la sortie : {len(LIMITED_LAUNCH)} objets ({', '.join(LIMITED_LAUNCH)}) ===")
    import math
    m = len(LIMITED_LAUNCH)
    cnt = {pr: chest_counts(cal, pr) for pr in ("little", "regular", "active")}
    for pr, c in cnt.items():
        print(f"   coffres du 1er mois ({pr:<7}) : " + ", ".join(f"{k} {n}" for k, n in c.items())
              + ("  (calendrier v3 + coffres de glace)" if pr == "regular" else "  (calendrier gratuit v7 seul)"))
    glow_odds = CV7.S.CHESTS["Glow"]["odds"]
    n_div = counts(LIST_REC)["Divine"]
    print(f"   {'N divisé par':>13} | pin / alpin / sommet / aurore | 1er mois : peu actif / régulier / très actif | "
          "voir un Limited sur son serveur (régulier, 1er mois) | Divin précis / Limited précis (aurore)")
    lim = {}
    for div in LIMITED_RATE_TRIES:
        one_in = {k: v // div for k, v in LIMITED_ONE_IN_NOW.items()}
        own = {pr: p_limited(c, m, one_in) for pr, c in cnt.items()}
        per_hour = {pr: sum(n * m / one_in[k] for k, n in c.items()) / (4 * HOURS_PER_WEEK[pr]) for pr, c in cnt.items()}
        lam = (SERVER_PLAYERS - 1) * sum(POP_MIX[pr] * per_hour[pr] for pr in POP_MIX)
        see = 1 - math.exp(-lam * 4 * HOURS_PER_WEEK["regular"])
        div_one = glow_odds["Divine"] / 10_000 * (1 - m / one_in["Glow"]) / n_div
        ratio = div_one / (1 / one_in["Glow"])
        lim[div] = (own, see, ratio, one_in)
        print(f"   {div:>13} | {one_in['Pine']:,} / {one_in['Alpine']:,} / {one_in['Summit']:,} / {one_in['Glow']:,} | "
              f"{100 * own['little']:.2f} % / {100 * own['regular']:.2f} % / {100 * own['active']:.1f} % | "
              f"{100 * see:.0f} % | {ratio:.0f} fois".replace(",", " "))
    own, see, ratio, one_in = lim[LIMITED_RATE_PROPOSED]
    chk(f"L1 Limited proposés (N ÷ {LIMITED_RATE_PROPOSED}) : un Limited précis reste au moins {LIMITED_MIN_RARER} fois "
        f"plus rare qu'un Divin précis de la liste proposée (coffre de l'aurore, {n_div} Divins)",
        ratio >= LIMITED_MIN_RARER, f"{ratio:.0f} fois")
    chk("L2 Limited proposés : le très actif n'a pas les 3 en un mois (espérance < 1 de chacun)",
        sum(n / one_in[k] for k, n in cnt["active"].items()) < 1,
        f"{sum(n / one_in[k] for k, n in cnt['active'].items()):.2f} de chaque")
    chk("L3 Limited proposés : chances affichables (1 sur N entier pour chaque coffre ; somme exacte 100 % avec "
        "m lignes 1/N et les raretés × (1 − m/N))",
        all(isinstance(v, int) and v > 0 for v in one_in.values())
        and all(abs(sum(w / 10_000 * (1 - m / one_in[k]) for w in CV7.S.CHESTS[k]["odds"].values())
                    + m / one_in[k] - 1) < 1e-12 for k in one_in))

    # -----------------------------------------------------------------------------------------------------------------
    print("\n=== E. Premiers coffres (décision du créateur, 2026-12-11) : Marcel Légendaire ou mieux ; 1er cadeau sans "
          "pin (lagopède offert) ===")
    old1 = cal[0]
    marcel_now = dict(old1, chests=list(old1["chests"]) + ["IceEpic"])           # aujourd'hui : pin + Marcel Épique+
    marcel_new = dict(old1, chests=["IceKey"])                                   # proposé : pas de pin, Marcel Lég.+
    cal_now = [marcel_now] + cal[1:]
    cal_new = [marcel_new] + cal[1:]
    print("   1er cadeau + coffre de Marcel (même 1re session, comptés ensemble, cas le plus fort) :")
    print(f"    aujourd'hui : {C.label(marcel_now)}")
    print(f"    proposé     : {C.label(marcel_new)} + lagopède (PalPtarmigan) possédé")
    # Argent : la courbe B et les 29 h (5 profils) ; le pin n'a aucun argent attendu (ChestBonus), Marcel passe de la
    # table de l'aurore (IceEpic) à celle de la clé (IceKey).
    rows = {}
    for nm, cl in (("aujourd'hui", cal_now), ("proposé", cal_new)):
        rows[nm] = {n: C.run_profile(cl, f, per) for n, f, per in G.PROFILES}
    for n, _, _ in G.PROFILES:
        a, b = rows["aujourd'hui"][n], rows["proposé"][n]
        print(f"    {n:<14} | 30 cadeaux {a['tot30']:6.1f} -> {b['tot30']:6.1f} min | avance sur B jusqu'à 29 h "
              f"{a['adv']:6.1f} -> {b['adv']:6.1f} min | pire palier raccourci {100 * b['worst']:.1f} %")
    chk("E1 argent : aucun palier sauté ni raccourci de plus de 25 % ; la fin du contenu (29 h) avance de moins de "
        "1 min pour tous les profils",
        all(r["skipped"] == 0 and r["worst"] <= C.SHORT_MAX for r in rows["proposé"].values())
        and all(abs(rows["proposé"][n]["adv"] - rows["aujourd'hui"][n]["adv"]) < 1 for n, _, _ in G.PROFILES),
        f"écart max {max(abs(rows['proposé'][n]['adv'] - rows['aujourd\'hui'][n]['adv']) for n, _, _ in G.PROFILES):.2f} min")
    # Collection : référence v7 (comme J8 de economy_daily_gifts_sim) et liste de lancement proposée.
    ref_v7 = G.collection("regular", [])

    def coll(cl, items, pre_own=False):
        out = []
        for i in range(G.RUNS):
            p = CV7.Player7(dict(items), 1_000 + i)
            if pre_own:
                p.copies["Common"][0] = 1  # lagopède offert au 1er cadeau
            r = run_with(cl, p)
            out.append(r)
        return statistics.mean(min(d, 104) for d in out)

    def run_with(cl, p):
        claim, done = 0, None
        for week in range(1, V6.WEEKS_BY["regular"] + 1):
            chests, claim2 = CV7.weekly_free7("regular", week, claim, CV7.FREE_VARIANT_V7)
            chests = list(chests)
            extra, ice = [], []
            for gnum in range((week - 1) * 7 + 1, week * 7 + 1):
                g = cl[gnum - 1] if gnum <= len(cl) else cl[len(cl) - 7 + (gnum - len(cl) - 1) % 7]
                own_ = [k for k in g["chests"] if not k.startswith("Ice")]
                if own_ != [C.CHESTS_V7[(gnum - 1) % 7]]:
                    chests.remove(C.CHESTS_V7[(gnum - 1) % 7])
                    extra += own_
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

    for lname, items in (("v7 (115)", ITEMS_REF), (f"proposée ({sum(counts(LIST_REC).values())})", counts(LIST_REC))):
        base = coll(cal, items)
        now = coll(cal_now, items)
        new = coll(cal_new, items, pre_own=lname.startswith("v7"))  # liste proposée : lagopède hors tirage
        print(f"    collection {lname:<14} : v3 seul {base:5.1f} | + Marcel Épique+ {now:5.1f} | proposé {new:5.1f} sem. "
              f"(avance sur la référence v7 : {ref_v7[2] - now:+.2f} -> {ref_v7[2] - new:+.2f})")
        if lname.startswith("v7"):
            chk("E2 DEC-120 (liste v7, comme J8) : avance du régulier avec Marcel Légendaire+ et sans pin <= "
                f"{MAX_AHEAD} sem.", ref_v7[2] - new <= MAX_AHEAD, f"{ref_v7[2] - new:+.2f} sem.")
    # DEC-155 : 1er cadeau vers 13:30 (moment du besoin, à valider) ; garder ou retirer la cagnotte de Steve
    # (EconomyProgression.FirstEverDay1Cents = 2 000 : 20 € du simulateur, AFFICHÉS 2 000 € depuis DEC-126, ×100).
    t_gift = GIFT1_AT_MIN
    r = G.rate(t_gift)
    eur20 = old1["floor"]
    print(f"    DEC-155 : 1er cadeau à {int(t_gift)}:{int(60 * (t_gift % 1)):02d} de jeu, recette {100 * r:,.0f} €/min "
          f"affichés (DEC-126) : cagnotte de Steve {100 * eur20:,.0f} € = {eur20 / r * 60:.0f} s de recette ; "
          f"Fête ×2 de 5 min = +{500 * r:,.0f} € (5 min de recette)".replace(",", " "))
    no20 = dict(marcel_new, floor=0.0)
    rows20 = {n: C.run_profile([no20] + cal[1:], f, per) for n, f, per in G.PROFILES}
    chk("E4 DEC-155 : retirer la cagnotte de Steve (2 000 € affichés) ne change ni les paliers ni la fin du contenu (écart < 1 min) ; "
        "le 1er cadeau reste le ×2 (Fête 5 min) + lagopède",
        all(abs(rows20[n]["adv"] - rows["proposé"][n]["adv"]) < 1 and rows20[n]["skipped"] == 0
            for n, _, _ in G.PROFILES) and no20["party"] == 300 and not [k for k in no20["chests"]
                                                                          if not k.startswith("Ice")],
        f"{100 * eur20:.0f} € affichés = {eur20 / r * 60:.0f} s de recette à {t_gift} min")
    # Escalade des 3 premiers cadeaux : rien -> Épique+ -> Légendaire+ (valeur moyenne en éclats d'un doublon).
    v_e = sum(CV7.S.DUP_SHARDS[r] * w for r, w in G.ICE_EPIC_ODDS.items()) / sum(G.ICE_EPIC_ODDS.values())
    v_k = sum(CV7.S.DUP_SHARDS[r] * w for r, w in G.ICE_ODDS.items()) / sum(G.ICE_ODDS.values())
    g1, g2, g3 = cal_new[0], cal[1], cal[2]
    chk("E3 « chaque cadeau mieux que la veille » : 1er = Fête ×2 + lagopède (+ cagnotte facultative), aucun coffre, 2e = coffre Épique ou "
        "mieux, 3e = clé Légendaire ou mieux",
        [k for k in g1["chests"] if not k.startswith("Ice")] == [] and g2["chests"] == ["IceEpic"]
        and g3["chests"] == ["IceKey"] and v_e < v_k, f"valeur moyenne {v_e:.0f} < {v_k:.0f} éclats")
    # Doublons entre les premiers coffres rares (Marcel Légendaire+, 2e cadeau Épique+, 3e cadeau Légendaire+).
    def p_same(odds_a, odds_b, items):
        ta, tb = sum(odds_a.values()), sum(odds_b.values())
        return sum((odds_a.get(r, 0) / ta) * (odds_b.get(r, 0) / tb) / items[r] for r in RAR)

    for lname, items in (("v7", ITEMS_REF), ("proposée", counts(LIST_REC))):
        m3 = p_same(G.ICE_ODDS, G.ICE_ODDS, items)
        m2 = p_same(G.ICE_ODDS, G.ICE_EPIC_ODDS, items)
        anyd = 1 - (1 - m3) * (1 - m2) * (1 - p_same(G.ICE_EPIC_ODDS, G.ICE_ODDS, items))
        print(f"    doublon possible (liste {lname}) : Marcel / 3e cadeau {100 * m3:.1f} % ; Marcel / 2e cadeau "
              f"{100 * m2:.1f} % ; au moins un des trois {100 * anyd:.1f} %")
    info("aucun doublon garanti seulement si ces 3 coffres tirent parmi les objets NON possédés (règle « premiers "
         "coffres sans doublon », §7) : les chances affichées sont alors calculées sur cette même liste")

    if VERBOSE:
        print("\n  Identifiants (« * » = neuf) :")
        for name, d in (("validée", LIST_VALID), ("proposée", LIST_REC)):
            for r in RAR:
                print(f"   {name:<12} {r:<10} {', '.join(d[r])}")

    ok = all(results)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok else "ÉCHECS") + f" ({sum(results)}/{len(results)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
