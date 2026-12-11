--!strict
-- EarlyMomentController : affichage des deux moments uniques décidés par le serveur (Services/EarlyMomentService) : réplique de Marcel qui offre le coffre (DEC-111 n° 8) ; carte « Grosse arrivée » et rafale de caisse de la navette (DEC-110 n° 6). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Affichage seulement : aucune Remote envoyée, l'état durable (coffre en réserve, bit du moment) est déjà écrit par le
--   serveur avant l'événement.
-- - Jamais pendant une cinématique : on attend la fin (CinematicController.IsPlaying), HOLD_SECONDS au plus ; la réplique
--   de Marcel passe en plus par la file « Voice » (UI/Notices), qui attend aussi les fenêtres.
-- - Rafale de caisse : pendant EarlyMoments.Shuttle.RushSeconds après la carte, chaque encaissement regroupé des
--   employés (ProgressEvent « Coin », ≈ 1 par seconde) joue 1 à 3 sons « Serve » existants (caisse courte + pièce), de
--   plus en plus aigus (EarlyMomentRules.RushPitch). Sons coupés par le réglage Sons du joueur (UI/Feedback).
-- - « La musique change » (DEC-110 n° 6) : MusicController.PlayRush à la carte de la navette (réglage « Musique » et
--   « réduire les mouvements » respectés par MusicController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EarlyMomentRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EarlyMomentRules"))
local EarlyMoments = require(Shared:WaitForChild("Config"):WaitForChild("EarlyMoments"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Feedback = require(UI:WaitForChild("Feedback"))
local MarcelLine = require(UI:WaitForChild("MarcelLine"))
local Notices = require(UI:WaitForChild("Notices"))
local Strings = require(UI:WaitForChild("Strings"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local MusicController = require(script.Parent:WaitForChild("MusicController"))
local StartMomentSignals = require(script.Parent:WaitForChild("StartMomentSignals"))

local HOLD_SECONDS = 120 -- attente maximale de la fin d'une cinématique
local DING_GAP = 0.12 -- s entre deux sons d'un même encaissement regroupé

local EarlyMomentController = {}

local rushUntil = 0 -- os.clock() de fin de la rafale de caisse
local rushIndex = 0 -- sons joués depuis le début de la rafale

-- Attend qu'aucune cinématique ne joue (HOLD_SECONDS au plus), puis lance `fn`.
local function whenFree(fn: () -> ())
	task.spawn(function()
		local deadline = os.clock() + HOLD_SECONDS
		while CinematicController.IsPlaying() and os.clock() < deadline do
			task.wait(0.5)
		end
		local ok, err = pcall(fn)
		if not ok then
			warn(`[EarlyMoment] {err}`)
		end
	end)
end

local function onMarcelChest()
	StartMomentSignals.FireMarcelChest() -- DEC-156 : signal de la file unique des nouveautés du début
	whenFree(function()
		Feedback.Play("Gift")
		MarcelLine.Show("MarcelChest")
	end)
end

local function onShuttle(count: number)
	whenFree(function()
		local groups = Strings.Refonte.Tree.Groups :: any
		Feedback.Play("StationOpen")
		Notices.Toast(Strings.Fill(groups.WowShuttle, { count = math.floor(count) }), {
			key = "Group:WowShuttle",
			priority = Notices.Priority.Progress,
			kind = "Progress",
			title = groups.WowShuttleTitle,
			icon = "Bus",
			maxWait = 8,
		})
		rushIndex = 0
		-- Test PS5 2026-12-10 : plus de rafale de caisse à l'arrivée de la navette (la musique garde RushSeconds).
		local okMotion, reduced = pcall(CinematicController.IsReducedMotion)
		MusicController.PlayRush(not okMotion or reduced == true)
	end)
end

local function onCoin(count: unknown)
	if os.clock() > rushUntil or CinematicController.IsPlaying() then
		return
	end
	local dings = EarlyMomentRules.RushDings(count)
	for i = 1, dings do
		rushIndex += 1
		local pitch = EarlyMomentRules.RushPitch(rushIndex)
		task.delay((i - 1) * DING_GAP, function()
			Feedback.PlayTone("Serve", 0.8, pitch, "Effects")
		end)
	end
end

local function onProgress(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local event = payload :: any
	local kind = event.kind
	if kind == "MarcelChest" then
		onMarcelChest()
	elseif kind == "ShuttleWow" and typeof(event.count) == "number" and event.count == event.count then
		onShuttle(event.count)
	elseif kind == "Coin" and event.post == "Tickets" then
		onCoin(event.count)
	end
end

function EarlyMomentController.Init() end

function EarlyMomentController.Start()
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, onProgress)
	if not ok then
		warn(`[EarlyMoment] ProgressEvent non suivi : {err}`)
	end
end

return EarlyMomentController
