--!strict
-- LegacyController : montre, chez CHAQUE client, le skin « Héritage de Steve » porté par chaque joueur (DEC-147) : couleur de rareté des skis de Steve et traînée de poudreuse en glisse. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Source : attributs Player LegacySkis / LegacyTrail (rareté portée, publiés par DailyGiftService) et SkisMode
--   (SkiService) de chaque joueur : le skin d'un joueur se voit chez tous les autres. Aucune Remote, rien d'envoyé.
-- - Skis : le modèle porté (Utilities/SkiModels.WornName, posé par le serveur) est teint localement par
--   Utilities/LegacyModels.ApplySkiSkin (modèle de l'Art SkiSkin_<Rarity> s'il existe, sinon la bande à la couleur de la
--   rareté) ; refait à chaque nouveau modèle (changement de mode) et à chaque changement d'attribut.
-- - Traînée : un émetteur sous les pieds (LegacyModels.TrailEmitter), allumé seulement en glisse (SkisMode "Skis") et
--   au-dessus de MIN_SPEED (vitesse mesurée par la position, aussi juste pour les autres joueurs).
-- - Budget (Art Bible §55.3) : mesures à STEP_HZ (pas par image), un émetteur par joueur au plus, 28 particules/s au
--   plus (10 en effets réduits) ; seulement les joueurs à moins de RANGE studs de la caméra.
-- - « Réduire les mouvements » ou effets réduits (Controllers/SnowLifeController) : Divin fixe (or, sans changement de
--   teinte), traînée plus courte et plus calme ; effets coupés (« Off ») : aucune traînée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local LegacyModels = require(Utilities:WaitForChild("LegacyModels"))
local SkiModels = require(Utilities:WaitForChild("SkiModels"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local ATTR = ClientContract.PlayerAttributes
local STEP_HZ = 10
local MIN_SPEED = 10 -- studs/s : sous cette vitesse, pas de poudreuse
local RANGE = 220 -- studs : au-delà, aucune traînée allumée
local FOOT_OFFSET = 0.6 -- studs derrière le centre du personnage

type Tracked = {
	character: Model?,
	connections: { RBXScriptConnection },
	skisRarity: string,
	tinted: { BasePart }, -- pièces teintes du Divin (animées)
	trailRarity: string,
	trailReduced: boolean,
	attachment: Attachment?,
	emitter: ParticleEmitter?,
	prev: Vector3?,
}

local LegacyController = {}

local tracked: { [Player]: Tracked } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}

local function reducedMotion(): boolean
	local ok, value = pcall(SnowLifeController.IsReducedMotion)
	return ok and value == true
end

local function effectsLevel(): string
	local ok, value = pcall(SnowLifeController.GetLevel)
	return if ok and typeof(value) == "string" then value else "Full"
end

local function wornSkis(character: Model?): Instance?
	return if character then character:FindFirstChild(SkiModels.WornName) else nil
end

local function applySkis(entry: Tracked)
	local model = wornSkis(entry.character)
	if model == nil then
		entry.tinted = {}
		return
	end
	local ok, tinted = pcall(LegacyModels.ApplySkiSkin, model, entry.skisRarity, ReplicatedStorage)
	entry.tinted = if ok and entry.skisRarity == "Divine" then tinted else {}
end

local function clearTrail(entry: Tracked)
	if entry.attachment then
		entry.attachment:Destroy()
	end
	entry.attachment = nil
	entry.emitter = nil
end

local function buildTrail(entry: Tracked)
	clearTrail(entry)
	local character = entry.character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if entry.trailRarity == "" or root == nil or not root:IsA("BasePart") or effectsLevel() == "Off" then
		return
	end
	local reduced = reducedMotion() or effectsLevel() ~= "Full"
	local emitter = LegacyModels.TrailEmitter(entry.trailRarity, ReplicatedStorage, reduced)
	if emitter == nil then
		return
	end
	local hip = if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	local attachment = Instance.new("Attachment")
	attachment.Name = LegacyModels.TrailName
	attachment.Position = Vector3.new(0, -(root.Size.Y / 2 + hip) + 0.2, FOOT_OFFSET)
	attachment.Parent = root
	emitter.Parent = attachment
	entry.attachment = attachment
	entry.emitter = emitter
	entry.trailReduced = reduced
end

local function readAttributes(player: Player, entry: Tracked)
	local skis = player:GetAttribute(ATTR.LegacySkis)
	local trail = player:GetAttribute(ATTR.LegacyTrail)
	entry.skisRarity = if typeof(skis) == "string" then skis else ""
	entry.trailRarity = if typeof(trail) == "string" then trail else ""
end

local function attachCharacter(player: Player, character: Model)
	local entry = tracked[player]
	if entry == nil then
		return
	end
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	entry.connections = {}
	entry.character = character
	entry.prev = nil
	table.insert(
		entry.connections,
		character.ChildAdded:Connect(function(child: Instance)
			if child.Name == SkiModels.WornName then
				task.defer(applySkis, entry) -- pièces du modèle soudées au même pas
			end
		end)
	)
	applySkis(entry)
	buildTrail(entry)
end

local function track(player: Player)
	if tracked[player] then
		return
	end
	local entry: Tracked = {
		character = nil,
		connections = {},
		skisRarity = "",
		tinted = {},
		trailRarity = "",
		trailReduced = false,
		attachment = nil,
		emitter = nil,
		prev = nil,
	}
	tracked[player] = entry
	readAttributes(player, entry)
	local list: { RBXScriptConnection } = {}
	table.insert(
		list,
		player:GetAttributeChangedSignal(ATTR.LegacySkis):Connect(function()
			readAttributes(player, entry)
			applySkis(entry)
		end)
	)
	table.insert(
		list,
		player:GetAttributeChangedSignal(ATTR.LegacyTrail):Connect(function()
			readAttributes(player, entry)
			buildTrail(entry)
		end)
	)
	table.insert(
		list,
		player.CharacterAdded:Connect(function(character: Model)
			attachCharacter(player, character)
		end)
	)
	playerConnections[player] = list
	if player.Character then
		attachCharacter(player, player.Character)
	end
end

local function untrack(player: Player)
	local entry = tracked[player]
	tracked[player] = nil
	if entry then
		for _, connection in entry.connections do
			connection:Disconnect()
		end
		clearTrail(entry)
	end
	for _, connection in playerConnections[player] or {} do
		connection:Disconnect()
	end
	playerConnections[player] = nil
end

-- Pas à STEP_HZ : traînée allumée en glisse et en mouvement près de la caméra ; or Divin animé.
local function step(dt: number, now: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local calm = reducedMotion()
	local level = effectsLevel()
	for player, entry in tracked do
		local character = entry.character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local position = if root and root:IsA("BasePart") then root.Position else nil
		local speed = 0
		if position and entry.prev and dt > 0 then
			speed = (position - entry.prev).Magnitude / dt
		end
		entry.prev = position
		-- Réglage changé (effets réduits, « réduire les mouvements ») : émetteur refait.
		local wantReduced = calm or level ~= "Full"
		if entry.emitter and (entry.trailReduced ~= wantReduced or level == "Off") then
			buildTrail(entry)
		elseif entry.emitter == nil and entry.trailRarity ~= "" and level ~= "Off" and character then
			buildTrail(entry)
		end
		local emitter = entry.emitter
		if emitter then
			local near = eye ~= nil and position ~= nil and (position - eye).Magnitude <= RANGE
			local gliding = player:GetAttribute(ATTR.SkisMode) == "Skis"
			emitter.Enabled = near and gliding and speed >= MIN_SPEED
		end
		if #entry.tinted > 0 then
			local color = if calm then (LegacyModels.Rarity("Divine") :: any).color else LegacyModels.DivineColor(now)
			for _, part in entry.tinted do
				if part.Parent ~= nil then
					part.Color = color
				end
			end
		end
	end
end

function LegacyController.Init() end

function LegacyController.Start()
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 1 / STEP_HZ then
			return
		end
		local elapsed = acc
		acc = 0
		local ok, err = pcall(step, elapsed, os.clock())
		if not ok then
			warn(`[Legacy] {err}`)
		end
	end)
end

return LegacyController
