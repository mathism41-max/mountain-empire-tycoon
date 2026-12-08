--!strict
-- V1Ui : retours en jeu du contenu V1 (lots V1-2 à V1-4) : message d'une ligne après chaque plaque (école, bar d'altitude, cabane, hôtel), annonce des primes (3e piste, école, bar, hôtel), nouvel objectif quand le télésiège est posé, nuit d'hôtel payée à l'aube, choix d'apparition à la cabane. Propriétaire : ui-ux.
-- Spécification : docs/design/CONTENU_V1.md §3.1 à §3.5 ; contrat Types/V1 (ProgressEvent « V1Plate », attributs
-- ThirdSlopeGoal et ObjectivesDone). Même esprit que UI/VillageUi : messages d'une ligne dans la file UI/Notices (gardée
-- pendant une cinématique), sons déjà connus (Feedback « Star », « ObjectiveReward »), aucune Remote, aucune boucle.
-- Les refus d'achat (plaque grise, trop loin, pas assez d'argent) passent par UI/PadGuide.OnResult (même Remote PadBuy).
--
-- Règles :
-- - Affichage seulement : rien n'est décidé ici (V1Service, ObjectiveService) ; les montants viennent de la Config
--   (Config/Economy.Objectives, Config/EconomyAlpha.V1 via UI/VillageText).
-- - Les primes sont annoncées quand l'objectif PASSE à « réussi » pendant la session (jamais au chargement du profil).
--
-- API (UI/Refonte) :
--   V1Ui.Init(deps)
--   V1Ui.OnProgress(event)       -- ProgressEvent « V1Plate » { building, step, plate, count } ou « HotelNight » { cents, rooms, occupancy, flakes }
--   V1Ui.OnResult(result)        -- ActionResult « SpawnChoose » (apparition à la cabane)
--   V1Ui.CanChooseSpawn()        -- cabane finie : le choix existe (bouton de l'onglet Village de Ma station)
--   V1Ui.SpawnLabel()            -- « Apparition : station » ou « Apparition : cabane » (attribut SpawnChoice)
--   V1Ui.ToggleSpawn()           -- intention SpawnChoose("Chalet" ou "Base") ; le serveur décide

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local V = Strings.V1
local ATTR = ClientContract.PlayerAttributes

-- Objectifs de la V1 dont la prime est annoncée ici (Config/Economy.Objectives).
local WATCHED: { string } = { "ThirdSlope", "OpenSkiSchool", "OpenAltBar", "OpenHotel" }

export type Deps = {
	hud: any?, -- UI/RefonteHud : Info, Toast, TileGui
	send: ((name: string, ...any) -> boolean)?, -- intention « SpawnChoose »
}

local V1Ui = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local done: { [string]: boolean }? = nil -- objectifs réussis connus (nil : profil pas encore chargé)
local goal: string? = nil -- dernière valeur de ThirdSlopeGoal (nil : profil pas encore chargé)
local spawnAsked: string? = nil -- dernier choix envoyé (« Chalet » ou « Base »), pour le message du résultat

local function hudCall(name: string, ...: any): any
	return Components.call(if deps then deps.hud else nil, name, ...)
end

local function loaded(): boolean
	return player:GetAttribute(ATTR.DataState) == "Loaded"
end

local function goalValue(): string
	local value = player:GetAttribute(ATTR.ThirdSlopeGoal)
	return if typeof(value) == "string" then value else ""
end

-- Prime d'un objectif réussi : message d'une ligne et carillon (même son que les autres primes).
local function announcePrime(id: string)
	local objective = EconomyRules.GetObjective(id)
	if objective == nil then
		return
	end
	Feedback.Play("ObjectiveReward", { gui = hudCall("TileGui", "Station") })
	hudCall(
		"Info",
		Strings.Fill(V.PrimeDone, { text = objective.text, amount = Format.Money(objective.reward) }),
		`V1Prime:{id}`,
		Notices.Priority.Star
	)
end

local function onObjectivesChanged()
	if not loaded() then
		return
	end
	local now = EconomyRules.ParseCompletedList(player:GetAttribute(ATTR.ObjectivesDone))
	local before = done
	done = now
	if before == nil then
		return -- 1re lecture après le chargement : rien à annoncer
	end
	for _, id in WATCHED do
		if now[id] and not before[id] then
			announcePrime(id)
		end
	end
end

-- Télésiège posé : « Nouvel objectif : … (prime 800,00 €) » (une fois, quand ThirdSlopeGoal passe à « Open »).
local function onGoalChanged()
	if not loaded() then
		return
	end
	local now = goalValue()
	local before = goal
	goal = now
	if before == nil or before == now or now ~= "Open" then
		return
	end
	local objective = EconomyRules.GetObjective("ThirdSlope")
	if objective == nil then
		return
	end
	hudCall(
		"Info",
		Strings.Fill(V.NewGoal, { text = objective.text, amount = Format.Money(objective.reward) }),
		"V1NewGoal",
		Notices.Priority.Star
	)
end

local function onLoadedChanged()
	if not loaded() then
		done = nil
		goal = nil
		return
	end
	if done == nil then
		done = EconomyRules.ParseCompletedList(player:GetAttribute(ATTR.ObjectivesDone))
	end
	if goal == nil then
		goal = goalValue()
	end
end

-- ProgressEvent « HotelNight » : une nuit payée à l'aube ; « Hôtel : +2 754 € » avec le son de caisse (jamais sans gain).
local function onHotelNight(event: any)
	local cents = event.cents
	if typeof(cents) ~= "number" or cents <= 0 then
		return
	end
	Feedback.Play("CoinLand", { gui = hudCall("TileGui", "Station") })
	hudCall(
		"Info",
		Strings.Fill(V.HotelNight, { amount = RefonteView.MoneyShort(cents) }),
		"HotelNight",
		Notices.Priority.Progress
	)
end

-- ProgressEvent « V1Plate » : « École de ski : terrain et tapis : c'est fait ! École de ski 1 / 3 · 8 élèves/min ».
function V1Ui.OnProgress(event: any)
	if typeof(event) == "table" and event.kind == "HotelNight" then
		onHotelNight(event)
		return
	end
	if typeof(event) ~= "table" or event.kind ~= "V1Plate" then
		return
	end
	local plate = event.plate
	local building = event.building
	local count = event.count
	if typeof(plate) ~= "string" or typeof(building) ~= "string" or typeof(count) ~= "number" then
		return
	end
	local config = V1Rules.Config(building)
	if config == nil then
		return
	end
	local total = #config.Steps
	if count >= total then
		-- Dernière étape : le bâtiment est ouvert (la prime est annoncée à part, quand l'objectif passe à « réussi »).
		local opened = (V.Opened :: any)[building]
		if typeof(opened) == "string" then
			Feedback.Play("Star", { gui = hudCall("TileGui", "Station") })
			hudCall("Info", opened, "V1Opened", Notices.Priority.Story)
			return
		end
	end
	local effect = VillageText.V1Effect(plate)
	local values = {
		name = VillageText.V1Name(plate, true),
		building = VillageText.V1Building(plate),
		count = count,
		total = total,
		effect = effect,
	}
	hudCall(
		"Info",
		Strings.Fill(if effect ~= "" then V.BuiltEffect else V.Built, values),
		"V1Plate",
		Notices.Priority.Star
	)
end

-- ===== Apparition à la cabane (lot V1-3) =====

-- Le choix existe quand la cabane est finie (bit de `v1` lu dans l'attribut V1State).
function V1Ui.CanChooseSpawn(): boolean
	local v1 = player:GetAttribute(ATTR.V1State)
	return typeof(v1) == "number" and V1Rules.IsDone(v1, "Treehouse")
end

local function spawnIsTreehouse(): boolean
	return player:GetAttribute(ATTR.SpawnChoice) == "Chalet"
end

function V1Ui.SpawnLabel(): string
	return if spawnIsTreehouse() then V.Spawn.Treehouse else V.Spawn.Base
end

function V1Ui.ToggleSpawn()
	local send = if deps then deps.send else nil
	if send == nil or not V1Ui.CanChooseSpawn() then
		return
	end
	local choice = if spawnIsTreehouse() then "Base" else "Chalet"
	spawnAsked = choice
	if not send("SpawnChoose", choice) then
		spawnAsked = nil
		Feedback.Play("Refuse")
	end
end

function V1Ui.OnResult(result: any)
	if typeof(result) ~= "table" or result.action ~= "SpawnChoose" or spawnAsked == nil then
		return -- une réponse que ce module n'a pas demandée (autre écran) : rien à dire
	end
	local asked = spawnAsked
	spawnAsked = nil
	if result.ok == true then
		Feedback.Play("UiConfirm")
		hudCall("Toast", if asked == "Chalet" then V.Spawn.Set else V.Spawn.Unset)
	else
		Feedback.Play("Refuse")
		hudCall("Toast", Strings.RefonteError(if typeof(result.error) == "string" then result.error else nil))
	end
end

function V1Ui.Init(dependencies: Deps)
	if deps then
		return
	end
	deps = dependencies
	onLoadedChanged()
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(onLoadedChanged)
	player:GetAttributeChangedSignal(ATTR.ObjectivesDone):Connect(onObjectivesChanged)
	player:GetAttributeChangedSignal(ATTR.ThirdSlopeGoal):Connect(onGoalChanged)
end

return V1Ui
