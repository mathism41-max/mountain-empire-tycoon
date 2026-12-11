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

	-- Demi-largeur des allées étroites (m) ; les autres : ValleyTemplate.AlleyHalfWidth.
	AlleyHalfWidths = { N1b = 2.5, N1c = 2.5, N1d = 2.5, N4a = 2.5, N4b = 2.5 } :: NewStartTypes.AlleyWidths,

	-- Vestige déplacé : la vieille buvette d'Émile (réparée en café, CafeCrepes) passe de (60 ; -70) cran 0 à
	-- (47 ; -60) cran 6 (façade vers la place). Même identifiant, même modèle.
	Heritage = {
		Buvette = { x = 47, z = -60, rotDeg = 90, repairRot = 6 },
	} :: { [string]: NewStartTypes.HeritageMove },

	-- Décors fixes de l'arbre qui suivent leur objet (plan précis §8) : accueil autour du guichet (+22 m en z),
	-- restauration autour du café (tournée d'un quart de tour, façade vers la place). Les décors de la location
	-- (SER02, SER08) restent à Rental_A tant que la location n'a pas sa nouvelle place (lot 4).
	VisualShifts = {
		{ name = "Counter", from = v(20, -60), to = v(20, -38), radius = 15, turnSteps = 0 },
		{ name = "Cafe", from = v(60, -70), to = v(47, -60), radius = 25, turnSteps = 6 },
	} :: { NewStartTypes.VisualShift },

	-- Navette (planche 224, plan précis §5.2) : affichage seulement (Controllers/ShuttleStopController). Modèles de
	-- l'Art (MET_Debut_Shuttle_*) quand ils seront importés ; d'ici là, véhicules existants (fallback).
	Shuttle = {
		steps = {
			{
				size = "Minibus",
				fromLevel = 0,
				asset = "Debut/MET_Debut_Shuttle_Minibus",
				fallback = { "Tree/MET_Tree_Minibus" },
				seats = 8,
			},
			{
				size = "Coach",
				fromLevel = 4,
				asset = "Debut/MET_Debut_Shuttle_Coach",
				fallback = { "Tree/MET_Tree_Coach", "Tree/MET_Tree_ShuttleBus" },
				seats = 12,
			},
			{
				size = "RackTrain",
				fromLevel = 9,
				asset = "Debut/MET_Debut_Shuttle_RackTrain",
				fallback = { "Village/MET_Village_Train_Loco", "Tree/MET_Tree_Coach" },
				seats = 16,
			},
		},
		intervalSeconds = 45,
		trackFromLevel = 9, -- Studio Director (2026-12-11) : rails visibles seulement avec le petit train
		trackFrom = v(-10, -118),
		trackTo = v(60, -118),
		laneZ = -118,
		approachMeters = 70,
		stopSeconds = 8,
		speedMetersPerSecond = 9,
	} :: NewStartTypes.ShuttleDisplay,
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

return deepFreeze(NewStart)
