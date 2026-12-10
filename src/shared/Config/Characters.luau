--!strict
-- Characters : modèles de l'Art des PNJ (visiteurs par archétype, employés par poste), répartition des archétypes de visiteurs, place des employés au poste. Propriétaire : lead-luau-developer.
-- Lu par Utilities/CharacterLooks (règles pures), donc par VisitorController (client : figurants) et CounterService
-- (serveur : Léa au guichet). Aucun prix ici.
-- DEC-058 : les PNJ sont RÉALISTES dès leur arrivée ou leur embauche (modèles P9) : pas de version 1 en blocs, pas de
-- version 2, pas de plaque d'apparence (aucune cible Looks "Visitors" ni "Staff<Poste>" dans Config/EconomyProgression).
-- Les blocs ne restent qu'en SECOURS (modèle absent de MET_Assets) et en qualité graphique basse (LowQualityBlocks).
-- Chemins "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets (rapport docs/reports/import-p9-v1-2026-12-07.md).

export type Archetype = "Skier" | "Child" | "Tourist" | "Expert"

-- Archétypes tirés dans un groupe de visiteurs, avec leur poids (entiers > 0).
export type ArchetypeShare = { archetype: Archetype, weight: number }

-- Place d'un employé (mètres, repère local de la vallée) : décalage depuis l'installation fixe `anchor`
-- (Config/ValleyTemplate.Spots), dans le repère tourné de cette installation ; `rot` : cran ajouté au sien.
export type StaffPlace = { anchor: string, offset: Vector2, rot: number }

-- Inspecteur du Guide des Neiges : modèle de l'Art (version provisoire, fiche npc_inspector) recoloré ; SANS le
-- modèle (pas encore importé), le figurant choisi garde son corps, prend ces couleurs et un carnet rouge à la main.
export type InspectorLook = {
	model: string, -- "Characters/MET_NPC_Inspector_A" sous ReplicatedStorage.MET_Assets
	coat: Color3, -- manteau (pièce Jacket) : bleu nuit
	hat: Color3, -- chapeau (pièce Helmet)
	scarf: Color3, -- écharpe (pièce Beanie)
	notebook: Color3, -- carnet rouge du repli (le modèle a le sien : pièce Red)
}

export type CharactersConfig = {
	Archetypes: { Archetype },
	-- Visiteurs arrivés sans matériel (location) puis visiteurs équipés : archétype tiré par l'identifiant (déterministe).
	RentalShares: { ArchetypeShare },
	EquippedShares: { ArchetypeShare },
	-- Archétype -> modèle P9. Les visiteurs ne sont montrés modélisés que si les 4 archétypes ont leur modèle importé
	-- (sinon tous en blocs, secours : jamais une foule mélangée).
	VisitorModels: { [string]: string },
	-- Poste (Types/Refonte.StaffPost) -> modèle. Règle de TOUS les employés (DEC-058) : montré à son poste dès qu'il est
	-- embauché (CrewRules.IsHired), si son modèle est importé et sa place connue (StaffPlaces) ; sinon aucun figurant.
	StaffModels: { [string]: string },
	-- Règle du créateur (DEC-115, rappelée le 2026-12-10 : tous les PNJ en personnages Roblox) : poste -> personnage R15
	-- nommé (Config/CharacterRigs.Named) ; montré à la place du modèle de l'Art dès que son gabarit est prêt
	-- (CharacterLooks.StaffFigureKey), le modèle de l'Art restant le repli.
	StaffRigs: { [string]: string },
	StaffPlaces: { [string]: StaffPlace },
	-- PALIERS_VISUELS §perf / DEC-058 : un client réglé en qualité graphique basse affiche les visiteurs en blocs
	-- (choix d'affichage seulement, aucun effet de jeu ; à mesurer par la QA). false : modélisés partout.
	LowQualityBlocks: boolean,
	-- Lot V1-G (CONTENU_V1 §3.10) : pendant une visite du Guide des Neiges, un des figurants visibles prend l'allure de
	-- l'inspecteur (VisitorController, affichage seulement).
	Inspector: InspectorLook,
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
	VisitorModels = {
		Skier = "Characters/MET_NPC_Skier_A",
		Child = "Characters/MET_NPC_Child_A",
		Tourist = "Characters/MET_NPC_Tourist_A",
		Expert = "Characters/MET_NPC_Expert_A",
	},
	StaffModels = {
		Tickets = "Characters/MET_Char_Lea_A", -- Léa (DEC-046)
		-- Rental, Bar : modèles à venir (Art) ; aucun figurant d'ici là.
	},
	StaffRigs = {
		Tickets = "Lea",
	},
	StaffPlaces = {
		-- Léa : derrière le comptoir (bureau de 1 m de profondeur centré sur Spots.Counter), face aux clients (-Z local,
		-- côté de la file) ; le tapis du joueur (Spots.CounterMat) est 4 m derrière le comptoir : aucun chevauchement.
		Tickets = { anchor = "Counter", offset = Vector2.new(0, 0.95), rot = 0 },
	},
	-- DEC-058 : « on oublie les blocs ». Désactivé ; à rallumer seulement si la QA mesure un vrai problème de performance.
	LowQualityBlocks = false,
	Inspector = {
		model = "Characters/MET_NPC_Inspector_A",
		coat = Color3.fromHex("2B3A55"),
		hat = Color3.fromHex("1B2A4E"),
		scarf = Color3.fromHex("7A4A2E"),
		notebook = Color3.fromHex("C8282E"),
	},
}

for _, list in { Characters.RentalShares, Characters.EquippedShares } do
	assert(#list > 0, "[Config.Characters] groupe vide")
	for _, share in list do
		assert(share.weight > 0 and share.weight == math.floor(share.weight), "[Config.Characters] poids entier > 0")
		table.freeze(share)
	end
	table.freeze(list)
end
for _, place in Characters.StaffPlaces do
	table.freeze(place)
end
table.freeze(Characters.Archetypes)
table.freeze(Characters.VisitorModels)
table.freeze(Characters.StaffModels)
table.freeze(Characters.StaffRigs)
table.freeze(Characters.StaffPlaces)
table.freeze(Characters.Inspector)

return table.freeze(Characters)
