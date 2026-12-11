--!strict
-- EconomyProgression (Config) : valeurs de la refonte des 10 premières minutes (XP, niveaux, ❄, arbre de 128 compétences, cadeau du jour, boosts, patience, employés ; boutons au sol et sous-améliorations à remplir). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
--
-- VALEURS CONFIRMÉES par le game-economy-designer le 2026-12-07 (ARBRE_COMPETENCES_XP.md, validé DEC-046 ; DEC-047) :
-- le squelette du Lead (étape B1) est gardé sans changement de chiffre ; ajoutés : `Pads` (43 boutons, étude §4.3 a,
-- ARBRE §3.3), `Upgrades` (ARBRE §3.4), plafonds du Village. Contrôle : py -I -X utf8
-- tools/validation/economy_progression_check.py (relit ce fichier et le compare à skilltree_xp_sim.py et à la
-- timeline v4). Emplacements `spot` : noms proposés, à fixer avec le Lead en B2. Aucun service ne lit ce module avant B2.
--
-- Règles tranchées par l'économie (DEC-047, ARBRE §3.8) :
-- - Jour réel = jour UTC du serveur : math.floor(os.time() / 86400) (Fête : plafond quotidien, EVE_SA, EVE_SB).
--   Le cadeau du jour ne dépend pas du jour réel (20 h après la dernière ouverture).
-- - Rang d'une copie = position de l'objet parmi les objets VIVANTS de son genre dans la station, triés par id croissant
--   (nextId ne décroît jamais : 1 = le plus ancien) ; rang > MaxCopiesPerType : aucune XP de pastille ni de niveau.
--   Démolir décale les rangs : aucune XP n'est créée (records), la perte éventuelle est bornée et acceptée.
-- - Boost offert quand le stock est plein : il n'est jamais perdu en silence ; il est ACTIVÉ tout de suite (prolonge
--   le boost en cours), dans la limite de MaxRemainingSeconds et, pour la Fête, de DailyCapSeconds (+ arbre) ; seule
--   la partie au-delà de ces limites est perdue (toast « Réserve pleine : Fête lancée ! »).
--
-- Conventions (comme Config/Economy) : MONTANTS en CENTIMES ENTIERS, durées en SECONDES, parts en fractions
-- (0,02 = +2 %), points de part ou de note en unités. Table gelée en profondeur. Contrôles : tests/unit/Refonte.spec.

local Refonte = require(script.Parent.Parent.Types.Refonte)
local SteveLegacy = require(script.Parent.SteveLegacy)

type SkillEffect = Refonte.SkillEffect
type SkillNodeSpec = Refonte.SkillNodeSpec
type SkillBranch = Refonte.SkillBranch
type SkillRule = Refonte.SkillRule
type SkillStat = Refonte.SkillStat

export type XpConfig = {
	ClientStaff: number, -- XP par client servi par un employé
	ClientManual: number, -- XP par client servi par le joueur
	Pct: { [string]: number }, -- Refonte.XpSource (sources « % ») -> part du niveau en cours
	RevenueFirstCents: number, -- 1er palier de recettes (100 €)
	RevenueSeries: { number }, -- 1, 2, 5 (× 10ᵏ)
	MaxCopiesPerType: number, -- 3
}

export type LevelConfig = { A: number, B: number, C: number, RoundTo: number } -- R(n) = arrondi à RoundTo de A n^B + C

export type PointsConfig = { PerLevel: number, BonusEvery: number, PerChapter: number }

export type TreeConfig = {
	OpenLevel: number, -- l'arbre s'ouvre au niveau 3 (et après le carnet d'Émile)
	BranchOpenLevel: { [string]: number }, -- SkillBranch -> niveau ; VIL : 0 = avec le village (VillageAvailable)
	VillageAvailable: boolean, -- faux tant que le village n'existe pas (DEC-043)
	StageLevel: { [string]: number }, -- "II" -> 10, "III" -> 30 (étage I : ouverture de la branche)
	SignatureLevel: { [string]: { number } }, -- SkillBranch -> { niveau SA, niveau SB }
	Cost: { Stage: number, Signature: number, Mastery: number },
	RespecFree: boolean,
	-- DEC-136 point 3 (SEC-06) : 1re réattribution gratuite et possible tout de suite, puis une toutes les N secondes
	-- RÉELLES (horloge du serveur, os.time ; SkillTreeRules.RespecWait).
	RespecCooldownSeconds: number,
	Caps: { [string]: number }, -- SkillStat -> plafond (ARBRE §2.2)
	-- v2 (DEC-074, ARBRE §2.3 bis, §3.7) : réglages des signatures B du lot 1, des navettes et du car du week-end.
	SignatureRules: Refonte.SignatureRulesConfig,
	Nodes: { SkillNodeSpec }, -- 128 compétences, ordre : branche (BranchOrder) puis index
}

export type DailyConfig = {
	-- DEC-146 (CALENDRIER_SEMAINES v2.0, variante A) : cadeaux 1 à 7 (une seule fois par profil), 8 à 14 (une seule
	-- fois), puis la semaine générée `Days` (cadeaux 15 à 21, 22 à 28…) qui boucle. Numéro du cadeau = streak + 1.
	FirstWeek: { Refonte.DailyDaySpec },
	SecondWeek: { Refonte.DailyDaySpec },
	Days: { Refonte.DailyDaySpec },
	FirstEverDay1Cents: number, -- le tout 1er jour 1 : cagnotte de Steve (0 depuis DEC-156 : retirée)
	CooldownSeconds: number, -- 20 h après la dernière récupération
	ResetOnMiss: boolean, -- faux : un jour manqué ne fait rien perdre
	RefWindowSeconds: number, -- fenêtre du revenu de référence (5 dernières minutes, hors Fête)
	RoundDownCents: number, -- arrondi à 0,50 € en dessous
	-- Créateur, 2026-12-11 (CARTE_6_HEURES §5.B, CALENDRIER_CADEAUX §11.2 option C) : true = la Fête du TOUT 1er cadeau,
	-- ouvert AVANT le carnet de Steve, démarre à l'achat du carnet (DailyRules.PartyWaitsForNotebook / NotebookParty) ;
	-- ouvert après le carnet : à l'ouverture (partyAtOpen). Les jours 1 suivants (8e cadeau…) : à l'ouverture.
	FirstPartyAtNotebook: boolean?,
}

-- B6 (construction encadrée, CONSTRUCTION_ENCADREE §5.5) : un petit endroit construit sur un emplacement. SOURCE UNIQUE
-- de son prix de construction et de ses effets en jeu (parts et recettes, à appliquer par VisitorRules).
export type SmallSpotSpec = {
	Line: string, -- nom de l'ancienne ligne « Opens » (retirée de Upgrades.SmallSpots, §5.5) : traçabilité de l'étude
	Cost: number, -- centimes : prix de construction (Config/Buildings, BuildAtSpot), 1 seul niveau
	SharePoints: number, -- part de base : % des clients ENCAISSÉS qui achètent ici (avant pastilles Common et arbre)
	PriceCents: number, -- prix d'un achat, centimes (× (1 + SmallPrice de l'arbre), × Fête)
}

-- DEC-068 : « Coup de feu au guichet », depuis le menu d'amélioration du guichet. Multiplicateur appliqué aux achats des
-- skieurs (raison Customer) pendant `DurationSeconds`, puis `CooldownSeconds` d'attente (comptée depuis la FIN du boost)
-- avant de pouvoir le relancer. Gratuit (D11). Ne se cumule pas avec la Fête : le multiplicateur appliqué est
-- max(Fête, Coup de feu) (Utilities/RushRules.SpendMultiplier), donc jamais ×3. État en mémoire de session (BoostService).
export type RushConfig = {
	Multiplier: number, -- 1,5 (au plus Boosts.Party.Multiplier)
	DurationSeconds: number, -- 120
	CooldownSeconds: number, -- 600
}

export type ProgressionConfig = {
	Xp: XpConfig,
	Level: LevelConfig,
	Points: PointsConfig,
	Tree: TreeConfig,
	Daily: DailyConfig,
	Boosts: { [string]: Refonte.BoostConfig }, -- BoostKind -> réglages
	Rush: RushConfig, -- DEC-068 : boost gratuit « Coup de feu au guichet » (hors de Boosts : ni réserve ni sauvegarde)
	Patience: Refonte.PatienceConfig,
	Staff: { [string]: Refonte.StaffPostConfig }, -- StaffPost -> poste
	StaffLevelMax: number, -- niveau affiché maximal d'un employé (14 depuis DEC-064)
	Pads: { Refonte.PadSpec }, -- 43 boutons du Réveil (game-economy-designer)
	FreePads: { [string]: boolean }, -- QA m1 : seules plaques permises à 0 € (assert au chargement)
	DisabledPads: { [string]: boolean }?, -- 2026-12-10 : plaques coupées (jamais montrées ni achetables ; PadRules)
	Upgrades: { [string]: Refonte.UpgradeTargetSpec }, -- UpgradeTargetKind -> lignes (game-economy-designer)
	SmallSpots: { [string]: SmallSpotSpec }, -- B6 : genre (BuildingKind) -> construction et effets
	SmallSpotShareMax: number, -- part maximale d'un petit endroit, points (base + Common + arbre, bornée)
	Looks: Refonte.LookConfig, -- DEC-056 : paliers visuels (ligne « Look », plaques d'apparence ; game-economy-designer)
}

local function e(stat: SkillStat, amount: number, scope: string?): SkillEffect
	return { stat = stat, amount = amount, scope = scope }
end

-- Une entrée de branche : effets chiffrés (plafonnés), règle qualitative éventuelle, palier ◆ (v2), règles en plus.
type Entry = { effects: { SkillEffect }, rule: SkillRule?, milestone: boolean?, rules: { SkillRule }? }
local function k(effects: { SkillEffect }, rule: SkillRule?, milestone: boolean?, rules: { SkillRule }?): Entry
	return { effects = effects, rule = rule, milestone = milestone, rules = rules }
end
local MILESTONE = true -- palier ◆ (maillons 3, 6, 9, 12 des branches v2)

-- Construit les 16 nœuds d'une branche à partir de 16 entrées dans l'ordre : 1..6, SA, 7..14, SB.
local function branch(code: SkillBranch, entries: { Entry }): { SkillNodeSpec }
	assert(#entries == 16, `[Config.EconomyProgression] branche {code} : 16 entrées attendues`)
	local nodes: { SkillNodeSpec } = {}
	local chain = 0
	for position, entry in entries do
		local stage: Refonte.SkillStage
		local index: number
		local id: string
		if position == 7 then
			stage, index, id = "SA", 6.5, `{code}_SA`
		elseif position == 16 then
			stage, index, id = "SB", 14.5, `{code}_SB`
		else
			chain += 1
			stage = if chain <= 6 then "I" elseif chain <= 11 then "II" else "III"
			index, id = chain, string.format("%s_%02d", code, chain)
		end
		table.insert(nodes, {
			id = id,
			branch = code,
			stage = stage,
			index = index,
			effects = entry.effects,
			rule = entry.rule,
			rules = entry.rules,
			milestone = entry.milestone,
		})
	end
	return nodes
end

local NODES: { SkillNodeSpec } = {}
local function add(nodes: { SkillNodeSpec })
	for _, node in nodes do
		table.insert(NODES, node)
	end
end

-- Arbre v2 (DEC-074, DEC-080 ; docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3, lot 1 : Accueil, Remontées, Services,
-- Pistes). Les identifiants (ACC_01…) sont SAUVEGARDÉS : seuls leurs effets changent (même coût en ❄, chaîne dans le
-- même ordre ; un profil v1 garde toutes ses compétences, sans remboursement ni perte : docs/TechnicalArchitecture.md
-- « Arbre v2, lot 1 »). Objet visible de chaque compétence : Config/SkillVisuals (Services/SkillVisualService).

-- Accueil et guichet. Effets « encaissement » : guichet seulement (scope "Tickets"). Arrivées de portée "Shuttle" :
-- livrées par groupes par la navette (VisitorRules, SkillTreeRules.ArrivalsSplit). Totaux : arrivées +20 %, guichet
-- +12 % + le saisonnier, patience +25 s.
add(branch("ACC", {
	k({ e("CounterPatience", 10) }), -- 01 Accueil chaleureux
	k({ e("Arrivals", 0.02) }), -- 02 Affiches au col
	k({ e("Arrivals", 0.06, "Shuttle") }, "ClubShuttle", MILESTONE), -- 03 ◆ Navette du ski-club
	k({ e("StaffSpeed", 0.03, "Tickets") }), -- 04 Monnaie préparée
	k({ e("CounterPatience", 10) }), -- 05 Thé offert dans la file
	k({ e("CounterHelper", 0.30) }, nil, MILESTONE), -- 06 ◆ Le saisonnier (DEC-074 point 3)
	k({}, "WeekendBus"), -- SA Car du week-end (niv. 10)
	k({ e("Arrivals", 0.02) }), -- 07 Panneaux sur la route
	k({ e("StaffSpeed", 0.03, "Tickets") }), -- 08 Forfaits à la journée
	k({ e("Arrivals", 0.04, "Shuttle") }, nil, MILESTONE), -- 09 ◆ Office du tourisme
	k({ e("StaffSpeed", 0.03, "Tickets") }), -- 10 Bornes de forfaits
	k({ e("Arrivals", 0.02) }), -- 11 Accueil en plusieurs langues
	k({ e("Arrivals", 0.04, "Shuttle") }, "TrainShuttle", MILESTONE), -- 12 ◆ Navette de la gare
	k({ e("StaffSpeed", 0.03, "Tickets") }), -- 13 Deuxième file
	k({ e("CounterPatience", 5) }), -- 14 Banc chauffé
	k({}, "EmileBus", nil, { "NeverLeaves" }), -- SB Le car d'Émile (niv. 40) + la file d'Émile
}))

-- Remontées. La capacité vaut pour TOUTES les remontées (téléski et télésiège). Totaux : capacité +12 %, patience en
-- file +30 s, remises −15 %, satisfaction +1, pannes −50 %.
add(branch("REM", {
	k({ e("LiftCapacity", 0.01) }), -- 01 Perches bien réglées
	k({ e("LiftPatience", 10) }), -- 02 Musique au départ
	k({ e("LiftCapacity", 0.03) }, nil, MILESTONE), -- 03 ◆ Pisteur au départ
	k({ e("LiftUpgradeDiscount", 0.03) }), -- 04 Graissage régulier
	k({ e("LiftPatience", 10) }), -- 05 Abri de file
	k({ e("LiftCapacity", 0.03) }, nil, MILESTONE), -- 06 ◆ Moteurs révisés
	k({}, "SharedQueues"), -- SA Files partagées (niv. 14)
	k({ e("LiftCapacity", 0.01) }), -- 07 Câbles contrôlés
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 08 Plans d'Émile
	k({ e("LiftCapacity", 0.02) }, nil, MILESTONE), -- 09 ◆ Commande électronique
	k({ e("Satisfaction", 1) }), -- 10 Sièges rembourrés
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 11 Achats en gros
	k({ e("LiftCapacity", 0.02), e("LiftRepairSpeed", 0.5) }, nil, MILESTONE), -- 12 ◆ Équipe de maintenance
	k({ e("LiftPatience", 10) }), -- 13 Gare chauffée d'Émile
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 14 Pièces d'avance
	k({}, "RushHour"), -- SB Heure de pointe (niv. 50) : levier, +20 % pendant 60 s (temporaire)
}))

-- Restauration et petits endroits. Totaux identiques à la v1 : buvette +11 points, petits endroits +7, pack +3,
-- prix +5 % / +2 % / +3 %, remises −15 %.
add(branch("SER", {
	k({ e("BarShare", 2) }), -- 01 Chocolat bien chaud
	k({ e("RentalPrice", 0.02) }), -- 02 Skis bien fartés
	k({ e("BarShare", 3) }, nil, MILESTONE), -- 03 ◆ Terrasse au soleil
	k({ e("BarPrice", 0.02) }), -- 04 Crêpes au sucre
	k({ e("SmallShare", 2) }), -- 05 Casiers bien rangés
	k({ e("SmallShare", 3) }, nil, MILESTONE), -- 06 ◆ Photo souvenir
	k({ e("BarShare", 5) }, "DishOfTheDay"), -- SA Plat du jour (niv. 14)
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 07 Fournisseurs de la vallée
	k({ e("RentalPackShare", 3) }), -- 08 Pack casque et bâtons
	k({ e("BarPrice", 0.03) }, nil, MILESTONE), -- 09 ◆ Vin chaud maison
	k({ e("BarShare", 1) }), -- 10 Banc chauffant
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 11 Remises fournisseurs
	k({ e("SmallPrice", 0.03) }, nil, MILESTONE), -- 12 ◆ Luge du soir
	k({ e("SmallShare", 2) }), -- 13 Recettes d'Émile
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 14 Achats groupés
	k({}, "TerraceService"), -- SB Service en terrasse (niv. 70)
}))

-- Pistes et neige. Totaux : note des pistes +5, usure −30 %, dameuse +20 %, arrivées +4 %, satisfaction +1. PIS_SB :
-- le repli v1 « +3 % sans cycle jour-nuit » est retiré (le cycle existe) ; la nocturne est une règle (NightSkiing).
add(branch("PIS", {
	k({ e("SlopeNote", 1) }), -- 01 Balisage soigné
	k({ e("SnowWear", 0.05) }), -- 02 Neige tassée
	k({ e("GroomerSpeed", 0.10) }, nil, MILESTONE), -- 03 ◆ Dameuse rodée
	k({ e("Arrivals", 0.02) }), -- 04 Pistes damées
	k({ e("SlopeNote", 1) }), -- 05 Filets et matelas
	k({ e("SnowWear", 0.10) }, nil, MILESTONE), -- 06 ◆ Canons d'appoint
	k({}, "ArtificialSnow"), -- SA Neige de culture (niv. 16)
	k({ e("GroomerSpeed", 0.05) }), -- 07 Dameuse chauffée
	k({ e("SlopeNote", 1) }), -- 08 Pistes élargies
	k({ e("Arrivals", 0.02), e("SlopeNote", 1) }, nil, MILESTONE), -- 09 ◆ Panorama noté
	k({ e("SnowWear", 0.05) }), -- 10 Neige du matin
	k({ e("GroomerSpeed", 0.05) }), -- 11 Dameuse à treuil
	k({ e("SnowWear", 0.10) }, nil, MILESTONE), -- 12 ◆ Canons sur les crêtes
	k({ e("SlopeNote", 1) }), -- 13 Bosses sculptées
	k({ e("Satisfaction", 1) }), -- 14 Pisteur-secouriste
	k({}, "NightSkiing"), -- SB Ski de nuit (niv. 50) : nocturnes, +20 % d'arrivées la nuit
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

-- Village de montagne (PROVISOIRE, verrouillé ; à revoir quand le village sera conçu).
add(branch("VIL", {
	k({ e("VillageArrivals", 0.03) }), -- 01 Chambres chez l'habitant
	k({ e("VillageShopShare", 2) }), -- 02 Boulangerie
	k({ e("VillageWalk", 0.05) }), -- 03 Sentier éclairé
	k({ e("VillageArrivals", 0.03) }), -- 04 Gîte de la vallée
	k({ e("VillageShopShare", 2) }), -- 05 Marché d'hiver
	k({ e("VillageSatisfaction", 1) }), -- 06 Patinoire en bois
	k({}, "MountainTrain"), -- SA Petit train de montagne (niv. 50)
	k({ e("VillageArrivals", 0.04) }), -- 07 Hôtel des cimes
	k({ e("VillageWalk", 0.05) }), -- 08 Navette village-pistes
	k({ e("VillageShopShare", 3) }), -- 09 Restaurants du village
	k({ e("VillageBeauty", 0.05) }), -- 10 Fontaine gelée
	k({ e("VillageArrivals", 0.04) }), -- 11 Gare restaurée
	k({ e("VillageShopShare", 3) }), -- 12 Boutiques de souvenirs
	k({ e("VillagePartySatisfaction", 2) }), -- 13 Rues illuminées
	k({ e("VillageArrivals", 0.05) }), -- 14 Grand hôtel
	k({ e("VillageArrivals", 0.05) }), -- SB Station-village (niv. 130)
}))

-- DEC-056 : prix de la version 3 = prix de la version 2 × LOOK_V3_FACTOR (un seul nombre à changer ; créateur,
-- 2026-12-07 : 10 ×). Cible d'apparence : `v2` en centimes entiers.
local LOOK_V3_FACTOR = 10

-- Exception (ACCUEIL_10_MIN §12, Lead Luau avec l'accord du Studio Director du 2026-12-09) : 5e argument `v3` = prix
-- de la version 3 posé à part ; seulement pour les cibles de LOOK_V3_EXCEPTIONS (contrôlé au chargement).
local LOOK_V3_EXCEPTIONS: { [string]: boolean } = {
	Counter = true, -- guichet : version 2 à 10 € dans l'accueil, version 3 gardée à 250 €
}

local function look(
	id: string,
	scope: Refonte.LookScope,
	v2: number,
	kinds: { string }?,
	v3: number?
): Refonte.LookTargetSpec
	return { id = id, scope = scope, kinds = kinds, steps = { v2, v3 or v2 * LOOK_V3_FACTOR } }
end

-- Cibles d'apparence (PALIERS_VISUELS §3.1), prix de la version 2 en centimes. Liste hors de la table principale :
-- tools/validation/economy_progression_check.py ne lit pas les appels de fonction.
local LOOK_TARGETS: { Refonte.LookTargetSpec } = {
	look("Counter", "Fixture", 2500, nil, 25000), -- guichet de Steve : 25 € (ACCUEIL_10_MIN §14 v1.4 ; 20 € en v1.3, 10 € en v1.2), version 3 : 250 €
	look("WelcomeSign", "Fixture", 2000), -- panneau d'accueil : 20 €
	look("TBar", "Object", 6000, { "TBar" }), -- téléski d'Émile : 60 €
	look("Cafe", "Object", 5000, { "Cafe" }), -- vieille buvette : 50 €
	look("Groomer", "Object", 4000, { "Groomer" }), -- garage de la dameuse : 40 €
	look("PhotoSpot", "Object", 3000, { "PhotoSpot" }), -- 30 €
	look("SkiLockers", "Object", 2000, { "SkiLockers" }), -- 20 €
	look("KidsSledRun", "Object", 4000, { "KidsSledRun" }), -- 40 €
	look("MulledWineStand", "Object", 6000, { "MulledWineStand" }), -- 60 €
	look("Chair", "Object", 15000, { "Chair" }), -- télésiège d'Émile : 150 €
	look("FirSmall", "Genre", 1000, { "Tree", "FirSmall" }), -- chaque genre de décor : 10 €
	look("Bench", "Genre", 1000, { "Bench" }),
	look("Bunting", "Genre", 1000, { "Bunting" }),
	look("Lamp", "Genre", 1000, { "Lamp" }),
	look("SledWood", "Genre", 1000, { "SledWood" }),
	look("FlagPole", "Genre", 1000, { "FlagPole" }),
	look("Deckchair", "Genre", 1000, { "Deckchair", "Parasol" }),
	look("FirLarge", "Genre", 1000, { "FirLarge" }),
	look("FirSnow", "Genre", 1000, { "FirSnow" }),
	look("SkiRack", "Genre", 1000, { "SkiRack" }),
	look("BollardLight", "Genre", 1000, { "BollardLight" }),
	look("Snowman", "Genre", 1000, { "Snowman" }),
	look("Woodpile", "Genre", 1000, { "Woodpile" }),
	look("WelcomeArch", "Genre", 1000, { "WelcomeArch" }),
	-- DEC-058 : plus aucune cible pour les PNJ (anciennes "StaffTickets", "StaffRental", "StaffBar" à 30 € et "Visitors"
	-- à 100 €) : visiteurs et employés sont réalistes dès le départ (Config/Characters), sans plaque d'apparence.
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

local EconomyProgression: ProgressionConfig = {
	-- ARBRE §1.2, §3.7.
	Xp = {
		ClientStaff = 1,
		ClientManual = 3,
		Pct = {
			SmallPad = 0.02,
			Step = 0.05,
			Build = 0.15,
			BuildingLevel = 0.30,
			BeautyPoint = 0.01,
			Objective = 0.20,
			Star = 0.50,
			Mission = 0.30,
			Chapter = 0.50,
			RevenueMilestone = 0.25,
		},
		RevenueFirstCents = 10000,
		RevenueSeries = { 1, 2, 5 },
		MaxCopiesPerType = 3,
	},
	-- ARBRE §1.4 : R(n) = arrondi à 5 de (36 × n^0,8 + 44).
	Level = { A = 36, B = 0.8, C = 44, RoundTo = 5 },
	Points = { PerLevel = 1, BonusEvery = 10, PerChapter = 1 },
	-- ARBRE §2.1, §2.2, §3.7.
	Tree = {
		OpenLevel = 3,
		BranchOpenLevel = { ACC = 3, REM = 5, SER = 7, PIS = 10, EQU = 13, EVE = 16, REP = 20, VIL = 0 },
		VillageAvailable = false,
		StageLevel = { II = 10, III = 30 },
		-- v2 (DEC-074, DEC-080 ; ARBRE §3.7), tout le tableau d'un coup (v1 : 15/60 · 20/70 · 30/90 · 25/80 · 35/100 ·
		-- 40/110 · 45/120). Signatures B : niveaux ronds (2 ❄ ce niveau-là). Village inchangé.
		SignatureLevel = {
			ACC = { 10, 40 },
			REM = { 14, 50 },
			PIS = { 16, 50 },
			SER = { 14, 70 },
			EQU = { 18, 60 },
			EVE = { 22, 60 },
			REP = { 26, 70 },
			VIL = { 50, 130 },
		},
		Cost = { Stage = 1, Signature = 2, Mastery = 1 },
		RespecFree = true,
		RespecCooldownSeconds = 20 * 3600, -- DEC-136 point 3 : 20 h réelles
		Caps = {
			Arrivals = 0.30,
			StaffSpeed = 0.35,
			CounterPatience = 40, -- PartyCounterPatience (EVE_11) compte DANS ce plafond pendant une Fête
			PartyCounterPatience = 40,
			LiftCapacity = 0.25,
			LiftPatience = 40,
			LiftUpgradeDiscount = 0.15,
			ServiceUpgradeDiscount = 0.15,
			StaffUpgradeDiscount = 0.15,
			HireDiscount = 0.10,
			BarShare = 12,
			SmallShare = 12,
			RentalPackShare = 12,
			BarPrice = 0.10,
			RentalPrice = 0.10,
			SmallPrice = 0.10,
			SnowWear = 0.30,
			GroomerSpeed = 0.25,
			SlopeNote = 5,
			Satisfaction = 6,
			PartySatisfaction = 2,
			ReputationSpeed = 0.20,
			Beauty = 0.10,
			PartyDuration = 60,
			SpeedDuration = 120,
			BoostStock = 2,
			FreePartiesPerDay = 1,
			PartyDailyCap = 600,
			VillageArrivals = 0.25,
			-- Village (DEC-047, ARBRE §2.2) : alignés sur les chiffres voisins (parts 12 points, beauté 10 %,
			-- satisfaction de Fête 2) ; branche verrouillée tant que VillageAvailable est faux.
			VillageShopShare = 12,
			VillageWalk = 0.15,
			VillageSatisfaction = 3,
			VillagePartySatisfaction = 2,
			VillageBeauty = 0.10,
			-- v2 (DEC-074, ARBRE §2.2) : chiffres nouveaux du lot 1.
			CounterHelper = 0.30, -- le saisonnier : 0,30 caissier au plus
			LiftRepairSpeed = 0.50, -- pannes réparées 2 fois plus vite au plus (durée × 0,5)
		},
		-- v2 (ARBRE §2.3 bis, §3.7) : signatures B du lot 1, navettes, car du week-end. Hors plafonds permanents, bornés
		-- ici ; aucun ne verse d'argent ni d'XP, la Fête reste ×2 (assertions en fin de fichier).
		SignatureRules = {
			-- 2026-12-10 (créateur : navette un peu plus fréquente) : MinGroup 3 -> 2. Au début, la part « Shuttle » est
			-- petite (~0,5 skieur/min) : c'est MinGroup, pas IntervalSeconds, qui espace les passages (~6 min -> ~4 min).
			-- Mêmes skieurs par heure (l'accumulateur garde le reste) ; plus tard, au-delà d'1 skieur/min, rien ne change.
			Shuttle = { MinGroup = 2, IntervalSeconds = 120 },
			WeekendBus = { Skiers = 10, IntervalSeconds = 600 },
			EmileBus = { Skiers = 30, CooldownSeconds = 480, DelaySeconds = 15 },
			RushHour = {
				Bonus = 0.20,
				DurationSeconds = 60,
				RestSeconds = 240,
				AutoQueue = 12,
				AutoAfterSeconds = 30,
				AutoDurationSeconds = 40,
			},
			-- BaseSharePoints : part de base de la buvette (comptoir 40 + poêle 5) ; la chance de commander dans une file
			-- = 45 + pastilles Terrasse + arbre BarShare, bornée à 100 (ARBRE §2.3 bis, « même chance qu'à la buvette »).
			TerraceService = { ServeAtOnce = 2, QueueWaitSeconds = 20, QueueSalesPerMinute = 12, BaseSharePoints = 45 },
			NightSkiing = { NightArrivals = 0.20 },
		},
		Nodes = NODES,
	},
	-- ARBRE §3.1. Remplace la récompense de retour de DEC-029 point 6 (DEC-047) ; jour manqué : rien n'est perdu.
	-- DEC-147 (créateur, 2026-12-11) : docs/design/CALENDRIER_SEMAINES.md v3.0 (§1, tableau jour par jour ;
	-- tools/validation/economy_calendar_weeks_sim.py, variant_v3, contrôle K1 Config = simulateur), SAUF le chien de
	-- Steve du 14e cadeau : Mythique (pas Divin). Valeurs reprises EXACTEMENT du tableau par le Lead (fichier de
	-- l'économie, à relire par game-economy-designer). Remplace la variante A de DEC-146 (même argent, mêmes boosts et
	-- coffres, rangés pour que chaque jour vaille au moins la veille ; jour 6 : sommet + 2 chocolats au lieu de Fête 3 min
	-- + alpin).
	-- moneyMinutes / moneyMinCents : minutes de recette du revenu de référence, plancher (5 min -> 30 €, 10 min -> 60 €,
	-- 15 min -> 90 €). chests : coffres gagnés rangés dans la réserve. earnedBoost : boost gagné ×3 (15 min, Config
	-- EconomyRenown.Boosts.Earned). cocoa : chocolats de chance (2 au plus). cosmetics : famille « Héritage de Steve »
	-- (Config/SteveLegacy ; rareté lue là-bas), donnés à tous (DEC-148 : cadeaux gratuits, aucune piste payante).
	-- Cadeau 1 (DEC-155, DEC-156, créateur 2026-12-11) : Fête ×2 de 300 s lancée à l'ouverture + LAGOPÈDE OFFERT (il
	-- suit le joueur tout de suite, jamais tiré : Config/Catalog.GiftIds) ; ni coffre en pin ni cagnotte de Steve
	-- (FirstEverDay1Cents = 0). Il s'ouvre « au moment du besoin » (Config/EarlyMoments.FirstGift, DailyGiftService),
	-- donc toujours après le carnet : la Fête ne part plus au carnet (FirstPartyAtNotebook = false). Cadeaux 2 et 3 : coffre de glace Épique+ puis clé de glace, SEULS (EconomyShop.FirstGiftIce) ; leurs
	-- lignes ci-dessous ne valent que coffres éteints pour le joueur (contenu d'avant DEC-146, inchangé). Cadeau 14 : la
	-- clé de glace EN PLUS (EconomyShop.IceKeyMilestones).
	Daily = {
		FirstWeek = {
			-- DEC-110 A : aucune Vitesse au jour 1 (invisible) ; 2026-12-10 soir (CALENDRIER_CADEAUX §11) : Fête ×2 de 300 s
			-- EXACTES lancée à l'ouverture (partyAtOpen, BoostService.StartTimed) au lieu de 3 min de recette.
			{ day = 1, partySeconds = 300, partyAtOpen = true, items = { "PalPtarmigan" } },
			{ day = 2, partySeconds = 180 },
			{ day = 3, moneyMinutes = 5, moneyMinCents = 3000 },
			{
				day = 4,
				chests = { "Pine", "Alpine" },
				cocoa = 2,
				cosmetics = { "SteveSkisRare" },
			},
			{ day = 5, chests = { "Glow", "Pine" }, cosmetics = { "SteveSkisEpic" } },
			{
				day = 6,
				moneyMinutes = 5,
				moneyMinCents = 3000,
				chests = { "Summit" },
				cocoa = 2,
				cosmetics = { "SteveSkisLegendary" },
			},
			{
				day = 7,
				moneyMinutes = 10,
				moneyMinCents = 6000,
				chests = { "Glow", "Summit" },
				cosmetics = { "SteveSkisMythic" },
			},
		},
		SecondWeek = {
			{
				day = 1,
				partySeconds = 300,
				partyAtOpen = true,
				chests = { "Pine" },
				cosmetics = { "SteveEggCabin" },
			},
			{
				day = 2,
				partySeconds = 300,
				partyAtOpen = true,
				chests = { "Pine", "Pine" },
				cocoa = 2,
				cosmetics = { "SteveTrailEpic" },
			},
			{ day = 3, moneyMinutes = 5, moneyMinCents = 3000, chests = { "Glow" } },
			{
				day = 4,
				moneyMinutes = 5,
				moneyMinCents = 3000,
				partySeconds = 180,
				chests = { "Pine" },
				cosmetics = { "SteveTrailLegendary" },
			},
			{ day = 5, moneyMinutes = 10, moneyMinCents = 6000, chests = { "Pine" } },
			{
				day = 6,
				moneyMinutes = 10,
				moneyMinCents = 6000,
				partySeconds = 180,
				chests = { "Pine" },
				cosmetics = { "SteveTrailMythic" },
			},
			{
				day = 7,
				moneyMinutes = 15,
				moneyMinCents = 9000,
				chests = { "Glow" },
				cosmetics = {
					"SteveDogMythic", -- DEC-147 : Mythique
					"SteveSkisDivine",
					"SteveTrailDivine",
				},
			},
		},
		-- Semaine générée (cadeaux 15 à 21, puis 22 à 28…) : boucle à l'identique ; ce qui change, c'est ce qui sort
		-- des coffres. Contenu de A rangé du plus petit au plus grand (les deux boosts ×3 en fin de semaine) ; aucun
		-- cosmétique.
		Days = {
			{ day = 1, partySeconds = 300, partyAtOpen = true, chests = { "Pine" } },
			{ day = 2, moneyMinutes = 5, moneyMinCents = 3000, chests = { "Glow" } },
			{ day = 3, moneyMinutes = 5, moneyMinCents = 3000, partySeconds = 180, chests = { "Pine" } },
			{ day = 4, moneyMinutes = 10, moneyMinCents = 6000, chests = { "Pine" } },
			{ day = 5, moneyMinutes = 10, moneyMinCents = 6000, partySeconds = 180, chests = { "Pine" } },
			{ day = 6, earnedBoost = 3, chests = { "Pine", "Pine" }, cocoa = 2 },
			{ day = 7, earnedBoost = 3, chests = { "Glow" } },
		},
		FirstEverDay1Cents = 0, -- DEC-156 point 3 : cagnotte de Steve (2 000 €, 3 s de recette) retirée du 1er cadeau
		-- DEC-156 point 3 : le ×2 arrive au moment du besoin (DEC-155), plus à l'achat du carnet (option C abandonnée).
		FirstPartyAtNotebook = false,
		CooldownSeconds = 20 * 3600,
		ResetOnMiss = false,
		RefWindowSeconds = 300,
		RoundDownCents = 50,
	},
	-- ARBRE §3.2 : toujours gratuits, aucune version Robux (D11, DEC-041). Jour réel = jour UTC du serveur ; stock plein :
	-- le boost offert est activé tout de suite, dans les limites (en-tête, DEC-047).
	Boosts = {
		Party = {
			Multiplier = 2,
			DurationSeconds = 180,
			MaxRemainingSeconds = 540,
			DailyCapSeconds = 1800,
			StockMax = 5,
		},
		-- DEC-061 : ×1,5 -> ×2 (marche 20 -> 40 ; le sprint n'ajoute rien pendant le boost, Utilities/MovementRules).
		Speed = { Multiplier = 2, DurationSeconds = 300, MaxRemainingSeconds = 900, StockMax = 5 },
	},
	-- DEC-068 (validé le 2026-12-08) : ×1,5 pendant 2 min, puis 10 min d'attente ; gratuit ; non cumulable avec la Fête.
	Rush = { Multiplier = 1.5, DurationSeconds = 120, CooldownSeconds = 600 },
	-- ARBRE §3.6 (DEC-046 point 1).
	Patience = { QueueVisibleMax = 12, AfterHireSeconds = 60, OfferSeconds = 15, GuideToCounterSeconds = 10 },
	-- ARBRE §3.5 (prix arrondis à l'euro).
	Staff = {
		Tickets = {
			HireCost = 3000,
			-- 2026-12-08 (test PS5 : « Léa encaisse beaucoup trop lentement, même améliorée au max ») : 7,5 -> 15 clients/min
			-- et Rapidité +0,15 -> +0,25 par pastille (au maximum : 15 × 3,75 = 56 clients/min par employé, avant équipement).
			BaseRatePerMinute = 15,
			-- DEC-064 : Rapidité 5 -> 11, Amabilité 5 -> 12 (× 1,55 après la 5e pastille, REEQUILIBRAGE annexe A).
			SpeedSteps = { 8000, 11200, 15700, 22000, 30700, 47580, 73750, 114310, 177180, 274630, 425680 },
			KindnessSteps = { 4000, 6000, 9000, 13500, 20300, 31460, 48760, 75580, 117150, 181580, 281450, 436250 },
			ExtraSteps = { 6000, 15000, 24000 },
			SpeedPerStep = 0.25,
			-- Une valeur par pastille Amabilité : +10 s pour les 5 premières (inchangées), +5 s ensuite (DEC-064).
			KindnessPatiencePerStep = { 10, 10, 10, 10, 10, 5, 5, 5, 5, 5, 5, 5 },
			KindnessNotePerStep = 1,
		},
		Rental = {
			HireCost = 6000,
			BaseRatePerMinute = 6,
			OfferPrice = 200,
			OfferAcceptance = 0.5,
			SpeedSteps = { 9000, 12600, 17600, 24700, 34600, 53630, 83130, 128850, 199720, 309570, 479830 },
			KindnessSteps = { 5000, 7500, 11300, 16900, 25300, 39220, 60790, 94220, 146040, 226360, 350860, 543830 },
			ExtraSteps = { 12000, 24000, 40000 },
			SpeedPerStep = 0.15,
			-- +4 points d'acceptation pour les 5 premières pastilles, +3 ensuite (offre acceptée <= 0,5 + 0,20 + 0,21).
			KindnessAcceptPerStep = { 0.04, 0.04, 0.04, 0.04, 0.04, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03 },
			Unlock = "RentalLevel2",
		},
		Bar = {
			HireCost = 4500,
			BaseRatePerMinute = 6,
			OfferPrice = 150,
			OfferAcceptance = 0.5,
			SpeedSteps = { 7000, 9800, 13700, 19200, 26900, 41700, 64640, 100190, 155290, 240700, 373080 },
			KindnessSteps = { 4000, 6000, 9000, 13500, 20300, 31460, 48760, 75580, 117150, 181580, 281450, 436250 },
			ExtraSteps = { 10000, 20000, 35000 },
			SpeedPerStep = 0.15,
			KindnessAcceptPerStep = { 0.04, 0.04, 0.04, 0.04, 0.04, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03 },
			Unlock = "CafeCounter",
		},
	},
	StaffLevelMax = 14, -- DEC-064 : 1 + (11 + 12 + 3) ÷ 2
	-- Boutons au sol du Réveil (étude §4.3 a, ARBRE §3.3) : 33 chantiers (voie Work, dans l'ordre) + 10 petits plus
	-- (voie Small, dans l'ordre) = 43 boutons, carnet compris. Un bouton de chaque voie visible à la fois ; un petit plus
	-- n'apparaît qu'après le chantier de `requires` (moment où il devenait visible dans la simulation v4). Le parcours
	-- conseillé achète les 43 dans l'ordre de la timeline (vérifié : tools/validation/economy_progression_check.py).
	-- Chaque bouton est une pastille d'un objet (ARBRE §3.3) : Step = pastille suivante de Upgrades[target] ligne `line`
	-- (prix identique, vérifié) ; LevelUp = Upgrades[target].levels[1] ; Hire / Renfort = Staff[post].
	-- `target` des Build et Decor = genre d'objet posé (existant : Rental, Cafe = vieille buvette restaurée, TBar, Groomer,
	-- FirSmall, Bench, Lamp, SledWood, FlagPole, Deckchair ; vestiges d'Émile : OldSignGreen, OldSignBlue, OldStation ;
	-- NOUVEAUX à créer en B2 : Slope = piste d'Émile au tracé conseillé, Bunting = fanions, GroomerMachine = dameuse seule
	-- à 50 €, le garage Groomer passant à 50 €). `spot` : noms PROPOSÉS, à fixer avec le Lead (Config/ValleyTemplate, B2).
	-- holdSeconds = 0,5 au-delà de 50 € (prix > 5 000 centimes), sinon 0.
	-- DEC-108 / DEC-110 (docs/design/ACCUEIL_10_MIN.md v1.1, tools/validation/economy_onboarding_sim.py) : ordre de la
	-- voie Work de l'accueil recalibré (mêmes 33 identifiants : aucune clé de sauvegarde ne change) ; OpenSlope et
	-- OpenTBar « Offert » (0 €, jamais remboursés à la démolition) ; Léa (HireTickets) en 7e ; grande réparation du
	-- téléski de Steve = TBar7 (pylône, 35 €), TBar8 (câble, 50 €), TBar6 (gare, 75 €), TBar6 EN DERNIER
	-- (HeritageLiftRules.RepairPad) ; les 10 petits plus attendent la gare (requires TBar6).
	-- QA m1 (qa-argent-accueil-2026-12-09, accord du Studio Director) : seules ces plaques peuvent valoir 0 € (« Offert »
	-- et le carnet, qui ne pose rien) ; toute autre plaque à 0 fait échouer le chargement de la Config.
	FreePads = { OpenSlope = true, OpenTBar = true, Notebook = true },
	-- Décision du créateur (2026-12-10, 5e test PS5 en partie neuve) : les 10 petits plus de décor (voie Small) sortent du
	-- parcours du début : les pas au sol allaient les chercher au lieu de mener au téléski et à « L'héritage ». Coupés
	-- ici, PAS retirés de Pads (mêmes identifiants de sauvegarde, specs et simulateurs inchangés) : jamais visibles, montrés
	-- en aperçu ni achetables (PadRules.IsDisabled) ; un objet déjà posé reste ; un achat passé reste compté. Rétablir une
	-- plaque = retirer sa ligne. Les objets restent constructibles par le menu « Construire » après le carnet.
	DisabledPads = {
		DecorFir = true,
		DecorBench = true,
		DecorBunting = true,
		DecorLantern = true,
		DecorSled = true,
		DecorFlagPole = true,
		DecorDeckchair = true,
		OldSign1 = true,
		StationFacade = true,
		OldSign2 = true,
	},
	Pads = {
		{
			id = "OpenSlope",
			lane = "Work",
			price = 0,
			effect = "Build",
			target = "Slope",
			spot = "EmileSlope",
			holdSeconds = 0,
		},
		{
			id = "OpenTBar",
			lane = "Work",
			price = 0,
			effect = "Build",
			target = "TBar",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "RentalCabin",
			lane = "Work",
			price = 800,
			effect = "Build",
			target = "Rental",
			spot = "Rental_A",
			holdSeconds = 0,
		},
		{
			id = "Welcome1",
			lane = "Work",
			price = 600,
			effect = "Step",
			target = "WelcomeSign",
			line = "Ads",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "Welcome2",
			lane = "Work",
			price = 1700, -- 17 € (ACCUEIL_10_MIN §14 v1.4 : paie le 4e client de l'ouverture ; 12 € en v1.3) = Ads 2
			effect = "Step",
			target = "WelcomeSign",
			line = "Ads",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "Welcome3",
			lane = "Work",
			price = 2000,
			effect = "Step",
			target = "WelcomeSign",
			line = "Ads",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "HireTickets",
			lane = "Work",
			price = 3000,
			effect = "Hire",
			post = "Tickets",
			spot = "Counter",
			holdSeconds = 0,
		},
		{
			id = "Welcome4",
			lane = "Work",
			price = 900,
			effect = "Step",
			target = "WelcomeSign",
			line = "Transport",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "TBar1",
			lane = "Work",
			price = 500,
			effect = "Step",
			target = "TBar",
			line = "Poles",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "TBar2",
			lane = "Work",
			price = 700,
			effect = "Step",
			target = "TBar",
			line = "Motor",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "TBar3",
			lane = "Work",
			price = 1000,
			effect = "Step",
			target = "TBar",
			line = "Cable",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "Welcome5",
			lane = "Work",
			price = 1220,
			effect = "Step",
			target = "WelcomeSign",
			line = "Partners",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "TBar4",
			lane = "Work",
			price = 1520,
			effect = "Step",
			target = "TBar",
			line = "Poles",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "TBar5",
			lane = "Work",
			price = 2210,
			effect = "Step",
			target = "TBar",
			line = "Motor",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "Welcome6",
			lane = "Work",
			price = 1730,
			effect = "Step",
			target = "WelcomeSign",
			line = "Transport",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "Welcome7",
			lane = "Work",
			price = 2460,
			effect = "Step",
			target = "WelcomeSign",
			line = "Transport",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "Welcome8",
			lane = "Work",
			price = 2000,
			effect = "Step",
			target = "WelcomeSign",
			line = "Ads",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "TBar7",
			lane = "Work",
			price = 3500,
			effect = "Step",
			target = "TBar",
			line = "Poles",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "TBar8",
			lane = "Work",
			price = 5000,
			effect = "Step",
			target = "TBar",
			line = "Cable",
			spot = "EmileTBar",
			holdSeconds = 0,
		},
		{
			id = "TBar6",
			lane = "Work",
			price = 7500,
			effect = "Step",
			target = "TBar",
			line = "Motor",
			spot = "EmileTBar",
			holdSeconds = 0.5,
		},
		{
			id = "CafeCrepes",
			lane = "Work",
			price = 2500,
			effect = "Build",
			target = "Cafe",
			spot = "Cafe",
			holdSeconds = 0,
		},
		{
			id = "CashRegister",
			lane = "Work",
			price = 1500,
			effect = "Step",
			target = "Counter",
			line = "Equipment",
			spot = "Counter",
			holdSeconds = 0,
		},
		{
			id = "CafeCounter",
			lane = "Work",
			price = 3500,
			effect = "Step",
			target = "Cafe",
			line = "ServiceCounter",
			spot = "Cafe",
			holdSeconds = 0,
		},
		{
			id = "NewSkis",
			lane = "Work",
			price = 1500,
			effect = "Step",
			target = "Rental",
			line = "NewSkis",
			spot = "Rental_A",
			holdSeconds = 0,
		},
		{
			id = "CafeStove",
			lane = "Work",
			price = 4500,
			effect = "LevelUp",
			target = "Cafe",
			spot = "Cafe",
			holdSeconds = 0,
		},
		{
			id = "SecondCounter",
			lane = "Work",
			price = 6000,
			effect = "Renfort",
			post = "Tickets",
			spot = "Counter",
			holdSeconds = 0.5,
		},
		{
			id = "RentalLevel2",
			lane = "Work",
			price = 5500,
			effect = "LevelUp",
			target = "Rental",
			spot = "Rental_A",
			holdSeconds = 0.5,
		},
		{
			id = "Garage",
			lane = "Work",
			price = 4300,
			effect = "Build",
			target = "Groomer",
			spot = "Groomer_A",
			holdSeconds = 0,
		},
		{
			id = "Welcome9",
			lane = "Work",
			price = 4000,
			effect = "Step",
			target = "WelcomeSign",
			line = "Transport",
			spot = "WelcomeSign",
			holdSeconds = 0,
		},
		{
			id = "PayTerminal",
			lane = "Work",
			price = 4500,
			effect = "Step",
			target = "Counter",
			line = "Equipment",
			spot = "Counter",
			holdSeconds = 0,
		},
		{
			id = "GroomerRestart",
			lane = "Work",
			price = 4300,
			effect = "Build",
			target = "GroomerMachine",
			spot = "Groomer_A",
			holdSeconds = 0,
		},
		{
			id = "Welcome10",
			lane = "Work",
			price = 7040,
			effect = "Step",
			target = "WelcomeSign",
			line = "Partners",
			spot = "WelcomeSign",
			holdSeconds = 0.5,
		},
		{ id = "Notebook", lane = "Work", price = 0, effect = "Notebook", spot = "Notebook", holdSeconds = 0 },
		{
			id = "DecorFir",
			lane = "Small",
			price = 300,
			effect = "Decor",
			target = "FirSmall",
			spot = "Fir1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorBench",
			lane = "Small",
			price = 500,
			effect = "Decor",
			target = "Bench",
			spot = "Bench1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorBunting",
			lane = "Small",
			price = 200,
			effect = "Decor",
			target = "Bunting",
			spot = "Bunting1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorLantern",
			lane = "Small",
			price = 200,
			effect = "Decor",
			target = "Lamp",
			spot = "Lantern1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorSled",
			lane = "Small",
			price = 300,
			effect = "Decor",
			target = "SledWood",
			spot = "Sled1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorFlagPole",
			lane = "Small",
			price = 1000,
			effect = "Decor",
			target = "FlagPole",
			spot = "FlagPole1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "DecorDeckchair",
			lane = "Small",
			price = 1000,
			effect = "Decor",
			target = "Deckchair",
			spot = "Deckchair1",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "OldSign1",
			lane = "Small",
			price = 500,
			effect = "Decor",
			target = "OldSignGreen",
			spot = "OldSignGreen",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "StationFacade",
			lane = "Small",
			price = 1500,
			effect = "Decor",
			target = "OldStation",
			spot = "OldStation",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
		{
			id = "OldSign2",
			lane = "Small",
			price = 500,
			effect = "Decor",
			target = "OldSignBlue",
			spot = "OldSignBlue",
			holdSeconds = 0,
			requires = { "TBar6" },
		},
	},
	-- Sous-améliorations (ARBRE §3.4) : genre d'objet -> lignes de pastilles. Prix en centimes (arrondis à 0,10 €), dans
	-- l'ordre d'achat ; les pastilles achetées par les boutons du Réveil sont les premières de leur ligne (mêmes prix).
	-- Effets (lecture par UpgradeService, B2) :
	--   Arrivals, LiftCapacity, CounterSpeed : MULTIPLICATIFS (débit × (1 + perStep) par pastille ; étude §4.3 d :
	--     1,5 skieur/min × 1,28 par palier ; téléski 3,0 × 1,25 ; guichet 7,5 -> 10 -> (Renfort ×2) 20 -> 26,7) ;
	--   LiftPatience, CounterPatience : secondes ajoutées ; LiftRate : skieurs/min ajoutés ;
	--   RentalPrice : centimes ajoutés au prix de la location ; BarShare, SmallShare : points de part ajoutés ;
	--   Opens : ouvre un service ; perStep = part de clients ouverte, en points (Cafe : crêpes 15 à la restauration,
	--     comptoir 40 + chocolat 2,00 € + poste Bar).
	--   B6 (2026-12-07) : les 4 petits endroits se CONSTRUISENT sur un emplacement (prix, parts et recettes :
	--     EconomyProgression.SmallSpots ci-dessous). Leurs 4 anciennes lignes « Opens » de SmallSpots sont RETIRÉES
	--     (Config/Buildings lit SmallSpots[kind].Cost) : seule la ligne Common reste, une progression pour la station
	--     (installation fixe "SmallSpots" de UpgradeRules).
	-- Arrivals : les 10 premières pastilles des 3 lignes (achetées par les boutons) valent +28 %, les 5 suivantes +15 %.
	-- Niveaux : `effect` = texte technique (clé=valeur ; « + » = ajouté).
	-- DEC-064 (docs/design/REEQUILIBRAGE_AMELIORATIONS.md v0.1, annexe A ; contrôle : tools/validation/
	--   economy_upgrades_sim.py) : lignes ALLONGÉES (mêmes clés de sauvegarde) ; les pastilles d'avant gardent prix et
	--   effets (les listes d'avant sont un début exact des nouvelles) ; les nouvelles coûtent au moins 130 € et ont un
	--   effet plus petit (publicité +1,5 %, téléski +2,5 %, patience +5 s, location +0,20 €, parts +1 point, télésiège
	--   +4 skieurs/min). Équipement du guichet, skis neufs, comptoir de la buvette, sections du télésiège : inchangés.
	Upgrades = {
		WelcomeSign = {
			kind = "WelcomeSign",
			family = "None",
			lines = {
				{
					id = "Ads",
					steps = {
						600,
						1700, -- Welcome2 : 17 € (ACCUEIL_10_MIN §14 v1.4 ; 12 € en v1.3)
						2000,
						2000,
						10900,
						14720,
						19870,
						26820,
						36210,
						48880,
						65990,
						89090,
						120270,
						162360,
						219190,
						295910,
						399480,
						539300,
						728060,
						982880,
					},
					effect = "Arrivals",
					perStep = {
						0.45, -- ACCUEIL_10_MIN v1.3 : +33 % -> +45 % (un client toutes les 13 s après Welcome3)
						0.45, -- ACCUEIL_10_MIN v1.3 : +33 % -> +45 % (un client toutes les 13 s après Welcome3)
						0.45, -- ACCUEIL_10_MIN v1.3 : +33 % -> +45 % (un client toutes les 13 s après Welcome3)
						0.2592,
						0.15,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
					},
					countsForLevel = false,
				},
				{
					id = "Transport",
					steps = {
						900,
						1730,
						2460,
						4000,
						16900,
						22310,
						29450,
						38870,
						51310,
						67730,
						89400,
						118010,
						155770,
						205620,
						271420,
						358270,
						472920,
						624250,
						824010,
						1087690,
					},
					effect = "Arrivals",
					perStep = {
						0.1062, -- ACCUEIL_10_MIN v1.3 : Welcome4 +25,92 % -> +10,62 % (même station dès Welcome5)
						0.2592,
						0.2592,
						0.2592,
						0.15,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
					},
					countsForLevel = false,
				},
				{
					id = "Partners",
					steps = {
						1220,
						7040,
						26200,
						40600,
						63000,
						75600,
						90720,
						108860,
						130630,
						156760,
						188110,
						225730,
						270880,
						325060,
						390070,
						468080,
						561700,
						674040,
						808850,
						970620,
					},
					effect = "Arrivals",
					perStep = {
						0.1062, -- ACCUEIL_10_MIN v1.3 : Welcome5 +25,92 % -> +10,62 %
						0.2592,
						0.15,
						0.15,
						0.15,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
						0.015,
					},
					countsForLevel = false,
				},
			},
			levels = {},
		},
		TBar = {
			kind = "TBar",
			family = "Lifts",
			lines = {
				{
					id = "Poles",
					steps = {
						500,
						1520,
						3500,
						13000,
						20150,
						31230,
						48410,
						75040,
						116310,
						180280,
						279430,
						433120,
						671340,
						1040580,
						1612900,
					},
					effect = "LiftCapacity",
					perStep = {
						0.25,
						0.25,
						0.25,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
					},
					countsForLevel = true,
				},
				{
					id = "Motor",
					steps = {
						700,
						2210,
						7500,
						9770,
						14170,
						20550,
						29800,
						43210,
						62650,
						90840,
						131720,
						190990,
						276940,
						401560,
						582260,
						844280,
					},
					effect = "LiftCapacity",
					perStep = {
						0.25,
						0.25,
						0.25,
						0.25,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
					},
					countsForLevel = true,
				},
				{
					id = "Cable",
					steps = {
						1000,
						5000,
						13000,
						19500,
						29250,
						43880,
						65820,
						98730,
						148100,
						222150,
						333220,
						499830,
						749740,
						1124610,
					},
					effect = "LiftCapacity",
					perStep = {
						0.25,
						0.25,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
						0.025,
					},
					countsForLevel = true,
				},
				{
					id = "HeatedStation",
					steps = { 4000, 6000, 9000, 14400, 23040, 36860, 58980, 94370 },
					effect = "LiftPatience",
					perStep = { 10, 10, 10, 5, 5, 5, 5, 5 },
					stars = 2,
					countsForLevel = true,
				},
			},
			-- « Téléski rénové » : satisfaction +1, aucune capacité en plus (remplace le niv. 2 de Config/Economy, 150 €
			-- « 9 s -> 5 s », pour la refonte). DEC-056 (PALIERS_VISUELS §2.2 point 4) : l'apparence ne passe plus par le
			-- niveau mais par la ligne « Look » (Looks ci-dessous) : `Look=Renovated` retiré.
			-- DEC-064 : niveaux 3 (barre 30 pastilles, 3 000 €) et 4 (barre 45, 15 000 €), satisfaction +1 chacun comme le
			-- niv. 2, aucune capacité en plus. Barre CUMULÉE (UpgradeRules.LevelSteps : toutes les pastilles qui comptent).
			-- Même modèle que le niv. 2 (panneau « NIV. n » de BuildingModels.AddLevelBadge).
			levels = {
				{ level = 2, price = 15000, stepsRequired = 12, effect = "Satisfaction+1" },
				{ level = 3, price = 300000, stepsRequired = 30, effect = "Satisfaction+1" },
				{ level = 4, price = 1500000, stepsRequired = 45, effect = "Satisfaction+1" },
			},
		},
		Counter = {
			kind = "Counter",
			family = "None",
			lines = {
				-- caisse enregistreuse 15 €, terminal de paiement 45 € : +33 % chacun (7,5 -> 10 clients/min).
				{
					id = "Equipment",
					steps = { 1500, 4500 },
					effect = "CounterSpeed",
					perStep = { 1 / 3, 1 / 3 },
					countsForLevel = true,
				},
				-- auvent, chaufferette, bancs (comptent dès la 1re embauche ; avant, la patience est infinie).
				{
					id = "QueueComfort",
					steps = { 3000, 6000, 9000, 14400, 23040, 36860, 58980, 94370, 150990, 241580, 386530, 618450 },
					effect = "CounterPatience",
					perStep = { 10, 10, 10, 5, 5, 5, 5, 5, 5, 5, 5, 5 },
					countsForLevel = true,
				},
			},
			-- DEC-068 (point 1, validé le 2026-12-08) : niveaux 2 à 4 du guichet d'Émile, même modèle que le téléski
			-- (barre CUMULÉE de pastilles Équipement + Confort de file : 14 au plus ; panneau « NIV. n »), prix du téléski
			-- (150 €, 3 000 €, 15 000 €). Barre 3 / 7 / 11 pastilles : 60 € + 30 € pour le niv. 2 (déjà acheté en jouant),
			-- ~ 614 € pour le niv. 3, ~ 4 026 € pour le niv. 4 ; les 3 dernières pastilles du Confort (10 à 12) restent
			-- au-delà. Le niveau est la ligne « Level » de la clé "Counter" du champ `upgrades` (aucun champ de
			-- sauvegarde de plus ; UpgradeRules.FixtureLevel). Bonus (UpgradeRules.LevelEffects, lus par
			-- UpgradeRules.Totals) : niv. 2 +5 s de patience, niv. 3 +5 % de vitesse, niv. 4 +5 s et +5 %.
			-- Apparence : cabane en bois (niv. 2), cabane aménagée (niv. 3), vrai guichet de station (niv. 4)
			-- (CounterService, greybox du serveur : le kit MET_Building_TicketBooth_A n'est pas encore importé).
			levels = {
				{ level = 2, price = 15000, stepsRequired = 3, effect = "CounterPatience+5" },
				{ level = 3, price = 300000, stepsRequired = 7, effect = "CounterSpeed+0.05" },
				{ level = 4, price = 1500000, stepsRequired = 11, effect = "CounterPatience+5;CounterSpeed+0.05" },
			},
		},
		Rental = {
			kind = "Rental",
			family = "Services",
			lines = {
				-- skis neufs : location 3,00 -> 3,50 €.
				{ id = "NewSkis", steps = { 1500 }, effect = "RentalPrice", perStep = { 50 }, countsForLevel = true },
				-- guichets et matériel : 60 € × 1,4ⁿ, +0,25 € par location, après « Agrandir la location ».
				{
					id = "Gear",
					steps = {
						6000,
						8400,
						11760,
						16460,
						23050,
						32270,
						38720,
						46460,
						55750,
						66900,
						80280,
						96340,
						115610,
						138730,
						166480,
						199780,
						239740,
						287690,
						345230,
						414280,
						497140,
						596570,
						715880,
						859060,
					},
					effect = "RentalPrice",
					perStep = {
						25,
						25,
						25,
						25,
						25,
						25,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
						20,
					},
					minLevel = 2,
					countsForLevel = false,
				},
			},
			-- « Agrandir la location » (chalet en pierre) : location à 4,00 € et poste Location ouvert. Le niv. 3 (grand
			-- chalet, DEC-036) est à chiffrer avec la simulation de l'alpha.
			levels = { { level = 2, price = 5500, stepsRequired = 1, effect = "RentalPrice=400;OpensPost=Rental" } },
		},
		Cafe = {
			kind = "Cafe",
			family = "Services",
			lines = {
				-- comptoir réparé : chocolat 2,00 €, part de la buvette 40 points, poste Bar ouvert (Staff.Bar.Unlock).
				{ id = "ServiceCounter", steps = { 3500 }, effect = "Opens", perStep = { 40 }, countsForLevel = true },
				-- service et terrasse : 50 € × 1,4ⁿ.
				{
					id = "Terrace",
					steps = {
						5000,
						7000,
						9800,
						13720,
						19210,
						26890,
						37650,
						52710,
						68520,
						89080,
						115800,
						150540,
						195700,
						254410,
						330730,
						429950,
						558940,
						726620,
					},
					effect = "BarShare",
					perStep = { 4, 4, 4, 4, 4, 4, 4, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 },
					countsForLevel = false,
				},
			},
			-- « Poêle » : chocolat 2,50 € et +5 points de part (simulation v4).
			levels = { { level = 2, price = 4500, stepsRequired = 1, effect = "BarPrice=250;BarShare+5" } },
		},
		SmallSpots = {
			kind = "SmallSpots",
			family = "Services",
			lines = {
				-- B6 (§5.5, règle 2) : les 4 anciennes lignes « Opens » (Sled, Photo, Lockers, MulledWine) sont RETIRÉES depuis
				-- que Config/Buildings lit SmallSpots[kind].Cost (2026-12-07) : il ne reste que la ligne commune.
				-- améliorations communes : 70 € × 1,4ⁿ, +3 points de part à chaque petit endroit construit. Une seule
				-- progression pour la station (pas une par objet : sinon 4 × l'effet), achetable dès qu'un petit endroit
				-- existe (§5.5).
				{
					id = "Common",
					steps = {
						7000,
						9800,
						13720,
						19210,
						26890,
						37650,
						52710,
						73790,
						103310,
						144630,
						188020,
						244430,
						317760,
						413090,
						537020,
						698130,
					},
					effect = "SmallShare",
					perStep = { 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 1, 1, 1, 1, 1, 1 },
					countsForLevel = false,
				},
			},
			levels = {},
		},
		Chair = {
			kind = "Chair",
			family = "Lifts",
			lines = {
				-- télésiège d'Émile réparé en 3 sections (200 + 400 + 600 € = 1 200 €, prix total de EconomyAlpha inchangé).
				{
					id = "Sections",
					steps = { 20000, 40000, 60000 },
					effect = "LiftRate",
					perStep = { 5, 5, 5 },
					countsForLevel = false,
				},
				-- sièges et vitesse : 120 € × 1,3ⁿ ; ouverts quand les 3 sections sont réparées (règle à porter par le service).
				{
					id = "Seats",
					steps = {
						12000,
						15600,
						20280,
						26360,
						34270,
						44560,
						57920,
						75300,
						84710,
						95300,
						107210,
						120610,
						135690,
						152650,
						171730,
						193200,
						217350,
						244520,
						275080,
						309460,
						348140,
						391660,
						440620,
						495700,
						557660,
						627370,
						705790,
						794010,
						893260,
						1004920,
					},
					effect = "LiftRate",
					perStep = {
						2,
						2,
						2,
						2,
						2,
						2,
						2,
						2,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
						4,
					},
					countsForLevel = false,
				},
			},
			levels = {},
		},
		-- DEC-085 : dameuse améliorable. Valeurs de docs/design/DAMEUSE_AMELIORABLE.md v0.2 (§2.1 à §2.4), confirmées par
		-- le game-economy-designer le 2026-12-09 (contrôle 12 de tools/validation/economy_groomer_sim.py : prix, portes,
		-- effets, bandes, fonctions = la spec ; toute modification passe par cette simulation).
		-- 3 lignes, 11 pastilles, euros du jeu seulement (D11) ; aucune remise de l'arbre (famille None) ; aucune XP
		-- (xp = false) ; aucun niveau de bâtiment. Installation fixe ATTACHÉE AU JOUEUR (clé "Groomer") : la démolition
		-- du garage ne les retire pas et ne les rembourse pas (c'est sa machine, DEC-048). Porte par pastille = niveau du
		-- joueur (playerLevels). Plafonds et règles : Utilities/GroomerRules (Machine, DriveSpeed, WearFactor).
		Groomer = {
			kind = "Groomer",
			family = "None",
			xp = false,
			lines = {
				{
					id = "Speed", -- 6,0 -> 6,8 -> 7,6 -> 8,4 m/s (crampons, fraise rapide, moteur V8)
					steps = { 10000, 30000, 70000 },
					effect = "GroomerSpeedMps",
					perStep = { 0.8, 0.8, 0.8 },
					playerLevels = { 16, 30, 55 },
					countsForLevel = false,
				},
				{
					id = "Width", -- bande 16 / 19 / 22 / 25 studs, usure × 0,925 / 0,85 / 0,775 / 0,70
					steps = { 6000, 20000, 45000, 90000 },
					effect = "GroomerWear",
					perStep = { 0.075, 0.075, 0.075, 0.075 },
					playerLevels = { 14, 27, 45, 70 },
					bandStuds = { 16, 19, 22, 25 },
					countsForLevel = false,
				},
				{
					id = "Comfort", -- sortie du garage 8 / 6 / 5 / 4 s ; régulateur, enchaînement, cabine chauffée, panoramique
					steps = { 6000, 25000, 60000, 150000 },
					effect = "GroomerBoardSeconds",
					perStep = { 8, 6, 5, 4 },
					playerLevels = { 8, 18, 32, 65 },
					features = { "Cruise", "Chain", "Cab", "Panorama" },
					countsForLevel = false,
				},
			},
			levels = {},
		},
	},
	-- B6 (CONSTRUCTION_ENCADREE §5.5, valeurs de l'étude §4.4 inchangées) : petits endroits construits sur un emplacement
	-- (famille Shop : photo, casiers, vin chaud ; famille Sled : luge des enfants), 1 par vallée, 1 seul niveau.
	-- Effet : à chaque client ENCAISSÉ au guichet (simulé ou agrégé), chaque petit endroit construit vend un achat avec
	-- la part (base + 3 points par pastille Common + arbre SmallShare, au plus SmallSpotShareMax) : accumulateur
	-- déterministe, prix × (1 + arbre SmallPrice) × Fête. Contrôle : tools/validation/economy_small_spots_sim.py.
	SmallSpots = {
		KidsSledRun = { Line = "Sled", Cost = 8000, SharePoints = 30, PriceCents = 100 }, -- 80 € ; 1,00 € ; 30 %
		PhotoSpot = { Line = "Photo", Cost = 6000, SharePoints = 20, PriceCents = 200 }, -- 60 € ; 2,00 € ; 20 %
		SkiLockers = { Line = "Lockers", Cost = 4000, SharePoints = 50, PriceCents = 50 }, -- 40 € ; 0,50 € ; 50 %
		MulledWineStand = { Line = "MulledWine", Cost = 30000, SharePoints = 25, PriceCents = 400 }, -- 300 € ; 4,00 € ; 25 %
	},
	SmallSpotShareMax = 100,
	-- DEC-056 (docs/design/PALIERS_VISUELS.md §3.1, valeurs du game-economy-designer ; précision du créateur du
	-- 2026-12-07 : version 3 = 10 × version 2, UN SEUL nombre à changer : LOOK_V3_FACTOR, plus haut, avant la liste
	-- LOOK_TARGETS des prix de la version 2).
	-- Prix en centimes. Ligne « Look » à 2 pastilles par cible, sauvegardée dans `upgrades` (Types/Refonte §4 bis) ;
	-- règles : Utilities/LookRules. Une plaque n'apparaît que si le modèle de la version visée est importé et branché.
	-- Décor : un achat par genre (tous les exemplaires) ; « FirSmall » couvre le sapin du Réveil (genre sauvegardé
	-- "Tree", EconomyRules.PadKindAlias) et le petit sapin du kit ; « Deckchair » couvre transats et parasols. Les autres
	-- décors du kit (§3.1 « plus tard ») ont le même prix : ils existent déjà dans le catalogue et passent en blocs en
	-- version 1 (§1, conséquence visible), leur version 2 (kit) doit donc rester achetable.
	-- Réalistes dès le départ, sans ligne Apparence (§1, confirmé par le créateur) : location, dameuse (le véhicule ;
	-- le GARAGE garde sa ligne), Marcel et Émile.
	Looks = {
		BeautyPerVersion = 4,
		MaxShown = 3,
		V3Factor = LOOK_V3_FACTOR,
		V3Exceptions = LOOK_V3_EXCEPTIONS,
		Targets = LOOK_TARGETS, -- liste au-dessus (LOOK_TARGETS), prix de la version 2 de chaque cible
	},
}

-- Contrôles au chargement (structure ; les plafonds de l'arbre sont vérifiés par tests/unit/Refonte.spec).
do
	local function isPositiveInteger(value: number): boolean
		return value == value and value > 0 and value == math.floor(value)
	end
	local p = EconomyProgression
	assert(#p.Tree.Nodes == 128, "[Config.EconomyProgression] 128 compétences attendues")
	local seen: { [string]: boolean } = {}
	for _, node in p.Tree.Nodes do
		assert(not seen[node.id], `[Config.EconomyProgression] compétence en double : {node.id}`)
		seen[node.id] = true
		assert(string.match(node.id, "^%a[%w_]*$") ~= nil and #node.id <= 16, "[Config.EconomyProgression] id")
		for _, effect in node.effects do
			assert(p.Tree.Caps[effect.stat] ~= nil, `[Config.EconomyProgression] {node.id} : chiffre sans plafond`)
			assert(effect.amount > 0 and effect.amount == effect.amount, `[Config.EconomyProgression] {node.id} effet`)
		end
	end
	-- v2 (ARBRE §2.3 bis) : signatures B bornées ; le levier ne dépasse pas le plafond temporaire de +20 %, la recharge
	-- du car d'Émile couvre au moins son délai, les ventes du serveur restent bornées (D11 : jamais d'argent direct).
	local sig = p.Tree.SignatureRules
	assert(
		sig.RushHour.Bonus > 0 and sig.RushHour.Bonus <= 0.20,
		"[Config.EconomyProgression] Heure de pointe <= +20 %"
	)
	assert(
		sig.RushHour.AutoDurationSeconds <= sig.RushHour.DurationSeconds and sig.RushHour.RestSeconds > 0,
		"[Config.EconomyProgression] levier : Marcel <= joueur, repos > 0"
	)
	assert(
		isPositiveInteger(sig.EmileBus.Skiers) and sig.EmileBus.CooldownSeconds > sig.EmileBus.DelaySeconds,
		"[Config.EconomyProgression] car d'Émile"
	)
	assert(
		isPositiveInteger(sig.TerraceService.QueueSalesPerMinute) and sig.TerraceService.ServeAtOnce <= 2,
		"[Config.EconomyProgression] service en terrasse borné"
	)
	assert(sig.NightSkiing.NightArrivals <= 0.20, "[Config.EconomyProgression] nocturne <= +20 %")
	assert(sig.Shuttle.MinGroup >= 1 and sig.Shuttle.IntervalSeconds > 0, "[Config.EconomyProgression] navettes")
	-- DEC-146 : trois semaines de 7 cadeaux (1re, 2e, semaine générée qui boucle). Coffres : genres gagnables seulement ;
	-- chocolats : 1 ou 2 (CocoaMaxCups, vérifié contre EconomyShop par tests/unit/DailyCalendar.spec) ; boost gagné :
	-- ×3 à ×5 (liste EconomyRenown.Boosts.Earned vérifiée par la même spec ; pas de require ici, aucun cycle).
	local CHEST_KINDS: { [string]: boolean } = { Pine = true, Alpine = true, Summit = true, Glow = true }
	local allDays: { Refonte.DailyDaySpec } = {}
	local legacySeen: { [string]: boolean } = {}
	for _, week in { p.Daily.FirstWeek, p.Daily.SecondWeek, p.Daily.Days } do
		assert(#week == 7, "[Config.EconomyProgression] cadeau du jour : 7 jours par semaine")
		for index, day in week do
			assert(day.day == index, "[Config.EconomyProgression] Daily : jours dans l'ordre")
			for _, kind in day.chests or {} do
				assert(CHEST_KINDS[kind] == true, `[Config.EconomyProgression] Daily : coffre gagnable inconnu {kind}`)
			end
			-- DEC-155 : objets offerts (identifiants du catalogue ; Config/Catalog.GiftIds), jamais dans la semaine qui boucle.
			for _, item in day.items or {} do
				assert(
					typeof(item) == "string" and #item > 0,
					"[Config.EconomyProgression] Daily : objet offert invalide"
				)
				assert(
					week ~= p.Daily.Days,
					"[Config.EconomyProgression] Daily : aucun objet offert dans la semaine générée"
				)
			end
			assert(
				day.cocoa == nil or (isPositiveInteger(day.cocoa) and day.cocoa <= 2),
				"[Config.EconomyProgression] Daily : 1 ou 2 chocolats de chance"
			)
			assert(
				day.earnedBoost == nil
					or (isPositiveInteger(day.earnedBoost) and day.earnedBoost >= 3 and day.earnedBoost <= 5),
				"[Config.EconomyProgression] Daily : boost gagné ×3 à ×5"
			)
			-- DEC-147 : cosmétiques de la famille Héritage (Config/SteveLegacy), chacun donné une seule fois dans tout le
			-- calendrier (la semaine générée boucle : elle n'en donne jamais).
			for _, cosmetic in day.cosmetics or {} do
				local known = false
				for _, entry in SteveLegacy.Items do
					known = known or entry.id == cosmetic
				end
				assert(known, `[Config.EconomyProgression] Daily : cosmétique inconnu {cosmetic}`)
				assert(not legacySeen[cosmetic], `[Config.EconomyProgression] Daily : {cosmetic} donné deux fois`)
				assert(
					week ~= p.Daily.Days,
					"[Config.EconomyProgression] Daily : aucun cosmétique dans la semaine générée"
				)
				legacySeen[cosmetic] = true
			end
			table.insert(allDays, day)
		end
	end
	for _, day in allDays do
		assert(day.moneyMinCents == nil or isPositiveInteger(day.moneyMinCents), "[Config.EconomyProgression] plancher")
		-- CALENDRIER_CADEAUX §11 : une Fête lancée à l'ouverture a une durée entière > 0 qui tient dans le reste maximal
		-- et le plafond quotidien (sinon elle serait coupée dès l'ouverture d'un profil neuf).
		local openSeconds = day.partySeconds
		assert(
			day.partyAtOpen ~= true
				or (
					openSeconds ~= nil
					and isPositiveInteger(openSeconds)
					and openSeconds <= p.Boosts.Party.MaxRemainingSeconds
					and openSeconds <= (p.Boosts.Party.DailyCapSeconds or math.huge)
				),
			"[Config.EconomyProgression] Fête lancée à l'ouverture : durée entière, au plus le reste max et le plafond"
		)
	end
	for post, staff in p.Staff do
		assert(isPositiveInteger(staff.HireCost), `[Config.EconomyProgression] Staff.{post}.HireCost`)
		for _, list in { staff.SpeedSteps, staff.KindnessSteps, staff.ExtraSteps } do
			for _, price in list do
				assert(isPositiveInteger(price), `[Config.EconomyProgression] Staff.{post} : centimes entiers > 0`)
			end
		end
		-- DEC-064 : 16 pastilles au plus par qualité (borne du schéma RefonteSave.Schema.MaxTraitSteps, non requise ici
		-- pour éviter un cycle Config -> Utilities) ; une valeur d'Amabilité par pastille quand la liste existe.
		for _, list in { staff.SpeedSteps, staff.KindnessSteps, staff.ExtraSteps } do
			assert(
				#list >= 1 and #list <= 16,
				`[Config.EconomyProgression] Staff.{post} : 1 à 16 pastilles par qualité`
			)
		end
		for _, perStep in { staff.KindnessPatiencePerStep, staff.KindnessAcceptPerStep } do
			assert(
				perStep == nil or #perStep == #staff.KindnessSteps,
				`[Config.EconomyProgression] Staff.{post} : une valeur d'Amabilité par pastille`
			)
		end
	end
	for kind, boost in p.Boosts do
		assert(
			boost.DurationSeconds > 0 and boost.MaxRemainingSeconds >= boost.DurationSeconds,
			`[Config.EconomyProgression] Boosts.{kind}`
		)
	end
	-- D11 / DEC-041 : la Fête double, jamais plus.
	assert(p.Boosts.Party.Multiplier == 2, "[Config.EconomyProgression] Fête : ×2, jamais ×3")
	-- DEC-068 : le Coup de feu ne dépasse jamais la Fête (le multiplicateur appliqué est le plus fort des deux, jamais ×3).
	assert(
		p.Rush.Multiplier > 1 and p.Rush.Multiplier <= p.Boosts.Party.Multiplier,
		"[Config.EconomyProgression] Coup de feu : > ×1 et au plus la Fête (jamais ×3)"
	)
	assert(
		p.Rush.DurationSeconds > 0 and p.Rush.CooldownSeconds >= p.Rush.DurationSeconds,
		"[Config.EconomyProgression] Coup de feu : durée > 0, attente >= durée"
	)
	-- DEC-061 : Vitesse ×2 au plus (MovementRules borne aussi à 1..2).
	assert(
		p.Boosts.Speed.Multiplier >= 1 and p.Boosts.Speed.Multiplier <= 2,
		"[Config.EconomyProgression] Vitesse : ×1 à ×2"
	)
	-- DEC-085 : listes par pastille de même longueur que les prix (porte de niveau du joueur, bande, fonction), prix
	-- entiers > 0 ; portes croissantes (jamais une pastille ouverte avant la précédente).
	for kind, target in p.Upgrades do
		for _, line in target.lines do
			assert(#line.perStep == #line.steps, `[Config.EconomyProgression] Upgrades.{kind}.{line.id} : perStep`)
			for _, list in { line.playerLevels, line.bandStuds, line.features } :: { { any }? } do
				assert(
					list == nil or #list == #line.steps,
					`[Config.EconomyProgression] Upgrades.{kind}.{line.id} : une valeur par pastille`
				)
			end
			local gates = line.playerLevels
			if gates then
				for index, gate in gates do
					assert(
						isPositiveInteger(gate) and (index == 1 or gate >= gates[index - 1]),
						`[Config.EconomyProgression] Upgrades.{kind}.{line.id} : portes de niveau croissantes`
					)
				end
			end
		end
	end
	-- B6 (§5.5) : petits endroits. Prix et recettes entiers > 0 ; part maximale atteignable <= SmallSpotShareMax <= 100 ;
	-- ancienne ligne « Opens » : absente, ou miroir exact du prix ET neutralisée (jamais achetable : pas de double achat).
	local commonPoints = 0
	local smallLines: { [string]: Refonte.UpgradeLineSpec } = {}
	for _, line in p.Upgrades.SmallSpots.lines do
		smallLines[line.id] = line
		if line.effect == "SmallShare" then
			for _, points in line.perStep do
				commonPoints += points
			end
		end
	end
	assert(p.SmallSpotShareMax > 0 and p.SmallSpotShareMax <= 100, "[Config.EconomyProgression] SmallSpotShareMax")
	for kind, spot in p.SmallSpots do
		assert(
			isPositiveInteger(spot.Cost) and isPositiveInteger(spot.PriceCents),
			`[Config.EconomyProgression] SmallSpots.{kind} : centimes entiers > 0`
		)
		assert(
			spot.SharePoints > 0 and spot.SharePoints + commonPoints + p.Tree.Caps.SmallShare <= p.SmallSpotShareMax,
			`[Config.EconomyProgression] SmallSpots.{kind} : part maximale > SmallSpotShareMax`
		)
		local mirror = smallLines[spot.Line]
		assert(
			mirror == nil or (mirror.steps[1] == spot.Cost and #mirror.steps == 1 and (mirror.minLevel or 0) >= 99),
			`[Config.EconomyProgression] Upgrades.SmallSpots.{spot.Line} : miroir de prix faux ou achetable`
		)
	end
	-- QA m1 : prix des plaques en centimes entiers ; 0 seulement pour FreePads (jamais une plaque gratuite par erreur).
	for _, pad in p.Pads do
		assert(
			isPositiveInteger(pad.price) or (pad.price == 0 and p.FreePads[pad.id] == true),
			`[Config.EconomyProgression] Pads.{pad.id} : prix > 0 attendu (0 réservé à FreePads)`
		)
	end
	-- 2026-12-10 : seule la voie Small peut être coupée (un chantier coupé bloquerait le carnet, donc la fin du Réveil).
	for id, off in p.DisabledPads or {} do
		local lane: string? = nil
		for _, pad in p.Pads do
			if pad.id == id then
				lane = pad.lane
			end
		end
		assert(
			off == true and lane == "Small",
			`[Config.EconomyProgression] DisabledPads.{id} : petit plus connu attendu`
		)
	end
	-- DEC-056 : cibles d'apparence. Identifiant alphanumérique sans « _ » (identifiant de plaque) et unique ; 2 prix
	-- entiers > 0, croissants ; genres pour Object / Genre ; un genre n'a qu'une seule cible.
	local looks = p.Looks
	assert(looks.BeautyPerVersion >= 0 and looks.MaxShown >= 1, "[Config.EconomyProgression] Looks")
	assert(isPositiveInteger(looks.V3Factor) and looks.V3Factor > 1, "[Config.EconomyProgression] Looks.V3Factor")
	local lookIds: { [string]: boolean } = {}
	local lookKinds: { [string]: string } = {}
	for _, target in looks.Targets do
		assert(
			string.match(target.id, "^%a%w*$") ~= nil and #target.id <= 16,
			`[Config.EconomyProgression] Looks.{target.id}`
		)
		assert(not lookIds[target.id], `[Config.EconomyProgression] Looks : cible en double {target.id}`)
		lookIds[target.id] = true
		-- Version 3 = version 2 × V3Factor ; seules les cibles de V3Exceptions ont un prix posé à part (toujours plus
		-- cher que la version 2).
		local v3Ok = if looks.V3Exceptions[target.id] == true
			then target.steps[2] > target.steps[1]
			else target.steps[2] == target.steps[1] * looks.V3Factor
		assert(
			#target.steps == 2 and isPositiveInteger(target.steps[1]) and isPositiveInteger(target.steps[2]) and v3Ok,
			`[Config.EconomyProgression] Looks.{target.id} : version 3 = version 2 × V3Factor (ou exception), centimes entiers`
		)
		if target.scope == "Object" or target.scope == "Genre" then
			local kinds = target.kinds
			assert(kinds ~= nil and #kinds > 0, `[Config.EconomyProgression] Looks.{target.id} : genres`)
			for _, kind in kinds do
				assert(lookKinds[kind] == nil, `[Config.EconomyProgression] Looks : genre {kind} dans 2 cibles`)
				lookKinds[kind] = target.id
			end
		end
	end
	assert(
		lookKinds.Rental == nil,
		"[Config.EconomyProgression] Looks : la location est réaliste dès le départ (§1)"
	)
end

return deepFreeze(EconomyProgression)
