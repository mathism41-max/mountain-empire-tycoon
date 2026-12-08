--!strict
-- U0Story.spec : lot U0-A, tâche 2 (test du créateur, mission 7.3 : le compte « accueille N skieurs » repartait de zéro à chaque reconnexion). Point de départ du compte sauvegardé dans story.gains (StoryRules.SyncGains / GainBaseline / GainProgress, Sanitize, Encode), reconnexion simulée, réussite toujours en jeu (jamais rattrapée en silence), aller-retour du profil complet sans changement de version, taille bornée. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service (StoryService appelle SyncGains à chaque évaluation et marque le profil à sauvegarder).
-- Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlayerData = require(Shared.Types.PlayerData)
local Story = require(Shared.Config.Story)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local PADS = { Notebook = NOW - 3_600 }
local MISSION = "Ch06M2b" -- manche 2 « Les clients » : seule mission `gainSkiers` de la Config au 2026-12-09

type StoryData = StoryTypes.StoryData
type MissionState = StoryTypes.MissionState

-- Toutes les missions avant `last` (exclue), réussies.
local function doneBefore(story: StoryData, last: string)
	for _, id in Story.Order do
		if id == last then
			break
		end
		story.done[id] = NOW - 100
	end
end

local function input(
	story: StoryData,
	skiers: number,
	opened: { [string]: StoryTypes.OpenSnapshot }?
): StoryRules.EvalInput
	return {
		story = story,
		objectives = {},
		heritage = {},
		now = NOW,
		pads = PADS,
		-- Paliers des chapitres 3 à 6 atteints (Config/Story.Chapters) : la manche 2 peut s'ouvrir.
		facts = { ChairSections = 3, GuideBest = 1, Treehouse = 1, Hotel = 1, Skiers = skiers },
		opened = opened or {},
	}
end

local function gainMissions(): { string }
	local list: { string } = {}
	for _, id in Story.Order do
		if Story.Missions[id].gainSkiers ~= nil then
			table.insert(list, id)
		end
	end
	return list
end

return function(test: TestKit.TestFn)
	test(
		"Config : missions « accueille N skieurs » connues (la 7.3 reste sans compte, contournement 3c0290f)",
		function()
			local list = gainMissions()
			True(#list >= 1)
			True(table.find(list, MISSION) ~= nil)
			Nil(Story.Missions.Ch07M3.gainSkiers, "7.3 : de nuit, une Fête suffit")
			Equal(next(StoryRules.Empty().gains), nil, "profil neuf : aucun compte")
		end
	)

	test("SyncGains : point de départ posé à l'ouverture, gardé ensuite, retiré à la réussite", function()
		local story = StoryRules.Empty()
		local open: { [string]: MissionState } = { [MISSION] = "Open" }
		True(StoryRules.SyncGains(story, open, 1_000), "mission ouverte : point de départ posé")
		Equal(story.gains[MISSION], 1_000)
		Equal(StoryRules.SyncGains(story, open, 1_050), false, "déjà posé : inchangé")
		Equal(story.gains[MISSION], 1_000)
		Equal(StoryRules.SyncGains(story, { [MISSION] = "Locked" }, 1_060), false, "verrouillée un instant : gardé")
		Equal(story.gains[MISSION], 1_000)
		story.done[MISSION] = NOW
		True(StoryRules.SyncGains(story, { [MISSION] = "Done" }, 1_200))
		Nil(story.gains[MISSION], "réussie : retiré")
		local other = StoryRules.Empty()
		Equal(StoryRules.SyncGains(other, { Ch01M1 = "Open" }, 5), false, "mission sans compte : rien")
		Nil(next(other.gains))
		other.gains.Ch01M1 = 3
		True(StoryRules.SyncGains(other, {}, 5), "entrée d'une mission sans compte : retirée")
		Nil(other.gains.Ch01M1)
		local reset = StoryRules.Empty()
		reset.gains[MISSION] = 900
		True(StoryRules.SyncGains(reset, { [MISSION] = "Open" }, 0), "skieurs remis à zéro (MET_Debug)")
		Equal(reset.gains[MISSION], 0)
		local nan = StoryRules.Empty()
		Equal(StoryRules.SyncGains(nan, { [MISSION] = "Open" }, 0 / 0), false)
		Nil(nan.gains[MISSION], "U0-B (U0A-06) : NaN, aucun départ posé (repli sur l'ouverture vue en session)")
	end)

	test("U0A-06 : un compteur invalide ne rabaisse jamais le point de départ ; une vraie baisse, si", function()
		local story = StoryRules.Empty()
		story.gains[MISSION] = 1_000
		local open: { [string]: MissionState } = { [MISSION] = "Open" }
		for _, bad in { 0 / 0, -1, math.huge } do
			Equal(StoryRules.SyncGains(story, open, bad), false, `valeur invalide {bad}`)
			Equal(story.gains[MISSION], 1_000, "départ gardé")
		end
		Equal(StoryRules.SyncGains(story, open, nil), false, "compteur absent")
		Equal(story.gains[MISSION], 1_000)
		-- Mission réussie : retirée même si le compteur est invalide (nettoyage indépendant du compteur).
		local done = StoryRules.Empty()
		done.gains[MISSION] = 10
		done.done[MISSION] = NOW
		True(StoryRules.SyncGains(done, { [MISSION] = "Done" }, 0 / 0))
		Nil(done.gains[MISSION])
		-- Le compte ne saute pas : avec un départ gardé, revenir à un compteur valide ne réussit pas la mission.
		local gain = Story.Missions[MISSION].gainSkiers or 0
		local opened = { [MISSION] = { at = NOW, skiers = 1_000 } }
		Equal(StoryRules.GainProgress(input(story, 1_000 + 5, opened), MISSION), 5)
		Equal(StoryRules.ConditionsMet(input(story, 1_000 + gain - 1, opened), MISSION), false)
		True(StoryRules.SyncGains(story, open, 0), "remise à zéro réelle (MET_Debug) : départ rabaissé")
		Equal(story.gains[MISSION], 0)
	end)

	test("réussite : le point de départ disparaît dans le même passage (ordre de StoryService.evaluate)", function()
		local gain = Story.Missions[MISSION].gainSkiers or 0
		local story = StoryRules.Empty()
		doneBefore(story, MISSION)
		story.gains[MISSION] = 500
		local opened = { [MISSION] = { at = NOW, skiers = 500 } }
		local state = input(story, 500 + gain, opened)
		-- evaluate : réussites d'abord (NextCompletion puis complete marque done), puis États, puis SyncGains.
		Equal(StoryRules.NextCompletion(state), MISSION)
		story.done[MISSION] = NOW
		local states = StoryRules.States(state)
		Equal(states[MISSION], "Done")
		True(StoryRules.SyncGains(story, states, 500 + gain))
		Nil(story.gains[MISSION], "retiré avant la sauvegarde de la réussite")
		Nil(StoryRules.Encode(story).g, "rien d'orphelin sur le disque")
	end)

	test("aller-retour JSON réel de g avec une grande valeur (2^31 - 1)", function()
		local story = StoryRules.Empty()
		story.gains[MISSION] = 2 ^ 31 - 1
		local json = HttpService:JSONEncode(StoryRules.Encode(story))
		local again, invalid = StoryRules.Sanitize(HttpService:JSONDecode(json))
		Equal(invalid, 0)
		Equal(again.gains[MISSION], 2 ^ 31 - 1, "valeur exacte après JSON")
	end)

	test("reconnexion : le compte continue depuis le point de départ sauvegardé", function()
		local gain = Story.Missions[MISSION].gainSkiers or 0
		True(gain > 1)
		local story = StoryRules.Empty()
		doneBefore(story, MISSION)
		local first = input(story, 1_000)
		Equal(StoryRules.MissionState(first, MISSION), "Open")
		StoryRules.SyncGains(story, StoryRules.States(first), 1_000)
		Equal(story.gains[MISSION], 1_000)
		-- Sauvegarde puis rechargement (le service perd `opened` : nouvelle session).
		local reloaded = StoryRules.Sanitize(StoryRules.Encode(story))
		Equal(reloaded.gains[MISSION], 1_000, "point de départ relu")
		local half = math.floor(gain / 2)
		local opened = { [MISSION] = { at = NOW, skiers = 1_000 + half } } -- revu « en cours » après la reconnexion
		StoryRules.SyncGains(reloaded, StoryRules.States(input(reloaded, 1_000 + half, opened)), 1_000 + half)
		Equal(reloaded.gains[MISSION], 1_000, "pas repris de zéro")
		Equal(StoryRules.GainProgress(input(reloaded, 1_000 + half, opened), MISSION), half)
		Equal(StoryRules.ConditionsMet(input(reloaded, 1_000 + gain - 1, opened), MISSION), false)
		True(StoryRules.ConditionsMet(input(reloaded, 1_000 + gain, opened), MISSION), "réussie au bon compte")
		Equal(StoryRules.GainProgress(input(reloaded, 1_000 + gain + 40, opened), MISSION), gain, "borné")
	end)

	test("réussite toujours EN JEU : jamais cochée en silence au chargement (trouvaille gardée)", function()
		local gain = Story.Missions[MISSION].gainSkiers or 0
		local story = StoryRules.Empty()
		doneBefore(story, MISSION)
		story.gains[MISSION] = 0
		local loading = input(story, gain + 10) -- aucune ouverture vue dans cette session
		Equal(StoryRules.ConditionsMet(loading, MISSION), false)
		Equal(table.find(StoryRules.CatchUp(loading), MISSION), nil, "pas de rattrapage silencieux")
		local live = input(story, gain + 10, { [MISSION] = { at = NOW, skiers = gain + 10 } })
		Equal(StoryRules.NextCompletion(live), MISSION, "dès qu'elle est revue en cours : réussie en jeu")
	end)

	test("sans point de départ sauvegardé : comportement d'avant (ouverture vue dans la session)", function()
		local gain = Story.Missions[MISSION].gainSkiers or 0
		local story = StoryRules.Empty()
		local opened = { [MISSION] = { at = NOW - 10, skiers = 500 } }
		Equal(StoryRules.ConditionsMet(input(story, 500 + gain - 1, opened), MISSION), false)
		True(StoryRules.ConditionsMet(input(story, 500 + gain, opened), MISSION))
		Nil(StoryRules.GainProgress(input(story, 0), MISSION), "rien à montrer sans départ")
		Nil(StoryRules.GainProgress(input(story, 0), "Ch01M1"), "mission sans compte")
	end)

	test("Sanitize / Encode : champ facultatif g, entrées invalides écartées et comptées", function()
		local data, invalid = StoryRules.Sanitize({
			d = { Ch01M1 = NOW - 10 },
			f = {},
			p = 0,
			n = 0,
			g = { [MISSION] = 1_234, Ch01M1 = 5, Ch99M9 = 3, Ch06M2a = 7 },
		})
		Equal(data.gains[MISSION], 1_234)
		Nil(data.gains.Ch01M1, "mission sans compte (et réussie)")
		Nil(data.gains.Ch99M9, "mission inconnue")
		Nil(data.gains.Ch06M2a, "mission sans compte")
		Equal(invalid, 3)
		local _, badValue = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, g = { [MISSION] = -1 } })
		Equal(badValue, 1, "valeur négative")
		local _, badFloat = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, g = { [MISSION] = 1.5 } })
		Equal(badFloat, 1, "valeur non entière")
		local doneData, doneInvalid =
			StoryRules.Sanitize({ d = { [MISSION] = NOW }, f = {}, p = 0, n = 0, g = { [MISSION] = 10 } })
		Nil(doneData.gains[MISSION], "mission déjà réussie : départ inutile")
		Equal(doneInvalid, 1)
		local _, badShape = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, g = "x" })
		Equal(badShape, 1)
		local old, oldInvalid = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0 })
		Equal(oldInvalid, 0, "sauvegarde d'avant U0-A : aucun g, rien à corriger")
		Nil(next(old.gains))
		Nil(StoryRules.Encode(StoryRules.Empty()).g, "vide : g absent (forme d'avant)")
		local encoded = StoryRules.Encode(data)
		local g = encoded.g
		assert(g ~= nil, "g présent")
		Equal(g[MISSION], 1_234)
		g[MISSION] = 1
		Equal(data.gains[MISSION], 1_234, "copie : le profil n'est pas modifié par l'encodage")
	end)

	test("profil complet : aller-retour sans changement de version ni correction", function()
		local original = PlayerData.Default(NOW)
		original.story.gains[MISSION] = 4_321
		local encoded = PlayerData.Encode(original)
		Equal(encoded.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		local data, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.story.gains[MISSION], 4_321)
		local before = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		before.story.g = nil
		local plain = PlayerData.Migrate(before, NOW)
		assert(plain, "profil d'avant U0-A relu")
		Nil(next(plain.story.gains))
	end)

	test("budget de sauvegarde (DEC-065) : au pire, une entrée par mission à compte", function()
		local story = StoryRules.Empty()
		for _, id in gainMissions() do
			story.gains[id] = 2 ^ 53 - 1
		end
		local again, invalid = StoryRules.Sanitize(StoryRules.Encode(story))
		Equal(invalid, 0)
		local count = 0
		for _ in again.gains do
			count += 1
		end
		Equal(count, #gainMissions())
		local bytes = #HttpService:JSONEncode(StoryRules.Encode(story).g)
		True(bytes <= 40 * #gainMissions(), `g : {bytes} octets au pire`)
	end)
end
