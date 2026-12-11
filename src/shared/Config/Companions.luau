--!strict
-- Companions (Config) : modèles animés des compagnons qui suivent leur joueur (MET_Assets.Companions, import du 2026-12-09) et du chien de l'attelage (MET_Assets.Glisse), objets de la collection qui les montrent, allures et détail par distance. Propriétaire : lead-luau-developer.
-- Affichage seulement (DEC-099) : aucun bonus, aucun argent. Le serveur publie le nom du modèle (attribut Player
-- Companion, Services/CompanionService) ; chaque client montre une copie locale (Controllers/CompanionController).
-- Chien de Steve (DEC-147, importé le 2026-12-11, fiche import-heritage-steve) : montré quand le joueur le porte
-- (attribut LegacyDog), avant l'objet équipé de la collection ; Sit après SitAfterSeconds d'arrêt, Joy à l'ouverture
-- d'un cadeau (attribut DailyStreak qui monte) ; braises et liseré Mythiques (Utilities/RarityFx).
-- Animations (dossier « Animations » de chaque modèle, fiches docs/reports/import-compagnons-2026-12-09.md et
-- import-glisse-2026-12-09.md) : Idle, Walk, Run pour tous, Fly pour le lagopède et la chouette, Joy (une fois).
-- Liste des objets : identifiants de Config/Catalog (liste v6) ; un identifiant absent du catalogue est simplement
-- ignoré (la refonte DEC-100 du catalogue ne casse rien ici).

export type CompanionModel = {
	folder: string, -- dossier de ReplicatedStorage.MET_Assets
	model: string,
	walkStuds: number, -- vitesse (studs/s) à laquelle l'animation Walk est jouée à la vitesse 1
	runStuds: number, -- idem pour Run
	flyer: boolean, -- lagopède, chouette : vole (Fly) quand le joueur va vite
	rarity: string?, -- effets de rareté (Utilities/RarityFx, DEC-149) ; nil : aucun
}

export type CompanionsConfig = {
	Models: { [string]: CompanionModel },
	Items: { [string]: string }, -- identifiant du catalogue -> clé de Models
	-- Héritage de Steve (DEC-147) : rareté du chien porté (attribut Player LegacyDog) -> clé de Models.
	LegacyDog: { [string]: string },
	SitAfterSeconds: number, -- immobile depuis ce temps : Sit (s'il existe) au lieu de Idle
	JoyCooldown: number, -- s : Joy au plus une fois par ce délai (ouverture d'un cadeau)
	DebugChoices: { string }, -- ordre proposé par MET_Debug « Companion »
	-- Suivi : place derrière le joueur (studs, repère du joueur : X droite, Z arrière), vitesse de rattrapage.
	FollowOffset: Vector3,
	CatchUpRate: number, -- 1/s (lissage exponentiel)
	TeleportStuds: number, -- au-delà, le compagnon est reposé directement à sa place
	-- Allures (vitesse du compagnon, studs/s) : Idle sous WalkFrom, Run au-delà de RunFrom ; Fly au-delà de FlyFrom.
	WalkFrom: number,
	RunFrom: number,
	FlyFrom: number,
	FlyHeight: number, -- studs au-dessus du sol en vol
	GaitFadeSeconds: number,
	-- Détail par distance de la caméra (budget PS5) : animé à moins de AnimateStuds ; posé mais figé jusqu'à
	-- ShowStuds ; retiré du monde au-delà.
	AnimateStuds: number,
	ShowStuds: number,
	CheckSeconds: number, -- relecture des attributs et des distances
}

local function companion(model: string, walkStuds: number, runStuds: number, flyer: boolean?): CompanionModel
	return table.freeze({
		folder = "Companions",
		model = model,
		walkStuds = walkStuds,
		runStuds = runStuds,
		flyer = flyer == true,
		rarity = nil,
	})
end

local Companions: CompanionsConfig = table.freeze({
	Models = table.freeze({
		Ptarmigan = companion("MET_Companion_Ptarmigan", 3, 9, true),
		Ermine = companion("MET_Companion_Ermine", 3, 10),
		Marmot = companion("MET_Companion_Marmot", 3, 9),
		Owl = companion("MET_Companion_Owl", 3, 9, true),
		Fox = companion("MET_Companion_Fox", 4, 14),
		EmberChamois = companion("MET_Companion_EmberChamois", 4, 14),
		AuroraWolf = companion("MET_Companion_AuroraWolf", 4, 16),
		-- Chien de l'attelage (traîneau à chiens, glisse) : même suivi, pour vérifier Idle / Walk / Run en jeu avant que
		-- l'attelage soit codé (DEC-099 point 1).
		SledDog = table.freeze({
			folder = "Glisse",
			model = "MET_Animal_SledDog_Run",
			walkStuds = 4,
			runStuds = 16,
			flyer = false,
			rarity = nil,
		}),
		-- Chien de Steve (DEC-147, compagnon Mythique, fiche HS-4) : même chien nordique que l'attelage, Sit et Joy en plus.
		SteveDog = table.freeze({
			folder = "Companions",
			model = "MET_Companion_SteveDog",
			walkStuds = 4,
			runStuds = 16,
			flyer = false,
			rarity = "Mythic",
		}),
	}),
	Items = table.freeze({
		PalPtarmigan = "Ptarmigan",
		PalStoat = "Ermine",
		PalMarmot = "Marmot",
		PalMarmotBeanie = "Marmot",
		PalOwlSnowy = "Owl",
		PalOwlLantern = "Owl",
		PalFoxGold = "Fox",
		PalChamoisEmber = "EmberChamois",
		PalAuroraSpirit = "AuroraWolf",
	}),
	DebugChoices = table.freeze({
		"Ptarmigan",
		"Ermine",
		"Marmot",
		"Owl",
		"Fox",
		"EmberChamois",
		"AuroraWolf",
		"SledDog",
		"SteveDog",
	}),
	LegacyDog = table.freeze({ Mythic = "SteveDog" }),
	SitAfterSeconds = 6,
	JoyCooldown = 3,
	FollowOffset = Vector3.new(2.5, 0, 3.5),
	CatchUpRate = 4,
	TeleportStuds = 60,
	WalkFrom = 0.6,
	RunFrom = 9,
	FlyFrom = 14,
	FlyHeight = 3,
	GaitFadeSeconds = 0.2,
	AnimateStuds = 120,
	ShowStuds = 260,
	CheckSeconds = 0.5,
})

assert(Companions.WalkFrom < Companions.RunFrom, "[Config.Companions] allures")
assert(Companions.AnimateStuds < Companions.ShowStuds, "[Config.Companions] détail")
for rarity, key in Companions.LegacyDog do
	assert(Companions.Models[key] ~= nil, `[Config.Companions] chien de Steve {rarity} -> modèle inconnu {key}`)
end
for itemId, key in Companions.Items do
	assert(Companions.Models[key] ~= nil, `[Config.Companions] objet {itemId} -> modèle inconnu {key}`)
end

return Companions
