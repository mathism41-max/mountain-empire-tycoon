-- RÉFÉRENCE FIGÉE (lecture seule) : arbre de compétences v1 « validé DEC-046 », tel qu'il était dans
-- src/shared/Config/EconomyProgression.luau au commit 4c98c73 (avant l'arbre v2, lot 1, commit 8e924a2).
-- Propriétaire : game-economy-designer. N'est PAS chargé par le jeu (hors de src/, aucun projet Rojo ne le lit).
-- Sert de base de comparaison à tools/validation/economy_skilltree_feel_sim.py (« validé v1 » et « en jeu v1 »),
-- pour que la comparaison « v2 retenu / v1 validé » reste juste maintenant que la Config est en v2. Ne pas modifier.
-- Niveaux des signatures v1 (SignatureLevel) : ACC 15/60, REM 20/70, PIS 25/80, SER 30/90, EQU 35/100, EVE 40/110,
-- REP 45/120 (repris en dur dans le script : SIG_PAPER).

add(branch("ACC", {
	k({ e("Arrivals", 0.02) }), -- 01 Bouche-à-oreille
	k({ e("CounterPatience", 10) }), -- 02 Accueil chaleureux
	k({ e("Arrivals", 0.03) }), -- 03 Navette du ski-club
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 04 Monnaie préparée
	k({ e("Arrivals", 0.02) }), -- 05 Affiches au col
	k({ e("CounterPatience", 5) }), -- 06 Banc de la file
	k({}, "WeekendBus"), -- SA Car du week-end (niv. 15)
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 07 Forfaits à la journée
	k({ e("Arrivals", 0.02) }), -- 08 Panneaux sur la route
	k({ e("CounterPatience", 10) }), -- 09 Thé offert dans la file
	k({ e("Arrivals", 0.03) }), -- 10 Office du tourisme
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 11 Deuxième file
	k({ e("Arrivals", 0.03) }), -- 12 Navette de la gare
	k({ e("Arrivals", 0.03) }), -- 13 Accueil en plusieurs langues
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 14 Bornes de forfaits
	k({}, "NeverLeaves"), -- SB La file d'Émile (niv. 60)
}))

-- Remontées.
add(branch("REM", {
	k({ e("LiftCapacity", 0.02) }), -- 01 Perches bien réglées
	k({ e("LiftPatience", 10) }), -- 02 Musique au départ
	k({ e("LiftUpgradeDiscount", 0.03) }), -- 03 Graissage régulier
	k({ e("LiftCapacity", 0.03) }), -- 04 Pisteur au départ
	k({ e("LiftPatience", 10) }), -- 05 Abri de file
	k({ e("LiftCapacity", 0.02) }), -- 06 Câbles contrôlés
	k({}, "SharedQueues"), -- SA Files partagées (niv. 20)
	k({ e("LiftCapacity", 0.03) }), -- 07 Moteurs révisés
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 08 Plans d'Émile
	k({ e("LiftPatience", 10) }), -- 09 Gare chauffée d'Émile
	k({ e("Satisfaction", 1) }), -- 10 Sièges rembourrés
	k({ e("LiftCapacity", 0.04) }), -- 11 Commande électronique
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 12 Achats en gros
	k({ e("LiftCapacity", 0.04) }), -- 13 Équipe de maintenance
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 14 Pièces d'avance
	k({}, "RushHour"), -- SB Heure de pointe (niv. 70) : +20 % temporaire
}))

-- Restauration et petits endroits.
add(branch("SER", {
	k({ e("BarShare", 2) }), -- 01 Chocolat bien chaud
	k({ e("RentalPrice", 0.02) }), -- 02 Skis bien fartés
	k({ e("SmallShare", 2) }), -- 03 Casiers bien rangés
	k({ e("BarPrice", 0.02) }), -- 04 Crêpes au sucre
	k({ e("BarShare", 2) }), -- 05 Terrasse au soleil
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 06 Fournisseurs de la vallée
	k({ e("BarShare", 5) }, "DishOfTheDay"), -- SA Plat du jour (niv. 30)
	k({ e("SmallShare", 2) }), -- 07 Photo souvenir
	k({ e("RentalPackShare", 3) }), -- 08 Pack casque et bâtons
	k({ e("BarPrice", 0.03) }), -- 09 Vin chaud maison
	k({ e("BarShare", 2) }), -- 10 Banc chauffant
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 11 Remises fournisseurs
	k({ e("SmallShare", 3) }), -- 12 Luge du soir
	k({ e("SmallPrice", 0.03) }), -- 13 Recettes d'Émile
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 14 Achats groupés
	k({}, "TerraceService"), -- SB Service en terrasse (niv. 90)
}))

-- Pistes et neige. PIS_SB : repli +3 % d'arrivées sans cycle jour-nuit (scope "NoDayCycle", compté dans le plafond).
add(branch("PIS", {
	k({ e("SlopeNote", 1) }), -- 01 Balisage soigné
	k({ e("SnowWear", 0.05) }), -- 02 Neige tassée
	k({ e("GroomerSpeed", 0.05) }), -- 03 Dameuse rodée
	k({ e("Arrivals", 0.02) }), -- 04 Pistes damées
	k({ e("SlopeNote", 1) }), -- 05 Filets et matelas
	k({ e("SnowWear", 0.05) }), -- 06 Neige du matin
	k({}, "ArtificialSnow"), -- SA Neige de culture (niv. 25)
	k({ e("GroomerSpeed", 0.05) }), -- 07 Dameuse chauffée
	k({ e("SlopeNote", 1) }), -- 08 Pistes élargies
	k({ e("SnowWear", 0.05) }), -- 09 Canons d'appoint
	k({ e("Arrivals", 0.02) }), -- 10 Panorama noté
	k({ e("SlopeNote", 1) }), -- 11 Bosses sculptées
	k({ e("GroomerSpeed", 0.10) }), -- 12 Dameuse à treuil
	k({ e("SnowWear", 0.10) }), -- 13 Neige d'altitude
	k({ e("SnowWear", 0.05) }), -- 14 Canons sur les crêtes
	k({ e("Arrivals", 0.03, "NoDayCycle") }, "NightSkiing"), -- SB Ski de nuit (niv. 80)
}))

-- Équipe. « Patience à tous les postes » : scope "AllPosts".
add(branch("EQU", {
	k({ e("StaffSpeed", 0.02) }), -- 01 Tablier neuf
	k({ e("StaffUpgradeDiscount", 0.03) }), -- 02 Formation express
	k({ e("StaffSpeed", 0.03) }), -- 03 Pause chocolat
	k({ e("CounterPatience", 5, "AllPosts") }), -- 04 Badge du personnel
	k({ e("StaffSpeed", 0.02) }), -- 05 Rotation des postes
	k({ e("Satisfaction", 1) }), -- 06 Uniformes d'Émile
	k({}, "ServeTogether"), -- SA Encaisser à deux (niv. 35) : +25 % hors plafond
	k({ e("StaffSpeed", 0.03) }), -- 07 Caisse rapide
	k({ e("HireDiscount", 0.10) }), -- 08 Recrutement au village
	k({ e("StaffUpgradeDiscount", 0.04) }), -- 09 Tutorat
	k({ e("StaffSpeed", 0.02) }), -- 10 Repas du personnel
	k({ e("CounterPatience", 5, "AllPosts") }), -- 11 Esprit d'équipe
	k({ e("StaffSpeed", 0.03) }), -- 12 Logement du personnel
	k({ e("StaffUpgradeDiscount", 0.04) }), -- 13 Plans de formation
	k({ e("StaffSpeed", 0.03) }), -- 14 Maîtres du métier
	k({}, "Versatility"), -- SB Polyvalence (niv. 100)
}))

-- Événements et Fête.
add(branch("EVE", {
	k({ e("PartyDuration", 15) }), -- 01 Fanions de fête
	k({ e("SpeedDuration", 30) }), -- 02 Chaussures légères
	k({ e("PartyDuration", 15) }), -- 03 Clochettes
	k({}, "PartyShuttle"), -- 04 Annonce au micro
	k({ e("SpeedDuration", 30) }), -- 05 Lampions
	k({ e("PartySatisfaction", 2) }), -- 06 Musique d'ambiance
	k({ e("FreePartiesPerDay", 1), e("PartyDailyCap", 300) }, "SaturdayParty"), -- SA Fête du samedi (niv. 40)
	k({ e("PartyDuration", 15) }), -- 07 Feux de Bengale
	k({}, "PartyEveryThirdObjective"), -- 08 Carnet des fêtes
	k({ e("PartyDuration", 15) }), -- 09 Grand bal
	k({ e("BoostStock", 2) }), -- 10 Calendrier des fêtes
	k({ e("PartyCounterPatience", 10) }), -- 11 Moniteurs déguisés (dans le plafond de 40 s)
	k({ e("SpeedDuration", 60) }), -- 12 Feu de camp
	k({}, "TorchDescent"), -- 13 Retraite aux flambeaux
	k({}, "StarParty"), -- 14 Festival d'hiver
	k({ e("PartyDailyCap", 300) }, "GrandParty"), -- SB Grande Fête (niv. 110)
}))

-- Réputation et Guide des Neiges.
add(branch("REP", {
	k({ e("ReputationSpeed", 0.04) }), -- 01 Livre d'or
	k({ e("Satisfaction", 1) }), -- 02 Sourire de Marcel
	k({}, "ClearBubbles"), -- 03 Bulles claires
	k({ e("Satisfaction", 1) }), -- 04 Toilettes propres
	k({ e("ReputationSpeed", 0.04) }), -- 05 Avis des habitués
	k({ e("Satisfaction", 1) }), -- 06 Plan des pistes
	k({}, "GuideNotebook"), -- SA Carnet du Guide (niv. 45)
	k({ e("ReputationSpeed", 0.04) }), -- 07 Panneau des records
	k({ e("Arrivals", 0.02) }), -- 08 Photographe
	k({ e("Satisfaction", 1) }), -- 09 Accueil des familles
	k({ e("ReputationSpeed", 0.04) }), -- 10 Réponses aux avis
	k({ e("Beauty", 0.05) }), -- 11 Station photogénique
	k({ e("Arrivals", 0.02) }), -- 12 Label « Station familiale »
	k({ e("Beauty", 0.05) }), -- 13 Vitrine d'Émile
	k({ e("ReputationSpeed", 0.04) }), -- 14 Critiques élogieuses
	k({}, "Ambassadors"), -- SB Ambassadeurs (niv. 120) : temporaire, hors plafond permanent
}))
