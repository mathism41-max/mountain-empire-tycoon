"""Contrôle des modèles de station (DEC-098) : emplacements de décor typés, « Décorer pour moi », changement de modèle,
taille de sauvegarde.

Propriétaire : game-economy-designer. Référence : docs/design/MODELES_STATION.md.
Usage (depuis n'importe quel dossier) : py -3 -I -X utf8 tools/validation/economy_station_models_check.py [-v]
Python 3 standard, sans dépendance. LU dans la Config (lecture seule) :
- src/shared/Config/Economy.luau : prix des décors (`Decor`), points et familles de beauté (`Beauty.Points`,
  `Beauty.Families`, `FamilyPoints`, `PlaceCap`) ;
- src/shared/Config/Buildings.luau : emprises (studs) et hauteurs des décors ;
- src/shared/Config/ValleyTemplate.luau : emplacements des bâtiments (`spot(...)`) et places du Réveil (`Spots`) ;
- src/shared/Config/EconomyProgression.luau : boutons « Decor » du Réveil (genre, prix, place).
PROPRE au script (proposition du document, rien n'est encore dans la Config) : types d'emplacements de décor, nombre
d'emplacements par étape et par modèle, liste des 10 modèles, règles de « Décorer pour moi », format de sauvegarde.

Aucune valeur de la Config n'est modifiée par DEC-098 : ce script vérifie que la proposition tient avec les valeurs
actuelles (prix des décors, beauté, budget de sauvegarde), et que les règles de jeu proposées sont exactes.

Contrôles :
 M1. 8 à 12 modèles, identifiants uniques de 16 caractères au plus, 3 disponibles au carnet, le modèle 1 est celui du
     Réveil (location sur Rental_A, garage sur Groomer_A : les 12 premières minutes ne bougent pas).
 M2. Chaque modèle place chaque famille de bâtiment sur un emplacement EXISTANT de la Config, de la bonne famille, sans
     réutiliser un emplacement ; les sites du village sont A ou B ; les pistes sont Court / Conseillé / Long.
 M3. Les 10 modèles sont tous différents (au moins 4 choix de bâtiment différents entre deux modèles).
 M4. Déblocage : aucun modèle n'exige un autre joueur (D1) ni un achat Robux ; chacun a un repli sans l'histoire
     (D13 : histoire facultative) au palier de renommée 8 au plus.
 T1. Chaque type d'emplacement a au moins une base (objet sans coffre) ; chaque base existante est dans la Config
     (prix, points de beauté, famille) ; chaque base tient dans l'emprise du type (studs, les deux sens) et sa hauteur.
 T2. Réveil : les 7 boutons « Decor » posent une base du type de leur emplacement du noyau commun (aucun prix du
     Réveil ne change).
 T3. Nombre d'emplacements : à chaque étape, tous les modèles ont exactement le même nombre total d'emplacements et
     le même nombre de monuments (aucun modèle n'est « meilleur ») ; aucun nombre négatif ; total final >= 150.
 B1. Beauté (DEC-087) : dans chaque modèle, chaque lieu reçoit au moins 5 emplacements de 3 familles (végétation,
     mobilier, éclairage) dès son ouverture ; avec les bases les MOINS chères il atteint Charmant (50), avec les
     meilleures il atteint le plafond (100). La rareté d'un objet ne change jamais ses points (règle DEC-087).
 D1. « Décorer pour moi » (règle de référence pour le Lead) sur un inventaire d'essai : déterministe, rareté
     décroissante sur les emplacements par importance, emplacements épinglés intacts, aucun objet posé deux fois,
     emplacements sans objet de coffre remplis par la base, coût = bases achetées seulement, palier de beauté d'aucun
     lieu ne baisse, argent insuffisant -> remplit dans l'ordre d'importance sans jamais passer sous 0.
 C1. Changement de modèle A -> B -> A : placement identique au retour, aucun objet ni aucune base perdus, les objets
     en trop vont en réserve.
 Q1. Quartiers de renommée (§9 bis, précision du créateur du 2026-12-09 12:59 UTC) : un quartier de 8 maisons à chaque
     palier de 6 à 10 (40 maisons) ; % de visiteurs strictement croissant, chacun entre +2 et +10 %, total <= +30 % ;
     valeurs IDENTIQUES à QUARTER_PCT de economy_curve_b_sim.py (option A, DEC-098 ; lu dans le fichier) ET à
     EconomyRenown.Quarters (Config générée, lecture seule).
 Q2. Quartiers : gratuits (aucun prix), aucun champ de sauvegarde (déduits du palier) ; les maisons d'un quartier
     se partagent son % à parts égales (q / 8 par maison).
 F1. Points fixes de l'histoire (CARNET_PLANS_EMILE §4, accepté par le Studio Director le 2026-12-09) : la ligne des
     empreintes géantes du chapitre 2, les 6 pierres du flocon du chapitre 5 et le vieux garage des dameuses du
     chapitre 7 sont dans la liste des points fixes (8 entrées) ; aucun emplacement de bâtiment de la Config
     (ValleyTemplate, emprise tournée) à moins de FIXED_MARGIN_M d'un point fixe (positions relues par la narration,
     commit bceef38 ; pierre 4 = Config/Summit.Cairn, lue dans la Config) ; les emplacements de décor et les pistes
     seront contrôlés par le Lead quand Config/StationModels les aura.
 S1. Sauvegarde : pire cas du nouveau champ (modèle, déblocages annoncés, décor par type) + pire cas actuel estimé
     <= 24 576 octets (DEC-065).
"""

from __future__ import annotations

import ast
import json
import os
import random
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CFG = os.path.join(ROOT, "src", "shared", "Config")
VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------------------------------------------
# Lecture de la Config (lecture seule)
# ---------------------------------------------------------------------------------------------------------------


def read(name: str) -> str:
    with open(os.path.join(CFG, name), encoding="utf-8") as f:
        return f.read()


def block(src: str, start: str) -> str:
    """Texte entre `start` (qui finit par '{') et l'accolade fermante correspondante."""
    i = src.index(start) + len(start)
    depth = 1
    j = i
    while depth:
        c = src[j]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
        j += 1
    return src[i : j - 1]


ECON = read("Economy.luau")
DECOR_PRICES = {k: int(v.replace("_", "")) for k, v in re.findall(r"(\w+) = ([\d_]+),", block(ECON, "Decor = {"))}
BEAUTY = block(ECON, "Beauty = {")
POINTS = {k: int(v) for k, v in re.findall(r"(\w+) = (\d+),", block(BEAUTY, "Points = {"))}
FAMILIES = dict(re.findall(r'(\w+) = "(\w+)",', block(BEAUTY, "Families = {")))
FAMILY_POINTS = int(re.search(r"FamilyPoints = (\d+)", BEAUTY).group(1))
PLACE_CAP = int(re.search(r"PlaceCap = (\d+)", BEAUTY).group(1))

BUILD = read("Buildings.luau")
FOOT = {}
for k, x, z, h in re.findall(r'kitDecor\(\s*"(\w+)",\s*"[^"]*",\s*Vector2\.new\(([\d.]+), ([\d.]+)\),\s*([\d.]+)', BUILD):
    FOOT[k] = (float(x), float(z), float(h))
for k, x, z, h in re.findall(
    r'(\w+) = \{\s*kind = "\1",.*?footprint = Vector2\.new\(([\d.]+), ([\d.]+)\),\s*height = ([\d.]+)', BUILD, re.S
):
    FOOT.setdefault(k, (float(x), float(z), float(h)))

VT = read("ValleyTemplate.luau")
EMPLACEMENTS = dict(re.findall(r'spot\("(\w+)", "(\w+)"', VT))  # id -> famille
SPOT_GEOM = {i: (float(x), float(z), int(r), float(sx), float(sz)) for i, x, z, r, sx, sz in re.findall(
    r'spot\("(\w+)", "\w+", (-?[\d.]+), (-?[\d.]+), (\d+), ([\d.]+), ([\d.]+), "\w+"\)', VT)}
SPOT_SPM = float(re.search(r"SpotStudsPerMeter = ([\d.]+)", VT).group(1))  # positions en mètres, tailles en studs
REVEIL_PLACES = set(re.findall(r"(\w+1) = table\.freeze\(\{ x =", block(VT, "ValleyTemplate.Spots = table.freeze({")))

PROG = read("EconomyProgression.luau")
REVEIL_PADS = {}  # place -> (genre, prix)
for b in re.findall(r'id = "Decor\w+",.*?holdSeconds', PROG, re.S):
    target = re.search(r'target = "(\w+)"', b).group(1)
    spot = re.search(r'spot = "(\w+)"', b).group(1)
    price = int(re.search(r"price = ([\d_]+)", b).group(1).replace("_", ""))
    REVEIL_PADS[spot] = (target, price)

# ---------------------------------------------------------------------------------------------------------------
# Proposition du document (MODELES_STATION.md) : recopiée ici, à reporter par le Lead dans la Config.
# ---------------------------------------------------------------------------------------------------------------

# Types d'emplacements de décor (annexe A) : id -> (nom, emprise L x P en studs, hauteur max, bases dans l'ordre
# conseillé). Base « en attente » = objet à créer (valeurs proposées, à simuler à sa création) : PENDING.
TYPES = {
    "Fir": ("Sapin", (9, 9), 18, ["FirSmall", "Tree", "FirSnow"]),
    "BigFir": ("Grand sapin", (14, 14), 30, ["FirLarge"]),
    "Bench": ("Banc", (7, 4), 5, ["Bench"]),
    "Lamp": ("Lampadaire", (3, 3), 13, ["Lamp"]),
    "PathLight": ("Borne lumineuse", (2, 2), 4, ["BollardLight"]),
    "Garland": ("Guirlande", (20, 1), 12, ["Bunting"]),
    "Deckchair": ("Transat", (4, 6), 4, ["Deckchair"]),
    "Parasol": ("Parasol", (4, 4), 10, ["Parasol"]),
    "Snowman": ("Bonhomme de neige", (6, 6), 8, ["Snowman"]),
    "Igloo": ("Igloo", (12, 12), 8, ["GardenIgloo"]),
    "Flag": ("Drapeau", (7, 3), 23, ["FlagPole"]),
    "Arch": ("Arche ou panneau", (32, 8), 22, ["WelcomeArch"]),
    "SmallDecor": ("Petit décor", (9, 5), 6, ["SledWood", "Woodpile", "SkiRack"]),
    "Monument": ("Monument (Légendaire et plus)", (24, 24), 40, ["SnowSculpture"]),
}
# Bases à créer ou non branchées (genre -> (points, famille, prix en centimes, emprise L, P, hauteur)).
PENDING = {
    "Bunting": (0, "Lighting", 200, 16, 1, 10),  # fanions du Réveil : aucun point aujourd'hui (non branché) -> 0 gardé
    "GardenIgloo": (20, "Whimsy", 400, 10, 10, 7),  # proposé = valeurs du bonhomme de neige, à simuler à sa création
    "SnowSculpture": (35, "Landmark", 1000, 14, 14, 36),  # ECONOMIE_BOUTIQUE_V2 §16.5.2 ; proposé = mât et drapeau
}
OFFERED = {"WelcomeArch"}  # offerte par l'objectif PostcardStation, jamais vendue (prix 0)

# Noyau du Réveil : place du bouton -> type (commun à tous les modèles, positions fixes de ValleyTemplate.Spots).
REVEIL_CORE = {
    "Fir1": "Fir",
    "Bench1": "Bench",
    "Bunting1": "Garland",
    "Lantern1": "Lamp",
    "Sled1": "SmallDecor",
    "FlagPole1": "Flag",
    "Deckchair1": "Deckchair",
}

# Étapes de croissance (palier de renommée, DEC-093) et emplacements AJOUTÉS par étape, modèle de référence.
STAGES = [
    ("E0", "Réveil (palier 0)", {}),  # le noyau du Réveil (7) s'ajoute à part
    ("E1", "Carnet (palier 1, 12:41)", dict(Fir=4, BigFir=1, Bench=3, Lamp=3, PathLight=2, Garland=1, Deckchair=1,
                                             Parasol=1, Snowman=1, SmallDecor=2, Arch=1)),
    ("E2", "Palier 2 : télésiège, village", dict(Fir=3, BigFir=1, Bench=4, Lamp=4, PathLight=2, Garland=3, Deckchair=1,
                                                  Parasol=1, Snowman=1, Igloo=1, Flag=1, SmallDecor=2)),
    ("E3", "Palier 3 : école, bar d'altitude", dict(Fir=3, BigFir=1, Bench=2, Lamp=2, PathLight=2, Deckchair=2,
                                                     Parasol=2, Snowman=1, Igloo=1, Flag=1, SmallDecor=1)),
    ("E4", "Palier 4 : hôtel", dict(Fir=2, BigFir=1, Bench=3, Lamp=3, PathLight=2, Garland=2, Deckchair=1, Parasol=1,
                                     Snowman=1, Flag=1, SmallDecor=1, Monument=1)),
    ("E5", "Palier 5 : pistes du haut", dict(Fir=2, BigFir=2, Bench=2, Lamp=2, PathLight=2, Garland=1, Snowman=1,
                                              Igloo=1, Flag=2, SmallDecor=1, Monument=1)),
    ("E6", "Palier 6 : niveaux du village, lotissements", dict(Fir=4, BigFir=1, Bench=4, Lamp=4, PathLight=3,
                                                                Garland=3, Snowman=1, SmallDecor=2, Monument=1)),
    ("E7", "Paliers 7-8 : grand chalet, refuge", dict(Fir=3, BigFir=1, Bench=3, Lamp=3, PathLight=2, Garland=2,
                                                      Deckchair=2, Parasol=1, Snowman=1, Igloo=1, SmallDecor=1,
                                                      Monument=1)),
    ("E8", "Paliers 9-10 : lac gelé, vallée entière", dict(Fir=4, BigFir=2, Bench=4, Lamp=4, PathLight=3, Garland=3,
                                                           Deckchair=1, Parasol=1, Snowman=2, Igloo=2, Flag=1,
                                                           SmallDecor=2, Monument=2)),
]

# Lieux de beauté (BEAUTE_QUI_RAPPORTE) : étape d'ouverture et types garantis à moins de 30 m (même liste pour tous
# les modèles ; les positions sont celles du plan de chaque modèle).
LIEUX = {
    "Base": (1, ["Fir", "Bench", "Lamp", "SmallDecor", "PathLight"]),
    "Rental": (1, ["Fir", "Bench", "Lamp", "Snowman", "PathLight"]),
    "Cafe": (1, ["Deckchair", "Parasol", "Lamp", "Fir", "Bench"]),
    "Village": (2, ["BigFir", "Bench", "Lamp", "PathLight", "Fir"]),
}

FAMILY_ORDER = ["Rental", "Groomer", "Photo", "Lockers", "Wine", "Sled", "School", "Hotel", "AltBar", "Treehouse"]
FAMILY_OF = dict(Rental="Rental", Groomer="Groomer", Photo="Shop", Lockers="Shop", Wine="Shop", Sled="Sled",
                 School="School", Hotel="Hotel", AltBar="AltBar", Treehouse="Treehouse")
# Village : gare, patinoire, restaurant, auberge, igloos (sites A/B de VILLAGE_V2_ETOILES §2.2).
# Pistes : piste 1 (téléski d'Émile), 2 (télésiège d'Émile), 3 (2e départ du télésiège) : C(ourt), K (conseillé), L(ong).
MODELS = [
    # id, nom, déblocage, repli sans histoire (palier), bâtiments (ordre FAMILY_ORDER), village, pistes, deltas
    ("Heritage", "Autour du guichet", "Réveil", 0,
     "Rental_A Groomer_A Shop_3 Shop_1 Shop_4 Sled_A School_A Hotel_A AltBar_B Treehouse_A", "AAAAA", "KKK", {}),
    ("BuvetteStreet", "La rue de la buvette", "Carnet", 1,
     "Rental_C Groomer_C Shop_2 Shop_1 Shop_3 Sled_B School_B Hotel_B AltBar_C Treehouse_C", "BBBBB", "LKK",
     {"E2": dict(Lamp=2, Garland=1, Fir=-2, Igloo=-1), "E6": dict(Lamp=1, Garland=1, Fir=-2)}),
    ("OldStation", "Côté vieille gare", "Carnet", 1,
     "Rental_B Groomer_B Shop_4 Shop_3 Shop_1 Sled_A School_A Hotel_A AltBar_A Treehouse_B", "ABAAA", "KLK",
     {"E1": dict(SmallDecor=1, Flag=1, Garland=-1, Fir=-1), "E3": dict(Flag=1, Snowman=-1)}),
    ("TwoBanks", "Les deux rives", "1 000e client (village)", 2,
     "Rental_B Groomer_C Shop_4 Shop_2 Shop_3 Sled_B School_A Hotel_B AltBar_B Treehouse_C", "ABABA", "KKL",
     {"E2": dict(Bench=2, Garland=-1, Snowman=-1), "E6": dict(Lamp=2, Fir=-2)}),
    ("FirHamlets", "Les hameaux des sapins", "Palier 3 (école)", 3,
     "Rental_C Groomer_B Shop_2 Shop_4 Shop_3 Sled_B School_B Hotel_A AltBar_C Treehouse_A", "BABAB", "LLK",
     {"E1": dict(Fir=2, Lamp=-1, Garland=-1), "E2": dict(Fir=2, Igloo=1, Garland=-3),
      "E6": dict(BigFir=1, Fir=2, Garland=-3)}),
    ("Perched", "La station perchée", "Bar d'altitude construit", 4,
     "Rental_A Groomer_C Shop_1 Shop_3 Shop_4 Sled_A School_B Hotel_B AltBar_A Treehouse_B", "AABBA", "CKL",
     {"E3": dict(Deckchair=2, Parasol=1, Flag=1, Bench=-2, PathLight=-2),
      "E5": dict(Deckchair=2, Garland=-1, PathLight=-1)}),
    ("GrandRue", "La Grand-Rue", "Village complet (25 plaques)", 5,
     "Rental_A Groomer_B Shop_3 Shop_4 Shop_1 Sled_B School_A Hotel_B AltBar_B Treehouse_A", "BAABB", "KCK",
     {"E2": dict(Lamp=2, Garland=2, Fir=-2, Igloo=-1, Snowman=-1), "E4": dict(Lamp=1, Garland=1, Fir=-2)}),
    ("VillageSquare", "La place du village", "Palier 5 (pistes du haut)", 5,
     "Rental_B Groomer_A Shop_1 Shop_4 Shop_3 Sled_A School_B Hotel_A AltBar_C Treehouse_C", "AABAB", "LKC",
     {"E2": dict(Bench=2, Flag=1, Garland=-2, Snowman=-1), "E4": dict(Bench=1, Flag=1, Fir=-2)}),
    ("Lights", "Le village des lumières", "Chapitre 7 (éclairage de nuit)", 6,
     "Rental_C Groomer_A Shop_2 Shop_3 Shop_1 Sled_A School_A Hotel_B AltBar_A Treehouse_C", "BBAAA", "KLL",
     {"E1": dict(Lamp=1, PathLight=1, Fir=-2), "E2": dict(Garland=2, PathLight=2, Fir=-2, SmallDecor=-2),
      "E6": dict(Garland=2, Lamp=1, Fir=-3)}),
    ("WholeValley", "La vallée entière", "Palier 8", 8,
     "Rental_B Groomer_C Shop_3 Shop_2 Shop_4 Sled_B School_B Hotel_A AltBar_A Treehouse_A", "BABBA", "LLL",
     {"E7": dict(Fir=2, BigFir=1, Igloo=1, Bench=-2, Lamp=-2), "E8": dict(BigFir=2, Fir=2, Garland=-2, PathLight=-2)}),
]

RARITY_RANK = {"Base": 0, "Common": 1, "Rare": 2, "Epic": 3, "Legendary": 4, "Limited": 4.5, "Mythic": 5, "Divine": 6}
RESERVE_CAP = 60  # bases gardées hors emplacements (= Limits.SchemaMaxBuildings : rien de l'ancien profil n'est perdu)
CURRENT_WORST = 22_700  # pire cas actuel estimé (v17 mesuré 22 230 + champ rn de la courbe B + marge), octets
BUDGET = 24_576
# Mesures du 2026-12-09 (Studio Director, d'après tests/unit/SaveV21.spec et docs/reports/qa-tests-en-echec-2026-12-09.md) :
# - champs v21 (md, mu, dk, dr) au pire cas, MESURÉS dans Studio : 1 216 octets (l'estimation de S1 disait 937) ;
# - pire cas complet de la sauvegarde avec Limits.SchemaMaxDiamonds passé de 40 à 64 : ≈ 23 691 octets (calculé).
# S1 retient la plus grande des deux valeurs (estimation, mesure) : une estimation trop basse ne passe plus en silence.
MEASURED_V21_WORST = 1_216
MEASURED_TOTAL_WORST_64_DIAMONDS = 23_691
SCHEMA_MAX_DIAMONDS = 64  # Config/Limits.SchemaMaxDiamonds (contrôlé plus bas)

# ---------------------------------------------------------------------------------------------------------------


def base_info(kind: str):
    """(points, famille, prix en centimes, L, P, hauteur) d'une base, lus dans la Config sinon dans PENDING."""
    if kind in PENDING:
        return PENDING[kind]
    if kind not in POINTS or kind not in FAMILIES or kind not in FOOT:
        return None
    price = 0 if kind in OFFERED else DECOR_PRICES.get(kind)
    if price is None:
        return None
    L, P, H = FOOT[kind]
    return POINTS[kind], FAMILIES[kind], price, L, P, H


def stage_counts(model) -> list[dict]:
    """Emplacements AJOUTÉS à chaque étape pour un modèle (référence + deltas), noyau du Réveil en E0."""
    deltas = model[7]
    out = []
    for sid, _, ref in STAGES:
        c = dict(ref)
        if sid == "E0":
            for t in REVEIL_CORE.values():
                c[t] = c.get(t, 0) + 1
        for t, d in deltas.get(sid, {}).items():
            c[t] = c.get(t, 0) + d
        out.append(c)
    return out


def cumulative(counts: list[dict], upto: int) -> dict:
    tot: dict = {}
    for c in counts[: upto + 1]:
        for t, n in c.items():
            tot[t] = tot.get(t, 0) + n
    return tot


def lieu_beauty(kinds: list[str]) -> int:
    pts = sum(base_info(k)[0] for k in kinds)
    fams = {base_info(k)[1] for k in kinds}
    return min(PLACE_CAP, pts + FAMILY_POINTS * len(fams))


def palier(b: int) -> int:
    return sum(1 for s in (25, 50, 75, 100) if b >= s)


# ----- « Décorer pour moi » : règle de référence (pure) ----------------------------------------------------------
def decorate_for_me(slots, inventory, reserve, money, prices):
    """slots : liste ordonnée par importance de dicts {id, type, lieu, pin: objet ou None, cur: objet ou None}.
    inventory : objets de coffre possédés {id, type, base, rarity, stars, style, cat} (non posés ailleurs).
    reserve : {base: nombre} bases possédées non posées. Retourne (placement {slot: objet}, coût, réserve après).
    Un objet = dict ; la base gratuite d'un type est {id: 'base:<genre>', base: genre, rarity: 'Base'}."""
    reserve = dict(reserve)
    placement = {}
    cost = 0
    used = set()
    by_type: dict = {}
    for s in slots:
        by_type.setdefault(s["type"], []).append(s)
    # les objets déjà posés libèrent leur base dans la réserve (ils sont repris dans le tri)
    for s in slots:
        if s["pin"] is None and s["cur"] is not None:
            reserve[s["cur"]["base"]] = reserve.get(s["cur"]["base"], 0) + 1
    for s in slots:
        if s["pin"] is not None:
            placement[s["id"]] = s["pin"]
            used.add(s["pin"]["id"])
    for t, tslots in by_type.items():
        free = [s for s in tslots if s["pin"] is None]
        style = tslots[0].get("style")
        objs = [o for o in inventory if o["type"] == t and o["id"] not in used]
        objs.sort(key=lambda o: (-RARITY_RANK[o["rarity"]], -o["stars"], 0 if o["style"] == style else 1, o["cat"]))
        bases = TYPES[t][3]
        for s, o in zip(free, objs + [None] * len(free)):
            if o is None:
                # base gratuite : la mieux notée déjà en réserve, sinon la base conseillée (1re de la liste) achetée
                owned = [b for b in bases if reserve.get(b, 0) > 0]
                b = max(owned, key=lambda k: base_info(k)[0]) if owned else bases[0]
                o = {"id": f"base:{b}:{s['id']}", "base": b, "rarity": "Base", "type": t}
            b = o["base"]
            if reserve.get(b, 0) > 0:
                reserve[b] -= 1
            else:
                price = prices[b]
                if cost + price > money:
                    continue  # pas assez d'argent : l'emplacement reste vide, on continue (ordre d'importance)
                cost += price
            placement[s["id"]] = o
            used.add(o["id"])
    # garde de beauté : aucun lieu ne descend sous son palier d'avant
    def lieu_kinds(pl, lieu):
        return [pl[s["id"]]["base"] for s in slots if s["lieu"] == lieu and s["id"] in pl]
    before = {s["id"]: (s["pin"] or s["cur"]) for s in slots if (s["pin"] or s["cur"]) is not None}
    for lieu in {s["lieu"] for s in slots if s["lieu"]}:
        kb, ka = lieu_kinds(before, lieu), lieu_kinds(placement, lieu)
        target = palier(lieu_beauty(kb)) if kb else 0
        if ka and palier(lieu_beauty(ka)) < target:
            for s in sorted((x for x in slots if x["lieu"] == lieu and x["pin"] is None and x["id"] in placement),
                            key=lambda x: base_info(placement[x["id"]]["base"])[0]):
                best = max(TYPES[s["type"]][3], key=lambda k: base_info(k)[0])
                if base_info(best)[0] > base_info(placement[s["id"]]["base"])[0]:
                    placement[s["id"]] = {"id": f"base:{best}:{s['id']}", "base": best, "rarity": "Base",
                                          "type": s["type"]}
                    cost += prices[best]
                if palier(lieu_beauty(lieu_kinds(placement, lieu))) >= target:
                    break
    return placement, cost, reserve


# ----- Changement de modèle : listes ordonnées par type (format de sauvegarde proposé) ---------------------------
def apply_model(lists: dict, model_slots: dict) -> tuple[dict, dict]:
    """lists : {type: [objet...]} (rang = importance) ; model_slots : {type: [slotId par importance]}.
    Retourne (placement {slotId: objet}, réserve {type: [objets en trop]})."""
    placement, reserve = {}, {}
    for t, objs in lists.items():
        sl = model_slots.get(t, [])
        for i, o in enumerate(objs):
            if i < len(sl):
                placement[sl[i]] = o
            else:
                reserve.setdefault(t, []).append(o)
    return placement, reserve


def choose(lists: dict, model_slots: dict, slot_id: str, obj) -> None:
    """Le joueur choisit `obj` pour `slot_id` : échange de rangs dans la liste du type (rien n'est créé ni perdu)."""
    for t, sl in model_slots.items():
        if slot_id in sl:
            r = sl.index(slot_id)
            lst = lists[t]
            j = lst.index(obj)
            while len(lst) <= r:
                lst.append(None)
            lst[r], lst[j] = lst[j], lst[r]
            return


# ---------------------------------------------------------------------------------------------------------------
# Points fixes de l'histoire (§2.3 ; CARNET_PLANS_EMILE §4 ; positions relues par la narration, commit bceef38).
# (nom, forme, points en mètres). Forme : "segment" (a, b), "point" (a,) ou "rect" ((x0, z0), (x1, z1)).
FIXED_MARGIN_M = 5.0
SUMMIT = read("Summit.luau")
_cairn = re.search(r"\bCairn = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\)", SUMMIT)
CAIRN = (float(_cairn.group(1)), float(_cairn.group(2)))  # pierre d'Émile = pierre 4 du flocon (Config/Summit.Cairn)
STORY_FIXED = [
    ("Empreintes géantes (chapitre 2)", "segment", ((-170.0, 150.0), (-150.0, 230.0))),
    ("Pierre du flocon 1 (lisière)", "point", ((-178.0, 120.0),)),
    ("Pierre du flocon 2 (gare du bas du télésiège d'Émile)", "point", ((-143.0, -6.0),)),
    ("Pierre du flocon 3 (gare du haut)", "point", ((-160.0, 327.0),)),
    ("Pierre du flocon 4 (pierre d'Émile, Config/Summit.Cairn)", "point", (CAIRN,)),
    ("Pierre du flocon 5 (crête du cirque)", "point", ((15.0, 575.0),)),
    ("Pierre du flocon 6 (rocher fendu, bord du massif commun)", "point", ((-40.0, 650.0),)),
    ("Vieux garage des dameuses (chapitre 7)", "rect", ((-187.0, 39.0), (-173.0, 51.0))),
]


def rect_of(spot_id):
    x, z, rot, sx, sz = SPOT_GEOM[spot_id]
    hx, hz = sx / 2 / SPOT_SPM, sz / 2 / SPOT_SPM
    if rot in (6, 18):
        hx, hz = hz, hx
    return x - hx, x + hx, z - hz, z + hz


def dist_point_rect(px, pz, r):
    x0, x1, z0, z1 = r
    dx = max(x0 - px, 0.0, px - x1)
    dz = max(z0 - pz, 0.0, pz - z1)
    return (dx * dx + dz * dz) ** 0.5


def dist_fixed_rect(shape, pts, r):
    if shape == "rect":
        (ax0, az0), (ax1, az1) = pts
        x0, x1, z0, z1 = r
        dx = max(x0 - ax1, 0.0, ax0 - x1)
        dz = max(z0 - az1, 0.0, az0 - z1)
        return (dx * dx + dz * dz) ** 0.5
    if shape == "point":
        return dist_point_rect(pts[0][0], pts[0][1], r)
    (ax, az), (bx, bz) = pts
    n = max(1, int(((bx - ax) ** 2 + (bz - az) ** 2) ** 0.5 / 0.25))
    return min(dist_point_rect(ax + (bx - ax) * k / n, az + (bz - az) * k / n, r) for k in range(n + 1))


# Quartiers de renommée (§9 bis) : contrôlés contre economy_curve_b_sim.QUARTER_PCT et EconomyRenown.Quarters (Q1).
QUARTERS = {
    6: {"pct": 3, "houses": 8, "price": 0, "save": False},
    7: {"pct": 4, "houses": 8, "price": 0, "save": False},
    8: {"pct": 5, "houses": 8, "price": 0, "save": False},
    9: {"pct": 6, "houses": 8, "price": 0, "save": False},
    10: {"pct": 7, "houses": 8, "price": 0, "save": False},
}


def main() -> int:
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(("  OK  " if cond else "  ÉCHEC ") + label + (f" — {detail}" if detail and (VERBOSE or not cond) else ""))

    print("Modèles de station (DEC-098) — docs/design/MODELES_STATION.md")
    print(f"Config lue : {len(DECOR_PRICES)} prix de décor, {len(POINTS)} points de beauté, {len(EMPLACEMENTS)} "
          f"emplacements de bâtiment, {len(REVEIL_PADS)} boutons « Decor » du Réveil.")

    # M1
    ids = [m[0] for m in MODELS]
    chk(f"M1 : {len(MODELS)} modèles (8 à 12), identifiants uniques <= 16 caractères",
        8 <= len(MODELS) <= 12 and len(set(ids)) == len(ids) and all(len(i) <= 16 and i.isidentifier() for i in ids))
    start = [m for m in MODELS if m[2] in ("Réveil", "Carnet")]
    chk(f"M1 : {len(start)} modèles disponibles au carnet (quelques-uns au départ)", len(start) == 3)
    first = MODELS[0][4].split()
    chk("M1 : modèle 1 = Réveil (location Rental_A, garage Groomer_A, pistes conseillées)",
        MODELS[0][2] == "Réveil" and first[0] == "Rental_A" and first[1] == "Groomer_A" and MODELS[0][6] == "KKK")

    # M2
    ok2, bad = True, []
    for m in MODELS:
        spots = m[4].split()
        if len(spots) != len(FAMILY_ORDER) or len(set(spots)) != len(spots):
            ok2 = False
            bad.append(m[0])
            continue
        for fam, sp in zip(FAMILY_ORDER, spots):
            if EMPLACEMENTS.get(sp) != FAMILY_OF[fam]:
                ok2 = False
                bad.append(f"{m[0]}:{sp}")
        if not re.fullmatch(r"[AB]{5}", m[5]) or not re.fullmatch(r"[CKL]{3}", m[6]):
            ok2 = False
            bad.append(m[0])
    chk("M2 : chaque bâtiment sur un emplacement existant de sa famille, sites A/B, pistes C/K/L", ok2, str(bad))

    # M3
    def sig(m):
        return m[4].split() + list(m[5]) + list(m[6])

    mind = min(sum(a != b for a, b in zip(sig(x), sig(y))) for i, x in enumerate(MODELS) for y in MODELS[i + 1:])
    chk(f"M3 : modèles tous différents (au moins 4 choix différents entre deux modèles ; minimum {mind})", mind >= 4)

    # M4
    chk("M4 : aucun déblocage par un autre joueur ni par Robux (D1, D11)",
        all("ami" not in m[2].lower() and "robux" not in m[2].lower() for m in MODELS))
    chk("M4 : repli sans l'histoire au palier 8 au plus (D13)", all(0 <= m[3] <= 8 for m in MODELS))

    # T1
    missing, notfit = [], []
    for t, (_, (L, P), H, bases) in TYPES.items():
        if not bases:
            missing.append(t)
        for b in bases:
            info = base_info(b)
            if info is None:
                missing.append(b)
                continue
            _, _, _, bl, bp, bh = info
            if not (((bl <= L and bp <= P) or (bl <= P and bp <= L)) and bh <= H):
                notfit.append(f"{t}:{b} {bl}x{bp}x{bh} > {L}x{P}x{H}")
    chk("T1 : chaque base est connue (Config ou base à créer) avec prix, points et famille", not missing, str(missing))
    chk("T1 : chaque base tient dans l'emprise et la hauteur de son type", not notfit, "; ".join(notfit))
    in_config = sum(1 for t in TYPES.values() for b in t[3] if b not in PENDING)
    print(f"       ({in_config} bases lues dans la Config, {len(PENDING)} en attente : {', '.join(PENDING)})")

    # T2
    t2 = []
    for place, t in REVEIL_CORE.items():
        pad = REVEIL_PADS.get(place)
        if place not in REVEIL_PLACES or pad is None or pad[0] not in TYPES[t][3]:
            t2.append(f"{place}->{pad}")
    chk("T2 : les 7 boutons « Decor » du Réveil posent une base de leur type, à leur place fixe (prix inchangés)",
        not t2 and len(REVEIL_PADS) == 7, str(t2))

    # T3
    all_counts = {m[0]: stage_counts(m) for m in MODELS}
    neg = [(mid, STAGES[i][0], t) for mid, cs in all_counts.items() for i, c in enumerate(cs) for t, n in c.items()
           if n < 0 or t not in TYPES]
    chk("T3 : aucun nombre négatif ni type inconnu", not neg, str(neg))
    same_total = all(len({sum(cs[i].values()) for cs in all_counts.values()}) == 1 for i in range(len(STAGES)))
    same_mon = all(len({cs[i].get("Monument", 0) for cs in all_counts.values()}) == 1 for i in range(len(STAGES)))
    chk("T3 : même nombre d'emplacements et de monuments à chaque étape dans tous les modèles", same_total and same_mon)
    ref = all_counts["Heritage"]
    line = "  ".join(f"{STAGES[i][0]} +{sum(ref[i].values())}" for i in range(len(STAGES)))
    final = sum(sum(c.values()) for c in ref)
    chk(f"T3 : total final >= 150 (vallée entière) : {final}", final >= 150, line)
    print(f"       ajoutés par étape : {line} ; total {final}")
    if VERBOSE:
        for i, (sid, label, _) in enumerate(STAGES):
            cum = cumulative(ref, i)
            print(f"       {sid} {label:<45} cumul {sum(cum.values()):>3} : "
                  + ", ".join(f"{t} {cum.get(t, 0)}" for t in TYPES if cum.get(t, 0)))

    # B1
    b1 = []
    lows = {}
    for mid, cs in all_counts.items():
        for lieu, (stage, kit) in LIEUX.items():
            cum = cumulative(cs, stage)
            need: dict = {}
            for t in kit:
                need[t] = need.get(t, 0) + 1
            # les lieux ouverts à la même étape se partagent les emplacements
            for other, (st2, kit2) in LIEUX.items():
                if other != lieu and st2 <= stage:
                    for t in kit2:
                        need[t] = need.get(t, 0) + 1
            if any(cum.get(t, 0) < n for t, n in need.items()):
                b1.append(f"{mid}/{lieu} manque {[(t, n, cum.get(t, 0)) for t, n in need.items() if cum.get(t, 0) < n]}")
            cheap = [min(TYPES[t][3], key=lambda k: base_info(k)[2] if base_info(k)[0] else 10**9) for t in kit]
            best = [max(TYPES[t][3], key=lambda k: base_info(k)[0]) for t in kit]
            fams = {base_info(k)[1] for k in cheap}
            lo, hi = lieu_beauty(cheap), lieu_beauty(best)
            lows[lieu] = lo
            if lo < 50 or hi < PLACE_CAP or not {"Vegetation", "Furniture", "Lighting"} <= fams:
                b1.append(f"{mid}/{lieu} {lo}/{hi}")
    chk("B1 : chaque lieu a ses 5 emplacements (3 familles) dès son ouverture, dans tous les modèles", not b1,
        "; ".join(b1))
    chk("B1 : bases les moins chères -> Charmant (>= 50) ; meilleures -> plafond 100 (lieux : "
        + ", ".join(f"{k} {v}" for k, v in lows.items()) + ")", not b1)

    # D1 « Décorer pour moi »
    rng = random.Random(98)
    stage = 2
    cum = cumulative(ref, stage)
    slots = []
    lieu_queue = {lieu: list(kit) for lieu, (st, kit) in LIEUX.items() if st <= stage}
    for t in TYPES:
        for k in range(cum.get(t, 0)):
            lieu = None
            for lname, q in lieu_queue.items():
                if t in q:
                    q.remove(t)
                    lieu = lname
                    break
            slots.append({"id": f"{t}_{k + 1}", "type": t, "lieu": lieu, "pin": None, "cur": None, "style": "bois"})
    rarities = ["Common"] * 6 + ["Rare"] * 4 + ["Epic"] * 3 + ["Legendary"] * 2 + ["Mythic", "Divine", "Limited"]
    inventory = []
    for t in ("Bench", "Lamp", "Fir", "Igloo", "Garland", "Snowman"):
        for k in range(rng.randint(1, 5)):
            inventory.append({"id": f"o_{t}_{k}", "type": t, "base": TYPES[t][3][k % len(TYPES[t][3])],
                              "rarity": rng.choice(rarities), "stars": rng.randint(0, 3),
                              "style": rng.choice(["bois", "givre"]), "cat": len(inventory)})
    pinned = next(s for s in slots if s["type"] == "Bench")
    pinned["pin"] = {"id": "o_pin", "type": "Bench", "base": "Bench", "rarity": "Common"}
    # stations d'avant : le noyau du Réveil est déjà posé avec ses bases
    for s in slots:
        if s["pin"] is None and s["id"].endswith("_1"):
            s["cur"] = {"id": f"cur_{s['id']}", "base": TYPES[s["type"]][3][0], "rarity": "Base", "type": s["type"]}
    prices = {b: base_info(b)[2] for t in TYPES.values() for b in t[3]}
    p1, c1, r1 = decorate_for_me(slots, inventory, {}, 10**9, prices)
    print(f"       essai : {len(slots)} emplacements (E2, modèle 1), {len(inventory)} objets de coffre, "
          + ", ".join(f"{r} {sum(1 for o in inventory if o['rarity'] == r)}" for r in RARITY_RANK if r != "Base"))
    p2, c2, _ = decorate_for_me(slots, inventory, {}, 10**9, prices)
    chk("D1 : déterministe (deux appels, même résultat)",
        {k: v["id"] for k, v in p1.items()} == {k: v["id"] for k, v in p2.items()} and c1 == c2)
    order_ok = True
    for t in TYPES:
        ts = [s for s in slots if s["type"] == t and s["pin"] is None]
        ranks = [RARITY_RANK[p1[s["id"]]["rarity"]] for s in ts if s["id"] in p1]
        if ranks != sorted(ranks, reverse=True):
            order_ok = False
    chk("D1 : rareté décroissante sur les emplacements rangés par importance", order_ok)
    chk("D1 : emplacement épinglé intact", p1[pinned["id"]]["id"] == "o_pin")
    placed_ids = [v["id"] for v in p1.values()]
    chk("D1 : aucun objet posé deux fois", len(placed_ids) == len(set(placed_ids)))
    chk("D1 : tous les emplacements remplis quand l'argent suffit (bases pour le reste)", len(p1) == len(slots))
    bought = 0
    reserve0: dict = {}
    for s in slots:
        if s["cur"] is not None:
            reserve0[s["cur"]["base"]] = reserve0.get(s["cur"]["base"], 0) + 1
    need: dict = {}
    for v in p1.values():
        if v["id"] != "o_pin":
            need[v["base"]] = need.get(v["base"], 0) + 1
    expect = sum(max(0, n - reserve0.get(b, 0)) * prices[b] for b, n in need.items())
    for b, n in need.items():
        bought += max(0, n - reserve0.get(b, 0))
    chk(f"D1 : coût = bases achetées seulement ({bought} bases, {c1 / 100:.2f} € au palier 0)", c1 == expect,
        f"coût {c1}, attendu {expect}")
    lieux_ok = True
    for lieu in LIEUX:
        kb = [(s["pin"] or s["cur"])["base"] for s in slots if s["lieu"] == lieu and (s["pin"] or s["cur"])]
        ka = [p1[s["id"]]["base"] for s in slots if s["lieu"] == lieu and s["id"] in p1]
        if kb and palier(lieu_beauty(ka)) < palier(lieu_beauty(kb)):
            lieux_ok = False
    chk("D1 : aucun lieu ne descend sous son palier de beauté", lieux_ok)
    p3, c3, _ = decorate_for_me(slots, inventory, {}, 1_000, prices)
    chk(f"D1 : argent insuffisant (10 €) -> {len(p3)} emplacements remplis, coût {c3 / 100:.2f} € <= 10 €",
        c3 <= 1_000 and len(p3) < len(p1))

    # C1 changement de modèle
    model_slots_a = {t: [f"A_{t}_{i}" for i in range(n)] for t, n in cumulative(ref, 8).items()}
    other = all_counts["FirHamlets"]
    model_slots_b = {t: [f"B_{t}_{i}" for i in range(n)] for t, n in cumulative(other, 8).items()}
    lists = {t: [f"obj_{t}_{i}" for i in range(n + 2)] for t, n in cumulative(ref, 8).items()}
    total_before = sum(len(v) for v in lists.values())
    for _ in range(40):
        t = rng.choice(list(model_slots_a))
        choose(lists, model_slots_a, rng.choice(model_slots_a[t]), rng.choice(lists[t]))
    pa, _ = apply_model(lists, model_slots_a)
    pb, rb = apply_model(lists, model_slots_b)
    pa2, _ = apply_model(lists, model_slots_a)
    total_after = sum(1 for v in lists.values() for o in v if o is not None)
    chk("C1 : A -> B -> A : placement identique au retour", pa == pa2)
    chk(f"C1 : aucun objet perdu ({total_before} avant, {total_after} après ; réserve dans B : "
        f"{sum(len(v) for v in rb.values())})", total_before == total_after
        and len(pb) + sum(len(v) for v in rb.values()) == total_before)

    # Q1, Q2 quartiers de renommée (§9 bis)
    sim_src = open(os.path.join(HERE, "economy_curve_b_sim.py"), encoding="utf-8").read()
    m = re.search(r"^QUARTER_PCT = (\{[^}]*\})", sim_src, re.M)
    sim_pct = ast.literal_eval(m.group(1)) if m else None
    renown = read("EconomyRenown.luau")
    # DEC-143, DEC-144 : chaque quartier porte aussi son niveau d'arche ({ tier = p, archLevel = n, visitorsPct = v }).
    cfg_pct = {int(a): int(b) for a, b in re.findall(
        r"\{ tier = (\d+),(?: archLevel = \d+,)? visitorsPct = (\d+) \}", renown)}
    vals = [QUARTERS[p]["pct"] for p in sorted(QUARTERS)]
    chk(f"Q1 : quartiers aux paliers {sorted(QUARTERS)} ({sum(q['houses'] for q in QUARTERS.values())} maisons), "
        f"visiteurs " + " / ".join(f"+{v} %" for v in vals) + f" (total +{sum(vals)} %) = simulation",
        sorted(QUARTERS) == [6, 7, 8, 9, 10] and all(q["houses"] == 8 for q in QUARTERS.values())
        and all(b > a for a, b in zip(vals, vals[1:])) and all(2 <= v <= 10 for v in vals) and sum(vals) <= 30
        and sim_pct == {p: q["pct"] for p, q in QUARTERS.items()} and cfg_pct == sim_pct,
        f"simulation {sim_pct} ; Config EconomyRenown.Quarters {cfg_pct}")
    per_house = {p: q["pct"] / q["houses"] for p, q in QUARTERS.items()}
    chk("Q2 : quartiers gratuits, sans champ de sauvegarde ; par maison " + ", ".join(
        f"p{p} +{v:.3f} %" for p, v in per_house.items()),
        all(q["price"] == 0 and not q["save"] for q in QUARTERS.values())
        and abs(sum(per_house[p] * QUARTERS[p]["houses"] for p in QUARTERS) - sum(vals)) < 1e-9)

    # F1 points fixes de l'histoire
    known = [(n, sh, pts) for n, sh, pts in STORY_FIXED if pts]
    near = []
    closest = (1e9, "", "")
    for sid in sorted(SPOT_GEOM):
        r = rect_of(sid)
        for n, sh, pts in known:
            d = dist_fixed_rect(sh, pts, r)
            closest = min(closest, (d, sid, n))
            if d < FIXED_MARGIN_M:
                near.append(f"{sid} à {d:.1f} m de « {n} »")
    names = " ".join(n for n, *_ in STORY_FIXED)
    chk(f"F1 : points fixes de l'histoire : {len(STORY_FIXED)} entrées (empreintes, 6 pierres, garage) ; aucun "
        f"emplacement de bâtiment à moins de {FIXED_MARGIN_M:g} m des {len(known)} positions connues "
        f"(le plus proche : {closest[1]} à {closest[0]:.1f} m de « {closest[2]} »)",
        len(STORY_FIXED) == 8 and names.count("Pierre du flocon") == 6 and "Empreintes" in names
        and "garage" in names and len(known) == len(STORY_FIXED) and CAIRN == (0.0, 514.0)
        and len(SPOT_GEOM) == len(EMPLACEMENTS) and not near, "; ".join(near))

    # S1 sauvegarde
    max_per_type = {t: max(cumulative(cs, 8).get(t, 0) for cs in all_counts.values()) for t in TYPES}
    entries = sum(max_per_type.values()) + RESERVE_CAP
    # une entrée = 3 caractères d'un alphabet de 64 (18 bits) : épingle (1 bit) | base (2 bits) | objet (11 bits :
    # rang de l'objet dans la collection, 0 = base sans coffre) ; une chaîne par type, sans séparateur.
    letters = "abcdefghijklmn"
    dk = {}
    left = entries
    for i, t in enumerate(TYPES):
        n = max_per_type[t] + (RESERVE_CAP if i == 0 else 0)
        dk[letters[i]] = "_" * (3 * n)
        left -= n
    payload = json.dumps({"md": 255, "mu": 1023, "dk": dk}, separators=(",", ":"))
    added = len(payload) - 2 + 1  # sans les accolades, avec la virgule devant
    v21 = max(added, MEASURED_V21_WORST)
    total = CURRENT_WORST + v21
    chk(f"S1 : pire cas {entries} entrées de décor = +{added} octets estimés, {MEASURED_V21_WORST} mesurés en Studio "
        f"(on garde {v21}) ; {CURRENT_WORST} + {v21} = {total} <= {BUDGET}", total <= BUDGET and left == 0)
    limits_src = open(os.path.join(ROOT, "src", "shared", "Config", "Limits.luau"), encoding="utf-8").read()
    m_dia = re.search(r"\n\tSchemaMaxDiamonds = (\d+)", limits_src)
    dia = int(m_dia.group(1)) if m_dia else None
    chk(f"S1 : budget total avec SchemaMaxDiamonds = {dia} (Config/Limits) : pire cas calculé "
        f"{MEASURED_TOTAL_WORST_64_DIAMONDS} <= {BUDGET} (marge {BUDGET - MEASURED_TOTAL_WORST_64_DIAMONDS} octets)",
        dia == SCHEMA_MAX_DIAMONDS and MEASURED_TOTAL_WORST_64_DIAMONDS <= BUDGET)
    dk_bytes = len(json.dumps({"dk": dk}, separators=(",", ":"))) - 2
    print("       pire cas par type : " + ", ".join(f"{t} {n}" for t, n in max_per_type.items())
          + f" ; champ dk {dk_bytes} octets")
    print(f"       (marge {BUDGET - total} octets, sans compter les entrées de décor retirées de la liste des "
          "bâtiments et les apparences appliquées, qui libèrent de la place)")

    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"ÉCHECS : {results.count(False)} sur {len(results)}")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
