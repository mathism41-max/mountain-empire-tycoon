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
--   Chocolat d'Émile (lot V1-3 bis) : ProgressEvent « Chocolate » -> message d'une ligne + son (le compteur de boost
--   Vitesse est déjà celui de UI/RefonteHud, attribut SpeedEndsAt) ; attribut ChocolateReady -> rappel d'une ligne.
--   Coffre de la cabane (lot V1-3 bis) : ActionResult « DecorStore » / « DecorRestore » (messages), attribut ChestContents.
--   V1Ui.ChestKinds(): { string }   -- genres rangés, sans doublon, dans l'ordre des places (liste du bouton « Reposer »)
--   V1Ui.ChestCount(): number / V1Ui.ChestCap(): number / V1Ui.ChestTitle(): string
--   V1Ui.CanStore(): boolean        -- cabane finie : le coffre existe
--   V1Ui.StoreDecor(id)             -- intention DecorStore(id) pour la décoration VISÉE en construction (le serveur décide)
--   V1Ui.RestoreDecor(place, x, z, cran, degrees?) -- intention DecorRestore (le mode construction l'appelle à la pose)
--   V1Ui.SetRestoreHandler(fn?)     -- fn(kinds): ouvre la pose de décor limitée à ces genres (BuildController.EnterDecor)
--   V1Ui.BeginRestore(): boolean    -- bouton « Reposer » de Ma station : appelle le handler avec ChestKinds()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))

local ConstructionRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ConstructionRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local V = Strings.V1
local CHEST_CAP = 20 -- places du coffre (contrat Types/V1 : refus « Cap » à 20)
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
local restoreHandler: ((kinds: { string }) -> boolean)? = nil
local chocolateSeen: boolean? = nil -- dernier état de ChocolateReady (nil : profil pas encore chargé)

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
	hudCall("CoinBurst", nil, objective.reward, { register = true }) -- règle n° 9 (UI/GainFx) : volée vers l'argent
	hudCall(
		"Info",
		Strings.Fill(V.PrimeDone, { text = objective.text, amount = Format.Money(objective.reward) }),
		`V1Prime:{id}`,
		Notices.Priority.Objective -- famille Objectif (U1)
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
		Notices.Priority.Objective -- famille Objectif (U1)
	)
end

-- Rappel d'une ligne : un chocolat chaud t'attend (au chargement, puis à chaque nouveau jour ou cabane finie).
local function onChocolateChanged()
	if not loaded() then
		return
	end
	local ready = player:GetAttribute(ATTR.ChocolateReady) == true
	local before = chocolateSeen
	chocolateSeen = ready
	if ready and before ~= true then
		hudCall("Info", V.ChocolateWaiting, "ChocolateWaiting", Notices.Priority.Progress, 12)
	end
end

local function onLoadedChanged()
	if not loaded() then
		done = nil
		goal = nil
		chocolateSeen = nil
		return
	end
	if chocolateSeen == nil then
		onChocolateChanged()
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
	-- Règle n° 9 de l'audit des débuts (UI/GainFx) : volée de pièces vers l'argent, son de caisse, rebond.
	hudCall("CoinBurst", nil, cents, { register = true })
	hudCall(
		"Info",
		Strings.Fill(V.HotelNight, { amount = RefonteView.MoneyShort(cents) }),
		"HotelNight",
		Notices.Priority.Money -- famille Argent (U1)
	)
end

-- ProgressEvent « V1Plate » : « École de ski : terrain et tapis : c'est fait ! École de ski 1 / 3 · 8 élèves/min ».
function V1Ui.OnProgress(event: any)
	if typeof(event) == "table" and event.kind == "HotelNight" then
		onHotelNight(event)
		return
	end
	if typeof(event) == "table" and event.kind == "Chocolate" then
		-- Chocolat d'Émile : Vitesse x2 de 5 min (le compteur est celui du boost Vitesse, attribut SpeedEndsAt).
		Feedback.Play("BoostOn", { gui = hudCall("TileGui", "Station") })
		hudCall("Info", V.Chocolate, "Chocolate", Notices.Priority.Star, 8)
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

-- ===== Coffre de la cabane (lot V1-3 bis) =====

local function chestList(): { string }
	local value = player:GetAttribute(ATTR.ChestContents)
	local out: { string } = {}
	if typeof(value) ~= "string" then
		return out
	end
	for part in string.gmatch(value, "[^,]+") do
		local kind = string.match(part, "^%s*(.-)%s*$")
		if kind ~= nil and kind ~= "" then
			table.insert(out, kind)
		end
	end
	return out
end

function V1Ui.ChestCap(): number
	return CHEST_CAP
end

function V1Ui.ChestCount(): number
	return #chestList()
end

function V1Ui.ChestKinds(): { string }
	local seen: { [string]: boolean } = {}
	local out: { string } = {}
	for _, kind in chestList() do
		if not seen[kind] then
			seen[kind] = true
			table.insert(out, kind)
		end
	end
	return out
end

function V1Ui.ChestTitle(): string
	return Strings.Fill(V.Chest.Title, { count = #chestList(), cap = CHEST_CAP })
end

-- Contenu en clair : « Banc ×2, Sapin » (noms des décorations, doublons regroupés).
function V1Ui.ChestSummary(): string
	local counts: { [string]: number } = {}
	for _, kind in chestList() do
		counts[kind] = (counts[kind] or 0) + 1
	end
	local parts: { string } = {}
	for _, kind in V1Ui.ChestKinds() do
		local spec = ConstructionRules.GetSpec(kind)
		local name = if spec then spec.displayName else kind
		local n = counts[kind] or 1
		table.insert(parts, if n > 1 then name .. " ×" .. tostring(n) else name)
	end
	return table.concat(parts, ", ")
end

function V1Ui.CanStore(): boolean
	return V1Ui.CanChooseSpawn() -- même condition : cabane finie (bit Treehouse de V1State)
end

function V1Ui.StoreDecor(id: number)
	local send = if deps then deps.send else nil
	if send == nil then
		return
	end
	if not V1Ui.CanStore() then
		Feedback.Play("Refuse")
		hudCall("Refuse", V.Chest.NeedCabin)
		return
	end
	if #chestList() >= CHEST_CAP then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.Fill(V.Chest.Full, { cap = CHEST_CAP }))
		return
	end
	if not send("DecorStore", id) then
		Feedback.Play("Refuse")
	end
end

function V1Ui.RestoreDecor(place: string, x: number, z: number, notch: number, degrees: number?): boolean
	local send = if deps then deps.send else nil
	if send == nil then
		return false
	end
	if degrees == nil then
		return send("DecorRestore", place, x, z, notch)
	end
	return send("DecorRestore", place, x, z, notch, degrees)
end

function V1Ui.SetRestoreHandler(handler: ((kinds: { string }) -> boolean)?)
	restoreHandler = handler
end

function V1Ui.CanRestore(): boolean
	return restoreHandler ~= nil and V1Ui.CanStore() and #chestList() > 0
end

function V1Ui.BeginRestore(): boolean
	local handler = restoreHandler
	if handler == nil or #chestList() == 0 then
		return false
	end
	local ok, started = pcall(handler, V1Ui.ChestKinds())
	if not ok or started ~= true then
		Feedback.Play("Refuse")
		return false
	end
	return true
end

local function onChestResult(result: any)
	local name = ""
	if typeof(result.kind) == "string" then
		local spec = ConstructionRules.GetSpec(result.kind)
		name = if spec then spec.displayName else result.kind
	end
	if result.ok == true then
		if result.action == "DecorStore" then
			Feedback.Play("UiConfirm")
			local count = if typeof(result.stored) == "number" then result.stored else #chestList()
			hudCall("Toast", Strings.Fill(V.Chest.Stored, { name = name, count = count, cap = CHEST_CAP }))
		else
			Feedback.Play("Place")
			hudCall("Toast", Strings.Fill(V.Chest.Restored, { name = name }))
		end
		return
	end
	Feedback.Play("Refuse")
	local code = if typeof(result.error) == "string" then result.error else "Invalid"
	local text: string
	if code == "Locked" then
		text = V.Chest.NeedCabin
	elseif code == "Cap" then
		text = if result.action == "DecorStore"
			then Strings.Fill(V.Chest.Full, { cap = CHEST_CAP })
			else V.Chest.RestoreCap
	elseif code == "Invalid" then
		text = V.Chest.Invalid
	else
		text = Strings.RefonteError(code) -- refus d'une pose normale (OutOfZone, Overlap, OnSpot…)
	end
	hudCall("Refuse", text)
end

function V1Ui.OnResult(result: any)
	if typeof(result) == "table" and (result.action == "DecorStore" or result.action == "DecorRestore") then
		onChestResult(result)
		return
	end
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
		hudCall("Refuse", Strings.RefonteError(if typeof(result.error) == "string" then result.error else nil))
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
	player:GetAttributeChangedSignal(ATTR.ChocolateReady):Connect(onChocolateChanged)
end

return V1Ui
