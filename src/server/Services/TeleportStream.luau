--!strict
-- TeleportStream : avant un déplacement serveur du personnage sur une longue distance (voyage au sommet, apparition au point choisi), demande au moteur d'envoyer au joueur le décor de l'arrivée (Player:RequestStreamAroundAsync), sans jamais retarder le déplacement au-delà de Config/Streaming.Teleport.MaxWaitSeconds. Propriétaire : lead-luau-developer.
--
-- Audit C-04 (docs/reports/perf-chargement-fable-2026-12-11.md) : le fondu du client se rouvrait parfois sur un
-- décor absent (rayon réduit sur téléphone, écran « jeu en pause » de PauseOutsideLoadedArea). Module d'aide (aucun
-- Init ni Start : Lifecycle le charge sans effet). Aucune Remote, rien de décidé par le client.
--
-- API :
--   TeleportStream.Begin(player, to: Vector3, from: Vector3?): Ticket   -- lance la demande (ou rien si court trajet)
--   TeleportStream.Await(ticket, deadline: number)                       -- yield jusqu'à la fin ou os.clock() >= deadline
--   TeleportStream.Prestream(player, to, from?)                          -- Begin puis Await (délai MaxWaitSeconds)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Streaming = require(ReplicatedStorage.Shared.Config.Streaming)
local StreamingRules = require(ReplicatedStorage.Shared.Utilities.StreamingRules)

export type Ticket = { done: boolean, startedAt: number }

local TeleportStream = {}

function TeleportStream.Begin(player: Player, to: Vector3, from: Vector3?): Ticket
	local ticket: Ticket = { done = true, startedAt = os.clock() }
	if not Workspace.StreamingEnabled or not StreamingRules.ShouldPrestream(from, to) then
		return ticket
	end
	ticket.done = false
	task.spawn(function()
		local ok, err = pcall(function()
			player:RequestStreamAroundAsync(to, Streaming.Teleport.RequestTimeout)
		end)
		if not ok then
			warn(`[TeleportStream] {player.UserId} : préchargement de l'arrivée impossible ({err})`)
		end
		ticket.done = true
	end)
	return ticket
end

function TeleportStream.Await(ticket: Ticket, deadline: number)
	while not ticket.done and os.clock() < deadline do
		task.wait(0.05)
	end
end

function TeleportStream.Prestream(player: Player, to: Vector3, from: Vector3?)
	local ticket = TeleportStream.Begin(player, to, from)
	TeleportStream.Await(ticket, StreamingRules.WaitDeadline(ticket.startedAt))
end

return TeleportStream
