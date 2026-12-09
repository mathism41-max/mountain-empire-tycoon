--!strict
-- ArrivalLoader : à l'arrivée, attend (au plus Config/Cinematics.Arrival.LoadTimeout s) que la station du joueur soit chargée chez le client : zone autour de l'avatar demandée au moteur, modèles du dossier Station présents et leurs assets préchargés. Propriétaire : lead-luau-developer.
--
-- Retour PS5/Play du 2026-12-09 : pendant l'ancienne cinématique de retour, des bâtiments buguaient ou disparaissaient
-- (StreamingEnabled). L'arrivée attend maintenant la station derrière un écran (client/Cinematic/ArrivalScreen) :
-- 1. RequestStreamAroundAsync autour de l'avatar (point d'apparition) et d'un point devant lui (ce que la caméra de
--    jeu verra), en parallèle, au plus Arrival.StreamTimeout s ;
-- 2. modèles « prêts » = Models du dossier Station avec au moins une pièce ; leurs assets (maillages, textures) sont
--    préchargés par ContentProvider:PreloadAsync, par lots ;
-- 3. fin (Utilities/ArrivalRules.LoadStatus) : compte annoncé par le serveur atteint (attribut de vallée StationModels,
--    ValleyService), ou compte stable depuis Arrival.Settle s (modèles hors du rayon de streaming), ou délai max.
-- Affichage seulement : rien n'est envoyé au serveur. Le rapport sert à la ligne « [Arrival] » (ArrivalRules.Summary).
--
-- API :
--   ArrivalLoader.Wait(valley: Model, focus: { Vector3 }, kind: string): ArrivalRules.Report   -- yield

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrivalRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ArrivalRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local ArrivalLoader = {}

local CONFIG = Cinematics.Arrival
local VATTR = ClientContract.ValleyAttributes
local CHECK_SECONDS = 0.1
local player = Players.LocalPlayer

function ArrivalLoader.Wait(valley: Model, focus: { Vector3 }, kind: string): ArrivalRules.Report
	local startedAt = os.clock()
	local streaming = Workspace.StreamingEnabled
	local streamPending = if streaming then #focus else 0
	if streaming then
		for _, point in focus do
			task.spawn(function()
				pcall(function()
					player:RequestStreamAroundAsync(point, CONFIG.StreamTimeout)
				end)
				streamPending -= 1
			end)
		end
	end
	local seen: { [Instance]: boolean } = {} -- modèles déjà comptés prêts (préchargement lancé)
	local preloadBatches = 0
	local lastCount, lastChange = -1, startedAt
	local present = 0
	local status: ArrivalRules.Status = "Waiting"
	while true do
		local now = os.clock()
		present = 0
		local fresh: { Instance } = {}
		local station = valley:FindFirstChild(World.StationName)
		if station then
			for _, child in station:GetChildren() do
				if child:IsA("Model") then
					if seen[child] then
						present += 1
					elseif child:FindFirstChildWhichIsA("BasePart", true) then
						seen[child] = true
						present += 1
						table.insert(fresh, child)
					end
				end
			end
		end
		if #fresh > 0 then
			preloadBatches += 1
			task.spawn(function()
				local ok, err = pcall(function()
					ContentProvider:PreloadAsync(fresh)
				end)
				if not ok then
					warn(`[Arrival] préchargement : {err}`)
				end
				preloadBatches -= 1
			end)
		end
		if present ~= lastCount then
			lastCount, lastChange = present, now
		end
		status = ArrivalRules.LoadStatus({
			elapsed = now - startedAt,
			timeout = CONFIG.LoadTimeout,
			minimum = CONFIG.MinCover,
			streamDone = streamPending <= 0,
			expected = ArrivalRules.ExpectedCount(valley:GetAttribute(VATTR.StationModels)),
			present = present,
			preloaded = preloadBatches <= 0,
			stableFor = now - lastChange,
			settle = CONFIG.Settle,
		})
		if status ~= "Waiting" then
			break
		end
		task.wait(CHECK_SECONDS)
	end
	return {
		kind = kind,
		seconds = os.clock() - startedAt,
		present = present,
		expected = ArrivalRules.ExpectedCount(valley:GetAttribute(VATTR.StationModels)),
		status = status,
		stream = if not streaming then "off" elseif streamPending <= 0 then "ok" else "timeout",
	}
end

return ArrivalLoader
