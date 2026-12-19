--!strict
-- StartGoalsRules : règles PURES des premières minutes de la boucle du début (Config/StartGoals) : objectifs du chapitre 1 (jusqu'à Léa) et tâche facultative du boulon. Propriétaire : lead-luau-developer. Tests : tests/unit/StartGoals.spec.
--
-- Les trois objectifs ne sont PAS sauvegardés : ils se déduisent de ce qui l'est déjà (achats du PC, clients servis,
-- Léa embauchée). Attribut Player LoopAttribute : nil = menu pas encore ouvert ; sinon « a,b » (objectifs réussis).

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)
local StartGoals = require(script.Parent.Parent.Config.StartGoals)

local StartGoalsRules = {}

StartGoalsRules.LoopAttribute = "ObjectivesLoop"
StartGoalsRules.BoltAttribute = "HandsOnBoltTask" -- true : le boulon attend (Services/StartGoalsService)
StartGoalsRules.BoltMarker = "HandsOnBoltDone" -- repère sauvegardé dans objectivesCompleted (comme ObjBookChapter<n>)
StartGoalsRules.Ids = table.freeze({ "LoopCarry4", "LoopServe20", "LoopLea" })

export type Progress = { carry4: boolean, served: number, lea: boolean }

-- Léa embauchée prouve les 20 clients (elle n'est proposée qu'après).
function StartGoalsRules.Done(progress: Progress): { [string]: boolean }
	local done: { [string]: boolean } = {}
	if progress.carry4 then
		done.LoopCarry4 = true
	end
	if progress.lea or progress.served >= HandsOnStart.LeaUnlockServed then
		done.LoopServe20 = true
	end
	if progress.lea then
		done.LoopLea = true
	end
	return done
end

function StartGoalsRules.Encode(done: { [string]: any }): string
	local parts: { string } = {}
	for _, id in StartGoalsRules.Ids do
		if done[id] then
			table.insert(parts, id)
		end
	end
	return table.concat(parts, ",")
end

-- Lecture méfiante de l'attribut (client) : seuls les identifiants connus sont gardés.
function StartGoalsRules.Parse(text: unknown): { [string]: boolean }
	local done: { [string]: boolean } = {}
	if typeof(text) ~= "string" or #text > 64 then
		return done
	end
	for part in string.gmatch(text, "[^,]+") do
		if table.find(StartGoalsRules.Ids, part) then
			done[part] = true
		end
	end
	return done
end

local function reached(playTime: unknown, after: number): boolean
	return typeof(playTime) == "number" and playTime == playTime and playTime >= after
end

function StartGoalsRules.MenuReady(slopeOpen: boolean, playTime: unknown): boolean
	return slopeOpen and reached(playTime, StartGoals.ObjectivesAfterSeconds)
end

function StartGoalsRules.BoltReady(slopeOpen: boolean, playTime: unknown, done: boolean): boolean
	return slopeOpen and not done and reached(playTime, StartGoals.BoltAfterSeconds)
end

-- Argent du chapitre 1 : `minutes` de ce que Léa encaisse seule (`live`, nil si inconnu), au moins ChapterMinCents,
-- jamais au-dessus du plafond des primes (`cap`, StoryRules.BonusCap).
function StartGoalsRules.ChapterCents(minutes: number, live: number?, cap: number): number
	local wanted = math.max(minutes * (live or 0), StartGoals.ChapterMinCents)
	local round = StartGoals.ChapterRoundCents
	return math.max(0, math.floor(math.min(wanted, cap) / round) * round)
end

return table.freeze(StartGoalsRules)
