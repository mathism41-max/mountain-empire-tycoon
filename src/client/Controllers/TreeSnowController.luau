--!strict
-- TreeSnowController : neige qui tombe d'un sapin quand un joueur le frôle (petite bouffée de flocons et de poudre, léger tremblement de la neige du sapin), avec un délai de recharge par sapin ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Lot Lead 2 « monde vivant » (2026-12-10, validé par le créateur ; DEC-103). Drapeau Config/Features.TreeSnow ;
--   valeurs Config/SnowLife.TreeSnow ; règles pures Utilities/SnowLifeRules (tests/unit/SnowLife.spec) ; contexte :
--   Controllers/SnowLifeController.
-- - Sapins suivis (posés par tools/studio/BuildMountain.luau) : Models `Tree_<genre>` enfants de MET_Map.Forest (forêt
--   de la carte, jusqu'à 3 500, ModelStreamingMode Atomic) et des dossiers `Trees` des décors de vallée
--   (MET_Map.Valleys.Valley_<i>.<décor>.Trees). Indexés dans une GRILLE (maille CellStuds) à leur arrivée en streaming
--   (ChildAdded) et retirés à leur départ (ChildRemoved) : aucune recherche sur tout le monde, aucun Touched.
--   Relecture QA 2, S3-17 : les sapins à indexer passent par une FILE traitée par tranches (au plus IndexBudgetMs par
--   image, SnowLifeRules.IndexContinue) : plus d'à-coup à l'arrivée (3 500 GetBoundingBox d'un coup auparavant).
-- - Détection : CheckHz fois par seconde, pour le joueur local et au plus MaxOthers autres joueurs proches de la
--   caméra ; 9 mailles autour de chacun ; SnowLifeRules.Brushes (distance à plat, hauteur, vitesse observée).
--   Recharge CooldownSeconds par sapin ; au plus MaxPuffsPerSecond bouffées par seconde en tout.
-- - Bouffée : MaxPuffEmitters points d'émission réutilisés (Attachments sur Workspace.Terrain, deux ParticleEmitter
--   chacun, Rate 0) ; seulement des Emit (aucun débit continu). Quantités SnowLifeRules.PuffCounts (effets réduits :
--   moins ; coupés : rien).
-- - Tremblement : pièces de neige du sapin (nom finissant par `_Snow` / `_SnowShade` du kit de l'Art, ou pièce de
--   matière Snow du repli), CFrame LOCAL décalé quelques dixièmes de seconde puis remis EXACTEMENT à sa valeur ; au plus
--   MaxShakes sapins à la fois ; aucun si « réduire les mouvements » ou sans pièce de neige.
--
-- - Frôler (finitions du 2026-12-11) : distance à plat au tronc <= SnowLifeRules.BrushReach (au moins BrushMinStuds =
--   3,5 studs ; grands sapins : sous les branches), personnage entre 2 studs sous le pied et 90 % de la hauteur, en
--   mouvement (MinSpeed). Joueur local et autres joueurs (skieurs) proches de la caméra. Les figurants (visiteurs)
--   restent sur les pistes, les files et les allées, alors que la forêt commence à 6 m des zones
--   (ForestRules.ZoneClearance) : ils ne sont pas suivis (à revoir si des sapins de décor bordent un jour une piste).
--
-- API : aucune (contrôleur autonome). Diagnostic : attributs LifeTrees* de SnowLifeController, commandes "Dump" et
-- "PuffNearest" (attribut `Command` de SnowLifeController, Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local Features = require(Config:WaitForChild("Features"))
local SnowLife = require(Config:WaitForChild("SnowLife"))
local SnowLifeRules = require(Utilities:WaitForChild("SnowLifeRules"))
local World = require(Config:WaitForChild("World"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local CFG = SnowLife.TreeSnow

type Tree = {
	model: Model,
	x: number,
	z: number,
	baseY: number,
	height: number,
	radius: number,
	cell: number,
	readyAt: number?,
	snow: { BasePart }?, -- trouvées à la 1re bouffée (nil : pas encore cherchées)
}

type Shake = {
	tree: Tree,
	parts: { BasePart },
	origins: { CFrame },
	axis: Vector3,
	startedAt: number,
}

type Mover = { prev: Vector3?, prevAt: number }

local TreeSnowController = {}

local trees: { [Model]: Tree } = {}
local grid: { [number]: { Tree } } = {}
local treeCount = 0
local shakes: { Shake } = {}
local emitters: { { attachment: Attachment, flakes: ParticleEmitter, powder: ParticleEmitter } } = {}
local nextEmitter = 1
local movers: { [Player]: Mover } = {}
local checkAt = 0
local budgetAt = 0
local budgetLeft = CFG.MaxPuffsPerSecond
local puffs = 0
local level: SnowLifeRules.Level = "Full"
local indexQueue: { Instance } = {} -- S3-17 : sapins arrivés, pas encore indexés
local indexHead = 1
local indexing = false

-- ===== Grille =====

local function addToGrid(tree: Tree)
	local bucket = grid[tree.cell]
	if bucket == nil then
		bucket = {}
		grid[tree.cell] = bucket
	end
	table.insert(bucket :: { Tree }, tree)
end

local function removeFromGrid(tree: Tree)
	local bucket = grid[tree.cell]
	if bucket == nil then
		return
	end
	local index = table.find(bucket, tree)
	if index then
		bucket[index] = bucket[#bucket]
		bucket[#bucket] = nil
	end
	if #bucket == 0 then
		grid[tree.cell] = nil
	end
end

local function untrack(child: Instance)
	if not child:IsA("Model") then
		return
	end
	local model = child :: Model
	local tree = trees[model]
	if tree == nil then
		return
	end
	removeFromGrid(tree)
	trees[model] = nil
	treeCount -= 1
end

local function track(child: Instance)
	if not child:IsA("Model") then
		return
	end
	local model = child :: Model
	if trees[model] ~= nil or string.sub(model.Name, 1, #CFG.TreePrefix) ~= CFG.TreePrefix then
		return
	end
	if not model:IsDescendantOf(Workspace) then
		return -- reparti (streaming) avant son tour dans la file
	end
	local ok, box, size = pcall(function(): (CFrame, Vector3)
		return model:GetBoundingBox()
	end)
	if not ok or typeof(box) ~= "CFrame" or typeof(size) ~= "Vector3" or size.Y <= 0.5 then
		return
	end
	local center = box.Position
	local tree: Tree = {
		model = model,
		x = center.X,
		z = center.Z,
		baseY = center.Y - size.Y / 2,
		height = size.Y,
		radius = math.min(size.X, size.Z) / 2,
		cell = SnowLifeRules.CellKey(center.X, center.Z, CFG.CellStuds),
		readyAt = nil,
		snow = nil,
	}
	trees[model] = tree
	treeCount += 1
	addToGrid(tree)
end

-- S3-17 : vide la file par tranches bornées en temps (une par image), puis s'arrête.
local function drainIndex()
	while indexHead <= #indexQueue do
		local started = os.clock()
		local done = 0
		while
			SnowLifeRules.IndexContinue(
				done,
				#indexQueue - indexHead + 1,
				(os.clock() - started) * 1000,
				CFG.IndexBudgetMs,
				CFG.IndexMinPerSlice
			)
		do
			local child = indexQueue[indexHead] -- pas de trou en tête (# resterait fiable) : la file est vidée à la fin
			indexHead += 1
			track(child)
			done += 1
		end
		if indexHead <= #indexQueue then
			RunService.Heartbeat:Wait()
		end
	end
	table.clear(indexQueue)
	indexHead = 1
	indexing = false
end

local function enqueue(child: Instance)
	if not child:IsA("Model") then
		return
	end
	table.insert(indexQueue, child)
	if not indexing then
		indexing = true
		-- Atomic : le modèle arrive entier ; la 1re tranche attend la fin de l'image pour sa boîte.
		task.defer(drainIndex)
	end
end

local function watchFolder(container: Instance)
	for _, child in container:GetChildren() do
		enqueue(child)
	end
	container.ChildAdded:Connect(enqueue)
	container.ChildRemoved:Connect(untrack)
end

-- Décors des vallées : dossiers `Trees` (un niveau sous chaque Valley_<i>).
local function watchValley(valley: Instance)
	local function consider(child: Instance)
		local folder = child:FindFirstChild(CFG.DressingTreesFolder)
		if folder and folder:IsA("Folder") then
			watchFolder(folder)
		end
	end
	for _, child in valley:GetChildren() do
		consider(child)
	end
	valley.ChildAdded:Connect(function(child)
		task.defer(consider, child)
	end)
end

-- ===== Bouffée et tremblement =====

local function makeEmitters()
	for _ = 1, CFG.MaxPuffEmitters do
		local attachment = Instance.new("Attachment")
		attachment.Name = "MET_TreeSnowPuff"
		local flakes = Instance.new("ParticleEmitter")
		flakes.Name = "Flakes"
		flakes.Texture = CFG.FlakeTexture
		flakes.Rate = 0
		flakes.Lifetime = NumberRange.new(1.1, 1.8)
		flakes.Speed = NumberRange.new(0.8, 2.6)
		flakes.SpreadAngle = Vector2.new(180, 180)
		flakes.Acceleration = Vector3.new(0, -9, 0)
		flakes.Drag = 1.5
		flakes.RotSpeed = NumberRange.new(-120, 120)
		flakes.Rotation = NumberRange.new(0, 360)
		flakes.Color = ColorSequence.new(CFG.SnowColor)
		flakes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.08) })
		flakes.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.75, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		flakes.LightInfluence = 0.8
		flakes.Parent = attachment
		local powder = Instance.new("ParticleEmitter")
		powder.Name = "Powder"
		powder.Texture = CFG.PowderTexture
		powder.Rate = 0
		powder.Lifetime = NumberRange.new(0.9, 1.4)
		powder.Speed = NumberRange.new(0.5, 1.5)
		powder.SpreadAngle = Vector2.new(180, 180)
		powder.Acceleration = Vector3.new(0, -3, 0)
		powder.Drag = 2
		powder.Rotation = NumberRange.new(0, 360)
		powder.Color = ColorSequence.new(CFG.SnowColor)
		powder.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
		powder.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		powder.LightInfluence = 0.8
		powder.Parent = attachment
		attachment.Parent = Workspace.Terrain
		table.insert(emitters, { attachment = attachment, flakes = flakes, powder = powder })
	end
end

local function snowPartsOf(tree: Tree): { BasePart }
	local found = tree.snow
	if found then
		return found
	end
	local list: { BasePart } = {}
	for _, descendant in tree.model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local name = descendant.Name
			if
				string.sub(name, -5) == "_Snow"
				or string.sub(name, -10) == "_SnowShade"
				or (descendant.Material == Enum.Material.Snow and not descendant.CanCollide)
			then
				table.insert(list, descendant)
			end
		end
	end
	tree.snow = list
	return list
end

local function startShake(tree: Tree, toward: Vector3, now: number)
	if SnowLifeController.IsReducedMotion() or #shakes >= CFG.MaxShakes then
		return
	end
	for _, shake in shakes do
		if shake.tree == tree then
			return
		end
	end
	local parts = snowPartsOf(tree)
	if #parts == 0 then
		return
	end
	local origins: { CFrame } = {}
	for _, part in parts do
		table.insert(origins, part.CFrame)
	end
	local flat = Vector3.new(toward.X, 0, toward.Z)
	local axis = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
	table.insert(shakes, { tree = tree, parts = parts, origins = origins, axis = axis, startedAt = now })
end

local function puff(tree: Tree, root: BasePart, now: number)
	local flakes, powder = SnowLifeRules.PuffCounts(level)
	if flakes <= 0 then
		return
	end
	local slot = emitters[nextEmitter]
	nextEmitter = nextEmitter % #emitters + 1
	-- Entre le personnage et le tronc, un peu au-dessus de la tête (neige qui tombe des branches). Attachment posé sur
	-- Terrain (repère = monde) : Position = position monde.
	local head = root.Position
	local towardTree = Vector3.new(tree.x - head.X, 0, tree.z - head.Z)
	local offset = if towardTree.Magnitude > 1e-3
		then towardTree.Unit * math.min(towardTree.Magnitude * 0.5, 1.5)
		else Vector3.zero
	local y = math.min(head.Y + CFG.PuffHeight, tree.baseY + tree.height * 0.85)
	slot.attachment.Position = Vector3.new(head.X + offset.X, y, head.Z + offset.Z)
	slot.flakes:Emit(flakes)
	if powder > 0 then
		slot.powder:Emit(powder)
	end
	puffs += 1
	startShake(tree, towardTree, now)
end

local function shakeStep(now: number)
	if #shakes == 0 then
		return
	end
	local reduced = SnowLifeController.IsReducedMotion()
	local moveParts: { BasePart } = {}
	local moveFrames: { CFrame } = {}
	for index = #shakes, 1, -1 do
		local shake = shakes[index]
		local t = now - shake.startedAt
		local done = reduced or t >= CFG.ShakeSeconds or shake.tree.model.Parent == nil
		local offset = if done then 0 else SnowLifeRules.ShakeOffset(t, false)
		for i, part in shake.parts do
			if part.Parent ~= nil then
				table.insert(moveParts, part)
				table.insert(moveFrames, shake.origins[i] + shake.axis * offset)
			end
		end
		if done then
			table.remove(shakes, index) -- remis à l'origine exacte (offset 0) dans ce même passage
		end
	end
	if #moveParts > 0 then
		Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ===== Détection =====

local function check(now: number)
	if now >= budgetAt then
		budgetAt = now + 1
		budgetLeft = CFG.MaxPuffsPerSecond
	end
	for _, body in SnowLifeController.Nearby(CFG.TrackStuds, CFG.MaxOthers) do
		local pos = body.root.Position
		local mover = movers[body.player]
		if mover == nil then
			mover = { prev = nil, prevAt = now }
			movers[body.player] = mover
		end
		local m = mover :: Mover
		local prev = m.prev
		local elapsed = now - m.prevAt
		local speed = if prev ~= nil and elapsed > 1e-3
			then Vector3.new(pos.X - prev.X, 0, pos.Z - prev.Z).Magnitude / elapsed
			else 0
		m.prev, m.prevAt = pos, now
		if speed < CFG.MinSpeed then
			continue
		end
		for _, key in SnowLifeRules.CellsAround(pos.X, pos.Z, CFG.CellStuds) do
			local bucket = grid[key]
			if bucket == nil then
				continue
			end
			for _, tree in bucket do
				if budgetLeft <= 0 then
					return
				end
				if not SnowLifeRules.CooldownReady(now, tree.readyAt) then
					continue
				end
				local dx, dz = pos.X - tree.x, pos.Z - tree.z
				local horizontal = math.sqrt(dx * dx + dz * dz)
				if SnowLifeRules.Brushes(horizontal, pos.Y - tree.baseY, tree.radius, tree.height, speed) then
					tree.readyAt = now + CFG.CooldownSeconds
					budgetLeft -= 1
					puff(tree, body.root, now)
				end
			end
		end
	end
end

local function onHeartbeat()
	local now = os.clock()
	shakeStep(now)
	if level == "Off" or now < checkAt then
		return
	end
	checkAt = now + 1 / CFG.CheckHz
	check(now)
	for player, mover in movers do
		if player.Parent == nil or now - mover.prevAt > 5 then
			movers[player] = nil
		end
	end
	SnowLifeController.SetDiag("Trees", `{treeCount} suivis, {puffs} bouffées, {#shakes} tremblent`)
end

-- ===== Commande Studio "PuffNearest" (finitions du 2026-12-11) =====

-- Neige du sapin suivi le plus proche du joueur, recharge ignorée ; imprime de quoi juger le frôlement réel.
local function puffNearest()
	if not Features.TreeSnow then
		print("[SnowLife] PuffNearest : Config/Features.TreeSnow = false")
		return
	end
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		print("[SnowLife] PuffNearest : pas de personnage")
		return
	end
	local pos = root.Position
	local best: Tree? = nil
	local bestDist = math.huge
	for _, tree in trees do
		local d = Vector2.new(pos.X - tree.x, pos.Z - tree.z).Magnitude
		if d < bestDist then
			best, bestDist = tree, d
		end
	end
	local waiting = #indexQueue - indexHead + 1
	if best == nil then
		print(
			`[SnowLife] PuffNearest : aucun sapin suivi ({treeCount} suivis, {math.max(waiting, 0)} en attente d'index)`
		)
		return
	end
	local tree = best :: Tree
	if level == "Off" then
		warn("[SnowLife] PuffNearest : effets visuels coupés (niveau Off) : rien ne s'affiche ; commande ForceFull")
	end
	local reach = SnowLifeRules.BrushReach(tree.radius)
	local above = pos.Y - tree.baseY
	tree.readyAt = nil
	puff(tree, root, os.clock())
	tree.readyAt = os.clock() + CFG.CooldownSeconds
	print(
		`[SnowLife] PuffNearest : {tree.model:GetFullName()} à {math.floor(bestDist * 10) / 10} studs du tronc`
			.. ` (portée de frôlement {math.floor(reach * 10) / 10}, couronne {math.floor(tree.radius * 10) / 10},`
			.. ` hauteur {math.floor(tree.height)}, joueur {math.floor(above * 10) / 10} au-dessus du pied) ;`
			.. ` niveau {level} ; {#snowPartsOf(tree)} pièces de neige ; {treeCount} sapins suivis, {puffs} bouffées`
	)
end

function TreeSnowController.Init() end

function TreeSnowController.Start()
	SnowLifeController.SetDiag("TreesFeature", Features.TreeSnow)
	SnowLifeController.RegisterCommand("PuffNearest", puffNearest)
	if not Features.TreeSnow then
		return
	end
	makeEmitters()
	level = SnowLifeController.GetLevel()
	SnowLifeController.Changed:Connect(function()
		level = SnowLifeController.GetLevel()
	end)
	SnowLifeController.RegisterDump("trees", function()
		local cells = 0
		for _ in grid do
			cells += 1
		end
		return { level = level, tracked = treeCount, cells = cells, puffs = puffs, shaking = #shakes }
	end)
	RunService.Heartbeat:Connect(onHeartbeat)
	local map = Workspace:WaitForChild(World.MapName, 60)
	if map == nil then
		warn("[SnowLife] MET_Map introuvable : neige des sapins inactive")
		return
	end
	local forest = map:WaitForChild(CFG.ForestFolder, 30)
	if forest then
		watchFolder(forest)
	end
	local valleys = map:WaitForChild(World.ValleysFolderName, 30)
	if valleys then
		for _, valley in valleys:GetChildren() do
			watchValley(valley)
		end
		valleys.ChildAdded:Connect(watchValley)
	end
end

return TreeSnowController
