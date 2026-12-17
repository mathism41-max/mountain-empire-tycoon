--!strict
-- NewStartGoalUi : objectif « Prends du renfort : embauche ta 1re employée » du nouveau début (HireFirst, DEC-143) : message « Nouvel objectif » et réplique de Marcel quand il apparaît, message de prime et carillon quand il est réussi. Propriétaire : lead-luau-developer (demande ui-ux, docs/ui/NOUVEAU_DEBUT_FLECHE.md §8 ; relecteur ui-ux).
--
-- Affichage seulement : le serveur décide (Services/NewStartService publie l'attribut Player HireFirstGoal :
-- "" | "Open" | "Done", absent drapeau éteint ; prime versée par ObjectiveService). Aucune Remote, aucune boucle.
-- Textes : Strings.Objectives (repli : Utilities/NewStartEconomy) ; montant : NewStartEconomy (Config/EconomyNewStart).
-- Messages dans la file UI/Notices (famille Objectif, gardés pendant une cinématique) ; réplique par Notices.Voice
-- (même bande que UI/MarcelLine). Rien n'est annoncé à la 1re valeur lue après le chargement (reconnexion).
--
-- API (UI/Refonte) :
--   NewStartGoalUi.Init(deps)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local NewStartEconomy = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartEconomy"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local ATTR = ClientContract.PlayerAttributes
local MARCEL_WAIT_SECONDS = 120 -- même attente que UI/MarcelLine (une réplique à la fois)

export type Deps = {
	hud: any?, -- UI/RefonteHud : Info, TileGui
}

local NewStartGoalUi = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local goal: string? = nil -- dernière valeur lue (nil : pas encore publiée depuis le chargement)

local function hudCall(name: string, ...: any): any
	return Components.call(if deps then deps.hud else nil, name, ...)
end

local function objectiveLine(): (string, number)
	local objective = NewStartEconomy.DisplayObjective(NewStartEconomy.HireFirstId, true)
	local text = (Strings.Objectives :: any).HireFirst
	if typeof(text) ~= "string" or text == "" then
		text = if objective then objective.text else NewStartEconomy.HireFirstId
	end
	return text, if objective then objective.reward else 0
end

local function announceOpen()
	local text, reward = objectiveLine()
	hudCall(
		"Info",
		Strings.Fill(Strings.V1.NewGoal, { text = text, amount = Format.Money(reward) }),
		"NewStartGoal:HireFirst",
		Notices.Priority.Objective
	)
	local marcel = ((Strings.Objectives :: any).Marcel or {}).HireFirst
	if typeof(marcel) == "string" and marcel ~= "" then
		Notices.Voice(marcel, {
			key = "Marcel:HireFirst",
			title = Strings.Messages.Titles.Marcel,
			icon = "Marcel",
			maxWait = MARCEL_WAIT_SECONDS,
		})
	end
end

local function announceDone()
	local text, reward = objectiveLine()
	Feedback.Play("ObjectiveReward", { gui = hudCall("TileGui", "Station") })
	-- Règle n° 9 de l'audit des débuts (2026-12-12, UI/GainFx) : la prime s'envole du joueur vers l'argent (volée,
	-- son de caisse, rebond) ; elle est retirée du « +x € » cumulé.
	hudCall("CoinBurst", nil, reward, { register = true })
	hudCall(
		"Info",
		Strings.Fill(Strings.V1.PrimeDone, { text = text, amount = Format.Money(reward) }),
		"NewStartPrime:HireFirst",
		Notices.Priority.Objective
	)
end

local function onGoalChanged()
	if player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		goal = nil
		return
	end
	local value = player:GetAttribute(ATTR.HireFirstGoal)
	local now: string? = if typeof(value) == "string" then value else nil
	local before = goal
	goal = now
	if before == nil or now == nil or before == now then
		return -- 1re valeur lue (chargement, reconnexion) ou drapeau éteint : rien à annoncer
	end
	-- Nouvelle boucle du début (Lead, 2026-12-17, Features.HandsOnStart éteint par défaut) : boucle active (attribut
	-- Player « HandsOn »), l'objectif est marqué SANS prime par le serveur : ni annonce ni « +2,5 K € » qui s'envole
	-- (test Studio du 17/12 : un gain affiché sans crédit). Un « +€ » ne s'affiche que pour un crédit réel.
	if player:GetAttribute("HandsOn") == true then
		return
	end
	if now == "Open" then
		announceOpen()
	elseif now == "Done" then
		announceDone()
	end
end

function NewStartGoalUi.Init(dependencies: Deps)
	if deps then
		return
	end
	deps = dependencies
	onGoalChanged()
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(onGoalChanged)
	player:GetAttributeChangedSignal(ATTR.HireFirstGoal):Connect(onGoalChanged)
end

return NewStartGoalUi
