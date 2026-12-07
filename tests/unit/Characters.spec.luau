--!strict
-- Characters.spec : PNJ modélisés dans la station (DEC-057, étape 1) : Config/Characters (modèles P9 = version 3, aucun modèle v2), Utilities/CharacterLooks (archétype déterministe d'un visiteur, version montrée selon la qualité graphique et les modèles présents, Léa au guichet, balancement des jambes) et LookRules (ni plaque v2 ni plaque v3 des visiteurs et de Léa tant que la version 2 manque). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service, aucun modèle de l'Art requis (présence simulée par `hasAsset`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterLooks = require(Shared.Utilities.CharacterLooks)
local Characters = require(Shared.Config.Characters)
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

local function none(_version: number): boolean
	return false
end

local function all(_version: number): boolean
	return true
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : 4 archétypes, modèles P9 en version 3 seulement, Léa v3, plafond 2 en qualité basse", function()
		True(table.isfrozen(Characters), "gelée")
		Equal(#Characters.Archetypes, 4)
		for _, archetype in Characters.Archetypes do
			True(CharacterLooks.VisitorAsset(3, archetype) ~= nil, `{archetype} v3`)
			Nil(CharacterLooks.VisitorAsset(2, archetype), `{archetype} : pas de v2`)
			Nil(CharacterLooks.VisitorAsset(1, archetype), `{archetype} : v1 = blocs`)
		end
		Equal(CharacterLooks.VisitorAsset(3, "Skier"), "Characters/MET_NPC_Skier_A")
		Equal(CharacterLooks.StaffAsset("Tickets", 3), "Characters/MET_Char_Lea_A")
		Nil(CharacterLooks.StaffAsset("Tickets", 2), "Léa : pas de v2")
		Nil(CharacterLooks.StaffAsset("Rental", 3), "autres postes : rien")
		Equal(Characters.LowQualityMaxVersion, 2)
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

	-- ===== Version montrée =====

	test("Version montrée : achetée, plafonnée en qualité basse, descendue faute de modèle, 1 = blocs", function()
		Equal(CharacterLooks.DisplayVersion(3, false, all), 3, "v3 achetée, modèles présents")
		Equal(CharacterLooks.DisplayVersion(3, true, all), 2, "qualité basse : v2")
		Equal(
			CharacterLooks.DisplayVersion(3, true, function(v: number): boolean
				return v == 3
			end),
			1,
			"qualité basse sans modèle v2 : blocs (cas du 2026-12-07)"
		)
		Equal(
			CharacterLooks.DisplayVersion(3, false, function(v: number): boolean
				return v == 2
			end),
			2,
			"v3 absente : v2"
		)
		Equal(
			CharacterLooks.DisplayVersion(2, false, function(v: number): boolean
				return v == 3
			end),
			1,
			"v2 achetée sans modèle v2 : blocs, jamais la v3 à la place"
		)
		Equal(CharacterLooks.DisplayVersion(1, false, all), 1)
		Equal(CharacterLooks.DisplayVersion(3, false, none), 1, "aucun modèle : blocs")
		Equal(CharacterLooks.DisplayVersion(nil, false, all), 1, "attribut absent")
		for _, bad in { "3", 0 / 0, -2, 0, true } :: { any } do
			Equal(CharacterLooks.DisplayVersion(bad, false, all), 1, `attribut invalide {tostring(bad)}`)
		end
		Equal(CharacterLooks.DisplayVersion(9, false, all), 3, "borné à 3")
		Equal(CharacterLooks.DisplayVersion(2.7, false, all), 2, "entier inférieur")
		local asked: { number } = {}
		CharacterLooks.DisplayVersion(3, false, function(v: number): boolean
			table.insert(asked, v)
			return false
		end)
		Equal(#asked, 2, "v3 puis v2 demandées")
		Nil(table.find(asked, 1), "la v1 (blocs) n'est jamais demandée")
	end)

	test("Modèles présents : les 4 archétypes à la même version, sinon blocs", function()
		local everything = assets(P9)
		True(CharacterLooks.VisitorsAvailable(3, everything), "P9 importé")
		True(not CharacterLooks.VisitorsAvailable(2, everything), "pas de v2")
		True(not CharacterLooks.VisitorsAvailable(1, everything), "v1 : jamais un modèle")
		True(not CharacterLooks.VisitorsAvailable(4, everything))
		local missing = assets({ P9[1], P9[2], P9[3] })
		True(not CharacterLooks.VisitorsAvailable(3, missing), "expert manquant")
		True(not CharacterLooks.VisitorsAvailable(3, assets({})))
		-- Client sur un vrai place : version 3 achetée, P9 importé, qualité normale -> 3 ; basse -> blocs.
		local function present(v: number): boolean
			return CharacterLooks.VisitorsAvailable(v, everything)
		end
		Equal(CharacterLooks.DisplayVersion(3, false, present), 3)
		Equal(CharacterLooks.DisplayVersion(3, true, present), 1)
		Equal(
			CharacterLooks.DisplayVersion(3, false, function(v: number): boolean
				return CharacterLooks.VisitorsAvailable(v, missing)
			end),
			1,
			"un modèle manquant : tous en blocs"
		)
	end)

	-- ===== Léa =====

	test("Léa : modèle P9 seulement embauchée et en version 3 avec le modèle importé", function()
		local everything = assets(P9)
		Equal(CharacterLooks.StaffFigure("Tickets", 3, true, everything), "Characters/MET_Char_Lea_A")
		Nil(CharacterLooks.StaffFigure("Tickets", 3, false, everything), "pas embauchée")
		Nil(CharacterLooks.StaffFigure("Tickets", 1, true, everything), "v1 : aucun figurant (comme avant)")
		Nil(CharacterLooks.StaffFigure("Tickets", 2, true, everything), "v2 sans modèle : aucun figurant")
		Nil(CharacterLooks.StaffFigure("Tickets", 3, true, assets({})), "modèle non importé")
		Nil(CharacterLooks.StaffFigure("Rental", 3, true, everything), "autres postes : rien")
		Nil(CharacterLooks.StaffFigure("Tickets", "3", true, everything), "version invalide")
		local place = Characters.StaffPlaces.Tickets
		Equal(place.anchor, "Counter")
		True(place.offset.Y > 0.5 and place.offset.Y < 4, "derrière le comptoir, avant le tapis du joueur (4 m)")
	end)

	-- ===== Plaques (LookRules) =====

	test("Plaques : modèle v3 branché, mais ni plaque v2 ni plaque v3 des PNJ tant que la v2 manque", function()
		local hasAsset = assets(P9)
		local visitors = LookRules.Target("Visitors") :: any
		local lea = LookRules.Target("StaffTickets") :: any
		local rental = LookRules.Target("StaffRental") :: any
		True(LookRules.ModelAvailable(visitors, 3, hasAsset), "visiteurs v3 branchés")
		True(not LookRules.ModelAvailable(visitors, 2, hasAsset), "visiteurs v2 : aucun modèle")
		True(LookRules.ModelAvailable(lea, 3, hasAsset), "Léa v3 branchée")
		True(not LookRules.ModelAvailable(lea, 2, hasAsset))
		True(not LookRules.ModelAvailable(rental, 3, hasAsset), "poste Location : rien")
		True(not LookRules.ModelAvailable(visitors, 3, assets({})), "P9 absent : rien")
		local function available(target: any, version: number): boolean
			return LookRules.ModelAvailable(target, version, hasAsset)
		end
		local context: LookRules.OfferContext = {
			open = true,
			upgrades = {},
			objects = {},
			hired = { Tickets = true },
			available = available,
		}
		for _, offer in LookRules.Offers(context) do
			True(offer.target.id ~= "Visitors" and offer.target.id ~= "StaffTickets", `plaque inattendue {offer.padId}`)
		end
		Equal(select(2, LookRules.Check(context, "Look_Visitors_2")), "Locked", "v2 sans modèle")
		Equal(select(2, LookRules.Check(context, "Look_Visitors_3")), "Locked", "jamais la 3 avant la 2")
		Equal(select(2, LookRules.Check(context, "Look_StaffTickets_3")), "Locked")
		-- Le jour où la v2 est achetée (ou forcée en Studio), la plaque v3 apparaît (modèle P9 branché).
		local afterV2: LookRules.OfferContext = table.clone(context)
		afterV2.upgrades = { Visitors = { Look = 1 }, StaffTickets = { Look = 1 } }
		local ids: { [string]: boolean } = {}
		for _, offer in LookRules.Offers(afterV2) do
			ids[offer.padId] = true
		end
		True(ids.Look_Visitors_3 == true, "plaque v3 des visiteurs après la v2")
		True(ids.Look_StaffTickets_3 == true, "plaque v3 de Léa après la v2")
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
end
