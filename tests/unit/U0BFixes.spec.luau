--!strict
-- U0BFixes.spec : lot U0-B (relecture QA du 2026-12-09, docs/reports/qa-correctifs-test-soir-2026-12-08.md). P1 : la nuit de l'histoire suit l'horloge du cycle (décalage admin / DayCycleSkip compris). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service (StoryService passe os.time() + DayCycleService.GetOffset() à StoryFacts.Of).
-- Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local Economy = require(Shared.Config.Economy)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local PlayerData = require(Shared.Types.PlayerData)
local Story = require(Shared.Config.Story)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local NOW = 1_800_000_000

-- Premier instant >= `from` dans la phase voulue (pas de 10 s, un cycle au plus).
local function firstIn(phase: string, from: number): number
	local t = from
	while DayCycleRules.State(t).phase ~= phase and t < from + DayCycleRules.CycleSeconds() do
		t += 10
	end
	return t
end

-- Décalage posé par DayCycleService.SkipPhaseForAdmin depuis `offset` (même formule, copiée ici).
local function adminSkip(offset: number, now: number): number
	local config = DayCycleRules.Default
	local state = DayCycleRules.State(now + offset)
	return (offset + math.ceil(state.secondsLeft) + 1) % (config.DaySeconds + config.NightSeconds)
end

local function evalInput(
	facts: StoryTypes.Facts,
	now: number,
	opened: { [string]: StoryTypes.OpenSnapshot }?
): StoryRules.EvalInput
	return {
		story = StoryRules.Empty(),
		objectives = {},
		heritage = {},
		now = now,
		pads = {},
		facts = facts,
		opened = opened or {},
	}
end

return function(test: TestKit.TestFn)
	-- ===== P1 : nuit de l'histoire = nuit du cycle du serveur =====

	test("P1 : StoryFacts.Of lit la nuit sur l'horloge du cycle (cycleNow), Fête sur l'heure réelle", function()
		local data = PlayerData.Default(NOW - 100)
		local day = firstIn("Day", NOW)
		local offset = adminSkip(0, day) -- bouton admin « Nuit » pressé en plein jour
		Equal(DayCycleRules.State(day + offset).phase, "Night", "le décalage admin donne bien la nuit")
		Equal(StoryFacts.Of(data, day).Night, 0, "sans horloge du cycle : heure réelle (jour)")
		Equal(StoryFacts.Of(data, day, day + offset).Night, 1, "nuit forcée : comptée par l'histoire")
		Equal(StoryFacts.Of(data, day, day).Night, 0, "décalage nul : comme avant")
		-- La Fête reste sur l'heure réelle : en cours jusqu'à day + 60, même si l'horloge du cycle est bien plus loin.
		data.boosts.partyEndsAt = day + 60
		Equal(StoryFacts.Of(data, day, day + 10_000).Party, 1, "Fête en cours (heure réelle)")
		Equal(StoryFacts.Of(data, day + 61, day - 10_000).Party, 0, "Fête finie à l'heure réelle")
		-- Retour au jour : seconde pression (nuit -> jour).
		local back = adminSkip(offset, day)
		Equal(DayCycleRules.State(day + back).phase, "Day")
		Equal(StoryFacts.Of(data, day, day + back).Night, 0, "seconde pression : jour pour l'histoire aussi")
	end)

	test("P1 : pour tout décalage, Night = phase du ciel à os.time() + décalage", function()
		local data = PlayerData.Default(NOW - 100)
		local cycle = DayCycleRules.CycleSeconds()
		for offset = 0, cycle, 37 do
			local expected = if DayCycleRules.State(NOW + offset).phase == "Night" then 1 else 0
			Equal(StoryFacts.Of(data, NOW, NOW + offset).Night, expected, `décalage {offset}`)
		end
	end)

	test("P1 : missions de nuit (6.S, 7.1, 7.2, 7.3) remplies pendant une nuit forcée", function()
		local data = PlayerData.Default(NOW - 100)
		data.station.slopes = {
			{ id = 10, width = 1, paid = 0, points = {}, snow = { 100, 100 } },
			{ id = 11, width = 1, paid = 0, points = {}, snow = { 60, 60 } },
		} :: any
		local day = firstIn("Day", NOW)
		data.boosts.partyEndsAt = day + 600
		local offset = adminSkip(0, day)
		local forced = StoryFacts.Of(data, day, day + offset)
		local real = StoryFacts.Of(data, day)
		for _, id in { "Ch06MS", "Ch07M2", "Ch07M3" } do
			True(StoryRules.FactsMet(forced, Story.Missions[id].facts), `{id} : remplie en nuit forcée`)
			Equal(StoryRules.FactsMet(real, Story.Missions[id].facts), false, `{id} : pas de jour (heure réelle)`)
		end
		-- 7.1 : de nuit + attente depuis l'ouverture vue dans la session.
		local wait = Story.Missions.Ch07M1.waitSeconds or 0
		local opened = { Ch07M1 = { at = day - wait, skiers = 0 } }
		True(StoryRules.ConditionsMet(evalInput(forced, day, opened), "Ch07M1"), "7.1 : nuit forcée + attente")
		Equal(StoryRules.ConditionsMet(evalInput(real, day, opened), "Ch07M1"), false, "7.1 : jour réel")
	end)

	-- ===== P3 : avancement de la 7.2 et piste de la prochaine sortie =====

	test("P3 : GroomerRules.PickSlope = la moins damée, à égalité la plus longue, puis la première", function()
		Equal(GroomerRules.PickSlope({}), nil, "aucune piste")
		Equal(GroomerRules.PickSlope({ { id = 4, mean = 80, length = 100 } }), 4)
		local three = {
			{ id = 1, mean = 100, length = 400 },
			{ id = 2, mean = 0, length = 150 },
			{ id = 3, mean = 0, length = 300 },
		}
		Equal(GroomerRules.PickSlope(three), 3, "égalité à 0 : la plus longue")
		three[3].mean = 100
		Equal(GroomerRules.PickSlope(three), 2, "seule piste à 0")
		three[2].mean = 100
		Equal(GroomerRules.PickSlope(three), 1, "toutes damées : la plus longue")
		local tie = { { id = 7, mean = 50, length = 200 }, { id = 8, mean = 50.005, length = 200 } }
		Equal(GroomerRules.PickSlope(tie), 7, "égalité parfaite : la première (ordre de la station)")
		local close = { { id = 7, mean = 50.005, length = 100 }, { id = 8, mean = 50, length = 200 } }
		Equal(GroomerRules.PickSlope(close), 8, "écart sous la tolérance : la plus longue")
		local nan = { { id = 5, mean = 0 / 0, length = 100 }, { id = 6, mean = 10, length = 100 } }
		Equal(GroomerRules.PickSlope(nan), 5, "NaN compté comme 0 (jamais choisi au hasard)")
		-- Rotation : chaque sortie dame entièrement sa piste, la suivante prend une AUTRE piste.
		local rotation = {
			{ id = 1, mean = 0, length = 300 },
			{ id = 2, mean = 0, length = 200 },
			{ id = 3, mean = 0, length = 100 },
		}
		local seen: { number } = {}
		for _ = 1, 3 do
			local id = GroomerRules.PickSlope(rotation)
			assert(id ~= nil, "une piste")
			table.insert(seen, id)
			rotation[id].mean = 100
		end
		Equal(table.concat(seen, ","), "1,2,3", "trois sorties, trois pistes différentes")
	end)

	test("P3 : StoryFacts.GroomedSlopes compte comme MinSnow (n == N exactement quand la 7.2 est remplie)", function()
		Equal(StoryFacts.SmoothSnow, Economy.Snow.GroomedLabel, "seuil de la 7.2 = « Damée »")
		local data = PlayerData.Default(NOW - 100)
		local groomed, total = StoryFacts.GroomedSlopes(data.station.slopes)
		Equal(groomed, 0)
		Equal(total, 0)
		local threshold = StoryFacts.SmoothSnow
		data.station.slopes = {
			{ id = 10, width = 1, paid = 0, points = {}, snow = { 100, 100 } },
			{ id = 11, width = 1, paid = 0, points = {}, snow = { threshold - 1, threshold + 0.5 } },
			{ id = 12, width = 1, paid = 0, points = {}, snow = nil },
		} :: any
		groomed, total = StoryFacts.GroomedSlopes(data.station.slopes)
		Equal(groomed, 1, "moyenne 59,75 : pas encore damée ; sans neige : 0")
		Equal(total, 3, "toutes les pistes tracées, comme le fait Slopes")
		local cases = {
			{ threshold, threshold },
			{ threshold - 0.25, threshold },
			{ threshold + 10, threshold - 0.5 },
			{ 0, 100 },
		}
		for _, pair in cases do
			data.station.slopes = {
				{ id = 10, width = 1, paid = 0, points = {}, snow = { pair[1] } },
				{ id = 11, width = 1, paid = 0, points = {}, snow = { pair[2] } },
			} :: any
			local n, count = StoryFacts.GroomedSlopes(data.station.slopes)
			local minSnow = StoryFacts.Of(data, NOW).MinSnow
			Equal(n == count, minSnow >= threshold, `cohérent avec MinSnow ({pair[1]}, {pair[2]})`)
		end
	end)

	-- ===== P2 : lissage des dameuses (le sien et celles des autres joueurs) =====

	test("P2 : GroomerRules.SmoothPose rejoint la pose du serveur en douceur, se recale si trop loin", function()
		local target = CFrame.new(10, 0, 0)
		Equal(GroomerRules.SmoothPose(nil, target, 1 / 60), target, "1re image : recalée")
		local start = CFrame.new(0, 0, 0)
		local step = GroomerRules.SmoothPose(start, target, 1 / 60)
		True(step.Position.X > 0 and step.Position.X < 10, "avance sans sauter")
		-- Indépendant de la cadence : 2 images de 1/120 s ≈ 1 image de 1/60 s.
		local half = GroomerRules.SmoothPose(GroomerRules.SmoothPose(start, target, 1 / 120), target, 1 / 120)
		Near(half.Position.X, step.Position.X, 1e-6, "même avance à 60 ou 120 images/s")
		local pose = start
		for _ = 1, 60 do
			pose = GroomerRules.SmoothPose(pose, target, 1 / 60)
		end
		Near(pose.Position.X, 10, 0.01, "rejointe en 1 s (retard ~0,1 s)")
		local far = CFrame.new(GroomerRules.SmoothSnap + 1, 0, 0)
		Equal(GroomerRules.SmoothPose(start, far, 1 / 60), far, "au-delà de SmoothSnap : recalée d'un coup")
		Equal(GroomerRules.SmoothPose(start, target, 0 / 0), target, "dt NaN : recalée")
		Equal(GroomerRules.SmoothPose(start, target, -1), target, "dt négatif : recalée")
		local long = GroomerRules.SmoothPose(start, target, 100)
		True(long.Position.X <= 10 + 1e-6, "grande pause : jamais au-delà de la cible")
	end)

	-- ===== P8 : la 7.3 ne réussit plus dans la même évaluation que la 7.2 =====

	test("P8 : 7.3 attend NightSceneSeconds depuis son ouverture, même si une Fête tourne déjà", function()
		local wait = Story.Missions.Ch07M3.waitSeconds
		assert(wait ~= nil, "7.3 : attente configurée")
		Equal(wait, Story.Missions.Ch07M1.waitSeconds, "même attente que la scène de nuit 7.1")
		local facts = { Night = 1, Party = 1 }
		local justOpened = { Ch07M3 = { at = NOW, skiers = 0 } }
		Equal(StoryRules.ConditionsMet(evalInput(facts, NOW, justOpened), "Ch07M3"), false, "à l'ouverture")
		Equal(StoryRules.ConditionsMet(evalInput(facts, NOW + wait - 1, justOpened), "Ch07M3"), false)
		True(StoryRules.ConditionsMet(evalInput(facts, NOW + wait, justOpened), "Ch07M3"), "après l'attente")
		local noParty = { Night = 1, Party = 0 }
		Equal(StoryRules.ConditionsMet(evalInput(noParty, NOW + wait, justOpened), "Ch07M3"), false, "sans Fête")
		Equal(StoryRules.IsTransient("Ch07M3"), true, "jamais cochée en silence au chargement")
	end)
end
