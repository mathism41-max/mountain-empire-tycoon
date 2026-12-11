"""Carte des 6 heures : frise minute par minute de 3 profils (rapide, moyen, flâneur), pièce jointe de
docs/design/CARTE_6_HEURES.md (brouillon pour la revue avec le créateur, 2026-12-11).

Propriétaire : game-economy-designer. LECTURE SEULE : ce script ne modifie ni la Config ni aucun simulateur.
Usage (depuis la racine du dépôt) :
    py -3 -I -X utf8 docs/design/sources/carte_6_heures_2026-12-11.py            # résumé chiffré
    py -3 -I -X utf8 docs/design/sources/carte_6_heures_2026-12-11.py --md      # les 3 tableaux en Markdown
    py -3 -I -X utf8 docs/design/sources/carte_6_heures_2026-12-11.py --et-si   # essais « contenu plus tôt », en mémoire
    ... --comparer                     # version 2 : les 5 scénarios côte à côte (fins du contenu, couleurs après 3 h)
    ... --avant | --sans-v7 | --sans-m3 | --lancement (défaut) | --haut   # scénario du résumé et de --md
Version 2 (2026-12-11 après-midi) : effets du lancement (Fête au carnet, soirs, radio au palier 2, affiche, m3) appliqués
EN MÉMOIRE aux courbes de recette ; voir le bloc « effets du lancement » plus bas et CARTE_6_HEURES.md §0 et §4.5.

Ce qui vient des simulateurs officiels (tools/validation, relus tels quels) :
- 0 -> carnet de Steve : economy_onboarding_sim (lit Config/EconomyProgression), avec trois options qu'il prévoit déjà :
  petits décors coupés (comme EconomyProgression.DisabledPads), Fête x2 de 300 s à l'ouverture du cadeau du jour 1
  (sc["gift_party_s"]), durées PAD_S / COUNTER_WALK_S / REPAIR_CINEMATIC_S par profil ;
- après le carnet : economy_v1_content_sim (pastilles, contenu V1), economy_grand_chalet_sim, economy_village_sim,
  economy_visual_tiers_sim, economy_village_levels_sim, skilltree_xp_sim (niveaux et compétences), scénarios
  « rapide », « central », « prudent » ; lotissements : même règle que economy_village_v2_sim.lots_timeline (ce module
  ne s'importe pas : il finit par sys.exit), prix lus dans Config/EconomyVillage.luau.
Ce qui est ESTIMÉ (écrit « (e) » dans les tableaux) : tout ce qui est dans FIXED et STORY ci-dessous (heures lues dans
le code ou dans les documents, jamais sorties d'un simulateur), le décalage du simulateur long (voir SHIFT) et la règle
de couleur (COLOR_*). Rien n'a été vu en jeu.
"""

from __future__ import annotations

import contextlib
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
VAL = os.path.join(ROOT, "tools", "validation")
MD = "--md" in sys.argv
ET_SI = "--et-si" in sys.argv
COMPARER = "--comparer" in sys.argv
_SC_ARG = next((a[2:] for a in sys.argv[1:] if a[2:] in ("avant", "sans-v7", "sans-m3", "lancement", "haut")), "lancement")
sys.argv = [sys.argv[0]]  # les simulateurs relisent sys.argv (-v) : on les laisse muets
if VAL not in sys.path:
    sys.path.insert(0, VAL)

import economy_onboarding_sim as O  # noqa: E402
import economy_v1_content_sim as V1  # noqa: E402

with contextlib.redirect_stdout(io.StringIO()):
    import economy_village_levels_sim as VL  # noqa: E402

import economy_evenings_sim as EVS  # noqa: E402

U = V1.U
SIM, GC, VS, VT = U.SIM, U.GC, U.VS, U.VT
HORIZON = 6 * 3600

# ---------------------------------------------------------------------------
# 2026-12-11 (2e version) : effets du LANCEMENT sur la recette, appliqués EN MÉMOIRE aux courbes de recette des
# simulateurs officiels (U.income, GC.income_per_minute, VS.income, VT.income_per_minute ; aucun fichier modifié).
# Les courbes restent exogènes (la recette ne dépend pas des achats) : un facteur x1,10 avance les achats d'environ
# 5 % ; avec la courbe B, pilotée par les achats, la radio raccourcit le contenu de 8,9 % (COFFRES_V7 §20.1). Les deux
# chiffres sont donnés : celui du modèle et la borne « avec effet boule de neige ».
# Scénarios (--avant, --sans-v7, --sans-m3, --lancement [défaut], --haut ; --comparer = tableau des 5) :
#   avant      : carte du 11/12 matin (Fête du 1er cadeau pendant l'accueil, ni soirs, ni ItemsV7), Config du jour ;
#   sans-v7    : Fête x2 lancée au carnet (Daily.FirstPartyAtNotebook), soirs allumés, ItemsV7 éteint ;
#   sans-m3    : + radio au palier 2 (télésiège section 3, EconomyRenown.Tiers[3].opener) et affiche, mais nuit
#                d'hôtel et hôte VIP SANS ces facteurs (code d'avant 4b96c37) ;
#   lancement  : + m3 (radio et affiche aussi sur la nuit d'hôtel et l'hôte VIP ; CustomerSpend.ItemsFactor) ;
#   haut       : lancement + plafond du jour des bonus d'argent des coffres atteint (6 min) + 1 affiche de plus (3 min)
#                sur la session de 6 h (borne haute réaliste, un seul jour UTC).
# ---------------------------------------------------------------------------
SCENARIOS_CARTE = {
    "avant": dict(party_carnet=False, soir=False, radio=False, affiche=False, m3=False, extra_min=0.0),
    "sans-v7": dict(party_carnet=True, soir=True, radio=False, affiche=False, m3=True, extra_min=0.0),
    "sans-m3": dict(party_carnet=True, soir=True, radio=True, affiche=True, m3=False, extra_min=0.0),
    "lancement": dict(party_carnet=True, soir=True, radio=True, affiche=True, m3=True, extra_min=0.0),
    "haut": dict(party_carnet=True, soir=True, radio=True, affiche=True, m3=True, extra_min=9.0),
}
SC = dict(SCENARIOS_CARTE[_SC_ARG], nom=_SC_ARG)


def _cfg(path, pattern, cast=float):
    m = re.search(pattern, io.open(os.path.join(ROOT, "src", "shared", "Config", path), encoding="utf-8").read())
    assert m, f"{pattern} introuvable dans {path}"
    return cast(m.group(1))


RADIO = 1 + _cfg("EconomyShop.luau", r"Radio = table\.freeze\(\{[^}]*ClientPct = (\d+)") / 100
RADIO_OPENER = _cfg("EconomyRenown.luau", r'opener = "UP:Chair/Sections#(\d)"', int)  # palier 2 = section 3
ORANGE = _cfg("Evenings.luau", r"Orange = table\.freeze\(\{[^}]*SpendPct = (\d+)") / 100
PURPLE = _cfg("Evenings.luau", r"Purple = table\.freeze\(\{[^}]*SpendPct = (\d+)") / 100
_DC = EVS.read_daycycle()
_EV_FROM, _EV_TO = _cfg("Evenings.luau", r"FromClock = ([\d.]+)"), _cfg("Evenings.luau", r"ToClock = ([\d.]+)")
EVENING_SHARE = (EVS.hour_to_cycle_s(_EV_TO, _DC) - EVS.hour_to_cycle_s(_EV_FROM, _DC)) / (_DC["day"] + _DC["night"])
_PS = EVS.purple_schedule(20_000)
PURPLE_SHARE = sum(_PS) / len(_PS)
SOIR_AVG = 1 + EVENING_SHARE * ((1 - PURPLE_SHARE) * ORANGE + PURPLE_SHARE * PURPLE)
# Affiche : effet moyen du joueur TRÈS ACTIF (51 affiches par an, contrôle W10d d'economy_chest_v7_sim : +0,35 %).
# Le joueur d'une 1re session de 6 h en a bien moins (coffre de Marcel : Épique 47,5 % x 1/25 = 1,9 %) : borne haute.
AFFICHE_AVG = 1.0035
_VIP = re.search(r"Vip = \{ EverySeconds = (\d+) \* 60, RefMinutes = (\d+),",
                 io.open(os.path.join(ROOT, "src", "shared", "Config", "EconomySummit.luau"), encoding="utf-8").read())
assert _VIP, "EconomySummit.Vip introuvable"
VIP_SHARE = int(_VIP.group(2)) / int(_VIP.group(1))  # 1 min de recette de référence toutes les 40 min = 2,5 %
_ORIG = dict(U=U.income, GC=GC.income_per_minute, VS=VS.income, VT=VT.income_per_minute)
EFFECTS = dict(radio_t=None, hotel=[], vip_t=None)


def mult(t_min):
    """Facteur du lancement sur la recette du modèle (temps du simulateur long, minutes)."""
    t = t_min * 60
    m = 2.0 if SC["party_carnet"] and U.CARNET <= t < U.CARNET + PARTY_S else 1.0  # Fête x2 lancée au carnet
    if t < U.CARNET:
        return m
    radio = RADIO if EFFECTS["radio_t"] is not None and t >= EFFECTS["radio_t"] else 1.0
    aff = AFFICHE_AVG if SC["affiche"] else 1.0
    cont = radio * aff * (SOIR_AVG if SC["soir"] else 1.0) * (1 + SC["extra_min"] / 360.0)
    # Recettes en un seul crédit (nuit d'hôtel à l'aube, hôte VIP toutes les 40 min) : le soir ne tombe jamais à l'aube
    # (16 h 45 -> 19 h 30 du cycle) ; m3 = radio et affiche s'y appliquent ; sans m3 : rien.
    nights = 0.0
    for at, n in EFFECTS["hotel"]:
        if t >= at:
            nights = n
    lump = nights / _ORIG["U"](t_min, CUR["scn"]) if nights else 0.0
    lump = min(1.0, lump + (VIP_SHARE if EFFECTS["vip_t"] is not None and t >= EFFECTS["vip_t"] else 0.0))
    if lump == 0.0:
        return m * cont
    f_lump = radio * aff if SC["m3"] else 1.0
    return m * ((1 - lump) * cont + lump * f_lump)


CUR = dict(scn=None)
U.income = lambda t_min, scn: _ORIG["U"](t_min, scn) * mult(t_min)
GC.income_per_minute = lambda t_min, scn: _ORIG["GC"](t_min, scn) * mult(t_min)
VS.income = lambda t_min, scn: _ORIG["VS"](t_min, scn) * mult(t_min)
VT.income_per_minute = lambda t_min, scn: _ORIG["VT"](t_min, scn) * mult(t_min)


def configure(p):
    """Règle les effets pour le profil p et le scénario SC (2 passes : date de la radio, hôtel, suite VIP)."""
    scn = p["scn"]
    CUR["scn"] = SIM.SCENARIOS[scn]
    EFFECTS.update(radio_t=None, hotel=[], vip_t=None)
    if not (SC["radio"] or SC["affiche"]):
        return
    delay = {"central": 8 * 60, "prudent": 25 * 60, "rapide": 4 * 60}[scn]
    share = 0.25 if scn == "prudent" else 0.30
    for _ in range(3):
        lines = U.catalog_before(U.PC.load_config())
        buys, owned_t, _vb, _ud, _ct = V1.simulate(lines, scn, U.side_runs(scn), with_v1=True)
        radio_t = next((t for t, k, n, _p in buys if k == "Chair/Sections" and n == RADIO_OPENER), None)
        hotel = []
        for pid in sorted((x for x in owned_t if x in V1.HOTEL), key=lambda x: owned_t[x]):
            hotel.append((owned_t[pid], V1.v1_state(owned_t, owned_t[pid])["nights"]))
        _d, gbuys, _s = GC.run(scn, share, delay)
        vip_t = gbuys[-1][0] if len(gbuys) == len(GC.IDS) else None
        new = dict(radio_t=radio_t if SC["radio"] else None, hotel=hotel, vip_t=vip_t)
        if new == EFFECTS:
            break
        EFFECTS.update(new)

# ---------------------------------------------------------------------------
# Profils. onb = (secondes par plaque, secondes de marche vers le guichet, secondes sans la main après la gare).
#   moyen   : valeurs du simulateur officiel (4 s, 3 s) ; réparation jouée 8 s + « L'héritage » 44 s + cadeau 25 s.
#   rapide  : variante officielle « 3 / 2 s » ; passe la cinématique (8 s de réparation + 10 s de cadeau).
#   flâneur : variante officielle « 6 / 5 s » ; regarde tout.
# Les trois ouvrent le cadeau du jour 1 dès la fin de l'accueil (Fête x2 de 300 s : code du 2026-12-10, 72edc3b).
# ---------------------------------------------------------------------------
PROFILS = [
    dict(id="rapide", nom="Rapide (joueur pressé)", scn="rapide", onb=(3, 2, 8 + 10), gap=(3.0, 5.0)),
    dict(id="moyen", nom="Moyen (joueur central)", scn="central", onb=(4, 3, 8 + 44 + 25), gap=(3.0, 5.0)),
    dict(id="flaneur", nom="Flâneur", scn="prudent", onb=(6, 5, 8 + 44 + 25), gap=(6.0, 10.0)),
]
PARTY_S = 300

# Règle de couleur (ESTIMÉE, la même pour les 3 profils sauf l'écart sans achat). Trois mesures, on garde la pire.
# N = plus longue durée sans vraie nouveauté (force >= 2 : une chose d'un genre nouveau) vécue pendant la tranche.
#   Cible T = 3 min avant 15 min, 6 min jusqu'à 1 h, 8 min jusqu'à 3 h, 10 min ensuite (règle « une étape toutes les
#   6 à 12 min » d'ARGENT_QUI_ACCELERE §4 ; 3 min pour l'accueil). Vert : N <= T ; jaune : <= 2 T ; orange : <= 3 T ;
#   rouge au-delà.
# A = achats en argent par heure, mesurés seulement sur les tranches de 15 min (après 3 h ; sur 1 ou 5 min, le
#   chiffre saute trop). Cible : 24 par heure (même document) ; flâneur : la moitié, comme pour les écarts.
#   Jaune sous la cible, orange sous la moitié.
# G = plus long écart sans aucun achat en argent qui touche la tranche : orange au-delà de gap[0], rouge au-delà de
#   gap[1] (cibles de rythme : 3 min pour le central, 6 min pour le prudent).
COLOR_T = [(15 * 60, 3), (3600, 6), (3 * 3600, 8), (10 ** 9, 10)]
RATE_TARGET = 24
COLORS = ["VERT", "JAUNE", "ORANGE", "ROUGE"]
VILLAGE_NEW = {"Gate", "Station1", "Shop1", "Lodge1", "Cafe", "Rescue", "Fountain", "Rink1", "XmasTree", "Resto1",
               "Inn1", "Bandstand", "StreetLights", "Igloo1"}  # 1re plaque de chaque bâtiment ; les autres : étapes

PAD_FR = {
    "OpenSlope": ("la piste de Steve se réveille (offerte)", 3), "OpenTBar": ("le téléski repart (offert), 4 clients arrivent", 3),
    "RentalCabin": ("cabane de location, mission 1.1 et 1re trouvaille de Steve", 2),
    "Welcome1": ("panneau d'accueil « Venir » 1", 2), "HireTickets": ("Léa embauchée au guichet", 3),
    "LookCounter": ("1re amélioration d'apparence (guichet)", 2),
    "TBar7": ("grande réparation 1/3 : pylône neuf", 2), "TBar8": ("grande réparation 2/3 : câble neuf", 2),
    "TBar6": ("grande réparation 3/3 : gare, maintien de R2, cinématique « L'héritage »", 3),
    "CafeCrepes": ("buvette de Steve", 2), "CafeCounter": ("comptoir de la buvette, page « Le flocon »", 2),
    "SecondCounter": ("2e guichet", 2), "RentalLevel2": ("location niveau 2", 2), "Garage": ("garage", 2),
    "GroomerRestart": ("la dameuse de Steve redémarre", 2),
    "Notebook": ("carnet de Steve : menu Construire, chapitre 2, télésiège à poser", 3),
    "CashRegister": ("caisse", 1), "NewSkis": ("skis neufs", 1), "CafeStove": ("poêle de la buvette", 1),
    "PayTerminal": ("terminal de paiement", 1),
}
for _i in range(2, 11):
    PAD_FR[f"Welcome{_i}"] = (f"« Venir » {_i}", 1)
for _i in range(1, 6):
    PAD_FR[f"TBar{_i}"] = (f"téléski {_i}", 1)

PAD_SHORT = {"OpenSlope": "piste", "OpenTBar": "téléski", "RentalCabin": "location", "HireTickets": "Léa",
             "LookCounter": "apparence du guichet", "TBar7": "pylône", "TBar8": "câble", "TBar6": "gare",
             "CafeCrepes": "buvette", "CafeCounter": "comptoir", "SecondCounter": "2e guichet",
             "RentalLevel2": "location niv. 2", "Garage": "garage", "GroomerRestart": "dameuse", "Notebook": "carnet",
             "CashRegister": "caisse", "NewSkis": "skis neufs", "CafeStove": "poêle", "PayTerminal": "terminal"}
for _i in range(1, 11):
    PAD_SHORT[f"Welcome{_i}"] = f"Venir {_i}"
for _i in range(1, 6):
    PAD_SHORT[f"TBar{_i}"] = f"téléski {_i}"

BUILD_FR = {"SkiLockers": "casiers à skis", "PhotoSpot": "coin photo", "KidsSledRun": "piste de luge",
            "MulledWineStand": "stand de vin chaud"}
V1_LAST = {"School3", "Bar2", "Tree2", "Hotel3", "School5", "Hotel5"}
BRANCH_FR = {"ACC": "Accueil", "REM": "Remontées", "SER": "Restauration", "PIS": "Pistes", "EQU": "Équipe",
             "EVE": "Fêtes", "REP": "Réputation"}

# ---------------------------------------------------------------------------
# ESTIMÉ : moments à heure fixe (temps de jeu, secondes), lus dans le code ou les documents, pas dans un simulateur.
# (t, force, texte)
# ---------------------------------------------------------------------------
FIXED = [
    (0, 1, "monde vivant dès l'arrivée : traces de pas, neige des sapins, fumée, PNJ animés"),
    (15, 2, "clé de Steve sur le chemin, 3 secrets à inspecter"),
    (10 * 60, 3, "coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace"),
    (12 * 60 + 30, 2, "enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt)"),
    (15 * 60, 2, "1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur)"),
    (13 * 60 + 38, 2, "2e étoile (borne basse du vieux modèle)"),
    (16 * 60 + 56, 2, "3e étoile"), (19 * 60 + 43, 2, "4e étoile"), (24 * 60 + 21, 2, "5e étoile, la dernière"),
    (21 * 60, 3, "navette « waouh » : 20 clients d'un coup, rafale de caisse, musique"),
    (33 * 60 + 30, 2, "1re note du Guide des Neiges, chapitre 4"),
    (51 * 60 + 30, 2, "2 flocons au Guide des Neiges"), (79 * 60 + 30, 2, "3 flocons"),
    (107 * 60 + 30, 2, "4 flocons"), (163 * 60 + 30, 2, "5 flocons, le maximum"),
]
KID_EVERY_S = 750  # enfant au forfait : au plus une fois toutes les 10 à 15 min -> 12 min 30 (force 1 après la 1re fois)


def lot_prices():
    """Prix des 6 lotissements, lus dans la Config (lecture seule)."""
    src = io.open(os.path.join(ROOT, "src", "shared", "Config", "EconomyVillage.luau"), encoding="utf-8").read()
    prices = [int(x.replace("_", "")) for x in re.findall(r'lot\("Lot\d", "[^"]*", ([\d_]+)', src)]
    assert len(prices) == 6 and prices == sorted(prices), f"lotissements introuvables dans la Config : {prices}"
    return prices


def lots_timeline(scn_name, share, t0):
    """Même règle que economy_village_v2_sim.lots_timeline : part des recettes mise de côté après le village complet."""
    scn, wallet, k, out, t = SIM.SCENARIOS[scn_name], 0.0, 0, [], t0
    prices = lot_prices()
    while k < len(prices) and t < 14 * 3600:
        wallet += U.income(t / 60.0, scn) * share / 60.0 * 100
        if wallet >= prices[k]:
            wallet -= prices[k]
            out.append(t)
            k += 1
        t += 1
    return out


def chest_prices():
    """Prix et seuil de clients des 4 coffres en vente (euros affichés), lus dans la Config (lecture seule)."""
    src = io.open(os.path.join(ROOT, "src", "shared", "Config", "EconomyShop.luau"), encoding="utf-8").read()
    out = []
    for key, nom, kind in (("coffre en pin", "pin", "Pine"), ("coffre alpin", "alpin", "Alpine"),
                           ("coffre du sommet", "sommet", "Summit"), ("coffre de l'aurore", "aurore", "Glow")):
        m = re.search(r'chest\(\s*"' + kind + r'",\s*([\d_]+),\s*([\d_]+),', src)
        assert m, f"prix du coffre {kind} introuvable dans EconomyShop.luau"
        out.append((key, nom, int(m.group(1).replace("_", "")), int(m.group(2).replace("_", ""))))
    return out


CHESTS_FULL = chest_prices()
CHESTS = [c[:3] for c in CHESTS_FULL]
CHEST_MINUTES = (0.83, 2.5, 7.4, 20)  # EconomyRenown.ShopMinutes.Chests (contrôle K2 d'economy_chest_launch_sim)


# ---------------------------------------------------------------------------
# Essais « et si » : du contenu déjà fait débloqué plus tôt. EN MÉMOIRE seulement (aucun fichier modifié) ; on rejoue
# ensuite les contrôles officiels des deux simulateurs pour voir s'ils tiennent encore.
# ---------------------------------------------------------------------------
VARIANTES = [
    ("aujourd'hui", {}, {}),
    ("École niv. 2 au 25 000e client (au lieu du 30 000e)", {"School4": 25_000}, {}),
    ("École niv. 2 au 20 000e client", {"School4": 20_000}, {}),
    ("Hôtel niv. 2 au 30 000e client (au lieu du 40 000e) + École niv. 2 au 20 000e", {"School4": 20_000, "Hotel4": 30_000}, {}),
    ("3 boutiques du village niv. 2 au 20 000e client (au lieu du 45 000e)", {}, {45_000: 20_000}),
]


def et_si():
    SC.clear()
    SC.update(SCENARIOS_CARTE["avant"], nom="avant")  # contrôles officiels : recette du modèle, sans effet du lancement
    EFFECTS.update(radio_t=None, hotel=[], vip_t=None)

    def hm(t):
        return "jamais" if t is None else mm(t)

    v1_plates, v1_p = list(V1.PLATES), dict(V1.P)
    vl_plaques, vl_pq = list(VL.PLAQUES), dict(VL.PQ)
    for nom, gates, shops in VARIANTES:
        V1.PLATES[:], VL.PLAQUES[:] = v1_plates, vl_plaques
        V1.P.clear(), V1.P.update(v1_p), VL.PQ.clear(), VL.PQ.update(vl_pq)
        for i, pl in enumerate(V1.PLATES):
            if pl[0] in gates:
                V1.PLATES[i] = V1.P[pl[0]] = pl[:6] + (("niv2", (gates[pl[0]], pl[6][1][1])),)
        for i, pl in enumerate(VL.PLAQUES):
            if pl[7] in shops:
                VL.PLAQUES[i] = VL.PQ[pl[0]] = pl[:7] + (shops[pl[7]],) + pl[8:]
        print()
        print(f"--- {nom} ---")
        for scn in ("rapide", "central", "prudent"):
            lines = U.catalog_before(U.PC.load_config())
            _b, _o, v1b, up_done, _ct = V1.simulate(lines, scn, U.side_runs(scn), with_v1=True)
            d = {pid: t for t, pid, _ in v1b}
            lv, _ = VL.buy_timeline(scn)
            lvd = {pid: t for t, pid in lv}
            print(f"  {scn:8} École niv. 2 : {hm(d.get('School4'))} et {hm(d.get('School5'))} ; Hôtel niv. 2 : "
                  f"{hm(d.get('Hotel4'))} et {hm(d.get('Hotel5'))} ; 1re boutique niv. 2 : {hm(lvd.get('Shop2L2'))} ; "
                  f"pastilles finies {hm(up_done)}")
        for mod, tag in ((V1, "economy_v1_content_sim"), (VL, "economy_village_levels_sim")):
            buf = io.StringIO()
            try:
                with contextlib.redirect_stdout(buf):
                    mod.main()
            except SystemExit:
                pass
            keep = [ln.strip() for ln in buf.getvalue().splitlines() if "ÉCHEC" in ln or "Résultat" in ln]
            print(f"  contrôles {tag} : " + " | ".join(keep))
    V1.PLATES[:], VL.PLAQUES[:] = v1_plates, vl_plaques
    V1.P.clear(), V1.P.update(v1_p), VL.PQ.clear(), VL.PQ.update(vl_pq)
    return 0


def mm(t):
    t = int(round(t))
    return f"{t // 3600} h {(t % 3600) // 60:02d}" if t >= 3600 else f"{t // 60}:{t % 60:02d}"


def short(v):
    v = float(v)
    if v >= 1e6:
        return f"{v / 1e6:.2f} M€".replace(".", ",")
    if v >= 1e4:
        return f"{v / 1e3:.0f} k€"
    if v >= 1e3:
        return f"{v / 1e3:.1f} k€".replace(".", ",")
    return f"{v:.0f} €"


# ---------------------------------------------------------------------------
# 1. De 0 au carnet : simulateur officiel de l'accueil.
# ---------------------------------------------------------------------------
def onboarding(p):
    cfg, pads = O.load()
    prop = dict(O.PROPOSAL)
    prop["requires"] = {sid: ["__jamais__"] for sid in O.SMALL_IDS}  # = DisabledPads (dec1202)
    sc = O.build_scenario(cfg, pads, after=True, prop=prop)
    sc["gift_party_s"] = 0 if SC["party_carnet"] else PARTY_S  # lancement : Fête gardée pour le carnet (option C)
    saved = (O.PAD_S, O.COUNTER_WALK_S, O.REPAIR_CINEMATIC_S)
    O.PAD_S, O.COUNTER_WALK_S, O.REPAIR_CINEMATIC_S = p["onb"]
    try:
        res = O.simulate(sc)
    finally:
        O.PAD_S, O.COUNTER_WALK_S, O.REPAIR_CINEMATIC_S = saved
    return res


def events_for(p):
    """Liste d'événements (t, force, texte, cat, argent, estimé) du profil, de 0 à 6 h."""
    configure(p)
    ev = []
    res = onboarding(p)
    carnet = res["carnet"]
    shift = carnet - U.CARNET  # SHIFT (estimé) : le simulateur long suppose le carnet à 12:41
    for t, pid, price, _spent, _gained, _money, _arr in res["log"]:
        txt, s = PAD_FR.get(pid, (pid, 1))
        ev.append((t, s, txt, "plaque", True, False, PAD_SHORT.get(pid, pid)))
    e = res["events"]
    for key, s, txt in (("1er encaissement", 3, "1er client encaissé à la main"),
                        ("quête du téléski commencée", 2, "carte de quête « Réparer le téléski de Steve »"),
                        ("1re étoile (+40 €)", 2, "1re étoile, prime de 4 000 €"),
                        ("cadeau du jour (20 €)", 3, "cadeau du jour 1 : 2 000 €, Fête ×2 de 5 min gardée pour le carnet"
                         if SC["party_carnet"] else "cadeau du jour 1 : 2 000 € et Fête ×2 de 5 min"),
                        ("niveau 3", 2, "niveau 3 : l'arbre s'ouvre (branche Accueil)"),
                        ("niveau 5", 2, "niveau 5 : branche Remontées"),
                        ("niveau 7", 2, "niveau 7 : branche Restauration")):
        if key in e:
            ev.append((e[key], s, txt, "moment", False, False))
    if "1re étoile (+40 €)" in e:
        ev.append((e["1re étoile (+40 €)"] + 300, 1, "mission 1.3 « La première Lueur »", "histoire", False, True))
    onb_levels = {3, 5} | ({7} if "niveau 7" in e else set())

    scn = p["scn"]
    cfg = U.PC.load_config()
    lines = U.catalog_before(cfg)
    side = U.side_runs(scn)
    buys, _owned, v1_buys, up_done, ctimes = V1.simulate(lines, scn, side, with_v1=True)
    seen = set()
    for t, key, n, price in buys:
        fam = key.split("/")
        s, txt, cat = 1, None, "pastille"
        if key == "Chair/Sections":
            cat = "plaque"
            if n < 3:
                s, txt = 2, f"télésiège de Steve, section {n}"
            else:
                s, txt = 3, "télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3"
        elif fam[0] == "Build":
            s, txt, cat = 2, f"petit endroit : {BUILD_FR.get(fam[1], fam[1])}", "plaque"
        elif fam[-1] == "Hire":
            s, txt, cat = 2, ("serveur de la buvette embauché" if fam[1] == "Bar" else "loueur embauché"), "plaque"
        elif fam[-1].startswith("Level"):
            s, txt = 2, f"{'guichet' if fam[0] == 'Counter' else 'téléski'} niveau {fam[-1][-1]}"
        elif key not in seen:
            txt = None
        seen.add(key)
        ev.append((t + shift, s, txt, cat, True, False))
    for t, pid, price in v1_buys:
        ev.append((t + shift, 3 if pid in V1_LAST else 2, V1.P[pid][4], "V1", True, False))
        if pid == "Tree2":
            ev.append((t + shift, 2, "chapitre 5", "histoire", False, True))
        if pid == "Hotel3":
            ev.append((t + shift, 2, "chapitre 6 ; coffre du sommet en vente", "histoire", False, True))
            ev.append((t + shift + 15 * 60, 2, "chapitre 7 (Lina, la nuit)", "histoire", False, True))
            ev.append((t + shift + 75 * 60, 2, "fin du chapitre 7 : fin de l'histoire de la V1", "histoire", False, True))
    # Coffres en vente : seuils de clients lus dans Config/EconomyShop (2e version : le seuil de l'aurore n'est plus un
    # seuil de plaque depuis l'École niv. 2 au 20 000e client ; il est donc calculé ici).
    gates = {nom: sk for _k, nom, _pr, sk in CHESTS_FULL if sk}
    ct = V1.client_times(SIM.SCENARIOS[scn], [gates["alpin"], gates["aurore"]])
    if gates["alpin"] in ct:
        ev.append((ct[gates["alpin"]] + shift, 2, f"coffre alpin en vente ({gates['alpin']:,}e client)".replace(",", " "),
                   "coffre", False, False))
    if gates["aurore"] in ct:
        ev.append((ct[gates["aurore"]] + shift, 2, f"coffre de l'aurore en vente ({gates['aurore']:,}e client)"
                   .replace(",", " "), "coffre", False, False))
    # Lancement (2e version) : Fête du carnet, radio, soirs, quêtes du jour.
    if SC["party_carnet"]:
        ev.append((carnet, 2, "Fête ×2 de 5 min lancée à l'achat du carnet (cadeau du jour 1)", "moment", False, False))
    if EFFECTS["radio_t"] is not None:
        ev.append((EFFECTS["radio_t"] + shift, 3, "palier 2 : la radio de la station est offerte, les clients paient +10 %",
                   "moment", False, False))
    if SC["soir"]:
        ev.append((14 * 60, 2, "1er soir orangé : ciel orangé, clients +10 % pendant 3 min (un soir toutes les 20 min)",
                   "moment", False, True))
        ev.append((110 * 60, 2, "1er soir violet : clients +20 %, chance de variantes +75 % (1 soir sur 5,6)", "moment",
                   False, True))
    if SC["party_carnet"]:  # même jeu que le lancement : quêtes du jour allumées (Features.Quests)
        ev.append((max(carnet, 25 * 60 + 60), 2, "tableau des quêtes du jour ouvert (3 quêtes, récompenses en coffres)",
                   "moment", False, True))

    delay = {"central": 8 * 60, "prudent": 25 * 60, "rapide": 4 * 60}[scn]
    share = 0.25 if scn == "prudent" else 0.30
    disc, gbuys, _ = GC.run(scn, share, delay)
    ev.append((disc + shift, 3, "site secret du sommet découvert : chantier du grand chalet", "chalet", False, False))
    gname = {b[1]: b[2] for b in GC.BLOCKS}
    for i, (t, bid, price, _pl) in enumerate(gbuys):
        last = i == len(gbuys) - 1
        ev.append((t + shift, 3 if (i == 0 or last or bid == "Roof") else 2,
                   f"grand chalet : {gname[bid].lower()}" + (" (chalet complet)" if last else ""), "chalet", True, False))

    vres = VS.run(scn, 0.30)
    ev.append((vres["unlock"] + shift, 3, "village de montagne débloqué (1 000e client) ; coffre en pin en vente",
               "village", False, False))
    vname = {pl[1]: pl[4] for pl in VS.PLATES}
    for i, (t, vid, price, _vis) in enumerate(vres["buys"]):
        last = i == len(vres["buys"]) - 1
        ev.append((t + shift, 2 if (vid in VILLAGE_NEW or last) else 1,
                   f"village : {vname[vid].lower()}" + (" (village complet)" if last else ""), "village", True, False))
    lots = lots_timeline(scn, 0.30, vres["done"])
    for i, t in enumerate(lots, 1):
        ev.append((t + shift, 2 if i == 1 else 1, f"lotissement {i} : 6 maisons sortent de la neige", "lotissement",
                   True, False))
    lv_out, _ = VL.buy_timeline(scn)
    for i, (t, lid) in enumerate(lv_out):
        ev.append((t + shift, 2 if i == 0 else 1, f"village : 1er commerce qui monte de niveau ({lid})" if i == 0 else None,
                   "village", True, False))
    vbuys, _, _ = VT.run(scn, 0.10)
    for t, obj, ver, price in vbuys:
        ev.append((t + shift, 1, None, "apparence", True, False))

    _snaps, owned_t, st, _nodes = SIM.simulate(scn, 420)
    for t, lvl in st["levels_t"]:
        if t + shift <= carnet:
            continue
        for br, need in SIM.BRANCH_OPEN.items():
            if need == lvl and br in BRANCH_FR and lvl not in onb_levels:
                ev.append((t + shift, 2, f"niveau {lvl} : branche {BRANCH_FR[br]}", "arbre", False, False))
    for t, nid, _c in owned_t:
        if t + shift <= carnet:
            continue
        if nid.endswith("-SA"):
            ev.append((t + shift, 2, f"signature de la branche {BRANCH_FR.get(nid[:3], nid[:3])}", "competence", False, False))
        elif nid.endswith("-SB"):
            ev.append((t + shift, 3, f"« game changer » de la branche {BRANCH_FR.get(nid[:3], nid[:3])}", "competence",
                       False, False))
        else:
            ev.append((t + shift, 1, None, "competence", False, False))

    for t, s, txt in FIXED:
        ev.append((t, s, txt, "moment", False, True))
    t = 12 * 60 + 30 + KID_EVERY_S
    while t < HORIZON:
        ev.append((t, 1, "enfant au forfait (au plus une fois toutes les 10 à 15 min)", "moment", False, True))
        t += KID_EVERY_S
    ev.append((next(tt for tt, k, n, _ in buys if k == "Chair/Sections" and n == 1) + shift + 60, 2,
               "chamois sur la crête (dès que le joueur monte)", "moment", False, True))

    ev = sorted((tuple(x) + (None,) * (7 - len(x)) for x in ev if 0 <= x[0] < HORIZON), key=lambda x: (x[0], -x[1]))
    gare = next(t for t, pid, *_ in res["log"] if pid == "TBar6")
    v1d = {pid: t for t, pid, _pr in v1_buys}
    fins = dict(chalet=gbuys[-1][0] + shift if len(gbuys) == len(GC.IDS) else None,
                pastilles=up_done + shift if up_done else None,
                ecole2=v1d["School5"] + shift if "School5" in v1d else None,
                hotel2=v1d["Hotel5"] + shift if "Hotel5" in v1d else None,
                village=vres["done"] + shift, lots=lots[-1] + shift if len(lots) == 6 else None,
                radio=EFFECTS["radio_t"] + shift if EFFECTS["radio_t"] is not None else None)
    return dict(ev=ev, res=res, carnet=carnet, shift=shift, scn=SIM.SCENARIOS[scn], up_done=up_done, fins=fins,
                cine=(gare + p["onb"][0], gare + p["onb"][0] + p["onb"][2]))


# ---------------------------------------------------------------------------
# 2. Argent : recette par minute et total gagné (euros affichés, DEC-126).
# ---------------------------------------------------------------------------
def money(data):
    res, carnet, shift, scn = data["res"], data["carnet"], data["shift"], data["scn"]
    log = res["log"]
    gained_carnet = [g for t, _p, _pr, _sp, g, *_ in log if t <= carnet][-1]
    per_min = {m: eu for m, _a, _l, _g, _s, eu, _q in res["minutes"]}
    rate, cum = [0.0] * (HORIZON + 1), [0.0] * (HORIZON + 1)
    c = float(gained_carnet)
    for t in range(HORIZON + 1):
        if t <= carnet:
            rate[t] = per_min.get(t // 60 + 1, per_min.get(max(per_min), 0))
            cum[t] = [g for tt, _p, _pr, _sp, g, *_ in log if tt <= t][-1] if t >= log[0][0] else 0
        else:
            rate[t] = U.income((t - shift) / 60.0, scn) * 100
            c += rate[t] / 60.0
            cum[t] = c
    return rate, cum


def levels(data, p):
    out = []
    e = data["res"]["events"]
    for k, v in e.items():
        if k.startswith("niveau ") and isinstance(v, (int, float)):
            out.append((v, int(k.split()[1])))
    _s, _o, st, _n = SIM.simulate(p["scn"], 420)
    top = max((l for _t, l in out), default=1)
    for t, lvl in st["levels_t"]:
        if lvl > top and t + data["shift"] > data["carnet"]:
            out.append((t + data["shift"], lvl))
    return sorted(out)


# ---------------------------------------------------------------------------
# 3. Tranches, couleur, texte.
# ---------------------------------------------------------------------------
def buckets():
    out = [(m * 60, (m + 1) * 60) for m in range(60)]
    out += [(t, t + 300) for t in range(3600, 3 * 3600, 300)]
    out += [(t, t + 900) for t in range(3 * 3600, HORIZON, 900)]
    return out


def target(t):
    return next(th for lim, th in COLOR_T if t < lim)


def rate_target(p):
    return RATE_TARGET * 3.0 / p["gap"][0]  # 24 par heure pour un écart cible de 3 min, 12 pour 6 min


def plural(n, one, many):
    return f"{n} {one if n == 1 else many}"


def build(p):
    data = events_for(p)
    rate, cum = money(data)
    t_million = next((t for t in range(HORIZON) if cum[t] >= 1_000_000), None)
    if t_million is not None:  # DEC-126 : fête du 1er million au montant affiché
        data["ev"] = sorted(data["ev"] + [(t_million, 2, "1er million d'euros gagné : petite fête", "moment", False,
                                            False, None)], key=lambda x: (x[0], -x[1]))
    ev = data["ev"]
    lv = levels(data, p)
    buy_t = sorted(x[0] for x in ev if x[4])
    strong_t = sorted(t for t, s, *_ in ev if s >= 2)
    nothing = set(data["res"]["nothing"])
    served = {m: sv for m, _a, _l, _g, sv, _eu, _q in data["res"]["minutes"]}
    rows = []
    for a, b in buckets():
        inb = [x for x in ev if a <= x[0] < b]
        strong = [x for x in inb if x[1] >= 2 and x[2]]
        # plus longue durée sans nouveauté vécue pendant la tranche
        marks = [0] + strong_t + [HORIZON]
        n_min = max(((min(y, b) - x) / 60.0 for x, y in zip(marks, marks[1:]) if x < b and y > a), default=0.0)
        # plus long écart sans achat qui touche la tranche
        pts = [0] + buy_t + [HORIZON]
        gap = max(((min(y, HORIZON) - x) / 60.0 for x, y in zip(pts, pts[1:]) if x < b and y > a), default=0.0)
        tg = target(a)
        g1, g2 = p["gap"]
        col = 0 if n_min <= tg else 1 if n_min <= 2 * tg else 2 if n_min <= 3 * tg else 3
        why = []
        if col == 0:
            why.append("du neuf" if strong else f"du neuf il y a moins de {max(1, round(n_min))} min")
        else:
            why.append(f"{n_min:.0f} min sans rien de neuf")
        if a >= data["carnet"]:
            per_h = sum(1 for x in inb if x[4]) * 3600.0 / (b - a)
            if b - a >= 900 and per_h < rate_target(p):
                col = max(col, 2 if per_h < rate_target(p) / 2 else 1)
                why.append(f"{per_h:.0f} achats par heure (cible {rate_target(p):.0f})")
            if gap > g2:
                col = max(col, 3)
                why.append(f"{gap:.1f} min sans aucun achat".replace(".", ","))
            elif gap > g1:
                col = max(col, 2)
                why.append(f"{gap:.1f} min sans aucun achat".replace(".", ","))
        else:
            dead = sum(1 for s in range(a, b) if s in nothing)
            if dead >= 45 and not any(x[4] for x in inb):
                col = max(col, 1)
                why.append("rien à acheter de toute la minute, il encaisse")
        cats = {}
        for x in inb:
            cats[x[3]] = cats.get(x[3], 0) + 1
        does = []
        if a < data["carnet"]:
            names = [x[6] for x in inb if x[3] == "plaque" and x[6]]
            if names:
                does.append("achète : " + ", ".join(names))
            c0, c1 = data["cine"]
            if a < c1 and b > c0:
                does.append("passe la cinématique, ouvre le cadeau" if p["onb"][2] < 30
                            else "regarde « L'héritage », puis ouvre le cadeau")
            sv = served.get(a // 60 + 1)
            if sv:
                does.append(f"{sv} clients servis")
            if not names and not sv:
                does.append("regarde, marche")
            if len(names) >= 6:
                why.append("beaucoup de choses à la fois")
        else:
            lab = (("plaque", "plaque", "plaques"), ("V1", "étape de bâtiment", "étapes de bâtiment"),
                   ("village", "achat au village", "achats au village"), ("lotissement", "lotissement", "lotissements"),
                   ("pastille", "petite amélioration", "petites améliorations"),
                   ("apparence", "apparence", "apparences"), ("competence", "compétence", "compétences"))
            does = [plural(cats[k], one, many) for k, one, many in lab if cats.get(k)]
            blocks = sum(1 for x in inb if x[3] == "chalet" and x[4])
            if blocks:
                does.insert(0, plural(blocks, "bloc du grand chalet", "blocs du grand chalet"))
            nxt = next((x for x in ev if x[0] >= b and x[1] >= 2 and x[4] and x[2]), None)
            if nxt and nxt[0] - b > 60:
                goal = " : ".join(nxt[2].split(" : ")[:2]).split(",")[0]
                does.append(f"vise « {goal} » (dans {(nxt[0] - b) / 60:.0f} min)")
            if not does:
                does = ["encaisse, se promène"]
        news = "; ".join(x[2] + (" (e)" if x[5] else "") for x in strong) or "—"
        lvl = max((l for t, l in lv if t < b), default=1)
        gain = f"{short(rate[min(b, HORIZON) - 1])}/min · {short(cum[min(b, HORIZON) - 1])} gagnés · niv. {lvl}"
        label = mm(a) if a < 3600 else f"{mm(a)} – {mm(b)}"
        rows.append(dict(a=a, b=b, label=label, does=" ; ".join(does), news=news, gain=gain, col=col,
                         why=" ; ".join(why), n=n_min, gap=gap, buys=sum(1 for x in inb if x[4]),
                         strong=len(strong)))
    return data, rows, rate, cum, lv


def md_table(p, rows):
    out = [f"### {p['nom']}", "",
           "| Temps | Ce que fait le joueur | Nouveauté | Gain (recette · total · niveau) | Risque d'ennui |",
           "|---|---|---|---|---|"]
    for r in rows:
        if r["a"] == 3600:
            out.append("| **1 h à 3 h, par 5 min** | | | | |")
        if r["a"] == 3 * 3600:
            out.append("| **3 h à 6 h, par 15 min** | | | | |")
        out.append(f"| {r['label']} | {r['does']} | {r['news']} | {r['gain']} | **{COLORS[r['col']]}** : {r['why']} |")
    return "\n".join(out)


def stretches(rows, level):
    """Suites de tranches de couleur >= level : (début, fin, pire couleur)."""
    out, cur = [], None
    for r in rows:
        if r["col"] >= level:
            cur = [r["a"], r["b"], r["col"]] if cur is None else [cur[0], r["b"], max(cur[2], r["col"])]
        elif cur:
            out.append(tuple(cur))
            cur = None
    if cur:
        out.append(tuple(cur))
    return out


def fins_txt(data):
    f = data["fins"]
    hm = lambda t: "—" if t is None else mm(t)  # noqa: E731
    done = [f["chalet"], f["pastilles"]]
    tout = None if None in done else max(done)
    return (f"radio {hm(f['radio'])} ; chalet complet {hm(f['chalet'])} ; pastilles finies {hm(f['pastilles'])} ; "
            f"« tout fini » (chalet + pastilles) {hm(tout)} ; École niv. 2 finie {hm(f['ecole2'])} ; Hôtel niv. 2 fini "
            f"{hm(f['hotel2'])} ; village {hm(f['village'])} ; 6e lotissement {hm(f['lots'])}"), tout


def comparer():
    """Tableau des 5 scénarios pour les 3 profils (fins du contenu, couleurs après 3 h, recette à 6 h)."""
    for nom in SCENARIOS_CARTE:
        SC.clear()
        SC.update(SCENARIOS_CARTE[nom], nom=nom)
        print()
        print(f"##### scénario « {nom} » : soir x{SOIR_AVG if SC['soir'] else 1:.4f} ; radio "
              f"{'x' + format(RADIO, '.2f') if SC['radio'] else 'non'} ; affiche x{AFFICHE_AVG if SC['affiche'] else 1} ; "
              f"m3 {'oui' if SC['m3'] else 'non'} ; en plus {SC['extra_min']:.0f} min ; Fête au carnet "
              f"{'oui' if SC['party_carnet'] else 'non (pendant l accueil)'}")
        for p in PROFILS:
            data, rows, rate, cum, _lv = build(p)
            txt, _t = fins_txt(data)
            late = [sum((r["b"] - r["a"]) / 60 for r in rows if r["col"] == i and r["a"] >= 3 * 3600) for i in range(4)]
            t_h = [t for t in (3600 * 2.5, 3600 * 4, 3600 * 5.5)]
            lump = []
            for t in t_h:
                ls = 0.0
                for at, n in EFFECTS["hotel"]:
                    if t - data["shift"] >= at:
                        ls = n / _ORIG["U"]((t - data["shift"]) / 60, CUR["scn"])
                if EFFECTS["vip_t"] is not None and t - data["shift"] >= EFFECTS["vip_t"]:
                    ls += VIP_SHARE
                lump.append(ls)
            print(f"  {p['id']:8} carnet {mm(data['carnet'])} ; {txt}")
            print(f"  {'':8} 3 h - 6 h : " + " ; ".join(f"{COLORS[i]} {late[i]:.0f}" for i in range(4)) +
                  f" ; recette 6 h {short(rate[HORIZON])}/min ; gagné à 6 h {short(cum[HORIZON - 1])} ; part hôtel + VIP "
                  f"à 2 h 30 / 4 h / 5 h 30 : " + " / ".join(f"{x:.1%}" for x in lump))
    return 0


def main():
    if ET_SI:
        return et_si()
    if COMPARER:
        return comparer()
    print(f"[scénario « {SC['nom']} »]")
    results = []
    for p in PROFILS:
        results.append((p, *build(p)))
    if MD:
        print("\n\n".join(md_table(p, rows) for p, _d, rows, *_ in results))
        return 0
    for p, data, rows, rate, cum, lv in results:
        ev = data["ev"]
        print(f"\n=== {p['nom']} (scénario long « {p['scn']} ») ===")
        print("  fins : " + fins_txt(data)[0])
        print(f"  carnet {mm(data['carnet'])} ; décalage du simulateur long {data['shift']:+d} s ; "
              f"pastilles toutes achetées à {mm(data['up_done'] + data['shift']) if data['up_done'] else 'après 14 h'}")
        for h0, h1 in ((0, 600), (600, 1800), (1800, 3600), (3600, 7200), (7200, 10800), (10800, 14400),
                       (14400, 18000), (18000, 21600)):
            buys = sum(1 for x in ev if h0 <= x[0] < h1 and x[4])
            strong = sum(1 for x in ev if h0 <= x[0] < h1 and x[1] >= 2 and x[2])
            big = sum(1 for x in ev if h0 <= x[0] < h1 and x[1] >= 3)
            skills = sum(1 for x in ev if h0 <= x[0] < h1 and x[3] == "competence")
            cols = [r["col"] for r in rows if h0 <= r["a"] < h1]
            dist = " ".join(f"{COLORS[i][0]}{cols.count(i)}" for i in range(4))
            print(f"  {mm(h0):>7} – {mm(h1):<7} achats {buys:3d} ({buys / ((h1 - h0) / 3600):5.1f}/h) ; nouveautés {strong:2d} "
                  f"dont grands moments {big:2d} ; compétences {skills:2d} ; tranches {dist} ; "
                  f"recette {short(rate[h0 + 1])} -> {short(rate[h1 - 1])}/min ; gagné {short(cum[h1 - 1])}")
        tot = [sum((r["b"] - r["a"]) / 60 for r in rows if r["col"] == i) for i in range(4)]
        print("  minutes par couleur sur 6 h : " + " ; ".join(f"{COLORS[i]} {tot[i]:.0f}" for i in range(4)))
        for lo, hi in ((0, 3600), (3600, 3 * 3600), (3 * 3600, HORIZON)):
            tt = [sum((r["b"] - r["a"]) / 60 for r in rows if r["col"] == i and lo <= r["a"] < hi) for i in range(4)]
            print(f"    {mm(lo)} – {mm(hi)} : " + " ; ".join(f"{COLORS[i]} {tt[i]:.0f}" for i in range(4)))
        print("  trous (orange ou rouge) : " + (" ; ".join(
            f"{mm(a)} → {mm(b)} ({(b - a) / 60:.0f} min, {COLORS[c]})" for a, b, c in stretches(rows, 2)) or "aucun"))
        strong = [x for x in ev if x[1] >= 2 and x[2]]
        gaps = sorted(((y[0] - x[0]) / 60.0, x[0], y[0]) for x, y in zip(strong, strong[1:] + [(HORIZON, 2, "fin")]))[-6:]
        print("  plus longs écarts entre deux nouveautés : " + " ; ".join(
            f"{g:.0f} min ({mm(a)} → {mm(b)})" for g, a, b in reversed(gaps)))
        last = [x for x in ev if x[1] >= 3][-1]
        print(f"  dernier grand moment avant 6 h : {mm(last[0])} {last[2]}")
        marks = []
        for mark in (1, 5, 10, 25, 50, 100, 1000):
            t = next((t for t in range(HORIZON) if cum[t] >= mark * 1e6), None)
            marks.append(f"{mark} M€ {mm(t) if t is not None else 'pas avant 6 h'}")
        print("  gagné en tout : " + " ; ".join(marks))
        print(f"  recette : 1 h {short(rate[3600])}/min ; 3 h {short(rate[3 * 3600])}/min ; 6 h {short(rate[HORIZON])}/min "
              f"(× {rate[HORIZON] / rate[3600]:.1f} entre 1 h et 6 h)".replace(".", ","))
        chests = []
        for key, nom, price in CHESTS:
            t = next((x[0] for x in ev if x[2] and key in x[2]), None)
            if t is None:
                chests.append(f"{nom} {short(price)} : pas avant 6 h")
            else:
                chests.append(f"{nom} {short(price)} : en vente à {mm(t)} = {price / rate[int(t)]:.1f} min de recette, "
                              f"{price / rate[HORIZON]:.2f} min à 6 h".replace(".", ","))
        print("  coffres (prix lus dans Config/EconomyShop.luau) : " + " ; ".join(chests))
        fair = []
        for (key, nom, price), minutes in zip(CHESTS, CHEST_MINUTES):
            t = next((x[0] for x in ev if x[2] and key in x[2]), None)
            if t is not None:
                fair.append(f"{nom} {minutes} min × {short(rate[int(t)])}/min = {short(minutes * rate[int(t)])}".replace(".", ","))
        print("  coffres au nombre de minutes prévu (EconomyRenown.ShopMinutes), à la recette du moment de la mise en vente : "
              + " ; ".join(fair))
        first = [x for x in strong if x[0] < 3600]
        g1 = sorted(((y[0] - x[0]) / 60.0, x[0], y[0]) for x, y in zip(first, first[1:]))[-4:]
        print("  première heure, plus longs écarts entre deux nouveautés : " + " ; ".join(
            f"{g:.1f} min ({mm(a)} → {mm(b)})".replace(".", ",") for g, a, b in reversed(g1)))
        nothing = sorted(data["res"]["nothing"])
        per = {}
        for sec in nothing:
            per[sec // 60] = per.get(sec // 60, 0) + 1
        print(f"  accueil : {len(nothing)} s sans rien d'achetable avant le carnet ; par minute : " + ", ".join(
            f"{m}:00 {n} s" for m, n in sorted(per.items()) if n >= 10))
        burst = max(range(0, int(data["carnet"])), key=lambda t0: sum(1 for x in ev if x[4] and t0 <= x[0] < t0 + 60))
        print(f"  accueil : minute la plus chargée {mm(burst)} → {mm(burst + 60)} : "
              f"{sum(1 for x in ev if x[4] and burst <= x[0] < burst + 60)} achats")
        print("  niveaux : " + " ; ".join(f"niv. {l} à {mm(t)}" for t, l in lv if l in (5, 10, 20, 30, 50, 70, 100)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
