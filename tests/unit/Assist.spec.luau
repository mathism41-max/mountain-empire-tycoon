--!strict
-- Assist.spec : branchements des aides du nouveau début (DEC-108) demandés par l'ui-ux le 2026-12-09.
-- - « Revoir les aides » : Remote HintsReplay (aucun argument, rare), CinematicRules.ValidReplayArgs et Forget (seules
--   les aides du projecteur sont oubliées ; arrivée, réparation, Onboarding gardés).
-- - « File pleine » du téléski (aide « + capacité ») : VisitorRules.QueueFullStep, attribut Player LiftQueueFull.
-- Réglages `assist` (format 4) : Settings.spec. Propriétaire : lead-luau-developer.
-- Règles PURES : SpotlightController, CinematicService et VisitorService se vérifient en Play. Écrite le 2026-12-10,
-- NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local Cinematics = require(Shared.Config.Cinematics)
local ClientContract = require(Shared.Types.ClientContract)
local Network = require(Shared.Types.Network)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil
local Limits = require(Shared.Config.Limits)
local PlayerData = require(Shared.Types.PlayerData)

local NOW = 1_800_000_000

return function(test: TestKit.TestFn)
	test("HintsReplay : intention sans argument, client -> serveur, 1 jeton / 30 s", function()
		local spec = Network.Remotes.HintsReplay
		True(spec ~= nil, "Remote déclarée")
		Equal(spec.direction, "ToServer")
		Equal(spec.kind, "RemoteEvent")
		local limit = spec.rateLimit
		assert(limit, "seau attendu")
		Equal(limit.capacity, 1)
		True(limit.refillPerSecond <= 1 / 30 + 1e-12, "au plus une demande toutes les 30 s")
		Equal(Network.Names.HintsReplay, "HintsReplay")
		True(CinematicRules.ValidReplayArgs(), "aucun argument : accepté")
		Equal(CinematicRules.ValidReplayArgs(nil), false, "nil explicite refusé")
		Equal(CinematicRules.ValidReplayArgs("HintPad"), false, "un identifiant forgé est refusé")
		Equal(CinematicRules.ValidReplayArgs({}), false)
	end)

	test("Revoir les aides : seules les aides du projecteur sont oubliées", function()
		local hints: { string } = {}
		for _, spec in SpotlightRules.Notions do
			table.insert(hints, spec.id)
			True(table.find(Cinematics.SeenIds, spec.id) ~= nil, `aide {spec.id} déclarée dans SeenIds`)
		end
		True(#hints >= 7, "au moins les 7 aides du scénario")
		local set: { [string]: number } =
			{ Arrival = 1, Onboarding = 2, HintPad = 3, HintSkillOpen = 4, HintCapacity = 5 }
		Equal(CinematicRules.Forget(set, hints), 3)
		Equal(set.Arrival, 1, "arrivée gardée")
		Equal(set.Onboarding, 2, "prise en main gardée")
		-- QA m8 : oubliée = Forgotten (-1, déjà mesurée), plus publiée ni comptée comme vue.
		Equal(CinematicRules.Forgotten, -1)
		Equal(set.HintPad, CinematicRules.Forgotten)
		Equal(set.HintSkillOpen, CinematicRules.Forgotten)
		Equal(set.HintCapacity, CinematicRules.Forgotten)
		True(not CinematicRules.IsSeenValue(set.HintPad))
		True(CinematicRules.IsSeenValue(set.Arrival))
		Equal(CinematicRules.EncodeSeen(set), "Arrival,Onboarding", "aides oubliées non publiées")
		Equal(CinematicRules.Forget(set, hints), 0, "deuxième demande : rien à oublier")
		for _, id in hints do
			True(string.sub(id, 1, 4) == "Hint", `{id} : identifiant d'aide`)
		end
	end)

	test(
		"Revalidation QA 365a787 : « vu » se lit avec IsSeenValue partout ; 0 (vu avant le suivi) reste vu",
		function()
			Equal(CinematicRules.IsSeenValue(NOW), true, "horodatage")
			Equal(CinematicRules.IsSeenValue(0), true, "migration v4 -> v5 : Arrival = 0, arrivée longue déjà vue")
			Equal(CinematicRules.IsSeenValue(CinematicRules.Forgotten), false, "aide oubliée")
			Equal(CinematicRules.IsSeenValue(nil), false, "jamais vue")
			Equal(CinematicRules.IsSeenValue(0 / 0), false, "NaN")
			Equal(CinematicRules.IsSeenValue("1"), false, "pas un nombre")
			-- Ensemble migré (Arrival = 0) : l'arrivée reste publiée au client (sinon il rejouerait l'arrivée longue).
			local migrated: { [string]: number } = { Arrival = 0, HintPad = 5 }
			CinematicRules.Forget(migrated, { "HintPad" })
			Equal(CinematicRules.EncodeSeen(migrated), "Arrival")
			True(CinematicRules.DecodeSeen(CinematicRules.EncodeSeen(migrated)).Arrival ~= nil)
			-- L'oubli survit à la sauvegarde (sanitizeSeen garde -1) et compte toujours comme « pas vu ».
			local encoded = PlayerData.Encode(PlayerData.Default(NOW)) :: any
			encoded.cinematicsSeen =
				{ Arrival = 0, HintPad = CinematicRules.Forgotten, Heritage = CinematicRules.Forgotten }
			local data = PlayerData.Migrate(encoded, NOW)
			assert(data, "profil attendu")
			Equal(data.cinematicsSeen.HintPad, CinematicRules.Forgotten, "oubli gardé (déjà mesuré)")
			Equal(data.cinematicsSeen.Arrival, 0)
			-- « Heritage » ou une aide à -1 ne termine ni la réparation ni l'accueil (HeritageLiftRules, WelcomeService).
			Equal(HeritageLiftRules.IsRestored({ Heritage = CinematicRules.Forgotten }, { TBar6 = 1 }), false)
			Equal(HeritageLiftRules.RepairPending({ Heritage = CinematicRules.Forgotten }, { TBar6 = 1 }), true)
			Equal(HeritageLiftRules.IsRestored({ Heritage = 0 }, { TBar6 = 1 }), true, "0 = vu")
		end
	)

	test("QA M2 / m4 : « Heritage » écrit par le serveur seulement, jamais bloqué par le plafond", function()
		True(CinematicRules.IsServerSeenId("Heritage"))
		True(table.find(Cinematics.SeenIds, "Heritage") ~= nil, "toujours un identifiant connu (mesure)")
		for _, id in Cinematics.ServerSeenIds do
			True(table.find(Cinematics.SeenIds, id) ~= nil, `{id} déclaré dans SeenIds`)
			Equal(string.sub(id, 1, 4) == "Hint", false, "aucune aide n'est un identifiant serveur")
		end
		True(not CinematicRules.IsServerSeenId("Arrival"))
		True(not CinematicRules.IsServerSeenId(nil))
		local max = Limits.SchemaMaxCinematics
		-- Ensemble plein : d'abord un identifiant retiré de la Config, puis une aide, puis un autre ; jamais « Heritage ».
		local full: { [string]: number } = { Arrival = 1, HintPad = 2, HintServe = 3 }
		for index = 1, max - 4 do
			full[`Old{string.format("%02d", index)}`] = 10 + index
		end
		full.Zed = 5
		local count = 0
		for _ in full do
			count += 1
		end
		Equal(count, max)
		Equal(CinematicRules.RoomFor(full, "Heritage", max), "Old01", "identifiant retiré de la Config d'abord")
		local noUnknown: { [string]: number } = { Arrival = 1, FirstGlow = 2, HintServe = 3, HintPad = 4 }
		Equal(CinematicRules.RoomFor(noUnknown, "Heritage", 4), "HintPad", "puis une aide (ordre alphabétique)")
		Equal(CinematicRules.RoomFor({ Arrival = 1, FirstGlow = 2 }, "Heritage", 2), "Arrival", "puis un autre")
		Nil(CinematicRules.RoomFor({ Arrival = 1 }, "Heritage", 4), "place libre : rien à retirer")
		Nil(CinematicRules.RoomFor({ Heritage = 1 }, "Heritage", 1), "déjà là")
		-- Relecture d'un profil en surplus : « Heritage » gardé en priorité (sinon le téléski redevient en ruine).
		local encoded = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		encoded.startingBalanceGranted = true
		local many: { [string]: number } = { Heritage = NOW - 10 }
		for index = 1, max + 3 do
			many[`A{string.format("%02d", index)}`] = index
		end
		encoded.cinematicsSeen = many
		local data = PlayerData.Migrate(encoded, NOW)
		assert(data, "profil attendu")
		Equal(data.cinematicsSeen.Heritage, NOW - 10, "identifiant serveur gardé malgré le surplus")
		local kept = 0
		for _ in data.cinematicsSeen do
			kept += 1
		end
		Equal(kept, max)
	end)

	test("File pleine du téléski : 3 skieurs pendant 10 s sans interruption", function()
		local rule = VisitorRules.QueueFull
		Equal(rule.Skiers, 3)
		Equal(rule.Seconds, 10)
		local since, full = VisitorRules.QueueFullStep(nil, 3, 100)
		Equal(since, 100)
		Equal(full, false, "file longue depuis 0 s")
		since, full = VisitorRules.QueueFullStep(since, 4, 109.9)
		Equal(since, 100)
		Equal(full, false)
		since, full = VisitorRules.QueueFullStep(since, 3, 110)
		Equal(full, true, "10 s : pleine")
		since, full = VisitorRules.QueueFullStep(since, 2, 111)
		Nil(since, "file redevenue courte : compteur remis à zéro")
		Equal(full, false)
		since, full = VisitorRules.QueueFullStep(since, 5, 112)
		Equal(since, 112, "nouvelle file longue : on recompte")
		Equal(full, false)
		-- Valeurs illisibles : jamais pleine.
		Equal(select(2, VisitorRules.QueueFullStep(0, 0 / 0, 50)), false, "longueur NaN")
		Equal(select(2, VisitorRules.QueueFullStep(0, 9, 0 / 0)), false, "horloge NaN")
		Equal(select(2, VisitorRules.QueueFullStep(200, 9, 100)), false, "début dans le futur : repris à maintenant")
		Equal(ClientContract.PlayerAttributes.LiftQueueFull, "LiftQueueFull")
	end)
end
