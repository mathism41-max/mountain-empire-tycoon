--!strict
-- NewStart (Config) : plan de l'axe droit du nouveau début (lot 1, DEC-137, DEC-139, DEC-140) : positions, ligne fixe du téléski, zones Lift ajoutées, fin de la piste conseillée, allées, décors qui suivent leur objet, navette (affichage). Propriétaire : lead-luau-developer.
--
-- LU SEULEMENT SI LE NOUVEAU DÉBUT EST ALLUMÉ (Utilities/NewStartLayout.IsOn : Config/Features.NewStart, ou la
-- dérogation Studio de MET_Debug « NewStart » pour une session de test). Drapeau éteint : Config/ValleyTemplate,
-- Config/Heritage, Config/SkillVisuals et Config/StartKit restent seuls en vigueur (anciens profils compris) ; aucune
-- valeur de ces modules n'est modifiée ici (DEC-137 point 9 : on désactive, on ne supprime rien).
--
-- Source : docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md §2 (positions PROVISOIRES tant que le créateur n'a pas validé le
-- plan) ; contrôle : py -I -X utf8 tools/studio/check_new_start_plan.py (lit ce fichier) ; spec : tests/unit/NewStart.spec.
-- Arbitrages du Studio Director (2026-12-11, après le modèle de l'arche de l'Art, commit c7caaf3) : réserve de l'arche
-- 23 × 3 m (murets et jambes de force de la planche 228 gardés), plaque skieurs décalée de 2,6 m vers -X (5,9 ; -79),
-- voie à crémaillère visible seulement dès le niveau 9 de l'arche.
--
-- Repère : MÈTRES du repère local de la vallée (+X = à GAUCHE du joueur qui regarde la montagne, +Z = vers la
-- montagne). Tailles d'objets en STUDS (L le long de la façade × P), `rot` = cran 0..23 (façade vers -Z au cran 0, -X au
-- cran 6, +Z au cran 12, +X au cran 18).

local NewStartTypes = require(script.Parent.Parent.Types.NewStart)
local Spots = require(script.Parent.Parent.Types.Spots)

local v = Vector2.new

local function alley(id: string, a: Vector2, b: Vector2): Spots.Alley
	return table.freeze({ id = id, a = a, b = b })
end

local LAYOUT: NewStartTypes.NewStartLayout = {
	axisX = 20,
	spawn = v(20, -98),
	spawnYawDeg = 0, -- 0 = regard vers +Z (la montagne, à travers l'arche)
	shuttleStop = {
		quay = { center = v(20, -117), size = v(100, 15), rot = 0 }, -- 40 × 6 m (x 0 à 40, z -120 à -114)
		dropOff = v(24, -114), -- descente des arrivants = entrée des visiteurs du nouveau début
		pickUp = v(16, -114), -- montée des partants = sortie des visiteurs
		intervalSeconds = 45,
	},
	openSlopePad = v(20, -93),
	arch = {
		center = v(20, -82),
		rot = 0,
		pillars = { v(12.5, -82), v(27.5, -82) },
		pillarSize = v(2, 2),
		passageMeters = 13,
		-- Réserve 23 × 3 m (Studio Director, 2026-12-11) : piliers, murets et sabots des jambes de force (modèle
		-- MET_Landmark_WelcomeArch_B : 22,6 × 2,2 m au sol).
		footprint = { center = v(20, -82), size = v(57.5, 7.5), rot = 0 },
	},
	skiersPad = v(5.9, -79), -- Studio Director (2026-12-11) : 2,6 m vers -X (réserve de l'arche élargie, 1 m de marge)
	plaza = { center = v(20, -60), radius = 16 },
	plazaTree = { center = v(20, -60), radius = 2.5 },
	campfire = { center = v(13, -63), radius = 3 },
	cafe = { center = v(47, -60), size = v(24, 16), rot = 6 }, -- façade vers la place (-X)
	buvette = { center = v(-7, -60), size = v(16, 16), rot = 18 }, -- façade vers la place (+X)
	counter = { center = v(20, -38), size = v(30, 12.5), rot = 0 },
	counterMat = v(20, -34),
	rentalSpot = "Rental_N", -- lot 4 (la location vient après la cinématique) : pas encore un emplacement du gabarit
	liftLine = { bottom = v(20, -16), top = v(44, 300) },
	guideSlope = { v(18, 300), v(-40, 200), v(-20, 100), v(4, 8) }, -- seule la fin bouge : (18 ; 15) -> (4 ; 8)
	-- Allées N1 à N4 (plan précis §2.2), en segments (Types/Spots.Alley) ; demi-largeurs étroites : AlleyHalfWidths.
	alleys = {
		alley("N1a", v(24, -114), v(23.5, -88)), -- navette -> arche (voie d'entrée)
		alley("N1b", v(23.5, -88), v(23.5, -76)), -- sous l'arche (entrée)
		alley("N1c", v(23.5, -76), v(27, -62)), -- tour du sapin (côté café)
		alley("N1d", v(27, -62), v(21.5, -46)), -- vers la file du guichet
		alley("N2", v(20, -32), v(20, -19.5)), -- guichet -> gare aval
		alley("N3a", v(4, 8), v(8, -10)), -- arrivée des pistes -> pied du guichet
		alley("N3b", v(8, -10), v(8, -44)), -- le long du guichet (côté -X)
		alley("N3c", v(8, -44), v(-2, -57)), -- -> buvette
		alley("N4a", v(-2, -64), v(16.5, -76)), -- buvette -> arche (sortie)
		alley("N4b", v(16.5, -76), v(16.5, -88)), -- sous l'arche (sortie)
		alley("N4c", v(16.5, -88), v(16, -114)), -- arche -> navette
	},
	-- Couloir Lift (40 ; 0)-(100 ; 432) élargi jusqu'à x = 20, plus le pied de la gare aval sur l'axe. Sans effet sur
	-- les hauteurs (bande x 20..40 déjà protégée dans le bloc RELIEF : preuve par check_new_start_plan, §3.6) : la carte
	-- n'est PAS régénérée, les zones s'ajoutent en mémoire (Services/ValleyService) et seulement drapeau allumé.
	zonePatches = {
		{
			kind = "Lift",
			action = "Widen",
			from = { min = v(40, 0), max = v(100, 432) },
			min = v(20, 0),
			max = v(100, 432),
		},
		{ kind = "Lift", action = "Add", min = v(14, -20), max = v(26, 0) },
	},
	disabledSpots = { "Rental_A", "Shop_3" },
	disabledHeritage = { "StationSign" },
}

local NewStart = {
	Layout = LAYOUT,

	-- Test PS5 du 2026-12-11 (passants dans le grand sapin) : la marche d'arrivée et de départ des visiteurs contourne le
	-- grand sapin (plazaTree) et le feu de camp (campfire) à au moins cette marge de plus que leur rayon (m ; corps d'un
	-- visiteur et branches basses ; Utilities/VisitorPlaces, Utilities/PathAround).
	VisitorClearanceMeters = 1.2,

	-- Demi-largeur des allées étroites (m) ; les autres : ValleyTemplate.AlleyHalfWidth.
	AlleyHalfWidths = { N1b = 2.5, N1c = 2.5, N1d = 2.5, N4a = 2.5, N4b = 2.5 } :: NewStartTypes.AlleyWidths,

	-- Vestige déplacé : la vieille buvette d'Émile (réparée en café, CafeCrepes) passe de (60 ; -70) cran 0 à
	-- (47 ; -60) cran 6 (façade vers la place). Même identifiant, même modèle.
	Heritage = {
		Buvette = { x = 47, z = -60, rotDeg = 90, repairRot = 6 },
	} :: { [string]: NewStartTypes.HeritageMove },

	-- Décors fixes de l'arbre qui suivent leur objet (plan précis §8) : accueil autour du guichet (+22 m en z),
	-- restauration autour du café (tournée d'un quart de tour, façade vers la place). Lot 4 : les décors de la location
	-- (SER02 à 12,5 m, SER08 à 8,9 m de Rental_A ; aucun autre décor fixe à moins de 20 m) suivent Rental_N (même cran).
	VisualShifts = {
		{ name = "Counter", from = v(20, -60), to = v(20, -38), radius = 15, turnSteps = 0 },
		{ name = "Cafe", from = v(60, -70), to = v(47, -60), radius = 25, turnSteps = 6 },
		{ name = "Rental", from = v(-5, -45), to = v(36, -36), radius = 14, turnSteps = 0 },
	} :: { NewStartTypes.VisualShift },

	-- Navette (planche 224, plan précis §5.2) : affichage seulement (Controllers/ShuttleStopController). Modèles de
	-- l'Art importés le 2026-12-11 (MET_Assets.Shuttle, version 552) ; véhicules existants en repli (fallback).
	Shuttle = {
		steps = {
			{
				size = "Minibus",
				fromLevel = 0,
				asset = "Shuttle/MET_Debut_Shuttle_Minibus",
				fallback = { "Tree/MET_Tree_Minibus" },
				seats = 8,
			},
			{
				size = "Coach",
				fromLevel = 4,
				asset = "Shuttle/MET_Debut_Shuttle_Coach",
				fallback = { "Tree/MET_Tree_Coach", "Tree/MET_Tree_ShuttleBus" },
				seats = 12,
			},
			-- Créateur (2026-12-12, après la navette en Play) : plus de petit train devant l'arche (le seul train est celui
			-- d'en bas, dans la vallée). Le palier du niveau 9 garde le car, avec les 16 places du train (même débit
			-- montré). Aucun palier ne doit être un train : tests/unit/ShuttleR15.spec (« jamais de train »).
			{
				size = "Coach",
				fromLevel = 9,
				asset = "Shuttle/MET_Debut_Shuttle_Coach",
				fallback = { "Tree/MET_Tree_Coach", "Tree/MET_Tree_ShuttleBus" },
				seats = 16,
			},
		},
		intervalSeconds = 45,
		-- Rails seulement sous un palier « RackTrain » (ShuttleRules.TrackVisible) : aucun depuis le 2026-12-12, donc jamais.
		trackFromLevel = 9,
		trackFrom = v(-10, -118.2),
		trackTo = v(60, -118.2),
		laneZ = -118.2, -- repère `Stop` du quai (MET_Place_ShuttleQuay_A, z local -3 studs)
		approachMeters = 70,
		stopSeconds = 8,
		speedMetersPerSecond = 9,
		-- Test PS5 du 2026-12-12 midi (DEC-165) : vrais personnages R15 (gabarits de la foule, même apparence que les
		-- visiteurs qui arrivent ensuite) ; 8 au plus, comme les arrivants des cars (SkillVisuals.Parking.SkiersShown).
		passengersMax = 8,
		passengerWalkSeconds = 2.5,
		passengerStaggerSeconds = 0.4,
		passengerFadeSeconds = 0.4,
	} :: NewStartTypes.ShuttleDisplay,
	-- Voie à crémaillère (fiche import-debut-navette) : tronçon de 7 m (axe le long de Z local, tourné le long de X),
	-- heurtoir au bout +X (tampons vers -X), dessus des rails à 0,85 stud (attribut RailTop du tronçon).
	Track = {
		piece = "Place/MET_Place_RackTrack_7",
		pieceMeters = 7,
		buffer = "Place/MET_Place_RackTrack_End",
		railTopStuds = 0.85,
	},

	-- ===== Lot 2 : l'arche à niveaux (DEC-139 ; plan précis §5.1) =====
	-- Niveau n = plaque Welcome<n> = pastille `step` de la ligne `line` de Upgrades.WelcomeSign (mêmes prix, mêmes gains,
	-- mêmes clés de sauvegarde). Couche visible si sa ligne a au moins `step` pastilles (Utilities/ArchRules).
	Arch = {
		base = { "Case9" },
		levels = {
			{
				level = 1,
				pad = "Welcome1",
				line = "Ads",
				step = 1,
				adds = { "PillarLanterns" },
				motion = "Flicker",
				lights = 2,
			},
			{ level = 2, pad = "Welcome2", line = "Ads", step = 2, adds = { "Poster" }, motion = "None", lights = 0 },
			{
				level = 3,
				pad = "Welcome3",
				line = "Ads",
				step = 3,
				adds = { "Speaker", "PotFirs" },
				motion = "None",
				lights = 0,
			},
			{ level = 4, pad = "Welcome4", line = "Transport", step = 1, adds = {}, motion = "None", lights = 0 },
			{
				level = 5,
				pad = "Welcome5",
				line = "Partners",
				step = 1,
				adds = { "FamilySign" },
				motion = "None",
				lights = 0,
			},
			{
				level = 6,
				pad = "Welcome6",
				line = "Transport",
				step = 2,
				adds = { "Garlands" },
				motion = "Twinkle",
				lights = 2,
			},
			{
				level = 7,
				pad = "Welcome7",
				line = "Transport",
				step = 3,
				adds = { "StopShelter" },
				motion = "None",
				lights = 1,
			},
			{ level = 8, pad = "Welcome8", line = "Ads", step = 4, adds = { "LitSign" }, motion = "None", lights = 1 },
			{
				level = 9,
				pad = "Welcome9",
				line = "Transport",
				step = 4,
				adds = { "DecoratedFirs" },
				motion = "Twinkle",
				lights = 1,
			},
			{
				level = 10,
				pad = "Welcome10",
				line = "Partners",
				step = 2,
				adds = { "PartnerFlags", "NightGlow" },
				motion = "Sway",
				lights = 1,
			},
		},
		shuttle = {}, -- rempli plus bas avec Shuttle.steps (une seule source)
		maxLights = 8,
		villageFromStep = 11,
	} :: NewStartTypes.ArchLookSpec,
	-- Pastilles de l'arche qui restent une PLAQUE AU SOL (DEC-141 point 1 : seulement Welcome1) ; Welcome2 à
	-- Welcome10 sont des suggestions (« Hint ») : achetées par la fiche de l'arche (UpgradePanel, Remote StepBuy),
	-- marquées faites par PadService (syncDonePads), même identifiant, même prix, même gain.
	ArchGroundPads = { "Welcome1" },
	-- DEC-165 / DEC-166 (créateur, 2026-12-12) : UNE SEULE plaque au sol pour le téléski de Steve, TBar1 « Perches
	-- rapprochées », vers 2:40, devant la gare aval (Utilities/PadPlaces, objet « TBar »). Toute autre pastille du téléski
	-- (Step, cible TBar), qu'elle soit dans Config/EconomyNewStart.Order ou non, est COUPÉE du Réveil (jamais de plaque,
	-- jamais achetée par PadBuy ni PadsUntil : Utilities/NewStartProgression) et s'achète par le menu Améliorer de la
	-- fiche (Remote StepBuy, UpgradeService.BuyStep), ouvert pendant le Réveil dès que ces plaques sont faites
	-- (NewStartProgression.LiftSheetOpen, UI/UpgradePanel). Drapeau éteint : sans effet.
	LiftGroundPads = { "TBar1" },
	ArchModel = {
		asset = "Landmarks/MET_Landmark_WelcomeArch_B",
		layersAttribute = "MET_Layers",
		partPrefix = "MET_Landmark_WelcomeArch_B_",
		glassPart = "MET_Landmark_WelcomeArch_B_Glass",
		familySignCollider = "Opt_FamilySign",
		shelterDecorPrefix = "MET_Place_ShuttleShelter_A_Decor_",
		growSeconds = 2,
	} :: NewStartTypes.ArchModelSpec,
	-- 8 lumières au plus (7 dans l'arche + 1 dans l'abri), fiche de l'arche ; allumées la nuit seulement
	-- (LightingController.LightAllowed), couche montrée.
	ArchLights = {
		{ layer = "PillarLanterns", marker = "Lantern_Left", kind = "Point", range = 10, brightness = 1 },
		{ layer = "PillarLanterns", marker = "Lantern_Right", kind = "Point", range = 10, brightness = 1 },
		{ layer = "Garlands", marker = "Garland_Left", kind = "Point", range = 8, brightness = 0.5 },
		{ layer = "Garlands", marker = "Garland_Right", kind = "Point", range = 8, brightness = 0.5 },
		{ layer = "StopShelter", marker = "Lights_1", kind = "Point", range = 10, brightness = 0.8, inShelter = true },
		{ layer = "LitSign", marker = "SignUp", kind = "Spot", range = 14, brightness = 1.2 },
		{ layer = "DecoratedFirs", marker = "Firs", kind = "Point", range = 8, brightness = 0.6 },
		{ layer = "NightGlow", marker = "Glow", kind = "Point", range = 18, brightness = 0.6 },
	} :: { NewStartTypes.ArchLight },

	-- ===== Lot 2 : décor fixe de la place et du quai (fiches import-debut-place / -navette, 2026-12-11) =====
	-- La buvette (MET_Place_Buvette_A) n'est PAS posée ici : c'est un achat (plaque, lot 4 ; prix DEC-143 9 000 €).
	PlaceDecor = {
		-- Créateur (2026-12-12, après la navette en Play ; suite de DEC-165) : le quai MET_Place_ShuttleQuay_A (trottoir
		-- pavé, bordure, bande jaune, bornes, chaussée) n'est PLUS posé ; l'abri seul sert d'arrêt. Le modèle reste dans
		-- MET_Assets (rien n'est détruit). L'abri est posé sur la neige à son ancien repère `Shelter` du quai (8 ; -115),
		-- cran 0 (façade vers la voie, -Z), à la hauteur du sol (BuildGeometry.ObjectCFrame : à niveau, sans pente).
		{
			id = "Shelter",
			asset = "Place/MET_Place_ShuttleShelter_A",
			at = v(8, -115),
			rot = 0,
		},
		{
			id = "BigTree",
			asset = "Place/MET_Place_BigTree_A",
			at = v(20, -60),
			rot = 0,
			lampKind = true,
			light = { marker = "Star", range = 14, brightness = 0.8 },
		},
		-- Côté ouvert du feu (+X local) tourné vers le sapin : cran 22 (-30°, sapin à +23° de +X vu du feu).
		{
			id = "Campfire",
			asset = "Place/MET_Place_Campfire_A",
			at = v(13, -63),
			rot = 22,
			lampKind = true,
			light = { marker = "Fire", range = 16, brightness = 1 }, -- flammes et fumée : Controllers/ArchController
		},
	} :: { NewStartTypes.PlaceDecor },

	-- ===== Lot 4 : emplacements AJOUTÉS (drapeau allumé seulement ; identifiants SAUVEGARDÉS dans `spot` d'un bâtiment) =====
	-- Location collée à gauche du guichet (plan précis §2.1, point 13) ; buvette de la place (DEC-141 : une plaque simple,
	-- genre MulledWineStand de la famille Shop, prix NewStartEconomy.BuvettePrice) avec le modèle de l'Art
	-- MET_Place_Buvette_A (25,4 × 16,8 studs, fiche import-debut-place) au lieu du stand de vin chaud. Taille en studs
	-- (L le long de la façade × P), `rot` = cran.
	Emplacements = {
		{ id = "Rental_N", family = "Rental", at = v(36, -36), rot = 0, size = v(32, 26) },
		-- Test PS5 du 2026-12-14 : plaque d'achat devant la buvette, côté place (elle était sous le comptoir).
		{ id = "Shop_N", family = "Shop", at = v(-7, -60), rot = 18, size = v(26, 18), plaqueAhead = 0.4 },
	} :: { NewStartTypes.ExtraEmplacement },
	-- Modèle propre à un emplacement ajouté (genre attendu, chemin dans MET_Assets).
	SpotModels = {
		Shop_N = { kind = "MulledWineStand", asset = "Place/MET_Place_Buvette_A" },
	} :: { [string]: NewStartTypes.SpotModel },

	-- Lina au volant de la dameuse : cachée avant ce chapitre (NOUVEAU_DEBUT_TEXTES §5 Q3 ; GroomerFxController).
	LinaDriverFromChapter = 7,

	-- Tour du joueur à sens unique (DEC-137 point 1, plan précis §2.3 ; spec docs/ui/NOUVEAU_DEBUT_INTERFACE.md §1) :
	-- les empreintes de la Lueur (UI/PadGuide) suivent ce tour quand le joueur ET la cible sont sur la place
	-- (Utilities/PlazaLoopRules). Points de passage en mètres, dans le sens du tour : plaque skieurs de l'arche, devant
	-- le café (à gauche), entre la location et le guichet, derrière le guichet (tapis), gare aval du téléski, devant la
	-- buvette (à droite), retour à l'arche. ≈ 153 m, ≈ 19 s à 8 m/s. Affichage seulement (aucune règle de jeu).
	PlayerLoop = {
		points = {
			v(5.9, -79), -- plaque skieurs (Layout.skiersPad)
			v(40, -60), -- devant le café (façade à x ≈ 43,8)
			v(28, -44), -- entre la location (x ≥ 29,6) et le guichet (x ≤ 26), devant
			v(28, -33), -- même passage, derrière
			v(20, -33), -- tapis du guichet (Layout.counterMat, 1 m plus loin)
			v(20, -21), -- devant la gare aval (Layout.liftLine.bottom, 5 m avant)
			v(1, -60), -- devant la buvette (façade à x ≈ -3,4)
		},
		nearMeters = 14, -- joueur ou cible à plus de 14 m du tour : empreintes en ligne droite (comme avant)
		-- Sens unique, sauf si le chemin à rebours est au plus cette part du chemin dans le sens du tour (guichet -> café :
		-- 36 m à rebours contre 123 m dans le sens ; le simulateur garde le café à 0:57). 0 = sens unique strict.
		backwardShare = 0.5,
		reachedMeters = 3.5, -- point de passage atteint : on vise le suivant (au-delà des 3 m où PadGuide efface les pas)
		-- Pli du tour (QA 2026-12-12, I-3) : le retour gare aval -> buvette passe à 5,3 m du tapis du guichet ; à moins
		-- de 5 m de cette autre partie du tour, le joueur s'y rattache si le chemin est 2 fois plus court
		-- (Utilities/PlazaLoopRules). Ne change ni les points ni la longueur du tour.
		foldMeters = 5,
	} :: NewStartTypes.PlayerLoopSpec,

	-- ===== Lot 11 : chalet dans l'arbre (fiche import-chalet-arbre-2026-12-11 ; accord d'import du créateur) =====
	-- A en lisière gauche (bande plate entre la marge de la piste et la crête), B côté Lac (bord droit du front de
	-- neige) ; Treehouse_B en réserve (A bis de la fiche), gardé pour les profils qui l'ont déjà choisi.
	TreeChalet = {
		sites = {
			{ id = "Treehouse_A", x = -160, z = 112, rot = 18, model = "A" },
			{ id = "Treehouse_B", x = -160, z = 140, rot = 18, model = "A" },
			{ id = "Treehouse_C", x = 152, z = -60, rot = 6, model = "B" },
		},
		offered = { 1, 3 },
		sizeStuds = v(47, 47),
		variant = "Light",
		grove = {
			clearRadiusStuds = 30,
			-- Couronne de 10 sapins entre 32 et 48 studs, plus serrés derrière (+Z local, côté crête) ; aucun devant
			-- l'escalier (-Z local, x > 0 : chemin).
			ring = {
				v(-36, -18),
				v(-42, 4),
				v(-34, 26),
				v(-14, 40),
				v(6, 44),
				v(22, 38),
				v(36, 24),
				v(44, 2),
				v(38, -20),
				v(-20, -34),
			},
			ringAssets = { "Vegetation/MET_Tree_Fir_L", "Vegetation/MET_Tree_FirSnow_A", "Vegetation/MET_Tree_Fir_S" },
			pathLengthStuds = 30,
			pathWidthStuds = 8,
			-- Lampadaire alpin du kit de la rue (importé le 2026-12-09) ; repli : poteau gris (V1Service).
			lanternAsset = "KitStreet/MET_KitStreet_Lamp_Alpine",
		},
	} :: NewStartTypes.TreeChaletSpec,
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

NewStart.Arch.shuttle = NewStart.Shuttle.steps

return deepFreeze(NewStart)
