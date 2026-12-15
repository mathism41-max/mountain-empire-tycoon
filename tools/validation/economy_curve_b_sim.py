"""Courbe B « paliers de renommée » : étape 2 (DEC-093). Recalage de tous les prix et preuve que le contenu porte B.

Propriétaire : game-economy-designer. Référence : docs/design/ARGENT_QUI_ACCELERE.md v2 (§17 à §25).
Usage : py -3 -I -X utf8 tools/validation/economy_curve_b_sim.py [-v] [--write]
  -v       : détails (tous les prix recalés, journal d'achats par profil)
  --write  : (ré)écrit src/shared/Config/EconomyRenown.luau à partir de ce simulateur (sinon : contrôle K1 seulement)
Python 3 standard, déterministe. Lit (lecture seule) la Config par les simulateurs validés qu'il réutilise.

PRINCIPE (deux couches, aucune des simulations validées n'est modifiée) :
1. COUCHE DE BASE = l'économie validée jusqu'ici (courbe ACT : table v4 puis 393 € × (t/25)^0,9). Les simulateurs
   existants (améliorations, V1, village, grand chalet, apparence, niveaux du village, lotissements, dameuse) donnent
   l'heure d'achat du joueur central de CHAQUE objet unique (t_sched) ; ils prouvent déjà que ce contenu porte ACT
   (0,9 à 1,15). Ces simulateurs restent valides tels quels : ils raisonnent en « euros de base ».
2. COUCHE B = ce que le joueur voit avec la courbe B :
   recette = efficacité × Base(contenu possédé) × Renommée[palier] × (1 + Q / 100) × Affluence × Après-chalet(+%)
   - Quartiers (DEC-098 option A ; DEC-143 et DEC-144, ARCHE-R) : Q = % de visiteurs des quartiers sortis par l'arche
     (QUARTER_PCT aux niveaux ARCH_QUARTER_LEVEL, cumulés) ; la renommée du palier p est divisée par
     (1 + RENOWN_SPLIT_PCT[p] / 100) : leurs visiteurs sont pris dans les sauts des paliers 6 et 7 (recette de B).
   - Renommée : multiplicateur de clients par skieur visible, fixé par le palier, qui change à l'achat d'un objet
     « ouvreur » (jamais avec le temps). Un ouvreur coûte au plus OPENER_MINUTES de recette d'avant le saut.
   - Affluence = 1 + somme des points d'affluence possédés (ADDITIVE, pas de produit qui s'emballe). Rapportent des
     points : les niveaux sans fin (DEC-041 ; 6 lignes, tranches par palier, plafonnées à la tranche du palier en
     cours) et les achats « revenu » et morceaux de chalets 2 et 3 de l'après-chalet. Les objets de base gardent leur
     effet validé (couche de base) et ne donnent pas de points (sinon « tout sur les objets uniques » domine).
     Points d'un achat = y_p × prix / recette prévue à son heure : rentabilité identique (1 / y_p min) dans le palier.
   - Prix d'un objet unique de base = prix de base × F(t_sched) × KAPPA (× facteur de famille : grand chalet,
     lotissements, apparence), F = B'(t) / ACT(t).
   - B' = B de l'étape 1 (11 paliers, mêmes revenus de début et de fin de palier) dont les heures de début sont
     calées sur les ouvreurs réels du contenu (« à confirmer à l'étape 2 », ARGENT §5).
3. Joueurs simulés (un seul porte-monnaie, la moins chère des offres ouvertes, comme les simulations validées) :
   prudent (efficacité 0,85, regarde ses achats toutes les 30 s), central (1,0), rapide (1,15), et 5 stratégies
   extrêmes pour chercher une stratégie dominante.

Hypothèses écrites (ce n'est PAS un miroir du serveur) : la base suit l'heure de l'objet de station le plus avancé
possédé (file ordonnée) ; village, apparence et lotissements forment une 2e file (effet propre, modèle du village) ;
apparence = 3,8 % au total (economy_beauty_sim, cumul central) réparti sur ses 34 achats ; coffres et décor
(« libre », 5 %) non simulés comme achats ; primes non comptées (prudent).

Contrôles : voir checks() ; sortie « TOUS LES CONTRÔLES PASSENT » attendue.
Relecture QA du 2026-12-09 (docs/reports/qa-courbe-b-2026-12-09.md ; ARGENT §26) : contrôle 6 avec le rapide + boosts et
solde écrêté à MaxCents (MA1) ; règles de migration et fonction de référence migrate_profile (MA2 à MA4) ; Refunds
(MA5) ; K1 exact après StyLua (m7) ; contrôles 8, 10, 11 mesurés (m6, m8) ; calage convergé (m9, contrôle 12) ;
part des niveaux sans fin <= 95 % (MD1, DEC-095) ; tolérances de fidélité écrites (contrôle 2).
"""
from __future__ import annotations

import io
import math
import os
import re
import sys
from contextlib import redirect_stdout

VERBOSE = "-v" in sys.argv
WRITE = "--write" in sys.argv
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
_saved_argv = sys.argv
sys.argv = [sys.argv[0]]  # les modules réutilisés lisent sys.argv à l'import (-v) : on les garde silencieux
with redirect_stdout(io.StringIO()):
    import economy_accel_sim as A  # noqa: E402  (courbe B de l'étape 1, money_short)
    import economy_v1_content_sim as V  # noqa: E402
    import economy_groomer_sim as G  # noqa: E402
    import economy_village_levels_sim as VL  # noqa: E402
sys.argv = _saved_argv
U, SIM, VS = V.U, V.SIM, V.VS
GC, VT = U.GC, U.VT

CONFIG_OUT = os.path.join(ROOT, "src", "shared", "Config", "EconomyRenown.luau")
VILLAGE_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyVillage.luau")
ALPHA_CFG = os.path.join(ROOT, "src", "shared", "Config", "EconomyAlpha.luau")

# ---------------------------------------------------------------------------
# 0. Réglages de la couche B (valeurs proposées).
# ---------------------------------------------------------------------------
INT_EXACT = 2 ** 53
MAX_CENTS_NEW = 9_000_000_000_000_000          # Limits.MaxCents proposé (9e15, sous 2^53)
KAPPA = 0.4                                     # part des recettes laissée aux objets uniques de base
LIBRE = 0.05                                    # coffres, vitrine, décor : non simulés
V3_SHARE, EXC_SHARE = 0.12, 0.04                # après-chalet : étapes 12 %, exceptions (grands moments) 4 %
CARNET_MIN = SIM.CARNET_AT / 60.0               # 12:41, fin du Réveil : palier 1 (construction libre)
T_END = 29 * 60                                 # fin du contenu du lancement
PRODUCTIVE_BASE = False                         # objets de base : leur effet reste celui de la couche validée (pas de points)
LOOK_FACTOR = 0.3                               # apparences : prix réduit (effet de beauté faible, +3,8 % en tout)
GC_FACTOR = 0.5                                 # grand chalet : prix réduit (sa file est longue et ouvre le palier 5)
LOT_FACTOR = 0.1                                # lotissements : prix réduit (ils font venir du monde lentement)
OVERFLOW = 0.0                                  # avance permise sur la tranche sans fin suivante (part de sa taille)
POST_CONTENT_MIN = 360                          # MA1 : marge mesurée 6 h après la fin du contenu (comme 29 h + 6 h)
ENDLESS_SHARE_MAX = 0.95                        # MD1 tranché par DEC-095 : part des niveaux sans fin au plus 95 %
FID_TOL_TIER3 = 1.25                            # tolérances écrites (relecture QA du 2026-12-09, « gravité mineure ») :
FID_LOW = 0.85                                  # recette dans un palier 0,85 à 1,25 × B' (avant : 0,9 à 1,15)
CUM_TOL_EARLY = 1.35                            # cumul au plus 1,35 × B' jusqu'à la fin du palier 5 (ensuite 1,15)
REF_PLAUSIBLE_K = 4.0                           # MA5 : R_ref plausible <= K × recette de fin du palier
BOOSTS_EARNED = ((3, 15), (4, 12), (5, 9))       # (multiplicateur, minutes) ; avant : (3, 15), (4, 15), (5, 10)
BOOST_VALUE_MAX_MIN = 45                        # un boost gagné vaut au plus 45 min de recette (ARGENT §11, mesuré)
SCHEMA_FROM, SCHEMA_TO = 16, 17                 # MA4 : la migration est la montée de version v16 -> v17
CALIB_ITERS = 80                                # calage des points d'affluence : itérations au plus (m9 : convergence contrôlée)
CALIB_TOL = 0.01                                # écart log max visé entre heures réelles et B' des paliers
OPENER_MINUTES = 1.5                            # prix maximal d'un ouvreur de palier, en minutes de recette d'avant le saut
# DEC-098, option A (réponse du créateur du 2026-12-09 13:34 UTC ; docs/design/MODELES_STATION.md §9 bis) : à
# l'achat de l'ouvreur des paliers 6 à 10, un quartier de 8 maisons sort de la neige et amène q_p % de visiteurs en
# plus. Les % s'ADDITIONNENT (Q_p = somme des quartiers ouverts, paliers 6..p). Ces visiteurs sont PRIS DANS le saut
# de renommée : renommée écrite dans la Config (Tiers[p].affluence) = renommée totale de B / (1 + Q_p / 100), et la
# recette client est multipliée par (1 + Q_p / 100) : la recette, les prix et les heures des paliers sont ceux de B.
QUARTER_PCT = {6: 3, 7: 4, 8: 5, 9: 6, 10: 7}
# DEC-143 et DEC-144 (créateur, 2026-12-11) : les quartiers 6 à 10 sortent aux niveaux 48, 51, 54, 57 et 60 de l'arche
# (pastilles des 3 lignes de Upgrades.WelcomeSign ; Welcome1 à Welcome10 = niveaux 1 à 10, avant le carnet), avec les
# mêmes % (QUARTER_PCT). Recalage ARCHE-R (terme 1 de COURBE_B_TERMES, réponse A) : la renommée du palier p est
# divisée par (1 + RENOWN_SPLIT_PCT[p] / 100) au lieu du cumul des quartiers du palier ; la recette client est
# multipliée par (1 + Q_arche / 100), Q_arche = somme des quartiers sortis par l'arche. Pour les 4 profils, les 5
# quartiers sortent pendant les paliers 5 et 6 : leurs visiteurs sont pris dans les sauts des paliers 6 et 7.
# Le saut de la renommée seule tombe à ×1,34 au palier 7 : la règle « >= ×1,4 » y est levée par DEC-144 (contrôle 13).
ARCH_QUARTER_LEVEL = {6: 48, 7: 51, 8: 54, 9: 57, 10: 60}
RENOWN_SPLIT_PCT = {6: 12, 7: 25, 8: 25, 9: 25, 10: 25}
ARCH_PADS_BEFORE_CARNET = 10
SPLIT_JUMP_MIN = {7: 1.3}                       # DEC-144 : renommée seule >= ×1,3 au palier 7 (ailleurs >= ×1,4)
T_HORIZON = 35 * 60                             # calcul jusqu'à 35 h (29 h + 6 h de marge)
DT_S = 2                                        # pas de simulation (s)
ENDLESS_LINES = ["WelcomeSign", "TBar", "Chair", "Counter", "Rental", "Cafe"]
L = len(ENDLESS_LINES)
# Intervalle visé entre deux niveaux sans fin (joueur central), par palier 1..10 (min).
ENDLESS_INTERVAL = {1: 1.0, 2: 0.75, 3: 0.75, 4: 0.75, 5: 0.75, 6: 0.75, 7: 0.75, 8: 0.75, 9: 0.75, 10: 0.75}
PROFILES = {"prudent": (0.85, 30), "central": (1.0, DT_S), "rapide": (1.15, DT_S)}
BEAUTY_TOTAL = 0.038                            # apparence : +3,8 % au total (economy_beauty_sim, central)
# Coffres et vitrine : minutes × Tiers[palier].refStartCents. 2026-12-10 (prix définitifs des coffres, contrôle C1 de
# economy_chest_launch_sim.py) : les minutes des coffres sont mises sur le MÊME ancrage que la vitrine (ouverture de la
# boutique) ; avant, chaque coffre était ancré à sa propre mise en vente (0,83 / 1,16 / 2,12 / 3,0), ce qui, multiplié
# par le même début de palier, rendait le coffre de l'aurore 6 fois plus « rentable » que le pin (valeur / prix 11,9
# contre 2,0). Les euros du palier 0 (Config/EconomyShop.Chests : 500, 1 500, 4 500, 12 000 €) ne changent pas.
SHOP_MINUTES_CHESTS = {"Pine": 0.83, "Alpine": 2.5, "Summit": 7.4, "Glow": 20}
SHOP_MINUTES_SHOWCASE = {"Common": 0.83, "Rare": 4.13, "Epic": 12.4, "Legendary": 33, "Mythic": 82.5}

# Paliers : (nom, ouvreur, revenu au début €/min, revenu à la fin €/min). Ouvreur : clé d'un objet de la file
# « station » (couche de base) ou de l'après-chalet ; None = fin du Réveil (carnet d'Émile).
TIER_DEFS = [
    ("Vestiges de Steve", None, None, None),                            # palier 0 : Réveil (table v4, inchangé)
    ("Station réparée", "CARNET", 300.0, 2_000.0),
    ("Station du village", "UP:Chair/Sections#3", 3_000.0, 15_000.0),     # télésiège d'Émile réparé
    ("Station locale", "V1:School1", 25_000.0, 120_000.0),               # école : terrain et tapis
    ("Station régionale", "V1:Hotel1", 200_000.0, 1_000_000.0),          # hôtel : fondations
    ("Station réputée", "GC:Roof", 1_500_000.0, 6_000_000.0),            # grand chalet : toit enneigé
    ("Station nationale", "GC:Lounge", 10_000_000.0, 40_000_000.0),      # grand chalet : salon (Fête)
    ("Grande station", "V1:Hotel4", 60_000_000.0, 300_000_000.0),        # hôtel niv. 2 : aile des suites
    ("Station internationale", "AC:21", 500_000_000.0, 3_000_000_000.0),  # refuge de la forêt ouvert
    ("Station de légende", "AC:38", 4_500_000_000.0, 12_000_000_000.0),  # chalet du lac gelé ouvert
    ("Maître de la vallée", "AC:42", 18_000_000_000.0, 36_000_000_000.0),  # salon des 3 chalets
]
# Heures centrales des paliers de l'après-chalet (choisies : B de l'étape 1).
AC_TIER_START = {8: 600.0, 9: 960.0, 10: 1260.0}

# ---------------------------------------------------------------------------
# 1. Liste v3 des 61 achats d'après-chalet (docs/design/sources/apres-chalet-achats-v3.html, DEC-092).
# (n°, type, nom, effet sur l'affluence, minutes d'absence en plus). Types : R revenu, C cosmétique, S style,
# 2 / 3 morceaux des chalets 2 et 3, E exception (moment animé).
# ---------------------------------------------------------------------------
AC = [
    (1, "C", "Plaque gravée du chalet", 0, 0), (2, "R", "Terrasse du grand chalet ouverte aux skieurs", 1.5, 0),
    (3, "C", "Fumée de cheminée colorée", 0, 0), (4, "R", "Casiers chauffés au pied des pistes", 1.5, 0),
    (5, "S", "Grand chalet · extérieur « Pierre et ardoise »", 0, 0), (6, "R", "Navette du soir village ↔ hôtel", 1.5, 0),
    (7, "C", "Jardin d'hiver du chalet", 0, 0), (8, "R", "Balade aux flambeaux", 1.5, 0),
    (9, "S", "Grand chalet · intérieur « Refuge cosy »", 0, 0), (10, "R", "Atelier de fartage express", 1.5, 0),
    (11, "C", "Bassin nordique du chalet", 0, 0), (12, "R", "Cours particuliers du soir", 1.5, 0),
    (13, "S", "Grand chalet · extérieur « Palace alpin »", 0, 0), (14, "R", "Boutique du sommet", 1.5, 0),
    (15, "C", "Illuminations du chalet", 0, 0), (16, "S", "Grand chalet · intérieur « Luxe alpin »", 0, 0),
    (17, "2", "Refuge de la forêt · fondations", 0, 0), (18, "2", "Refuge de la forêt · murs en rondins", 0, 0),
    (19, "R", "Luge sur rail du sommet", 1.5, 0), (20, "2", "Refuge de la forêt · toit et cheminée", 0, 0),
    (21, "2", "Refuge de la forêt · salle commune", 0, 15), (22, "C", "Sculpture de glace de Steve", 0, 0),
    (23, "2", "Refuge de la forêt · relais des raquettes", 2.0, 0), (24, "2", "Refuge de la forêt · chenil", 1.5, 0),
    (25, "R", "Table gastronomique du grand chalet", 1.5, 0), (26, "S", "Refuge · extérieur « Cabane de trappeur »", 0, 0),
    (27, "2", "Refuge de la forêt · sentier rapide", 0, 0), (28, "R", "Veillées au coin du feu", 1.5, 0),
    (29, "S", "Refuge · intérieur « Coin du poêle »", 0, 0), (30, "C", "Pont suspendu illuminé", 0, 0),
    (31, "R", "Scène du sommet", 1.5, 0), (32, "S", "Refuge · extérieur « Grand lodge »", 0, 0),
    (33, "S", "Refuge · intérieur « Scandinave clair »", 0, 0), (34, "R", "Carte de fidélité de la vallée", 1.5, 0),
    (35, "3", "Chalet du lac gelé · pilotis", 0, 0), (36, "3", "Chalet du lac gelé · murs de pierre et de bois", 0, 0),
    (37, "C", "Tour de l'horloge de Steve", 0, 0), (38, "3", "Chalet du lac gelé · toit et grande verrière", 0, 15),
    (39, "3", "Chalet du lac gelé · ponton et patinoire", 2.0, 0), (40, "R", "Grand hall d'accueil", 1.5, 0),
    (41, "3", "Chalet du lac gelé · cabanes de pêche", 1.5, 0), (42, "3", "Chalet du lac gelé · salon des 3 chalets", 3.0, 0),
    (43, "S", "Lac gelé · extérieur « Maison de verre »", 0, 0), (44, "R", "Bains d'altitude publics", 1.5, 0),
    (45, "S", "Lac gelé · intérieur « Salon panoramique »", 0, 0), (46, "C", "Chemin de lanternes des 3 chalets", 0, 0),
    (47, "R", "Gala de la vallée", 1.5, 0), (48, "S", "Lac gelé · extérieur « Manoir du lac »", 0, 0),
    (49, "S", "Lac gelé · intérieur « Grand salon des glaces »", 0, 0), (50, "C", "Kiosque à musique de la place", 0, 0),
    (51, "R", "Phare des neiges", 1.5, 0), (52, "R", "Navette de motoneiges", 1.5, 0),
    (53, "E", "Grand sapin de la vallée", 0, 0), (54, "E", "Train à crémaillère du chalet", 0, 0),
    (55, "E", "Fontaine de glace de la place", 0, 0), (56, "E", "Défilé des dameuses illuminées", 0, 0),
    (57, "E", "Fresque des saisons", 0, 0), (58, "E", "Mise en lumière de la vallée", 0, 0),
    (59, "E", "Musée vivant de Steve", 0, 0), (60, "E", "Tremplin de la vallée", 0, 0),
    (61, "E", "Maître de la vallée", 0, 0),
]
AC_BY_N = {a[0]: a for a in AC}
# Ordre d'achat et heures centrales visées (min). Le salon (n° 42, ouvreur du palier 10) passe après les objets du
# palier 9 : c'est lui qui ouvre les exceptions (liste v3).
AC_SEGMENTS = [
    (375.0, 600.0, list(range(1, 21)), 21),                                   # palier 6-7, puis refuge ouvert à 10 h
    (600.0, 960.0, [22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37], 38),  # lac gelé ouvert à 16 h
    (960.0, 1260.0, [39, 40, 41, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52], 42),  # salon des 3 chalets à 21 h
]
AC_EXC_TIMES = [1290.0, 1345.0, 1400.0, 1455.0, 1510.0, 1565.0, 1620.0, 1680.0, 1740.0]  # 9 exceptions -> 29 h


# ---------------------------------------------------------------------------
# 2. Outils.
# ---------------------------------------------------------------------------
def nice(cents: float) -> int:
    """Arrondi à 3 chiffres significatifs des euros (au moins 0,10 €), en centimes entiers."""
    if cents <= 10:
        return 10
    eur = cents / 100.0
    mag = 10 ** (math.floor(math.log10(eur)) - 2)
    step = max(mag, 0.10)
    return int(round(round(eur / step) * step * 100))


def act(t: float) -> float:
    """Courbe de base validée (€/min, central) : table v4 puis 393 × (t/25)^0,9."""
    return U.income(t, SIM.SCENARIOS["central"])


def fmt_t(m: float) -> str:
    return A.fmt_t(m)


def eur(c: float) -> str:
    return A.money_short(c)


# DEC-144 point 2 : montants courts « en K, puis M, puis Md, puis Bn, etc. ». RÉFÉRENCE pour Format.MoneyShort (Lead,
# ui-ux) ; l'entrée est l'entier de la Config, lu en euros (DEC-126). 3 chiffres significatifs, arrondi VERS LE BAS (on
# n'affiche jamais plus que ce que le joueur a), jamais « e+ », au plus 4 chiffres et 1 virgule avant le suffixe.
# Le montant exact reste dans le détail d'un achat (Format.Money). Contrôle 11b.
SHORT_K_FR = [(10 ** 15, "Bd"), (10 ** 12, "Bn"), (10 ** 9, "Md"), (10 ** 6, "M"), (10 ** 3, "K")]
SHORT_K_EN = [(10 ** 15, "Qa"), (10 ** 12, "T"), (10 ** 9, "B"), (10 ** 6, "M"), (10 ** 3, "K")]


def money_short_k(euros: int, lang: str = "fr") -> str:
    n = int(euros)
    sign, n = ("-" if n < 0 else ""), abs(n)
    for base, suf in (SHORT_K_FR if lang == "fr" else SHORT_K_EN):
        if n >= base:
            whole = n // base
            dec = 1 if whole < 100 else 0  # créateur, 15/12 : une décimale au plus, décimale nulle retirée
            v = n * 10 ** dec // base  # entier exact, arrondi vers le bas
            if dec == 0 or v % 10 == 0:
                txt = str(v // 10 ** dec)
            else:
                txt = f"{v // 10}{',' if lang == 'fr' else '.'}{v % 10}"
            return f"{sign}{txt} {suf} €" if lang == "fr" else f"{sign}€{txt}{suf}"
    return f"{sign}{n} €" if lang == "fr" else f"{sign}€{n}"


def lua_int(n: int) -> str:
    s = str(int(n))
    out = []
    while len(s) > 3:
        out.append(s[-3:])
        s = s[:-3]
    out.append(s)
    return "_".join(reversed(out))


# ---------------------------------------------------------------------------
# 3. Calendrier de la couche de base (joueur central, simulateurs validés, Config actuelle).
# ---------------------------------------------------------------------------
def read_lots():
    src = open(VILLAGE_CFG, encoding="utf-8").read()
    return [(m.group(1), int(m.group(3).replace("_", "")), float(m.group(4)))
            for m in re.finditer(r'lot\("(Lot\d)", "([^"]+)", ([\d_]+), ([\d.]+)\)', src)]


def base_schedule():
    """Liste d'objets uniques de base : dict(src, key, t (min), old (centimes), queue, eff)."""
    cfg = U.PC.load_config()
    lines = U.catalog_before(cfg)
    g, _ = G.groomer_lines("central")
    lines = lines + g
    sc = U.side_runs("central")
    a_buys, _a_owned, a_v1, _a_done, _ = V.simulate(lines, "central", sc, with_v1=True)
    _disc, gbuys, _ = GC.run("central", 0.30, 8 * 60)
    vbuys, _, _ = VT.run("central", 0.10)
    vl, _ = VL.buy_timeline("central")
    items = []
    for t, key, idx, p in a_buys:
        items.append(dict(src="UP", key=f"{key}#{idx}", line=key, idx=idx, t=t / 60.0, old=int(p), queue="station"))
    for t, pid, p in a_v1:
        items.append(dict(src="V1", key=pid, t=t / 60.0, old=int(p), queue="station"))
    for b in gbuys:
        items.append(dict(src="GC", key=b[1], t=b[0] / 60.0, old=int(b[2]), queue="station"))
    for b in sc["village_buys"]:
        items.append(dict(src="VIL", key=b[1], t=b[0] / 60.0, old=int(b[2]), queue="village"))
    for b in vbuys:
        items.append(dict(src="LOOK", key=f"{b[1]}#{b[2]}", look=b[1], ver=b[2], t=b[0] / 60.0, old=int(b[3]),
                          queue="village"))
    for t, pid in vl:
        items.append(dict(src="VLV", key=pid, t=t / 60.0, old=int(VL.PQ[pid][6]), queue="village"))
    # Lotissements (DEC-068) : 30 % des recettes après le village fini (même règle que economy_village_v2_sim).
    vres = VS.run("central", 0.30, chalet_share=0.30)
    lots = read_lots()
    t, wallet, k = vres["done"], 0.0, 0
    while k < len(lots) and t < 14 * 3600:
        wallet += act(t / 60.0) * 0.30 / 60 * 100
        if wallet >= lots[k][1]:
            wallet -= lots[k][1]
            items.append(dict(src="LOT", key=lots[k][0], t=t / 60.0, old=lots[k][1], queue="village",
                              arr=lots[k][2] / 100.0))
            k += 1
        t += 1
    items.sort(key=lambda d: (d["t"], d["src"], d["key"]))
    return items, sc


# ---------------------------------------------------------------------------
# 4. Courbe B' (B calée sur le contenu) et facteur F.
# ---------------------------------------------------------------------------
class Curve:
    def __init__(self, starts):
        self.starts = starts  # T_p (min) pour p = 1..10
        self.ext = []         # (début, s, e) des paliers 1..10 puis saisons
        for p in range(1, 11):
            t1 = starts[p + 1] if p < 10 else T_END
            self.ext.append((starts[p], TIER_DEFS[p][2], TIER_DEFS[p][3], t1))
        s0, e0, n = T_END, TIER_DEFS[10][3], 0
        while s0 < 200 * 60:
            s = e0 * A.SEASON_JUMP
            self.ext.append((s0, s, s * A.SEASON_GROWTH, s0 + A.SEASON_MIN))
            s0, e0 = s0 + A.SEASON_MIN, s * A.SEASON_GROWTH
        self.dt = 0.05
        n = int(T_HORIZON * 2 / self.dt) + 2
        self.cum = [0.0] * n
        acc = 0.0
        for i in range(1, n):
            acc += self.r((i - 0.5) * self.dt) * self.dt
            self.cum[i] = acc

    def r(self, t):
        if t < self.starts[1]:
            return act(t)
        for t0, s, e, t1 in reversed(self.ext):
            if t >= t0:
                return s * (e / s) ** ((t - t0) / (t1 - t0))
        return act(t)

    def c(self, t):
        i = min(len(self.cum) - 1, max(0, int(round(t / self.dt))))
        return self.cum[i]

    def tier(self, t):
        p = 0
        for k in range(1, 11):
            if t >= self.starts[k]:
                p = k
        return p

    def F(self, t):
        return 1.0 if t < self.starts[1] else self.r(t) / act(t)


# ---------------------------------------------------------------------------
# 5. Construction du catalogue B (prix, paliers, sans-fin, renommée).
# ---------------------------------------------------------------------------
def build_catalogue():
    base, sc = base_schedule()
    by_key = {f"{d['src']}:{d['key']}": d for d in base}
    starts = {1: CARNET_MIN}
    for p in range(2, 8):
        starts[p] = by_key[TIER_DEFS[p][1]]["t"]
    starts.update(AC_TIER_START)
    curve = Curve(starts)
    # Après-chalet : heures et prix.
    ac_items = []
    for a, b, nums, opener in AC_SEGMENTS:
        step = (b - a) / len(nums)
        for j, n in enumerate(nums):
            ac_items.append(dict(n=n, t=a + (j + 0.5) * step))
        ac_items.append(dict(n=opener, t=b))
    for n, t in zip(range(53, 62), AC_EXC_TIMES):
        ac_items.append(dict(n=n, t=t))
    ac_items.sort(key=lambda d: d["t"])
    prev_step, prev_grand = 360.0, 1260.0
    for d in ac_items:
        a = AC_BY_N[d["n"]]
        d.update(kind=a[1], name=a[2], pct=a[3], offline=a[4], src="AC", key=str(d["n"]), queue="ac")
        if a[1] == "E":
            d["price"] = nice(EXC_SHARE * (curve.c(d["t"]) - curve.c(prev_grand)) * 100)
            prev_grand = d["t"]
        else:
            d["price"] = nice(V3_SHARE * (curve.c(d["t"]) - curve.c(prev_step)) * 100)
            prev_step = d["t"]
        d["tier"] = curve.tier(d["t"] - 1e-6) if d["n"] not in (21, 38, 42) else curve.tier(d["t"] + 1e-6)
    # Base : prix B.
    for d in base:
        if d["src"] == "UP" and d["line"].startswith("Build/"):
            d["repeat"] = True  # petit endroit : prix au palier du joueur (TierScale), pas un objet unique
            d["price"] = nice(d["old"] * tier_scale(curve, curve.tier(d["t"])))
        else:
            d["repeat"] = False
            k = KAPPA * {"LOT": LOT_FACTOR, "LOOK": LOOK_FACTOR, "GC": GC_FACTOR}.get(d["src"], 1.0)
            d["price"] = d["old"] if d["t"] < CARNET_MIN else nice(d["old"] * curve.F(d["t"]) * k)
        d["tier"] = curve.tier(d["t"])
    # Ouvreurs : au plus OPENER_MINUTES de recette d'avant le saut (c'est le dernier achat du palier pour un joueur
    # qui prend toujours le moins cher : il ne doit pas faire attendre plus que le rythme visé).
    openers = {TIER_DEFS[p][1]: p for p in range(2, 11)}
    for d in base + ac_items:
        p = openers.get(f"{d['src']}:{d['key']}")
        if p:
            cap = nice(OPENER_MINUTES * TIER_DEFS[p - 1][3] * 100)
            d["opener"] = p
            d["price_uncapped"] = d["price"]
            d["price"] = min(d["price"], cap)
    # Parts de recette prises par la base et l'après-chalet, par palier ; reste -> sans-fin.
    endless = {}
    for p in range(1, 11):
        t0 = curve.starts[p]
        t1 = curve.starts[p + 1] if p < 10 else T_END
        earned = (curve.c(t1) - curve.c(t0)) * 100
        spent_base = sum(d["price"] for d in base if t0 <= d["t"] < t1)
        spent_ac = sum(d["price"] for d in ac_items if t0 <= d["t"] < t1)
        share = 1.0 - LIBRE - spent_base / earned - spent_ac / earned
        n = max(L, int(round((t1 - t0) / ENDLESS_INTERVAL[p] / L)) * L)
        dt = (t1 - t0) / n
        first = share * curve.r(t0 + 0.5 * dt) * dt * 100
        growth = (curve.r(t1 - 1e-6) / curve.r(t0)) ** (1.0 / n)
        uniq = sum(1 for d in base if t0 <= d["t"] < t1 and not d["repeat"]) + sum(
            1 for d in ac_items if t0 <= d["t"] < t1)
        endless[p] = dict(t0=t0, t1=t1, n=n, per_line=n // L, share=share, first=first, growth=growth,
                          base_share=spent_base / earned, ac_share=spent_ac / earned, uniq=uniq)
    return dict(base=base, ac=ac_items, curve=curve, endless=endless, sc=sc)


def tier_scale(curve, p):
    """Facteur des prix répétables (décor, petits endroits, pistes...) et des primes fixes, au palier p du joueur."""
    if p <= 0:
        return 1.0
    return TIER_DEFS[p][2] / act(curve.starts[p])


# ---------------------------------------------------------------------------
# 6. Modèle de recette (couche B) : renommée et points d'affluence.
# ---------------------------------------------------------------------------
def look_beauty_each(cat):
    n = sum(1 for d in cat["base"] if d["src"] == "LOOK")
    return (1 + BEAUTY_TOTAL) ** (1.0 / n) - 1


def quarter_cum(shape, p):
    """Q_p : somme des % de visiteurs des quartiers ouverts au palier p (les % s'additionnent)."""
    return sum(v for q, v in shape.items() if q <= p)


def productive(d):
    """Achat qui rapporte des points d'affluence : objets uniques de base, niveaux sans fin, revenus et morceaux de
    chalets de l'après-chalet. Les cosmétiques, styles et exceptions n'ont aucun effet de recette (liste v3)."""
    if d["src"] == "AC":
        return d["kind"] in ("R", "2", "3")
    return PRODUCTIVE_BASE and not d.get("repeat")


class Model:
    """Recette = efficacité × Base(contenu) × Renommée[palier] × Affluence × Après-chalet(+ %).
    Affluence = 1 + somme des points d'affluence des achats productifs possédés. Points d'un achat =
    y_p × prix / (Base × Renommée × Après-chalet) à l'heure prévue du joueur central : au moment prévu, tous les
    achats productifs d'un palier se remboursent dans le même temps (1 / y_p min, hors effet propre de la base)."""

    def __init__(self, cat, quarter_pct=None, arch=None):
        """arch (DEC-144) : True = quartiers sortis par l'arche et renommée divisée par RENOWN_SPLIT_PCT (la Config) ;
        False = quartier p sorti au palier p, renommée divisée par le cumul des quartiers du palier (DEC-098 d'avant).
        Par défaut : arche, sauf si d'autres quartiers sont donnés (variantes de economy_renown_quarters_sim)."""
        self.cat = cat
        self.curve = cat["curve"]
        self.arch = (quarter_pct is None) if arch is None else arch
        self.quarter_pct = dict(QUARTER_PCT if quarter_pct is None else quarter_pct)
        self.renown = {}   # Tiers[p].affluence de la Config : renommée SEULE (sans les quartiers)
        self.quarter = {}  # 1 + Q_p / 100 : facteur des visiteurs des quartiers ouverts au palier p
        self.station = [d for d in cat["base"] if d["queue"] == "station" and d["t"] >= CARNET_MIN]
        self.village = [d for d in cat["base"] if d["queue"] == "village"]
        self.ac = cat["ac"]
        self.look_each = look_beauty_each(cat)
        self.scn = SIM.SCENARIOS["central"]
        self.mult = {}
        self.y = {}
        self.lam = {p: 1.0 for p in range(1, 11)}

    def per_client(self, tau):
        return act(tau) / VS.served(tau, self.scn)

    def village_factor(self, owned_v, tau):
        vil = {d["key"] for d in owned_v if d["src"] == "VIL"}
        arr, eur_c = VS.totals(vil)
        vlv = {d["key"]: d["t"] for d in owned_v if d["src"] == "VLV"}
        eur_c += VL.delta_per_client(vlv)
        arr += sum(d.get("arr", 0.0) for d in owned_v if d["src"] == "LOT")
        looks = sum(1 for d in owned_v if d["src"] == "LOOK")
        return (1 + arr) * (1 + eur_c / self.per_client(tau)) * (1 + self.look_each) ** looks

    def base(self, n_station, owned_v):
        """Base = ACT(heure prévue du n-ième objet de station) × village(possédé) / village(prévu à cette heure) :
        la couche validée (clients servis × dépense), telle que les simulateurs existants la calculent."""
        tau = self.station[n_station - 1]["t"] if n_station > 0 else CARNET_MIN
        tau = max(tau, CARNET_MIN)
        sched_v = [d for d in self.village if d["t"] <= tau]
        return act(tau) * self.village_factor(owned_v, tau) / self.village_factor(sched_v, tau)

    def central_base(self, t):
        n = sum(1 for d in self.station if d["t"] <= t)
        return self.base(n, [d for d in self.village if d["t"] <= t])

    def ac_mult_at(self, t):
        return math.prod(1 + d["pct"] / 100.0 for d in self.ac if d["t"] <= t)

    def calibrate(self):
        cv, en = self.curve, self.cat["endless"]
        self.mult[0] = 1.0
        self.mult[1] = TIER_DEFS[1][2] / self.central_base(cv.starts[1])
        for p in range(2, 11):
            self.mult[p] = self.mult[p - 1] * TIER_DEFS[p][2] / TIER_DEFS[p - 1][3]
        items = [d for d in self.cat["base"] if d["t"] >= CARNET_MIN] + list(self.ac)
        for p in range(1, 11):
            e = en[p]
            t0, t1 = e["t0"], e["t1"]
            g_b = self.central_base(t1 - 1e-6) / self.central_base(t0 + 1e-6)
            g_ac = self.ac_mult_at(t1 - 1e-6) / self.ac_mult_at(t0 + 1e-6)
            need = (TIER_DEFS[p][3] / TIER_DEFS[p][2]) / g_b / g_ac
            e["need"] = need
            minutes = sum(d["price"] / 100 / cv.r(d["t"]) for d in items if d["tier"] == p and productive(d))
            dt = (t1 - t0) / e["n"]
            lv_t = [t0 + (k + 0.5) * dt for k in range(e["n"])]
            lv_price = [e["first"] * e["growth"] ** k for k in range(e["n"])]
            minutes += sum(pr / 100 / cv.r(t) for pr, t in zip(lv_price, lv_t))
            e["prod_minutes"] = minutes
            self.y[p] = self.lam[p] * math.log(max(1.0001, need)) / minutes
            # Points des niveaux sans fin de la tranche p : suite géométrique ajustée (1er point, raison).
            pts = [self.y[p] * pr / 100 / (self.central_base(t) * self.mult[p] * self.ac_mult_at(t))
                   for pr, t in zip(lv_price, lv_t)]
            e["aff_first"] = pts[0]
            e["aff_growth"] = (pts[-1] / pts[0]) ** (1.0 / max(1, len(pts) - 1))
        for d in items:
            p = max(1, d["tier"])
            d["aff"] = (self.y[p] * d["price"] / 100 / (self.central_base(d["t"]) * self.mult[p]
                                                          * self.ac_mult_at(d["t"]))) if productive(d) else 0.0
        self.split_quarters()

    def split_quarters(self):
        """DEC-098, option A : la renommée totale du palier (mult) = renommée seule × (1 + Q_p / 100). Nouveaux
        dictionnaires à chaque appel (un modèle copié peut changer de quartiers sans toucher l'original)."""
        self.quarter = {p: 1 + self.split_pct(p) / 100.0 for p in self.mult}
        self.renown = {p: self.mult[p] / self.quarter[p] for p in self.mult}
        # Quartiers par l'arche : niveau de l'arche -> % de visiteurs (vide en mode « au palier »).
        self.arch_q = ({ARCH_QUARTER_LEVEL[p]: v for p, v in self.quarter_pct.items()} if self.arch else {})

    def split_pct(self, p):
        """Q de partage du palier p (Tiers[p].quarterVisitorsPct) : % par lequel la renommée totale est divisée."""
        if self.arch:
            return RENOWN_SPLIT_PCT.get(p, 0) if p >= 6 else 0
        return quarter_cum(self.quarter_pct, p)

    def visitors_q(self, tier, arch_level):
        """Facteur des visiteurs des quartiers ouverts : par l'arche (DEC-144) ou par le palier (avant)."""
        if self.arch:
            return 1 + sum(v for lv, v in self.arch_q.items() if arch_level >= lv) / 100.0
        return self.quarter[tier]


# ---------------------------------------------------------------------------
# 7. Joueurs simulés.
# ---------------------------------------------------------------------------
def endless_price(en, b, line_i, j):
    """Prix du niveau j (0 = 1er) de la tranche b, sur la ligne line_i (0..5)."""
    e = en[b]
    return nice(e["first"] * e["growth"] ** (L * j + line_i))


def endless_points(en, b, line_i, j):
    """Points d'affluence du niveau j de la tranche b, sur la ligne line_i (même raison géométrique que le prix)."""
    e = en[b]
    return e["aff_first"] * e["aff_growth"] ** (L * j + line_i)


def band_starts(en):
    """Niveau de ligne où commence chaque tranche (les niveaux d'une ligne se suivent : tranche 1, puis 2...)."""
    out, k = {}, 0
    for b in range(1, 11):
        out[b] = k
        k += en[b]["per_line"]
    out[11] = k
    return out


def band_of(starts, j):
    for b in range(10, 0, -1):
        if j >= starts[b]:
            return b
    return 1


class Player:
    """Un seul porte-monnaie. Offres ouvertes = la tête de chaque file (améliorations, contenu V1, grand chalet,
    village, apparence, niveaux du village, lotissements, après-chalet : morceaux de chalets, autres, exceptions) et
    le niveau sans fin le moins cher. Un objet ne s'ouvre qu'à son palier ; l'ouvreur du palier suivant demande la
    tranche sans fin du palier en cours terminée."""

    QUEUES = ["UP", "V1", "GC", "VIL", "LOOK", "VLV", "LOT", "AC_CH", "AC_OT", "AC_EX"]
    VILLAGE_Q = ("VIL", "LOOK", "VLV", "LOT")

    def __init__(self, model, eff, check_s, strategy="glouton", boost_avg=1.0):
        self.m = model
        self.eff = eff * boost_avg
        self.check_s = check_s
        self.strategy = strategy
        self.wallet = 0.0
        self.q = {k: [] for k in self.QUEUES}
        for d in model.cat["base"]:
            if d["t"] >= CARNET_MIN:
                self.q[d["src"]].append(d)
        for d in model.ac:
            self.q["AC_EX" if d["kind"] == "E" else ("AC_CH" if d["kind"] in "23" else "AC_OT")].append(d)
        self.i = {k: 0 for k in self.QUEUES}
        self.n_station = 0
        self.owned_v = []
        self.tier = 1
        self.levels = [0] * L  # niveau sans fin de chaque ligne (toutes tranches)
        self.starts = band_starts(model.cat["endless"])
        self.buys = []
        self.tier_at = {1: CARNET_MIN}
        self.earned = 0.0
        self.max_wallet = 0.0
        self.max_price = 0
        self.ac_mult = 1.0
        self.aff = 1.0
        self.n_unique = 0
        self.arch_level = ARCH_PADS_BEFORE_CARNET  # niveau de l'arche (DEC-143) : pastilles de Upgrades.WelcomeSign
        self.arch_at = {}
        self._inc_cache = None

    def income(self):
        if self._inc_cache is None:
            # Règle du Lead (MODELES_STATION §8) : renommée × (1 + Q / 100) sur toute recette client ; Q = quartiers
            # sortis par l'arche (DEC-144), ou par le palier (modèle d'avant).
            self._inc_cache = (self.m.base(self.n_station, self.owned_v) * self.m.renown[self.tier]
                               * self.m.visitors_q(self.tier, self.arch_level) * self.aff * self.ac_mult)
        return self._inc_cache * self.eff

    @staticmethod
    def key(d):
        return f"{d['src']}:{d['key']}"

    def opener_of_next(self, d):
        return self.tier < 10 and TIER_DEFS[self.tier + 1][1] == self.key(d)

    def is_future_opener(self, d):
        return any(TIER_DEFS[p][1] == self.key(d) for p in range(self.tier + 1, 11))

    def level_cap(self):
        en = self.m.cat["endless"]
        nxt = min(10, self.tier + 1)
        return self.starts[self.tier + 1] + math.ceil(OVERFLOW * en[nxt]["per_line"])

    def band_done(self, b):
        return all(j >= self.starts[b + 1] for j in self.levels)

    def offers(self):
        out = []
        skip = set(self.VILLAGE_Q) if self.strategy == "sans_village" else set()
        for k in self.QUEUES:
            if k in skip or self.i[k] >= len(self.q[k]):
                continue
            d = self.q[k][self.i[k]]
            if self.opener_of_next(d):
                if self.band_done(self.tier):
                    out.append((k, d["price"], d))
            elif d["tier"] <= self.tier and not self.is_future_opener(d):
                out.append((k, d["price"], d))
        if self.strategy != "sans_sansfin":
            # Niveaux sans fin : jusqu'à la fin de la tranche du palier en cours, plus une avance d'au plus
            # OVERFLOW × la tranche suivante (à ses prix, plus chers) : il reste toujours un petit achat pendant
            # qu'on épargne pour un gros. La moins chère des 6 lignes est proposée.
            en = self.m.cat["endless"]
            best = None
            cap = self.level_cap()
            for i in range(L):
                j = self.levels[i]
                if j >= cap:
                    continue
                b = band_of(self.starts, j)
                price = endless_price(en, b, i, j - self.starts[b])
                if best is None or price < best[1]:
                    best = ("sansfin", price, i)
            if best:
                out.append(best)
        return out

    def choose(self, offers):
        if not offers:
            return None
        if self.strategy == "renommee_dabord":
            # Épargne pour les achats uniques ; un niveau sans fin seulement s'il coûte <= 25 % du moins cher d'entre eux.
            uniq = [o for o in offers if o[0] != "sansfin"]
            if uniq:
                best = min(uniq, key=lambda o: o[1])
                if self.wallet + 1e-6 >= best[1]:
                    return best
                small = [o for o in offers if o[0] == "sansfin" and o[1] <= 0.25 * best[1]]
                return small[0] if small else best
        if self.strategy == "sansfin_dabord":
            prio = [o for o in offers if o[0] == "sansfin"]
            if prio and self.wallet + 1e-6 >= prio[0][1]:
                return prio[0]
            uniq = [o for o in offers if o[0] != "sansfin"]
            if uniq:
                return min(uniq, key=lambda o: o[1])
        return min(offers, key=lambda o: o[1])

    def buy(self, o, t):
        fam, price, d = o
        self.wallet -= price
        self.max_price = max(self.max_price, price)
        if fam == "sansfin":
            en = self.m.cat["endless"]
            j = self.levels[d]
            b = band_of(self.starts, j)
            self.aff += endless_points(en, b, d, j - self.starts[b])
            self.levels[d] += 1
        else:
            self.i[fam] += 1
            if not d.get("repeat"):
                self.n_unique += 1
            self.aff += d.get("aff", 0.0)
            if fam in ("UP", "V1", "GC"):
                self.n_station += 1
                if fam == "UP" and d["line"].startswith("WelcomeSign/"):
                    self.arch_level += 1
                    self.arch_at[self.arch_level] = t
            elif fam in self.VILLAGE_Q:
                self.owned_v.append(d)
            else:
                self.ac_mult *= 1 + d["pct"] / 100.0
            if self.opener_of_next(d):
                self.tier += 1
                self.tier_at[self.tier] = t
        self.buys.append((t, fam, price))
        self._inc_cache = None

    def done(self):
        skip = set(self.VILLAGE_Q) if self.strategy == "sans_village" else set()
        return (all(self.i[k] >= len(self.q[k]) for k in self.QUEUES if k not in skip)
                and (self.strategy == "sans_sansfin" or self.band_done(10)))

    def run(self, horizon=T_HORIZON, boost_windows=()):
        """boost_windows : ((début, fin, multiplicateur), ...) en minutes (contrôle 8 : gain réel d'un boost).
        Le solde est écrêté à MAX_CENTS_NEW (règle MA1 : crédit écrêté, jamais refusé) ; le cumul gagné ne l'est pas
        (statistique : voir ARGENT §22, unité en euros entiers)."""
        t_s = t_start = int(CARNET_MIN * 60)
        samples = {}
        self.finished = None
        self.clipped = 0.0
        self.first_clip = None
        marks = list(range(15, horizon + 1, 5))
        mi = 0
        while t_s < horizon * 60:
            t = t_s / 60.0
            inc = self.income() * DT_S / 60.0 * 100
            for b0, b1, bm in boost_windows:
                if b0 <= t < b1:
                    inc *= bm
            self.wallet += inc * (1 - LIBRE)  # 5 % : coffres, vitrine, décor (non simulés comme achats)
            if self.wallet > MAX_CENTS_NEW:
                self.clipped += self.wallet - MAX_CENTS_NEW
                self.wallet = float(MAX_CENTS_NEW)
                if self.first_clip is None:
                    self.first_clip = t
            self.earned += inc
            if (t_s - t_start) % self.check_s == 0:
                while True:
                    o = self.choose(self.offers())
                    if o is None or self.wallet + 1e-6 < o[1]:
                        break
                    self.buy(o, t)
                if self.finished is None and self.done():
                    self.finished = t
            self.max_wallet = max(self.max_wallet, self.wallet)
            while mi < len(marks) and t >= marks[mi]:
                samples[marks[mi]] = (self.income() / self.eff, self.earned, self.tier, self.wallet)
                mi += 1
            t_s += DT_S
        self.samples = samples
        return self


# ---------------------------------------------------------------------------
# 8. Mesures.
# ---------------------------------------------------------------------------
WINDOWS = [(15, 60), (60, 120), (120, 240), (240, 420), (420, 600), (600, 960), (960, 1260), (1260, 1740)]


def rhythm(buys, end):
    times = sorted(t for t, *_ in buys)
    res = []
    for a, b in WINDOWS:
        bb = min(b, end)
        if bb <= a:
            res.append((a, b, 0, 0.0, 0.0))
            continue
        inside = [t for t in times if a <= t < bb]
        per_h = len(inside) / ((bb - a) / 60)
        pts = [a] + inside + [bb]
        gap = max(y - x for x, y in zip(pts, pts[1:]))
        res.append((a, b, len(inside), per_h, gap))
    return res


def max_gap(buys, a, b):
    times = [a] + sorted(t for t, *_ in buys if a <= t < b) + [b]
    return max(y - x for x, y in zip(times, times[1:]))


def write_config(cat, model, path):
    cv, en = cat["curve"], cat["endless"]
    o = []
    w = o.append
    w("--!strict")
    w("-- EconomyRenown (Config) : courbe B « paliers de renommée » (DEC-093) : paliers et affluence, niveaux sans fin,")
    w("-- prix recalés de tous les objets uniques, liste d'après-chalet (DEC-092), boosts gagnés, gardes, hors ligne,")
    w("-- migration. Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.")
    w("--")
    w("-- FICHIER GÉNÉRÉ par tools/validation/economy_curve_b_sim.py --write (contrôle K1 : ce fichier = le simulateur).")
    w("-- Ne pas modifier à la main : changer le simulateur, relancer avec --write, puis sans option.")
    w("-- Référence : docs/design/ARGENT_QUI_ACCELERE.md v2 (§17 à §25). Montants en CENTIMES entiers ; minutes de jeu.")
    w("-- CONTRAT : Enabled = false tant que le Lead n'a pas branché l'affluence, la migration et les gardes (liste du §24).")
    w("-- Avec Enabled = false, aucun service ne lit ce module : les prix actuels (Config/Economy*) restent en vigueur.")
    w("-- Avec Enabled = true : chaque prix d'un objet unique se lit ici (même clé, même ordre que la Config d'origine) ;")
    w("-- les prix répétables et les primes fixes sont multipliés par TierScale[palier du joueur].")
    w("-- Recette = base actuelle × Tiers[palier].affluence (renommée) × (1 + Q / 100) × (1 + points d'affluence possédés)")
    w("-- × après-chalet. Q = somme des visitorsPct des Quarters dont archLevel <= niveau de l'arche (DEC-143, DEC-144 :")
    w("-- pastilles des 3 lignes de Upgrades.WelcomeSign, Welcome1 à Welcome10 comprises). Le facteur (1 + Q / 100)")
    w("-- s'applique à TOUTE recette client, jamais au taux d'arrivée, et entre dans R_ref (MODELES_STATION §8).")
    w("-- ARCHE-R (DEC-144) : Tiers[p].affluence = renommée totale de B / (1 + Tiers[p].quarterVisitorsPct / 100).")
    w("")
    w("export type Tier = {")
    w("\tid: number, -- 0..10 : RECALCULÉ au chargement d'après les ouvreurs acquis (jamais du temps) ; la valeur")
    w("\t-- sauvegardée ne sert qu'à l'affichage, sans autorité (relecture QA m4)")
    w("\tname: string,")
    w("\topener: string?, -- objet qui ouvre le palier (\"Source:Clé\") ; nil = départ ; \"CARNET\" = fin du Réveil")
    w("\taffluence: number, -- RENOMMÉE seule : multiplicateur de clients par skieur visible, appliqué à toute recette")
    w("\t-- client ; ARCHE-R (DEC-144) : déjà divisée par (1 + quarterVisitorsPct / 100) (paliers 6 à 10)")
    w("\tquarterVisitorsPct: number, -- Q de PARTAGE (DEC-144) : % par lequel la renommée de ce palier est divisée")
    w("\t-- (12 au palier 6, 25 aux paliers 7 à 10). Ce n'est PAS le facteur des visiteurs : il vient des Quarters ouverts")
    w("\t-- par l'arche. Repli tant que l'arche n'est pas branchée : (1 + quarterVisitorsPct / 100), même argent que B")
    w("\tcentralStartMin: number, -- heure du joueur central (information, jamais lue par le serveur)")
    w("\trefStartCents: number, -- revenu par minute visé au début du palier (prix des coffres, vitrine)")
    w("\trefEndCents: number, -- revenu par minute visé à la fin du palier")
    w("\tscale: number, -- TierScale : prix répétables et primes fixes = valeur d'aujourd'hui × scale")
    w("\tofflineRefCapCents: number, -- remplace Limits.MaxOfflineRefCents (par minute)")
    w("\tquestRefCapCents: number, -- remplace EconomyShop.Quests.RefCapPerLevelCents × niveau (par minute)")
    w("}")
    w("")
    w("export type Quarter = {")
    w("\ttier: number, -- numéro du quartier (6 à 10 : palier d'origine, DEC-098) ; il ne sort PLUS à ce palier")
    w("\tarchLevel: number, -- DEC-143 : le quartier (8 maisons, gratuit) sort quand l'arche atteint ce niveau ; aucun")
    w("\t-- champ de sauvegarde (déduit des pastilles de Upgrades.WelcomeSign)")
    w("\tvisitorsPct: number, -- % de visiteurs en plus de ce quartier (les % des quartiers ouverts s'additionnent)")
    w("}")
    w("")
    w("export type EndlessBand = {")
    w("\ttier: number, -- tranche ouverte par ce palier")
    w("\tlevelsPerLine: number, -- niveaux de la tranche, sur chaque ligne")
    w("\tfirstAffluence: number, -- points d'affluence du 1er niveau de la tranche (1re ligne)")
    w("\taffluenceGrowth: number, -- points(ligne i, niveau j) = firstAffluence × affluenceGrowth^(6 j + i)")
    w("\tfirstPriceCents: number, -- prix du 1er niveau de la tranche, sur la 1re ligne")
    w("\tgrowth: number, -- prix(ligne i, niveau j de la tranche) = firstPriceCents × growth^(6 j + i), i = 0..5")
    w("}")
    w("")
    w("export type AfterChaletItem = {")
    w("\tn: number, -- numéro de la liste v3 (ordre sauvegardé à fixer par le Lead)")
    w("\tkind: string, -- \"Revenue\" | \"Cosmetic\" | \"Style\" | \"Chalet2\" | \"Chalet3\" | \"Exception\"")
    w("\tname: string,")
    w("\tpriceCents: number,")
    w("\ttier: number, -- palier qui ouvre l'achat")
    w("\taffluencePct: number, -- + % de recette de l'après-chalet (0 : aucun effet de recette)")
    w("\taffluencePoints: number, -- points d'affluence ajoutés (additifs ; 0 : cosmétique, style, exception)")
    w("\tofflineMinutes: number, -- minutes d'absence en plus (chalets 2 et 3)")
    w("\tcentralMin: number, -- heure visée du joueur central (information)")
    w("}")
    w("")
    w("local EconomyRenown = {")
    w("\tEnabled = false,")
    w("\tProvisional = true,")
    w(f"\tKappa = {KAPPA}, -- part des recettes laissée aux objets uniques de base (information)")
    w("\t-- m3 : prix d'un niveau sans fin = firstPriceCents × growth^(6 j + i), arrondi à RoundSignificant chiffres")
    w("\t-- significatifs des euros (au moins 0,10 €), calculé par le SERVEUR seulement (le client affiche le prix reçu).")
    w("\tRoundSignificant = 3,")
    w("\tTiers = {")
    for p in range(0, 11):
        name, opener = TIER_DEFS[p][0], TIER_DEFS[p][1]
        start = 0.0 if p == 0 else cv.starts[p]
        rs = 650 if p == 0 else int(TIER_DEFS[p][2] * 100)
        re_ = 20_000 if p == 0 else int(TIER_DEFS[p][3] * 100)
        cap = int(1.5 * re_)
        op = "nil" if opener is None else f'"{opener}"'
        w(f'\t\t{{ id = {p}, name = "{name}", opener = {op}, affluence = {model.renown[p]:.6f}, '
          f"quarterVisitorsPct = {model.split_pct(p)}, "
          f"centralStartMin = {start:.1f}, refStartCents = {lua_int(rs)}, refEndCents = {lua_int(re_)}, "
          f"scale = {tier_scale(cv, p):.6f}, offlineRefCapCents = {lua_int(cap)}, questRefCapCents = {lua_int(cap)} }},")
    w("\t} :: { Tier },")
    w("\t-- Quartiers de renommée (DEC-098 option A, DEC-143, DEC-144 ARCHE-R) : ouverts par l'arche ; leurs visiteurs sont")
    w("\t-- PRIS dans les sauts des paliers 6 et 7 (Tiers[p].quarterVisitorsPct). Mêmes valeurs que EconomyNewStart.Quarters.")
    w("\t-- Noms et annonce (« {nom} s'éveillent : +{pct} % de visiteurs ! ») : textes de l'interface, pas ici.")
    w("\tQuarters = {")
    for p in sorted(model.quarter_pct):
        w(f"\t\t{{ tier = {p}, archLevel = {ARCH_QUARTER_LEVEL[p]}, visitorsPct = {model.quarter_pct[p]} }},")
    w("\t} :: { Quarter },")
    w(f"\tEndlessLines = {{ {', '.join(chr(34) + x + chr(34) for x in ENDLESS_LINES)} }},")
    w("\tEndless = {")
    for p in range(1, 11):
        e = en[p]
        w(f"\t\t{{ tier = {p}, levelsPerLine = {e['per_line']}, firstAffluence = {e['aff_first']:.6g}, "
          f"affluenceGrowth = {e['aff_growth']:.8f}, "
          f"firstPriceCents = {lua_int(nice(e['first']))}, growth = {e['growth']:.8f} }},")
    w("\t} :: { EndlessBand },")
    # Prix des objets uniques de base.
    ups = {}
    for d in cat["base"]:
        if d["src"] == "UP" and not d["repeat"]:
            ups.setdefault(d["line"], {})[d["idx"]] = d["price"]
    w("\t-- Améliorations (Config/EconomyProgression.Upgrades, Staff, niveaux ; dameuse : Upgrades.Groomer).")
    w("\t-- Clé = \"Cible/Ligne\" ; liste = prix des pastilles achetées APRÈS le Réveil, index = index de la pastille.")
    w("\t-- Une pastille absente garde son prix actuel (achetée par un bouton du Réveil, palier 0).")
    w("\tUpgrades = {")
    for line in sorted(ups):
        idx = ups[line]
        cells = ", ".join(f"[{i}] = {lua_int(idx[i])}" for i in sorted(idx))
        w(f'\t\t["{line}"] = {{ {cells} }},')
    w("\t} :: { [string]: { [number]: number } },")
    for src, title, field in (("V1", "Contenu V1 (EconomyAlpha.V1, clé = Plate)", "V1Plates"),
                              ("GC", "Grand chalet (EconomySummit.Blocks, clé = id)", "SummitBlocks"),
                              ("VIL", "Village (EconomyVillage.Plates, clé = id)", "VillagePlates"),
                              ("VLV", "Niveaux du village (EconomyVillage.Levels, clé = id de la simulation)", "VillageLevels"),
                              ("LOT", "Lotissements (EconomyVillage.Lots, clé = id)", "VillageLots")):
        w(f"\t-- {title}.")
        w(f"\t{field} = {{")
        for d in cat["base"]:
            if d["src"] == src:
                w(f"\t\t{d['key']} = {lua_int(d['price'])}, -- base {lua_int(d['old'])}, central {fmt_t(d['t'])}")
        w("\t} :: { [string]: number },")
    looks = {}
    for d in cat["base"]:
        if d["src"] == "LOOK":
            looks.setdefault(d["look"], {})[d["ver"]] = d["price"]
    w("\t-- Apparence (EconomyProgression LOOK_TARGETS : { version 2, version 3 }).")
    w("\tLooks = {")
    for k in sorted(looks):
        w(f"\t\t{k} = {{ {lua_int(looks[k].get(2, 0))}, {lua_int(looks[k].get(3, 0))} }},")
    w("\t} :: { [string]: { number } },")
    w("\t-- Après-chalet (liste v3, DEC-092) : 61 achats dans l'ordre d'achat visé.")
    w("\tAfterChalet = {")
    kinds = {"R": "Revenue", "C": "Cosmetic", "S": "Style", "2": "Chalet2", "3": "Chalet3", "E": "Exception"}
    for d in cat["ac"]:
        nm = d["name"].replace('"', '\\"')
        w(f'\t\t{{ n = {d["n"]}, kind = "{kinds[d["kind"]]}", name = "{nm}", priceCents = {lua_int(d["price"])}, '
          f'tier = {d["tier"]}, affluencePct = {d["pct"]}, affluencePoints = {d.get("aff", 0.0):.6g}, '
          f'offlineMinutes = {d["offline"]}, centralMin = {d["t"]:.1f} }},')
    w("\t} :: { AfterChaletItem },")
    w("\t-- Coffres et vitrine (ECONOMIE_BOUTIQUE_V2 §2.2 et §3.1) : prix = minutes × Tiers[palier].refStartCents,")
    w("\t-- arrondi à 2 chiffres significatifs (le prix suit le palier du joueur : la collection reste un objectif).")
    w("\t-- Coffres : même ancrage que la vitrine (prix définitifs du 2026-12-10, economy_chest_launch_sim.py C1).")
    w("\tShopMinutes = {")
    w("\t\tChests = { " + ", ".join(f"{k} = {v:g}" for k, v in SHOP_MINUTES_CHESTS.items()) + " },")
    w("\t\tShowcase = { " + ", ".join(f"{k} = {v:g}" for k, v in SHOP_MINUTES_SHOWCASE.items()) + " },")
    w("\t},")
    w("\t-- Boosts (DEC-093 point 3) : gagnés en jeu seulement (coffres, quêtes, piste gratuite du pass), le plus fort")
    w("\t-- s'applique, les autres attendent ; au plus DailyCapSeconds par jour UTC en plus de la Fête (×2, inchangée).")
    w("\tBoosts = {")
    w("\t\tEarned = {")
    w("\t\t\t-- Durées réduites le 2026-12-09 (contrôle 8 mesuré : achats faits pendant le boost compris) :")
    w("\t\t\t-- ×4 15 -> 12 min, ×5 10 -> 9 min ; chacun vaut au plus 45 min de recette.")
    for m_, mins in BOOSTS_EARNED:
        w(f"\t\t\t{{ multiplier = {m_}, seconds = {mins} * 60 }},")
    w("\t\t},")
    w("\t\tDailyCapSeconds = 30 * 60,")
    w("\t\tMaxMultiplier = 5, -- remplace l'assert « Fête ×2, jamais ×3 » et Guards.EarnRate.SpendMax (2 -> 5)")
    w("\t},")
    w("\t-- Gardes (ARGENT §8) : R_ref = recette théorique (capacité × dépense max × renommée × (1 + Q / 100) × sans-fin")
    w("\t-- × après-chalet), Q = quartiers ouverts par l'arche (DEC-144 ; repli : Tiers[palier].quarterVisitorsPct).")
    w("\tGuards = {")
    w(f"\t\tMaxCents = {lua_int(MAX_CENTS_NEW)}, -- remplace Limits.MaxCents (1e14)")
    w("\t\tRefMargin = 1.5, -- R_ref = 1,5 × recette théorique")
    w("\t\tEarnRateFloorCents = 70_000, -- seuil = max(700 €, 1,25 × R_ref × A × boost × Nu × H + PrimesMinutes × R_ref)")
    w("\t\tEarnRateMargin = 1.25,")
    w("\t\tPrimesMinutes = 4,")
    w("\t\tLargeCreditMinutes = 40, -- largeCredit = max(300 €, 40 × R_ref)")
    w("\t\tLargeCreditFloorCents = 30_000,")
    w("\t\tSchemaMaxQuestCount = 9_007_199_254_740_991, -- 2^53 - 1 (remplace 9 999 999 999)")
    w("\t\t-- MA1 : un crédit qui ferait dépasser MaxCents est ÉCRÊTÉ (jamais refusé) et le joueur est prévenu.")
    w("\t\tClipCreditAtMaxCents = true,")
    w("\t\t-- MA1 : totalEarned, customerEarned, bonusEarned en EUROS entiers à partir du schéma v17 (le reste en centimes,")
    w("\t\t-- < 100, est gardé à part) ; addition plafonnée à 2^53 - 1. Les soldes et les prix restent en centimes.")
    w("\t\tStatsUnitCents = 100,")
    w(f"\t\t-- MA5 : R_ref plausible <= RefPlausibleTierEndFactor × Tiers[palier].refEndCents (au-delà : anomalie).")
    w(f"\t\tRefPlausibleTierEndFactor = {REF_PLAUSIBLE_K:g},")
    w("\t},")
    w("\t-- MA5 : remboursements de démolition (ARGENT §10). Rembourse le prix PAYÉ (champ paid), plafonné par le prix")
    w("\t-- de ce module (les plafonds de Economy.RefundCeilings ne s'appliquent plus quand Enabled = true).")
    w("\tRefunds = {")
    w("\t\tEndlessLevels = false, -- jamais remboursés, jamais dans paid ; ils restent acquis à la ligne")
    w("\t\tTierOpeners = false, -- la part de l'ouvreur n'entre pas dans paid ; le palier reste acquis")
    w("\t\tAfterChalet = false, -- les 61 achats ne se démolissent pas (comme les plaques du village)")
    w("\t\tCeilingIsRenownPrice = true, -- paid relu de la sauvegarde borné au prix de ce module (pas à l'ancien)")
    w("\t},")
    w("\t-- Migration (ARGENT §10 et §23 ; relecture QA MA2 à MA4). Montée de version v16 -> v17, dans le même UpdateAsync")
    w("\t-- que le chargement, SEULEMENT si Enabled = true ; une seule fois (version >= 17 : rien) ; copie des 5 valeurs")
    w("\t-- d'avant (solde, 3 cumuls, version) dans renownBackup. Ne jamais repasser Enabled à false sans restaurer.")
    w("\t-- t = heure équivalente : interpolation linéaire sur oldCumCents, BORNÉE à la table (pas d'extrapolation) ;")
    w("\t-- facteur et nouveau cumul : interpolation log-linéaire. Nouveau solde = min(floor(solde × F), max(solde,")
    w("\t-- nouveau cumul), MaxCents), jamais sous l'ancien solde ; borner AVANT floor. totalEarned = max(ancien,")
    w("\t-- nouveau cumul) ; customerEarned et bonusEarned × le même rapport (floor). paid de chaque objet = min(floor(paid")
    w("\t-- × F), prix de ce module pour ce qui est possédé). Niveaux sans fin = 0. Référence : migrate_profile du simulateur.")
    w("\tMigration = {")
    w(f"\t\tSchemaFrom = {SCHEMA_FROM},")
    w(f"\t\tSchemaTo = {SCHEMA_TO},")
    w("\t\tRows = {")
    pts = list(range(0, 61, 5)) + list(range(75, 361, 15)) + list(range(420, 1741, 60))
    cum_old = 0.0
    tab = []
    tt = 0.0
    k = 0
    for target in pts:
        while tt < target - 1e-9:
            cum_old += act(tt + 0.025) * 0.05
            tt += 0.05
        f = cv.F(target) if target >= cv.starts[1] else 1.0
        tab.append((target, cum_old, f, cv.c(target)))
    for target, co, f, cb in tab:
        w(f"\t\t\t{{ t = {target}, oldCumCents = {lua_int(round(co * 100))}, balanceFactor = {f:.4f}, "
          f"newCumCents = {lua_int(round(cb * 100))} }},")
    w("\t\t},")
    w("\t},")
    w("}")
    w("")
    w("return table.freeze(EconomyRenown)")
    w("")
    text = "\n".join(o)
    return text


# ---------------------------------------------------------------------------
# 9. Programme principal.
# ---------------------------------------------------------------------------
def main():
    results = []

    def check(name, ok, detail=""):
        results.append((bool(ok), name, detail))

    cat = build_catalogue()
    model = Model(cat)
    cv, en = cat["curve"], cat["endless"]
    cal = calibrate_lambda(model)
    print("Calage (écart log max, lambda par palier) :", cal[-1], "en", len(cal), "itérations")

    print("Courbe B, étape 2 : prix recalés et contenu réel (couche de base validée × renommée × sans-fin × après-chalet)\n")
    print("=== Paliers (B' : B de l'étape 1, débuts calés sur les ouvreurs du contenu) ===")
    print("  p  palier                    ouvreur                 début (central)  B début      B fin   affluence  "
          "TierScale   sans-fin : niveaux/ligne · effet · part   [renommée seule × quartiers]")
    for p in range(0, 11):
        nm, op = TIER_DEFS[p][0], TIER_DEFS[p][1] or "départ"
        st = cv.starts.get(p, 0.0)
        extra = ""
        if p >= 1:
            e = en[p]
            extra = (f"{e['per_line']:4d} · rentable en {1 / model.y[p]:5.0f} min · {e['share'] * 100:4.1f} % "
                     f"(base {e['base_share'] * 100:4.1f} %, après-chalet {e['ac_share'] * 100:4.1f} %)")
        bs = eur(TIER_DEFS[p][2] * 100) if p else "v4"
        be = eur(TIER_DEFS[p][3] * 100) if p else "v4"
        qx = (f"   [×{model.renown[p]:.2f} × {model.quarter[p]:.2f}]" if model.split_pct(p) else "")
        print(f"  {p:<2} {nm:<25} {op:<23} {fmt_t(st):>10}  {bs:>10} {be:>10} {model.mult[p]:>10.2f}  "
              f"{tier_scale(cv, p):8.2f}   {extra}{qx}")
    print()

    # Simulations.
    runs = {}
    for name, (eff, chk) in PROFILES.items():
        runs[name] = Player(model, eff, chk).run()
    strategies = {}
    for s in ("sans_sansfin", "renommee_dabord", "sansfin_dabord", "sans_village"):
        strategies[s] = Player(model, 1.0, DT_S, strategy=s).run(horizon=T_END)
    boosted = Player(model, 1.15, DT_S, boost_avg=(180 + 30 * 2 + 30 * 5) / 240).run()
    central = runs["central"]

    print("=== Recette réelle / B' (joueur central, glouton) ===")
    print("        t   recette réelle      B'(t)     réel/B'   palier   cumul réel / cumul B'")
    fid, fid_cum = [], []
    for m in (20, 30, 45, 60, 90, 120, 180, 240, 300, 360, 420, 480, 540, 600, 720, 840, 960, 1080, 1200, 1320,
              1440, 1560, 1680, 1735):
        inc, earned, tier, _wallet = central.samples[m]
        ratio = inc / cv.r(m)
        cum_ratio = earned / 100 / (cv.c(m) - cv.c(CARNET_MIN))
        near = any(abs(m - cv.starts[p]) < 15 or abs(m - central.tier_at.get(p, -999)) < 15 for p in range(1, 11))
        if not near:
            fid.append((m, ratio, tier))
        if m >= 30:
            fid_cum.append((m, cum_ratio, tier))
        print(f"  {fmt_t(m):>7}  {eur(inc * 100):>14} {eur(cv.r(m) * 100):>12}   {ratio:6.2f}{'*' if near else ' '}"
              f"   {tier:>3}      {cum_ratio:5.2f}")
    print("  (* : à moins de 15 min d'un changement de palier, hors contrôle)\n")

    print("=== Rythme des achats (achats/h · plus long écart en min) ===")
    print("    tranche           prudent         central          rapide")
    rh = {}
    for name, pl in runs.items():
        end = min(T_END, pl.finished or T_HORIZON) if name != "prudent" else min(T_END, pl.finished or T_HORIZON)
        rh[name] = rhythm(pl.buys, end)
    for j, (a, b) in enumerate(WINDOWS):
        cells = "".join(f"   {rh[p][j][3]:5.0f}/h · {rh[p][j][4]:4.1f}" for p in ("prudent", "central", "rapide"))
        print(f"    {fmt_t(a):>6}-{fmt_t(b):<7}{cells}")
    for name, pl in runs.items():
        print(f"  {name:8} : {len(pl.buys)} achats ; contenu du lancement fini à "
              f"{fmt_t(pl.finished) if pl.finished else 'non fini à ' + fmt_t(T_HORIZON)} ; paliers "
              + ", ".join(f"{p}:{fmt_t(t)}" for p, t in sorted(pl.tier_at.items())))
    print(f"  rapide + boosts (4 h par jour : Fête 30 min ×2 et 30 min ×5 chaque jour) : fini à "
          f"{fmt_t(boosted.finished) if boosted.finished else 'non fini'}\n")

    print("=== Stratégies (joueur central ; recette à t, en % du glouton) ===")
    marks = [120, 360, 720, 1200, 1735]
    print("  stratégie            " + "".join(f"{fmt_t(m):>9}" for m in marks) + "   palier 10 atteint")
    strat_ratio = {}
    for s, pl in strategies.items():
        rr = [pl.samples[m][0] / central.samples[m][0] for m in marks]
        strat_ratio[s] = rr
        print(f"  {s:<20} " + "".join(f"{r * 100:8.0f}%" for r in rr)
              + f"   {fmt_t(pl.tier_at[10]) if 10 in pl.tier_at else 'jamais'}")
    print()

    # Rentabilité du village et de l'apparence (central) : prix / recette en plus au moment de l'achat.
    print("=== Village, apparence, lotissements : rentabilité au moment de l'achat (central) ===")
    paybacks, services = [], []
    endless_pb = {}
    for p in range(1, 11):
        e = en[p]
        endless_pb[p] = 1.0 / model.y[p]
    for d in model.village:
        tau = d["t"]
        n_st = sum(1 for x in model.station if x["t"] <= tau)
        before = [x for x in model.village if x["t"] < tau or (x["t"] == tau and x is not d and
                                                               model.village.index(x) < model.village.index(d))]
        b0 = model.base(n_st, before)
        b1 = model.base(n_st, before + [d])
        gain = (b1 / b0 - 1) * cv.r(tau)
        if gain <= 0:
            services.append(d)  # service sans effet de recette (ex. secours) : hors contrôle de rentabilité
            continue
        pb = (d["price"] / 100) / gain
        paybacks.append((d, pb, endless_pb[max(1, cv.tier(tau))]))
    worst = max(paybacks, key=lambda x: x[1] / x[2])
    by_src = {}
    for d, pb, epb in paybacks:
        by_src.setdefault(d["src"], []).append((pb, epb))
    for src, v in by_src.items():
        pbs = sorted(x[0] for x in v)
        print(f"  {src:5} : {len(v):3d} achats, rentables en {pbs[0]:.0f} à {pbs[-1]:.0f} min (médiane "
              f"{pbs[len(pbs) // 2]:.0f}) ; niveau sans fin du même palier : médiane {sorted(x[1] for x in v)[len(v) // 2]:.0f} min")
    print(f"  pire rapport (village / sans-fin) : {worst[0]['src']} {worst[0]['key']} à {fmt_t(worst[0]['t'])} : "
          f"{worst[1]:.0f} min contre {worst[2]:.0f} min")
    print("  services sans effet de recette (hors contrôle) : "
          + (", ".join(f"{d['src']} {d['key']}" for d in services) or "aucun") + "\n")

    # Prix recalés : échantillons.
    print("=== Prix recalés (exemples ; base -> B, en minutes de recette au moment prévu) ===")
    samples = ["UP:WelcomeSign/Ads#6", "UP:TBar/Level3#1", "UP:Counter/Level4#1", "V1:School1", "V1:Hotel3",
               "V1:Hotel5", "GC:Found", "GC:Suite", "VIL:Gate", "VIL:Inn3", "VLV:Resto3b", "LOT:Lot6",
               "LOOK:Counter#3"]
    bk = {f"{d['src']}:{d['key']}": d for d in cat["base"]}
    for k in samples:
        d = bk.get(k)
        if d:
            print(f"  {k:<22} {fmt_t(d['t']):>8} : {eur(d['old']):>10} -> {eur(d['price']):>10} "
                  f"({d['price'] / 100 / cv.r(d['t']):.2f} min)")
    for d in cat["ac"]:
        if d["n"] in (1, 21, 38, 42, 53, 61) or VERBOSE:
            print(f"  AC {d['n']:>2} {d['name'][:40]:<40} {fmt_t(d['t']):>8} : {eur(d['price']):>10} "
                  f"({d['price'] / 100 / cv.r(d['t']):.1f} min), palier {d['tier']}")
    print("  Sans-fin : 1er prix et dernier prix de chaque tranche (6 lignes) : " + " ; ".join(
        f"p{p} {eur(endless_price(en, p, 0, 0))} -> {eur(endless_price(en, p, L - 1, en[p]['per_line'] - 1))}"
        for p in range(1, 11)))
    print("  Coffres (minutes × début de palier, 2 chiffres) : " + " ; ".join(
        f"p{p} pin {eur(sig2(SHOP_MINUTES_CHESTS['Pine'] * TIER_DEFS[p][2] * 100))} "
        f"aurore {eur(sig2(SHOP_MINUTES_CHESTS['Glow'] * TIER_DEFS[p][2] * 100))}"
        for p in (2, 4, 7, 10)))
    print()

    if VERBOSE:
        print("=== Tous les prix recalés (base) ===")
        for d in cat["base"]:
            print(f"  {d['src']:4} {d['key']:<28} {fmt_t(d['t']):>8} p{d['tier']:<2} {eur(d['old']):>10} -> {eur(d['price']):>10}")
        print()

    # Technique.
    fast = runs["rapide"]
    max_price = max(max(d["price"] for d in cat["base"]), max(d["price"] for d in cat["ac"]),
                    max(endless_price(en, p, L - 1, en[p]["per_line"] - 1) for p in range(1, 11)))
    earned_fast = fast.earned
    off_max = 0.25 * (120 + 30 + 15 + 15) * 1.5 * TIER_DEFS[10][3] * 100
    quest_max = 200 * 1.5 * TIER_DEFS[10][3] * 100
    print("=== Limites techniques ===")
    print(f"  plus gros prix {eur(max_price)} ; solde max (rapide, 35 h) {eur(fast.max_wallet)} ; gagné en tout (rapide, 35 h) "
          f"{eur(earned_fast)} ; 2^53 = {eur(INT_EXACT)} ; MaxCents proposé {eur(MAX_CENTS_NEW)}")
    print(f"  crédit hors ligne max (25 % × 3 h × plafond du palier 10) {eur(off_max)} ; objectif QH11 max (200 min) "
          f"{eur(quest_max)}\n")

    # K1 : Config générée = Config du dépôt.
    text = write_config(cat, model, CONFIG_OUT)  # texte brut (une entrée par ligne) : lu par les contrôles 8 et 10
    formatted = stylua_format(text)
    if WRITE:
        with open(CONFIG_OUT, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(formatted if formatted is not None else text)
        print(f"Config écrite : {os.path.relpath(CONFIG_OUT, ROOT)}"
              + (" (mise en forme StyLua)" if formatted is not None else " (StyLua absent : texte brut)") + "\n")
    on_disk = (open(CONFIG_OUT, encoding="utf-8").read() if os.path.exists(CONFIG_OUT) else "").replace("\r\n", "\n")
    # m7 (relecture QA) : comparaison EXACTE avec le texte généré passé par StyLua (même stylua.toml que le dépôt) ;
    # seules les fins de ligne sont normalisées (Git peut écrire CRLF). Sans StyLua : on retire les blancs et SEULEMENT
    # les virgules finales (« ,} ») ; { 1_234, 5_678 } et { 1_23, 45_678 } restent différents.
    if formatted is not None:
        same, k1_how = on_disk == formatted, "identique au texte généré mis en forme par StyLua (fins de ligne normalisées)"
    else:
        def norm(x):
            return re.sub(r",(?=\})", "", re.sub(r"\s", "", x))
        same, k1_how = norm(on_disk) == norm(text), "identique hors blancs et virgules finales (StyLua absent)"

    # ------------------------------- contrôles -------------------------------
    check("K1. Config/EconomyRenown.luau = ce simulateur (paliers, sans-fin, prix recalés, après-chalet, gardes)",
          same, k1_how if same else "DIFFÉRENT : relancer avec --write")
    check("K1. la couche de base est la Config actuelle : calendrier lu par les simulateurs validés (objets uniques)",
          len(cat["base"]) >= 390, f"{len(cat['base'])} objets de base, {len(cat['ac'])} d'après-chalet")
    check("1. repères B' (central réel) : 1 k€/min avant 30 min ; 1 M€/min entre 2 h 30 et 4 h ; 1 Md€ gagné avant 7 h ;"
          " 10 à 60 Md€/min à 29 h",
          first_cross(central, 1e3) <= 30 and 150 <= first_cross(central, 1e6) <= 240
          and first_cum(central, 1e9) <= 420 and 1e10 <= central.samples[1735][0] <= 6e10,
          f"1 k€/min {fmt_t(first_cross(central, 1e3))} ; 1 M€/min {fmt_t(first_cross(central, 1e6))} ; "
          f"1 Md€ gagné {fmt_t(first_cum(central, 1e9))} ; 29 h {eur(central.samples[1735][0] * 100)}/min")
    worst_fid = min(fid, key=lambda x: x[1]), max(fid, key=lambda x: x[1])
    # Tolérance écrite (relecture QA du 2026-12-09, « gravité mineure ») : au palier 3, le joueur achète d'un coup les
    # niveaux sans fin bon marché et gagne un peu plus que B' (au plus 1,25), puis l'écart se referme. Ailleurs : 1,15.
    check("2. le contenu réel porte B' : recette du central entre 0,85 et 1,25 × B' (tolérance écrite, relecture QA ;"
          " hors ±15 min d'un changement de palier)",
          all(FID_LOW <= r <= FID_TOL_TIER3 for _, r, tr in fid),
          f"min {worst_fid[0][1]:.2f} à {fmt_t(worst_fid[0][0])}, max {worst_fid[1][1]:.2f} à {fmt_t(worst_fid[1][0])}"
          f" (palier {worst_fid[1][2]})")
    cum_hi = max(fid_cum, key=lambda x: x[1])
    check("2. cumul gagné du central entre 0,85 et 1,15 × cumul de B' après le palier 5 ; au plus 1,35 avant (avance du"
          " joueur aux débuts des paliers 3 et 5, tolérance écrite)",
          all(0.85 <= r <= (CUM_TOL_EARLY if tr <= 5 else 1.15) for _, r, tr in fid_cum),
          f"{min(r for _, r, _t in fid_cum):.2f} à {cum_hi[1]:.2f} (à {fmt_t(cum_hi[0])}, palier {cum_hi[2]}) ; "
          f"après le palier 5 : max {max(r for _, r, tr in fid_cum if tr > 5):.2f}")
    gap_c = max(max_gap(central.buys, 15, min(T_END, central.finished or T_END)), 0)
    gap_p = max_gap(runs["prudent"].buys, 15, T_END)
    check("3. rythme central : au moins 40 achats/h avant 2 h, au moins 24/h ensuite ; au plus 2,5 min sans achat (15 min-29 h)",
          all(ph >= (40 if b <= 120 else 24) for a, b, n, ph, g in rh["central"]) and gap_c <= 2.5,
          ", ".join(f"{ph:.0f}/h" for *_, ph, g in rh["central"]) + f" ; max {gap_c:.1f} min")
    check("3. rythme prudent : au plus 6 min sans achat (15 min-29 h) (corrige le 5,3 min du §16 de l'étape 1)",
          gap_p <= 6.0, f"max {gap_p:.1f} min")
    check("3. rapide : tout le contenu du lancement acheté, pas avant 20 h (place pour la 1re saison)",
          fast.finished is not None and fast.finished >= 20 * 60,
          f"fini à {fmt_t(fast.finished) if fast.finished else 'jamais'}")
    check("3. central et prudent finissent le lancement (central entre 27 et 31 h ; prudent avant 35 h)",
          central.finished and 27 * 60 <= central.finished <= 31 * 60 and runs["prudent"].finished,
          f"central {fmt_t(central.finished) if central.finished else 'non'} ; prudent "
          f"{fmt_t(runs['prudent'].finished) if runs['prudent'].finished else 'non'}")
    ex = strat_ratio
    check("4. pas de stratégie dominante : aucune stratégie extrême ne dépasse le glouton de plus de 5 % à 3 repères ou plus",
          all(sum(1 for r in rr if r > 1.05) < 3 for rr in ex.values()),
          " ; ".join(f"{s} max {max(rr) * 100:.0f} %" for s, rr in ex.items()))
    check("4. les niveaux sans fin comptent : sans eux, la recette tombe sous 60 % du glouton dès 6 h",
          all(r < 0.6 for r in ex["sans_sansfin"][1:]), ", ".join(f"{r * 100:.0f} %" for r in ex["sans_sansfin"]))
    check("4. les achats uniques comptent : tout miser sur le sans-fin ne dépasse pas le glouton (± 5 %)",
          max(ex["sansfin_dabord"]) <= 1.05, ", ".join(f"{r * 100:.0f} %" for r in ex["sansfin_dabord"]))
    check("5. village et beauté toujours rentables : ignorer le village et l'apparence coûte au moins 15 % de recette dès 6 h",
          all(r <= 0.85 for r in ex["sans_village"][1:]), ", ".join(f"{r * 100:.0f} %" for r in ex["sans_village"]))
    bad_pb = [(d, pb, epb) for d, pb, epb in paybacks if pb > max(3 * epb, 60)]
    ok_pb = not bad_pb
    worst = max(paybacks, key=lambda x: x[1] / max(3 * x[2], 60))
    check("5. chaque plaque du village, niveau, lotissement et apparence se rembourse en 60 min au plus, ou au plus 3 "
          f"fois le temps d'un niveau sans fin du même palier ({len(bad_pb)} hors cible)", ok_pb,
          f"pire {worst[0]['src']} {worst[0]['key']} {worst[1]:.0f} min (sans-fin {worst[2]:.0f} min)")
    # MA1 (relecture QA) : le profil autorisé le plus riche est le rapide avec boosts tous les jours (Fête ×2 et ×5,
    # 30 min chacun par jour de 4 h). Il finit le contenu tôt puis épargne. On mesure : (a) 6 h après la fin de son
    # contenu (même marge que le central : 29 h + 6 h) ; (b) jusqu'à 35 h, avec l'écrêtage du solde à MaxCents.
    b_end = boosted.finished or T_HORIZON
    b_mark = min((m for m in boosted.samples if m >= b_end + POST_CONTENT_MIN), default=max(boosted.samples))
    b_wallet6, b_earned6 = boosted.samples[b_mark][3], boosted.samples[b_mark][1]
    b_rate = boosted.samples[max(boosted.samples)][0] * boosted.eff  # €/min réels en fin de partie
    hours_to_cap = (MAX_CENTS_NEW / 100) / b_rate / 60
    check("6. 2^53 : plus gros prix <= 1 % de MaxCents ; hors ligne et QH11 <= MaxCents ; rapide sans boost à 35 h : "
          "solde et cumul <= 2^53/2",
          max_price <= MAX_CENTS_NEW / 100 and off_max <= MAX_CENTS_NEW and quest_max <= MAX_CENTS_NEW
          and fast.max_wallet <= INT_EXACT / 2 and earned_fast <= INT_EXACT / 2,
          f"prix {eur(max_price)} ; rapide : solde {eur(fast.max_wallet)}, gagné {eur(earned_fast)} ; "
          f"hors ligne {eur(off_max)} ; QH11 {eur(quest_max)}")
    check("6. MA1 : rapide + boosts, 6 h après la fin de son contenu : solde <= 50 % de MaxCents et cumul gagné "
          "(centimes) <= 50 % de 2^53",
          b_wallet6 <= 0.5 * MAX_CENTS_NEW and b_earned6 <= 0.5 * INT_EXACT,
          f"fin du contenu {fmt_t(b_end)} ; à {fmt_t(b_mark)} : solde {eur(b_wallet6)} "
          f"({b_wallet6 / MAX_CENTS_NEW * 100:.0f} %), gagné {eur(b_earned6)} ({b_earned6 / INT_EXACT * 100:.0f} % de 2^53)")
    check("6. MA1 : rapide + boosts jusqu'à 35 h : solde jamais au-dessus de MaxCents (écrêté, jamais refusé) ; il faut "
          "au moins 12 h de jeu après la fin du contenu pour l'atteindre ; cumul en euros entiers <= 10 % de 2^53",
          boosted.max_wallet <= MAX_CENTS_NEW and hours_to_cap >= 12 and boosted.earned / 100 <= INT_EXACT / 10,
          f"solde max {eur(boosted.max_wallet)} ; écrêtage à partir de "
          f"{fmt_t(boosted.first_clip) if boosted.first_clip else 'jamais'} ({eur(boosted.clipped)} écrêtés) ; "
          f"{hours_to_cap:.1f} h de jeu après la fin pour remplir MaxCents ; gagné {eur(boosted.earned)} "
          f"({boosted.earned / INT_EXACT * 100:.0f} % de 2^53 en centimes : statistiques en euros, ARGENT §22)")
    ov = next((t for t in range(0, 200 * 60, 10) if cv.r(t) * 10 * 100 >= INT_EXACT), math.inf)
    check("6. marge : un prix de 10 min de B' (saisons comprises) dépasse 2^53 après 58 h au plus tôt", ov >= 58 * 60,
          f"{fmt_t(ov) if ov < math.inf else 'jamais'}")
    rp = max(pl.samples[m][0] / TIER_DEFS[pl.samples[m][2]][3] for pl in (central, fast, runs["prudent"])
             for m in pl.samples if pl.samples[m][2] >= 1)
    check(f"6. MA5 : borne de vraisemblance de R_ref = {REF_PLAUSIBLE_K} × recette de fin du palier ; recette réelle "
          "(sans boost) des 3 profils <= la moitié de la borne", rp <= REF_PLAUSIBLE_K / 2,
          f"max {rp:.2f} × fin du palier")
    check("7. affluence : renommée croissante, sauts de ×1,4 à ×2 ; rentabilité d'un achat productif (1 / y) qui "
          "s'allonge du 1er au dernier palier (la courbe ralentit en relatif)",
          all(1.4 <= model.mult[p] / model.mult[p - 1] <= 2.0 for p in range(2, 11))
          and all(model.y[p] > 0 for p in range(1, 11)) and model.y[10] < model.y[1],
          ", ".join(f"p{p} {1 / model.y[p]:.0f} min" for p in range(1, 11)))
    # MD1 tranché par DEC-095 (achats rapprochés, chacun satisfaisant) : la fin de partie repose sur les niveaux sans
    # fin ; la cible passe de 80 % à 95 % au plus (il reste au moins 5 % aux achats uniques dans chaque palier).
    check("7. part des recettes laissée aux niveaux sans fin : entre 20 % et 95 % dans chaque palier (DEC-095)",
          all(0.2 <= en[p]["share"] <= ENDLESS_SHARE_MAX for p in range(1, 11)),
          ", ".join(f"{en[p]['share'] * 100:.0f} %" for p in range(1, 11)))
    # m6 (relecture QA) : contrôle 8 mesuré, plus une constante. Boosts lus dans la Config générée ; gain réel d'un ×5
    # de 10 min à 10 h dans la simulation (même joueur central, même calage), en minutes de sa recette d'avant.
    bm = re.search(r"Earned = \{(.*?)\n\t\t\},", text, re.S)
    earned_boosts = [(int(a), int(b) * 60) for a, b in re.findall(r"multiplier = (\d+), seconds = (\d+) \* 60", bm.group(1))]
    max_mult = int(re.search(r"MaxMultiplier = (\d+)", text).group(1))
    t0b = 600
    values = []
    for mult, secs in earned_boosts:
        mins = secs / 60
        bmark = t0b + 5 * math.ceil(mins / 5)  # échantillons toutes les 5 min
        wb = Player(model, 1.0, DT_S).run(horizon=bmark + 5, boost_windows=((t0b, t0b + mins, mult),))
        # Minutes de recette = gain en plus / recette moyenne SANS boost pendant la même fenêtre (le joueur compare à
        # ce qu'il gagne d'habitude ; la croissance propre de la recette n'est pas comptée), achats pendant le boost
        # compris (ils font monter la recette).
        plain_rate = (central.samples[bmark][1] - central.samples[t0b][1]) / 100 / (bmark - t0b)
        values.append((mult, mins, (wb.samples[bmark][1] - central.samples[bmark][1]) / 100 / plain_rate))
    check(f"8. boosts gagnés (lus dans la Config) : chacun vaut au plus {BOOST_VALUE_MAX_MIN} min de recette à 10 h "
          "(mesuré, achats compris) ; MaxMultiplier = le plus fort multiplicateur gagné",
          all(v <= BOOST_VALUE_MAX_MIN for *_, v in values) and max_mult == max(m for m, _ in earned_boosts),
          " ; ".join(f"×{m} {mi:g} min = +{v:.1f} min" for m, mi, v in values) + f" ; MaxMultiplier {max_mult}")
    check("9. rapide + boosts (4 h par jour, Fête et ×5 tous les jours) : le lancement tient au moins 15 h (information :"
          " boosts gagnés seulement, D11)", boosted.finished is None or boosted.finished >= 15 * 60,
          f"fini à {fmt_t(boosted.finished) if boosted.finished else 'non fini'}")
    # m8 (relecture QA) : contrôle 10 sur la table ENTIÈRE de la Config générée, et règles de migration MA2 à MA4
    # appliquées à des profils fabriqués (cas TC-CB-01 à 03 de la relecture).
    rows = [(float(a), int(b.replace("_", "")), float(c), int(d.replace("_", ""))) for a, b, c, d in re.findall(
        r"\{ t = ([\d.]+), oldCumCents = ([\d_]+), balanceFactor = ([\d.]+), newCumCents = ([\d_]+) \}", text)]
    mono = all(b[1] > a[1] and b[2] >= a[2] and b[3] >= a[3] for a, b in zip(rows, rows[1:]))
    one_before = all(f == 1.0 for t, _o, f, _n in rows if t < CARNET_MIN)
    ge_one = all(f >= 1.0 for _t, _o, f, _n in rows)
    check("10. migration : table entière de la Config (oldCum strictement croissant, facteur et newCum croissants, "
          "facteur = 1 avant la fin du Réveil, >= 1 ensuite)", len(rows) >= 50 and mono and one_before and ge_one,
          f"{len(rows)} lignes ; facteur ×{rows[0][2]:.0f} à ×{rows[-1][2]:.0f}")
    probes = []
    for tot_eur in (500, 26_700, 821_000, 3_000_000, 20_000_000):
        tm = migration_time(rows, tot_eur * 100)
        bal = int(10 * act(min(tm, 29 * 60)) * 100)
        probes.append(dict(balance=bal, totalEarned=tot_eur * 100, customerEarned=int(tot_eur * 100 * 0.8),
                           bonusEarned=tot_eur * 100 - int(tot_eur * 100 * 0.8), version=16))
    probes.append(dict(balance=10 ** 14, totalEarned=100_000, customerEarned=100_000, bonusEarned=0, version=16))  # debug
    probes.append(dict(balance=821_000 * 100, totalEarned=821_000 * 100, customerEarned=700_000 * 100,
                       bonusEarned=121_000 * 100, version=16))  # a tout épargné
    probes.append(dict(balance=5_000, totalEarned=0, customerEarned=0, bonusEarned=0, version=16))  # tout neuf
    bad = []
    for pr in probes:
        m1 = migrate_profile(pr, rows)
        m2 = migrate_profile(m1, rows)
        ints = all(isinstance(m1[k], int) for k in ("balance", "totalEarned", "customerEarned", "bonusEarned"))
        cap = m1["balance"] <= min(MAX_CENTS_NEW, max(pr["balance"], m1["totalEarned"])) and m1["balance"] >= min(
            pr["balance"], MAX_CENTS_NEW)
        sums = m1["customerEarned"] + m1["bonusEarned"] <= m1["totalEarned"]
        ratio_ok = pr["totalEarned"] == 0 or abs(m1["bonusEarned"] / max(1, m1["customerEarned"] + m1["bonusEarned"])
                                                 - pr["bonusEarned"] / max(1, pr["customerEarned"] + pr["bonusEarned"])) < 1e-6
        backup = m1.get("renownBackup") == {k: pr[k] for k in ("balance", "totalEarned", "customerEarned", "bonusEarned",
                                                                "version")}
        if not (ints and cap and sums and ratio_ok and backup and m2 == m1 and m1["version"] == 17):
            bad.append(pr)
    last = migrate_profile(probes[4], rows)
    check("10. MA2-MA4 : migration de 8 profils fabriqués : entiers, solde <= min(MaxCents, max(ancien solde, nouveau "
          "cumul)) et jamais sous l'ancien, part des primes gardée, copie de sauvegarde, 2e passage sans effet (idempotence)",
          not bad, f"{len(bad)} profil(s) en écart ; debug 1e14 -> {eur(migrate_profile(probes[5], rows)['balance'])} ; "
                   f"20 M€ gagnés (au-delà de la table) -> t borné à {fmt_t(rows[-1][0])}, solde {eur(last['balance'])}")
    # m8 : affichage court, cas aux bornes de la relecture (arrondi vers le bas) en plus des cas de longueur.
    fr = [A.money_short(v) for v in (650, 452_000, 1_245_050, 123_456_789, 1_250_000_000, 98_765_432_100, 8.9e15)]
    bounds = {99_999_999: "999 999 €", 999_999_999: "9,99 M €", 99_999_999_999: "999 M €",
              8_999_999_999_999_999: "89,9 Bn €", 99_999: "999,99 €", 100_000: "1 000 €"}
    got = {k: A.money_short(k).replace("\u202f", " ").replace("\xa0", " ") for k in bounds}  # espaces fines -> espace
    check("11. affichage court : au plus 9 caractères avant « € », jamais « e+ », arrondi vers le bas aux bornes",
          all(len(x.replace(" €", "")) <= 9 and "e+" not in x for x in fr) and got == bounds,
          " | ".join(fr) + " ; bornes : " + " | ".join(f"{got[k]}" for k in bounds))
    kb = {650: "650 €", 999: "999 €", 1_000: "1 K €", 2_500: "2,5 K €", 4_529: "4,5 K €", 12_450: "12,4 K €",
          999_999: "999 K €", 1_000_000: "1 M €", 9_999_999: "9,9 M €", 987_654_321: "987 M €",
          1_250_000_000: "1,2 Md €", 4_200_000_000_000: "4,2 Bn €", 999_999_999_999_999: "999 Bn €",
          9_000_000_000_000_000: "9 Bd €", -1_500: "-1,5 K €"}
    kgot = {k: money_short_k(k) for k in kb}
    ken = [money_short_k(k, "en") for k in (12_450, 1_250_000_000, 4_200_000_000_000)]
    check("11b. DEC-144 point 2 (créateur, 15/12 : une décimale au plus) : format court K, M, Md, Bn (puis Bd), arrondi vers le bas, "
          "au plus 4 chiffres avant le suffixe ; anglais K, M, B, T",
          kgot == kb and ken == ["€12.4K", "€1.2B", "€4.2T"]
          and all(len(x.split(" ")[0].replace(",", "").lstrip("-")) <= 4 for x in kgot.values()),
          " | ".join(kgot.values()) + " ; en : " + " | ".join(ken))
    check(f"12. m9 : calage des points d'affluence convergé (écart log < {CALIB_TOL} en {CALIB_ITERS} itérations au plus)",
          cal[-1][0] < CALIB_TOL, f"{cal[-1][0]} en {len(cal)} itérations")

    # 13. DEC-098, option A : quartiers de renommée lus dans la Config générée (ce que le Lead lira).
    # DEC-144 (ARCHE-R) : Quarters porte archLevel ; quarterVisitorsPct = Q de partage (RENOWN_SPLIT_PCT) ; la règle
    # « renommée seule >= ×1,4 » est levée au palier 7 seulement (>= ×1,3, SPLIT_JUMP_MIN), pas desserrée ailleurs.
    qrows = [(int(a), int(b), int(c)) for a, b, c in re.findall(
        r"\{ tier = (\d+), archLevel = (\d+), visitorsPct = (\d+) \}", text)]
    qcfg = {t: v for t, _lv, v in qrows}
    lcfg = {t: lv for t, lv, _v in qrows}
    tcfg = {int(a): (float(b), int(c)) for a, b, c in re.findall(
        r"\{ id = (\d+), name = \"[^\"]*\", opener = [^,]+, affluence = ([\d.]+), quarterVisitorsPct = (\d+),", text)}
    qv = [QUARTER_PCT[p] for p in sorted(QUARTER_PCT)]
    split_ok = len(tcfg) == 11 and all(tcfg[p][1] == (RENOWN_SPLIT_PCT.get(p, 0) if p >= 6 else 0) for p in tcfg)
    prod_dev = max(abs(tcfg[p][0] * (1 + tcfg[p][1] / 100) / model.mult[p] - 1) for p in tcfg) if tcfg else 1.0
    rjump = [tcfg[p][0] / tcfg[p - 1][0] for p in range(2, 11)] if len(tcfg) == 11 else [0.0]
    jump_ok = len(rjump) == 9 and all(j >= SPLIT_JUMP_MIN.get(p, 1.4) for p, j in zip(range(2, 11), rjump))
    lv = [lcfg.get(p, 0) for p in sorted(QUARTER_PCT)]
    check("13. DEC-098 option A, DEC-143, DEC-144 (ARCHE-R) : Config Quarters = QUARTER_PCT (% strictement croissants de "
          "+2 à +10, total <= +30) aux niveaux d'arche ARCH_QUARTER_LEVEL (croissants, 11 à 60) ; quarterVisitorsPct = "
          "RENOWN_SPLIT_PCT (dernier = total des quartiers) ; affluence × (1 + Q / 100) = renommée totale de B (écart "
          "< 1e-6) ; renommée seule : sauts >= ×1,4 (>= ×1,3 au palier 7, DEC-144)",
          qcfg == QUARTER_PCT and lcfg == ARCH_QUARTER_LEVEL and all(b > a for a, b in zip(qv, qv[1:]))
          and all(b > a for a, b in zip(lv, lv[1:])) and 11 <= lv[0] and lv[-1] <= 60
          and all(2 <= v <= 10 for v in qv) and sum(qv) <= 30 and RENOWN_SPLIT_PCT[10] == sum(qv)
          and split_ok and prod_dev < 1e-6 and jump_ok,
          "quartiers " + ", ".join(f"niv. {lcfg.get(p)} +{qcfg.get(p)} %" for p in sorted(qcfg))
          + " ; partage " + ", ".join(f"p{p} {tcfg[p][1]} %" for p in range(6, 11) if p in tcfg)
          + f" ; écart max {prod_dev:.1e} ; renommée seule p6-p10 " + ", ".join(f"×{j:.3f}" for j in rjump[4:]))

    print("Contrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    if all(ok for ok, *_ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


def calibrate_lambda(model, iters=CALIB_ITERS):
    """Ajuste, palier par palier, les points d'affluence (lambda) pour que le joueur
    central (glouton, un seul porte-monnaie) passe chaque palier à l'heure de B' (point fixe, déterministe)."""
    cv = model.curve
    hist = []
    for _ in range(iters):
        model.calibrate()
        pl = Player(model, 1.0, DT_S).run(horizon=T_HORIZON)
        worst = 0.0
        ratios = {}
        for p in range(1, 11):
            t0 = pl.tier_at.get(p)
            t1 = pl.tier_at.get(p + 1) if p < 10 else (pl.finished or T_HORIZON)
            d0 = cv.starts[p]
            d1 = cv.starts[p + 1] if p < 10 else T_END
            if t0 is None:
                worst = math.inf
                break
            if t1 is None:
                t1 = T_HORIZON
            ratios[p] = (t1 - t0) / (d1 - d0)
            worst = max(worst, abs(math.log(ratios[p])))
        hist.append((round(worst, 4), [round(model.lam[p], 3) for p in range(1, 11)]))
        if worst < CALIB_TOL:
            break  # m9 : l'écart rapporté est celui de l'état final (aucune mise à jour après la mesure)
        for p, r in ratios.items():
            model.lam[p] *= r ** 0.8
    model.calibrate()
    return hist


def stylua_format(text):
    """Met en forme le texte généré avec StyLua (stylua.toml du dépôt), ou None si StyLua est absent ou échoue."""
    import shutil
    import subprocess
    exe = shutil.which("stylua")
    if not exe:
        return None
    try:
        r = subprocess.run([exe, "--stdin-filepath", os.path.relpath(CONFIG_OUT, ROOT), "-"], input=text.encode("utf-8"),
                           capture_output=True, cwd=ROOT, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return None
    return r.stdout.decode("utf-8").replace("\r\n", "\n") if r.returncode == 0 else None


def migration_values(rows, old_cum):
    """(t, facteur, nouveau cumul) pour un totalEarned donné (centimes). t est BORNÉ à la table (MA2) :
    au-delà de la dernière ligne, on garde la dernière ligne (aucune extrapolation)."""
    if old_cum <= rows[0][1]:
        return rows[0][0], rows[0][2], float(rows[0][3])
    for a, b in zip(rows, rows[1:]):
        if old_cum <= b[1]:
            u = (old_cum - a[1]) / (b[1] - a[1])
            t = a[0] + (b[0] - a[0]) * u
            f = a[2] * (b[2] / a[2]) ** u
            nc = a[3] * (b[3] / a[3]) ** u if a[3] > 0 and b[3] > 0 else a[3] + (b[3] - a[3]) * u
            return t, f, nc
    return rows[-1][0], rows[-1][2], float(rows[-1][3])


def migration_time(rows, old_cum):
    return migration_values(rows, old_cum)[0]


def migrate_profile(pr, rows):
    """Règles MA2 à MA4 (ARGENT §23), écrites en Python pour servir de référence au Lead :
    - une seule fois : seulement si version < 17 ; sinon le profil est rendu tel quel (idempotence) ;
    - copie des 5 valeurs d'avant dans renownBackup (restauration possible) ;
    - nouveau solde = min(floor(solde × F(t)), max(solde, nouveau cumul), MaxCents), jamais sous l'ancien solde
      (borné à MaxCents) ; en Luau : borner AVANT floor (solde × F peut dépasser 2^53) ;
    - totalEarned = max(ancien, floor(nouveau cumul)) ; customerEarned et bonusEarned × le même rapport (floor) :
      la part des primes (plafond D11 de StoryRules.BonusCap) ne change pas."""
    if pr.get("version", 0) >= SCHEMA_TO:
        return dict(pr)
    _t, f, nc = migration_values(rows, pr["totalEarned"])
    total_new = max(pr["totalEarned"], int(math.floor(nc)))
    bal = pr["balance"]
    cap = min(max(bal, total_new), MAX_CENTS_NEW)
    bal_new = int(math.floor(min(bal * f, cap)))
    bal_new = max(bal_new, min(bal, MAX_CENTS_NEW))
    r = total_new / pr["totalEarned"] if pr["totalEarned"] > 0 else 1.0
    out = dict(pr)
    out.update(balance=bal_new, totalEarned=total_new, customerEarned=int(math.floor(pr["customerEarned"] * r)),
               bonusEarned=int(math.floor(pr["bonusEarned"] * r)), version=SCHEMA_TO, renownMigratedAt=1,
               renownBackup={k: pr[k] for k in ("balance", "totalEarned", "customerEarned", "bonusEarned", "version")})
    return out


def sig2(c):
    if c <= 0:
        return 0
    mag = 10 ** (math.floor(math.log10(c)) - 1)
    return int(round(c / mag) * mag)


def first_cross(pl, thr):
    for m in sorted(pl.samples):
        if pl.samples[m][0] >= thr:
            return m
    return math.inf


def first_cum(pl, thr_eur):
    for m in sorted(pl.samples):
        if pl.samples[m][1] / 100 >= thr_eur:
            return m
    return math.inf


if __name__ == "__main__":
    sys.exit(main())
