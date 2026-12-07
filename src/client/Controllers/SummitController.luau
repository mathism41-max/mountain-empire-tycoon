--!strict
-- SummitController : grand chalet du sommet côté client (effet d'apparition des blocs, message de découverte, réplique de Marcel, intentions « Y aller » / « Redescendre », soirée, déplacement). Propriétaire : lead-luau-developer.
--
-- Aucune autorité : l'état vient de l'attribut Player SummitState (SummitService) ; les blocs sont des Models
-- Station/Summit/Block_<id> (attributs ClientContract.SummitAttributes). L'effet d'apparition est LOCAL (le serveur a
-- déjà posé le bloc à sa place) : joué seulement si le bloc vient d'être acheté (AppearAt récent), jamais au
-- chargement. Spec : docs/design/GRAND_CHALET.md v1.1 §2.2, §2.3, §4.2. Textes : UI/Strings.Summit.
-- Interface (carte « Grand chalet », bouton « Y aller », ligne du HUD, fondu au noir) : ui-ux, 2e lot.
--
-- API publique (client) :
--   SummitController.GetState(): number                  -- `gc` publié par le serveur (0 sans profil)
--   SummitController.RequestTravel(dir: "Up" | "Down")    -- intention ; réponse par ActionResult "SummitTravel"
--   SummitController.RequestMove(site: number)
--   SummitController.RequestParty()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Summit = require(Shared:WaitForChild("Config"):WaitForChild("Summit"))

local UI = script.Parent.Parent:WaitForChild("UI")
local MarcelLine = require(UI:WaitForChild("MarcelLine"))
local Notices = require(UI:WaitForChild("Notices"))
local StationView = require(UI:WaitForChild("StationView"))
local Strings = require(UI:WaitForChild("Strings"))

local PATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SummitAttributes
local RECENT_SECONDS = 2.5 -- au-delà, le bloc est déjà en place (chargement, streaming) : aucun effet
local DROP_STUDS = 8
local RISE_SECONDS = 0.6
local DROP_SECONDS = 0.4
local FADE_SECONDS = 0.6
local POLL_SECONDS = 1

local player = Players.LocalPlayer

local SummitController = {}

local watched: Instance? = nil
local watchConnection: RBXScriptConnection? = nil

local function parts(model: Instance): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(list, descendant)
		end
	end
	return list
end

-- Effet local : Rise (sort de la neige), Drop (descend de 8 studs), Fade (intérieur, fondu).
local function animate(model: Model)
	local appear = model:GetAttribute(SATTR.Appear)
	local at = model:GetAttribute(SATTR.AppearAt)
	if typeof(at) ~= "number" or at <= 0 or Workspace:GetServerTimeNow() - at > RECENT_SECONDS then
		return
	end
	local list = parts(model)
	if #list == 0 then
		return
	end
	if appear == "Fade" then
		local info = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, part in list do
			local final = part.Transparency
			part.Transparency = 1
			TweenService:Create(part, info, { Transparency = final }):Play()
		end
		return
	end
	local _, size = model:GetBoundingBox()
	local offset = if appear == "Rise" then -size.Y else DROP_STUDS
	local seconds = if appear == "Rise" then RISE_SECONDS else DROP_SECONDS
	local style = if appear == "Rise" then Enum.EasingStyle.Quad else Enum.EasingStyle.Bounce
	local info = TweenInfo.new(seconds, style, Enum.EasingDirection.Out)
	for _, part in list do
		local final = part.CFrame
		part.CFrame = final + Vector3.new(0, offset, 0)
		TweenService:Create(part, info, { CFrame = final }):Play()
	end
end

local function onChild(child: Instance)
	if child:IsA("Model") and typeof(child:GetAttribute(SATTR.Block)) == "string" then
		-- Atomic : le Model arrive avec ses pièces ; un tour de plus pour les descendants tardifs.
		task.defer(animate, child)
	end
end

-- Suit le dossier Station/Summit de la vallée du joueur (recréé à chaque occupation).
local function watch()
	local station = StationView.Folder()
	local folder = if station then station:FindFirstChild(Summit.FolderName) else nil
	if folder == watched then
		return
	end
	if watchConnection then
		watchConnection:Disconnect()
		watchConnection = nil
	end
	watched = folder
	if folder then
		watchConnection = folder.ChildAdded:Connect(onChild)
	end
end

local function onProgress(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local kind = (payload :: any).kind
	if kind == "SummitDiscovered" then
		Notices.Toast(Strings.Summit.Discovered, { key = "SummitDiscovered", duration = 4, immediate = true })
	elseif kind == "SummitHint" then
		MarcelLine.Show("Summit")
	end
end

function SummitController.GetState(): number
	local value = player:GetAttribute(PATTR.SummitState)
	return if typeof(value) == "number" then value else 0
end

function SummitController.RequestTravel(dir: "Up" | "Down")
	Net.FireServer(Network.Names.SummitTravel, dir)
end

function SummitController.RequestMove(site: number)
	Net.FireServer(Network.Names.SummitMove, site)
end

function SummitController.RequestParty()
	Net.FireServer(Network.Names.SummitParty)
end

function SummitController.Init() end

function SummitController.Start()
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, onProgress)
	if not ok then
		warn(`[Summit] ProgressEvent non suivi : {err}`)
	end
	task.spawn(function()
		while true do
			local okWatch, errWatch = pcall(watch)
			if not okWatch then
				warn(`[Summit] {errWatch}`)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

return SummitController
