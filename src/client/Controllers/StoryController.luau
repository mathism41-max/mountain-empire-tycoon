--!strict
-- StoryController : histoire côté client (lecture des missions et trouvailles, événements du serveur, accusé de la Lueur de la mission 1.3). Propriétaire : lead-luau-developer.
-- Aucune interface ici (boîte de dialogue de Marcel, journal, bannière de trouvaille : ui-ux, src/client/UI). Aucune
-- autorité : missions et trouvailles sont décidées par StoryService ; ce module lit les attributs Player StoryChapter,
-- StoryMissions, StoryFinds, StorySouvenirs et relaie la Remote StoryEvent.
--
-- Mission 1.3 « La première Lueur » : elle se termine quand le client signale la cinématique « FirstGlow » jouée, passée
-- ou désactivée (CinematicSeen "FirstGlow"). Tant que la scène de la Lueur n'existe pas (aucun plan "FirstGlow" dans
-- Config/Cinematics : elle viendra avec la Narrative et l'Animation), ce contrôleur envoie l'accusé GLOW_DELAY secondes
-- après l'ouverture de la mission, hors cinématique (repli « désactivée »). Un accusé envoyé trop tôt est sans effet
-- côté serveur (StoryRules.AckTarget).
--
-- API publique (client) :
--   StoryController.Changed : Signal<()>                           -- un des attributs a changé
--   StoryController.EventReceived : Signal<(StoryEvent)>           -- MissionOpened / MissionCompleted (+ trouvaille) / ChapterOpened
--   StoryController.GetChapter(): number
--   StoryController.GetMissions(): { [string]: MissionState }
--   StoryController.GetFinds(): { [string]: FindView }
--   StoryController.GetSouvenirCount(): number

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Cinematics = require(Config:WaitForChild("Cinematics"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local Story = require(Config:WaitForChild("Story"))
local StoryRules = require(Utilities:WaitForChild("StoryRules"))
local StoryTypes = require(Types:WaitForChild("Story"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

type MissionState = StoryTypes.MissionState
type StoryEvent = StoryTypes.StoryEvent

export type FindView = { kind: "Money" | "Souvenir", cents: number, souvenir: number }

local ATTR = ClientContract.PlayerAttributes
local GLOW_ACK = "FirstGlow"
local GLOW_MISSION = "Ch01M3"
local GLOW_DELAY = 8 -- secondes après l'ouverture de la 1.3 (repli sans scène)
local GLOW_RETRY = 30 -- secondes entre deux accusés si la mission reste ouverte

local player = Players.LocalPlayer

local StoryController = {}

StoryController.Changed = Signal.new() :: Signal.Signal<()>
StoryController.EventReceived = Signal.new() :: Signal.Signal<StoryEvent>

function StoryController.GetChapter(): number
	local chapter = player:GetAttribute(ATTR.StoryChapter)
	return if typeof(chapter) == "number" then chapter else Story.CurrentChapter
end

function StoryController.GetMissions(): { [string]: MissionState }
	return StoryRules.ParseMissionsAttribute(player:GetAttribute(ATTR.StoryMissions))
end

function StoryController.GetFinds(): { [string]: FindView }
	local out: { [string]: FindView } = {}
	local text = player:GetAttribute(ATTR.StoryFinds)
	if typeof(text) ~= "string" or #text > 1_024 then
		return out
	end
	for id, letter, digits in string.gmatch(text, "([%w_]+)=([ms])(%d+)") do
		if Story.Missions[id] ~= nil then
			local value = tonumber(digits) or 0
			out[id] = if letter == "m"
				then { kind = "Money", cents = value, souvenir = 0 }
				else { kind = "Souvenir", cents = 0, souvenir = value }
		end
	end
	return out
end

function StoryController.GetSouvenirCount(): number
	local count = player:GetAttribute(ATTR.StorySouvenirs)
	return if typeof(count) == "number" then count else 0
end

-- Lecture méfiante d'un événement du serveur.
local function parseEvent(raw: unknown): StoryEvent?
	if typeof(raw) ~= "table" then
		return nil
	end
	local event = raw :: { [string]: any }
	if event.kind == "ChapterOpened" then
		local chapter = event.chapter
		if typeof(chapter) ~= "number" or chapter < 2 or chapter > Story.CurrentChapter then
			return nil
		end
		return { kind = "ChapterOpened", mission = "", chapter = chapter }
	end
	if (event.kind ~= "MissionOpened" and event.kind ~= "MissionCompleted") or Story.Missions[event.mission] == nil then
		return nil
	end
	local find = nil
	if typeof(event.find) == "table" then
		local kind = event.find.kind
		if kind == "Money" and typeof(event.find.cents) == "number" then
			find = { kind = "Money" :: "Money" | "Souvenir", cents = event.find.cents }
		elseif kind == "Souvenir" and typeof(event.find.souvenir) == "number" then
			find = { kind = "Souvenir" :: "Money" | "Souvenir", souvenir = event.find.souvenir }
		end
	end
	return {
		kind = event.kind,
		mission = event.mission,
		chapter = if typeof(event.chapter) == "number" then event.chapter else Story.CurrentChapter,
		find = find,
	}
end

-- ===== Accusé de la Lueur (repli tant que la scène n'existe pas) =====

local glowToken = 0

local function scheduleGlowAck()
	glowToken += 1
	local token = glowToken
	if Cinematics.Plans[GLOW_ACK] ~= nil then
		return -- la scène existe : CinematicController enverra l'accusé à la fin (seenId du plan)
	end
	task.delay(GLOW_DELAY, function()
		while token == glowToken and StoryController.GetMissions()[GLOW_MISSION] == "Open" do
			if not CinematicController.IsPlaying() then
				Net.FireServer(Network.Names.CinematicSeen, GLOW_ACK)
			end
			task.wait(GLOW_RETRY)
		end
	end)
end

local lastGlowState: MissionState? = nil

local function onChanged()
	local glow = StoryController.GetMissions()[GLOW_MISSION]
	if glow == "Open" and lastGlowState ~= "Open" then
		scheduleGlowAck()
	end
	lastGlowState = glow
	StoryController.Changed:Fire()
end

function StoryController.Init() end

function StoryController.Start()
	for _, name in { ATTR.StoryChapter, ATTR.StoryMissions, ATTR.StoryFinds, ATTR.StorySouvenirs } do
		player:GetAttributeChangedSignal(name):Connect(onChanged)
	end
	Net.OnClientEvent(Network.Names.StoryEvent, function(raw: unknown)
		local event = parseEvent(raw)
		if event then
			StoryController.EventReceived:Fire(event)
		end
	end)
	onChanged()
end

return StoryController
