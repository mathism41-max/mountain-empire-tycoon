--!strict
-- StoryChapters.spec : tests des chapitres 2 à 7 de l'histoire (Config/Story, Utilities/StoryRules, Utilities/StoryFacts) : ouverture des chapitres en chaîne, missions jamais ouvertes avant leur chapitre, conditions sur les grandeurs du profil, attentes et skieurs depuis l'ouverture vue dans la session, repli de la 2.3, rattrapage silencieux sans condition passagère, parcours complet sans blocage, budget de la sauvegarde. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. StoryService (sonde du Guide, instants d'ouverture) se vérifie en Play (MET_Debug Story).
-- Référence : docs/design/STORY_CH2_7_INTEGRATION.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local HeritageTypes = require(Shared.Types.Heritage)
local Limits = require(Shared.Config.Limits)
local PlayerData = require(Shared.Types.PlayerData)
local Story = require(Shared.Config.Story)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local V1Rules = require(Shared.Utilities.V1Rules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local PADS = { Notebook = NOW - 3_600 }

type Facts = StoryTypes.Facts

local function input(
	done: { [string]: number }?,
	facts: Facts?,
	opened: { [string]: StoryTypes.OpenSnapshot }?,
	objectives: { [string]: number }?
): StoryRules.EvalInput
	local story = StoryRules.Empty()
	for id, at in done or {} do
		story.done[id] = at
	end
	return {
		story = story,
		objectives = objectives or {},
		heritage = {},
		now = NOW,
		pads = PADS,
		facts = facts or {},
		opened = opened or {},
	}
end

-- Toutes les missions jusqu'à `last` (exclue) dans l'ordre de la Config, réussies.
local function doneBefore(last: string): { [string]: number }
	local done: { [string]: number } = {}
	for _, id in Story.Order do
		if id == last then
			break
		end
		done[id] = NOW - 100
	end
	return done
end

return function(test: TestKit.TestFn)
	-- ===== Configuration =====

	test("Config : 7 chapitres, 33 missions au format ChNNM…, chaîne de fin des chapitres", function()
		Equal(Story.CurrentChapter, 7)
		Equal(#Story.Order, 33)
		Equal(Story.Chapters[2].opensOnPad, "Notebook", "DEC-053 inchangé")
		local perChapter: { [number]: number } = {}
		for _, id in Story.Order do
			local spec = Story.Missions[id]
			True(string.match(id, "^Ch%d%dM%w+$") ~= nil, `{id} : lu par Strings.StoryMission`)
			True(#id <= 7, `{id} : identifiant court (sauvegarde)`)
			perChapter[spec.chapter] = (perChapter[spec.chapter] or 0) + 1
		end
		for chapter = 1, 7 do
			True((perChapter[chapter] or 0) <= 6, `chapitre {chapter} : 6 missions au plus (pire cas de SaveV8.spec)`)
		end
		for index = 3, 7 do
			local last = Story.Chapters[index].afterMission
			assert(last, "fin du chapitre précédent")
			Equal(Story.Missions[last].chapter, index - 1)
		end
		Equal(#Story.Souvenirs, 16, "souvenirs 1 à 16 (CHAPITRES_02_07_RESUME §3)")
		Equal(Story.Souvenirs[4], "StationBadge", "rangs sauvegardés du chapitre 1 inchangés")
	end)

	test("sauvegarde : aucun nouveau champ, missions sous les plafonds du schéma (pas de nouvelle version)", function()
		True(#Story.Order <= Limits.SchemaMaxMissions, "story.done / story.finds sous SchemaMaxMissions")
		True(#Story.Order <= 42, "pire cas de SaveV8.spec : 42 missions de 6 caractères mesurées")
		True(#Story.Souvenirs <= Limits.SchemaMaxSouvenirs)
		local text = StoryRules.MissionsAttribute(StoryRules.States(input()))
		True(#text < 1_024, `attribut StoryMissions : {#text} caractères < 1 024`)
	end)

	-- ===== Chapitres =====

	test(
		"chapitres : 2 au carnet, puis en chaîne (palier ET fin du précédent), 3 aussi dès la section 3",
		function()
			local story = StoryRules.Empty()
			Equal(StoryRules.ChapterOf(PADS, story, {}), 2)
			Equal(StoryRules.ChapterOf({}, story, { ChairSections = 3 }), 1, "jamais sans le chapitre 2")
			Equal(StoryRules.ChapterOf(PADS, story, { ChairSections = 2 }), 2, "section 2 sans la fin du chapitre 2")
			Equal(
				StoryRules.ChapterOf(PADS, story, { ChairSections = 3 }),
				3,
				"section 3 achetée : ouvert quand même"
			)
			story.done.Ch02M3 = NOW
			Equal(StoryRules.ChapterOf(PADS, story, { ChairSections = 2 }), 3)
			Equal(StoryRules.ChapterOf(PADS, story, { ChairSections = 2, GuideBest = 3 }), 3, "4 attend la fin du 3")
			story.done.Ch03M2 = NOW
			Equal(StoryRules.ChapterOf(PADS, story, { ChairSections = 3, GuideBest = 1 }), 4)
			story.done.Ch04M3 = NOW
			story.done.Ch05M3 = NOW
			story.done.Ch06M3 = NOW
			local all = { ChairSections = 3, GuideBest = 1, Treehouse = 1, Hotel = 1, Lights = 4 }
			Equal(StoryRules.ChapterOf(PADS, story, all), 7)
			all.Treehouse = 0
			Equal(StoryRules.ChapterOf(PADS, story, all), 4, "un palier manquant arrête la chaîne")
			Equal(StoryRules.ChapterOf(PADS), 2, "ancien appel (pads seuls) : comme avant")
		end
	)

	test("missions : jamais ouvertes avant leur chapitre ; 2.1 sur les sections 1 et 2 du télésiège", function()
		local closed = input(nil, { ChairSections = 2 })
		closed.pads = {}
		Equal(StoryRules.MissionState(closed, "Ch02M1"), "Locked", "sans le carnet")
		local open = input(nil, { ChairSections = 1 })
		Equal(StoryRules.MissionState(open, "Ch02M1"), "Open")
		Equal(StoryRules.ConditionsMet(open, "Ch02M1"), false, "1 section")
		Equal(StoryRules.NextCompletion(input(nil, { ChairSections = 2 })), "Ch02M1")
		Equal(StoryRules.MissionState(input(), "Ch02M2"), "Locked", "les rumeurs attendent la Lueur (1.3)")
		Equal(StoryRules.MissionState(input({ Ch01M3 = NOW }), "Ch02M2"), "Open")
	end)

	test("attente : comptée depuis l'ouverture vue dans la session, jamais sans elle", function()
		local done = { Ch01M3 = NOW - 500 }
		Equal(StoryRules.ConditionsMet(input(done), "Ch02M2"), false, "pas d'instant d'ouverture")
		local seconds = Story.Missions.Ch02M2.waitSeconds or 0
		True(seconds > 0)
		local early = input(done, nil, { Ch02M2 = { at = NOW - seconds + 1, skiers = 0 } })
		Equal(StoryRules.ConditionsMet(early, "Ch02M2"), false)
		local late = input(done, nil, { Ch02M2 = { at = NOW - seconds, skiers = 0 } })
		Equal(StoryRules.ConditionsMet(late, "Ch02M2"), true)
	end)

	test("repli de la 2.3 : ouverte dès la section 3, même sans 2.1 et 2.2", function()
		Equal(StoryRules.MissionState(input(nil, { ChairSections = 2 }), "Ch02M3"), "Locked")
		Equal(StoryRules.MissionState(input(nil, { ChairSections = 3 }), "Ch02M3"), "Open")
		Equal(StoryRules.MissionState(input({ Ch02M1 = NOW, Ch02M2 = NOW }), "Ch02M3"), "Open")
	end)

	test("4.2 Deux flocons (Guide), 3.S pierre d'Émile (sommet), secondaires sur les objectifs existants", function()
		local ch4 = doneBefore("Ch04M2")
		local facts = { ChairSections = 3, GuideBest = 1 }
		Equal(StoryRules.MissionState(input(ch4, facts), "Ch04M2"), "Open")
		Equal(StoryRules.ConditionsMet(input(ch4, facts), "Ch04M2"), false)
		Equal(StoryRules.ConditionsMet(input(ch4, { ChairSections = 3, GuideBest = 2 }), "Ch04M2"), true)
		Equal(StoryRules.ConditionsMet(input(nil, { SummitFound = 1 }), "Ch03MS"), true)
		Equal(Story.Missions.Ch04MA.objectives and Story.Missions.Ch04MA.objectives[1], "OpenSkiSchool")
		Equal(Story.Missions.Ch04MB.objectives and Story.Missions.Ch04MB.objectives[1], "ThirdSlope")
		Equal(Story.Missions.Ch05MA.objectives and Story.Missions.Ch05MA.objectives[1], "OpenAltBar")
		Equal(Story.Missions.Ch06M2a.objectives and Story.Missions.Ch06M2a.objectives[1], "Star4")
	end)

	test("manche 2 : skieurs accueillis depuis l'ouverture de la manche (session)", function()
		local gain = Story.Missions.Ch06M2b.gainSkiers or 0
		True(gain > 0)
		local opened = { Ch06M2b = { at = NOW - 10, skiers = 1_000 } }
		Equal(StoryRules.ConditionsMet(input(nil, { Skiers = 1_000 + gain - 1 }, opened), "Ch06M2b"), false)
		Equal(StoryRules.ConditionsMet(input(nil, { Skiers = 1_000 + gain }, opened), "Ch06M2b"), true)
		Equal(StoryRules.ConditionsMet(input(nil, { Skiers = 1_000_000 }), "Ch06M2b"), false, "sans ouverture vue")
	end)

	test("rattrapage silencieux : jamais une mission passagère (nuit, Fête, cabane du jour)", function()
		True(StoryRules.IsTransient("Ch05MS"))
		True(StoryRules.IsTransient("Ch07M2"))
		True(StoryRules.IsTransient("Ch05M1"))
		Equal(StoryRules.IsTransient("Ch02M1"), false)
		local done = doneBefore("Ch05M1")
		local facts = { ChairSections = 3, GuideBest = 2, Treehouse = 1, CabinToday = 1, Night = 1 }
		local live = input(done, facts)
		Equal(StoryRules.NextCompletion(live), "Ch05M1", "en jeu : réussie (trouvaille)")
		local caught = StoryRules.CatchUp(input(done, facts))
		Equal(table.find(caught, "Ch05M1"), nil, "au chargement : pas cochée en silence")
		local sections = StoryRules.CatchUp(input(nil, { ChairSections = 2 }))
		Equal(sections[1], "Ch02M1", "acquis du profil : cochée en silence (DEC-030)")
	end)

	test("parcours complet : toutes les missions se terminent, aucun blocage", function()
		local facts: Facts = {}
		for _, id in StoryTypes.FactIds do
			facts[id] = 1_000
		end
		local objectives: { [string]: number } = {}
		for _, id in Story.Order do
			for _, objective in Story.Missions[id].objectives or {} do
				objectives[objective] = NOW - 1_000
			end
		end
		local state = input(nil, facts, nil, objectives)
		local heritage = state.heritage :: any
		for _, id in { "OldSignGreen", "OldSignBlue", "OldSignRed" } do
			heritage[id] = HeritageTypes.CLEARED
		end
		local opened = state.opened or {}
		for _, id in Story.Order do
			opened[id] = { at = NOW - 10_000, skiers = 0 }
		end
		for _ = 1, 2 * #Story.Order do
			local id = StoryRules.NextCompletion(state) or StoryRules.AckTarget(state, "FirstGlow")
			if id == nil then
				break
			end
			state.story.done[id] = NOW
		end
		for _, id in Story.Order do
			True(state.story.done[id] ~= nil, `{id} terminée`)
		end
		Equal(StoryRules.ChapterOf(state.pads, state.story, facts), 7)
	end)

	-- ===== Grandeurs du profil =====

	test(
		"StoryFacts : grandeurs lues dans le profil (télésiège, décors, pistes, neige, Fête, garage, cabane)",
		function()
			local data = PlayerData.Default(NOW - 100)
			local empty = StoryFacts.Of(data, NOW)
			Equal(empty.ChairSections, 0)
			Equal(empty.Benches, 0)
			Equal(empty.MinSnow, 0, "sans piste")
			Equal(empty.Garage, 0)
			data.station.lifts = {
				{ id = 501, kind = "Chair", bottom = Vector2.zero, top = Vector2.one, level = 1, paid = 0 },
				{ id = 900, kind = "Chair", bottom = Vector2.zero, top = Vector2.one, level = 1, paid = 0 },
			} :: any
			data.upgrades[UpgradeRules.KeyFor(501)] = { Sections = 2 }
			data.upgrades[UpgradeRules.KeyFor(900)] = { Sections = 3 }
			local function decor(id: number, kind: string): any
				return {
					id = id,
					kind = kind,
					x = 0,
					z = 0,
					rot = 0,
					level = 1,
					paid = 0,
					gifted = false,
					colors = { 0, 0, 0 },
					fineRot = 0,
				}
			end
			data.station.buildings = { decor(1, "Bench"), decor(2, "Lamp"), decor(3, "BollardLight"), decor(4, "Tree") }
			data.station.slopes = {
				{ id = 10, width = 1, paid = 0, points = {}, snow = { 100, 80 } },
				{ id = 11, width = 1, paid = 0, points = {}, snow = { 40, 50 } },
			} :: any
			data.boosts.partyEndsAt = NOW + 60
			data.stats.skiersWelcomed = 321
			data.onboarding.pads.Garage = NOW - 50
			data.guide.best = 2
			local facts = StoryFacts.Of(data, NOW)
			Equal(facts.ChairSections, 2, "premier télésiège (plus petit identifiant), comme le portillon du sommet")
			Equal(facts.Benches, 1)
			Equal(facts.Lights, 2, "famille Lighting : lampadaire et borne")
			Equal(facts.Slopes, 2)
			Equal(facts.MinSnow, 45)
			Equal(facts.MaxSnow, 90)
			Equal(facts.Party, 1)
			Equal(StoryFacts.Of(data, NOW + 61).Party, 0, "Fête finie")
			Equal(facts.Skiers, 321)
			Equal(facts.Garage, 1)
			Equal(facts.GuideBest, 2)
			Equal(facts.Treehouse, 0)
			Equal(facts.CabinToday, 0)
			data.v1 = V1Rules.WithChocolateDay(
				V1Rules.WithPlate(V1Rules.WithPlate(0, "Treehouse1"), "Treehouse2"),
				V1Rules.UtcDay(NOW)
			)
			local cabin = StoryFacts.Of(data, NOW)
			Equal(cabin.Treehouse, 1)
			Equal(cabin.CabinToday, 1, "chocolat pris aujourd'hui = entrée dans la cabane finie")
			Equal(StoryFacts.Of(data, NOW + 86_400).CabinToday, 0, "le lendemain")
			True(string.find(StoryFacts.Text(facts), "ChairSections=2", 1, true) ~= nil, "texte MET_Debug")
		end
	)

	test("StoryFacts : un banc posé sur un emplacement du front de neige compte (hors Bench1, 15/12)", function()
		local data = PlayerData.Default(NOW - 100)
		local filled = { object = 0, base = 1, pinned = false }
		local empty = { object = 0, base = 0, pinned = false }
		data.models.decor.Bench = { filled }
		Equal(StoryFacts.Of(data, NOW).Benches, 0, "Bench1 (banc du Réveil) seul : la mission attend un autre banc")
		data.models.decor.Bench = { filled, empty, filled }
		Equal(
			StoryFacts.Of(data, NOW).Benches,
			1,
			"un 2e emplacement de banc rempli valide « Le banc des habitués »"
		)
	end)

	test("StoryFacts : nuit du cycle commun (DayCycleRules)", function()
		local data = PlayerData.Default(NOW - 100)
		local seenDay, seenNight = false, false
		for step = 0, DayCycleRules.CycleSeconds() // 60 do
			local now = NOW + step * 60
			local night = DayCycleRules.State(now).phase == "Night"
			Equal(StoryFacts.Of(data, now).Night, if night then 1 else 0)
			seenDay = seenDay or not night
			seenNight = seenNight or night
		end
		True(seenDay and seenNight, "un cycle complet a un jour et une nuit")
		local ch5 = doneBefore("Ch05MA")
		local day = { ChairSections = 3, GuideBest = 2, Treehouse = 1, Night = 0 }
		Equal(StoryRules.MissionState(input(ch5, day), "Ch05MS"), "Open")
		Nil(StoryRules.NextCompletion(input(ch5, day)), "secrète de nuit : rien le jour")
		day.Night = 1
		Equal(StoryRules.NextCompletion(input(ch5, day)), "Ch05MS", "la nuit venue")
	end)
end
