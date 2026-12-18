--!strict
-- HandsOnSave.spec : sauvegarde des achats du début de la « nouvelle boucle du début » (lot 5 ; Utilities/HandsOnSave, champ facultatif `handsOn` / clé `ho` de Types/PlayerData, HandsOnRules.Restore) : lecture défensive, ordre de déblocage toujours cohérent, aller-retour, partie existante inchangée. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnSave = require(Shared.Utilities.HandsOnSave)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local PlayerData = require(Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local S = HandsOnSave
local R = HandsOnRules
local NOW = 1_800_000_000

local function json(value: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

-- Première différence entre deux valeurs (tables comparées en profondeur, dans les deux sens) ; nil si identiques.
local function diff(a: unknown, b: unknown, path: string): string?
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return if a == b then nil else `{path} : {tostring(a)} ~= {tostring(b)}`
	end
	local ta, tb = a :: { [any]: unknown }, b :: { [any]: unknown }
	for key, value in ta do
		local found = diff(value, tb[key], `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	for key in tb do
		if ta[key] == nil then
			return `{path}.{tostring(key)} : absent d'un côté`
		end
	end
	return nil
end

local function fixedFor(corrections: { PlayerData.Correction }): number
	local count = 0
	for _, correction in corrections do
		if correction.field == "handsOn" then
			count += 1
		end
	end
	return count
end

return function(test: TestKit.TestFn)
	test("HandsOnSave : ordre figé (le rang d'un achat est écrit dans des sauvegardes)", function()
		Equal(table.concat(S.Order, ","), "GreenB,Carry4,NewSkis,Rack2,GreenC")
		Equal(S.MaxSteps, 5)
		True(table.isfrozen(S.Order))
		-- La liste du PC (Config) est le début de l'ordre sauvegardé, la verte C vient en dernier.
		for index, id in HandsOnStart.ShopOrder do
			Equal(S.Order[index], id)
		end
		Equal(S.Order[#HandsOnStart.ShopOrder + 1], "GreenC")
	end)

	test("HandsOnSave : lecture défensive (absent, vide, corrompu, hors bornes), jamais d'erreur", function()
		local function read(raw: unknown, steps: number, fixed: number, label: string)
			local gotSteps, gotFixed = S.Decode(raw)
			Equal(gotSteps, steps, label)
			Equal(gotFixed, fixed, `{label} (corrections)`)
		end
		read(nil, 0, 0, "absent : rien acheté, sans correction")
		read(0, 0, 0, "zéro")
		for steps = 1, S.MaxSteps do
			read(steps, steps, 0, `{steps} achat(s)`)
		end
		read("abc", 0, 1, "texte")
		read("3", 0, 1, "nombre écrit en texte : pas deviné")
		read({}, 0, 1, "table vide")
		read({ 3 }, 0, 1, "table")
		read(true, 0, 1, "booléen")
		read(0 / 0, 0, 1, "NaN")
		read(math.huge, 0, 1, "infini")
		read(-math.huge, 0, 1, "moins l'infini")
		read(-1, 0, 1, "négatif")
		read(2.5, 0, 1, "fraction : rien acheté plutôt qu'un achat inventé")
		read(6, S.MaxSteps, 1, "au-delà de la liste : borné")
		read(1e15, S.MaxSteps, 1, "très grand : borné")
		-- Écriture : rien acheté = aucune clé ; jamais plus que la liste ; jamais une valeur invalide.
		Nil(S.Encode(0))
		Nil(S.Encode(nil))
		Nil(S.Encode(0 / 0))
		Nil(S.Encode(-3))
		Nil(S.Encode(1.5))
		Nil(S.Encode("2"))
		Equal(S.Encode(3), 3)
		Equal(S.Encode(99), S.MaxSteps)
	end)

	test("HandsOnSave : ordre de déblocage toujours cohérent (jamais de verte C sans verte B)", function()
		for steps = 0, S.MaxSteps do
			local bought = S.Bought(steps)
			local count = 0
			for _ in bought do
				count += 1
			end
			Equal(count, steps)
			Equal(S.Steps(bought), steps, "aller-retour achats <-> étapes")
			for index, id in S.Order do
				Equal(bought[id] == true, index <= steps, `{id} à {steps} étape(s)`)
			end
		end
		True(S.Bought(4).GreenC == nil and S.Bought(5).GreenC == true and S.Bought(5).GreenB == true)
		-- Valeurs illisibles : rien acheté ; trop grandes : toute la liste, pas davantage.
		Nil(next(S.Bought("x")))
		Nil(next(S.Bought(-2)))
		Nil(next(S.Bought(nil)))
		Equal(S.Steps(S.Bought(42)), S.MaxSteps)
		-- Achats incohérents (jamais produits par le jeu) : seul le début de la liste compte.
		Equal(S.Steps({ GreenC = true }), 0, "verte C seule : rien")
		Equal(S.Steps({ GreenB = true, NewSkis = true }), 1, "trou dans la liste : on s'arrête avant")
		Equal(S.Steps({ Carry4 = true, NewSkis = true, Rack2 = true, GreenC = true }), 0)
		Equal(S.Steps({ GreenB = true, Autre = true } :: any), 1, "achat inconnu ignoré")
		Equal(S.Steps({ GreenB = 1 :: any }), 0, "valeur qui n'est pas vrai : pas acheté")
	end)

	test("HandsOnSave : champ facultatif `ho` (sans changer de schéma), partie existante inchangée", function()
		local fresh = PlayerData.Default(NOW)
		Equal(fresh.handsOn, 0, "profil neuf : rien acheté")
		local encoded = PlayerData.Encode(fresh) :: any
		Nil(encoded.ho, "rien acheté : aucune clé écrite")
		-- Partie EXISTANTE (sans `ho`) : relue à « rien acheté », sans correction, et réécrite à l'identique.
		local old = json(encoded)
		local data, err, _, corrections = PlayerData.Migrate(json(old), NOW)
		assert(data, `profil attendu ({tostring(err)})`)
		Equal(data.handsOn, 0)
		Equal(fixedFor(corrections), 0, "aucune correction")
		Equal(data.schemaVersion, fresh.schemaVersion, "même schéma")
		Nil(diff(json(PlayerData.Encode(data)), old, "disque"), "la partie existante repart identique sur disque")
	end)

	test("HandsOnSave : marque « nouveau début », parties neuves seulement", function()
		True(S.IsNewGame(true, false, 0), "jamais jouée, drapeau allumé")
		True(not S.IsNewGame(false, false, 0), "drapeau éteint")
		True(not S.IsNewGame(true, true, 0), "solde de départ déjà reçu")
		True(not S.IsNewGame(true, false, 1), "déjà une session : partie existante")
		True(not S.IsNewGame(true, true, 12), "partie d'un testeur")
		local base = json(PlayerData.Encode(PlayerData.Default(NOW)))
		Nil(base.ns, "aucune clé sans la marque")
		local old = PlayerData.Migrate(json(base), NOW)
		assert(old, "profil attendu")
		Equal(old.handsOnBorn, false, "partie d'avant : ancien début")
		old.handsOnBorn = true
		local written = json(PlayerData.Encode(old))
		Equal(written.ns, 1)
		local back, _, _, corrections = PlayerData.Migrate(json(written), NOW)
		assert(back, "profil relu")
		Equal(back.handsOnBorn, true, "gardée à la reconnexion")
		Equal(#corrections, 0)
		Equal(back.cents, old.cents, "aucun argent")
		written.ns = nil
		Nil(diff(written, base, "disque"), "rien d'autre ne change")
		for _, raw in { true, 2, "1", {} } :: { any } do
			local broken = json(base)
			broken.ns = raw
			local repaired = PlayerData.Migrate(broken, NOW)
			assert(repaired, "profil réparé")
			Equal(repaired.handsOnBorn, false, "valeur illisible : ancien début")
		end
	end)

	test("HandsOnSave : aller-retour écriture puis relecture, seul `ho` change", function()
		local fresh = PlayerData.Default(NOW)
		local base = json(PlayerData.Encode(fresh))
		for steps = 1, S.MaxSteps do
			local data = PlayerData.Migrate(json(base), NOW)
			assert(data, "profil attendu")
			data.handsOn = steps
			local written = json(PlayerData.Encode(data))
			Equal(written.ho, steps, "clé écrite")
			True(#HttpService:JSONEncode(written.ho) <= 1, "un chiffre sur disque")
			local back, _, _, corrections = PlayerData.Migrate(json(written), NOW)
			assert(back, "profil relu")
			Equal(back.handsOn, steps)
			Equal(fixedFor(corrections), 0)
			Equal(back.schemaVersion, fresh.schemaVersion, "même schéma")
			Equal(back.cents, data.cents, "relire les achats ne crédite ni ne débite rien")
			-- Tout le reste du profil est identique : seul `ho` a été ajouté.
			written.ho = nil
			Nil(diff(written, base, "disque"), `{steps} achat(s) : rien d'autre ne change`)
		end
	end)

	test("HandsOnSave : `ho` corrompu sur disque : réparé, noté, jamais une erreur de chargement", function()
		local base = json(PlayerData.Encode(PlayerData.Default(NOW)))
		local cases: { { raw: any, steps: number } } = {
			{ raw = "abc", steps = 0 },
			{ raw = {}, steps = 0 },
			{ raw = { 1, 2 }, steps = 0 },
			{ raw = true, steps = 0 },
			{ raw = -2, steps = 0 },
			{ raw = 2.5, steps = 0 },
			{ raw = 99, steps = S.MaxSteps },
		}
		for _, case in cases do
			local broken = json(base)
			broken.ho = case.raw
			local repaired, err, _, corrections = PlayerData.Migrate(broken, NOW)
			assert(repaired, `profil réparé ({tostring(err)})`)
			Equal(repaired.handsOn, case.steps, tostring(case.raw))
			Equal(fixedFor(corrections), 1, `correction notée ({tostring(case.raw)})`)
			-- Rien d'autre n'est touché par la réparation.
			local rewritten = json(PlayerData.Encode(repaired))
			rewritten.ho = nil
			Nil(diff(rewritten, base, "disque"))
		end
	end)

	test("HandsOnSave : reprise à la reconnexion (achats, portée, prix par client), sans argent", function()
		local state = R.New(0)
		Equal(R.Restore(state, 0).carryMax, HandsOnStart.CarryPairs)
		Nil(next(R.Restore(state, 0).bought))
		Nil(next(R.Restore(state, "x").bought), "valeur illisible : rien acheté")
		local one = R.Restore(state, 1)
		True(one ~= state, "état neuf")
		Nil(next(state.bought), "l'état d'entrée n'est jamais modifié")
		Equal(one.bought.GreenB, true)
		Equal(one.carryMax, HandsOnStart.CarryPairs, "verte B seule : portée de départ")
		Equal(one.paidCents, 0, "aucun argent")
		Equal(R.StampEach(one.bought, 0), 38)
		Equal(R.SkisEach(one.bought), 53)
		Equal(R.ShopOffer(one.bought, 0), "Carry4", "le PC propose la suite")
		local two = R.Restore(state, 2)
		Equal(two.carryMax, HandsOnStart.CarryPairsMax, "porter 4 paires retrouvé")
		Equal(R.ShopOffer(two.bought, 0), "NewSkis")
		local four = R.Restore(state, 4)
		True(R.ChainDone(four.bought), "liste finie : Léa peut se débloquer")
		Equal(R.SkisEach(four.bought), 74)
		Nil(R.ShopOffer(four.bought, 0))
		Equal(R.ShopOffer(four.bought, 1), "GreenC")
		local five = R.Restore(state, 5)
		Equal(R.StampEach(five.bought, 1), 71)
		Equal(R.SkisEach(five.bought), 99)
		Nil(R.ShopOffer(five.bought, 5), "tout est acheté")
		-- Un achat retrouvé ne se rachète pas.
		Equal(R.Buy(five, "GreenC"), five)
		Equal(R.Buy(one, "GreenB"), one)
		-- Acheter dans l'ordre fait avancer la sauvegarde d'une étape à la fois.
		local grown = state
		for index, id in S.Order do
			grown = R.Buy(grown, id)
			Equal(S.Steps(grown.bought), index, id)
		end
	end)
end
