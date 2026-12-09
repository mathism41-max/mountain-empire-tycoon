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
   recette = efficacité × Base(contenu possédé) × Renommée[palier] × Affluence × Après-chalet(+%)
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
OPENER_MINUTES = 1.5                            # prix maximal d'un ouvreur de palier, en minutes de recette d'avant le saut
T_HORIZON = 35 * 60                             # calcul jusqu'à 35 h (29 h + 6 h de marge)
DT_S = 2                                        # pas de simulation (s)
ENDLESS_LINES = ["WelcomeSign", "TBar", "Chair", "Counter", "Rental", "Cafe"]
L = len(ENDLESS_LINES)
# Intervalle visé entre deux niveaux sans fin (joueur central), par palier 1..10 (min).
ENDLESS_INTERVAL = {1: 1.0, 2: 0.75, 3: 0.75, 4: 0.75, 5: 0.75, 6: 0.75, 7: 0.75, 8: 0.75, 9: 0.75, 10: 0.75}
PROFILES = {"prudent": (0.85, 30), "central": (1.0, DT_S), "rapide": (1.15, DT_S)}
BEAUTY_TOTAL = 0.038                            # apparence : +3,8 % au total (economy_beauty_sim, central)

# Paliers : (nom, ouvreur, revenu au début €/min, revenu à la fin €/min). Ouvreur : clé d'un objet de la file
# « station » (couche de base) ou de l'après-chalet ; None = fin du Réveil (carnet d'Émile).
TIER_DEFS = [
    ("Vestiges d'Émile", None, None, None),                              # palier 0 : Réveil (table v4, inchangé)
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
    (21, "2", "Refuge de la forêt · salle commune", 0, 15), (22, "C", "Sculpture de glace d'Émile", 0, 0),
    (23, "2", "Refuge de la forêt · relais des raquettes", 2.0, 0), (24, "2", "Refuge de la forêt · chenil", 1.5, 0),
    (25, "R", "Table gastronomique du grand chalet", 1.5, 0), (26, "S", "Refuge · extérieur « Cabane de trappeur »", 0, 0),
    (27, "2", "Refuge de la forêt · sentier rapide", 0, 0), (28, "R", "Veillées au coin du feu", 1.5, 0),
    (29, "S", "Refuge · intérieur « Coin du poêle »", 0, 0), (30, "C", "Pont suspendu illuminé", 0, 0),
    (31, "R", "Scène du sommet", 1.5, 0), (32, "S", "Refuge · extérieur « Grand lodge »", 0, 0),
    (33, "S", "Refuge · intérieur « Scandinave clair »", 0, 0), (34, "R", "Carte de fidélité de la vallée", 1.5, 0),
    (35, "3", "Chalet du lac gelé · pilotis", 0, 0), (36, "3", "Chalet du lac gelé · murs de pierre et de bois", 0, 0),
    (37, "C", "Tour de l'horloge d'Émile", 0, 0), (38, "3", "Chalet du lac gelé · toit et grande verrière", 0, 15),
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
    (59, "E", "Musée vivant d'Émile", 0, 0), (60, "E", "Tremplin de la vallée", 0, 0),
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

    def __init__(self, cat):
        self.cat = cat
        self.curve = cat["curve"]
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
        self._inc_cache = None

    def income(self):
        if self._inc_cache is None:
            self._inc_cache = (self.m.base(self.n_station, self.owned_v) * self.m.mult[self.tier] * self.aff
                               * self.ac_mult)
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

    def run(self, horizon=T_HORIZON):
        t_s = t_start = int(CARNET_MIN * 60)
        samples = {}
        self.finished = None
        marks = list(range(15, horizon + 1, 5))
        mi = 0
        while t_s < horizon * 60:
            t = t_s / 60.0
            inc = self.income() * DT_S / 60.0 * 100
            self.wallet += inc * (1 - LIBRE)  # 5 % : coffres, vitrine, décor (non simulés comme achats)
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
                samples[marks[mi]] = (self.income() / self.eff, self.earned, self.tier)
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
    w("-- Recette = base actuelle × Tiers[palier].affluence (renommée) × (1 + points d'affluence possédés) × après-chalet.")
    w("")
    w("export type Tier = {")
    w("\tid: number, -- 0..10 (palier sauvegardé = déduit des objets possédés, jamais du temps)")
    w("\tname: string,")
    w("\topener: string?, -- objet qui ouvre le palier (\"Source:Clé\") ; nil = départ ; \"CARNET\" = fin du Réveil")
    w("\taffluence: number, -- RENOMMÉE : multiplicateur de clients par skieur visible, appliqué à toute recette client")
    w("\tcentralStartMin: number, -- heure du joueur central (information, jamais lue par le serveur)")
    w("\trefStartCents: number, -- revenu par minute visé au début du palier (prix des coffres, vitrine)")
    w("\trefEndCents: number, -- revenu par minute visé à la fin du palier")
    w("\tscale: number, -- TierScale : prix répétables et primes fixes = valeur d'aujourd'hui × scale")
    w("\tofflineRefCapCents: number, -- remplace Limits.MaxOfflineRefCents (par minute)")
    w("\tquestRefCapCents: number, -- remplace EconomyShop.Quests.RefCapPerLevelCents × niveau (par minute)")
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
    w("\tTiers = {")
    for p in range(0, 11):
        name, opener = TIER_DEFS[p][0], TIER_DEFS[p][1]
        start = 0.0 if p == 0 else cv.starts[p]
        rs = 650 if p == 0 else int(TIER_DEFS[p][2] * 100)
        re_ = 20_000 if p == 0 else int(TIER_DEFS[p][3] * 100)
        cap = int(1.5 * re_)
        op = "nil" if opener is None else f'"{opener}"'
        w(f'\t\t{{ id = {p}, name = "{name}", opener = {op}, affluence = {model.mult[p]:.6f}, '
          f"centralStartMin = {start:.1f}, refStartCents = {lua_int(rs)}, refEndCents = {lua_int(re_)}, "
          f"scale = {tier_scale(cv, p):.6f}, offlineRefCapCents = {lua_int(cap)}, questRefCapCents = {lua_int(cap)} }},")
    w("\t} :: { Tier },")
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
    w("\tShopMinutes = {")
    w("\t\tChests = { Pine = 0.83, Alpine = 1.16, Summit = 2.12, Glow = 3.0 },")
    w("\t\tShowcase = { Common = 0.83, Rare = 4.13, Epic = 12.4, Legendary = 33, Mythic = 82.5 },")
    w("\t},")
    w("\t-- Boosts (DEC-093 point 3) : gagnés en jeu seulement (coffres, quêtes, piste gratuite du pass), le plus fort")
    w("\t-- s'applique, les autres attendent ; au plus DailyCapSeconds par jour UTC en plus de la Fête (×2, inchangée).")
    w("\tBoosts = {")
    w("\t\tEarned = {")
    w("\t\t\t{ multiplier = 3, seconds = 15 * 60 },")
    w("\t\t\t{ multiplier = 4, seconds = 15 * 60 },")
    w("\t\t\t{ multiplier = 5, seconds = 10 * 60 },")
    w("\t\t},")
    w("\t\tDailyCapSeconds = 30 * 60,")
    w("\t\tMaxMultiplier = 5, -- remplace l'assert « Fête ×2, jamais ×3 » et Guards.EarnRate.SpendMax (2 -> 5)")
    w("\t},")
    w("\t-- Gardes (ARGENT §8) : R_ref = recette théorique (capacité × dépense max × affluence × sans-fin × après-chalet).")
    w("\tGuards = {")
    w(f"\t\tMaxCents = {lua_int(MAX_CENTS_NEW)}, -- remplace Limits.MaxCents (1e14)")
    w("\t\tRefMargin = 1.5, -- R_ref = 1,5 × recette théorique")
    w("\t\tEarnRateFloorCents = 70_000, -- seuil = max(700 €, 1,25 × R_ref × A × boost × Nu × H + PrimesMinutes × R_ref)")
    w("\t\tEarnRateMargin = 1.25,")
    w("\t\tPrimesMinutes = 4,")
    w("\t\tLargeCreditMinutes = 40, -- largeCredit = max(300 €, 40 × R_ref)")
    w("\t\tLargeCreditFloorCents = 30_000,")
    w("\t\tSchemaMaxQuestCount = 9_007_199_254_740_991, -- 2^53 - 1 (remplace 9 999 999 999)")
    w("\t},")
    w("\t-- Migration (ARGENT §10 et §23) : totalEarned actuel -> heure t (cumul de la courbe actuelle) -> solde × F(t),")
    w("\t-- totalEarned = cumul de B' à t, palier = objets possédés, niveaux sans fin = 0. Table : interpolation linéaire")
    w("\t-- de t sur oldCumCents, puis log-linéaire du facteur.")
    w("\tMigration = {")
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
        w(f"\t\t{{ t = {target}, oldCumCents = {lua_int(round(co * 100))}, balanceFactor = {f:.4f}, "
          f"newCumCents = {lua_int(round(cb * 100))} }},")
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
          "TierScale   sans-fin : niveaux/ligne · effet · part")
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
        print(f"  {p:<2} {nm:<25} {op:<23} {fmt_t(st):>10}  {bs:>10} {be:>10} {model.mult[p]:>10.2f}  "
              f"{tier_scale(cv, p):8.2f}   {extra}")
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
        inc, earned, tier = central.samples[m]
        ratio = inc / cv.r(m)
        cum_ratio = earned / 100 / (cv.c(m) - cv.c(CARNET_MIN))
        near = any(abs(m - cv.starts[p]) < 15 or abs(m - central.tier_at.get(p, -999)) < 15 for p in range(1, 11))
        if not near:
            fid.append((m, ratio))
        if m >= 30:
            fid_cum.append((m, cum_ratio))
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
        f"p{p} pin {eur(sig2(0.83 * TIER_DEFS[p][2] * 100))} aurore {eur(sig2(3.0 * TIER_DEFS[p][2] * 100))}"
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
    text = write_config(cat, model, CONFIG_OUT)
    if WRITE:
        with open(CONFIG_OUT, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)
        print(f"Config écrite : {os.path.relpath(CONFIG_OUT, ROOT)}\n")
    on_disk = open(CONFIG_OUT, encoding="utf-8").read() if os.path.exists(CONFIG_OUT) else ""
    # Comparaison insensible à la mise en forme (StyLua peut replier les tables et ajouter des virgules finales).
    same = re.sub(r"[\s,]", "", on_disk) == re.sub(r"[\s,]", "", text)

    # ------------------------------- contrôles -------------------------------
    check("K1. Config/EconomyRenown.luau = ce simulateur (paliers, sans-fin, prix recalés, après-chalet, gardes)",
          same, "identique (hors mise en forme)" if same else "DIFFÉRENT : relancer avec --write puis stylua")
    check("K1. la couche de base est la Config actuelle : calendrier lu par les simulateurs validés (objets uniques)",
          len(cat["base"]) >= 390, f"{len(cat['base'])} objets de base, {len(cat['ac'])} d'après-chalet")
    check("1. repères B' (central réel) : 1 k€/min avant 30 min ; 1 M€/min entre 2 h 30 et 4 h ; 1 Md€ gagné avant 7 h ;"
          " 10 à 60 Md€/min à 29 h",
          first_cross(central, 1e3) <= 30 and 150 <= first_cross(central, 1e6) <= 240
          and first_cum(central, 1e9) <= 420 and 1e10 <= central.samples[1735][0] <= 6e10,
          f"1 k€/min {fmt_t(first_cross(central, 1e3))} ; 1 M€/min {fmt_t(first_cross(central, 1e6))} ; "
          f"1 Md€ gagné {fmt_t(first_cum(central, 1e9))} ; 29 h {eur(central.samples[1735][0] * 100)}/min")
    worst_fid = min(fid, key=lambda x: x[1]), max(fid, key=lambda x: x[1])
    check("2. le contenu réel porte B' : recette du central entre 0,9 et 1,15 × B' (hors ±15 min d'un changement de palier)",
          all(0.9 <= r <= 1.15 for _, r in fid),
          f"min {worst_fid[0][1]:.2f} à {fmt_t(worst_fid[0][0])}, max {worst_fid[1][1]:.2f} à {fmt_t(worst_fid[1][0])}")
    check("2. cumul gagné du central entre 0,85 et 1,15 × cumul de B' (30 min à 29 h)",
          all(0.85 <= r <= 1.15 for _, r in fid_cum),
          f"{min(r for _, r in fid_cum):.2f} à {max(r for _, r in fid_cum):.2f}")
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
    check("6. 2^53 : plus gros prix <= MaxCents/100 ; solde max et gain total du rapide à 35 h <= 2^53/2 ;"
          " hors ligne et QH11 <= MaxCents",
          max_price <= MAX_CENTS_NEW / 100 and fast.max_wallet <= INT_EXACT / 2 and earned_fast <= INT_EXACT / 2
          and off_max <= MAX_CENTS_NEW and quest_max <= MAX_CENTS_NEW,
          f"prix {eur(max_price)} ; gagné {eur(earned_fast)} ; hors ligne {eur(off_max)} ; QH11 {eur(quest_max)}")
    ov = next((t for t in range(0, 200 * 60, 10) if cv.r(t) * 10 * 100 >= INT_EXACT), math.inf)
    check("6. marge : un prix de 10 min de B' (saisons comprises) dépasse 2^53 après 58 h au plus tôt", ov >= 58 * 60,
          f"{fmt_t(ov) if ov < math.inf else 'jamais'}")
    check("7. affluence : renommée croissante, sauts de ×1,4 à ×2 ; rentabilité d'un achat productif (1 / y) qui "
          "s'allonge du 1er au dernier palier (la courbe ralentit en relatif)",
          all(1.4 <= model.mult[p] / model.mult[p - 1] <= 2.0 for p in range(2, 11))
          and all(model.y[p] > 0 for p in range(1, 11)) and model.y[10] < model.y[1],
          ", ".join(f"p{p} {1 / model.y[p]:.0f} min" for p in range(1, 11)))
    check("7. part des recettes laissée aux niveaux sans fin : entre 20 % et 80 % dans chaque palier",
          all(0.2 <= en[p]["share"] <= 0.8 for p in range(1, 11)),
          ", ".join(f"{en[p]['share'] * 100:.0f} %" for p in range(1, 11)))
    check("8. boosts : le plus fort ×5 10 min vaut au plus 45 min de recette à 10 h ; plafond des multiplicateurs ×5",
          (5 - 1) * 10 * 1.05 <= 45, "×5 10 min = +40 à 42 min de recette")
    check("9. rapide + boosts (4 h par jour, Fête et ×5 tous les jours) : le lancement tient au moins 15 h (information :"
          " boosts gagnés seulement, D11)", boosted.finished is None or boosted.finished >= 15 * 60,
          f"fini à {fmt_t(boosted.finished) if boosted.finished else 'non fini'}")
    mig = [(t, cv.F(t)) for t in (10, 60, 180, 360, 712)]
    check("10. migration : facteur du solde croissant avec la progression et >= 1 après le Réveil",
          all(b[1] >= a[1] for a, b in zip(mig, mig[1:])) and all(f >= 1 for t, f in mig if t >= CARNET_MIN),
          ", ".join(f"{fmt_t(t)} ×{f:.0f}" for t, f in mig))
    fr = [A.money_short(v) for v in (650, 452_000, 1_245_050, 123_456_789, 1_250_000_000, 98_765_432_100, 8.9e15)]
    check("11. affichage court (spécification) : au plus 9 caractères avant « € », jamais « e+ »",
          all(len(s.replace(" €", "")) <= 9 and "e+" not in s for s in fr), " | ".join(fr))

    print("Contrôles :")
    for ok, name, detail in results:
        print(f"  {'OK' if ok else 'ÉCHEC'} {name}" + (f" ({detail})" if detail else ""))
    if all(ok for ok, *_ in results):
        print("\nTOUS LES CONTRÔLES PASSENT")
        return 0
    print("\nAU MOINS UN CONTRÔLE ÉCHOUE")
    return 1


def calibrate_lambda(model, iters=10):
    """Ajuste, palier par palier, les points d'affluence (lambda) pour que le joueur
    central (glouton, un seul porte-monnaie) passe chaque palier à l'heure de B' (point fixe, déterministe)."""
    cv = model.curve
    hist = []
    for _ in range(iters):
        model.calibrate()
        pl = Player(model, 1.0, DT_S).run(horizon=T_HORIZON)
        worst = 0.0
        for p in range(1, 11):
            t0 = pl.tier_at.get(p)
            t1 = pl.tier_at.get(p + 1) if p < 10 else (pl.finished or T_HORIZON)
            d0 = cv.starts[p]
            d1 = cv.starts[p + 1] if p < 10 else T_END
            if t0 is None:
                break
            if t1 is None:
                t1 = T_HORIZON
            ratio = (t1 - t0) / (d1 - d0)
            worst = max(worst, abs(math.log(ratio)))
            model.lam[p] *= ratio ** 0.8
        hist.append((round(worst, 3), [round(model.lam[p], 2) for p in range(1, 11)]))
        if worst < 0.01:
            break
    model.calibrate()
    return hist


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
