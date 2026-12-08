--!strict
-- SoloUi : « Jouer seul » et « Rejoindre un serveur public » (lot V1-5, SoloService). Propriétaire : ui-ux.
-- Contrat : Types/V1 (Remotes SoloPlay() et PublicJoin() sans argument ; ActionResult { action, ok, error?, reason? } ;
-- attribut Player ServerKind "Public" | "Solo"). Affichage et intention seulement : le serveur décide de tout.
--
-- Règles :
-- - Un seul bouton à la fois : « Jouer seul » sur un serveur public, « Rejoindre un serveur public » sur un serveur
--   réservé (ligne d'action de l'onglet « Partie » de UI/SettingsScreen).
-- - Confirmation d'une ligne : la 1re pression affiche ce qui va se passer, la 2e (dans les 6 s) envoie l'intention.
-- - Un texte simple par raison de refus (Strings.Solo.Reasons). En Studio : error "Unavailable" + reason "Studio".
-- - Les messages vont au pied de l'écran Paramètres s'il est ouvert (sink), sinon au bandeau du HUD (Toast).
--
-- API (UI/Refonte, UI/SettingsScreen) :
--   SoloUi.Init(deps)                      -- { hud, send }
--   SoloUi.IsSolo(): boolean               -- attribut ServerKind == "Solo"
--   SoloUi.Request()                       -- ligne d'action : confirme puis envoie SoloPlay ou PublicJoin
--   SoloUi.OnResult(result)                -- ActionResult « SoloPlay » / « PublicJoin »
--   SoloUi.SetStatusSink(fn?)              -- fn(text, isError): boolean ; vrai = affiché (écran Paramètres ouvert)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local S = Strings.Solo
local ATTR = ClientContract.PlayerAttributes

local CONFIRM_SECONDS = 6 -- délai entre les deux pressions
local WAIT_SECONDS = 10 -- réponse attendue du serveur
local START_LOCK_SECONDS = 30 -- départ accepté : plus de demande jusqu'au transfert

export type Deps = {
	hud: any?, -- UI/RefonteHud : Toast
	send: ((name: string, ...any) -> boolean)?,
}

local SoloUi = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local sink: ((text: string, isError: boolean) -> boolean)? = nil
local armedUntil = 0 -- fin de la confirmation en cours
local waitingUntil = 0 -- réponse du serveur attendue
local startedUntil = 0 -- départ accepté

function SoloUi.IsSolo(): boolean
	return player:GetAttribute(ATTR.ServerKind) == "Solo"
end

function SoloUi.SetStatusSink(fn: ((text: string, isError: boolean) -> boolean)?)
	sink = fn
end

local function say(text: string, isError: boolean)
	local handled = false
	local fn = sink
	if fn then
		local ok, shown = pcall(fn, text, isError)
		handled = ok and shown == true
	end
	if not handled then
		Components.call(if deps then deps.hud else nil, if isError then "Refuse" else "Toast", text)
	end
end

function SoloUi.Request()
	local d = deps
	if d == nil or d.send == nil then
		return
	end
	local now = os.clock()
	if now < startedUntil then
		say(S.Starting, false)
		return
	end
	if now < waitingUntil then
		say(S.Waiting, false)
		return
	end
	local solo = SoloUi.IsSolo()
	if now > armedUntil then
		-- 1re pression : dire ce qui va se passer.
		armedUntil = now + CONFIRM_SECONDS
		Feedback.Play("UiConfirm")
		say(if solo then S.ConfirmPublic else S.ConfirmSolo, false)
		return
	end
	armedUntil = 0
	waitingUntil = now + WAIT_SECONDS
	if not d.send(if solo then "PublicJoin" else "SoloPlay") then
		waitingUntil = 0
		Feedback.Play("Refuse")
		say((S.Reasons :: any).Unknown, true)
	end
end

function SoloUi.OnResult(result: any)
	if typeof(result) ~= "table" then
		return
	end
	if result.action ~= "SoloPlay" and result.action ~= "PublicJoin" then
		return
	end
	waitingUntil = 0
	if result.ok == true then
		startedUntil = os.clock() + START_LOCK_SECONDS
		Feedback.Play("UiConfirm")
		say(S.Starting, false)
		return
	end
	local reason = result.reason
	if typeof(reason) ~= "string" and result.error == "Unavailable" then
		reason = "Studio" -- repli : la réponse « Unavailable » sans raison vient de Studio
	end
	local text = if typeof(reason) == "string" then (S.Reasons :: any)[reason] else nil
	Feedback.Play("Refuse")
	say(if typeof(text) == "string" then text else (S.Reasons :: any).Unknown, true)
end

function SoloUi.Init(dependencies: Deps)
	if deps then
		return
	end
	deps = dependencies
end

return SoloUi
