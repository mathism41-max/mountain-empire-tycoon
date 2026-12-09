"""Arbre de compétences « que chaque achat se voie » : valeurs retenues après l'atelier (DEC-074) et effet sur la courbe.

Propriétaire : game-economy-designer. Références : docs/design/ARBRE_COMPETENCES_XP.md (v2, §2.3 et §4 bis),
docs/design/ARBRE_ATELIER.md (§6 « Décisions de l'atelier »), docs/Decisions.md DEC-074.
Usage : py -I -X utf8 tools/validation/economy_skilltree_feel_sim.py [-v]
Python 3 standard, sans dépendance, déterministe, LECTURE SEULE : lit l'arbre v1 validé FIGÉ
(tools/validation/economy_skilltree_v1_reference.luau, copie du commit 4c98c73), src/shared/Config/EconomyProgression.luau
(arbre v2 en jeu, plafonds, boosts) et réutilise skilltree_xp_sim (niveaux et ❄), economy_upgrades_sim (pastilles achetées,
« recette possible » = clients servis × dépense) et economy_progression_check (lecteur de la Config).
Version de travail de l'atelier : arbre_atelier_sim.py (dossier de travail, 2026-12-09), versée ici et complétée.

Ce que le script compare (scénario central, deux façons de dépenser ses ❄) :
- « papier »  : l'arbre v1 validé en DEC-046 (référence figée, tous les chiffres comptés) ;
- « jeu »     : l'arbre v1 tel qu'il était en jeu, en ne comptant que les chiffres qu'un service lisait (relevé du
                2026-12-09, avant la v2) ;
- « atelier » : la proposition A de l'atelier (ARBRE_ATELIER §3), signatures B d'avant DEC-074 ;
- « retenu »  : l'arbre retenu (DEC-074 : force A, petits achats A, saisonnier, Heure de pointe 60 s, Vitesse remplacée
                par des éléments de Fête avant les skis) avec les 7 signatures B « game changer » ;
- « lot 1 »   : ce qui sera en jeu au lancement : Accueil, Remontées, Services, Pistes retenus ; Équipe, Fêtes,
                Réputation gardent leurs effets lus aujourd'hui (DEC-074 point 8).
Façons de dépenser : « réparti » (règle de skilltree_xp_sim : le moins cher, la branche la moins avancée) et
« concentré » (on finit sa branche la plus avancée : ce que les paliers encouragent). Une signature disponible est
toujours achetée en priorité (le joueur garde ses ❄ pour elle).

Modèle des signatures B retenues (hypothèses, bornes hautes : le joueur s'en sert à chaque fois qu'il peut) :
- ACC_SB « Le car d'Émile » : 30 skieurs d'un coup, recharge 8 min. Le car REGROUPE des arrivées (il prend les
  skieurs des minutes suivantes) : 0 skieur de plus en moyenne ; sa force, c'est de choisir le moment.
- REM_SB « Heure de pointe » : +20 % de capacité sur toutes les remontées pendant 60 s, recharge 4 min (20 % du temps).
- SER_SB « Service en terrasse » : offres de la buvette servies 2 à la fois ; ventes dans les files des remontées
  (quand les remontées limitent) : 30 % des skieurs servis attendent plus de 20 s, achat avec la part de la buvette,
  12 ventes/min au plus, prix de la buvette.
- PIS_SB « Ski de nuit » : +20 % d'arrivées pendant la nuit (5 min sur 20, Config EconomyAlpha.DayCycle).
- EQU_SB « Polyvalence » : capacité de la remontée la plus chargée +5 % (dans le plafond de 25 %) ; un employé
  inoccupé aide les offres (40 % de la capacité inemployée du guichet, par poste).
- EVE_SB « Grande Fête » : lanternes, +60 s au plus par Fête ; la Fête n'est pas comptée (comme les autres
  simulations) : sensibilité imprimée à part (2 Fêtes par heure).
- REP_SB « Ambassadeurs » : +1 % d'arrivées par point de note au-dessus de 88, au plus +5 % (borne : note ≥ 93).
Non comptés (comme les autres simulations) : Fête, boosts, remises (rythme d'achat), patience, satisfaction, note.
Limite : avant 12:41, le modèle ne connaît que les pastilles du carnet (ordre de grandeur) ; ce n'est pas un miroir du
serveur ; à revoir en Play (porte G2) et avec la simulation de l'alpha.

Contrôles (sortie « TOUS LES CONTRÔLES PASSENT » attendue) :
 1. Le script retrouve les nombres de compétences de skilltree_xp_sim (26 / 60 / 112 à 1 h / 3 h / 10 h, réparti).
 2. Arbre retenu : 7 × 16 = 112 compétences, ids de la Config ; chaque signature B a une règle (pas un simple chiffre).
 3. Plafonds : pour chaque chiffre permanent, total de l'arbre retenu <= plafond (Config, plus les plafonds nouveaux).
 4. D11 : aucun chiffre « argent », « XP » ou « multiplicateur de Fête » ; Fête = ×2 dans la Config ; Coup de feu <= Fête.
 5. Force A : pire accélération « retenu » / « papier » entre 10 min et 10 h <= +10 % (les deux façons de dépenser).
 6. Lancement : pire accélération « lot 1 » / « papier » <= +10 %.
 7. Signatures B aux niveaux multiples de 10 (2 ❄ ce niveau-là : juste le prix d'une signature), entre 40 et 70 ;
    signatures A entre 10 et 26.
 8. Point 6 de DEC-074 : aucune Vitesse dans les maillons 1 à 9 des Fêtes ; les maillons à Vitesse (10, 11, 13) ont
    un élément de Fête tant que les skis ne sont pas débloqués.
 9. Concentré : 1re signature B entre 1 h et 2 h 30 de jeu.
10. Config d'aujourd'hui = ce qui est mesuré : Accueil, Remontées, Services, Pistes de la Config = arbre retenu
    (effets, règle, palier) ; Équipe, Fêtes, Réputation de la Config = v1 figée (DEC-074 point 8).
"""
from __future__ import annotations

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import skilltree_xp_sim as SIM  # noqa: E402
import economy_upgrades_sim as US  # noqa: E402
import economy_progression_check as PC  # noqa: E402

VERBOSE = "-v" in sys.argv
LUAU = os.path.join(HERE, "..", "..", "src", "shared", "Config", "EconomyProgression.luau")
V1_REF = os.path.join(HERE, "economy_skilltree_v1_reference.luau")
BR = ["ACC", "REM", "SER", "PIS", "EQU", "EVE", "REP"]
LOT1 = ["ACC", "REM", "SER", "PIS"]
POS = ["01", "02", "03", "04", "05", "06", "SA", "07", "08", "09", "10", "11", "12", "13", "14", "SB"]
P = "palier"


# ---------------------------------------------------------------------------
# 1. Arbres lus dans les fichiers Luau : v1 validé (référence figée) et Config d'aujourd'hui (v2 lot 1).
# ---------------------------------------------------------------------------
NODE_RE = re.compile(r'^\s*k\(\{(.*?)\}(?:,\s*(?:"(\w+)"|nil))?(?:,\s*(MILESTONE|nil))?(?:,\s*\{([^}]*)\})?\)')


def parse_tree(path):
    """Lit les 7 branches d'un fichier Luau (Config v2 ou référence v1 figée) : effets, règle, palier, règles en plus."""
    src = open(path, encoding="utf-8").read()
    tree = {}
    for b in BR:
        start = src.index(f'add(branch("{b}", {{')
        end = src.index("}))", start)
        entries = [ln for ln in src[start:end].splitlines() if ln.strip().startswith("k(")]
        assert len(entries) == 16, (b, len(entries))
        for pos, ln in zip(POS, entries):
            m = NODE_RE.match(ln)
            assert m, (b, pos, ln)
            eff = {}
            for stat, val, scope in re.findall(r'e\("(\w+)", ([\d.]+)(?:, "(\w+)")?\)', m.group(1)):
                key = stat + (":" + scope if scope else "")
                eff[key] = eff.get(key, 0) + float(val)
            extra = re.findall(r'"(\w+)"', m.group(4) or "")
            tree[f"{b}_{pos}"] = dict(eff=eff, rule=m.group(2), milestone=m.group(3) == "MILESTONE", rules=extra)
    return tree


# Référence « validé v1 » FIGÉE (DEC-046) : l'arbre v1 tel qu'il était dans la Config au commit 4c98c73, copié dans
# tools/validation/economy_skilltree_v1_reference.luau. Depuis le commit 8e924a2 la Config est en v2 : la relire comme
# « validé » comparerait la v2 à elle-même (constat du 2026-12-09 : faux échecs +18,2 % et +12,4 %).
TODAY = parse_tree(V1_REF)  # arbre v1 validé (DEC-046), figé
CONFIG = parse_tree(LUAU)  # arbre de la Config d'aujourd'hui (v2 lot 1 depuis 8e924a2)
# Chiffres réellement lus par un service (relevé du 2026-12-09 : VisitorService, CrewService, BoostService,
# UpgradeService, GroomerService ; SkillTreeRules.CounterPatienceBonus ; règle NeverLeaves). Le reste : sans effet.
WIRED = {"Arrivals", "Arrivals:NoDayCycle", "StaffSpeed", "StaffSpeed:Tickets", "CounterPatience",
         "CounterPatience:AllPosts", "PartyCounterPatience", "LiftCapacity", "LiftUpgradeDiscount",
         "ServiceUpgradeDiscount", "StaffUpgradeDiscount", "HireDiscount", "SmallShare", "SmallPrice", "GroomerSpeed",
         "PartyDuration", "SpeedDuration", "BoostStock", "PartyDailyCap"}
WIRED_RULES = {"NeverLeaves"}


# ---------------------------------------------------------------------------
# 2. Arbre RETENU (DEC-074). Une entrée = (effets [(chiffre, valeur, portée)], règle, palier ?).
#    Chiffres existants de Types/Refonte.SkillStat, plus les NOUVEAUX (à créer par le Lead) :
#      CounterHelper (part d'un caissier en plus au guichet), LiftRepairSpeed (pannes réparées plus vite),
#      PartyShuttleExtra (skieurs en plus dans la navette de la Fête).
#    Portées : "Tickets" = guichet seulement ; "All" (StaffSpeed) = les 3 postes ; LiftCapacity = TOUTES les remontées
#    (télésiège compris) ; "AllPosts" (patience) ; "BeforeSkis" = seulement tant que les skis ne sont pas débloqués.
# ---------------------------------------------------------------------------
def n(effects=(), rule=None, palier=False):
    return dict(eff=list(effects), rule=rule, palier=palier)


RETAINED = {
    # Accueil et guichet (niv. 3) : arrivées +20 %, guichet +12 % + le saisonnier, patience +25 s.
    "ACC_01": n([("CounterPatience", 10, None)]),                      # Accueil chaleureux
    "ACC_02": n([("Arrivals", 0.02, None)]),                           # Affiches au col
    "ACC_03": n([("Arrivals", 0.06, "Shuttle")], "ClubShuttle", True),  # ◆ Navette du ski-club (par groupes)
    "ACC_04": n([("StaffSpeed", 0.03, "Tickets")]),                    # Monnaie préparée
    "ACC_05": n([("CounterPatience", 10, None)]),                      # Thé offert dans la file
    "ACC_06": n([("CounterHelper", 0.30, None)], None, True),          # ◆ Le saisonnier (DEC-074 point 3)
    "ACC_SA": n([], "WeekendBus"),                                     # ★ Car du week-end (10 skieurs / 10 min)
    "ACC_07": n([("Arrivals", 0.02, None)]),                           # Panneaux sur la route
    "ACC_08": n([("StaffSpeed", 0.03, "Tickets")]),                    # Forfaits à la journée
    "ACC_09": n([("Arrivals", 0.04, "Shuttle")], None, True),          # ◆ Office du tourisme
    "ACC_10": n([("StaffSpeed", 0.03, "Tickets")]),                    # Bornes de forfaits
    "ACC_11": n([("Arrivals", 0.02, None)]),                           # Accueil en plusieurs langues
    "ACC_12": n([("Arrivals", 0.04, "Shuttle")], "TrainShuttle", True),  # ◆ Navette de la gare (2e véhicule)
    "ACC_13": n([("StaffSpeed", 0.03, "Tickets")]),                    # Deuxième file
    "ACC_14": n([("CounterPatience", 5, None)]),                       # Banc chauffé
    "ACC_SB": n([], "EmileBus"),                                       # ★ Le car d'Émile (+ la file d'Émile)
    # Remontées (niv. 5) : capacité +12 % sur toutes les remontées, patience en file +30 s, remises −15 %, note +1.
    "REM_01": n([("LiftCapacity", 0.01, None)]),                       # Perches bien réglées
    "REM_02": n([("LiftPatience", 10, None)]),                         # Musique au départ
    "REM_03": n([("LiftCapacity", 0.03, None)], None, True),           # ◆ Pisteur au départ
    "REM_04": n([("LiftUpgradeDiscount", 0.03, None)]),                # Graissage régulier
    "REM_05": n([("LiftPatience", 10, None)]),                         # Abri de file
    "REM_06": n([("LiftCapacity", 0.03, None)], None, True),           # ◆ Moteurs révisés
    "REM_SA": n([], "SharedQueues"),                                   # ★ Files partagées
    "REM_07": n([("LiftCapacity", 0.01, None)]),                       # Câbles contrôlés
    "REM_08": n([("LiftUpgradeDiscount", 0.04, None)]),                # Plans d'Émile
    "REM_09": n([("LiftCapacity", 0.02, None)], None, True),           # ◆ Commande électronique
    "REM_10": n([("Satisfaction", 1, None)]),                          # Sièges rembourrés
    "REM_11": n([("LiftUpgradeDiscount", 0.04, None)]),                # Achats en gros
    "REM_12": n([("LiftCapacity", 0.02, None), ("LiftRepairSpeed", 0.5, None)], None, True),  # ◆ Équipe de maintenance
    "REM_13": n([("LiftPatience", 10, None)]),                         # Gare chauffée d'Émile
    "REM_14": n([("LiftUpgradeDiscount", 0.04, None)]),                # Pièces d'avance
    "REM_SB": n([], "RushHour"),                                       # ★ Heure de pointe (levier, 60 s)
    # Restauration et petits endroits (niv. 7) : totaux inchangés, ordre et objets nouveaux.
    "SER_01": n([("BarShare", 2, None)]),                              # Chocolat bien chaud
    "SER_02": n([("RentalPrice", 0.02, None)]),                        # Skis bien fartés
    "SER_03": n([("BarShare", 3, None)], None, True),                  # ◆ Terrasse au soleil
    "SER_04": n([("BarPrice", 0.02, None)]),                           # Crêpes au sucre
    "SER_05": n([("SmallShare", 2, None)]),                            # Casiers bien rangés
    "SER_06": n([("SmallShare", 3, None)], None, True),                # ◆ Photo souvenir
    "SER_SA": n([("BarShare", 5, None)], "DishOfTheDay"),              # ★ Plat du jour
    "SER_07": n([("ServiceUpgradeDiscount", 0.05, None)]),             # Fournisseurs de la vallée
    "SER_08": n([("RentalPackShare", 3, None)]),                       # Pack casque et bâtons
    "SER_09": n([("BarPrice", 0.03, None)], None, True),               # ◆ Vin chaud maison
    "SER_10": n([("BarShare", 1, None)]),                              # Banc chauffant
    "SER_11": n([("ServiceUpgradeDiscount", 0.05, None)]),             # Remises fournisseurs
    "SER_12": n([("SmallPrice", 0.03, None)], None, True),             # ◆ Luge du soir
    "SER_13": n([("SmallShare", 2, None)]),                            # Recettes d'Émile
    "SER_14": n([("ServiceUpgradeDiscount", 0.05, None)]),             # Achats groupés
    "SER_SB": n([], "TerraceService"),                                 # ★ Service en terrasse (serveur, files)
    # Pistes et neige (niv. 10) : note des pistes +5, usure −30 %, dameuse +20 %, arrivées +4 %, note station +1.
    "PIS_01": n([("SlopeNote", 1, None)]),                             # Balisage soigné
    "PIS_02": n([("SnowWear", 0.05, None)]),                           # Neige tassée
    "PIS_03": n([("GroomerSpeed", 0.10, None)], None, True),           # ◆ Dameuse rodée
    "PIS_04": n([("Arrivals", 0.02, None)]),                           # Pistes damées
    "PIS_05": n([("SlopeNote", 1, None)]),                             # Filets et matelas
    "PIS_06": n([("SnowWear", 0.10, None)], None, True),               # ◆ Canons d'appoint
    "PIS_SA": n([], "ArtificialSnow"),                                 # ★ Neige de culture
    "PIS_07": n([("GroomerSpeed", 0.05, None)]),                       # Dameuse chauffée
    "PIS_08": n([("SlopeNote", 1, None)]),                             # Pistes élargies
    "PIS_09": n([("Arrivals", 0.02, None), ("SlopeNote", 1, None)], None, True),  # ◆ Panorama noté
    "PIS_10": n([("SnowWear", 0.05, None)]),                           # Neige du matin
    "PIS_11": n([("GroomerSpeed", 0.05, None)]),                       # Dameuse à treuil
    "PIS_12": n([("SnowWear", 0.10, None)], None, True),               # ◆ Canons sur les crêtes
    "PIS_13": n([("SlopeNote", 1, None)]),                             # Bosses sculptées
    "PIS_14": n([("Satisfaction", 1, None)]),                          # Pisteur-secouriste
    "PIS_SB": n([], "NightSkiing"),                                    # ★ Ski de nuit (nocturnes)
    # Équipe (niv. 13) : vitesse +18 % sur les 3 postes, remises −11 %, embauche −10 %, patience +10 s, note +1.
    "EQU_01": n([("StaffSpeed", 0.01, None)]),                         # Tablier neuf
    "EQU_02": n([("StaffUpgradeDiscount", 0.03, None)]),               # Formation express
    "EQU_03": n([("StaffSpeed", 0.04, None)], None, True),             # ◆ Pause chocolat
    "EQU_04": n([("CounterPatience", 5, "AllPosts")]),                 # Badge du personnel
    "EQU_05": n([("StaffSpeed", 0.01, None)]),                         # Rotation des postes
    "EQU_06": n([("StaffSpeed", 0.03, None), ("Satisfaction", 1, None)], None, True),  # ◆ Uniformes d'Émile
    "EQU_SA": n([], "ServeTogether"),                                  # ★ Encaisser à deux
    "EQU_07": n([("HireDiscount", 0.10, None)]),                       # Recrutement au village
    "EQU_08": n([("StaffSpeed", 0.01, None)]),                         # Caisse rapide
    "EQU_09": n([("StaffSpeed", 0.04, None)], None, True),             # ◆ Repas du personnel
    "EQU_10": n([("StaffUpgradeDiscount", 0.04, None)]),               # Tutorat
    "EQU_11": n([("CounterPatience", 5, "AllPosts")]),                 # Esprit d'équipe
    "EQU_12": n([("StaffSpeed", 0.03, None)], None, True),             # ◆ Logement du personnel
    "EQU_13": n([("StaffSpeed", 0.01, None)]),                         # Maîtres du métier
    "EQU_14": n([("StaffUpgradeDiscount", 0.04, None)]),               # Plans de formation
    "EQU_SB": n([], "Versatility"),                                    # ★ Polyvalence
    # Événements et Fête (niv. 16) : Fête +60 s, Vitesse +2 min (après les skis), réserve +2, plafond +10 min.
    "EVE_01": n([("PartyDuration", 15, None)]),                        # Fanions de fête
    "EVE_02": n([("PartyDuration", 15, None)]),                        # Clochettes
    "EVE_03": n([], "PartyShuttle", True),                             # ◆ Annonce au micro (navette 4 skieurs)
    "EVE_04": n([("PartyDuration", 15, None)]),                        # Lampions
    "EVE_05": n([("PartySatisfaction", 2, None)]),                     # Musique d'ambiance
    "EVE_06": n([("BoostStock", 2, None)], None, True),                # ◆ Calendrier des fêtes
    "EVE_SA": n([("FreePartiesPerDay", 1, None), ("PartyDailyCap", 300, None)], "SaturdayParty"),  # ★ Fête du samedi
    "EVE_07": n([("PartyDuration", 15, None)]),                        # Feux de Bengale
    "EVE_08": n([], "PartyEveryThirdObjective"),                       # Carnet des fêtes (Fête avant les skis)
    "EVE_09": n([("PartyCounterPatience", 10, None)], None, True),     # ◆ Moniteurs déguisés
    "EVE_10": n([("SpeedDuration", 30, None), ("PartyShuttleExtra", 2, "BeforeSkis")]),  # Chaussures légères
    "EVE_11": n([("SpeedDuration", 60, None), ("PartyShuttleExtra", 2, "BeforeSkis")]),  # Feu de camp
    "EVE_12": n([("PartyShuttleExtra", 4, None)], "TorchDescent", True),  # ◆ Retraite aux flambeaux
    "EVE_13": n([("SpeedDuration", 30, None), ("PartyShuttleExtra", 2, "BeforeSkis")]),  # Bonshommes de neige
    "EVE_14": n([], "StarParty"),                                      # Festival d'hiver
    "EVE_SB": n([("PartyDailyCap", 300, None)], "GrandParty"),         # ★ Grande Fête (lanternes)
    # Réputation et Guide des Neiges (niv. 20) : vitesse de réputation +20 %, beauté +10 %, note +3, arrivées +6 %.
    "REP_01": n([("ReputationSpeed", 0.04, None)]),                    # Livre d'or
    "REP_02": n([("Satisfaction", 1, None)]),                          # Sourire de Marcel
    "REP_03": n([], "ClearBubbles", True),                             # ◆ Bulles claires
    "REP_04": n([("Satisfaction", 1, None)]),                          # Toilettes propres
    "REP_05": n([("ReputationSpeed", 0.04, None)]),                    # Avis des habitués
    "REP_06": n([("Arrivals", 0.02, None)], None, True),               # ◆ Plan des pistes
    "REP_SA": n([], "GuideNotebook"),                                  # ★ Carnet du Guide
    "REP_07": n([("ReputationSpeed", 0.04, None)]),                    # Panneau des records
    "REP_08": n([("Beauty", 0.05, None)]),                             # Photographe
    "REP_09": n([("Satisfaction", 1, None)], None, True),              # ◆ Accueil des familles
    "REP_10": n([("ReputationSpeed", 0.04, None)]),                    # Réponses aux avis
    "REP_11": n([("Beauty", 0.05, None)]),                             # Station photogénique
    "REP_12": n([("Arrivals", 0.02, None)], None, True),               # ◆ Label « Station familiale »
    "REP_13": n([("ReputationSpeed", 0.04, None)]),                    # Vitrine d'Émile
    "REP_14": n([("Arrivals", 0.02, None)]),                           # Critiques élogieuses
    "REP_SB": n([], "Ambassadors"),                                    # ★ Ambassadeurs
}

# Plafonds NOUVEAUX (à ajouter à Tree.Caps par le Lead) et réglages des signatures B (à ajouter à la Config).
NEW_CAPS = {"CounterHelper": 0.30, "LiftRepairSpeed": 0.50, "PartyShuttleExtra": 10}
SB_RULES = {  # valeurs des règles des signatures B retenues (ARBRE v2 §2.3 bis)
    "EmileBus": dict(skiers=30, cooldown_s=480, delay_s=15, never_leaves=True),
    "RushHour": dict(bonus=0.20, duration_s=60, rest_s=240, auto_queue=12, auto_after_s=30, auto_duration_s=40),
    "TerraceService": dict(offer_rate_factor=2, queue_wait_s=20, queue_sales_per_min=12, queue_wait_share=0.30),
    "NightSkiing": dict(night_arrivals=0.20),
    "Versatility": dict(idle_s=10, lift_help=0.05, offer_help=0.40),
    "GrandParty": dict(lanterns=4, seconds_each=15, max_extra_s=60),
    "Ambassadors": dict(note_from=88, pct_per_point=0.01, max_pct=0.05),
}
SIG_PAPER = ({"ACC": 15, "REM": 20, "SER": 30, "PIS": 25, "EQU": 35, "EVE": 40, "REP": 45},
             {"ACC": 60, "REM": 70, "SER": 90, "PIS": 80, "EQU": 100, "EVE": 110, "REP": 120})
SIG_ATELIER = ({"ACC": 10, "REM": 14, "SER": 14, "PIS": 16, "EQU": 18, "EVE": 22, "REP": 26},
               {"ACC": 40, "REM": 50, "SER": 75, "PIS": 50, "EQU": 60, "EVE": 60, "REP": 70})
SIG_RETAINED = ({"ACC": 10, "REM": 14, "SER": 14, "PIS": 16, "EQU": 18, "EVE": 22, "REP": 26},
                {"ACC": 40, "REM": 50, "SER": 70, "PIS": 50, "EQU": 60, "EVE": 60, "REP": 70})
OPEN = {"ACC": 3, "REM": 5, "SER": 7, "PIS": 10, "EQU": 13, "EVE": 16, "REP": 20}
FORBIDDEN_STATS = ("Money", "Cash", "Income", "Revenue", "Xp", "XP", "PartyMultiplier", "Multiplier")


# ---------------------------------------------------------------------------
# 3. Effets sur la recette (clés du modèle) pour chaque version.
#    Arr (arrivées), Lift (toutes remontées), LiftT (téléski seul, Config d'aujourd'hui), Tk (guichet), All (3 postes),
#    Helper (part d'un caissier), BarSh, SmSh (points), BarPr, RenPr, SmPr (fractions), Bus (skieurs/min),
#    RushOld (ancienne Heure de pointe : ×1,05 quand les remontées bloquent), Terrace, plus les signatures retenues :
#    RushLever, Night, PolyLift, PolyOffers, QueueSales, Amb.
# ---------------------------------------------------------------------------
STAT_KEY = {"Arrivals": "Arr", "LiftCapacity": "Lift", "CounterHelper": "Helper", "BarShare": "BarSh",
            "SmallShare": "SmSh", "BarPrice": "BarPr", "RentalPrice": "RenPr", "SmallPrice": "SmPr"}


def today_effects(node_id, wired_only):
    node = TODAY[node_id]
    out = {}
    m = {"Arrivals": "Arr", "Arrivals:NoDayCycle": "Arr", "LiftCapacity": "LiftT", "StaffSpeed:Tickets": "Tk",
         "StaffSpeed": "Tk", "BarShare": "BarSh", "SmallShare": "SmSh", "BarPrice": "BarPr", "RentalPrice": "RenPr",
         "SmallPrice": "SmPr"}
    for k, v in node["eff"].items():
        if wired_only and k not in WIRED:
            continue
        if k in m:
            out[m[k]] = out.get(m[k], 0) + v
    rule = node["rule"]
    if rule and (not wired_only or rule in WIRED_RULES):
        if rule == "WeekendBus":
            out["Bus"] = 8 / 12
        elif rule == "RushHour":
            out["RushOld"] = 1.20  # +20 % tant que la file dépasse 12 (modèle : toujours quand les remontées bloquent)
        elif rule == "TerraceService":
            out["Terrace"] = 1
    return out


def retained_effects(node_id, atelier=False):
    node = RETAINED[node_id]
    out = {}
    for stat, val, scope in node["eff"]:
        if stat == "StaffSpeed":
            key = "Tk" if scope == "Tickets" else "All"
        else:
            key = STAT_KEY.get(stat)
        if key:
            out[key] = out.get(key, 0) + val
    rule = node["rule"]
    if rule == "WeekendBus":
        out["Bus"] = 1.0  # 10 skieurs toutes les 10 min
    if atelier:  # signatures B telles que proposées à l'atelier (ARBRE_ATELIER §3)
        if rule == "RushHour":
            out["RushOld"] = 1.05
        elif rule == "TerraceService":
            out["Terrace"] = 1
        elif rule == "NightSkiing":
            out["Arr"] = out.get("Arr", 0) + 0.03  # repli d'aujourd'hui (la nuit ne baisse pas les arrivées)
        return out
    if rule == "RushHour":
        out["RushLever"] = SB_RULES["RushHour"]["bonus"]
    elif rule == "TerraceService":
        out["Terrace"] = 1
        out["QueueSales"] = 1
    elif rule == "NightSkiing":
        out["Night"] = SB_RULES["NightSkiing"]["night_arrivals"]
    elif rule == "Versatility":
        out["PolyLift"] = SB_RULES["Versatility"]["lift_help"]
        out["PolyOffers"] = SB_RULES["Versatility"]["offer_help"]
    elif rule == "Ambassadors":
        out["Amb"] = SB_RULES["Ambassadors"]["max_pct"]
    return out


def make_effects(kind):
    if kind == "jeu":
        return {i: today_effects(i, True) for i in TODAY}
    if kind == "papier":
        return {i: today_effects(i, False) for i in TODAY}
    if kind == "atelier":
        return {i: retained_effects(i, atelier=True) for i in RETAINED}
    if kind == "retenu":
        return {i: retained_effects(i) for i in RETAINED}
    if kind == "lot1":
        return {i: (retained_effects(i) if i[:3] in LOT1 else today_effects(i, True)) for i in RETAINED}
    raise ValueError(kind)


CAPS = dict(Arr=.30, Lift=.25, LiftT=.25, Tk=.35, BarSh=12, SmSh=12, BarPr=.10, RenPr=.10, SmPr=.10, All=.35)


def totals(eff, owned):
    t = {}
    for i in owned:
        for k, v in eff.get(i, {}).items():
            t[k] = t.get(k, 0) + v
    for k in list(t):
        if k in CAPS:
            t[k] = min(t[k], CAPS[k])
    t["TkAll"] = min(CAPS["Tk"], t.get("Tk", 0) + t.get("All", 0))  # guichet : un seul plafond (Accueil + Équipe)
    lift = t.get("Lift", 0) + t.get("LiftT", 0)
    if lift > CAPS["Lift"]:
        t["Lift"], t["LiftT"] = CAPS["Lift"] * t.get("Lift", 0) / lift, CAPS["Lift"] * t.get("LiftT", 0) / lift
    return t


# ---------------------------------------------------------------------------
# 4. Achat des ❄ : mêmes niveaux que skilltree_xp_sim, deux politiques.
# ---------------------------------------------------------------------------
def point_events(st):
    ev = [(t, 1 + (1 if lvl % 10 == 0 else 0)) for t, lvl in st["levels_t"]]
    ev.append((SIM.CHAPTER1_END, 1))
    t = 15 * 60 + 120 * 60
    while t <= 600 * 60:
        ev.append((t, 1))
        t += 120 * 60
    return sorted(ev)


def nodes_for(sig):
    nodes = []
    for b in BR:
        for i in range(1, 15):
            st = 1 if i <= 6 else (2 if i <= 11 else 3)
            nodes.append(dict(id=f"{b}_{i:02d}", b=b, i=i, cost=1, sig=False,
                              lvl=max({1: 1, 2: 10, 3: 30}[st], OPEN[b]), pre=f"{b}_{i - 1:02d}" if i > 1 else None))
        nodes.append(dict(id=f"{b}_SA", b=b, i=6.5, cost=2, sig=True, lvl=sig[0][b], pre=f"{b}_06"))
        nodes.append(dict(id=f"{b}_SB", b=b, i=14.5, cost=2, sig=True, lvl=sig[1][b], pre=f"{b}_14"))
    return nodes


def buy_timeline(st, sig, policy):
    nodes = nodes_for(sig)
    levels = st["levels_t"]
    ev = point_events(st)
    owned, out = set(), []
    pts, ei, li, lvl = 0, 0, 0, 1
    for t in range(0, 600 * 60 + 5, 5):
        while ei < len(ev) and ev[ei][0] <= t:
            pts += ev[ei][1]
            ei += 1
        while li < len(levels) and levels[li][0] <= t:
            lvl = levels[li][1]
            li += 1
        if lvl < 3:
            continue
        while True:
            av = [x for x in nodes if x["id"] not in owned and (x["pre"] is None or x["pre"] in owned)
                  and lvl >= x["lvl"]]
            if not av:
                break
            sigs = [x for x in av if x["sig"]]
            prog = {b: sum(1 for o in owned if o.startswith(b)) for b in BR}
            if sigs:
                x = sigs[0]
            elif policy == "réparti":
                x = min(av, key=lambda y: (y["cost"], y["i"], prog[y["b"]], BR.index(y["b"])))
            else:
                x = min(av, key=lambda y: (-prog[y["b"]], BR.index(y["b"]), y["i"]))
            if pts < x["cost"]:
                break
            pts -= x["cost"]
            owned.add(x["id"])
            out.append((t, x["id"]))
    return out


def owned_at(timeline, t):
    return {i for tb, i in timeline if tb <= t}


# ---------------------------------------------------------------------------
# 5. Recette possible avec l'arbre (economy_upgrades_sim.power, effets de l'arbre explicites).
# ---------------------------------------------------------------------------
def power_tree(lines, nn, t, side, tr):
    L = {ln["key"]: ln for ln in lines}

    def prod(key):
        v = 1.0
        for i in range(nn.get(key, 0)):
            v *= 1 + L[key]["amounts"][i]
        return v

    def summ(key):
        return sum(L[key]["amounts"][i] for i in range(nn.get(key, 0))) if key in L else 0

    vil_arr, vil_eur = US.village_at(side, t)
    ws = prod("WelcomeSign/Ads") * prod("WelcomeSign/Transport") * prod("WelcomeSign/Partners")
    arrivals = ws * (1 + tr.get("Arr", 0)) * (1 + vil_arr)
    tbar = 3.0 * prod("TBar/Poles") * prod("TBar/Motor") * prod("TBar/Cable") * (1 + tr.get("LiftT", 0) + tr.get("Lift", 0))
    chair = (summ("Chair/Sections") + summ("Chair/Seats")) * (1 + tr.get("Lift", 0))
    lifts = tbar + chair + tr.get("PolyLift", 0) * max(tbar, chair)  # Polyvalence : la remontée la plus chargée

    def crew(post):
        if nn.get(f"Staff/{post}/Hire", 0) < 1:
            return 0.0, 0.0, 0.0
        return 1 + nn.get(f"Staff/{post}/Extra", 0), summ(f"Staff/{post}/Speed"), summ(f"Staff/{post}/Kindness")

    s_t, sp_t, _ = crew("Tickets")
    eq = prod("Counter/Equipment")
    counter = 7.5 * (s_t + tr.get("Helper", 0)) * eq * (1 + sp_t) * (1 + tr["TkAll"])
    rental_price = (4.00 + summ("Rental/Gear") / 100.0) * (1 + tr.get("RenPr", 0))
    rental = 0.5 * rental_price
    bar_share = min(100, 45 + summ("Cafe/Terrace") + tr.get("BarSh", 0)) / 100.0
    bar_price = 2.50 * (1 + tr.get("BarPr", 0))
    bar = bar_share * bar_price
    small = 0.0
    common = summ("SmallSpots/Common") + tr.get("SmSh", 0)
    for ln in lines:
        if ln["effect"] == "SmallSpot" and nn.get(ln["key"], 0) >= 1:
            share, price = ln["amounts"][0]
            small += min(100, share + common) / 100.0 * price / 100.0 * (1 + tr.get("SmPr", 0))
    offers = []
    for post, eligible, price in (("Rental", 0.5, 2.00), ("Bar", bar_share, 1.50)):
        staff, speed, kind = crew(post)
        factor = SB_RULES["TerraceService"]["offer_rate_factor"] if tr.get("Terrace") and post == "Bar" else 1
        rate = 6.0 * staff * (1 + speed) * (1 + tr.get("All", 0)) * factor
        offers.append([rate, eligible, min(1.0, 0.5 + kind), price])
    return dict(arrivals=arrivals, bus=tr.get("Bus", 0), lifts=lifts, rush_old=tr.get("RushOld", 0), counter=counter,
                value=rental + bar + small + vil_eur, offers=offers, bar_share=bar_share, bar_price=bar_price,
                queue_sales=tr.get("QueueSales", 0), poly_offers=tr.get("PolyOffers", 0))


# Chance de commander au serveur dans une file (SER_SB). None = la part de la buvette (spec §2.3 bis : « même chance
# qu'à la buvette » = comptoir 40 + poêle 5 + pastilles Terrasse + arbre BarShare, bornée à 100) ; un nombre = chance
# fixe (sensibilité : 0,30 = première interprétation du Lead, qui recompte queue_wait_share).
# queue_wait_share (0,30) = part des skieurs servis qui attendent plus de 20 s : hypothèse du MODÈLE, que le serveur
# mesure pour de vrai (attente réelle de chaque skieur) ; ce n'est pas une chance.
QUEUE_CHANCE_OVERRIDE = None


def implied_one(pw, a0, base, arr_factor=1.0, lift_factor=1.0):
    lifts = pw["lifts"] * lift_factor
    arr = pw["arrivals"] * a0 * arr_factor + pw["bus"]
    if pw["rush_old"] and lifts < arr:
        lifts = min(arr, lifts * pw["rush_old"])
    served = min(arr, lifts, pw["counter"])
    spare = max(0.0, pw["counter"] - served)
    off = 0.0
    for rate, e, a, p in pw["offers"]:
        rate = rate + pw["poly_offers"] * spare  # Polyvalence : un employé inoccupé du guichet aide l'offre
        off += min(rate, served * e) * a * p
    extra = 0.0
    if pw["queue_sales"] and lifts < min(arr, pw["counter"]):  # files des remontées : le serveur vend
        rule = SB_RULES["TerraceService"]
        chance = pw["bar_share"] if QUEUE_CHANCE_OVERRIDE is None else QUEUE_CHANCE_OVERRIDE
        extra = min(rule["queue_sales_per_min"], served * rule["queue_wait_share"] * chance) * pw["bar_price"]
    return served * (base + pw["value"]) + off + extra


def implied(pw, a0, base, tr):
    """Moyenne pondérée : nuit (5 min sur 20) et Heure de pointe (60 s sur 300) si les signatures sont acquises."""
    night = tr.get("Night", 0)
    rush = tr.get("RushLever", 0)
    amb = 1 + tr.get("Amb", 0)
    states = [(1.0, 1.0, 1.0)]
    if night:
        states = [(w * f, a * (1 + night * g), lf) for (w, a, lf) in states
                  for f, g in ((0.75, 0), (0.25, 1))]
    if rush:
        rule = SB_RULES["RushHour"]
        duty = rule["duration_s"] / (rule["duration_s"] + rule["rest_s"])
        states = [(w * f, a, lf * (1 + rush * g)) for (w, a, lf) in states for f, g in ((1 - duty, 0), (duty, 1))]
    return sum(w * implied_one(pw, a0, base, a * amb, lf) for w, a, lf in states)


# ---------------------------------------------------------------------------
# 6. Contrôles statiques de l'arbre retenu.
# ---------------------------------------------------------------------------
def static_checks(cfg, chk):
    caps = dict(cfg["Tree"]["Caps"])
    caps.update(NEW_CAPS)
    chk("arbre retenu : 112 compétences, mêmes ids que la Config", len(RETAINED) == 112 and set(RETAINED) == set(TODAY))
    sb_rules = [RETAINED[f"{b}_SB"]["rule"] for b in BR]
    chk("chaque signature B a une règle (nouvelle façon de jouer)", all(sb_rules) and len(set(sb_rules)) == 7)
    tot = {}
    for node in RETAINED.values():
        for stat, val, scope in node["eff"]:
            key = stat + (":" + scope if scope == "BeforeSkis" else "")
            tot[key] = tot.get(key, 0) + val
    # Patience au guichet : Accueil + Équipe (« tous les postes ») partagent le plafond de 40 s.
    tot["CounterPatience"] = tot.get("CounterPatience", 0) + tot.pop("CounterPatience:AllPosts", 0)
    tot["PartyShuttleExtra"] = tot.get("PartyShuttleExtra", 0) + tot.pop("PartyShuttleExtra:BeforeSkis", 0)
    over = {k: (v, caps.get(k)) for k, v in tot.items() if caps.get(k) is None or v > caps[k] + 1e-9}
    chk("plafonds : chaque chiffre permanent de l'arbre retenu <= son plafond", not over, over)
    staff_all = tot.get("StaffSpeed", 0)
    chk("guichet : vitesse Accueil + Équipe <= 35 %", staff_all <= caps["StaffSpeed"] + 1e-9, staff_all)
    bad = [s for s in tot if any(f in s for f in FORBIDDEN_STATS)]
    chk("D11 : aucun chiffre argent, XP ou multiplicateur", not bad, bad)
    chk("D11 : Fête ×2 (jamais ×3), Coup de feu <= Fête", cfg["Boosts"]["Party"]["Multiplier"] == 2
        and cfg["Rush"]["Multiplier"] <= cfg["Boosts"]["Party"]["Multiplier"])
    sb_ok = all(SIG_RETAINED[1][b] % 10 == 0 and 40 <= SIG_RETAINED[1][b] <= 70 for b in BR)
    sa_ok = all(10 <= SIG_RETAINED[0][b] <= 26 for b in BR)
    chk("signatures B aux niveaux ronds (40 à 70, 2 ❄ ce niveau-là) ; A entre 10 et 26", sb_ok and sa_ok)
    eve_speed_early = [f"EVE_{p}" for p in POS[:10] if any(s == "SpeedDuration" for s, _, _ in RETAINED[f"EVE_{p}"]["eff"])]
    eve_speed = [i for i, nd in RETAINED.items() if i.startswith("EVE") and any(s == "SpeedDuration" for s, _, _ in nd["eff"])]
    party_before = all(any(sc == "BeforeSkis" for _, _, sc in RETAINED[i]["eff"]) for i in eve_speed)
    chk("DEC-074 point 6 : pas de Vitesse dans les maillons 1 à 9 ; élément de Fête avant les skis",
        not eve_speed_early and party_before and len(eve_speed) == 3, (eve_speed_early, eve_speed))
    # La Config d'aujourd'hui est bien ce que le script mesure (« retenu » et « lot 1 »).
    diff_lot1 = []
    for i, nd in RETAINED.items():
        if i[:3] not in LOT1:
            continue
        want = {}
        for stat, val, scope in nd["eff"]:
            key = stat + (":" + scope if scope else "")
            want[key] = round(want.get(key, 0) + val, 6)
        got = {k2: round(v, 6) for k2, v in CONFIG[i]["eff"].items()}
        if got != want or CONFIG[i]["rule"] != nd["rule"] or CONFIG[i]["milestone"] != nd["palier"]:
            diff_lot1.append(i)
    chk("Config v2 : Accueil, Remontées, Services, Pistes = arbre retenu (effets, règle, palier)", not diff_lot1, diff_lot1)
    diff_rest = [i for i in TODAY if i[:3] not in LOT1
                 and (CONFIG[i]["eff"] != TODAY[i]["eff"] or CONFIG[i]["rule"] != TODAY[i]["rule"])]
    chk("Config v2 : Équipe, Fêtes, Réputation = v1 figée (DEC-074 point 8)", not diff_rest, diff_rest)
    v1_lot1_same = sum(1 for i in TODAY if i[:3] in LOT1 and CONFIG[i]["eff"] == TODAY[i]["eff"]
                       and CONFIG[i]["rule"] == TODAY[i]["rule"])
    chk("référence v1 figée différente de la Config v2 (la comparaison n'est pas v2 / v2)", v1_lot1_same < 64,
        v1_lot1_same)
    return tot, caps


# ---------------------------------------------------------------------------
# 7. Rapport.
# ---------------------------------------------------------------------------
def main():
    results = []

    def chk(label, ok, detail=None):
        results.append(ok)
        print(f"  [{'OK' if ok else 'ÉCHEC'}] {label}" + ("" if ok or detail is None else f" : {detail}"))

    cfg = PC.load_config()
    lines = US.catalog_before(cfg)
    sc = US.side_runs("central")
    buys, _ = US.simulate(lines, "central", sc)
    _, owned_t, st, _ = SIM.simulate("central")
    n25 = US.owned_at(lines, buys, 25 * 60)
    pw25 = power_tree(lines, n25, 25 * 60, sc, totals({}, set()))
    a0 = 34.1 / pw25["arrivals"]
    served25 = min(pw25["arrivals"] * a0, pw25["lifts"], pw25["counter"])
    base = (US.income(25, SIM.SCENARIOS["central"]) - sum(min(r, served25 * e) * a * p for r, e, a, p in pw25["offers"])) \
        / served25 - pw25["value"]

    print("Contrôles statiques (arbre retenu)")
    tot, caps = static_checks(cfg, chk)

    tl = {}
    for pol in ("réparti", "concentré"):
        tl[("papier", pol)] = buy_timeline(st, SIG_PAPER, pol)
        tl[("atelier", pol)] = buy_timeline(st, SIG_ATELIER, pol)
        tl[("retenu", pol)] = buy_timeline(st, SIG_RETAINED, pol)
    tl_of = {"jeu": "papier", "papier": "papier", "atelier": "atelier", "retenu": "retenu", "lot1": "retenu"}

    print("\nContrôle du modèle d'achat (réparti, niveaux de skilltree_xp_sim)")
    same = True
    for m in (60, 180, 600):
        a = sum(1 for x in owned_t if x[0] <= m * 60 and x[1] != "MAI")
        b = len(owned_at(tl[("papier", "réparti")], m * 60))
        same = same and a == b
        print(f"  {m // 60} h : skilltree_xp_sim {a}, ce script {b}")
    chk("même nombre de compétences que skilltree_xp_sim (1 h, 3 h, 10 h)", same)

    effs = {k: make_effects(k) for k in ("jeu", "papier", "atelier", "retenu", "lot1")}
    marks = [10, 15, 20, 25, 40, 60, 90, 120, 150, 180, 240, 300, 360, 480, 600]
    res = {}
    for kind in effs:
        for pol in ("réparti", "concentré"):
            row = {}
            for m in marks:
                t = m * 60
                nn = US.owned_at(lines, buys, max(t, US.CARNET))
                tr = totals(effs[kind], owned_at(tl[(tl_of[kind], pol)], t))
                r0 = implied(power_tree(lines, nn, t, sc, totals({}, set())), a0, base, {})
                r1 = implied(power_tree(lines, nn, t, sc, tr), a0, base, tr)
                row[m] = r1 / r0
            res[(kind, pol)] = row

    label = {"jeu": "aujourd'hui en jeu", "papier": "validé DEC-046", "atelier": "atelier A",
             "retenu": "retenu DEC-074", "lot1": "lancement (lot 1)"}
    hdr = "  " + f"{'':<34}" + "".join(f"{US.mmss(m * 60):>8}" for m in marks)
    print("\nGain de recette apporté par l'arbre (avec / sans l'arbre − 1), scénario central")
    print(hdr)
    for kind in effs:
        for pol in ("réparti", "concentré"):
            print(f"  {label[kind] + ' · ' + pol:<34}" + "".join(f"{(res[(kind, pol)][m] - 1) * 100:>7.1f}%" for m in marks))

    print("\nAccélération par rapport à l'arbre validé (recette version / recette validée − 1, même façon de dépenser)")
    print(hdr)
    worst = {}
    for kind in ("atelier", "retenu", "lot1"):
        for ref in ("papier", "jeu"):
            for pol in ("réparti", "concentré"):
                vals = {m: res[(kind, pol)][m] / res[(ref, pol)][m] for m in marks}
                wm = max(vals, key=vals.get)
                worst[(kind, ref, pol)] = (vals[wm], wm)
                if ref == "papier" or VERBOSE:
                    lab = f"{label[kind]} / {'validé' if ref == 'papier' else 'en jeu'} · {pol}"
                    print(f"  {lab:<34}" + "".join(f"{(v - 1) * 100:>7.1f}%" for v in vals.values()))
    print("\nPire accélération (10 min – 10 h) :")
    for (kind, ref, pol), (v, wm) in worst.items():
        print(f"  {label[kind]:<20} contre {'l arbre validé' if ref == 'papier' else 'le jeu actuel':<15} {pol:<10}"
              f" {(v - 1) * 100:+5.1f} % (à {US.mmss(wm * 60)})")

    print("\nSignatures B (game changers) : heure d'achat")
    for kind in ("papier", "retenu"):
        for pol in ("réparti", "concentré"):
            sbs = [(t, i) for t, i in tl[(kind, pol)] if i.endswith("SB")]
            txt = ", ".join(f"{i[:3]} {US.mmss(t)}" for t, i in sbs) or "aucune avant 10 h"
            print(f"  {('validé' if kind == 'papier' else 'retenu'):<8} {pol:<10} {txt}")
    first_sb = min((t for t, i in tl[("retenu", "concentré")] if i.endswith("SB")), default=None)

    print("\nMoments forts (palier ◆ ou signature ★), arbre retenu, avant 3 h")
    for pol in ("réparti", "concentré"):
        mt = [t for t, i in tl[("retenu", pol)] if (RETAINED[i]["palier"] or i.endswith("SA") or i.endswith("SB"))
              and t <= 3 * 3600]
        gaps = sorted((b - a) / 60 for a, b in zip(mt, mt[1:]))
        allb = [t for t, i in tl[("retenu", pol)] if t <= 3 * 3600]
        print(f"  {pol:<10} {len(mt)} moments forts sur {len(allb)} achats ; écart médian {gaps[len(gaps) // 2]:.1f} min,"
              f" plus long {gaps[-1]:.1f} min ; 1er palier {US.mmss(mt[0])}")

    gp = SB_RULES["GrandParty"]
    fetes_h = 2
    extra = fetes_h * gp["max_extra_s"] / 3600 * (cfg["Boosts"]["Party"]["Multiplier"] - 1)
    print(f"\nSensibilité Grande Fête (Fête hors modèle) : {fetes_h} Fêtes/h × {gp['max_extra_s']} s de lanternes"
          f" = +{extra * 100:.1f} % de recette sur l'heure, dans le plafond quotidien de Fête"
          f" ({(cfg['Boosts']['Party']['DailyCapSeconds'] + caps['PartyDailyCap']) // 60} min par jour au plus).")

    global QUEUE_CHANCE_OVERRIDE
    print("\nSensibilité « Service en terrasse » : chance de commander dans une file (arbre retenu, concentré)")
    for mark in (240, 360, 600):
        t = mark * 60
        nn = US.owned_at(lines, buys, t)
        tr = totals(effs["retenu"], owned_at(tl[("retenu", "concentré")], t))
        pw = power_tree(lines, nn, t, sc, tr)
        vals = []
        for ov in (None, 0.30):
            QUEUE_CHANCE_OVERRIDE = ov
            vals.append(implied(pw, a0, base, tr))
        QUEUE_CHANCE_OVERRIDE = None
        print(f"  {US.mmss(t)} : part de la buvette ({pw['bar_share'] * 100:.0f} %) contre chance fixe de 30 % :"
              f" recette {(vals[0] / vals[1] - 1) * 100:+.2f} % (0 tant que les remontées ne limitent pas)")
    rule = SB_RULES["TerraceService"]
    for served in (20, 40, 80, 150):
        q = [min(rule["queue_sales_per_min"], served * rule["queue_wait_share"] * c) for c in (0.98, 0.45, 0.30)]
        print(f"  remontées saturées, {served} skieurs servis/min : ventes dans les files/min = {q[0]:.1f} (part 98 %),"
              f" {q[1]:.1f} (part 45 %), {q[2]:.1f} (chance fixe 30 %) ; plafond {rule['queue_sales_per_min']}")

    print("\nContrôles de la courbe")
    w = max(worst[("retenu", "papier", p)][0] for p in ("réparti", "concentré"))
    chk(f"force A : retenu / validé <= +10 % (pire : {(w - 1) * 100:+.1f} %)", w <= 1.10)
    w1 = max(worst[("lot1", "papier", p)][0] for p in ("réparti", "concentré"))
    chk(f"lancement : lot 1 / validé <= +10 % (pire : {(w1 - 1) * 100:+.1f} %)", w1 <= 1.10)
    chk(f"concentré : 1re signature B entre 1 h et 2 h 30 ({US.mmss(first_sb) if first_sb else '—'})",
        first_sb is not None and 3600 <= first_sb <= 9000)

    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if all(results) else f"{results.count(False)} CONTRÔLE(S) EN ÉCHEC"))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
