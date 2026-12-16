--!strict
-- RefonteView : lecture SEULE des attributs de la refonte (boutons au sol, comptoirs, boosts, équipe, XP) et petits calculs d'affichage. Propriétaire : ui-ux.
-- Aucune décision : tout ce qui est calculé ici sert à AFFICHER (« trop cher », « encore 18 s », minuteurs). Le serveur
-- revérifie tout (Types/Refonte, Utilities/RefonteRequests). Attributs absents (serveur B2 pas encore branché) :
-- valeurs neutres (0, "", tables vides), jamais d'erreur.
-- Fonctions pures testables : ParseList, ParseCounts, ParseCrew, PadClientState, EtaSeconds, Clock, MoneyShort.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local WelcomeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("WelcomeRules"))
local DayCycleRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DayCycleRules"))
local EconomyAlpha = require(Shared:WaitForChild("Config"):WaitForChild("EconomyAlpha"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local PadRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PadRules"))

local GroomerSheetRules = require(script.Parent:WaitForChild("GroomerSheetRules"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local StationView = require(script.Parent:WaitForChild("StationView"))

local ATTR = ClientContract.PlayerAttributes
local PATTR = ClientContract.PadAttributes
local CATTR = ClientContract.CounterAttributes
local WATTR = ClientContract.WorldAttributes

-- DEC-183 : plancher de prix du joueur local (attribut MultFloor du serveur) : les règles de prix partagées affichent le même
-- prix que celui que le serveur débitera.
do
	local localPlayer = Players.LocalPlayer
	if localPlayer then
		MultPrices.SetDefaultFloor(localPlayer:GetAttribute(ATTR.MultFloor))
		localPlayer:GetAttributeChangedSignal(ATTR.MultFloor):Connect(function()
			MultPrices.SetDefaultFloor(localPlayer:GetAttribute(ATTR.MultFloor))
		end)
	end
end

local player = Players.LocalPlayer

local RefonteView = {}

export type PadClientState = "Locked" | "TooExpensive" | "Ready"

export type CrewEntry = { hired: boolean, Speed: number, Kindness: number, Extra: number }

export type PadInfo = {
	id: string,
	model: Instance,
	lane: string,
	price: number,
	serverState: string,
	condition: string,
	holdSeconds: number,
	icon: string,
	position: Vector3,
	cframe: CFrame, -- pivot de la plaque : centre de la dalle au sol (PadModels), repère du test « sur la plaque »
	half: number, -- demi-côté de la dalle carrée (studs, attribut PadSize ; repli PadRules.Side)
}

export type CounterInfo = {
	post: string,
	model: Instance,
	queueLength: number,
	frontAt: number,
	frontWant: string,
	frontPrice: number,
	patience: number,
	staffed: boolean,
	staffCount: number,
	position: Vector3,
	mat: Vector3?,
}

-- ===== Fonctions pures =====

-- « a,b,,c » -> { "a", "b", "c" } (éléments vides écartés).
function RefonteView.ParseList(text: unknown): { string }
	local list: { string } = {}
	if typeof(text) ~= "string" then
		return list
	end
	for item in string.gmatch(text, "[^,]+") do
		local trimmed = string.match(item, "^%s*(.-)%s*$") or ""
		if trimmed ~= "" then
			table.insert(list, trimmed)
		end
	end
	return list
end

-- « Party=2,Speed=1 » -> { Party = 2, Speed = 1 } (valeurs non numériques écartées).
function RefonteView.ParseCounts(text: unknown): { [string]: number }
	local map: { [string]: number } = {}
	for _, item in RefonteView.ParseList(text) do
		local key, value = string.match(item, "^([%w_]+)=(%-?%d+)$")
		if key and value then
			map[key] = tonumber(value) or 0
		end
	end
	return map
end

-- « Tickets=1:2:1:0,Rental=0:0:0:0 » -> { Tickets = { hired = true, Speed = 2, Kindness = 1, Extra = 0 }, … }.
function RefonteView.ParseCrew(text: unknown): { [string]: CrewEntry }
	local map: { [string]: CrewEntry } = {}
	for _, item in RefonteView.ParseList(text) do
		local post, hired, speed, kindness, extra = string.match(item, "^(%a+)=(%d):(%d+):(%d+):(%d+)$")
		if post then
			map[post] = {
				hired = hired == "1",
				Speed = tonumber(speed) or 0,
				Kindness = tonumber(kindness) or 0,
				Extra = tonumber(extra) or 0,
			}
		end
	end
	return map
end

-- État d'AFFICHAGE d'un bouton : le serveur dit Locked / Open, le client compare le prix au solde.
function RefonteView.PadClientState(serverState: string, price: number, cents: number): PadClientState
	if serverState ~= "Open" then
		return "Locked"
	end
	return if cents >= price then "Ready" else "TooExpensive"
end

-- Secondes avant de pouvoir payer `price` au rythme `perMinute` (centimes / min) ; nil si inconnu ou nul.
function RefonteView.EtaSeconds(price: number, cents: number, perMinute: number): number?
	local missing = price - cents
	if missing <= 0 then
		return 0
	end
	if perMinute <= 0 then
		return nil
	end
	return math.ceil(missing / perMinute * 60)
end

-- 161 -> « 2:41 » ; 86399 -> « 23:59:59 » ; 9 -> « 9 s ».
function RefonteView.Clock(seconds: number): string
	local total = math.max(0, math.floor(seconds + 0.5))
	if total < 60 then
		return `{total} s`
	end
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local rest = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, rest)
	end
	return string.format("%d:%02d", minutes, rest)
end

-- Prix court des panneaux au sol (DEC-126, euros entiers) : 2000 -> « 2 000 € », 7160 -> « 7 160 € ».
function RefonteView.MoneyShort(cents: number): string
	return Format.MoneyCompact(cents)
end

-- ===== Lecture des attributs =====

function RefonteView.Number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

function RefonteView.Bool(name: string): boolean
	return player:GetAttribute(name) == true
end

function RefonteView.Text(name: string): string
	local value = player:GetAttribute(name)
	return if typeof(value) == "string" then value else ""
end

-- Heure du SERVEUR (secondes UNIX) : comparée aux attributs PartyEndsAt, DailyReadyAt, FrontAt.
function RefonteView.ServerNow(): number
	local ok, value = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then value else os.time()
end

-- Secondes avant le prochain cadeau du jour (DailyReadyAt - maintenant) À AFFICHER. Pendant l'accueil (WelcomeOver
-- absent), au plus 10 min (WelcomeRules.MaxPlaySeconds, DEC-110) : le 1er cadeau attend la fin de l'accueil, qui arrive
-- au plus tard à 10:00 de jeu ; on n'affiche jamais une attente plus longue que celle-là. Affichage seulement.
function RefonteView.GiftWait(): number
	local left = RefonteView.Number(ATTR.DailyReadyAt) - RefonteView.ServerNow()
	if player:GetAttribute(ATTR.WelcomeOver) ~= true then
		left = math.min(left, WelcomeRules.MaxPlaySeconds)
	end
	return left
end

-- État du cycle serveur (DayCycleRules.State), nil s'il n'est pas publié. Même calcul que DayCycleController.GetState
-- (attributs de Workspace + DayCycleRules), affichage seulement : la dameuse ne sort que la nuit
-- (GroomerRules.CanStartIn, refus « Daytime »), le serveur décide.
local function cycleState(): any?
	local anchor = Workspace:GetAttribute(WATTR.DayCycleAnchor)
	local day = Workspace:GetAttribute(WATTR.DayLengthSeconds)
	local night = Workspace:GetAttribute(WATTR.NightLengthSeconds)
	if typeof(anchor) ~= "number" or typeof(day) ~= "number" or typeof(night) ~= "number" or day <= 0 or night <= 0 then
		return nil
	end
	local defaults = EconomyAlpha.DayCycle
	local offset = Workspace:GetAttribute(WATTR.DayCycleOffset)
	local ok, state =
		pcall(DayCycleRules.State, RefonteView.ServerNow() + (if typeof(offset) == "number" then offset else 0), {
			DaySeconds = day,
			NightSeconds = night,
			NightArrivalFactor = defaults.NightArrivalFactor,
			AnchorOffset = anchor,
			DawnClock = defaults.DawnClock,
			DuskClock = defaults.DuskClock,
		})
	return if ok then state else nil
end

-- Minutes avant la nuit (au moins 1) si c'est le JOUR du cycle serveur ; nil la nuit ou si le cycle est inconnu.
function RefonteView.NightIn(): number?
	local nightIn, _ = GroomerSheetRules.CycleWait(cycleState())
	return nightIn
end

-- Minutes avant le jour (au moins 1) si c'est la NUIT connue du cycle serveur ; nil le jour ou si le cycle est inconnu
-- (QA m1 : « inconnu » se comporte comme le jour, le panneau du garage reste proposé).
function RefonteView.DayIn(): number?
	local _, dayIn = GroomerSheetRules.CycleWait(cycleState())
	return dayIn
end

function RefonteView.Phase(): string
	local phase = RefonteView.Text(ATTR.Phase)
	return if phase == "" then "Unknown" else phase
end

function RefonteView.BoostStock(): { [string]: number }
	return RefonteView.ParseCounts(player:GetAttribute(ATTR.BoostStock))
end

-- Secondes restantes d'un boost (0 si inactif).
function RefonteView.BoostLeft(kind: string): number
	local name = if kind == "Party" then ATTR.PartyEndsAt else ATTR.SpeedEndsAt
	local endsAt = RefonteView.Number(name)
	if endsAt <= 0 then
		return 0
	end
	return math.max(0, endsAt - RefonteView.ServerNow())
end

-- « 1:42 », « 7:30 », « 0:05 » (minutes : secondes, arrondi à la seconde).
function RefonteView.MinSec(seconds: number): string
	local total = math.max(0, math.floor(seconds + 0.5))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- DEC-068 : Coup de feu au guichet. ("Active" | "Wait" | "Ready", secondes restantes) d'après les attributs
-- RushEndsAt (0 = inactif) et RushReadyAt (0 = prêt), comparés à l'heure serveur.
function RefonteView.RushState(): (string, number)
	local now = RefonteView.ServerNow()
	local endsAt = RefonteView.Number(ATTR.RushEndsAt)
	if endsAt > now then
		return "Active", endsAt - now
	end
	local readyAt = RefonteView.Number(ATTR.RushReadyAt)
	if readyAt > now then
		return "Wait", readyAt - now
	end
	return "Ready", 0
end

function RefonteView.Crew(): { [string]: CrewEntry }
	return RefonteView.ParseCrew(player:GetAttribute(ATTR.Crew))
end

function RefonteView.Skills(): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, id in RefonteView.ParseList(player:GetAttribute(ATTR.Skills)) do
		set[id] = true
	end
	return set
end

-- Revenu en centimes / min (attribut IncomePerMinute du serveur), tel qu'il est AFFICHÉ : DEC-172 / DEC-173 (lot 5),
-- × attribut MultFactor (UI/MultDisplayRules.Scaled ; absent drapeau éteint : valeur inchangée). Sert aux « encore 18 s ».
function RefonteView.Income(): number
	local scaled =
		MultDisplayRules.Scaled(RefonteView.Number(ATTR.IncomePerMinute), player:GetAttribute(ATTR.MultFactor))
	return if typeof(scaled) == "number" then scaled else 0
end

-- 15/12 (Play du créateur : « on ne voit que le prix ») : « +X €/s · +x % » d'une clé d'achat (Types/Mult), comme sur
-- les plaques (UI/PadGuide) : "" si le drapeau est éteint, avant le carnet, ou si la clé ne compte pas à l'achat.
function RefonteView.MultGainLine(key: string?): string
	if key == nil then
		return ""
	end
	local tier = player:GetAttribute(ATTR.MultTier)
	if not MultDisplayRules.Active(MultPrices.Enabled(), RefonteView.Phase(), tier) then
		return ""
	end
	return (MultDisplayRules.Line(RefonteView.Income(), key, tier))
end

-- ===== Monde : boutons au sol et comptoirs du joueur =====

local function pivotOf(model: Instance): Vector3?
	if model:IsA("Model") then
		return model:GetPivot().Position
	elseif model:IsA("BasePart") then
		return model.Position
	end
	return nil
end

-- Repère complet (position et orientation) d'une plaque : pivot du Model, ou CFrame d'une pièce.
local function frameOf(model: Instance): CFrame?
	if model:IsA("Model") then
		return model:GetPivot()
	elseif model:IsA("BasePart") then
		return model.CFrame
	end
	return nil
end

local function owned(model: Instance): boolean
	local owner = model:GetAttribute(PATTR.OwnerUserId)
	return owner == nil or owner == player.UserId
end

-- Boutons au sol (Station/Pad_<PadId>) du joueur.
function RefonteView.Pads(): { PadInfo }
	local list: { PadInfo } = {}
	local station = StationView.Folder()
	if station == nil then
		return list
	end
	for _, child in station:GetChildren() do
		local id = child:GetAttribute(PATTR.PadId)
		if typeof(id) == "string" and owned(child) then
			local frame = frameOf(child)
			if frame then
				local position = frame.Position
				local price = child:GetAttribute(PATTR.Price)
				local hold = child:GetAttribute(PATTR.HoldSeconds)
				local state = child:GetAttribute(PATTR.State)
				local condition = child:GetAttribute(PATTR.Condition)
				local lane = child:GetAttribute(PATTR.Lane)
				local icon = child:GetAttribute(PATTR.Icon)
				table.insert(list, {
					id = id,
					model = child,
					lane = if typeof(lane) == "string" then lane else "Work",
					price = if typeof(price) == "number" then price else 0,
					serverState = if typeof(state) == "string" then state else "Open",
					condition = if typeof(condition) == "string" then condition else "",
					holdSeconds = if typeof(hold) == "number" then hold else 0,
					icon = if typeof(icon) == "string" then icon else "",
					position = position,
					cframe = frame,
					half = PadRules.HalfSide(
						child:GetAttribute(PATTR.Size),
						if lane == "Small" then "Small" else "Work"
					),
				})
			end
		end
	end
	return list
end

-- Comptoirs (Station/Counter_<Post>) du joueur ; `mat` = tapis de service dans le monde (MatX / MatZ locaux).
function RefonteView.Counters(): { CounterInfo }
	local list: { CounterInfo } = {}
	local station = StationView.Folder()
	if station == nil then
		return list
	end
	local origin = StationView.Origin()
	for _, child in station:GetChildren() do
		local post = child:GetAttribute(CATTR.Post)
		if typeof(post) == "string" and owned(child) then
			local position = pivotOf(child)
			if position then
				local function num(name: string): number
					local value = child:GetAttribute(name)
					return if typeof(value) == "number" and value == value then value else 0
				end
				local want = child:GetAttribute(CATTR.FrontWant)
				local matX, matZ = child:GetAttribute(CATTR.MatX), child:GetAttribute(CATTR.MatZ)
				local mat: Vector3? = nil
				if origin and typeof(matX) == "number" and typeof(matZ) == "number" then
					local point = origin:PointToWorldSpace(Vector3.new(matX, 0, matZ))
					mat = Vector3.new(point.X, position.Y, point.Z)
				end
				table.insert(list, {
					post = post,
					model = child,
					queueLength = num(CATTR.QueueLength),
					frontAt = num(CATTR.FrontAt),
					frontWant = if typeof(want) == "string" then want else "",
					frontPrice = num(CATTR.FrontPrice),
					patience = num(CATTR.PatienceSeconds),
					staffed = child:GetAttribute(CATTR.Staffed) == true,
					staffCount = num(CATTR.StaffCount),
					position = position,
					mat = mat,
				})
			end
		end
	end
	return list
end

-- Position des pieds du personnage (nil sans personnage).
function RefonteView.CharacterPosition(): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Distance horizontale (le relief de la vallée ne compte pas).
function RefonteView.Flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

return table.freeze(RefonteView)
