--!strict
-- StreamingGuardService : garde-fou du chargement par morceaux (audit C-01 et C-14) : lit au démarrage les réglages de streaming du place et écrit une ligne `[Streaming]` (avertissement si une valeur diffère de Config/Streaming.Expected) ; compte toutes les StationCountSeconds les instances du dossier Station de chaque vallée (attribut de vallée, avertissement au-delà de StationInstanceWarn). Propriétaire : lead-luau-developer.
--
-- Diagnostic seulement : ne modifie AUCUN réglage du place (rayon, SLIM : décision du créateur), aucune donnée de
-- joueur, aucune Remote. Coût : 6 GetDescendants par minute (quelques milliers d'instances chacun).
--
-- API :
--   StreamingGuardService.Counts(): { [number]: number }   -- dernier compte par vallée (diagnostic)
--   StreamingGuardService.SettingsLine(): string           -- dernière ligne `[Streaming]`

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Streaming = require(ReplicatedStorage.Shared.Config.Streaming)
local StreamingRules = require(ReplicatedStorage.Shared.Utilities.StreamingRules)

local ValleyService = require(script.Parent.ValleyService)

local StreamingGuardService = {}

local counts: { [number]: number } = {}
local over: { [number]: boolean } = {}
local lastLine = ""

local function readSettings(): { [string]: string }
	local read: { [string]: string } = {}
	for _, name in Streaming.Logged do
		local ok, value = pcall(function(): unknown
			return (Workspace :: any)[name]
		end)
		read[name] = if ok then StreamingRules.ValueText(value) else "illisible"
	end
	return read
end

local function checkSettings()
	local read = readSettings()
	-- Vu en Play le 2026-12-11 : un Script du jeu ne peut pas lire la plupart des réglages de streaming (pcall en
	-- échec, alors que la barre de commande les lit). Une propriété illisible n'est donc pas un écart : la ligne la
	-- montre « illisible », sans warn. Seules les valeurs lues et différentes déclenchent l'alerte.
	local diffs: { string } = {}
	for _, diff in StreamingRules.SettingsDiff(read, Streaming.Expected) do
		if not string.find(diff, "= illisible", 1, true) then
			table.insert(diffs, diff)
		end
	end
	lastLine = StreamingRules.SettingsLine(read, Streaming.Logged, diffs)
	if #diffs > 0 then
		warn(lastLine)
	else
		print(lastLine)
	end
end

local function countStations()
	for index = 1, ValleyService.GetValleyCount() do
		local folder = ValleyService.GetStationFolder(index)
		if folder then
			local count = #folder:GetDescendants()
			counts[index] = count
			local valley = folder.Parent
			if valley and valley:GetAttribute(Streaming.StationInstancesAttribute) ~= count then
				valley:SetAttribute(Streaming.StationInstancesAttribute, count)
			end
			local event, nowOver =
				StreamingRules.StationAlert(over[index] == true, count, Streaming.StationInstanceWarn)
			over[index] = nowOver
			if event == "Over" then
				warn(
					`[Streaming] vallée {index} : {count} instances dans la station (plafond {Streaming.StationInstanceWarn})`
				)
			elseif event == "Back" then
				print(`[Streaming] vallée {index} : {count} instances, de nouveau sous le plafond`)
			end
		end
	end
end

function StreamingGuardService.Counts(): { [number]: number }
	return table.clone(counts)
end

function StreamingGuardService.SettingsLine(): string
	return lastLine
end

function StreamingGuardService.Init() end

function StreamingGuardService.Start()
	local ok, err = pcall(checkSettings)
	if not ok then
		warn(`[Streaming] lecture des réglages impossible : {err}`)
	end
	task.spawn(function()
		while true do
			task.wait(Streaming.StationCountSeconds)
			local counted, countErr = pcall(countStations)
			if not counted then
				warn(`[Streaming] compte des instances : {countErr}`)
			end
		end
	end)
end

return StreamingGuardService
