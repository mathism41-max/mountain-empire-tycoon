--!strict
-- Refonte (types) : contrats de la refonte des 10 premières minutes (DEC-040 à DEC-046) : boutons au sol, guichet, employés, sous-améliorations, XP / niveau / points ❄ / compétences, boosts gratuits, cadeau du jour. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit AVANT tout code de la refonte (étape B1 du plan
-- docs/reports/point-plan-refonte-2026-12-07.md) : le serveur (B2) et l'interface de l'ui-ux (B3) codent contre lui.
-- Références : docs/design/ETUDE_TYCOONS_ROBLOX.md §4, docs/design/ARBRE_COMPETENCES_XP.md (§1, §2, §3, §5),
-- docs/ui/REFONTE_UI.md, docs/TechnicalArchitecture.md §8 octodecies.
-- Valeurs chiffrées : Config/EconomyProgression (structure : lead ; valeurs : game-economy-designer).
-- Règles pures : Utilities/XpRules (XP, niveau, ❄, règle du record), Utilities/SkillTreeRules (arbre, plafonds).
-- Intentions client : Utilities/RefonteRequests (schéma des arguments) + catalogue Types/Network.
-- Réplication : Types/ClientContract (attributs Player, PadAttributes, CounterAttributes, ProgressEvent).
--
-- Règles communes (non négociables, rappel) :
-- - D11 : l'argent vient SEULEMENT des clients servis (et des primes ponctuelles du serveur). Aucun bouton, employé,
--   compétence ni boost ne crée d'argent par lui-même. La Fête ×2 multiplie la dépense des clients, jamais l'XP.
-- - XP et ❄ ne sont jamais de l'argent et ne s'achètent jamais (ni euros, ni Robux) ; aucune Remote ne crédite d'XP.
-- - Montants en CENTIMES entiers ; durées en SECONDES ; horodatages = os.time() du SERVEUR (jamais une heure client).
-- - Identifiants SAUVEGARDÉS (boutons, lignes, compétences, postes) : format ^%a[%w_]*$, ne jamais renommer.

-- ===== 1. Phase du joueur et boutons au sol (« plaques d'Émile », étude §4.1 à §4.3) =====

-- "Awakening" : Réveil de la station, seulement des boutons au sol (0 à ≈ 12 min 40) ;
-- "FreeBuild" : carnet d'Émile acheté, construction libre (menu Triangle). L'arbre, lui, s'ouvre au niveau 3 dans
-- les deux phases (DEC-046 point 2 ; correction B2).
export type Phase = "Awakening" | "FreeBuild"

-- Deux boutons visibles à la fois : un « chantier » (Work) et un « petit plus » (Small, 2 à 15 €).
export type PadLane = "Work" | "Small"

-- Ce que fait un bouton (le bouton est une pastille du bâtiment auquel il appartient, ARBRE §3.3) :
--   "Build"    : pose l'objet `target` à son emplacement fixe `spot` du gabarit de vallée (D2, DEC-011)
--   "Step"     : achète la pastille suivante de la ligne `line` de l'objet `target` (sous-amélioration)
--   "LevelUp"  : passe l'objet `target` au niveau supérieur (ex. « Agrandir la location », « Poêle »)
--   "Hire"     : embauche au poste `post` (« Embaucher un caissier » = Léa, poste Tickets)
--   "Renfort"  : 1re pastille « Renfort » du poste `post` (« 2e guichet et 2e caissier »)
--   "Decor"    : pose un décor ou restaure un vestige d'Émile à son emplacement fixe (petit plus)
--   "Notebook" : carnet de plans d'Émile, gratuit : fin du Réveil (Phase -> "FreeBuild", construction libre)
export type PadEffect = "Build" | "Step" | "LevelUp" | "Hire" | "Renfort" | "Decor" | "Notebook"

-- Identifiant de bouton (sauvegardé) : ex. "OpenSlope", "Welcome1", "HireTickets", "Notebook".
export type PadId = string

-- Fiche d'un bouton (Config/EconomyProgression.Pads, dans l'ordre d'apparition ; valeurs : étude §4.3 a).
export type PadSpec = {
	id: PadId,
	lane: PadLane,
	price: number, -- centimes, entier > 0 ; 0 seulement pour "Notebook"
	effect: PadEffect,
	target: string?, -- UpgradeTargetKind (Build, Step, LevelUp, Decor) ou genre de décor (Decor)
	line: string?, -- ligne de sous-amélioration (Step)
	post: StaffPost?, -- Hire, Renfort
	spot: string, -- emplacement fixe du gabarit (Config/ValleyTemplate, à ajouter en B2) ; le client ne l'envoie jamais
	holdSeconds: number, -- 0 (achat immédiat) ou 0,5 au-delà de 50 € : CONFORT client, non exigé par le serveur
	requires: { PadId }?, -- boutons à avoir achetés avant (en plus de l'ordre de la voie)
	stars: number?, -- étoiles minimales (bouton « verrouillé » avec cadenas ★★ sinon)
}

-- État d'un bouton VU PAR LE SERVEUR (attribut PadAttributes.State) : "Locked" (condition non remplie) ou "Open".
-- « Trop cher » / « Disponible », le remplissage de l'anneau (fill 0..1) et « encore 18 s » sont CALCULÉS PAR LE
-- CLIENT à partir de l'attribut Cents et de IncomePerMinute (affichage seulement ; le serveur revérifie les fonds).
export type PadServerState = "Locked" | "Open"
export type PadClientState = "Locked" | "TooExpensive" | "Ready" | "Holding"

-- Champ sauvegardé `onboarding` (propriétaire prévu : PadService, B2).
export type OnboardingData = {
	phase: Phase,
	pads: { [PadId]: number }, -- boutons achetés : id -> os.time() d'achat (ensemble ; jamais rendu à la démolition)
	servedByHand: number, -- clients encaissés par le joueur lui-même (compteur, entonnoir « 1er client servi »)
	-- DEC-107 G : drapeau de l'entonnoir d'arrivée (Utilities/FunnelRules, entier 0..FunnelRules.MaxEncoded ; clé disque
	-- `af`, écrite seulement si > 0). Champ de TelemetryService ; aucun effet de jeu. nil / 0 = pas encore évalué.
	-- Champ FACULTATIF ajouté sans changer de schéma (aucun effet de jeu) : un serveur plus ancien l'ignore et le perd à
	-- sa sauvegarde, et l'entonnoir le réévalue alors comme profil « ancien » (rien n'est renvoyé).
	funnel: number?,
	-- U1 (DEC-111 n° 8, DEC-110 n° 6) : moments uniques des 30 premières minutes (Utilities/EarlyMomentRules ; bit 1 =
	-- coffre de Marcel donné, bit 2 = navette « waouh » arrivée ; clé disque `mo`, écrite seulement si > 0). Champ
	-- d'EarlyMomentService. Champ FACULTATIF ajouté sans changer de schéma (comme `funnel`) : un serveur plus ancien
	-- l'ignore et le perd à sa sauvegarde (le moment serait alors rejoué une fois : sans risque, rien de payant).
	moments: number?,
}

-- ===== 2. Guichet tenu par le joueur, puis par les employés (DEC-042, ARBRE §3.5, §3.6) =====

-- Postes (un comptoir par poste). Tickets = guichet des forfaits (seul passage obligatoire : un encaissement = tout
-- ce que paie le client) ; Rental et Bar = « offre en plus » (pack casque et bâtons, crêpe ou gaufre).
export type StaffPost = "Tickets" | "Rental" | "Bar"

-- Ce que veut le premier client de la file (bulle au-dessus de lui).
export type CounterWant = "Pass" | "Pack" | "Snack"

-- Règle de patience (Config/EconomyProgression.Patience ; DEC-046 point 2) :
-- - avant la 1re embauche (aucun poste jamais embauché) : patience INFINIE au guichet, rien n'est perdu ; au-delà de
--   `QueueVisibleMax` clients dans la file, les arrivées se mettent en pause (attente au parking, aucun client perdu) ;
-- - après la 1re embauche : `AfterHireSeconds` (60 s) + Amabilité + arbre (plafond +40 s), infinie avec ACC_SB ;
--   à zéro, le client repart SANS PAYER (bulle « Trop d'attente ! ») ;
-- - offre en plus (Rental, Bar) : `OfferSeconds` (15 s), le client ne perd jamais son achat de base.
export type PatienceConfig = {
	QueueVisibleMax: number, -- 12
	AfterHireSeconds: number, -- 60
	OfferSeconds: number, -- 15
	GuideToCounterSeconds: number, -- 10 : empreintes de guidage vers le guichet quand un client attend sans personne
}

-- Intention « servir » : le client envoie seulement le poste (Remote CounterServe). Le serveur vérifie : comptoir de
-- SA vallée construit, personnage sur le tapis de service (distance serveur), un client au comptoir, cadence
-- (anti-répétition 0,25 s par le seau de Net). Résultat : le client paie son prix (serveur), XP Xp.ClientManual.
-- Aucun client au comptoir : rien n'est envoyé au client (« appui trop tôt : rien, aucun son », REFONTE §6 bis).

-- ===== 3. Employés : embauche, qualités en pastilles, niveau affiché (ARBRE §3.5) =====

-- Qualités : Rapidité (+15 % de clients/min), Amabilité (patience +10 s et note de service +1, ou +4 points
-- d'acceptation de l'offre ; DEC-064 : +5 s ou +3 points à partir de la 6e pastille), Renfort (+1 employé au poste).
export type StaffTrait = "Speed" | "Kindness" | "Extra"

-- Champ sauvegardé `crew` (propriétaire prévu : CrewService, B2) : poste -> fiche ; absent = jamais embauché.
-- Pas de salaire au prototype (ARBRE §3.5). Niveau AFFICHÉ (« Léa Niv. 2 ») = XpRules.StaffLevel(traits) :
-- 1 + floor(pastilles / 2), au plus StaffLevelMax (14, DEC-064). Prénom : affichage seulement (Léa au guichet, DEC-046).
export type CrewRecord = {
	hired: boolean,
	paid: number, -- centimes payés (embauche + pastilles), base d'un éventuel remboursement (aucun prévu)
	traits: { [string]: number }, -- StaffTrait -> pastilles achetées (DEC-064 : Speed 0..11, Kindness 0..12, Extra 0..3)
}
export type CrewData = { [string]: CrewRecord }

-- Fiche de poste (Config/EconomyProgression.Staff) : prix en centimes, effets.
export type StaffPostConfig = {
	HireCost: number,
	BaseRatePerMinute: number, -- clients / min d'un employé (Tickets 7,5 ; Rental et Bar 6)
	OfferPrice: number?, -- centimes de l'offre en plus (Rental 200, Bar 150)
	OfferAcceptance: number?, -- part des clients qui acceptent (0,5)
	SpeedSteps: { number }, -- prix des pastilles Rapidité (+15 % chacune ; 11 depuis DEC-064, 16 au plus)
	KindnessSteps: { number }, -- prix des pastilles Amabilité (12 depuis DEC-064, 16 au plus)
	ExtraSteps: { number }, -- prix des 3 pastilles Renfort (+1 employé chacune)
	SpeedPerStep: number, -- 0,15
	-- DEC-064 : UNE VALEUR PAR PASTILLE (même longueur que KindnessSteps), comme `perStep` des sous-améliorations.
	KindnessPatiencePerStep: { number }?, -- Tickets : secondes (+10 s puis +5 s à partir de la 6e)
	KindnessNotePerStep: number?, -- Tickets : +1 note de service
	KindnessAcceptPerStep: { number }?, -- Rental, Bar : part d'acceptation (+0,04 puis +0,03 à partir de la 6e)
	Unlock: string?, -- condition d'ouverture du poste (Rental : "RentalLevel2" ; Bar : "CafeCounter")
}

-- ===== 4. Sous-améliorations (pastilles par bâtiment, ARBRE §3.4, REFONTE §8) =====

-- Objets qui ont des lignes de pastilles. Nouveaux genres de bâtiment proposés (B2, modèles de l'Art) : "Counter"
-- (guichet d'Émile), "WelcomeSign" (panneau d'accueil « Faire venir du monde »), "SmallSpots" (petits endroits :
-- luge des enfants, point photo, casiers, vin chaud). "Rental", "Cafe" (buvette), "TBar", "Chair" existent déjà.
-- DEC-085 (docs/design/DAMEUSE_AMELIORABLE.md v0.1) : "Groomer" = la DAMEUSE du joueur (installation fixe attachée au
-- joueur, clé "Groomer" du champ `upgrades`, identifiant réservé Limits.MaxId − 3 ; achetée depuis le panneau du garage).
export type UpgradeTargetKind =
	"WelcomeSign"
	| "TBar"
	| "Counter"
	| "Rental"
	| "Cafe"
	| "SmallSpots"
	| "Chair"
	| "Groomer"

-- Familles de remise de l'arbre (§2.2 : −15 % au plus par famille).
export type DiscountFamily = "Lifts" | "Services" | "Staff" | "None"

-- Effet d'une pastille (le serveur l'applique ; l'interface montre le pictogramme).
export type UpgradeEffect =
	"Arrivals" -- multiplicateur d'arrivées (+0,28 puis +0,15 par pastille, WelcomeSign)
	| "LiftCapacity" -- capacité de la remontée (+25 %)
	| "LiftPatience" -- patience dans la file (+10 s)
	| "LiftRate" -- skieurs/min en plus (télésiège : +5 puis +2)
	| "CounterSpeed" -- encaissement des employés du guichet (+33 %)
	| "CounterPatience" -- patience au guichet (+10 s)
	| "RentalPrice" -- centimes par location (+25 ou prix fixe)
	| "BarShare" -- part des clients de la buvette (+4 points)
	| "SmallShare" -- part des petits endroits (+3 points)
	| "Opens" -- ouvre un service (crêpes, comptoir, petit endroit)
	| "Satisfaction" -- satisfaction (+1)
	-- DEC-085, dameuse améliorable (lus par GroomerRules.Machine, jamais par la simulation des visiteurs directement) :
	| "GroomerSpeedMps" -- m/s ajoutés à la vitesse de la machine (+0,8 par pastille ; plafond machine 8,4 m/s)
	| "GroomerWear" -- part d'usure de la neige en moins (+0,075 par pastille ; plafond 0,30 ; combiné à l'arbre >= 0,5)
	| "GroomerBoardSeconds" -- VALEUR ABSOLUE : sortie du garage en secondes au dernier niveau acheté (10 -> 8, 6, 5, 4)

export type UpgradeLineSpec = {
	id: string, -- identifiant sauvegardé de la ligne (ex. "Poles", "Motor", "Cable", "Ads")
	steps: { number }, -- prix de chaque pastille, centimes entiers > 0 (arrondis à 0,10 €)
	effect: UpgradeEffect,
	perStep: { number }, -- valeur de l'effet de chaque pastille (même longueur que steps)
	minLevel: number?, -- niveau du bâtiment requis (ex. Rental « Guichets et matériel » : niv. 2)
	stars: number?, -- étoiles requises (Gare chauffée ★★)
	countsForLevel: boolean, -- la pastille compte dans la barre « Niveau 2 : x / N »
	-- DEC-085 (dameuse) : PORTE par pastille = niveau du JOUEUR requis pour acheter la pastille n (même longueur que
	-- steps). Absente : aucune porte de niveau du joueur. Refus "Locked" sinon (UpgradeRules.CheckStep).
	playerLevels: { number }?,
	bandStuds: { number }?, -- dameuse, ligne Largeur : largeur de la bande de stries (studs) après la pastille n
	features: { GroomerFeature }?, -- dameuse, ligne Confort : fonction débloquée par la pastille n
}

export type UpgradeLevelSpec = {
	level: number, -- niveau atteint (2, 3)
	price: number, -- centimes (« Passer au niveau 2 »)
	stepsRequired: number, -- pastilles « countsForLevel » nécessaires (barre pleine), 0 si aucune
	effect: string, -- texte technique de l'effet (affichage : Strings de l'ui-ux)
}

export type UpgradeTargetSpec = {
	kind: UpgradeTargetKind,
	family: DiscountFamily,
	lines: { UpgradeLineSpec },
	levels: { UpgradeLevelSpec },
	-- DEC-085 : false = ses pastilles ne rapportent AUCUNE XP (dameuse : spec §4, D11). Absent = XP comme avant.
	xp: boolean?,
}

-- ===== 4 ter. Dameuse améliorable (DEC-085, docs/design/DAMEUSE_AMELIORABLE.md v0.1) =====
-- Fonctions débloquées par la ligne Confort : régulateur (plus besoin de tenir R2), enchaînement des pistes (une
-- pression = toutes les pistes de la nuit ; aussi appris par Lina à la mission 7.1), cabine chauffée et radio, cabine
-- panoramique (choix de la caméra). Effets serveur : Cruise et Chain ; Cab et Panorama : affichage (client).
export type GroomerFeature = "Cruise" | "Chain" | "Cab" | "Panorama"

-- Machine du joueur calculée par GroomerRules.Machine (pastilles de la clé "Groomer" + leçon de Lina), figée au
-- départ d'une session (un achat pendant la conduite compte à la session suivante, spec §7).
export type GroomerMachine = {
	speedLevel: number, -- pastilles Vitesse 0..3
	widthLevel: number, -- pastilles Largeur 0..4
	comfortLevel: number, -- pastilles Confort 0..4
	speedMps: number, -- vitesse de la MACHINE (m/s, avant l'arbre), 6 .. 8,4
	wearCut: number, -- usure de la neige en moins due à la largeur, 0 .. 0,30
	bandStuds: number, -- largeur de la bande de stries (studs) : 13,6 sans pastille, puis 16 / 19 / 22 / 25
	boardSeconds: number, -- sortie du garage (s) : 10, puis 8 / 6 / 5 / 4 (jamais sous 4)
	cruise: boolean, -- régulateur (Confort 1)
	chain: boolean, -- enchaînement (Confort 2, OU appris par Lina)
	chainFromLina: boolean, -- enchaînement appris par Lina (mission 7.1) sans la pastille Confort 2
	cab: boolean, -- cabine chauffée et radio (Confort 3)
	panorama: boolean, -- cabine panoramique (Confort 4)
}

-- Champ sauvegardé `upgrades` (propriétaire prévu : UpgradeService, B2) : clé d'objet -> ligne -> pastilles achetées.
-- Clé d'objet = "o" .. id de l'objet de station (BuildingRecord / LiftRecord) ; DEC-056 : clés partagées des paliers
-- visuels (identifiant d'une cible Look de portée Genre, ligne "Look"). Démolir l'objet retire sa clé et
-- rembourse le prix payé (pastilles comprises : elles s'ajoutent à `paid` de l'objet, règle « état avant argent »
-- de StationLedger). Le niveau du bâtiment reste `level` de l'objet (inchangé).
export type UpgradeData = { [string]: { [string]: number } }

-- ===== 4 bis. Paliers visuels achetés objet par objet (DEC-056, docs/design/PALIERS_VISUELS.md) =====
-- Trois versions par objet : 1 = blocs (greybox), 2 = bois et détails, 3 = réaliste. Le passage à la version suivante
-- s'achète sur une PLAQUE D'APPARENCE devant l'objet (voie de plaques « Look », après le carnet d'Émile ; jamais
-- dans le menu). Règles pures : Utilities/LookRules ; prix : Config/EconomyProgression.Looks (game-economy-designer).
-- Sauvegarde : ligne "Look" du champ `upgrades` (pastilles 0..2, version = 1 + pastilles), sous la clé
--   "o<id>" pour un objet (Object : remboursée à la démolition avec `paid`, DEC-055) ;
--   l'identifiant de la cible pour une installation fixe (Fixture : "Counter", "WelcomeSign"), un genre de décor
--   (Genre : "Bench", tous les bancs, ceux d'aujourd'hui et ceux posés ensuite) : jamais remboursée, jamais perdue.
-- DEC-058 : les PNJ (visiteurs, employés) n'ont PAS de versions : réalistes dès le départ (Config/Characters). Les
-- anciennes clés "Visitors" et "StaffTickets"/"StaffRental"/"StaffBar" d'une sauvegarde se chargent sans erreur
-- (RefonteSave), ne sont plus lues, jamais remboursées, et sont retirées en silence à la prochaine purge
-- (UpgradeService, démolition) comme toute clé orpheline.
export type LookScope = "Object" | "Fixture" | "Genre"

-- Cible d'apparence (Config/EconomyProgression.Looks.Targets). `id` : alphanumérique SANS « _ » (il est écrit dans
-- l'identifiant de plaque « Look_<id>_<version>[_<objet>] »), sauvegardé comme clé pour les portées partagées.
export type LookTargetSpec = {
	id: string,
	scope: LookScope,
	kinds: { string }?, -- Object / Genre : genres d'objet couverts (BuildingKind, ou "TBar" / "Chair" pour une remontée)
	steps: { number }, -- prix de la version 2 puis de la version 3 (= version 2 × LookConfig.V3Factor, sauf
	-- LookConfig.V3Exceptions), centimes entiers > 0
}

export type LookConfig = {
	BeautyPerVersion: number, -- points de beauté par version au-dessus de 1, au lieu de l'objet (PNJ : aucun)
	MaxShown: number, -- plaques d'apparence visibles à la fois dans la vallée (les moins chères)
	V3Factor: number, -- prix de la version 3 = prix de la version 2 × V3Factor (un seul nombre, décision du créateur : 10)
	-- Cibles dont la version 3 a un prix POSÉ à part (5e argument de `look`, Config/EconomyProgression) : version 3 >
	-- version 2, sans le facteur. ACCUEIL_10_MIN §12 : guichet (Counter) 10 € puis 250 €.
	V3Exceptions: { [string]: boolean },
	Targets: { LookTargetSpec },
}

-- ===== 5. XP, niveau, points ❄, compétences, règle du record (ARBRE §1, §2) =====

-- Sources d'XP (ARBRE §1.2). Les montants fixes (Client*) sont en XP ; les autres sont une PART du niveau en cours :
-- XP = arrondi au-dessus (part × R(niveau)), minimum 1 (XpRules.PercentXp, calcul entier en points de base).
export type XpSource =
	"ClientStaff" -- client qui paie, servi par un employé : 1 XP
	| "ClientManual" -- client servi par le joueur lui-même : 3 XP
	| "RevenueMilestone" -- palier de recettes cumulées des skieurs (100, 200, 500 €, × 10ᵏ) : 25 %
	| "SmallPad" -- petit plus au sol pendant le Réveil : 2 %, une fois par bouton
	| "Step" -- pastille (sous-amélioration, palier, qualité d'employé) : 5 %, record par type, rang et ligne
	| "Build" -- nouvel objet (bâtiment, remontée, piste, section, embauche) : 15 %, record par type (≤ 3 copies)
	| "BuildingLevel" -- bâtiment qui passe au niveau supérieur : 30 %, record par type, rang et niveau
	| "BeautyPoint" -- point de beauté au-dessus du record du lieu : 1 % par point
	| "Objective" -- objectif du journal : 20 %
	| "Star" -- étoile (meilleur palier) : 50 %
	| "Mission" -- mission de l'histoire : 30 %
	| "Chapter" -- fin de chapitre : 50 % (+1 ❄ en plus, PointsBonus)
	-- Lot G1 (DEC-089, ECONOMIE_BOUTIQUE_V2 §4.1) : quête récupérée. Part VARIABLE selon la cadence et la difficulté
	-- (Config/EconomyShop.Quests.Rewards[...].xpShare : 0,10 à 0,80) : QuestService appelle XpRules.PercentXp ; aucune
	-- entrée dans Xp.Pct (SourceXp("Quest") = 0).
	| "Quest"

-- Records anti-abus (« construire puis démolir ne rapporte rien », ARBRE §1.3). Un compteur ne paie que quand il
-- dépasse son plus haut historique ; démolir ne retire rien, reconstruire ne redonne rien. Clés :
--   copies : genre d'objet -> plus grand nombre de copies posées à la fois (plafonné à Xp.MaxCopiesPerType = 3) ;
--   steps  : "<genre>#<rang>/<ligne>" -> pastilles (rang = position de l'objet parmi ceux de son genre, triés par id,
--            1..3 ; au-delà de 3 : aucune XP) ; postes d'employé : "Crew#<poste>/<qualité>" ;
--   levels : "<genre>#<rang>" -> plus haut niveau atteint ;
--   beauty : lieu ("Base" | "Rental" | "Cafe") -> meilleure beauté 0..100 ;
--   revenue : rang du dernier palier de recettes atteint (0 = aucun ; 1 = 100 €, 2 = 200 €, 3 = 500 €, 4 = 1 000 €…).
-- Objectifs, étoiles, missions, chapitres et petits plus ne paient qu'une fois par leur propre ensemble sauvegardé
-- (objectivesCompleted, stars, story, onboarding.pads) : pas de record supplémentaire.
export type XpRecords = {
	copies: { [string]: number },
	steps: { [string]: number },
	levels: { [string]: number },
	beauty: { [string]: number },
	revenue: number,
}

-- Identifiants : branches et compétences (sauvegardés).
export type SkillBranch = "ACC" | "REM" | "SER" | "PIS" | "EQU" | "EVE" | "REP" | "VIL"
-- Compétence : "<branche>_<01..14>" (chaîne) ou "<branche>_SA" / "<branche>_SB" (signatures). Ex. "ACC_03".
export type SkillId = string
-- Partie de la branche : étage I (1-6), II (7-11), III (12-14), signature A (après 6), signature B (après 14).
export type SkillStage = "I" | "II" | "III" | "SA" | "SB"

-- Chiffres que l'arbre modifie (ARBRE §2.2), chacun plafonné par Config Tree.Caps. AUCUN chiffre « argent gagné »,
-- « XP gagnée » ou « multiplicateur de la Fête » n'existe (vérifié par test).
export type SkillStat =
	"Arrivals" -- +x % d'arrivées (plafond 0,30)
	| "StaffSpeed" -- vitesse d'encaissement des employés (plafond 0,35 ; `scope` "Tickets" = guichet seulement)
	| "CounterPatience" -- patience au guichet, s (plafond 40 ; EQU : « à tous les postes »)
	| "LiftCapacity" -- capacité des remontées (plafond 0,25)
	| "LiftPatience" -- patience dans les files des remontées, s (plafond 40)
	| "LiftUpgradeDiscount" -- remise sur les pastilles des remontées (plafond 0,15)
	| "ServiceUpgradeDiscount" -- remise sur les pastilles buvette, location, petits endroits (plafond 0,15)
	| "StaffUpgradeDiscount" -- remise sur les qualités d'employés (plafond 0,15)
	| "HireDiscount" -- remise sur l'embauche (plafond 0,10)
	| "BarShare" -- part des clients de la buvette, points (plafond 12)
	| "SmallShare" -- part des petits endroits, points (plafond 12)
	| "RentalPackShare" -- part du pack de location, points (plafond 12)
	| "BarPrice" -- prix de la buvette (plafond 0,10)
	| "RentalPrice" -- prix de la location (plafond 0,10)
	| "SmallPrice" -- prix des petits endroits (plafond 0,10)
	| "SnowWear" -- réduction de l'usure de la neige (plafond 0,30)
	| "GroomerSpeed" -- vitesse de la dameuse (plafond 0,25)
	| "SlopeNote" -- note des pistes, points (plafond 5)
	| "Satisfaction" -- satisfaction générale, points (plafond 6)
	| "PartySatisfaction" -- satisfaction pendant une Fête, points (plafond 2, temporaire)
	| "PartyCounterPatience" -- patience au guichet pendant une Fête, s (DANS le plafond CounterPatience)
	| "ReputationSpeed" -- vitesse de montée de la réputation (plafond 0,20)
	| "Beauty" -- beauté (plafond 0,10)
	| "PartyDuration" -- durée d'une Fête, s (plafond 60)
	| "SpeedDuration" -- durée du boost Vitesse, s (plafond 120)
	| "BoostStock" -- stock de boosts en plus (plafond 2)
	| "FreePartiesPerDay" -- Fêtes gratuites par jour réel (plafond 1)
	| "PartyDailyCap" -- plafond quotidien de Fête en plus, s (plafond 600)
	| "VillageArrivals" -- arrivées du village (plafond 0,25)
	| "VillageShopShare" -- part des boutiques du village, points (provisoire, Village)
	| "VillageWalk" -- réduction de la marche village -> pistes (provisoire)
	| "VillageSatisfaction" -- satisfaction au village, points (provisoire)
	| "VillagePartySatisfaction" -- pendant une Fête, au village (provisoire)
	| "VillageBeauty" -- beauté du village (provisoire)
	-- Arbre v2 (DEC-074, lot 1) :
	| "CounterHelper" -- ACC_06 « le saisonnier » : part d'un caissier en plus au guichet (plafond 0,30), avec Léa
	| "LiftRepairSpeed" -- REM_12 : durée des pannes réduite (0,5 = 2 fois plus vite ; plafond 0,50 ; pannes DEC-071)

-- Règles qualitatives des signatures et de quelques compétences (aucun chiffre plafonné, ou hors plafond annoncé).
-- Arbre v2 (DEC-074, ARBRE_COMPETENCES_XP §2.3 et §2.3 bis) : réglages dans Config Tree.SignatureRules ; règles pures
-- Utilities/SignatureRules (levier, cloche) et Utilities/VisitorRules (groupes, files, terrasse, nocturne).
export type SkillRule =
	"WeekendBus" -- ACC_SA : car du week-end, 10 skieurs toutes les 10 min de station ouverte (en plus)
	| "ClubShuttle" -- ACC_03 : la navette du ski-club livre les arrivées de portée "Shuttle" par groupes (minibus)
	| "TrainShuttle" -- ACC_12 : 2e véhicule de la navette (bus jaune), mêmes groupes
	| "EmileBus" -- ACC_SB : cloche du guichet -> car d'Émile, 30 skieurs REGROUPÉS (pris sur les arrivées suivantes)
	| "NeverLeaves" -- ACC_SB (règle en plus d'EmileBus) : un client de la file du guichet ne repart plus sans payer
	| "SharedQueues" -- REM_SA : une file 2 fois plus longue que l'autre envoie ses derniers skieurs vers l'autre
	| "RushHour" -- REM_SB : levier rouge, 60 s à +20 % sur toutes les remontées puis 240 s de repos ; Marcel le tire
	| "DishOfTheDay" -- SER_SA : ardoise visible (le +5 points est un effet BarShare)
	| "TerraceService" -- SER_SB : café 2 clients à la fois ; le serveur vend dans les files des remontées (12/min)
	| "ArtificialSnow" -- PIS_SA : neige jamais sous « Damée » (Economy.Snow.GroomedLabel, 60)
	| "NightSkiing" -- PIS_SB : chaque nuit devient une nocturne, arrivées × 1,20 la nuit seulement
	| "ServeTogether" -- EQU_SA : employé +25 % quand le joueur sert à côté (hors plafond, pendant le service)
	| "Versatility" -- EQU_SB : employé inoccupé 10 s -> aide le poste le plus chargé
	| "PartyShuttle" -- EVE_04 : navette de 4 skieurs au début de chaque Fête
	| "SaturdayParty" -- EVE_SA : +1 Fête gratuite par jour réel (effets FreePartiesPerDay, PartyDailyCap comptés)
	| "PartyEveryThirdObjective" -- EVE_08 : un objectif sur trois donne un boost Vitesse
	| "TorchDescent" -- EVE_13 : spectacle, aucun chiffre
	| "StarParty" -- EVE_14 : chaque nouvelle étoile donne une Fête gratuite
	| "GrandParty" -- EVE_SB : une Fête par jour réel devient « Grande Fête » (6 min, toujours ×2)
	| "ClearBubbles" -- REP_03 : bulles plus explicites, aucun chiffre
	| "GuideNotebook" -- REP_SA : critères du Guide 10 min avant son passage (alpha)
	| "Ambassadors" -- REP_SB : +10 % d'arrivées 10 min après chaque étoile (temporaire, hors plafond permanent)
	| "MountainTrain" -- VIL_SA : train toutes les 6 min (provisoire)

export type SkillEffect = {
	stat: SkillStat,
	amount: number, -- fraction (0,02 = +2 %) ou unité du chiffre (s, points)
	-- Restriction d'application ; ne change pas le plafond. "Tickets" : guichet seulement ; "AllPosts" : patience à
	-- tous les postes ; "Shuttle" (v2) : arrivées LIVRÉES PAR GROUPES par la navette (SkillTreeRules.ArrivalsSplit).
	scope: string?,
}

export type SkillNodeSpec = {
	id: SkillId,
	branch: SkillBranch,
	stage: SkillStage,
	index: number, -- 1..14 dans la chaîne ; SA = 6,5 ; SB = 14,5 (ordre d'affichage)
	effects: { SkillEffect },
	rule: SkillRule?,
	-- v2 (DEC-074) : règles EN PLUS de `rule` (ACC_SB : EmileBus + NeverLeaves) ; SkillTreeRules.HasRule les lit.
	rules: { SkillRule }?,
	-- v2 : palier ◆ (maillons 3, 6, 9, 12) : bannière « Palier ! » et vue de 2 s sur l'endroit (interface). Les
	-- signatures (SA, SB) sont toujours des moments forts (stage), sans ce drapeau.
	milestone: boolean?,
}

-- ===== 5 bis. Signatures B du lot 1 (arbre v2, DEC-074 / DEC-080 ; ARBRE §2.3 bis) =====
-- Véhicule d'un groupe d'arrivées (ProgressEvent "Group".vehicle ; objet visible : Config/SkillVisuals).
export type GroupVehicle = "ClubShuttle" | "TrainShuttle" | "WeekendBus" | "EmileBus"

-- Geste d'une signature (Remote SignatureUse) : "Bell" = cloche du guichet (ACC_SB, car d'Émile) ;
-- "Lever" = levier rouge de l'Heure de pointe (REM_SB).
export type SignatureUseKind = "Bell" | "Lever"

-- Réglages (Config/EconomyProgression.Tree.SignatureRules ; valeurs : game-economy-designer, ARBRE §3.7).
export type SignatureRulesConfig = {
	Shuttle: { MinGroup: number, IntervalSeconds: number }, -- navettes : groupe de 3 au moins, 1 passage / 120 s au plus
	WeekendBus: { Skiers: number, IntervalSeconds: number }, -- ACC_SA : 10 skieurs / 600 s de station ouverte
	EmileBus: { Skiers: number, CooldownSeconds: number, DelaySeconds: number }, -- 30 skieurs, recharge 480 s, 15 s
	RushHour: {
		Bonus: number, -- +0,20 de capacité sur toutes les remontées (temporaire, hors plafond permanent)
		DurationSeconds: number, -- 60 (levier tiré par le joueur)
		RestSeconds: number, -- 240 de repos après la fin
		AutoQueue: number, -- Marcel tire le levier si une file DÉPASSE 12 skieurs…
		AutoAfterSeconds: number, -- … depuis 30 s
		AutoDurationSeconds: number, -- 40 (Marcel : l'action directe vaut mieux)
	},
	TerraceService: {
		ServeAtOnce: number, -- 2 clients à la fois au café
		QueueWaitSeconds: number, -- un skieur qui attend plus de 20 s commande au serveur (une fois par visite)
		QueueSalesPerMinute: number, -- 12 ventes par minute au plus dans les files
		BaseSharePoints: number, -- part de base de la buvette (comptoir 40 + poêle 5 = 45) ; chance dans une file = base + pastilles Cafe/Terrace + arbre BarShare, bornée à 100 (VisitorRules.TerraceSharePoints)
	},
	NightSkiing: { NightArrivals: number }, -- +0,20 d'arrivées pendant la nuit
}

-- Heure de pointe (levier) : état en MÉMOIRE de session (jamais sauvegardé, comme le Coup de feu).
-- endsAt : fin de l'Heure de pointe en cours (os.time, 0 = jamais) ; readyAt : premier instant où le levier se retire.
export type LeverState = { endsAt: number, readyAt: number, by: "Player" | "Marcel" | "" }

-- Cloche du car d'Émile : état en mémoire de session. readyAt : fin de la recharge ; arrivesAt : arrivée du car en
-- route (0 = aucun car en route).
export type BellState = { readyAt: number, arrivesAt: number }

-- Refus d'un achat de compétence (SkillTreeRules.CanUnlock ; renvoyé dans ActionResult.error par le service).
export type SkillRefusal =
	"Unknown" -- identifiant absent de la Config
	| "Owned" -- déjà acquise
	| "TreeClosed" -- niveau < Tree.OpenLevel (DEC-046 : arbre ouvert au niveau 3, pendant le Réveil aussi)
	| "BranchClosed" -- niveau < ouverture de la branche (Village : tant que le village n'existe pas)
	| "Previous" -- maillon précédent de la chaîne non acquis (SA : maillon 6 ; SB : maillon 14)
	| "Level" -- niveau d'étage (II : 10, III : 30) ou de signature non atteint
	| "Points" -- pas assez de ❄

-- Champ sauvegardé `progress` (propriétaire prévu : ProgressService, B2).
-- Points ❄ disponibles = XpRules.PointsEarned(level) + pointsBonus − coût des compétences − maîtrises
-- (DÉRIVÉS, jamais stockés : aucune désynchronisation possible ; un total négatif sur disque = réattribution forcée).
export type ProgressData = {
	level: number, -- 1.. (pas de maximum ; borné par Limits en B2)
	xp: number, -- XP dans le niveau en cours, 0 .. R(level) − 1
	xpTotal: number, -- XP cumulée (statistique, entonnoir)
	pointsBonus: number, -- ❄ hors niveaux (fins de chapitre, +1 chacune)
	skills: { [SkillId]: number }, -- compétences acquises : id -> os.time()
	mastery: { [string]: number }, -- SkillBranch -> maîtrises achetées (cosmétique, jamais rendues)
	records: XpRecords,
	-- DEC-136 point 3 (SEC-06) : os.time() SERVEUR de la dernière réattribution demandée par le joueur (clé disque `ra`,
	-- écrite seulement si > 0). nil / 0 = jamais : la 1re est gratuite et permise tout de suite, puis une toutes les
	-- Tree.RespecCooldownSeconds (20 h réelles, SkillTreeRules.RespecWait). La réattribution forcée d'une sauvegarde
	-- corrompue ne la pose pas. Une date dans le futur est ramenée à maintenant au chargement (RESP-1,
	-- SkillTreeRules.RespecAtOnLoad). Champ FACULTATIF ajouté sans changer de schéma (comme onboarding.funnel / moments) : un
	-- profil d'avant le lit comme « jamais » ; un serveur plus ancien l'ignore et le perd à sa sauvegarde (le joueur
	-- regagne alors une réattribution immédiate : sans argent ni XP, risque accepté, voir TechnicalArchitecture).
	respecAt: number?,
}

-- Résultat d'un gain d'XP (XpRules.AddXp) : le serveur pose les attributs et envoie ProgressEvent "LevelUp".
export type XpGain = {
	level: number,
	xp: number,
	xpTotal: number,
	levelsGained: number,
	pointsGained: number,
}

-- ===== 6. Boosts gratuits (D11 : aucun Robux ; ARBRE §3.2) =====

-- "Party" : Fête de la station, les skieurs dépensent ×2 (forfait, location, buvette, petits endroits ; jamais ×3,
-- rien si la station est fermée ou si personne n'encaisse ; l'XP n'est PAS doublée).
-- "Speed" : l'avatar se déplace ×2 (DEC-061 ; 40 au lieu de 20) ; aucun effet d'argent.
export type BoostKind = "Party" | "Speed"

export type BoostConfig = {
	Multiplier: number, -- Party 2 ; Speed 2 (DEC-061)
	DurationSeconds: number, -- Party 180 ; Speed 300 (+ arbre, plafonné)
	MaxRemainingSeconds: number, -- reste au plus : Party 540 ; Speed 900 (reprendre un boost actif prolonge)
	DailyCapSeconds: number?, -- Party : 1 800 s de Fête active par jour réel (+ arbre) ; Speed : nil
	StockMax: number, -- 5 (+ arbre)
}

-- Champ sauvegardé `boosts` (propriétaire prévu : BoostService, B2). Jour réel = jour UTC du serveur
-- (math.floor(os.time() / 86400)) : à confirmer (fuseau du joueur inconnu du serveur).
export type BoostData = {
	stock: { [string]: number }, -- BoostKind -> boosts gratuits en réserve
	partyEndsAt: number, -- os.time() de fin de la Fête en cours, 0 = aucune
	speedEndsAt: number, -- idem Vitesse
	partyDay: number, -- jour réel du compteur ci-dessous
	partyUsedToday: number, -- secondes de Fête activées ce jour réel
	freePartyDay: number, -- dernier jour réel où la Fête gratuite de EVE_SA a été donnée
}

-- ===== 7. Cadeau du jour sur 7 jours (ARBRE §3.1, REFONTE §4) =====

-- Contenu d'un jour (Config/EconomyProgression.Daily.Days). money : minutes du revenu de référence (RR) avec un
-- plancher, arrondi à 0,50 € en dessous ; party / speed : boost ajouté au stock ; decor : décoration offerte.
-- DEC-147 : cosmétiques « Héritage de Steve » possédés, dans le champ `daily` (seul écrivain : DailyGiftService).
-- owned : identifiants possédés (Config/SteveLegacy.Items ; disque : bits `lo`) ; worn : objet -> choix du joueur
-- (identifiant possédé de cet objet, ou "Off" = rien) ; objet absent = le plus haut skin possédé (disque : `lw`).
export type LegacyData = {
	owned: { [string]: boolean },
	worn: { [string]: string },
}

export type DailyDaySpec = {
	day: number, -- 1..7
	moneyMinutes: number?, -- minutes de RR
	moneyMinCents: number?, -- plancher (centimes)
	partySeconds: number?, -- Fête offerte (durée)
	-- Lead, 2026-12-10 (CALENDRIER_CADEAUX §11.2, option A, la plus simple) : true = la Fête démarre À L'OUVERTURE pendant
	-- EXACTEMENT partySeconds (hors réserve, sans bonus de l'arbre ; prolonge une Fête en cours dans la limite de
	-- MaxRemainingSeconds et du plafond quotidien). Absent ou false (option B) : 1 Fête ajoutée à la réserve, de durée
	-- Boosts.Party.DurationSeconds + arbre (partySeconds sert alors à l'affichage).
	partyAtOpen: boolean?,
	speedSeconds: number?, -- Vitesse offerte (durée)
	decor: ("Common" | "Rare")?, -- décoration de la liste du calendrier (commune) ou rare (exclusive)
	-- DEC-147 (CALENDRIER_SEMAINES v3.0) : cosmétiques « Héritage de Steve » du cadeau (identifiants de
	-- Config/SteveLegacy.Items ; rareté lue là-bas). Donnés à TOUS (DEC-148 : cadeaux gratuits, aucune piste payante),
	-- une seule fois (bits du champ daily, Utilities/LegacyRules.Grant), dans la même écriture que l'état du cadeau.
	-- Remplace le champ prévu `cosmetic` (U1, jamais branché).
	cosmetics: { string }?,
	-- DEC-146 (CALENDRIER_SEMAINES v2.0, variante A, 2026-12-11) : éléments en plus d'un même cadeau.
	-- chests : coffres GAGNÉS rangés dans la réserve (ChestService.GrantEarned), un par entrée, genres "Pine" | "Alpine" |
	-- "Summit" | "Glow" (les coffres de glace restent à EconomyShop.FirstGiftIce / IceKeyMilestones) ; mêmes chances et
	-- mêmes bonus qu'un coffre gagné ailleurs (ouverts plus tard par le chemin habituel).
	chests: { string }?,
	-- earnedBoost : multiplicateur d'un boost GAGNÉ (courbe B, EconomyRenown.Boosts.Earned : ×3 = 15 min) rangé dans la
	-- réserve des boosts gagnés (BoostService.GrantEarned) ; jamais au-dessus de Boosts.MaxMultiplier (×5).
	earnedBoost: number?,
	-- cocoa : chocolats de chance (PotionLuckCocoa) rangés dans le sac (charges, ItemsV7Service.AddCharges), jamais bus
	-- d'office ; au plus EconomyShop.Surprises.CocoaMaxCups (2) par cadeau ; jamais vendus.
	cocoa: number?,
	-- DEC-155 point 2 : objets de la collection OFFERTS (Config/Catalog.GiftIds : le lagopède du 1er cadeau), possédés
	-- tout de suite (ChestService.GrantGiftItem), jamais tirés en coffre ; rattrapés au chargement s'ils manquent.
	items: { string }?,
}

-- Champ sauvegardé `daily` (propriétaire prévu : DailyGiftService, B2). Jour manqué : rien n'est perdu, on reprend
-- au jour suivant du cycle (`nextDay`) ; `streak` = jours récupérés au total, ne baisse jamais.
-- DEC-146 (2026-12-11) : le NUMÉRO du prochain cadeau est `streak + 1` (DailyRules.GiftNumber) ; il choisit le contenu
-- (Daily.FirstWeek, Daily.SecondWeek, puis Daily.Days qui boucle). `nextDay` et `cycle` en sont DÉDUITS
-- (DailyRules.Migrate : nextDay = streak % 7 + 1, cycle = streak // 7) ; aucune nouvelle clé de sauvegarde.
export type DailyData = {
	nextDay: number, -- 1..7 : prochain jour à ouvrir (affichage ; déduit de streak depuis DEC-146)
	cycle: number, -- cycles de 7 jours terminés (choix des décors du cycle suivant)
	streak: number, -- jours récupérés au total (« Série : 12 jours »)
	lastAt: number, -- os.time() de la dernière récupération ; 0 = jamais (le tout 1er jour 1 vaut FirstEverDay1)
	refCentsPerMin: number, -- revenu de référence : centimes payés par les skieurs par minute de station ouverte,
	-- moyenne des RefWindowSeconds dernières secondes de la dernière session, hors Fête (posé au départ)
	decorsOwed: { string }, -- décorations offertes pas encore posées (genres de bâtiment ; pose gratuite, remboursée 0 €)
	-- DEC-147 : cosmétiques « Héritage de Steve » (absent = aucun ; profils d'avant : clé absente sur le disque).
	legacy: LegacyData?,
}

-- Ce que le serveur a donné à l'ouverture (ActionResult.gift : affichage de la carte qui s'ouvre).
export type DailyGiftResult = {
	day: number,
	cents: number, -- 0 si aucun argent
	party: number, -- Fête réellement offerte (0 ou 1) : ajoutée au stock (activée si pleine : partyActivated), ou lancée si partyNow
	-- Jour à Fête lancée à l'ouverture (DailyDaySpec.partyAtOpen) : durée RÉELLEMENT lancée (s), bornée par le reste
	-- maximal et le plafond du jour (relecture QA S3-1, 2026-12-10). Absent : Fête dans la réserve (ou perdue si party = 0).
	partyNow: number?,
	-- Relecture QA S3-1 : jour à Fête lancée à l'ouverture seulement : secondes données tout de suite (0 = rien lancé :
	-- Fête mise dans la réserve, ou perdue si `party` = 0). Absent : jour sans Fête lancée à l'ouverture.
	partyStarted: number?,
	-- Créateur, 2026-12-11 (CALENDRIER_CADEAUX §11.2 option C, DailyRules.PartyWaitsForNotebook) : TOUT 1er cadeau ouvert
	-- avant le carnet de Steve : la Fête (secondes) démarrera à l'achat du carnet (ProgressEvent "NotebookParty").
	-- Alors party = 0 et partyNow / partyStarted absents (rien lancé ni rangé maintenant). Absent : cas habituel.
	partyAtNotebook: number?,
	-- Vitesse réellement DONNÉE (QA 2, S3-12) : rangée dans la réserve, ou activée tout de suite si la réserve était
	-- pleine (alors speedActivated) ; 0 = réserve pleine ET activation refusée (rien donné).
	speed: number,
	-- QA 2, S3-12 : parmi `speed` / `party` (Fête de la réserve, pas celle lancée à l'ouverture), boosts ACTIVÉS tout de
	-- suite parce que la réserve était pleine : le boost tourne déjà (« Utiliser » inutile). Absent : rien activé.
	speedActivated: number?,
	partyActivated: number?,
	decor: string?, -- genre de décoration offert
	-- DEC-119 / DEC-120 : coffre de glace donné ET déjà ouvert par ce cadeau (plancher "Epic" | "Legendary" ; résultat par
	-- ChestResult, `ice`). Absent : aucun coffre de glace (ou coffres éteints pour ce joueur).
	ice: string?,
	-- DEC-146 : numéro du cadeau ouvert (1 = tout 1er cadeau du profil ; = streak après l'ouverture).
	giftNumber: number?,
	-- DEC-146 : coffres du cadeau. Avant la remise : ceux à donner ; dans la réponse : ceux RÉELLEMENT rangés dans la
	-- réserve (absent : aucun). Coffres éteints pour le joueur : absent.
	chests: { string }?,
	-- DEC-146 : boost gagné du cadeau (multiplicateur) et sa durée (s). Dans la réponse : présent seulement s'il a été
	-- rangé dans la réserve des boosts gagnés ; `earnedBoostMissed` = multiplicateur PAS rangé (profil sans courbe B,
	-- réserve pleine), pour que le client le dise.
	earnedBoost: number?,
	earnedBoostSeconds: number?,
	earnedBoostMissed: number?,
	-- DEC-146 : chocolats de chance du cadeau (dans la réponse : réellement rangés dans le sac).
	cocoa: number?,
	-- DEC-147 : cosmétiques « Héritage de Steve » DONNÉS par ce cadeau (identifiants, déjà écrits avec l'état du
	-- cadeau) ; absent : aucun.
	cosmetics: { string }?,
	-- DEC-155 : objets de la collection OFFERTS par ce cadeau (dans la réponse : réellement possédés) ; absent : aucun.
	items: { string }?,
}

-- ===== 8. Tous les champs sauvegardés de la refonte (schéma v9, B2) =====
export type RefonteFields = {
	onboarding: OnboardingData,
	crew: CrewData,
	upgrades: UpgradeData,
	progress: ProgressData,
	boosts: BoostData,
	daily: DailyData,
}

-- ===== 9. Messages serveur -> client (Remote ProgressEvent, affichage seulement) =====
-- Événements que le client ne peut pas déduire d'un attribut ou d'un ActionResult. Jamais une autorité.
export type ProgressEventKind =
	"LevelUp" -- level, points : « Niveau 13 ! +1 ❄ » (son LevelUp)
	| "Xp" -- xp : gains REGROUPÉS, au plus 1 message par seconde (« +14 XP »)
	| "Arrivals" -- perMinute : « Nouveau : 11 skieurs/min » après un achat qui change un débit
	| "Group" -- count, vehicle : « +6 skieurs ! » (navettes, car du week-end, car d'Émile, navette de Fête)
	| "Left" -- post : un client est reparti sans payer (« Trop d'attente ! ») ; au plus 1 par 5 s
	| "Coin" -- post, cents, count : argent encaissé par les employés, REGROUPÉ (au plus 1 message par seconde de jeu)
	| "BoostEnded" -- boost : fin d'un boost (toast + son BoostOff)
	| "Milestone" -- cents : palier de recettes atteint
	| "PadsChanged" -- nouveaux boutons visibles (pop + carillon) ; le détail est dans les attributs
	| "FreeBuildUnlocked" -- carnet d'Émile : construction libre
	-- Créateur, 2026-12-11 (DailyGiftService.OnNotebookBought) : Fête du 1er cadeau lancée à l'achat du carnet ; boost =
	-- "Party", count = secondes réellement lancées ; 0 = rien lancé (limites) : points = 1 si la Fête est allée dans la
	-- réserve, 0 si elle est perdue (réserve pleine et plafond du jour). Envoyé AVANT « FreeBuildUnlocked ». Le compte à rebours vient des attributs de la Fête.
	| "NotebookParty"
	| "SmallSales" -- sales : achats aux petits endroits de la seconde (genre -> centimes) : « +2,00 € » au-dessus (B6)
	-- Grand chalet (SummitService, DEC-059) : affichage seulement ; l'état durable est l'attribut SummitState.
	| "SummitDiscovered" -- site du sommet découvert : message d'une ligne (4 s) et plaques des fondations
	| "SummitHint" -- réplique de Marcel (une fois par session, 20 min après l'ouverture du sentier)
	| "SummitBlock" -- count, block : bloc posé (count = blocs possédés ; block = identifiant), journal « n / 11 » ;
	-- le bloc qui achève le chalet déclenche la cinématique « SummitComplete » chez le client (SummitController)
	| "SummitVip" -- cents : un hôte de la suite VIP a payé (déjà dans le solde)
	-- Village de montagne (VillageService, DEC-062) : affichage seulement ; l'état durable est l'attribut VillageState.
	| "VillageOpened" -- 1 000e client (une fois par profil) : cinématique d'ouverture et 1res plaques (lot 2 : client)
	| "VillagePlate" -- count, plate : plaque posée (count = plaques possédées ; plate = identifiant), « n / 25 »
	| "VillageLot" -- DEC-068 : lotissement acheté (count = lotissements possédés 1..6, plate = "Lot<n>") ; ne déclenche PAS « Le village renaît »
	-- DEC-085 (spec §8.2, point 5) : Lina apprend l'enchaînement des pistes au joueur (mission 7.1 réussie sans la
	-- pastille Confort 2). `key` = clé de texte de la réplique (PROVISOIRE, texte : narrative-designer). Une fois.
	| "GroomerLesson"
	-- DEC-087 (Types/Beauty, Types/VillageLevels ; affichage seulement, l'état durable est dans les attributs) :
	| "BeautyTier" -- place, count = nouveau palier 1..4, points = clients en plus sur 100 : bannière « Buvette Superbe ! »
	| "VillageLevel" -- plate = identifiant (EconomyVillage.Levels), count = plaques de niveau 1..12, level = niveau fini ou nil
	-- Lot G1 (DEC-089 ; contrats : envoyés par les services des lots G3 à G7 seulement quand leur drapeau s'allume) :
	| "QuestDone" -- quest = identifiant, count = 1..6 (indice) : « Quête finie : … » (bulle de Léa ou Marcel, son)
	| "QuestsDrawn" -- nouvelles quêtes tirées (jour ou semaine) : le détail est dans l'attribut Quests
	| "LegendArrived" -- legend = "V01".."V15" : « {Nom} est arrivé·e dans ta station ! » (étoile dorée)
	| "LegendLeft" -- legend, count = 1 si la demande est exaucée (tampon doré), 0 sinon (« une autre fois »)
	| "RaceStarted" -- track : départ détecté par le serveur au portique (chrono : attribut RaceStartedAt)
	| "RaceGate" -- track, count = portes passées, points = portes manquées jusqu'ici
	-- Modèles de station (DEC-098, StationModelService ; contrat docs/ui/CONSTRUIRE_MODELES.md §6.3) :
	| "QuarterOpened" -- tier = palier 6..10 : quartier de maisons ouvert (le % est lu dans la Config)
	| "ModelUnlocked" -- id = StationModelSpec.id : « Nouveau plan d'Émile » (une fois par profil, champ `mu`)
	-- DEC-109, « L'héritage d'Émile » (Services/HeritageCinematic ; affichage seulement, le téléski est DÉJÀ réparé et
	-- sauvegardé, le drapeau « déjà vue » aussi, avant l'envoi) :
	| "HeritagePrepare" -- étape 2 de la grande réparation : précharger musique, gestes et décor (aucune image)
	| "HeritageCinematic" -- jouer la cinématique (heritage = options de débogage en Studio seulement)
	-- U1 (DEC-110 technique 1) : dernier boulon serré, téléski restauré et sauvegardé ; count = lanternes de la ligne à
	-- allumer une à une (Utilities/HeritageBoltRules.LampTimes) avant l'ordre « HeritageCinematic ».
	| "HeritageRepaired"
	| "HeritageProbe" -- Studio seulement : mesure de l'enveloppe des 2 morceaux (calage musical)
	| "HandsOnOpening" -- Studio seulement (MET_Debug « HandsOnOpening ») : rejouer l'ouverture du nouveau début
	-- DEC-163 (audit des débuts, 2026-12-12) : cents = argent crédité entre l'ordre de « L'héritage » et l'accusé de fin
	-- (déjà dans le solde ; Utilities/SceneEarningsRules) : « +X € pendant la scène ». Jamais envoyé pour 0.
	| "SceneEarnings"
	-- U1 (Services/EarlyMomentService ; affichage seulement, l'état durable est déjà écrit avant l'envoi) :
	| "MarcelChest" -- DEC-111 n° 8, DEC-130 §2 : Marcel offre le coffre de bienvenue (glace, déjà ouvert : ChestResult) ; count = 1
	| "ShuttleWow" -- DEC-110 n° 6 : la grande navette débarque `count` clients d'un coup (rafale de caisse côté client)

export type ProgressEvent = {
	kind: ProgressEventKind,
	level: number?,
	points: number?,
	xp: number?,
	perMinute: number?, -- skieurs/min (arrivées calculées par le serveur, au dixième)
	count: number?,
	post: StaffPost?,
	boost: BoostKind?,
	cents: number?,
	sales: { [string]: number }?, -- "SmallSales" : genre de petit endroit -> centimes encaissés (déjà dans le solde)
	block: string?, -- "SummitBlock" : identifiant du bloc posé (Config/EconomySummit)
	plate: string?, -- "VillagePlate" : identifiant de la plaque posée (Config/EconomyVillage)
	vehicle: GroupVehicle?, -- "Group" (v2) : véhicule qui amène le groupe (toast « Un car arrive ! », objet visible)
	key: string?, -- "GroomerLesson" : clé de texte de la réplique (UI/Strings, ui-ux)
	place: string?, -- "BeautyTier" (DEC-087) : lieu ("Base", "Rental", "Cafe", "Village")
	quest: string?, -- "QuestDone" (lot G1) : identifiant de quête (Config/Quests)
	legend: string?, -- "LegendArrived" / "LegendLeft" (lot G1) : identifiant du visiteur (Config/Legends)
	track: string?, -- "RaceStarted" / "RaceGate" (lot G1) : identifiant de la piste (Config/Races)
	tier: number?, -- "QuarterOpened" : palier 6..10
	id: string?, -- "ModelUnlocked" : identifiant du modèle (Config/StationModels)
	-- "HeritageCinematic" (DEC-109) : options de débogage (MET_Debug, Studio) ; ignorées par le client hors Studio.
	heritage: HeritageOptions?,
}

-- Options du lancement de « L'héritage d'Émile » (validées par Utilities/HeritageCinematicRules.ParseOptions).
export type HeritageOptions = {
	skipAt: number?, -- plan 1..6 : « passer » au début de ce plan (+0,5 s)
	slowAudio: boolean?, -- simule une musique lente à charger
	aspect: string?, -- "4:3" | "16:9" | "19.5:9" (bandes noires)
	replay: boolean?, -- revoir (journal) : aucun accusé envoyé
	short: boolean?, -- version courte (plans 5 et 6)
	anims: boolean?, -- débogage : animations publiées au lieu des poses tenues (comparaison)
	debug: boolean?, -- lancement de débogage (Studio, MET_Debug) : aucun accusé, réglage « désactivées » ignoré
}

local STAFF_POSTS: { [string]: boolean } = table.freeze({ Tickets = true, Rental = true, Bar = true })
local STAFF_TRAITS: { [string]: boolean } = table.freeze({ Speed = true, Kindness = true, Extra = true })
local BOOST_KINDS: { [string]: boolean } = table.freeze({ Party = true, Speed = true })
local SIGNATURE_USE_KINDS: { [string]: boolean } = table.freeze({ Bell = true, Lever = true })
local SKILL_BRANCHES: { [string]: boolean } =
	table.freeze({ ACC = true, REM = true, SER = true, PIS = true, EQU = true, EVE = true, REP = true, VIL = true })
-- Ordre d'affichage des branches (ARBRE §2.1 : ordre d'ouverture).
local BRANCH_ORDER: { SkillBranch } = { "ACC", "REM", "SER", "PIS", "EQU", "EVE", "REP", "VIL" }
table.freeze(BRANCH_ORDER)

return table.freeze({
	StaffPosts = STAFF_POSTS,
	StaffTraits = STAFF_TRAITS,
	BoostKinds = BOOST_KINDS,
	SignatureUseKinds = SIGNATURE_USE_KINDS,
	SkillBranches = SKILL_BRANCHES,
	BranchOrder = BRANCH_ORDER,
})
