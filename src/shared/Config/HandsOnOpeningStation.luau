--!strict
-- HandsOnOpeningStation (Config) : décor du plan large de l'ouverture (« La station de Marcel… autrefois pleine de vie. ») : modèles posés, remontée, skieurs, tout en mètres du repère de la vallée. Propriétaire : lead-luau-developer.
--
-- PROVISOIRE : à refaire après la refonte de la vallée. Tout est ici (modèle, place, orientation) ; le module qui
-- pose ce décor (client/Cinematic/HandsOnOpeningStation) n'a aucune position en dur. Cadre de la caméra :
-- Config/HandsOnOpening.StationView (réglable en direct : MET_Debug « HandsOnStation »).
-- Repère : celui de Config/NewStart (x vers la GAUCHE du joueur qui regarde la montagne, z vers la montagne) ;
-- `rot` = cran de 15° (façade vers -z à 0, vers -x à 6, vers +x à 18).
-- Seulement des modèles DÉJÀ dans ReplicatedStorage.MET_Assets ; un modèle absent est sauté (une ligne au journal).
-- L'ordre compte : au-delà de MaxInstances, la suite de la liste n'est pas posée (le moins important est à la fin).

export type Item = {
	model: string, -- "<Dossier>/<Nom>" sous MET_Assets
	x: number,
	z: number,
	rot: number,
	shadow: boolean?, -- ombre portée (grands volumes seulement)
	skipNear: number?, -- mètres : sauté si un vrai objet de la station du joueur est déjà là (nil = toujours posé)
}

export type Figures = {
	models: { string }, -- figurants fixes (repris à tour de rôle)
	path: { Vector2 }, -- tracé descendu, en mètres
	count: number,
	speed: number, -- mètres / s
	from: number, -- mètres le long du tracé : place du 1er au départ du plan
	to: number, -- et du dernier (assez loin de la fin : aucun ne disparaît à l'image)
	weave: number?, -- mètres : largeur des virages
	wave: number?, -- mètres : longueur d'un virage complet
}

export type StationConfig = {
	MaxInstances: number,
	StepItems: number, -- objets posés par image pendant le noir (pas de gel)
	PreloadSeconds: number, -- attente au plus du chargement des modèles, pendant le noir
	HideNames: { string }, -- dossiers ou modèles de la vallée cachés pendant le plan (ruine, vestiges) ; absents : rien
	Buildings: { Item },
	Dressing: { Item },
	Lift: {
		bottom: Vector2, -- repli si la ligne fixe (NewStartLayout.LiftLine) manque
		top: Vector2,
		pylon: string,
		stationBottom: string,
		stationTop: string,
		pylons: number,
		cableHeight: number, -- studs au-dessus du sol, aux pylônes
		stationCableHeight: number,
		cableSide: number, -- studs : demi-écart des deux câbles
		barHeight: number, -- studs : barre derrière le skieur
		cableColor: Color3,
		barColor: Color3,
	},
	Riders: { models: { string }, count: number, speed: number, from: number, to: number },
	Slope: Figures,
	-- Skieurs R15 (les mêmes que ceux du plan sur Marcel), au plus près de la caméra.
	Front: { path: { Vector2 }, speed: number, from: number, to: number, weave: number?, wave: number? },
}

local SKIERS = { "Characters/MET_NPC_Skier_A", "Characters/MET_NPC_Expert_A", "Characters/MET_NPC_Child_A" }

local function item(
	model: string,
	x: number,
	z: number,
	rot: number,
	extra: { shadow: boolean?, skipNear: number? }?
): Item
	return {
		model = model,
		x = x,
		z = z,
		rot = rot,
		shadow = if extra then extra.shadow else nil,
		skipNear = if extra then extra.skipNear else nil,
	}
end

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

local HandsOnOpeningStation: StationConfig = deepFreeze({
	MaxInstances = 400,
	StepItems = 3,
	PreloadSeconds = 2.5,
	-- « HeritageRuin » : vieux téléski abîmé de la ligne fixe ; « Heritage » : dossier des vestiges de la station.
	HideNames = { "HeritageRuin", "Heritage" },
	Buildings = {
		-- Places réelles du nouveau début (Config/NewStart) : café, location, buvette.
		item("Buildings/MET_Building_Cafe_L2", 47, -60, 6, { shadow = true, skipNear = 6 }),
		item("Buildings/MET_Building_Rental_L2_V2", 36, -36, 0, { shadow = true, skipNear = 6 }),
		-- Chalets autour du front de neige.
		item("Village/MET_Village_Lodge", 68, -30, 2, { shadow = true, skipNear = 8 }),
		item("Village/MET_Village_Cafe", -3, -4, 21, { shadow = true, skipNear = 8 }),
	},
	Dressing = {
		item("Vegetation/MET_Tree_FirSnow_A", 60, 6, 0, { shadow = true }),
		item("Vegetation/MET_Tree_FirSnow_A", -62, -12, 5, { shadow = true }),
		item("Vegetation/MET_Tree_FirSnow_A", 84, -14, 9, { shadow = true }),
		item("Vegetation/MET_Tree_FirSnow_A", -46, 10, 14, { shadow = true }),
		item("Decor/MET_Decor_Lamp_A", 31, -52, 0),
		item("Decor/MET_Decor_Lamp_A", 6, -50, 0),
		item("Decor/MET_Decor_Lamp_A", 33, -72, 0),
		-- Du monde sur la place (cadre réglé à l'œil le 18/12) : file au guichet, terrasse, petits groupes qui parlent.
		item("Characters/MET_NPC_Tourist_A", 23, -42, 9),
		item("Characters/MET_NPC_Skier_A", 24.6, -41, 18),
		item("Characters/MET_NPC_Child_A", 23.4, -40.2, 3),
		item("Characters/MET_NPC_Tourist_A", 33, -45, 6),
		item("Characters/MET_NPC_Expert_A", 34.6, -44.2, 18),
		item("Characters/MET_NPC_Tourist_A", 41, -52, 18),
		item("Characters/MET_NPC_Child_A", 40, -57, 14),
		item("Characters/MET_NPC_Skier_A", 30, -38.5, 10),
		item("Characters/MET_NPC_Tourist_A", 18, -33, 12),
		item("Characters/MET_NPC_Skier_A", 16.8, -32, 12),
		item("Characters/MET_NPC_Child_A", 15.6, -31, 13),
		item("Characters/MET_NPC_Expert_A", 4, -22, 20),
		item("Characters/MET_NPC_Tourist_A", 5.4, -21, 8),
		-- Chalet dans l'arbre à sa vraie place (Config/NewStart, 2e site), au loin à gauche.
		item("TreeChalet/MET_TreeChalet_A_Tree", 150, 120, 6),
		item("TreeChalet/MET_TreeChalet_A_Cabin_Light", 150, 120, 6),
	},
	Lift = {
		bottom = Vector2.new(20, -16),
		top = Vector2.new(44, 300),
		pylon = "Lift/MET_Lift_Pylon_A_Look1",
		stationBottom = "Lift/MET_Lift_StationBottom_A_Look1",
		stationTop = "Lift/MET_Lift_StationTop_A_Look1",
		pylons = 6,
		cableHeight = 12,
		stationCableHeight = 8,
		cableSide = 2.5,
		barHeight = 2.6,
		cableColor = Color3.fromHex("3A3A40"),
		barColor = Color3.fromHex("C8282E"),
	},
	Riders = { models = SKIERS, count = 5, speed = 4, from = 12, to = 150 },
	Slope = {
		models = SKIERS,
		path = { Vector2.new(18, 300), Vector2.new(-40, 200), Vector2.new(-20, 100), Vector2.new(4, 8) }, -- piste conseillée
		count = 10,
		speed = 11,
		from = 60,
		to = 235,
		weave = 6,
		wave = 34,
	},
	Front = {
		-- Ils descendent entre la remontée et le café, puis glissent sur la place, devant la caméra.
		path = {
			Vector2.new(-6, 60),
			Vector2.new(8, 16),
			Vector2.new(11, -18),
			Vector2.new(19, -44),
			Vector2.new(34, -56),
		},
		speed = 8,
		from = 22,
		to = 76,
		weave = 2,
		wave = 26,
	},
} :: StationConfig)

return HandsOnOpeningStation
