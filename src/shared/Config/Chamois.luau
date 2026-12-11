--!strict
-- Chamois (Config) : groupe de 4 chamois sur leur crête (lot Lead « monde vivant 2 », 2026-12-10, approuvé par le créateur ; DEC-103) : emplacement de la crête, distances d'alerte et de fuite, vitesse, retour, poudre de neige, animations à publier. Propriétaire : lead-luau-developer.
--
-- Fiche de l'Art : docs/reports/import-monde-vivant-2026-12-10.md §1 et §2 (modèles MET_Animal_ChamoisLive et
-- MET_Animal_ChamoisCrest, importés dans MET_Sandbox v514). Lu par Controllers/ChamoisController (CLIENT seulement :
-- aucune Remote, rien côté serveur, rien de sauvegardé) et Utilities/ChamoisRules (règles pures, tests/unit/
-- LivingWorld2.spec). Éteint tant que Config/Features.Chamois = false.
--
-- Emplacement (finitions du 2026-12-11, remplace la place provisoire (170 ; 240)) : liste ORDONNÉE de candidats
-- `Crests`, en MÈTRES dans le repère LOCAL de la vallée du joueur (comme Config/Wildlife ; identiques dans les 6
-- vallées, DEC-011), hauteur par rayon sur le Terrain. `rot` = cran 0..23 (cran 6 : longueur de la crête le long de Z,
-- c'est-à-dire en travers de la pente du flanc droit, face vers le fond de la vallée).
-- Choix (lecture de Config/ValleyTemplate : zones, emplacements, relief ; Config/Heritage ; Config/Wildlife) :
--   - flanc DROIT, juste au-dessus du front de neige : à gauche, la crête (x -165 à -200) est trop étroite et trop
--     raide ; devant (z < -3), la zone Building va jusqu'à x = 150 et il ne reste que le haut du flanc (> 40°) ;
--   - « Foot* » : pied du flanc, en lisière de forêt, au-dessus du couloir du téléski (x 100) : pente ~13-25° (relief
--     sans bruit), à ~140-148 studs du front de neige, ~70 studs du téléski ; « Ridge* » : haut du flanc rocheux
--     (~38 m au-dessus du front de neige), pente ~20-25°, à ~125-148 studs à plat du front de neige, sur la ligne du
--     ciel vue depuis la station ;
--   - tous : hors des pistes, des remontées (zones Slope / Lift + FlatMargin), des emplacements (Groomer_C, Sled_B,
--     Treehouse_C…), des vestiges, du village, du sommet, du Spawn et des autres animaux, avec les marges de
--     Config/Wildlife.ClearanceMeters, et à StationMinStuds..StationMaxStuds (à plat) du front de neige
--     (zone Building) : vérifié pour CHAQUE candidat par tests/unit/LivingWorld2.spec.
-- Contrôle en jeu (ChamoisController, une fois par vallée, ChamoisRules.SiteCheck) : rayons sur le centre, les deux
-- bouts et les deux bords de la crête (sol trouvé, pas d'eau, pente <= CrestMaxSlopeDegrees en long et en travers,
-- pas de bosse ni de creux de plus de CrestMaxBumpStuds, aucune pièce posée dessus), aucun sapin de MET_Map.Forest ni
-- des décors à moins de ObstacleMarginStuds de l'emprise, vue dégagée depuis le point le plus proche du front de
-- neige (StationEyeStuds au-dessus du sol). Le 1er candidat valide est gardé ; sol pas encore chargé : nouvel essai
-- (au plus SiteWaitTries fois) ; aucun valide : pas de chamois dans cette vallée (diagnostic ChamoisSite, un seul
-- avertissement). La forêt est posée en coordonnées MONDE (Utilities/ForestRules) : elle diffère d'une vallée à
-- l'autre, d'où plusieurs candidats éloignés les uns des autres.

export type ChamoisClips = {
	Graze: number, -- identifiant NUMÉRIQUE de l'animation publiée ; 0 = pas encore publiée (repli par le code)
	Alert: number,
	Flee: number,
}

-- Repli sans animation publiée (fiche §1.4) : angles en DEGRÉS, tangage autour de X (> 0 : le nez ou le sabot monte
-- vers l'avant). Fuite : bonds simples (corps qui monte, pattes avant et arrière en opposition), sans recalcul des appuis.
export type FallbackPoses = {
	GrazeNeck: number,
	GrazeHead: number,
	GrazeNeckSway: number, -- ± sur GrazeCycle s
	GrazeBite: number, -- tête, à chaque coup de dents
	GrazeCycle: number,
	GrazeBites: { number }, -- instants des coups de dents dans le cycle (s)
	AlertNeck: number,
	AlertHead: number,
	AlertRoot: number,
	AlertYaw: number, -- lacet de la tête ±
	AlertYawNeckShare: number,
	AlertYawHeadShare: number,
	AlertCycle: number,
	FleeCycle: number, -- s par bond à 17,9 studs/s
	FleeHop: number, -- studs : hauteur du bond
	FleePitch: number, -- tangage du corps ±
	FleeFront: number, -- pattes avant ±
	FleeHind: number, -- pattes arrière ±
	FleeHock: number, -- jarrets repliés au plus
	FleeNeck: number,
	FleeHead: number,
	FleeHoofFrontAt: number, -- part du cycle (0..1) où la patte avant touche
	BlendRate: number, -- 1/s : vitesse de passage d'une pose à l'autre
}

export type CrestSpot = { id: string, x: number, z: number, rot: number }

export type ChamoisConfig = {
	AssetsFolder: string,
	AnimalsFolder: string,
	ChamoisModel: string,
	CrestModel: string,
	MarkersName: string, -- Part de la crête qui porte les Attachments Chamois1..4
	MarkerPrefix: string,
	HerdSize: number,
	LocalFolderName: string,
	Crests: { CrestSpot }, -- candidats, dans l'ordre de préférence
	CrestHalfLengthStuds: number, -- demi-longueur de la crête le long de l'arête (axe X du modèle)
	CrestHalfWidthStuds: number, -- demi-largeur de la crête en travers de l'arête (enfoncement sur une pente)
	CrestMaxSlopeDegrees: number, -- pente au plus (centre, en long et en travers) : au-delà, la crête flotterait
	CrestMaxBumpStuds: number, -- écart au plus entre le centre et la moyenne des bouts / des bords (bosse, creux)
	ObstacleMarginStuds: number, -- aucun sapin ni pièce à moins de cette marge de l'emprise
	StationEyeStuds: number, -- vue dégagée depuis ce point au-dessus du sol du front de neige
	StationMinStuds: number, -- distance À PLAT au front de neige (zone Building) : au moins (test)
	StationMaxStuds: number, -- au plus (test)
	SiteWaitTries: number, -- sol pas encore chargé (streaming) : nouvel essai, au plus ce nombre de fois
	CrestBaseSinkStuds: number,
	CrestMaxSinkStuds: number,
	CrestMaxTiltDegrees: number, -- la crête suit la pente au plus de cet angle (le reste : enfoncement)
	RayHeightStuds: number,
	SpawnStuds: number, -- caméra à moins : crête et groupe posés
	DespawnStuds: number, -- caméra au-delà : retirés
	AnimateStuds: number, -- au-delà (caméra ET joueur) : pose figée, aucune piste, aucun calcul par image
	AlertStuds: number,
	AlertHysteresisStuds: number,
	FleeStuds: number,
	RunStuds: number, -- studs/s : le joueur « court » (marche 20, course 32 : Config/Movement)
	FleeSpeed: number, -- studs/s (fiche §1.2 : Flee à vitesse 1)
	FleeClipSpeed: number, -- studs/s de Flee à vitesse 1 (AdjustSpeed(v / FleeClipSpeed))
	UphillBias: number, -- part de l'amont dans la direction de fuite
	FleeSpreadDegrees: number, -- écart au hasard de chaque chamois
	FleeStaggerSeconds: number, -- départ décalé au plus de ce temps (le guetteur d'abord)
	VanishStuds: number, -- distance au joueur où un chamois en fuite disparaît
	MaxFleeSeconds: number, -- au-delà : le groupe est parti, même s'il est encore visible
	GroundRate: number, -- 1/s : rattrapage de la hauteur du sol (saut de la roche vers la neige)
	TurnRate: number, -- 1/s : demi-tour vers la direction de fuite
	ReturnSeconds: number, -- retour sur la crête environ ce temps après le départ
	ReturnJitterSeconds: number,
	ReturnClearStuds: number, -- pas de retour si le joueur est plus près de la crête
	ReturnRetrySeconds: number,
	AppearSeconds: number, -- fondu d'apparition au retour
	StartleSeconds: number, -- « Réduire les mouvements » : alerte tenue avant de s'effacer
	FadeSeconds: number, -- « Réduire les mouvements » : effacement (transparence)
	FadeAlert: number,
	FadeFlee: number,
	Clips: ChamoisClips,
	LoadTimeoutSeconds: number,
	Poses: FallbackPoses,
	PuffFull: number, -- particules par sabot (niveau Full) ; Reduced et Off : aucune
	SoundId: string, -- son de sabot (toc feutré dans la neige, déjà dans le projet) ; "" = silence
	SoundVolume: number,
	SoundPitch: number,
	SoundRollOff: number,
	SoundGapSeconds: number, -- un son au plus toutes les … s (tout le groupe)
	CheckSeconds: number, -- mesures de distance (hors fuite) : aucune boucle par image loin des chamois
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

local Chamois: ChamoisConfig = deepFreeze({
	AssetsFolder = "MET_Assets",
	AnimalsFolder = "Animals",
	ChamoisModel = "MET_Animal_ChamoisLive",
	CrestModel = "MET_Animal_ChamoisCrest",
	MarkersName = "Markers",
	MarkerPrefix = "Chamois",
	HerdSize = 4,
	LocalFolderName = "MET_ChamoisHerd",
	-- Voir l'en-tête (finitions du 2026-12-11). Pentes indiquées : relief du gabarit sans bruit (le bruit ajoute
	-- jusqu'à ±9 m : d'où le contrôle en jeu et plusieurs candidats).
	Crests = {
		{ id = "FootA", x = 128, z = 55, rot = 6 }, -- pied du flanc droit, lisière, ~16°, 142 studs du front de neige
		{ id = "RidgeA", x = 188, z = 34, rot = 6 }, -- haut du flanc, rochers, ~24°, 133 studs
		{ id = "RidgeB", x = 186, z = 42, rot = 6 }, -- ~25°, 144 studs
		{ id = "RidgeC", x = 190, z = 26, rot = 6 }, -- ~25°, 124 studs
		{ id = "FootB", x = 134, z = 57, rot = 6 }, -- pied du flanc, un peu plus haut, ~25°, 148 studs
	},
	CrestHalfLengthStuds = 21.7, -- 43,41 / 2
	CrestHalfWidthStuds = 7.7, -- 15,36 / 2
	CrestBaseSinkStuds = 0.6,
	CrestMaxSinkStuds = 3,
	CrestMaxTiltDegrees = 12,
	-- 12° suivis + atan((3 - 0,6) / 7,7) = 17,3° rattrapés par l'enfoncement : 29° au plus sans jour sous la crête.
	CrestMaxSlopeDegrees = 29,
	CrestMaxBumpStuds = 3,
	ObstacleMarginStuds = 4,
	StationEyeStuds = 6,
	StationMinStuds = 60,
	StationMaxStuds = 150,
	SiteWaitTries = 20,
	RayHeightStuds = 600,
	SpawnStuds = 420,
	DespawnStuds = 480,
	AnimateStuds = 120,
	AlertStuds = 35,
	AlertHysteresisStuds = 5,
	FleeStuds = 18,
	RunStuds = 26,
	FleeSpeed = 17.9,
	FleeClipSpeed = 17.9,
	UphillBias = 0.6,
	FleeSpreadDegrees = 12,
	FleeStaggerSeconds = 0.35,
	VanishStuds = 120,
	MaxFleeSeconds = 12,
	GroundRate = 7,
	TurnRate = 10,
	ReturnSeconds = 60,
	ReturnJitterSeconds = 10,
	ReturnClearStuds = 60,
	ReturnRetrySeconds = 5,
	AppearSeconds = 0.8,
	StartleSeconds = 1,
	FadeSeconds = 0.6,
	FadeAlert = 0.25,
	FadeFlee = 0.1,
	-- Publiées le 2026-12-10 (Approved). 0 = repli par le code (Utilities/ChamoisRules.Pose).
	Clips = {
		Graze = 116194927942558, -- MET_Anim_ChamoisLive_Graze (4 s, boucle, Idle ; marqueur Bite)
		Alert = 100843688701302, -- MET_Anim_ChamoisLive_Alert (3 s, boucle, Movement ; marqueur Whistle)
		Flee = 89884117351421, -- MET_Anim_ChamoisLive_Flee (0,8 s, boucle, Action ; marqueurs HoofHind, HoofFront)
	},
	LoadTimeoutSeconds = 8,
	Poses = {
		GrazeNeck = -111.3,
		GrazeHead = 66.3,
		GrazeNeckSway = 3,
		GrazeBite = -5,
		GrazeCycle = 4,
		GrazeBites = { 0.5, 1.2, 1.9 },
		AlertNeck = 21,
		AlertHead = 12,
		AlertRoot = 2.5,
		AlertYaw = 30,
		AlertYawNeckShare = 0.35,
		AlertYawHeadShare = 0.55,
		AlertCycle = 3,
		FleeCycle = 0.8,
		FleeHop = 0.47,
		FleePitch = 8,
		FleeFront = 28,
		FleeHind = 26,
		FleeHock = 22,
		FleeNeck = 12,
		FleeHead = -4,
		FleeHoofFrontAt = 0.46,
		BlendRate = 9,
	},
	PuffFull = 5,
	-- « Snowball Hits Lands » (ProSoundEffects, gratuit, déjà dans UI/FeedbackSounds.Place). Aucun sifflement ni bruit
	-- d'herbe libre dans le projet : pas de son pour Whistle et Bite (consigne du Studio Director).
	SoundId = "rbxassetid://9119310905",
	SoundVolume = 0.18,
	SoundPitch = 1.45,
	SoundRollOff = 70,
	SoundGapSeconds = 0.12,
	CheckSeconds = 0.25,
} :: ChamoisConfig)

assert(Chamois.FleeStuds < Chamois.AlertStuds, "[Config.Chamois] FleeStuds < AlertStuds")
assert(Chamois.SpawnStuds < Chamois.DespawnStuds, "[Config.Chamois] SpawnStuds < DespawnStuds")
assert(Chamois.AnimateStuds <= Chamois.SpawnStuds, "[Config.Chamois] AnimateStuds <= SpawnStuds")
assert(#Chamois.Crests > 0, "[Config.Chamois] au moins un emplacement de crête")
for _, spot in Chamois.Crests do
	assert(spot.rot >= 0 and spot.rot <= 23 and spot.rot % 1 == 0, `[Config.Chamois] {spot.id} : cran 0..23`)
end
assert(Chamois.StationMinStuds < Chamois.StationMaxStuds, "[Config.Chamois] StationMinStuds < StationMaxStuds")
for name, id in Chamois.Clips :: { [string]: number } do
	assert(id >= 0 and id % 1 == 0, `[Config.Chamois] clip {name} : identifiant entier >= 0`)
end

return Chamois
