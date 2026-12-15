--!strict
-- Look.spec : tests des paliers visuels achetés objet par objet (DEC-056, docs/design/PALIERS_VISUELS.md v1.1) : prix de la Config (version 3 = version 2 × V3Factor), identifiants de plaque, ouverture après le carnet, offres (version suivante seulement, modèle importé seulement), tri (versions 2 d'abord, puis prix, puis identifiant), plaques montrées (3 au plus, « Montrer », chevauchement), refus, beauté, plafond de remboursement (DEC-055), modèles par version (BuildingModels). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/LookRules) : aucun service, aucun Studio. Les modèles de l'Art ne sont pas importés dans
-- l'environnement de test par défaut : les tests de modèles acceptent les deux cas (copie de l'Art ou greybox).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BeautyRules = require(Shared.Utilities.BeautyRules)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local Economy = require(Shared.Config.Economy)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local LookRules = require(Shared.Utilities.LookRules)
local Refonte = require(Shared.Types.Refonte)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type LookObject = LookRules.LookObject
type LookOffer = LookRules.LookOffer
type OfferContext = LookRules.OfferContext

local NOW = 1_800_000_000
local LOOKS = EconomyProgression.Looks

-- Station d'essai : location (sans versions), buvette, deux sapins, un banc, point photo (positions en studs).
local OBJECTS: { LookObject } = {
	{ id = 1, kind = "Rental", x = 0, z = 0, turn = 0 },
	{ id = 5, kind = "Cafe", x = 40, z = 0, turn = 0 },
	{ id = 7, kind = "Tree", x = 80, z = 40, turn = 0 },
	{ id = 3, kind = "Tree", x = 60, z = 40, turn = 0 },
	{ id = 9, kind = "Bench", x = 44, z = 10, turn = 0 },
	{ id = 11, kind = "PhotoSpot", x = -40, z = 0, turn = 0 },
}

local function everything(_target: Refonte.LookTargetSpec, _version: number): boolean
	return true
end

local function context(overrides: { [string]: any }?): OfferContext
	local value: { [string]: any } = {
		open = true,
		upgrades = {},
		objects = OBJECTS,
		available = everything,
	}
	for key, item in overrides or {} do
		value[key] = item
	end
	return value :: any
end

local function onboarding(pads: { [string]: number }?, phase: Refonte.Phase?): Refonte.OnboardingData
	return { phase = phase or "FreeBuild", pads = pads or {}, servedByHand = 0 }
end

local function offerOf(offers: { LookOffer }, padId: string): LookOffer?
	for _, offer in offers do
		if offer.padId == padId then
			return offer
		end
	end
	return nil
end

local function stepsOf(id: string): { number }
	local target = LookRules.Target(id)
	assert(target, `cible {id}`)
	return target.steps
end

return function(test: TestKit.TestFn)
	-- DEC-185 : ces tests vérifient DEC-056 (apparences à acheter) : mode « aspect final » éteint le temps de la spec.
	local finalBefore = LookRules.SetFinalLooks(false)
	-- ===== Config (prix du game-economy-designer) =====

	test(
		"Config : version 3 = version 2 × V3Factor (10) sauf le guichet, prix de la spec, 3 plaques, +4 beauté",
		function()
			Equal(LOOKS.V3Factor, 10, "facteur unique de la version 3")
			Equal(LOOKS.MaxShown, 3)
			Equal(LOOKS.BeautyPerVersion, 4)
			-- ACCUEIL_10_MIN §12 : SEUL le guichet a une version 3 posée à part (10 € puis 250 €).
			local exceptions = 0
			for id in LOOKS.V3Exceptions do
				exceptions += 1
				Equal(id, "Counter", "seule exception : le guichet")
			end
			Equal(exceptions, 1)
			for _, target in LOOKS.Targets do
				Equal(#target.steps, 2, `{target.id} : 2 pastilles (versions 2 et 3)`)
				if LOOKS.V3Exceptions[target.id] then
					True(target.steps[2] > target.steps[1], `{target.id} : version 3 plus chère`)
				else
					Equal(target.steps[2], target.steps[1] * LOOKS.V3Factor, `{target.id} : version 3`)
				end
			end
			Equal(stepsOf("Counter")[2], 25_000, "guichet : version 3 gardée à 250 €")
			local expected: { [string]: number } = {
				Counter = 2_500, -- ACCUEIL_10_MIN v1.4 (§14) : 20 € -> 25 €
				WelcomeSign = 2_000,
				TBar = 6_000,
				Cafe = 5_000,
				Groomer = 4_000,
				PhotoSpot = 3_000,
				SkiLockers = 2_000,
				KidsSledRun = 4_000,
				MulledWineStand = 6_000,
				Chair = 15_000,
				FirSmall = 1_000,
				Bench = 1_000,
			}
			for id, price in expected do
				Equal(stepsOf(id)[1], price, `{id} : prix de la version 2`)
			end
			-- DEC-058 : aucune cible d'apparence pour les PNJ (visiteurs, employés).
			for _, id in { "Visitors", "StaffTickets", "StaffRental", "StaffBar" } do
				Nil(LookRules.Target(id), `{id} : pas de plaque d'apparence (PNJ réalistes dès le départ)`)
			end
		end
	)

	test(
		"Config : réalistes dès le départ (location, dameuse, Marcel, Émile) ; téléski niv. 2 sans Look",
		function()
			Nil(LookRules.Target("Rental"), "location : réaliste à tous ses niveaux")
			Nil(LookRules.TargetOfKind("Rental"))
			for _, id in { "GroomerMachine", "Marcel", "Emile" } do
				Nil(LookRules.Target(id), `{id} : pas de ligne Apparence`)
			end
			Equal((LookRules.Target("Groomer") :: any).scope, "Object", "le GARAGE a ses 3 versions")
			Equal((LookRules.TargetOfKind("Tree") :: any).id, "FirSmall", "sapin du Réveil = petit sapin")
			Equal((LookRules.TargetOfKind("Parasol") :: any).id, "Deckchair", "transats et parasols ensemble")
			for kind, target in EconomyProgression.Upgrades :: any do
				for _, level in target.levels or {} do
					Nil(
						string.find(level.effect or "", "Look", 1, true),
						`{kind} niv. {level.level} : pas d'effet Look`
					)
				end
			end
			Equal((EconomyProgression.Upgrades :: any).TBar.levels[1].effect, "Satisfaction+1")
		end
	)

	test("Clés : objet o<id>, cible partagée sinon ; les clés partagées ne sont jamais purgées", function()
		Equal(LookRules.SaveKey(LookRules.Target("Cafe") :: any, 5), "o5")
		Nil(LookRules.SaveKey(LookRules.Target("Cafe") :: any, nil))
		Equal(LookRules.SaveKey(LookRules.Target("Bench") :: any, 9), "Bench")
		True(LookRules.IsSharedKey("FirSmall"))
		True(not LookRules.IsSharedKey("StaffTickets"), "DEC-058 : ancienne clé PNJ, orpheline")
		True(not LookRules.IsSharedKey("Visitors"), "DEC-058 : ancienne clé PNJ, orpheline")
		True(not LookRules.IsSharedKey("WelcomeSign"), "installation fixe : déjà gardée par FixtureIds")
		True(not LookRules.IsSharedKey("o5"))
		Equal(LookRules.Version({}, "o5"), 1)
		Equal(LookRules.Version({ o5 = { Look = 1 } }, "o5"), 2)
		Equal(LookRules.Version({ o5 = { Look = 99 } }, "o5"), 3, "borné à la version 3")
		Equal(LookRules.Version({ o5 = { Look = 0 / 0 } }, "o5"), 1, "NaN")
		Equal(LookRules.BuildingVersion({ o5 = { Look = 1 } }, "Cafe", 5), 2)
		Equal(LookRules.BuildingVersion({ Bench = { Look = 2 } }, "Bench", 9), 3, "genre : clé partagée")
		Nil(LookRules.BuildingVersion({}, "Rental", 1), "location : pas de versions")
	end)

	-- ===== Identifiants de plaque =====

	test("Identifiants : Look_<cible>_<version>[_<objet>], tout le reste refusé", function()
		local cafe = LookRules.Target("Cafe") :: any
		local bench = LookRules.Target("Bench") :: any
		Equal(LookRules.PadId(cafe, 2, 5), "Look_Cafe_2_5")
		Equal(LookRules.PadId(bench, 3), "Look_Bench_3")
		local target, version, objectId = LookRules.ParsePadId("Look_Cafe_2_5")
		Equal(target, "Cafe")
		Equal(version, 2)
		Equal(objectId, 5)
		target, version, objectId = LookRules.ParsePadId("Look_Bench_3")
		Equal(target, "Bench")
		Equal(version, 3)
		Nil(objectId)
		for _, bad in
			{
				"Look_Cafe",
				"Look__2",
				"Look_Cafe_2_",
				"Look_Cafe_22",
				"Look_Ca-fe_2",
				"Look_Cafe_2_12345678901",
				"OpenSlope",
				`Look_{string.rep("A", 40)}_2`,
			}
		do
			Nil((LookRules.ParsePadId(bad)), `refusé : {bad}`)
		end
		Nil((LookRules.ParsePadId(42)))
		Nil((LookRules.ParsePadId(nil)))
		True(LookRules.IsPadId("Look_Cafe_2_5"))
		True(not LookRules.IsPadId("OpenSlope"))
		True(not LookRules.IsPadId({}))
	end)

	-- ===== Ouverture =====

	test(
		"Ouverture : jamais pendant le Réveil, 10 s après le carnet, tout de suite sans carnet (migration)",
		function()
			True(not LookRules.IsOpen(onboarding({}, "Awakening"), NOW), "Réveil")
			local afterNotebook = onboarding({ Notebook = NOW })
			True(not LookRules.IsOpen(afterNotebook, NOW + LookRules.OpenDelaySeconds - 1), "cinématique du carnet")
			True(LookRules.IsOpen(afterNotebook, NOW + LookRules.OpenDelaySeconds), "après la cinématique")
			True(LookRules.IsOpen(onboarding({}), NOW), "construction libre sans carnet")
			Equal(LookRules.OpenDelaySeconds, 10)
		end
	)

	-- ===== Modèles disponibles =====

	test("Modèle : jamais de plaque sans modèle importé et branché", function()
		local imported: { [string]: boolean } = {}
		local function has(path: string): boolean
			return imported[path] == true
		end
		local cafe = LookRules.Target("Cafe") :: any
		True(not LookRules.ModelAvailable(cafe, 2, has), "rien d'importé")
		imported["Buildings/MET_Building_Cafe_L1"] = true
		True(LookRules.ModelAvailable(cafe, 2, has), "buvette v2 = L1")
		True(not LookRules.ModelAvailable(cafe, 3, has), "v3 = L2, pas importé")
		True(not LookRules.ModelAvailable(cafe, 1, has), "version 1 : jamais achetée")
		True(not LookRules.ModelAvailable(cafe, 4, has))
		local sign = LookRules.Target("WelcomeSign") :: any
		True(not LookRules.ModelAvailable(sign, 2, has))
		imported["Signage/MET_Sign_Welcome_A_Look2"] = true
		True(LookRules.ModelAvailable(sign, 2, has), "panneau d'accueil v2 (CounterService)")
		True(not LookRules.ModelAvailable(sign, 3, has), "panneau v3 : lot à venir")
		for _, id in { "Counter", "TBar", "Bunting" } do
			True(
				not LookRules.ModelAvailable(LookRules.Target(id) :: any, 2, everything :: any),
				`{id} : pas encore branché`
			)
		end
		-- DEC-099 : télésiège branché sur le kit du lot H (gare aval de chaque apparence).
		local chair = LookRules.Target("Chair") :: any
		True(not LookRules.ModelAvailable(chair, 2, has), "télésiège : kit absent")
		imported["KitChair/MET_KitChair_StationBottom_A_Look2"] = true
		True(LookRules.ModelAvailable(chair, 2, has), "télésiège v2 = _Look2")
		True(not LookRules.ModelAvailable(chair, 3, has), "télésiège v3 absent")
		imported["KitChair/MET_KitChair_StationBottom_A"] = true
		True(LookRules.ModelAvailable(chair, 3, has), "télésiège v3 = kit réaliste")
		-- Un genre à plusieurs genres d'objet : chacun doit avoir son modèle.
		local deck = LookRules.Target("Deckchair") :: any
		imported["Decor/MET_Decor_Deckchair_A"] = true
		True(not LookRules.ModelAvailable(deck, 2, has), "parasol manquant")
		imported["Decor/MET_Decor_Parasol_A"] = true
		True(LookRules.ModelAvailable(deck, 2, has))
	end)

	-- ===== Offres et tri =====

	test("Offres : version suivante, objets présents, rien pour la location ni pour les PNJ", function()
		local offers = LookRules.Offers(context())
		local cafe = offerOf(offers, "Look_Cafe_2_5")
		True(cafe ~= nil, "buvette")
		Equal((cafe :: LookOffer).price, 5_000)
		Equal((cafe :: LookOffer).key, "o5")
		local fir = offerOf(offers, "Look_FirSmall_2")
		True(fir ~= nil, "sapins : une offre pour le genre")
		Equal(#(fir :: LookOffer).ids, 2)
		Equal((fir :: LookOffer).ids[1], 3, "identifiants croissants")
		Equal(((fir :: LookOffer).anchor :: LookObject).id, 3, "plaque devant le plus ancien")
		True(offerOf(offers, "Look_PhotoSpot_2_11") ~= nil)
		True(offerOf(offers, "Look_WelcomeSign_2") ~= nil)
		Nil(offerOf(offers, "Look_Visitors_2"), "DEC-058 : visiteurs réalistes dès le départ")
		Nil(offerOf(offers, "Look_Lamp_2"), "aucun lampadaire posé")
		for _, offer in offers do
			True(string.find(offer.padId, "Rental", 1, true) == nil, `location : aucune offre ({offer.padId})`)
			True(string.find(offer.padId, "Look_Staff", 1, true) == nil, `employés : aucune offre ({offer.padId})`)
			Equal(offer.version, 2)
		end
		-- Version suivante seulement ; version 3 atteinte : plus rien.
		local later = LookRules.Offers(context({ upgrades = { o5 = { Look = 1 }, Bench = { Look = 2 } } }))
		Nil(offerOf(later, "Look_Cafe_2_5"))
		Equal((offerOf(later, "Look_Cafe_3_5") :: LookOffer).price, 50_000)
		Nil(offerOf(later, "Look_Bench_2"))
		Nil(offerOf(later, "Look_Bench_3"))
		-- DEC-058 : une sauvegarde qui contient les anciennes clés des PNJ ne fait apparaître aucune plaque PNJ.
		local old = LookRules.Offers(context({ upgrades = { Visitors = { Look = 1 }, StaffTickets = { Look = 1 } } }))
		Nil(offerOf(old, "Look_Visitors_3"))
		Nil(offerOf(old, "Look_StaffTickets_3"))
		Equal(#old, #offers, "anciennes clés ignorées")
		-- Modèle absent : aucune offre ; fermé : aucune offre.
		local none = LookRules.Offers(context({
			available = function(): boolean
				return false
			end,
		}))
		Equal(#none, 0)
		Equal(#LookRules.Offers(context({ open = false })), 0)
		-- Version 3 non importée : la version 2 achetée n'ouvre rien.
		local onlyV2 = LookRules.Offers(context({
			upgrades = { o5 = { Look = 1 } },
			available = function(_target: Refonte.LookTargetSpec, version: number): boolean
				return version == 2
			end,
		}))
		Nil(offerOf(onlyV2, "Look_Cafe_3_5"))
	end)

	test("Tri (v1.1) : versions 2 restantes d'abord, puis prix, puis identifiant de plaque", function()
		local upgrades = { Bench = { Look = 1 }, WelcomeSign = { Look = 1 } }
		local offers = LookRules.Offers(context({ upgrades = upgrades }))
		local seenThree = false
		for index, offer in offers do
			if offer.version == 3 then
				seenThree = true
			else
				True(not seenThree, `version 2 après une version 3 (rang {index})`)
			end
			local nextOffer = offers[index + 1]
			if nextOffer and nextOffer.version == offer.version then
				True(
					offer.price < nextOffer.price or (offer.price == nextOffer.price and offer.padId < nextOffer.padId),
					`ordre {offer.padId} / {nextOffer.padId}`
				)
			end
		end
		-- Les versions 2 passent avant le banc v3 (100 €) et avant le panneau v3 (200 €).
		local function rank(padId: string): number
			for index, offer in offers do
				if offer.padId == padId then
					return index
				end
			end
			return math.huge
		end
		True(rank("Look_Cafe_2_5") < rank("Look_Bench_3"), "v2 à 50 € avant v3 à 100 €")
		True(rank("Look_Bench_3") < rank("Look_WelcomeSign_3"), "entre v3 : le moins cher")
		Equal(offers[#offers].padId, "Look_WelcomeSign_3")
		-- Égalité de version et de prix : identifiant. Depuis ACCUEIL_10_MIN §14 (v1.4), le guichet v2 coûte 25 € : banc et
		-- sapin (10 €) d'abord, dans l'ordre des identifiants, puis le guichet.
		local fresh = LookRules.Offers(context())
		Equal(fresh[1].padId, "Look_Bench_2", "10 € : Bench avant FirSmall")
		Equal(fresh[2].padId, "Look_FirSmall_2", "10 € : FirSmall (guichet à 25 €, après)")
		Equal(fresh[1].price, fresh[2].price, "même prix : départagés par l'identifiant")
		local counterRank = math.huge
		for index, offer in fresh do
			if offer.padId == "Look_Counter_2" then
				counterRank = index
			end
		end
		True(counterRank > 2 and counterRank ~= math.huge, "guichet v2 (25 €) après les décors à 10 €")
	end)

	test("Plaques montrées : 3 au plus, « Montrer » d'abord, sans chevauchement", function()
		local offers = LookRules.Offers(context())
		local shown = LookRules.Shown(offers)
		Equal(#shown, 3)
		for index = 1, 3 do
			Equal(shown[index], offers[index], "les premières offres")
		end
		Equal(#LookRules.Shown(offers, 1), 1)
		Equal(#LookRules.Shown({}), 0)
		local pinned = LookRules.Shown(offers, nil, "o11")
		Equal(#pinned, 3)
		Equal(pinned[1].padId, "Look_PhotoSpot_2_11", "épinglée d'abord")
		Equal(pinned[2], offers[1])
		Equal(#LookRules.Shown(offers, nil, "o999"), 3, "épingle inconnue : ignorée")
		-- Places : la 2e chevauche la 1re (écart < PlateGap) -> remplacée par la suivante ; sans place : ignorée.
		local places: { [string]: LookRules.PlaceLike } = {
			[offers[1].padId] = { at = Vector2.new(0, 0), half = 1 },
			[offers[2].padId] = { at = Vector2.new(2.2, 0), half = 1 },
			[offers[4].padId] = { at = Vector2.new(10, 0), half = 1 },
			[offers[5].padId] = { at = Vector2.new(20, 0), half = 1 },
		}
		local placed = LookRules.Shown(offers, nil, nil, places)
		Equal(#placed, 3)
		Equal(placed[1], offers[1])
		Equal(placed[2], offers[4], "2 chevauche, 3 sans place")
		Equal(placed[3], offers[5])
	end)

	-- ===== Refus =====

	test("Refus : Phase, Invalid, Owned, Locked ; accepté si montrée", function()
		local base = context({ upgrades = { o5 = { Look = 1 } } })
		local function refusal(ctx: OfferContext, padId: unknown, shown: { [string]: boolean }?): string?
			local _, reason = LookRules.Check(ctx, padId, shown)
			return reason
		end
		Equal(refusal(context({ open = false }), "Look_Bench_2"), "Phase")
		Equal(refusal(base, "garbage"), "Invalid")
		Equal(refusal(base, 12), "Invalid")
		Equal(refusal(base, "Look_Nope_2"), "Invalid", "cible inconnue")
		Equal(refusal(base, "Look_Cafe_3"), "Invalid", "objet sans identifiant")
		Equal(refusal(base, "Look_Bench_2_9"), "Invalid", "genre avec identifiant")
		Equal(refusal(base, "Look_Cafe_3_99"), "Invalid", "objet inconnu")
		Equal(refusal(base, "Look_Cafe_3_3"), "Invalid", "l'objet 3 est un sapin")
		Equal(refusal(base, "Look_Cafe_2_5"), "Owned", "version 2 déjà achetée (achat rejoué)")
		Equal(refusal(base, "Look_Bench_3"), "Locked", "jamais la 3 avant la 2")
		Equal(refusal(base, "Look_StaffBar_2"), "Invalid", "DEC-058 : plus de plaque d'employé")
		Equal(refusal(base, "Look_StaffTickets_2"), "Invalid", "DEC-058 : plus de plaque de Léa")
		Equal(refusal(base, "Look_Visitors_2"), "Invalid", "DEC-058 : plus de plaque des visiteurs")
		local noModel = context({
			available = function(): boolean
				return false
			end,
		})
		Equal(refusal(noModel, "Look_Bench_2"), "Locked", "modèle absent")
		Equal(refusal(base, "Look_Bench_2", {}), "Locked", "plaque non montrée")
		local ok, reason, offer = LookRules.Check(base, "Look_Cafe_3_5", { Look_Cafe_3_5 = true })
		True(ok)
		Nil(reason)
		Equal((offer :: LookOffer).price, 50_000)
		Equal((offer :: LookOffer).objectId, 5)
		True((LookRules.Check(base, "Look_Bench_2")), "sans contrôle des plaques montrées")
	end)

	test("Plaque : dalle, appui, place devant les installations", function()
		local offers = LookRules.Offers(context())
		local cafe = offerOf(offers, "Look_Cafe_2_5") :: LookOffer
		Equal(LookRules.ModelKind(cafe), "Work", "objet : grande dalle")
		Equal(LookRules.ModelKind(offerOf(offers, "Look_Bench_2") :: LookOffer), "Small")
		Equal(LookRules.HoldSeconds(6_000), 0.5)
		Equal(LookRules.HoldSeconds(1_000), 0)
		for _, padId in { "Look_WelcomeSign_2", "Look_Counter_2" } do
			local place = LookRules.Place(offerOf(offers, padId) :: LookOffer, OBJECTS)
			True(place ~= nil, `{padId} : place`)
			Equal((place :: any).id, padId)
		end
		local bench = LookRules.Place(offerOf(offers, "Look_Bench_2") :: LookOffer, OBJECTS)
		True(bench ~= nil, "banc : place devant lui")
		Equal((bench :: any).anchor, "o9")
	end)

	-- ===== Beauté =====

	test("Beauté : +4 par version, genre compté une fois par lieu, plafond du lieu inchangé", function()
		local upgrades = { o5 = { Look = 2 }, Bench = { Look = 1 } }
		local objects: { LookObject } = {
			{ id = 5, kind = "Cafe", x = 0, z = 0, turn = 0 },
			{ id = 9, kind = "Bench", x = 10, z = 0, turn = 0 },
			{ id = 10, kind = "Bench", x = 12, z = 0, turn = 0 },
			{ id = 1, kind = "Rental", x = 5, z = 0, turn = 0 },
		}
		local items = LookRules.BeautyItems(upgrades, objects)
		Equal(#items, 3, "buvette + 2 bancs ; location : rien")
		local anchors: { BeautyRules.PlaceAnchor } = { { place = "Cafe", position = Vector2.new(0, 0) } }
		local bonus = BeautyRules.LookBonus(items, anchors, 100)
		Equal(bonus.Cafe, 2 * 4 + 4, "buvette v3 (8) + bancs v2 une fois (4)")
		local plain = BeautyRules.Compute({}, anchors, 100)
		local withLooks = BeautyRules.Compute({}, anchors, 100, items)
		Equal(withLooks.places.Cafe - plain.places.Cafe, 12)
		Equal(BeautyRules.PlaceBeauty({}, false, 10_000), Economy.Beauty.PlaceCap, "plafond")
		Equal(#LookRules.BeautyItems({}, objects), 0, "version 1 : aucun bonus")
		local sign = LookRules.BeautyItems({ WelcomeSign = { Look = 1 } }, {})
		Equal(#sign, 1, "installation fixe : à sa place du gabarit")
		Equal(sign[1].points, 4)
	end)

	-- ===== Remboursement (DEC-055) =====

	test("Remboursement : plafond = pose + apparences de l'objet ; apparences partagées hors de `paid`", function()
		for _, kind in { "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" } do
			local cost = (EconomyProgression.SmallSpots :: any)[kind].Cost
			local look = stepsOf(kind)
			Equal(EconomyRules.PaidCeiling(kind), cost + look[1] + look[2], `{kind} : pose + versions 2 et 3`)
		end
		local benchPads = 0
		for _, pad in EconomyProgression.Pads do
			local target = pad.target
			local padKind = if target then EconomyRules.PadKindAlias[target] or target else nil
			if padKind == "Bench" and (pad.effect == "Build" or pad.effect == "Decor") then
				benchPads = math.max(benchPads, pad.price)
			end
		end
		Equal(
			EconomyRules.PaidCeiling("Bench", 1),
			math.max(Economy.Decor.Bench, benchPads),
			"banc : apparence de genre jamais remboursée"
		)
	end)

	-- ===== Modèles par version (BuildingModels, Config/Buildings) =====

	test("Modèles : chaque genre à versions a une cible ; version 1 = blocs ; noms du lot V1", function()
		for kind, spec in Buildings.Specs do
			if spec.lookAssets ~= nil then
				True(LookRules.TargetOfKind(kind) ~= nil, `{kind} : cible Apparence`)
				Nil(BuildingModels.AssetPathFor(kind, 1, 1), `{kind} : version 1 sans modèle de l'Art`)
				local model = BuildingModels.Create(kind, 1) :: Model
				True(model ~= nil, kind)
				Nil(model:FindFirstChild("Asset"), `{kind} : version 1 = blocs`)
				True(#model:GetChildren() > 0, `{kind} : blocs construits`)
				model:Destroy()
			end
		end
		Nil(Buildings.Specs.Rental.lookAssets, "location : modèles par niveau")
		local cafe = Buildings.Specs.Cafe.lookAssets :: any
		Equal(cafe[2][1], "Buildings/MET_Building_Cafe_L1")
		Equal(cafe[3][1], "Buildings/MET_Building_Cafe_L2")
		for _, kind in { "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" } do
			local byVersion = Buildings.Specs[kind].lookAssets :: any
			Equal(byVersion[2][1], `{byVersion[3][1]}_Look2`, `{kind} : v2 = « _Look2 »`)
		end
		local garage = Buildings.Specs.Groomer
		Equal((garage.lookAssets :: any)[2][1], "Buildings/MET_Building_GroomerGarage_A_Look2")
		Equal((garage.lookAssets :: any)[3][1], "Buildings/MET_Building_GroomerGarage_A")
		Equal(table.concat(garage.solidParts :: { string }, ","), "Concrete,WoodDark,Stone,Timber")
		for version = 1, 3 do
			local model = BuildingModels.Create("Groomer", 1, version) :: Model
			True(model:FindFirstChild("Groomer") ~= nil, `garage v{version} : dameuse garée (réaliste)`)
			model:Destroy()
		end
	end)

	LookRules.SetFinalLooks(finalBefore)

	test("DEC-185 : aspect final d'office : version 3, aucune plaque proposée ni vendue", function()
		local before = LookRules.SetFinalLooks(true)
		local ok, err = pcall(function()
			Equal(LookRules.Version({}, "o1"), LookRules.MaxVersion, "aspect final sans achat")
			local context = { open = true, objects = {}, upgrades = {} } :: any
			Equal(#LookRules.Offers(context), 0, "aucune offre")
			local accepted, reason = LookRules.Check(context, "Look_Visitors_2")
			True(accepted == false and reason == "Phase", "achat refusé")
		end)
		LookRules.SetFinalLooks(before)
		assert(ok, err)
	end)
end
