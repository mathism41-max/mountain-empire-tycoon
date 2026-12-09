"""Village de montagne (DEC-043, DEC-048, DEC-057, DEC-060) : déblocage, prix, rythme, effets, sauvegarde, budgets.

Propriétaire : game-economy-designer. Référence : docs/design/VILLAGE.md.
Usage : PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_village_sim.py [-v]
Python 3 standard, sans dépendance, déterministe.

Modèle (hypothèses écrites, ce n'est PAS un miroir du serveur) :
- Recettes des skieurs : courbe v4 de l'étude de 0 à 25 min (skilltree_xp_sim.V4_EUR), puis 393 € × (t / 25) ^ i_exp
  par minute ; clients servis : V4_SERVED puis 31 × (t / 25) ^ c_exp par minute (scénarios de skilltree_xp_sim).
  Primes, boosts, arbre de compétences et suite VIP non comptés (chiffres prudents).
- Déblocage : le 1 000e client accueilli (stats.skiersWelcomed), calculé sur le cumul des clients servis.
- À partir du déblocage, le joueur met une part `share` de ses recettes dans le village (porte-monnaie séparé).
  Le « pressé » y met 100 % (pire cas : village le plus rapide). Le grand chalet garde ses 30 % (GRAND_CHALET §3.1).
- Plaques : les 3 prochains achats de la liste non encore achetés sont ouverts ; le joueur prend le moins cher dès
  qu'il peut le payer (prix croissants : il suit l'ordre conseillé).
- Deux lectures de l'effet sur les recettes :
  * « dans la courbe » (hypothèse principale) : la courbe centrale est celle d'une station qui construit aussi le
    village ; le village est l'une des sources de sa croissance. Les recettes ne changent pas ; on mesure la part de
    la croissance qui vient du village et la rentabilité de chaque plaque.
  * « au-dessus de la courbe » (sensibilité, pire cas d'inflation) : l'effet du village s'ajoute à la courbe.
- Effet d'une plaque : `arr` = % de clients en plus (toutes les dépenses suivent) ; `shop` = (part %, prix €) payé par
  chaque client encaissé (même règle que les petits endroits, CONSTRUCTION_ENCADREE §5.5) ; `beauty`, `sat`, `pat`
  (patience au guichet, secondes) : pas d'argent compté (décor, satisfaction, confort ; prudent).
- Poste de secours (v1.1) : `pat` = +10 s de patience au guichet, plafonné à 80 s au total (règle `rescue_bonus`) :
  le poste ne retire rien aux autres sources et ne fait jamais dépasser 80 s ; sans effet si les autres sources y sont déjà.

Contrôles :
1. Déblocage : central entre 35 et 45 min ; jamais avant le télésiège d'Émile (26 min) ; tous les profils avant 50 min.
2. Central (part 30 %) : 1re plaque moins de 2 min après le déblocage ; village complet entre 2 h 30 et 3 h 30.
3. Pressé (central, 100 %) : village complet entre 1 h 15 et 2 h.
4. Rythme (central 30 %) : 5 premiers écarts <= 4 min ; tout écart <= 10 min ; écart moyen entre 4 et 8 min.
   Avec le grand chalet (30 %) en même temps : du déblocage à 3 h, jamais plus de 10 min sans un achat de chalet ou
   de village.
5. Prix : centimes entiers, multiples de 50 €, croissants dans l'ordre conseillé ; total <= 30 % des recettes
   centrales cumulées à 3 h 30.
6. Rentabilité (central, au moment de l'achat) : les 5 premières plaques qui rapportent <= 35 min ; toutes <= 120 min.
7. Effet total : clients en plus <= 40 % ; part de la croissance des recettes (déblocage -> 3 h) venue du village
   <= 50 % (le reste : alpha, pastilles, arbre) ; au-dessus de la courbe, le grand chalet central reste >= 4 h 30 (DEC-068, abaissé de 5 h) ;
   XP des 25 plaques <= 4 niveaux et <= 10 % des niveaux gagnés pendant la construction.
8. Plaques visibles : 3 offres au plus, 4 plaques au plus (une 1re étape à 2 emplacements = 2 plaques).
9. Chaque plaque a un effet visible écrit (satisfaction : rien d'invisible).
10. Sauvegarde : un entier `vg` (25 plaques, 5 sites, 1 bit d'intro) : aller-retour exact ; JSON du pire cas
    <= 16 octets ; profil au pire cas (15 451 + vg + record XP éventuel) <= 16 384 avec >= 900 octets de marge.
11. Budgets : triangles du village complet <= 120 000 ; PNJ du village dans le budget de la vallée.
12. Poste de secours : +10 s de patience au guichet, plafond 80 s au total ; la règle ne réduit jamais la patience
    d'une autre source, ne dépasse jamais max(autres sources, 80 s) et reste sans effet avant la 1re embauche.
13. Emprises du §2.3 (VILLAGE.md) : aucun recouvrement entre bâtiments (sites A et B compris), rien sur la Grand-Rue
    (hors porte) ni sur la place ronde (hors fontaine, sapin, kiosque).
"""

from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_grand_chalet_sim as GC  # noqa: E402

VERBOSE = "-v" in sys.argv

# ---------------------------------------------------------------------------
# Plaques du village, ordre conseillé (= index sauvegardé, bit 0 à 24 ; ne jamais réordonner).
# (n, id, bâtiment, étape/étapes, nom, prix centimes, sites ("AB" = 2 emplacements au choix, "F" = place fixe),
#  effet {arr: %, shop: (part %, prix €) total après l'étape, beauty, sat}, effet visible)
# ---------------------------------------------------------------------------
PLATES = [
    (1, "Gate", "Porte", (1, 1), "Porte du village", 15_000, "F",
     dict(arr=2), "l'arche sort de la neige, la Grand-Rue se déneige, les premiers clients montent à pied"),
    (2, "Station1", "Gare", (1, 3), "Gare : quai et abri", 40_000, "AB",
     dict(arr=5), "sifflet, le petit train s'arrête pour la 1re fois, 3 voyageurs descendent"),
    (3, "Shop1", "Boutique1", (1, 1), "Boutique (souvenirs)", 50_000, "F",
     dict(shop=(25, 2.00)), "l'enseigne « Boutique » s'allume, vitrine éclairée, « +2,00 € » au-dessus"),
    (4, "Lodge1", "Hotes1", (1, 1), "Chalet d'hôtes 1", 65_000, "F",
     dict(arr=3), "volets qui s'ouvrent, fumée de cheminée, une famille sort avec ses skis"),
    (5, "Cafe", "Cafe", (1, 1), "Café du village", 75_000, "F",
     dict(shop=(25, 2.00)), "terrasse et parasols, enseigne « Café », deux clients s'attablent"),
    (6, "Rescue", "Poste", (1, 1), "Poste de secours", 85_000, "F",
     dict(pat=10), "pastille à croix blanche qui s'allume sur le toit rouge, un pisteur sort et salue ; « Patience au guichet +10 s »"),
    (7, "Fountain", "Fontaine", (1, 1), "Fontaine gelée", 95_000, "F",
     dict(beauty=5), "l'eau gèle en stalactites (particules), la place prend vie"),
    (8, "Station2", "Gare", (2, 3), "Gare : bâtiment voyageurs", 110_000, "F",
     dict(arr=3), "le bâtiment descend en place, guichet de la gare allumé, le train amène plus de monde"),
    (9, "Rink1", "Patinoire", (1, 2), "Patinoire : glace et bordures", 135_000, "AB",
     dict(shop=(10, 2.50), sat=1), "la glace se forme en un balayage, deux patineurs entrent"),
    (10, "Lodge2", "Hotes2", (1, 1), "Chalet d'hôtes 2", 145_000, "F",
     dict(arr=2), "volets, fumée, lumière aux fenêtres"),
    (11, "Shop2", "Boutique2", (1, 1), "Boutique (sport)", 170_000, "F",
     dict(shop=(20, 2.50)), "enseigne « Boutique », skis en vitrine"),
    (12, "XmasTree", "Sapin", (1, 1), "Grand sapin illuminé", 180_000, "F",
     dict(beauty=5), "les guirlandes s'allument de bas en haut, étoile au sommet"),
    (13, "Resto1", "Restaurant", (1, 2), "Restaurant : salle et cuisine", 210_000, "AB",
     dict(shop=(10, 4.00)), "le restaurant sort de la neige, cuisine éclairée, fumée"),
    (14, "Station3", "Gare", (3, 3), "Gare : horloge, verrière, 3e voiture", 255_000, "F",
     dict(arr=4, beauty=5), "l'horloge sonne, la verrière se pose, le train passe à 3 voitures"),
    (15, "Lodge3", "Hotes3", (1, 1), "Chalet d'hôtes 3", 270_000, "F",
     dict(arr=2), "volets, fumée, un couple sort"),
    (16, "Inn1", "Auberge", (1, 3), "Auberge : rez et premières chambres", 290_000, "AB",
     dict(arr=2), "fondations et rez sortent de la neige, échafaudage, lanternes"),
    (17, "Bandstand", "Kiosque", (1, 1), "Kiosque à musique", 305_000, "F",
     dict(beauty=5, sat=1), "le kiosque se pose, une musique douce démarre sur la place"),
    (18, "Resto2", "Restaurant", (2, 2), "Restaurant : terrasse et cheminée", 330_000, "F",
     dict(shop=(20, 4.50), beauty=5), "terrasse chauffée, braseros, plus de couverts"),
    (19, "Shop3", "Boutique3", (1, 1), "Boutique (fromages et douceurs)", 350_000, "F",
     dict(shop=(20, 2.50)), "enseigne « Boutique », étal dehors"),
    (20, "Inn2", "Auberge", (2, 3), "Auberge : étage et balcons", 390_000, "F",
     dict(arr=3, beauty=5), "l'étage descend en place, balcons fleuris de sapin"),
    (21, "Rink2", "Patinoire", (2, 2), "Patinoire : chalet des patins et guirlandes", 410_000, "F",
     dict(shop=(20, 3.00), sat=1, beauty=5), "chalet des patins, guirlandes au-dessus de la glace, plus de patineurs"),
    (22, "StreetLights", "Rue", (1, 1), "Éclairage de la Grand-Rue", 460_000, "F",
     dict(beauty=5), "16 lampadaires s'allument l'un après l'autre en descendant la rue"),
    (23, "Igloo1", "Igloos", (1, 2), "Village d'igloos : 3 igloos", 485_000, "AB",
     dict(arr=3), "trois igloos se montent bloc par bloc, entrées éclairées"),
    (24, "Igloo2", "Igloos", (2, 2), "Village d'igloos : bar de glace et 2 igloos", 500_000, "F",
     dict(beauty=5, sat=1), "bar de glace bleuté qui s'allume, deux igloos de plus, clients assis aux peaux"),
    (25, "Inn3", "Auberge", (3, 3), "Auberge : toit, enseigne et lumières", 525_000, "F",
     dict(arr=4, beauty=5), "toit enneigé, enseigne « Auberge », échafaudage retiré, cinématique « Le village renaît »"),
]
IDS = [p[1] for p in PLATES]
PRICE = {p[1]: p[5] for p in PLATES}
SITES = {p[1]: p[6] for p in PLATES}
EFFECT = {p[1]: p[7] for p in PLATES}
NAME = {p[1]: p[4] for p in PLATES}
BUILDING = {p[1]: p[2] for p in PLATES}
VISIBLE = {p[1]: p[8] for p in PLATES}
TWO_SITE_BUILDINGS = ["Gare", "Patinoire", "Restaurant", "Auberge", "Igloos"]  # bit 25 + index = site B

UNLOCK_CLIENTS = 1000  # 1 000e client accueilli (stats.skiersWelcomed)
EMILE_CHAIR_S = 26 * 60  # télésiège d'Émile réparé (parcours conseillé)
OPEN_OFFERS = 3
MAX_PLATES = 4
SHARE_CENTRAL = 0.30
CHALET_SHARE = 0.30

# XP (skilltree_xp_sim.XP) : chaque étape = nouvel objet (record = le bit de la plaque) ; décor de la place = pastille
XP_BUILD = SIM.XP["pct_build"]  # 0,15 du niveau en cours
XP_DECOR = SIM.XP["pct_step"]  # 0,05
DECOR = {"Fountain", "XmasTree", "Bandstand", "StreetLights"}
LEVEL_AT_UNLOCK = 18  # ARBRE_COMPETENCES_XP §0 : niveau 13 à 25 min, 24 à 1 h (interpolé à 40 min)
LEVEL_AT_3H = 60

# Sauvegarde
PROFILE_BUDGET = 16_384
N_PLATES = 25  # bits 0 à 24
PROFILE_WORST_NOW = 15_451  # pire cas après le grand chalet (Lead, SaveV8.spec, 2026-12-07)
XP_RECORD_BYTES = 12  # si le Lead garde un record d'XP « copies.Village » comme pour le chalet (sinon 0)

# Art et performance (budgets proposés, VILLAGE.md §9 et §10)
ART = {  # modèle : (triangles, nombre d'exemplaires)
    "Porte": (2_000, 1), "Gare_1": (3_000, 1), "Gare_2": (5_500, 1), "Gare_3": (3_000, 1),
    "Train": (6_000, 1), "Boutique": (4_000, 3), "Cafe": (4_500, 1), "Hotes": (4_000, 3), "PosteSecours": (3_000, 1),
    "Fontaine": (2_500, 1), "Sapin": (2_500, 1), "Kiosque": (3_000, 1), "Restaurant_1": (5_000, 1),
    "Restaurant_2": (2_500, 1), "Patinoire_1": (2_500, 1), "Patinoire_2": (3_500, 1), "Auberge_1": (4_500, 1),
    "Auberge_2": (4_000, 1), "Auberge_3": (3_500, 1), "Igloo": (600, 5), "BarGlace": (1_500, 1),
    "Lampadaire": (200, 16), "MaisonEndormie": (1_800, 12), "Echafaudage": (500, 4), "Voie_Tunnels": (3_000, 1),
}
TRI_BUDGET = 120_000
NPC_VALLEY_MOBILE = 15  # TechnicalArchitecture §6 (D3), inchangé
NPC_VILLAGE_MOBILE_MAX = 6  # pris dans les 15 (voyageurs du train, patineurs)
NPC_VILLAGE_STATIC_MAX = 6  # PNJ posés (assis, au comptoir), client seul, coupés au-delà de 250 studs


def mmss(t: float) -> str:
    t = int(round(t))
    h, rest = divmod(t, 3600)
    m, s = divmod(rest, 60)
    return f"{h} h {m:02d}" if h else f"{m}:{s:02d}"


def fmt(x: float) -> str:
    return f"{x:,.0f}".replace(",", " ")


def income(t_min: float, scn: dict) -> float:
    m = int(t_min)
    if m < 25:
        return SIM.V4_EUR[m]
    return 393.0 * (t_min / 25.0) ** scn["i_exp"]


def served(t_min: float, scn: dict) -> float:
    m = int(t_min)
    if m < 25:
        return float(SIM.V4_SERVED[m])
    return 31.0 * (t_min / 25.0) ** scn["c_exp"]


def unlock_time(scn: dict) -> int:
    cum = 0.0
    for t in range(0, 6 * 3600):
        cum += served(t / 60.0, scn) / 60.0
        if cum >= UNLOCK_CLIENTS:
            return t
    return 10**9


def totals(owned) -> tuple:
    """(clients en plus en fraction, € par client encaissé) pour un ensemble de plaques possédées."""
    arr = sum(EFFECT[p].get("arr", 0) for p in owned) / 100.0
    shops = {}
    for p in IDS:  # la dernière étape possédée d'un bâtiment fixe sa part et son prix
        if p in owned and "shop" in EFFECT[p]:
            shops[BUILDING[p]] = EFFECT[p]["shop"]
    eur = sum(part / 100.0 * price for part, price in shops.values())
    return arr, eur


# Poste de secours : patience au guichet (CrewRules.CounterPatience + village). Sources existantes (Config, 2026-12-08) :
# base 60 s (Patience.AfterHireSeconds) + Amabilité 5 x 10 s + pastilles « Confort de la file » 3 x 10 s + arbre <= 40 s
# = 180 s au plus, sans plafond total. Règle du poste : +10 s, mais jamais au-delà de 80 s au total.
PATIENCE_BASE = 60
RESCUE_SECONDS = 10
PATIENCE_CAP = 80
PATIENCE_SOURCES_MAX = PATIENCE_BASE + 5 * 10 + 3 * 10 + 40


def rescue_bonus(others_s: float, ever_hired: bool = True) -> float:
    """Secondes ajoutées par le poste, `others_s` = patience au guichet sans le poste (0 = infinie, avant la 1re embauche)."""
    if not ever_hired or others_s <= 0:
        return 0.0
    return min(RESCUE_SECONDS, max(0.0, PATIENCE_CAP - others_s))


# Emprises (VILLAGE.md §2.3) : (x m, z m, cran, largeur, profondeur en studs) ; 1 stud = 0,4 m ; crans 6 et 18 : largeur le long de Z.
STUD_M = 0.4
FOOTPRINTS = {  # DEC-068 : tracé regroupé (source : economy_village_v2_sim.py ; façades à |x| = 9 m, ruelles de 4 m)
    "Gate": (0, -130, 0, 36, 8),
    "Shop1": (-13, -179.4, 18, 24, 20), "Shop2": (13, -193, 6, 24, 20), "Shop3": (-13, -191.4, 18, 24, 20),
    "Cafe": (13.4, -180.2, 6, 28, 22),
    "Fountain": (0, -218, 0, 16, 16), "Tree": (-12, -206, 0, 12, 12), "Bandstand": (12, -230, 0, 20, 20),
    "RestoA": (-15.4, -248, 18, 40, 32), "RestoB": (15.4, -248, 6, 40, 32),
    "RinkA": (-29.1, -218, 18, 72, 48), "RinkB": (29.1, -218, 6, 72, 48),
    "Lodge1": (-13.8, -275.2, 18, 24, 24), "Lodge2": (13.8, -288.8, 6, 24, 24), "Lodge3": (-13.8, -288.8, 18, 24, 24),
    "Rescue": (13, -275.2, 6, 24, 20),
    "InnA": (-17, -319.2, 18, 56, 40), "InnB": (17, -319.2, 6, 56, 40),
    "IglooA": (-112, -282, 18, 48, 40), "IglooB": (112, -282, 6, 48, 40),
    "StationA": (-55, -349.8, 12, 64, 28), "StationB": (55, -349.8, 12, 64, 28),
}
HOUSES = [(-13.8, -141.8), (13.8, -141.8), (-13.8, -153.8), (13.8, -153.8), (-13.8, -263.2), (13.8, -263.2),
          (-13.8, -300.8), (13.8, -300.8), (-76.1, -349.8), (76.1, -349.8), (-13.8, -165.8), (13.8, -165.8)]
for _i, (_x, _z) in enumerate(HOUSES, 1):
    FOOTPRINTS[f"House{_i}"] = (_x, _z, 18 if _x < 0 else 6, 24, 24)
STREET = (-6.0, 6.0, -375.0, -125.0)  # Grand-Rue : 12 m de large
PLAZA = (0.0, -218.0, 18.0)  # place ronde : centre, rayon (m)
PLAZA_DECOR = {"Fountain", "Tree", "Bandstand"}


def rect(fp) -> tuple:
    x, z, cran, w_st, d_st = fp
    w, d = w_st * STUD_M, d_st * STUD_M
    if cran in (6, 18):
        w, d = d, w
    return (x - w / 2, x + w / 2, z - d / 2, z + d / 2)


def overlap(a, b) -> bool:
    return a[0] < b[1] and b[0] < a[1] and a[2] < b[3] and b[2] < a[3]


def footprint_problems() -> list:
    rects = {k: rect(v) for k, v in FOOTPRINTS.items()}
    out = []
    names = list(rects)
    for i, k1 in enumerate(names):
        for k2 in names[i + 1:]:
            if overlap(rects[k1], rects[k2]):
                out.append(f"{k1} / {k2}")
    for k, a in rects.items():
        if k != "Gate" and k not in PLAZA_DECOR and overlap(a, STREET):
            out.append(f"{k} sur la rue")
        cx, cz, r = PLAZA
        nx, nz = min(max(cx, a[0]), a[1]), min(max(cz, a[2]), a[3])
        if k not in PLAZA_DECOR and ((nx - cx) ** 2 + (nz - cz) ** 2) ** 0.5 < r:
            out.append(f"{k} sur la place")
    return out


def multiplier(owned, t_min: float, scn: dict) -> float:
    arr, eur = totals(owned)
    per_client = income(t_min, scn) / served(t_min, scn)
    return (1.0 + arr) * (1.0 + eur / per_client)


def offers(owned) -> list:
    return [p for p in IDS if p not in owned][:OPEN_OFFERS]


def plates_shown(vis) -> int:
    return sum(2 if SITES[p] == "AB" else 1 for p in vis)


def run(scn_name: str, share: float, chalet_share: float = 0.0, chalet_discover_s: int = 34 * 60,
        on_top: bool = False, horizon_s: int = 10 * 3600):
    """Simule le village (et le grand chalet si chalet_share > 0). Rend un dict de résultats."""
    scn = SIM.SCENARIOS[scn_name]
    u = unlock_time(scn)
    wallet_v = 0.0
    wallet_c = 0.0
    owned: set = set()
    owned_c: set = set()
    buys = []  # (t, id, prix, offres visibles)
    buys_c = []
    max_shown = 0
    for t in range(0, horizon_s):
        tm = t / 60.0
        inc = income(tm, scn) * 100 / 60.0  # centimes par seconde
        if on_top:
            inc *= multiplier(owned, tm, scn)
        if t >= u and len(owned) < len(IDS):
            wallet_v += inc * share
            vis = offers(owned)
            max_shown = max(max_shown, plates_shown(vis))
            while vis:
                o = min(vis, key=lambda p: PRICE[p])
                if wallet_v + 1e-9 < PRICE[o]:
                    break
                wallet_v -= PRICE[o]
                owned.add(o)
                buys.append((t, o, PRICE[o], list(vis)))
                vis = offers(owned)
                max_shown = max(max_shown, plates_shown(vis))
        if chalet_share > 0 and t >= chalet_discover_s and len(owned_c) < len(GC.IDS):
            wallet_c += inc * chalet_share
            vis_c = GC.offers(owned_c)
            while vis_c:
                o = min(vis_c, key=lambda b: GC.PRICE[b])
                if wallet_c + 1e-9 < GC.PRICE[o]:
                    break
                wallet_c -= GC.PRICE[o]
                owned_c.add(o)
                buys_c.append((t, o))
                vis_c = GC.offers(owned_c)
        if len(owned) == len(IDS) and (chalet_share == 0 or len(owned_c) == len(GC.IDS)):
            break
    done = buys[-1][0] if len(buys) == len(IDS) else None
    done_c = buys_c[-1][0] if len(buys_c) == len(GC.IDS) else None
    gaps = [b[0] - a[0] for a, b in zip(buys, buys[1:])]
    return dict(unlock=u, buys=buys, done=done, gaps=gaps, buys_c=buys_c, done_c=done_c, max_shown=max_shown,
                scn=scn, first=buys[0][0] if buys else None)


# ---------------------------------------------------------------------------
# Sauvegarde : un entier. bits 0-24 = plaques ; bits 25-29 = site B (Gare, Patinoire, Restaurant, Auberge, Igloos) ;
# bit 30 = intro vue (cinématique de déblocage jouée).
# ---------------------------------------------------------------------------
def encode(mask: int, sites_b: int, intro: bool) -> int:
    assert 0 <= mask < 2**N_PLATES and 0 <= sites_b < 2**5
    return mask | (sites_b << N_PLATES) | (int(intro) << (N_PLATES + 5))


def decode(v: int):
    return v & (2**N_PLATES - 1), (v >> N_PLATES) & 0x1F, bool((v >> (N_PLATES + 5)) & 1)


def main() -> int:
    ok = True
    checks = []

    def check(name, cond, detail=""):
        nonlocal ok
        ok = ok and bool(cond)
        checks.append(("OK " if cond else "ÉCHEC ") + name + (f" ({detail})" if detail else ""))

    central = SIM.SCENARIOS["central"]
    total = sum(PRICE.values())
    print("Village de montagne : simulation (courbe v4 + scénarios après 25 min)\n")
    print("Plaques (ordre conseillé) :")
    for n, pid, bld, (st, nst), name, p, sites, eff, _ in PLATES:
        e = []
        if "arr" in eff:
            e.append(f"+{eff['arr']} % clients")
        if "shop" in eff:
            e.append(f"{eff['shop'][0]} % x {eff['shop'][1]:.2f} €")
        if "beauty" in eff:
            e.append(f"beauté +{eff['beauty']}")
        if "sat" in eff:
            e.append(f"satisf. +{eff['sat']}")
        if "pat" in eff:
            e.append(f"patience guichet +{eff['pat']} s (plafond {PATIENCE_CAP} s)")
        price_txt = f"{p / 100:>7,.0f}".replace(",", " ")
        print(f"  {n:>2}. {name:<44} {st}/{nst} {sites:<2} {price_txt} €  " + " ; ".join(e).replace(".", ","))
    print(f"  Total : {total / 100:,.0f} €\n".replace(",", " "))

    # --- Contrôle 5 : prix
    cum35 = GC.cumulative(int(3.5 * 3600), central) * 100
    check("5. prix entiers, multiples de 50 €, croissants dans l'ordre conseillé",
          all(isinstance(p, int) and p > 0 and p % 5_000 == 0 for p in PRICE.values())
          and all(PLATES[i][5] < PLATES[i + 1][5] for i in range(len(PLATES) - 1)))
    check("5. total <= 30 % des recettes centrales cumulées à 3 h 30", total <= 0.30 * cum35,
          f"{total / cum35 * 100:.1f} % de {cum35 / 100:,.0f} €".replace(",", " "))

    # --- Déblocage
    unl = {k: unlock_time(v) for k, v in SIM.SCENARIOS.items()}
    print("Déblocage (1 000e client) : " + " ; ".join(f"{k} {mmss(v)}" for k, v in unl.items()) + "\n")
    check("1. déblocage central entre 35 et 45 min", 35 * 60 <= unl["central"] <= 45 * 60, mmss(unl["central"]))
    check("1. jamais avant le télésiège d'Émile (26 min) ; tous les profils avant 50 min",
          all(EMILE_CHAIR_S <= v <= 50 * 60 for v in unl.values()),
          ", ".join(f"{k} {mmss(v)}" for k, v in unl.items()))

    scenarios = [
        ("central, part 30 %", "central", SHARE_CENTRAL),
        ("central, part 50 %", "central", 0.50),
        ("central, pressé (100 %)", "central", 1.00),
        ("prudent, part 25 %", "prudent", 0.25),
        ("rapide, part 30 %", "rapide", 0.30),
        ("rapide, pressé (100 %)", "rapide", 1.00),
    ]
    res = {}
    for label, scn_name, share in scenarios:
        r = run(scn_name, share)
        res[label] = r
        g = r["gaps"]
        print(f"[{label}] ouvert {mmss(r['unlock'])} ; 1re plaque {mmss(r['first'])} ; village complet "
              f"{mmss(r['done']) if r['done'] else '> 10 h'} ; écart moyen {sum(g) / len(g) / 60:.1f} min "
              f"(min {min(g) / 60:.1f}, max {max(g) / 60:.1f})")
        if VERBOSE or label.startswith("central, part 30") or label.startswith("central, pressé"):
            for t, pid, p, vis in r["buys"]:
                inc = income(t / 60.0, r["scn"])
                print(f"    {mmss(t):>7}  {NAME[pid]:<44} {fmt(p / 100):>6} € = {p / 100 / inc:4.2f} min de recette"
                      f" ({fmt(inc)} €/min)")
        print()

    c = res["central, part 30 %"]
    check("2. central 30 % : 1re plaque moins de 2 min après le déblocage", c["first"] - c["unlock"] <= 120,
          f"{(c['first'] - c['unlock']) / 60:.1f} min")
    check("2. central 30 % : village complet entre 2 h 30 et 3 h 30",
          c["done"] and 150 * 60 <= c["done"] <= 210 * 60, mmss(c["done"] or 0))
    p = res["central, pressé (100 %)"]
    check("3. pressé : village complet entre 1 h 15 et 2 h", p["done"] and 75 * 60 <= p["done"] <= 120 * 60,
          mmss(p["done"] or 0))
    g = c["gaps"]
    check("4. central 30 % : 5 premiers écarts <= 4 min", max(g[:5]) <= 4 * 60,
          " / ".join(f"{x / 60:.1f}" for x in g[:5]))
    check("4. central 30 % : tout écart <= 10 min, moyenne entre 4 et 8 min",
          max(g) <= 10 * 60 and 4 * 60 <= sum(g) / len(g) <= 8 * 60,
          f"max {max(g) / 60:.1f}, moyenne {sum(g) / len(g) / 60:.1f}")
    pr = res["prudent, part 25 %"]
    print(f"Prudent 25 % : écart max {max(pr['gaps']) / 60:.1f} min ; complet {mmss(pr['done'] or 0)}.\n")

    # --- Avec le grand chalet (30 %), dans la courbe puis au-dessus
    both = run("central", SHARE_CENTRAL, CHALET_SHARE)
    both_top = run("central", SHARE_CENTRAL, CHALET_SHARE, on_top=True)
    events = sorted([b[0] for b in both["buys"]] + [b[0] for b in both["buys_c"]])
    window = [e for e in events if both["unlock"] <= e <= 3 * 3600]
    big_gaps = [b - a for a, b in zip([both["unlock"]] + window, window + [3 * 3600])]
    check("4. avec le chalet : du déblocage à 3 h, jamais plus de 10 min sans achat de chalet ou de village",
          max(big_gaps) <= 10 * 60, f"pire attente {max(big_gaps) / 60:.1f} min, {len(window)} achats")
    print(f"Central, village 30 % + chalet 30 % (dans la courbe) : village complet {mmss(both['done'])}, "
          f"chalet complet {mmss(both['done_c'])}.")
    print(f"Même joueur, effet du village AU-DESSUS de la courbe : village complet {mmss(both_top['done'])}, "
          f"chalet complet {mmss(both_top['done_c'])} (DEC-059 : ~6 h dans la courbe).\n")

    # --- Contrôle 6 : rentabilité au moment de l'achat (central 30 %, dans la courbe)
    owned: set = set()
    paybacks = []
    print("Rentabilité de chaque plaque qui rapporte (central 30 %, au moment de l'achat) :")
    for t, pid, price, _ in c["buys"]:
        tm = t / 60.0
        before = multiplier(owned, tm, central)
        owned.add(pid)
        after = multiplier(owned, tm, central)
        gain = (after - before) * income(tm, central)  # €/min en plus (courbe sans village x multiplicateurs)
        if gain > 1e-6:
            pb = price / 100 / gain
            paybacks.append((pid, pb))
            print(f"    {NAME[pid]:<44} +{fmt(gain):>6} €/min -> rentable en {pb:5.1f} min")
    print()
    first5 = [pb for _, pb in paybacks[:5]]
    check("6. 5 premières plaques qui rapportent : rentables en <= 35 min", max(first5) <= 35,
          " / ".join(f"{x:.0f}" for x in first5))
    worst = max(paybacks, key=lambda x: x[1])
    check("6. toutes les plaques qui rapportent : rentables en <= 120 min", worst[1] <= 120,
          f"pire {NAME[worst[0]]} {worst[1]:.0f} min")

    # --- Contrôle 7 : effet total
    arr_all, eur_all = totals(set(IDS))
    m3 = multiplier(set(IDS), 180, central)
    i_u, i_3 = income(c["unlock"] / 60, central), income(180, central)
    village_part = i_3 * (1 - 1 / m3)
    growth = i_3 - i_u
    check("7. clients en plus, village complet, <= 40 %", arr_all <= 0.40, f"+{arr_all * 100:.0f} %")
    check("7. part de la croissance des recettes (déblocage -> 3 h) venue du village <= 50 %",
          village_part / growth <= 0.50,
          f"{fmt(village_part)} €/min sur {fmt(growth)} = {village_part / growth * 100:.0f} % ; "
          f"village complet = x{m3:.2f} sur les recettes ; {eur_all:.2f} € par client".replace(".", ","))
    check("7. au-dessus de la courbe, le grand chalet central reste >= 4 h 30 (DEC-068, abaissé de 5 h)", both_top["done_c"] >= 4.5 * 3600,
          mmss(both_top["done_c"]))

    # --- Contrôle 7 (suite) : XP (1re étape et étapes suivantes = nouvel objet, 15 % ; décor de la place = 5 %)
    xp = sum(XP_DECOR if p in DECOR else XP_BUILD for p in IDS)
    gained = LEVEL_AT_3H - LEVEL_AT_UNLOCK
    check("7. XP des 25 plaques <= 4 niveaux et <= 10 % des niveaux gagnés du déblocage à 3 h", xp <= 4 and
          xp / gained <= 0.10, f"{xp:.2f} niveau(x) sur {gained} ({xp / gained * 100:.0f} %)")

    # --- Contrôle 8 : plaques visibles
    check("8. jamais plus de 3 offres ni de 4 plaques visibles",
          all(len(v) <= OPEN_OFFERS for r in res.values() for *_, v in r["buys"])
          and max(r["max_shown"] for r in res.values()) <= MAX_PLATES,
          f"au plus {max(r['max_shown'] for r in res.values())} plaques")
    # --- Contrôle 9 : effet visible
    check("9. chaque plaque a un effet visible écrit", all(len(VISIBLE[p]) >= 20 for p in IDS))
    # Étapes : chaque bâtiment a ses étapes dans l'ordre, 1re étape à 2 sites pour les 5 bâtiments au choix
    stages_ok = True
    for bld in {BUILDING[p] for p in IDS}:
        st = [PLATES[i][3] for i in range(len(PLATES)) if PLATES[i][2] == bld]
        stages_ok &= [s for s, _ in st] == list(range(1, len(st) + 1)) and all(n == len(st) for _, n in st)
        stages_ok &= len(st) <= 3
    two = [BUILDING[p] for p in IDS if SITES[p] == "AB"]
    stages_ok &= sorted(two) == sorted(TWO_SITE_BUILDINGS)
    check("9. étapes dans l'ordre, 3 au plus par bâtiment (DEC-060), 5 bâtiments à 2 emplacements", stages_ok)

    # --- Contrôle 10 : sauvegarde
    roundtrip = True
    for mask in list(range(0, 2**N_PLATES, 4099)) + [2**N_PLATES - 1]:
        for sb in range(2**5):
            for intro in (False, True):
                if decode(encode(mask, sb, intro)) != (mask, sb, intro):
                    roundtrip = False
    worst_v = encode(2**N_PLATES - 1, 2**5 - 1, True)
    field = json.dumps({"vg": worst_v}, separators=(",", ":"))[1:-1] + ","
    added = len(field.encode())
    after = PROFILE_WORST_NOW + added + XP_RECORD_BYTES
    check("10. codage : aller-retour exact (masques x 32 sites x intro)", roundtrip)
    check("10. entier <= 2^31 - 1 (nombre JSON exact)", worst_v <= 2**31 - 1, str(worst_v))
    check("10. ajout au profil <= 16 octets", added <= 16, f"{added} octets : {field}")
    check("10. profil au pire cas <= 16 384 octets avec >= 900 octets de marge",
          after <= PROFILE_BUDGET and PROFILE_BUDGET - after >= 900,
          f"{PROFILE_WORST_NOW} + {added} + {XP_RECORD_BYTES} (record XP éventuel) = {after}, "
          f"marge {PROFILE_BUDGET - after}")

    # --- Contrôle 11 : budgets
    tri = sum(a * b for a, b in ART.values())
    check("11. triangles du village complet <= 120 000", tri <= TRI_BUDGET, f"{tri:,}".replace(",", " "))
    check("11. PNJ : 6 mobiles au plus au village, pris dans les 15 de la vallée ; 6 PNJ posés au plus",
          NPC_VILLAGE_MOBILE_MAX <= NPC_VALLEY_MOBILE and NPC_VILLAGE_STATIC_MAX <= 6)

    # --- Contrôle 12 : poste de secours (patience au guichet)
    cases = [(60, 70), (65, 75), (70, 80), (75, 80), (80, 80), (90, 90), (PATIENCE_SOURCES_MAX, PATIENCE_SOURCES_MAX)]
    rule_ok = all(others + rescue_bonus(others) == want for others, want in cases)
    rule_ok &= all(rescue_bonus(o) >= 0 and o + rescue_bonus(o) <= max(o, PATIENCE_CAP) for o in range(1, 200))
    rule_ok &= rescue_bonus(0) == 0 and rescue_bonus(60, ever_hired=False) == 0
    check("12. poste de secours : 60 -> 70 s ; jamais plus de 80 s à cause du poste ; aucune source retirée ; "
          "nul avant la 1re embauche", rule_ok, " ; ".join(f"{o} -> {o + rescue_bonus(o):.0f}" for o, _ in cases))
    check("12. sans plafond total existant, les sources atteignent déjà 80 s (60 + 2 pastilles de confort)",
          PATIENCE_SOURCES_MAX > PATIENCE_CAP and PATIENCE_BASE + 2 * 10 == PATIENCE_CAP,
          f"sources existantes : jusqu'à {PATIENCE_SOURCES_MAX} s (60 + 50 amabilité + 30 confort + 40 arbre)")

    # --- Contrôle 13 : emprises
    problems = footprint_problems()
    check("13. emprises du §2.3 : aucun recouvrement, rien sur la rue ni sur la place (hors décors prévus)",
          not problems, f"{len(FOOTPRINTS)} emprises" if not problems else "; ".join(problems))

    print("Contrôles :")
    for line in checks:
        print("  " + line)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok else "AU MOINS UN CONTRÔLE ÉCHOUE")
          + f" ({sum(1 for c_ in checks if c_.startswith('OK'))}/{len(checks)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
