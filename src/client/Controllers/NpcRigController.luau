--!strict
-- NpcRigController : anime côté client les PNJ R15 FIXES posés par le serveur (Léa au guichet, personnel de l'arbre v2 : Services/CharacterRigService.NewFigure, tag R15Rules.NpcTag) : AnimationController local, clip de l'attribut NpcClip (Idle, Sit…) joué seulement près de la caméra, pose de repos au loin et avec « réduire les mouvements ». Affichage seulement. Propriétaire : lead-luau-developer.
--
-- Règle du créateur (DEC-115, rappelée le 2026-12-10) : tous les PNJ sont de vrais personnages Roblox. Le serveur ne
-- pose qu'un modèle sans Humanoid ni Animator (aucune animation répliquée, aucun coût serveur) ; chaque client anime
-- ses copies proches, avec le même budget que les visiteurs (CharacterRigs.AnimateStuds, CharacterRigs.MaxAnimated au
-- plus : les plus proches d'abord). Vérifié 2 fois par seconde (pas à chaque image).
-- N'envoie RIEN au serveur.
-- Lot 2 R15 (2026-12-10 soir) : le guichetier (StaffFigure_<CharacterRigs.Lot2.StaffPost>) joue Staff_TicketHandover
-- quand le client de devant change (attribut FrontAt du guichet voisin : client servi ou reparti), forfait montré
-- dans sa main droite (repère TicketGrip) de Ticket.ShowFrom à Ticket.ShowTo du clip. Clip non jouable : rien (Idle).
--
-- API publique (client) :
--   NpcRigController.GetDebug(): { [string]: any }   -- PNJ suivis, animés (MET_Debug client)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

local CHECK_SECONDS = 0.5

type Entry = {
	model: Model,
	rig: R15Rig.Rig?,
	animated: boolean,
	broken: boolean,
	frontAt: number?, -- guichetier : dernier FrontAt lu sur son guichet
	ticketUntil: number, -- guichetier : forfait suivi jusqu'à cet instant (os.clock)
}

local CATTR = ClientContract.CounterAttributes
local STAFF_NAME = `StaffFigure_{CharacterRigs.Lot2.StaffPost}`
local HANDOVER = "TicketHandover"

local NpcRigController = {}

local checkHandover: (entry: Entry, rig: R15Rig.Rig) -> ()

local entries: { [Model]: Entry } = {}

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function track(instance: Instance)
	if instance:IsA("Model") and entries[instance] == nil then
		entries[instance] = {
			model = instance,
			rig = nil,
			animated = false,
			broken = false,
			frontAt = nil,
			ticketUntil = 0,
		}
	end
end

local function forget(instance: Instance)
	if instance:IsA("Model") then
		local entry = entries[instance]
		entries[instance] = nil
		if entry and entry.rig then
			R15Rig.Freeze(entry.rig)
		end
	end
end

local function stop(entry: Entry)
	if entry.animated and entry.rig then
		R15Rig.Freeze(entry.rig)
	end
	entry.animated = false
end

-- Guichet voisin du guichetier (même dossier de station, attribut Post = poste du figurant).
local function counterOf(model: Model): Instance?
	local parent = model.Parent
	if parent == nil then
		return nil
	end
	for _, child in parent:GetChildren() do
		if child:IsA("Model") and child:GetAttribute(CATTR.Post) == CharacterRigs.Lot2.StaffPost then
			return child
		end
	end
	return nil
end

-- Forfait montré pendant la remise (TimePosition du clip), suivi à chaque image jusqu'à la fin du clip.
local function followTicket(entry: Entry, rig: R15Rig.Rig)
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function()
		local played = R15Rig.GestureTime(rig, HANDOVER)
		local over = played == nil and os.clock() > entry.ticketUntil
		R15Rig.SetProp(rig, "Ticket", played ~= nil and R15Rules.TicketShown(played))
		if over or os.clock() > entry.ticketUntil + 1 then
			R15Rig.SetProp(rig, "Ticket", false)
			if connection then
				connection:Disconnect()
			end
		end
	end)
end

-- Client de devant changé (servi ou reparti) : le guichetier tend un forfait.
checkHandover = function(entry: Entry, rig: R15Rig.Rig)
	local counter = counterOf(entry.model)
	local value = if counter then counter:GetAttribute(CATTR.FrontAt) else nil
	local frontAt = if typeof(value) == "number" then value else 0
	local previous = entry.frontAt
	entry.frontAt = frontAt
	if previous == nil or previous == 0 or previous == frontAt then
		return
	end
	if not R15Rig.Available()[HANDOVER] or os.clock() < entry.ticketUntil then
		return
	end
	entry.ticketUntil = os.clock() + (CharacterRigs.Lot2.OneShots[HANDOVER] or 2.5)
	R15Rig.Gesture(rig, HANDOVER :: R15Rules.ClipKey)
	followTicket(entry, rig)
end

local function refresh()
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local reduced = reducedMotion()
	-- Les plus proches d'abord (MaxAnimated au plus, comme les visiteurs).
	local near: { { entry: Entry, distance: number } } = {}
	for model, entry in entries do
		if model.Parent == nil or not model:IsDescendantOf(Workspace) then
			stop(entry)
			continue
		end
		local distance = if eye then (model:GetPivot().Position - eye).Magnitude else math.huge
		if R15Rules.NpcAnimated(distance, reduced) and not entry.broken then
			table.insert(near, { entry = entry, distance = distance })
		else
			stop(entry)
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	for index, item in near do
		local entry = item.entry
		if index > CharacterRigs.MaxAnimated then
			stop(entry)
			continue
		end
		local rig = entry.rig
		if rig == nil then
			rig = R15Rig.Adopt(entry.model)
			entry.rig = rig
			if rig == nil then
				entry.broken = true -- pas de racine (modèle incomplet) : laissé en pose de repos
				continue
			end
		end
		R15Rig.Play(rig :: R15Rig.Rig, R15Rules.NpcClip(entry.model:GetAttribute(R15Rules.NpcClipAttribute)), 1)
		entry.animated = true
		if entry.model.Name == STAFF_NAME then
			checkHandover(entry, rig :: R15Rig.Rig)
		end
	end
end

function NpcRigController.GetDebug(): { [string]: any }
	local tracked, animated = 0, 0
	for _, entry in entries do
		tracked += 1
		if entry.animated then
			animated += 1
		end
	end
	return { tracked = tracked, animated = animated }
end

function NpcRigController.Init() end

function NpcRigController.Start()
	CollectionService:GetInstanceAddedSignal(R15Rules.NpcTag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(R15Rules.NpcTag):Connect(forget)
	for _, instance in CollectionService:GetTagged(R15Rules.NpcTag) do
		track(instance)
	end
	task.spawn(function()
		while true do
			local ok, err = pcall(refresh)
			if not ok then
				warn(`[NpcRig] {err}`)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return NpcRigController
