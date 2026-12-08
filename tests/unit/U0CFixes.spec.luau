--!strict
-- U0CFixes.spec : lot U0-C (relecture sécurité U0-B du 2026-12-09, docs/reports/security-u0b-2026-12-09.md). U0B-01 : une mission à attente (`w`) ou à compte de skieurs (`g`) n'est JAMAIS rattrapée en silence au chargement, même avec l'ouverture déjà vue (2e rattrapage du service) et un compte sauvegardé au plafond ; durée de la Config baissée : réussite EN JEU au retour. U0B-02 : l'entrée `w` d'une mission réussie disparaît dans le même passage (PruneWaits) et n'est jamais écrite sur le disque (Encode). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service (StoryService.evaluate : CatchUp avant `ready`, puis NextCompletion / complete, States,
-- SyncGains, PruneWaits ; tickPlayer : TickWaits puis evaluate). U0B-05 (pire cas g + w) : SaveV8.spec.
-- Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Story = require(Shared.Config.Story)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local PADS = { Notebook = NOW - 3_600 }
local WAIT_MISSION = "Ch02M2" -- 2.2 « Les rumeurs du guichet » : attente seule
local GAIN_MISSION = "Ch06M2b" -- manche 2 « Les clients » : compte de skieurs
local SUMMIT_WAIT = "Ch05M2" -- 5.2 « Six pierres » : sommet trouvé + attente

type StoryData = StoryTypes.StoryData
type OpenSnapshot = StoryTypes.OpenSnapshot

-- Toutes les missions avant `last` (exclue), réussies.
local function doneBefore(story: StoryData, last: string)
	for _, id in Story.Order do
		if id == last then
			break
		end
		story.done[id] = NOW - 100
	end
end

-- Grandeurs larges (chapitres 3 à 7 ouverts, sommet trouvé), skieurs donnés ; jamais de nuit ni de Fête.
local function facts(skiers: number): StoryTypes.Facts
	local out: StoryTypes.Facts = {}
	for _, id in StoryTypes.FactIds do
		out[id] = 1_000
	end
	out.Night = 0
	out.Party = 0
	out.CabinToday = 0
	out.Skiers = skiers
	return out
end

local function input(
	story: StoryData,
	now: number,
	skiers: number,
	opened: { [string]: OpenSnapshot }?
): StoryRules.EvalInput
	return {
		story = story,
		objectives = {},
		heritage = {},
		now = now,
		pads = PADS,
		facts = facts(skiers),
		opened = opened or {},
	}
end

return function(test: TestKit.TestFn)
	-- ===== U0B-01 : jamais de rattrapage silencieux d'une attente ou d'un compte =====

	test("U0B-01 : IsInGameOnly couvre attente, compte de skieurs et conditions passagères", function()
		True(StoryRules.IsInGameOnly(WAIT_MISSION), "attente")
		True(StoryRules.IsInGameOnly(GAIN_MISSION), "compte de skieurs")
		True(StoryRules.IsInGameOnly(SUMMIT_WAIT), "grandeur durable + attente")
		True(StoryRules.IsInGameOnly("Ch07M2"), "passagère (nuit)")
		Equal(StoryRules.IsInGameOnly("Ch02M1"), false, "acquis du profil seul")
		Equal(StoryRules.IsInGameOnly("Ch99M9"), false, "inconnue")
		for _, id in Story.Order do
			local spec = Story.Missions[id]
			if spec.waitSeconds ~= nil or spec.gainSkiers ~= nil then
				True(StoryRules.IsInGameOnly(id), `{id} : réussite en jeu seulement`)
			end
		end
	end)

	test("U0B-01 : attente au plafond + ouverture déjà vue (2e rattrapage) : rien coché en silence", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		local story = StoryRules.Empty()
		doneBefore(story, WAIT_MISSION)
		story.waits[WAIT_MISSION] = wait
		-- 1er evaluate du service (ProfileLoaded, pas prêt) : `opened` rempli ; 2e (ValleyOccupied, pas prêt) : CatchUp
		-- avec ce `opened` (c'était le chemin du constat U0B-01).
		local opened = { [WAIT_MISSION] = { at = NOW, skiers = 0 } }
		local loading = input(story, NOW, 0, opened)
		Equal(StoryRules.MissionState(loading, WAIT_MISSION), "Open")
		True(StoryRules.ConditionsMet(loading, WAIT_MISSION), "condition remplie (compte sauvegardé au plafond)")
		Equal(table.find(StoryRules.CatchUp(loading), WAIT_MISSION), nil, "pas cochée en silence")
		Nil(story.done[WAIT_MISSION], "toujours ouverte")
		-- `ready` : 1re évaluation en jeu -> réussie EN JEU (le service tire alors la trouvaille).
		Equal(StoryRules.NextCompletion(input(story, NOW, 0, opened)), WAIT_MISSION)
	end)

	test("U0B-01 : même chemin pour g (compte de skieurs déjà atteint au chargement)", function()
		local gain = Story.Missions[GAIN_MISSION].gainSkiers or 0
		local story = StoryRules.Empty()
		doneBefore(story, GAIN_MISSION)
		story.gains[GAIN_MISSION] = 500
		local opened = { [GAIN_MISSION] = { at = NOW, skiers = 500 + gain } }
		local loading = input(story, NOW, 500 + gain, opened)
		Equal(StoryRules.MissionState(loading, GAIN_MISSION), "Open")
		True(StoryRules.ConditionsMet(loading, GAIN_MISSION), "compte atteint depuis le départ sauvegardé")
		Equal(table.find(StoryRules.CatchUp(loading), GAIN_MISSION), nil, "pas cochée en silence")
		Nil(story.done[GAIN_MISSION])
		Equal(StoryRules.NextCompletion(input(story, NOW, 500 + gain, opened)), GAIN_MISSION, "réussie en jeu")
	end)

	test("U0B-01 : 5.2 (sommet trouvé + attente) jamais cochée en silence", function()
		local wait = Story.Missions[SUMMIT_WAIT].waitSeconds or 0
		local story = StoryRules.Empty()
		doneBefore(story, SUMMIT_WAIT)
		story.waits[SUMMIT_WAIT] = wait
		local opened = { [SUMMIT_WAIT] = { at = NOW - wait, skiers = 0 } }
		local loading = input(story, NOW, 0, opened)
		Equal(StoryRules.MissionState(loading, SUMMIT_WAIT), "Open")
		Equal(table.find(StoryRules.CatchUp(loading), SUMMIT_WAIT), nil)
		Equal(StoryRules.NextCompletion(input(story, NOW, 0, opened)), SUMMIT_WAIT, "réussie en jeu")
	end)

	test("U0B-01 : acquis du profil toujours rattrapés en silence (DEC-030 inchangée)", function()
		local story = StoryRules.Empty()
		local plain: StoryRules.EvalInput = {
			story = story,
			objectives = {},
			heritage = {},
			now = NOW,
			pads = PADS,
			facts = { ChairSections = 2 },
			opened = {},
		}
		Equal(StoryRules.CatchUp(plain)[1], "Ch02M1")
	end)

	test("durée de la Config baissée : compte ramené au plafond, mission réussie EN JEU au retour", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		-- Sauvegarde faite avec une durée plus longue (simulée : compte au-dessus de la durée actuelle).
		local saved = StoryRules.Empty()
		doneBefore(saved, WAIT_MISSION)
		local encoded = StoryRules.Encode(saved)
		encoded.w = { [WAIT_MISSION] = wait + 500 }
		local story, invalid = StoryRules.Sanitize(encoded)
		Equal(invalid, 0, "pas une correction")
		Equal(story.waits[WAIT_MISSION], wait, "ramené au plafond")
		-- Chargement : 1er evaluate (opened vide) puis 2e (opened rempli) : rien en silence.
		Equal(table.find(StoryRules.CatchUp(input(story, NOW, 0)), WAIT_MISSION), nil, "1er rattrapage")
		local opened = { [WAIT_MISSION] = { at = NOW, skiers = 0 } }
		Equal(table.find(StoryRules.CatchUp(input(story, NOW, 0, opened)), WAIT_MISSION), nil, "2e rattrapage")
		-- En jeu (même seconde que le chargement) : réussie, donc avec sa trouvaille.
		Equal(StoryRules.NextCompletion(input(story, NOW, 0, opened)), WAIT_MISSION)
	end)

	-- ===== U0B-02 : entrée `w` retirée dans le même passage que la réussite =====

	test("U0B-02 : PruneWaits retire l'attente d'une mission réussie dans le même passage", function()
		local wait = Story.Missions[WAIT_MISSION].waitSeconds or 0
		local story = StoryRules.Empty()
		doneBefore(story, WAIT_MISSION)
		local opened = { [WAIT_MISSION] = { at = NOW - wait, skiers = 0 } }
		-- tickPlayer : TickWaits (mission encore ouverte) puis evaluate.
		local states = StoryRules.States(input(story, NOW, 0, opened))
		StoryRules.TickWaits(story, states, wait)
		Equal(story.waits[WAIT_MISSION], wait)
		-- evaluate : réussite (complete marque done), puis États, SyncGains, PruneWaits.
		Equal(StoryRules.NextCompletion(input(story, NOW, 0, opened)), WAIT_MISSION)
		story.done[WAIT_MISSION] = NOW
		True(StoryRules.PruneWaits(story), "retirée")
		Nil(story.waits[WAIT_MISSION], "plus rien avant la sauvegarde de la réussite")
		Equal(StoryRules.PruneWaits(story), false, "idempotent")
		local _, invalid = StoryRules.Sanitize(StoryRules.Encode(story))
		Equal(invalid, 0, "aucune correction « story » au chargement suivant")
	end)

	test(
		"U0B-02 : PruneWaits garde les attentes ouvertes ou verrouillées, retire inconnues et sans attente",
		function()
			local story = StoryRules.Empty()
			story.waits[WAIT_MISSION] = 12
			story.waits.Ch04M3 = 3 -- verrouillée ici : gardée
			story.waits.Ch99M9 = 4
			story.waits.Ch01M1 = 5
			True(StoryRules.PruneWaits(story))
			Equal(story.waits[WAIT_MISSION], 12)
			Equal(story.waits.Ch04M3, 3)
			Nil(story.waits.Ch99M9, "inconnue")
			Nil(story.waits.Ch01M1, "sans attente")
		end
	)

	test("U0B-02 : Encode n'écrit jamais g / w d'une mission réussie (sauvegarde dans la même seconde)", function()
		local story = StoryRules.Empty()
		story.waits[WAIT_MISSION] = 30
		story.gains[GAIN_MISSION] = 900
		story.done[WAIT_MISSION] = NOW
		story.done[GAIN_MISSION] = NOW
		local encoded = StoryRules.Encode(story)
		Nil(encoded.w, "w : mission réussie, rien d'écrit (forme d'avant)")
		Nil(encoded.g, "g : mission réussie, rien d'écrit")
		Equal(story.waits[WAIT_MISSION], 30, "le profil en mémoire n'est pas modifié par l'encodage")
		local _, invalid = StoryRules.Sanitize(encoded)
		Equal(invalid, 0)
		-- Mélange : seule l'entrée encore en cours est écrite.
		story.waits.Ch04M3 = 7
		local mixed = StoryRules.Encode(story)
		local w = mixed.w
		assert(w ~= nil, "w présent")
		Equal(w.Ch04M3, 7)
		Nil(w[WAIT_MISSION])
	end)
end
