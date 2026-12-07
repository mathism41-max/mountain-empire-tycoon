--!strict
-- DistantView (Config) : rendu lointain côté client (brume selon le préréglage graphique, relèvement du ruban des pistes vu de loin). Propriétaire : lead-luau-developer.
-- Affichage seulement : rien ici n'a d'effet sur la simulation, l'économie ou la construction (les visiteurs et les
-- revenus ne dépendent jamais de ce qui est chargé ou dessiné chez le client). Règles pures : Utilities/DistantViewRules
-- (tests/unit/DistantView.spec). Appliqué par Controllers/DistantViewController. docs/TechnicalArchitecture.md §8 nonies.
--
-- Mesures du Studio Director (MET_Sandbox, Play, vallée 1, 2026-12-07, docs/reports/rendu-lointain/) : le moteur ne
-- dessine plus le terrain au-delà de ≈ 700 studs en qualité Roblox basse (tout disparaît : piste, téléski, sapins,
-- horizon) et ≈ 1 400-1 500 studs en qualité maximale. L'Atmosphere d'origine (Density 0,32, Offset 0,3, Haze 1,
-- Glare 0,25) cache la coupure en qualité haute mais aussi les montagnes d'horizon.
--
-- Brume : un profil par niveau de distance (Types/Settings Enums.Distance : Short 0, Medium 1, Long 2, Max 3, soit
-- les préréglages Bas, Moyen, Élevé, Ultra). Le niveau appliqué est le PLUS BAS de (a) la distance du préréglage du
-- joueur (Personnalisé : son réglage « décor lointain » ; Mode performance : Bas) et (b) ce que le moteur dessine
-- vraiment, lu dans le niveau graphique Roblox (QualityCaps ; « Automatique » = AutomaticLevel, prudent). Un joueur
-- en Ultra avec Roblox réglé à 2 a donc la brume de Bas : sinon la coupure à 700 studs serait visible.
-- VALEURS PROPOSÉES, NON CALIBRÉES EN JEU : à ajuster par le Studio Director (procédure §8 nonies).
-- Seules Density, Offset, Haze et Glare sont réglées ; Color et Decay restent ceux de l'Art (BuildMountain, §27.4).

export type AtmosphereProfile = {
	Name: string, -- repère lisible (attribut MET_DistantViewProfile de l'Atmosphere, vérification en jeu)
	Density: number, -- 0..1
	Offset: number, -- 0..1
	Haze: number, -- 0..10
	Glare: number, -- 0..10
}

-- Seuil du niveau graphique Roblox (1..10) : niveaux <= MaxQuality -> Level (Enums.Distance).
export type QualityCap = { MaxQuality: number, Level: number }

-- Relèvement du ruban : à partir de FromDistance studs de la caméra, le dessus du ruban monte de Lift studs.
export type RibbonBand = { FromDistance: number, Lift: number }

export type DistantViewConfig = {
	ApplyAtmosphere: boolean,
	Profiles: { AtmosphereProfile }, -- indice = niveau de distance + 1 (Short, Medium, Long, Max)
	QualityCaps: { QualityCap }, -- croissants ; couvrent 1..10
	AutomaticLevel: number, -- niveau Roblox « Automatique » (valeur prudente intermédiaire)
	CleanRadius: number, -- studs autour du joueur qui doivent rester nets (critère de calibrage, information)
	RibbonLift: boolean,
	RibbonBands: { RibbonBand }, -- croissants, le premier à 0 studs
	RibbonHysteresis: number, -- studs : on ne redescend d'une bande qu'à FromDistance - RibbonHysteresis
	RibbonCheckInterval: number, -- secondes entre deux passes du contrôleur
	RibbonTag: string, -- tag CollectionService posé par TrackModels sur les bandes et les bourrelets du ruban
}

local DistantView: DistantViewConfig = table.freeze({
	ApplyAtmosphere = true,
	Profiles = table.freeze({
		-- Bas : coupure à ≈ 700 studs ; brume forte au-delà de 600, horizon fondu dans le ciel (Offset élevé).
		table.freeze({ Name = "Short", Density = 0.42, Offset = 0.55, Haze = 2.5, Glare = 0.1 }),
		-- Moyen : coupure non mesurée (≈ 1 000 studs supposés) ; aussi la valeur du niveau Roblox « Automatique ».
		table.freeze({ Name = "Medium", Density = 0.36, Offset = 0.4, Haze = 1.6, Glare = 0.2 }),
		-- Élevé : coupure à ≈ 1 400 studs ; un peu plus clair que la lumière d'origine (0,32 / 0,3 / 1 / 0,25).
		table.freeze({ Name = "Long", Density = 0.3, Offset = 0.28, Haze = 1, Glare = 0.25 }),
		-- Ultra : clair, l'horizon reste visible ; la coupure du terrain doit être couverte par la silhouette du massif.
		table.freeze({ Name = "Max", Density = 0.24, Offset = 0.15, Haze = 0.4, Glare = 0.3 }),
	}),
	-- Correspondance de SETTINGS_SPEC §2 (1 à 3 Bas, 4 à 6 Moyen, 7 à 8 Élevé, 9 à 10 Ultra).
	QualityCaps = table.freeze({
		table.freeze({ MaxQuality = 3, Level = 0 }),
		table.freeze({ MaxQuality = 6, Level = 1 }),
		table.freeze({ MaxQuality = 8, Level = 2 }),
		table.freeze({ MaxQuality = 10, Level = 3 }),
	}),
	AutomaticLevel = 1,
	CleanRadius = 600,
	-- Ruban des pistes (TrackModels : dessus à 0,1-0,25 stud au-dessus de la neige, 0,6 d'épaisseur). Au loin, le
	-- terrain simplifié du moteur peut passer au-dessus (bandes avalées) et le ruban scintille (profondeur). Le client
	-- relève le dessus de Lift studs en épaississant la bande vers le haut (le dessous ne bouge pas : jamais de jour) ;
	-- à 1 000 studs, 3 studs font ≈ 0,17°, invisible. Valeurs PROPOSÉES, non mesurées.
	RibbonLift = true,
	RibbonBands = table.freeze({
		table.freeze({ FromDistance = 0, Lift = 0 }),
		table.freeze({ FromDistance = 250, Lift = 0.75 }),
		table.freeze({ FromDistance = 550, Lift = 1.5 }),
		table.freeze({ FromDistance = 900, Lift = 3 }),
	}),
	RibbonHysteresis = 30,
	RibbonCheckInterval = 0.5,
	RibbonTag = "MET_SlopeRibbon",
})

return DistantView
