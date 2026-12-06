--!strict
-- Buildings : catalogue des bâtiments et décorations du prototype D3 (nom affiché, prix, emprise, plafonds, déblocage). Propriétaire : lead-luau-developer (structure) ; prix et plafonds de jeu : game-economy-designer.
-- Table gelée en profondeur, lue par le serveur (ConstructionService, décision) et par le client (aperçu et
-- HUD, affichage seulement). Les PRIX viennent de Config/Economy (centimes) : rien n'est dupliqué ici.
-- Emprises en studs (Config/World.StudsPerMeter = 1) : X = largeur, Y du Vector2 = profondeur (axe Z local).
-- GDD v1.1 §5 : location, café et décorations se débloquent à l'ouverture de la station (requiresOpen).

local Economy = require(script.Parent.Economy)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Station = require(script.Parent.Parent.Types.Station)

type BuildingKind = Station.BuildingKind

export type BuildingSpec = {
	kind: BuildingKind,
	displayName: string, -- texte du HUD (une ligne courte)
	category: "Service" | "Decor",
	cost: number, -- centimes (Config/Economy), prix de niveau 1
	debitReason: EconomyTypes.DebitReason, -- raison du débit (EconomyService.TryDebit)
	footprint: Vector2, -- emprise au sol en studs (X, Z locaux, avant rotation)
	height: number, -- studs (aperçu, modèle greybox)
	maxCount: number, -- plafond par vallée (À CONFIRMER PAR GAME & ECONOMY ; plafond global : Limits.MaxBuildings)
	requiresOpen: boolean, -- verrouillé tant que la station n'est pas ouverte (StationService)
	objective: EconomyTypes.ObjectiveId?, -- objectif validé à la pose (GDD §5)
}

export type BuildingsConfig = {
	Order: { BuildingKind }, -- ordre du catalogue dans le HUD
	Specs: { [string]: BuildingSpec },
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

local Buildings: BuildingsConfig = deepFreeze({
	Order = { "Rental", "Cafe", "Tree", "Bench", "Lamp" },
	Specs = {
		Rental = {
			kind = "Rental",
			displayName = "Location de skis",
			category = "Service",
			cost = Economy.Rental.Cost,
			debitReason = "Building",
			footprint = Vector2.new(20, 14),
			height = 13,
			maxCount = 1, -- prototype D3 : 1 location (GDD §3)
			requiresOpen = true,
			objective = "BuildRental",
		},
		Cafe = {
			kind = "Cafe",
			displayName = "Café",
			category = "Service",
			cost = Economy.Cafe.Cost,
			debitReason = "Building",
			footprint = Vector2.new(24, 16),
			height = 14,
			maxCount = 1, -- prototype D3 : 1 café (GDD §3)
			requiresOpen = true,
			objective = "BuildCafe",
		},
		Tree = {
			kind = "Tree",
			displayName = "Sapin",
			category = "Decor",
			cost = Economy.Decor.Tree,
			debitReason = "Decor",
			footprint = Vector2.new(6, 6),
			height = 18,
			maxCount = 40,
			requiresOpen = true,
		},
		Bench = {
			kind = "Bench",
			displayName = "Banc",
			category = "Decor",
			cost = Economy.Decor.Bench,
			debitReason = "Decor",
			footprint = Vector2.new(6, 3),
			height = 3,
			maxCount = 40,
			requiresOpen = true,
		},
		Lamp = {
			kind = "Lamp",
			displayName = "Lampadaire",
			category = "Decor",
			cost = Economy.Decor.Lamp,
			debitReason = "Decor",
			footprint = Vector2.new(2, 2),
			height = 12,
			maxCount = 40,
			requiresOpen = true,
		},
	},
} :: BuildingsConfig)

-- Cohérence au chargement : chaque genre du catalogue Station a une fiche, et réciproquement.
do
	for kind in Station.BuildingKinds do
		local spec = Buildings.Specs[kind]
		assert(spec ~= nil and spec.kind == kind, `[Config.Buildings] Fiche absente ou incohérente : {kind}`)
		assert(spec.cost > 0 and math.floor(spec.cost) == spec.cost, `[Config.Buildings] Prix invalide : {kind}`)
		assert(spec.footprint.X > 0 and spec.footprint.Y > 0, `[Config.Buildings] Emprise invalide : {kind}`)
	end
	assert(#Buildings.Order == #Station.BuildingKindList, "[Config.Buildings] Order incomplet")
end

return Buildings
