--!strict
-- U0BFixes.spec : lot U0-B (relecture QA du 2026-12-09, docs/reports/qa-correctifs-test-soir-2026-12-08.md). P1 : la nuit de l'histoire suit l'horloge du cycle (décalage admin / DayCycleSkip compris). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service (StoryService passe os.time() + DayCycleService.GetOffset() à StoryFacts.Of).
-- Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local Economy = require(Shared.Config.Economy)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local RateLimiter = require(Shared.Utilities.RateLimiter)
local Story = require(Shared.Config.Story)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local NOW = 1_800_000_000
local WAIT_MISSION = "Ch02M2" -- 2.2 « Les rumeurs du guichet » : attente seule (waitSeconds), sans grandeur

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

	-- ===== Tâche 5 : P5 (démolitions rapides), P10 (durée attendue avec le bonus) =====

	test("P5 : le seau local de GuidedBuildController ne laisse jamais passer ce que le serveur refuserait", function()
		local spec = Network.Remotes.SlopeRemove.rateLimit or Network.DefaultRateLimit
		local t = 0
		local function clock(): number
			return t
		end
		-- Mêmes réglages que GuidedBuildController (st.removeLimiter) et que Net côté serveur.
		local client = RateLimiter.new(spec.capacity, spec.refillPerSecond * 0.9, clock)
		local server = RateLimiter.new(spec.capacity, spec.refillPerSecond, clock)
		local owner = {} :: any -- joueur factice : le limiteur n'utilise que l'identité de la clé
		local random = Random.new(1208)
		local sent, refusedLocally = 0, 0
		for _ = 1, 500 do
			t += random:NextNumber() * 2
			if client:Consume(owner, "SlopeRemove") then
				sent += 1
				True(
					server:Consume(owner, "SlopeRemove"),
					`accepté par le client à t = {t} : jamais perdu au serveur`
				)
			else
				refusedLocally += 1
			end
		end
		True(sent > 0 and refusedLocally > 0, "rafales : des envois et des refus avec message")
		-- Cas du QA : 3 démolitions en moins de 2 s -> la 3e est refusée avec un message (plus de perte silencieuse).
		t += 100
		True(client:Consume(owner, "SlopeRemove"))
		t += 0.5
		True(client:Consume(owner, "SlopeRemove"))
		t += 0.5
		Equal(client:Consume(owner, "SlopeRemove"), false, "3e démolition rapide : refusée localement")
	end)

	test("P10 : ExpectedSeconds tient compte du bonus de vitesse (borné comme NewDrive)", function()
		local base = GroomerRules.ExpectedSeconds(316)
		Near(base, GroomerRules.BoardSeconds + 316 / GroomerRules.SpeedMps, 1e-9, "sans bonus : comme avant")
		Near(GroomerRules.ExpectedSeconds(316, 0), base, 1e-9)
		local fast = GroomerRules.ExpectedSeconds(316, 0.2)
		Near(fast, GroomerRules.BoardSeconds + 316 / (GroomerRules.SpeedMps * 1.2), 1e-9, "+20 % de vitesse")
		Near(GroomerRules.ExpectedSeconds(316, 5), GroomerRules.ExpectedSeconds(316, 0.25), 1e-9, "plafond 0,25")
		Near(GroomerRules.ExpectedSeconds(316, -1), base, 1e-9, "négatif : 0")
		Near(GroomerRules.ExpectedSeconds(316, 0 / 0), base, 1e-9, "NaN : 0")
		-- Cohérent avec la conduite simulée : accélérateur tenu, même bonus.
		local drive = GroomerRules.NewDrive(316, 0, 0.2)
		local now = 0
		while drive.phase ~= "Done" and now < 600 do
			now += 0.1
			GroomerRules.Intent(drive, now, true, 0)
			GroomerRules.Step(drive, now)
		end
		Near((drive.doneAt or 0) - drive.startedAt, fast, 0.25, "durée simulée = durée attendue")
	end)

	-- ===== Tâche 4 : attentes `waitSeconds` sauvegardées =====

	test("attentes : TickWaits compte les secondes des missions ouvertes, borne, retire à la réussite", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		True(wait > 2, "mission d'attente de référence")
		local story = StoryRules.Empty()
		local open: { [string]: StoryTypes.MissionState } = { [WAIT_MISSION] = "Open" }
		True(StoryRules.TickWaits(story, open, 1))
		Equal(story.waits[WAIT_MISSION], 1)
		StoryRules.TickWaits(story, open, 1)
		Equal(story.waits[WAIT_MISSION], 2)
		Equal(StoryRules.TickWaits(story, { [WAIT_MISSION] = "Locked" }, 1), false, "verrouillée : gardée")
		Equal(story.waits[WAIT_MISSION], 2)
		for _ = 1, wait + 10 do
			StoryRules.TickWaits(story, open, 1)
		end
		Equal(story.waits[WAIT_MISSION], wait, "bornée à waitSeconds")
		Equal(StoryRules.TickWaits(story, open, 1), false, "déjà au plafond : rien ne change")
		Equal(StoryRules.TickWaits(story, open, 0 / 0), false, "pas NaN : rien")
		story.done[WAIT_MISSION] = NOW
		True(StoryRules.TickWaits(story, { [WAIT_MISSION] = "Done" }, 1))
		Equal(story.waits[WAIT_MISSION], nil, "réussie : retirée")
		local other = StoryRules.Empty()
		Equal(StoryRules.TickWaits(other, { Ch01M1 = "Open" }, 1), false, "mission sans attente : rien")
		other.waits.Ch01M1 = 3
		True(StoryRules.TickWaits(other, {}, 1), "entrée d'une mission sans attente : retirée")
		Equal(other.waits.Ch01M1, nil)
	end)

	test("attentes : reconnexion, l'attente reprend où elle en était (réussite toujours en jeu)", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		local story = StoryRules.Empty()
		local open: { [string]: StoryTypes.MissionState } = { [WAIT_MISSION] = "Open" }
		for _ = 1, wait - 5 do
			StoryRules.TickWaits(story, open, 1)
		end
		local reloaded = StoryRules.Sanitize(StoryRules.Encode(story))
		Equal(reloaded.waits[WAIT_MISSION], wait - 5, "secondes attendues relues")
		local function inputOf(now: number, opened: { [string]: StoryTypes.OpenSnapshot }?): StoryRules.EvalInput
			return {
				story = reloaded,
				objectives = {},
				heritage = {},
				now = now,
				pads = {},
				facts = {},
				opened = opened or {},
			}
		end
		-- Nouvelle session : ouverture revue à NOW ; avant U0-B, il fallait de nouveau `wait` secondes.
		local opened = { [WAIT_MISSION] = { at = NOW, skiers = 0 } }
		Equal(StoryRules.WaitedSeconds(inputOf(NOW, opened), WAIT_MISSION), wait - 5)
		Equal(StoryRules.ConditionsMet(inputOf(NOW, opened), WAIT_MISSION), false, "encore 5 s")
		for _ = 1, 5 do
			StoryRules.TickWaits(reloaded, open, 1)
		end
		True(StoryRules.ConditionsMet(inputOf(NOW + 5, opened), WAIT_MISSION), "réussie 5 s après la reconnexion")
		Equal(StoryRules.ConditionsMet(inputOf(NOW + 5), WAIT_MISSION), false, "sans ouverture vue : jamais")
		Equal(table.find(StoryRules.CatchUp(inputOf(NOW + 5)), WAIT_MISSION), nil, "pas de rattrapage silencieux")
		-- Sans compte sauvegardé : comportement d'avant (durée depuis l'ouverture vue dans la session).
		local fresh = StoryRules.Empty()
		local plain: StoryRules.EvalInput = {
			story = fresh,
			objectives = {},
			heritage = {},
			now = NOW + wait,
			pads = {},
			facts = {},
			opened = opened,
		}
		True(StoryRules.ConditionsMet(plain, WAIT_MISSION), "durée en session seule")
		plain.now = NOW + wait - 1
		Equal(StoryRules.ConditionsMet(plain, WAIT_MISSION), false)
	end)

	test("attentes : Sanitize / Encode du champ facultatif w", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		local data, invalid = StoryRules.Sanitize({
			d = { Ch01M1 = NOW - 10 },
			f = {},
			p = 0,
			n = 0,
			w = { [WAIT_MISSION] = 42, Ch01M1 = 5, Ch99M9 = 3, Ch06M2b = 7 },
		})
		Equal(data.waits[WAIT_MISSION], 42)
		Equal(data.waits.Ch01M1, nil, "mission sans attente")
		Equal(data.waits.Ch99M9, nil, "mission inconnue")
		Equal(data.waits.Ch06M2b, nil, "mission à compte de skieurs, sans attente")
		Equal(invalid, 3)
		local long = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, w = { [WAIT_MISSION] = wait + 500 } })
		Equal(long.waits[WAIT_MISSION], wait, "attente raccourcie dans la Config : ramenée au plafond")
		for _, bad in { -1, 1.5, "x", 0 / 0 } :: { any } do
			local _, count = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, w = { [WAIT_MISSION] = bad } })
			Equal(count, 1, `valeur refusée : {bad}`)
		end
		local doneData, doneInvalid =
			StoryRules.Sanitize({ d = { [WAIT_MISSION] = NOW }, f = {}, p = 0, n = 0, w = { [WAIT_MISSION] = 10 } })
		Equal(doneData.waits[WAIT_MISSION], nil, "mission déjà réussie")
		Equal(doneInvalid, 1)
		local _, badShape = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, w = "x" })
		Equal(badShape, 1)
		local old, oldInvalid = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0 })
		Equal(oldInvalid, 0, "sauvegarde d'avant U0-B : aucun w")
		Equal(next(old.waits), nil)
		Equal(StoryRules.Encode(StoryRules.Empty()).w, nil, "vide : w absent (forme d'avant)")
		local encoded = StoryRules.Encode(data)
		local w = encoded.w
		assert(w ~= nil, "w présent")
		Equal(w[WAIT_MISSION], 42)
		w[WAIT_MISSION] = 1
		Equal(data.waits[WAIT_MISSION], 42, "copie : le profil n'est pas modifié par l'encodage")
	end)

	test("attentes : profil complet, aller-retour JSON sans changement de version, taille bornée", function()
		local original = PlayerData.Default(NOW)
		original.story.waits[WAIT_MISSION] = 17
		local encoded = PlayerData.Encode(original)
		Equal(encoded.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		local json = HttpService:JSONDecode(HttpService:JSONEncode(encoded))
		local data, err, _, corrections = PlayerData.Migrate(json, NOW)
		Equal(err, nil)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.story.waits[WAIT_MISSION], 17)
		-- Pire cas : une entrée par mission à attente, chacune au plafond.
		local story = StoryRules.Empty()
		local count = 0
		for _, id in Story.Order do
			local wait = Story.Missions[id].waitSeconds
			if wait ~= nil then
				story.waits[id] = wait
				count += 1
			end
		end
		local bytes = #HttpService:JSONEncode(StoryRules.Encode(story).w)
		True(bytes <= 20 * count, `w : {bytes} octets au pire pour {count} missions`)
	end)
end
