--!strict
-- Characters : modèles de l'Art des PNJ par version d'apparence (DEC-056 : visiteurs et employés), répartition des archétypes de visiteurs, place des employés au poste. Propriétaire : lead-luau-developer.
-- Lu par Utilities/CharacterLooks (règles pures), donc par LookRules.ModelAvailable (serveur : plaques), VisitorController
-- (client : figurants) et CounterService (serveur : Léa au guichet). Prix : Config/EconomyProgression.Looks (cibles
-- "Visitors" et "Staff<Poste>", game-economy-designer) : rien ici ne touche aux prix.
-- Chemins "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets (rapport docs/reports/import-p9-v1-2026-12-07.md).
-- Version 1 = blocs (figurants actuels du code) : jamais listée. Version 2 : aucun modèle importé au 2026-12-07 (lot
-- V2 de l'Art) : la plaque « version 2 » n'apparaît donc pas (LookRules : jamais de plaque sans modèle), et la
-- version 3 non plus (jamais la 3 avant la 2).

export type Archetype = "Skier" | "Child" | "Tourist" | "Expert"

-- Archétypes tirés dans un groupe de visiteurs, avec leur poids (entiers > 0).
export type ArchetypeShare = { archetype: Archetype, weight: number }

-- Place d'un employé (mètres, repère local de la vallée) : décalage depuis l'installation fixe `anchor`
-- (Config/ValleyTemplate.Spots), dans le repère tourné de cette installation ; `rot` : cran ajouté au sien.
export type StaffPlace = { anchor: string, offset: Vector2, rot: number }

export type CharactersConfig = {
	Archetypes: { Archetype },
	-- Visiteurs arrivés sans matériel (location) puis visiteurs équipés : archétype tiré par l'identifiant (déterministe).
	RentalShares: { ArchetypeShare },
	EquippedShares: { ArchetypeShare },
	-- Version -> archétype -> modèle. Une version n'est « branchée » que si les 4 archétypes y ont un modèle.
	VisitorAssets: { [number]: { [string]: string } },
	-- Poste (Types/Refonte.StaffPost) -> version -> modèle.
	StaffAssets: { [string]: { [number]: string } },
	StaffPlaces: { [string]: StaffPlace },
	-- PALIERS_VISUELS §perf (proposition) : un client en qualité graphique basse affiche au plus cette version des
	-- visiteurs (choix d'affichage seulement, aucun effet de jeu).
	LowQualityMaxVersion: number,
}

local Characters: CharactersConfig = {
	Archetypes = { "Skier", "Child", "Tourist", "Expert" },
	-- Sans matériel : touristes (3 sur 5) et enfants (2 sur 5) ; équipés : skieurs (3 sur 5) et experts (2 sur 5).
	-- Avec NoGearShare = 0,5 (Config/Economy) : 30 % skieurs, 30 % touristes, 20 % enfants, 20 % experts.
	RentalShares = {
		{ archetype = "Tourist", weight = 3 },
		{ archetype = "Child", weight = 2 },
	},
	EquippedShares = {
		{ archetype = "Skier", weight = 3 },
		{ archetype = "Expert", weight = 2 },
	},
	VisitorAssets = {
		[3] = {
			Skier = "Characters/MET_NPC_Skier_A",
			Child = "Characters/MET_NPC_Child_A",
			Tourist = "Characters/MET_NPC_Tourist_A",
			Expert = "Characters/MET_NPC_Expert_A",
		},
	},
	StaffAssets = {
		Tickets = { [3] = "Characters/MET_Char_Lea_A" }, -- Léa (DEC-046)
	},
	StaffPlaces = {
		-- Léa : derrière le comptoir (bureau de 1 m de profondeur centré sur Spots.Counter), face aux clients (-Z local,
		-- côté de la file) ; le tapis du joueur (Spots.CounterMat) est 4 m derrière le comptoir : aucun chevauchement.
		Tickets = { anchor = "Counter", offset = Vector2.new(0, 0.95), rot = 0 },
	},
	LowQualityMaxVersion = 2,
}

for _, list in { Characters.RentalShares, Characters.EquippedShares } do
	assert(#list > 0, "[Config.Characters] groupe vide")
	for _, share in list do
		assert(share.weight > 0 and share.weight == math.floor(share.weight), "[Config.Characters] poids entier > 0")
		table.freeze(share)
	end
	table.freeze(list)
end
for _, byArchetype in Characters.VisitorAssets do
	table.freeze(byArchetype)
end
for _, byVersion in Characters.StaffAssets do
	table.freeze(byVersion)
end
for _, place in Characters.StaffPlaces do
	table.freeze(place)
end
table.freeze(Characters.Archetypes)
table.freeze(Characters.VisitorAssets)
table.freeze(Characters.StaffAssets)
table.freeze(Characters.StaffPlaces)

return table.freeze(Characters)
