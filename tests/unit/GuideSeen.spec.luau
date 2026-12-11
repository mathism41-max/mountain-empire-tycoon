--!strict
-- GuideSeen.spec : guides déjà vus (DEC-157 point 5 ; Utilities/GuideSeenRules, champ facultatif `guides` / clé `gd` de Types/PlayerData, Remote GuideSeen) : catalogue figé, bits, forme disque, lecture défensive, attribut, validation de la Remote, aller-retour de sauvegarde, taille. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GuideSeenRules = require(Shared.Utilities.GuideSeenRules)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local G = GuideSeenRules
local NOW = 1_800_000_000

local function json(value: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

return function(test: TestKit.TestFn)
	test("GuideSeen : catalogue figé (aides du projecteur en tête, place pour tous)", function()
		True(#G.Ids <= G.WordBits * G.MaxWords)
		-- Rangs figés : ces 7 bits sont écrits dans des sauvegardes, ils ne bougent jamais.
		local frozen =
			{ "HintPad", "HintServe", "HintHire", "HintUpgrade", "HintSkillOpen", "HintSkill", "HintCapacity" }
		for index, id in frozen do
			Equal(G.IndexOf(id), index, id)
		end
		for _, notion in SpotlightRules.Notions do
			True(G.IsGuide(notion.id), `{notion.id} sauvegardable`)
		end
		-- Les 6 guides obligatoires de DEC-157 point 7 ont leur bit.
		for _, id in { "HintPad", "HintServe", "GuideFirstBuy", "GuideMarcelChest", "GuideBuild", "HintSkill" } do
			True(G.IsGuide(id), id)
		end
		Equal(G.IsGuide("Arrival"), false)
		Equal(G.IsGuide(42), false)
		Nil(G.IndexOf(nil))
	end)

	test("GuideSeen : poser, lire, oublier", function()
		local words = G.New()
		Equal(G.Has(words, "HintPad"), false)
		Equal(G.Set(words, "HintPad"), true, "nouveau")
		Equal(G.Set(words, "HintPad"), false, "déjà vu : rien à écrire")
		True(G.Has(words, "HintPad"))
		Equal(G.Set(words, "Card8"), true, "dernier guide (2e entier)")
		True(G.Has(words, "Card8"))
		Equal(G.Has(words, "HintServe"), false)
		Equal(G.Set(words, "Inconnu"), false)
		Equal(G.Clear(words), 2, "« Revoir les aides » : tout est oublié")
		Equal(G.Has(words, "HintPad"), false)
		Nil(G.Encode(words), "plus rien sur le disque")
	end)

	test("GuideSeen : forme disque compacte et lecture défensive", function()
		local words = G.New()
		Nil(G.Encode(words), "rien vu : aucune clé écrite")
		G.Set(words, "HintPad")
		G.Set(words, "HintSkill")
		local encoded = G.Encode(words)
		assert(encoded, "forme disque")
		Equal(#encoded, 1, "zéros de fin retirés")
		local back, fixed = G.Decode(json(encoded))
		Equal(fixed, 0)
		True(G.Has(back, "HintPad") and G.Has(back, "HintSkill"))
		local _, absent = G.Decode(nil)
		Equal(absent, 0, "absent : rien vu, sans correction")
		local garbage, bad = G.Decode("x")
		Equal(bad, 1)
		Nil(G.Encode(garbage))
		local _, negative = G.Decode({ -1, 0.5, 2 ^ 40 })
		Equal(negative, 3, "entiers invalides comptés")
		local _, long = G.Decode({ 1, 1, 1, 1, 1, 1 })
		Equal(long, 2, "au-delà de MaxWords : écarté")
		local _, keyed = G.Decode({ a = 1 })
		Equal(keyed, 1, "clé texte écartée")
		-- Bit d'un guide inconnu (serveur plus récent) : gardé tel quel.
		local future = G.Decode({ 0, 0, 2 ^ 29 })
		Equal(future[3], 2 ^ 29)
	end)

	test("GuideSeen : attribut GuidesSeen (aller-retour, valeur folle ignorée)", function()
		local words = G.New()
		Equal(G.ToAttribute(words), "")
		G.Set(words, "HintSkillOpen")
		G.Set(words, "TabCrew")
		local text = G.ToAttribute(words)
		local seen = G.FromAttribute(text)
		True(seen.HintSkillOpen ~= nil and seen.TabCrew ~= nil)
		Nil(seen.HintPad)
		Equal(next(G.FromAttribute("1,abc")), nil)
		Equal(next(G.FromAttribute(42)), nil)
		Equal(next(G.FromAttribute(string.rep("1,", 60))), nil, "trop long")
	end)

	test("GuideSeen : Remote GuideSeen validée (liste fermée, façon de finir, nombre exact) et limitée", function()
		True(G.ValidSeenArgs("HintPad"))
		True(G.ValidSeenArgs("GuideBuild", "Finished"))
		True(G.ValidSeenArgs("HintSkill", "Skipped"))
		Equal(G.ValidSeenArgs("Arrival"), false, "une cinématique n'est pas un guide")
		Equal(G.ValidSeenArgs("HintPad", "Bravo"), false)
		Equal(G.ValidSeenArgs("HintPad", "Finished", 1), false, "argument en trop")
		Equal(G.ValidSeenArgs(nil), false)
		Equal(G.ValidSeenArgs({}), false)
		local spec = Network.Remotes.GuideSeen
		assert(spec, "GuideSeen déclarée")
		Equal(spec.direction, "ToServer")
		local limit = spec.rateLimit
		assert(limit, "limitée")
		True(limit.capacity <= 4 and limit.refillPerSecond <= 0.25, "4 en rafale, 1 toutes les 4 s")
		Equal(Network.Names.GuideSeen, "GuideSeen")
	end)

	test("GuideSeen : champ facultatif `gd` (sans changer de schéma), aller-retour et taille", function()
		local fresh = PlayerData.Default(NOW)
		Equal(next(fresh.guides), nil, "profil neuf : rien vu")
		local encoded = PlayerData.Encode(fresh) :: any
		Nil(encoded.gd, "rien vu : aucune clé écrite")
		-- Ancien profil (sans `gd`) : chargé sans correction.
		local data = PlayerData.Migrate(json(encoded), NOW)
		assert(data, "profil attendu")
		Equal(next(data.guides), nil)
		-- Tous les guides vus : relus à l'identique, quelques dizaines d'octets.
		for _, id in G.Ids do
			G.Set(data.guides, id)
		end
		local full = PlayerData.Encode(data) :: any
		assert(full.gd, "clé écrite")
		True(#HttpService:JSONEncode(full.gd) <= 40, `taille {#HttpService:JSONEncode(full.gd)} octets`)
		local back = PlayerData.Migrate(json(full), NOW)
		assert(back, "profil relu")
		for _, id in G.Ids do
			True(G.Has(back.guides, id), id)
		end
		Equal(back.schemaVersion, data.schemaVersion, "même schéma")
		-- `gd` illisible : rien vu, corrigé, jamais une erreur de chargement.
		local broken = json(encoded)
		broken.gd = "abc"
		local repaired, err, _, corrections = PlayerData.Migrate(broken, NOW)
		assert(repaired, `profil réparé ({err})`)
		Equal(next(repaired.guides), nil)
		local noted = false
		for _, correction in corrections do
			if correction.field == "guides" then
				noted = true
			end
		end
		True(noted, "correction notée")
	end)
end
