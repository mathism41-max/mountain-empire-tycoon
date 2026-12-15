--!strict
-- Characters.spec : PNJ réalistes dès le départ (DEC-058) : Config/Characters (modèles P9 par archétype, Léa au poste Tickets), Utilities/CharacterLooks (archétype déterministe d'un visiteur, visiteurs modélisés ou en blocs selon la qualité graphique et les modèles présents, employé montré dès son embauche, balancement des jambes) et LookRules (aucune plaque ni cible d'apparence pour les PNJ, anciennes clés sans effet). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service, aucun modèle de l'Art requis (présence simulée par `hasAsset`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterLooks = require(Shared.Utilities.CharacterLooks)
local Characters = require(Shared.Config.Characters)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local LookRules = require(Shared.Utilities.LookRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local P9 = {
	"Characters/MET_NPC_Skier_A",
	"Characters/MET_NPC_Child_A",
	"Characters/MET_NPC_Tourist_A",
	"Characters/MET_NPC_Expert_A",
	"Characters/MET_Char_Lea_A",
}

-- Présence simulée des modèles sous MET_Assets.
local function assets(list: { string }): (path: string) -> boolean
	local set: { [string]: boolean } = {}
	for _, path in list do
		set[path] = true
	end
	return function(path: string): boolean
		return set[path] == true
	end
end

return function(test: TestKit.TestFn)
	local finalBefore = LookRules.SetFinalLooks(false) -- DEC-185 : tests de DEC-056
	-- ===== Config =====

	test("Config : 4 archétypes avec leur modèle P9, Léa au guichet, blocs en qualité basse", function()
		True(table.isfrozen(Characters), "gelée")
		Equal(#Characters.Archetypes, 4)
		for _, archetype in Characters.Archetypes do
			True(CharacterLooks.VisitorAsset(archetype) ~= nil, `{archetype} : modèle P9`)
		end
		Nil(CharacterLooks.VisitorAsset("Nope"), "archétype inconnu")
		Equal(CharacterLooks.VisitorAsset("Skier"), "Characters/MET_NPC_Skier_A")
		Equal(CharacterLooks.StaffAsset("Tickets"), "Characters/MET_Char_Lea_A")
		Nil(CharacterLooks.StaffAsset("Rental"), "Location : modèle à venir")
		Nil(CharacterLooks.StaffAsset("Bar"), "Buvette : modèle à venir")
		True(not Characters.LowQualityBlocks, "DEC-058 : pas de blocs, même en qualité basse")
		-- Chaque poste qui a un modèle a sa place (règle générique des employés).
		for post in Characters.StaffModels do
			True(Characters.StaffPlaces[post] ~= nil, `{post} : place au poste`)
		end
		-- Chaque archétype est tiré dans un groupe, une seule fois.
		local seen: { [string]: number } = {}
		for _, list in { Characters.RentalShares, Characters.EquippedShares } do
			for _, share in list do
				seen[share.archetype] = (seen[share.archetype] or 0) + 1
			end
		end
		for _, archetype in Characters.Archetypes do
			Equal(seen[archetype], 1, `{archetype} dans un seul groupe`)
		end
	end)

	-- ===== Archétype d'un visiteur =====

	test(
		"Archétype : déterministe, touriste ou enfant à la location, skieur ou expert équipé, proportions",
		function()
			local counts: { [string]: number } = {}
			for id = 1, 2000 do
				local rental = CharacterLooks.ArchetypeOf(id, true)
				local equipped = CharacterLooks.ArchetypeOf(id, false)
				Equal(CharacterLooks.ArchetypeOf(id, true), rental, "même visiteur, même modèle")
				True(rental == "Tourist" or rental == "Child", `location {id} : {rental}`)
				True(equipped == "Skier" or equipped == "Expert", `équipé {id} : {equipped}`)
				counts[rental] = (counts[rental] or 0) + 1
				counts[equipped] = (counts[equipped] or 0) + 1
			end
			-- Poids 3 / 2 : 60 % et 40 % de chaque groupe (± 6 points sur 2 000 identifiants qui se suivent).
			True(math.abs(counts.Tourist / 2000 - 0.6) < 0.06, `touristes {counts.Tourist}`)
			True(math.abs(counts.Skier / 2000 - 0.6) < 0.06, `skieurs {counts.Skier}`)
			True((counts.Child or 0) > 0 and (counts.Expert or 0) > 0, "les 4 types apparaissent")
			-- Identifiants voisins : pas tous le même type.
			local first = CharacterLooks.ArchetypeOf(1, false)
			local mixed = false
			for id = 2, 6 do
				if CharacterLooks.ArchetypeOf(id, false) ~= first then
					mixed = true
				end
			end
			True(mixed, "5 arrivées de suite mélangées")
			True(CharacterLooks.ArchetypeOf(0 / 0, false) ~= nil, "identifiant NaN : un type quand même")
			True(CharacterLooks.ArchetypeOf(65535, true) ~= nil)
		end
	)

	-- ===== Visiteurs : P9 par défaut =====

	test("Visiteurs : modèle P9 de leur archétype par défaut, sans achat ni version", function()
		local everything = assets(P9)
		True(CharacterLooks.VisitorsAvailable(everything), "P9 importé")
		True(CharacterLooks.ShowVisitorModels(false, everything), "qualité normale : modélisés")
		for id = 1, 50 do
			for _, rental in { true, false } do
				local path = CharacterLooks.VisitorModel(id, rental, true)
				Equal(path, CharacterLooks.VisitorAsset(CharacterLooks.ArchetypeOf(id, rental)), `visiteur {id}`)
				True(path ~= nil and table.find(P9, path :: string) ~= nil, `visiteur {id} : modèle P9`)
			end
		end
		-- Un nouveau profil (aucune clé d'apparence) voit déjà les modèles : rien n'est lu dans la sauvegarde.
		Nil(LookRules.Target("Visitors"), "aucune cible d'apparence des visiteurs")
	end)

	test("Visiteurs : blocs seulement en secours (modèle absent) ou en qualité graphique basse", function()
		local everything = assets(P9)
		True(CharacterLooks.ShowVisitorModels(true, everything), "qualité basse : modélisés aussi (DEC-058)")
		local lowCfg = table.clone(Characters) :: any
		lowCfg.LowQualityBlocks = true
		True(not CharacterLooks.ShowVisitorModels(true, everything, lowCfg), "plafond rallumé : blocs")
		local missing = assets({ P9[1], P9[2], P9[3] })
		True(not CharacterLooks.VisitorsAvailable(missing), "expert manquant")
		True(not CharacterLooks.ShowVisitorModels(false, missing), "un modèle manquant : tous en blocs")
		True(not CharacterLooks.ShowVisitorModels(false, assets({})), "rien d'importé : blocs")
		Nil(CharacterLooks.VisitorModel(7, false, false), "blocs : aucun modèle")
	end)

	-- ===== Employés =====

	test("Léa : modélisée dès son embauche, retirée sinon ; règle générique poste -> modèle", function()
		local everything = assets(P9)
		Equal(CharacterLooks.StaffFigure("Tickets", true, everything), "Characters/MET_Char_Lea_A", "embauchée")
		Nil(CharacterLooks.StaffFigure("Tickets", false, everything), "pas (ou plus) embauchée")
		Nil(CharacterLooks.StaffFigure("Tickets", true, assets({})), "modèle non importé : aucun figurant")
		Nil(CharacterLooks.StaffFigure("Rental", true, everything), "Location : pas encore de modèle")
		Nil(CharacterLooks.StaffFigure("Nope", true, everything), "poste inconnu")
		-- Futur employé : un modèle et une place suffisent (aucune version, aucune plaque).
		local config = table.clone(Characters) :: any
		config.StaffModels = { Tickets = "Characters/MET_Char_Lea_A", Bar = "Characters/MET_Char_Bar_A" }
		config.StaffPlaces = table.clone(Characters.StaffPlaces)
		local bar = assets({ "Characters/MET_Char_Bar_A" })
		Nil(CharacterLooks.StaffFigure("Bar", true, bar, config), "sans place : aucun figurant")
		config.StaffPlaces.Bar = { anchor = "Cafe", offset = Vector2.new(0, 1), rot = 0 }
		Equal(CharacterLooks.StaffFigure("Bar", true, bar, config), "Characters/MET_Char_Bar_A", "modèle + place")
		Nil(CharacterLooks.StaffFigure("Bar", false, bar, config))
		local place = Characters.StaffPlaces.Tickets
		Equal(place.anchor, "Counter")
		True(place.offset.Y > 0.5 and place.offset.Y < 4, "derrière le comptoir, avant le tapis du joueur (4 m)")
	end)

	-- ===== Plaques (LookRules) =====

	test("Plaques : aucune cible ni plaque d'apparence pour les PNJ ; anciennes clés sans effet", function()
		for _, target in EconomyProgression.Looks.Targets do
			local scope = target.scope :: string
			True(scope == "Object" or scope == "Fixture" or scope == "Genre", `{target.id} : portée {scope}`)
			True(string.sub(target.id, 1, 5) ~= "Staff" and target.id ~= "Visitors", `{target.id} : cible PNJ`)
		end
		for _, id in { "Visitors", "StaffTickets", "StaffRental", "StaffBar" } do
			Nil(LookRules.Target(id), `{id} : retirée`)
			True(not LookRules.IsSharedKey(id), `{id} : plus une clé partagée (purgée sans remboursement)`)
		end
		local hasAsset = assets(P9)
		local context: LookRules.OfferContext = {
			open = true,
			-- Sauvegarde qui contient déjà les anciennes clés : chargée, ignorée.
			upgrades = { Visitors = { Look = 1 }, StaffTickets = { Look = 2 }, StaffBar = { Look = 1 } },
			objects = {},
			available = function(target: any, version: number): boolean
				return LookRules.ModelAvailable(target, version, hasAsset)
			end,
		}
		for _, offer in LookRules.Offers(context) do
			True(
				string.find(offer.padId, "Look_Visitors", 1, true) == nil
					and string.find(offer.padId, "Look_Staff", 1, true) == nil,
				`plaque inattendue {offer.padId}`
			)
		end
		for _, padId in { "Look_Visitors_2", "Look_Visitors_3", "Look_StaffTickets_2", "Look_StaffTickets_3" } do
			Equal(select(2, LookRules.Check(context, padId)), "Invalid", `{padId} : cible inconnue`)
		end
		Equal(#LookRules.BeautyItems(context.upgrades, {}), 0, "anciennes clés : aucune beauté")
	end)

	-- ===== Jambes =====

	test("Jambes : balancement à pied seulement, borné, alterné", function()
		Equal(CharacterLooks.LegAngle(false, 3.7), 0, "sur les skis : glisse")
		Equal(CharacterLooks.LegAngle(true, 0), 0, "départ au repos")
		Equal(CharacterLooks.LegAngle(true, 0 / 0), 0, "foulée NaN")
		local maxSeen, positive, negative = 0, false, false
		for step = 0, 200 do
			local angle = CharacterLooks.LegAngle(true, step * 0.1)
			maxSeen = math.max(maxSeen, math.abs(angle))
			positive = positive or angle > 0.1
			negative = negative or angle < -0.1
		end
		True(maxSeen <= CharacterLooks.LegAmplitude + 1e-9, "borné")
		True(maxSeen > CharacterLooks.LegAmplitude * 0.9, "amplitude atteinte")
		True(positive and negative, "va-et-vient")
		True(CharacterLooks.LegAmplitude < math.rad(45), "pas grand écart")
	end)

	test(
		"DEC-115 (2026-12-10) : Léa en vrai personnage Roblox dès que son gabarit est prêt, sinon modèle de l'Art",
		function()
			local all = assets(P9)
			local none = assets({})
			local function rigReady(key: string): boolean
				return key == "Lea"
			end
			local function rigMissing(_: string): boolean
				return false
			end
			Equal(Characters.StaffRigs.Tickets, "Lea")
			Equal(CharacterLooks.StaffFigureKey("Tickets", true, all, rigReady), "R15:Lea")
			Equal(CharacterLooks.StaffFigureKey("Tickets", true, none, rigReady), "R15:Lea", "sans modèle de l'Art")
			Equal(
				CharacterLooks.StaffFigureKey("Tickets", true, all, rigMissing),
				CharacterLooks.StaffFigure("Tickets", true, all),
				"repli : modèle de l'Art"
			)
			Nil(CharacterLooks.StaffFigureKey("Tickets", false, all, rigReady), "pas embauchée")
			Nil(CharacterLooks.StaffFigureKey("Nope", true, all, rigReady), "poste inconnu")
			Equal(CharacterLooks.RigOf("R15:Lea"), "Lea")
			Nil(CharacterLooks.RigOf("Characters/MET_Char_Lea_A"))
			Nil(CharacterLooks.RigOf("R15:"))
			Nil(CharacterLooks.RigOf(nil))
		end
	)
	LookRules.SetFinalLooks(finalBefore)
end
