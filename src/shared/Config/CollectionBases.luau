--!strict
-- CollectionBases (Config) : bases GRATUITES ajoutées par la liste v5 des objets de collection (DEC-087, DEC-097 points 10 et 11 ; ECONOMIE_BOUTIQUE_V2 §16.5.2, §16.6.2), données et contrats seulement. Propriétaire : lead-luau-developer (forme) ; prix et beauté : game-economy-designer.
--
-- Statut (2026-12-09) : DONNÉES SEULEMENT. Aucune base n'est encore posable ni utilisable : rien ici n'entre dans
-- Types/Station.BuildingKinds, Config/Buildings ou Config/Economy (prix et points de beauté à fixer et simuler par
-- l'économie avant tout branchement : economy_beauty_sim.py, economy_satisfying_buys_sim.py). Seul lecteur actuel :
-- Utilities/LiveChecks.Chests, qui refuse un objet de coffre dont la base est RÉSERVÉE (available = false).
-- Les identifiants respectent Utilities/AlphaSave.IsCatalogId (<= 16 caractères) : une base de décor posée deviendra
-- un genre SAUVEGARDÉ dans la station : ne jamais renommer une base une fois branchée.
-- Note : "Igloo" (base de décor 10 × 10) est distinct du bâtiment du village "Igloo" (plaques Igloo1 / Igloo2,
-- Config/EconomyVillage) : autre espace de noms (bits du champ `vg`), aucun conflit de sauvegarde.

local Chest = require(script.Parent.Parent.Types.Chest)

type CollectionBase = Chest.CollectionBase

export type CollectionBasesConfig = {
	List: { CollectionBase }, -- ordre d'affichage (aucun indice sauvegardé)
	ById: { [string]: CollectionBase },
}

local function base(spec: CollectionBase): CollectionBase
	return table.freeze(spec)
end

local LIST: { CollectionBase } = {
	-- Décor gratuit « Sculpture de neige » : base des statues, de l'horloge, de la montgolfière, du brasero, de la
	-- forge, de la flèche de l'aurore et des décors Limited (emprise du grand sapin, §16.5.2).
	base({
		id = "SnowSculpture",
		kind = "Decor",
		available = true,
		family = "Landmark",
		footprint = Vector2.new(14, 14),
		fallbackHeight = 36,
		model = nil, -- à modéliser (planche 182f)
		source = "ECONOMIE_BOUTIQUE_V2 §16.5.2, §16.6.2",
	}),
	-- Décor gratuit « Igloo » : base des 3 igloos Épiques (§16.6.5), modèle du village réemployé.
	base({
		id = "Igloo",
		kind = "Decor",
		available = true,
		family = "Whimsy", -- proposition du Lead (famille des bonshommes de neige) ; à confirmer par l'économie
		footprint = Vector2.new(10, 10),
		fallbackHeight = 7,
		model = "Village/MET_Village_Igloo", -- docs/reports/import-village-igloo-2026-12-08.md (10 × 10 studs)
		source = "ECONOMIE_BOUTIQUE_V2 §16.6.2",
	}),
	-- Boule de neige à la main (action gratuite, avec les skis du joueur) : base des lance-boules (Config/Snowball).
	base({
		id = "Snowball",
		kind = "Action",
		available = true,
		source = "ECONOMIE_BOUTIQUE_V2 §16.5.6",
	}),
	-- « Cloche à main » : on la fait sonner, les visiteurs proches tournent la tête (aucun effet de jeu) ; base des
	-- clarines (Épique) et du cor des Alpes (Légendaire).
	base({
		id = "HandBell",
		kind = "Action",
		available = true,
		source = "ECONOMIE_BOUTIQUE_V2 §16.5.2, §16.6.5",
	}),
	-- Gerbe de virage gratuite (DEC-094 point 3, Config/SkiFeel) : base des gerbes Épiques.
	base({
		id = "SkiSpray",
		kind = "Effect",
		available = true,
		source = "DEC-094 point 3 ; ECONOMIE_BOUTIQUE_V2 §16.6.2",
	}),
	-- Gerbe de réception de saut gratuite (DEC-094 point 2) : base de la réception de braises (Mythique).
	base({
		id = "JumpLand",
		kind = "Effect",
		available = true,
		source = "DEC-094 point 2 ; ECONOMIE_BOUTIQUE_V2 §16.6.2",
	}),
	-- Motoneige du joueur : identifiant RÉSERVÉ jusqu'à la mise à jour de la motoneige (DEC-097 point 11 b). Tant que
	-- available = false, la Motoneige de l'aurore (SnowmobileAurora, Divine) est refusée des coffres par LiveChecks.
	base({
		id = "PlayerSnowmobile",
		kind = "Vehicle",
		available = false,
		source = "DEC-097 point 11 ; ECONOMIE_BOUTIQUE_V2 §16.6.8",
	}),
}

local BY_ID: { [string]: CollectionBase } = {}
for _, entry in LIST do
	assert(#entry.id >= 1 and #entry.id <= 16, `[Config.CollectionBases] identifiant trop long : {entry.id}`)
	assert(BY_ID[entry.id] == nil, `[Config.CollectionBases] identifiant en double : {entry.id}`)
	if entry.kind == "Decor" then
		local footprint = entry.footprint
		assert(
			footprint ~= nil and footprint.X > 0 and footprint.Y > 0 and entry.family ~= nil,
			`[Config.CollectionBases] décor sans emprise ou sans famille : {entry.id}`
		)
	end
	BY_ID[entry.id] = entry
end

local CollectionBases: CollectionBasesConfig = table.freeze({
	List = table.freeze(LIST),
	ById = table.freeze(BY_ID),
})

return CollectionBases
