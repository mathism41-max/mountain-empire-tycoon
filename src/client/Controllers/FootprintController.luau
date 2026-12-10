--!strict
-- FootprintController : traces de pas (pied gauche, pied droit) et sillons de skis qui restent dans la neige puis s'effacent en fondu (20 à 30 s), pour le joueur local et les joueurs proches ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Lot Lead 2 « monde vivant » (2026-12-10, validé par le créateur ; DEC-103). Drapeau Config/Features.Footprints ;
--   valeurs Config/SnowLife.Footprints ; règles pures Utilities/SnowLifeRules (tests/unit/SnowLife.spec) ; contexte
--   (niveau, réglage « Traces dans la neige », personnages proches) : Controllers/SnowLifeController.
-- - Aucune Remote, rien côté serveur : chaque client pose SES pièces locales (Workspace.MET_Footprints), ancrées, sans
--   collision, ni requête, ni contact, ni ombre.
-- - Budget PS5 : mesures CheckHz fois par seconde (pas par image) sur le joueur local et au plus MaxOthers autres
--   joueurs à moins de TrackStuds de la caméra ; un rayon (deux au plus) par trace posée, jamais par image. Pool de
--   MaxTotal pièces réutilisées (MaxPerOwner par joueur ; SnowLifeRules.Take recycle la plus ancienne). Fondu mis à
--   jour FadeHz fois par seconde ; une trace effacée rend sa place (pièce gardée, transparente).
-- - Lisibilité (Play du 2026-12-10, priorité du créateur) : creux bleu-gris ombré, dessous à LiftStuds au-dessus du sol
--   touché (le relief rendu du Terrain Snow cachait les traces posées à +0,01), trace fraîche plus marquée
--   (FreshBoost) qui se tasse en SettleSeconds, puis tenue et fondu.
-- - Surfaces (SnowLifeRules.HitVerdict) : Terrain Snow / Glacier ou pièce en Snow / Glacier (rubans de piste compris).
--   Rien sur les routes, dalles, planchers, bâtiments, roches ; une pièce sans collision d'une autre matière
--   (feuillage, effets) est traversée par un 2e rayon qui ne voit que les pièces avec collision.
-- - Genre (SnowLifeRules.TrackKind) : attribut Player SkisMode = "Skis" -> deux sillons parallèles par tronçon (longueur
--   selon la vitesse) ; sinon empreintes alternées ; rien assis (télésiège, motoneige) ni à l'arrêt.
-- - Coupées (et effacées) si le niveau n'est pas « Full » (Réduire les effets, mode performance, qualité basse) ou si
--   « Traces dans la neige » = Désactivées (SnowLifeRules.FootprintsOn).
--
-- API : aucune (contrôleur autonome). Diagnostic : attributs LifePrints* de SnowLifeController, commande "Dump".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Features = require(Config:WaitForChild("Features"))
local SnowLife = require(Config:WaitForChild("SnowLife"))
local SnowLifeRules = require(Utilities:WaitForChild("SnowLifeRules"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local CFG = SnowLife.Footprints
local SKIS_ATTR = ClientContract.PlayerAttributes.SkisMode
local FOLDER_NAME = "MET_Footprints"
local PARK = CFrame.new(0, -10000, 0) -- pièces libres rangées loin sous la carte

type Walker = {
	last: Vector3?, -- dernière position (pied) où une trace a été posée
	side: number, -- 1 pied droit, -1 pied gauche
	seenAt: number,
	prev: Vector3?, -- position à la mesure précédente (vitesse observée : aussi juste pour les autres joueurs)
	prevAt: number,
}

type Print = {
	part: BasePart,
	hold: number,
	fade: number,
	base: number,
	fresh: number, -- transparence au moment de la pose (plus marquée), rejoint `base` en SettleSeconds
	shown: number, -- dernière transparence écrite
}

local FootprintController = {}

local folder: Folder? = nil
local pool = SnowLifeRules.NewPool(CFG.MaxTotal, CFG.MaxPerOwner)
local prints: { [number]: Print } = {}
local walkers: { [Player]: Walker } = {}
local enabled = false
local checkAt = 0
local fadeAt = 0
local listAt = 0
local bodies: { SnowLifeController.Body } = {}
local rayParams = RaycastParams.new()
local solidParams = RaycastParams.new()
local placed = 0
local rejected = 0

rayParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.RespectCanCollide = true

-- ===== Pièces =====

local function ensureFolder(): Folder
	local existing = folder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function newPart(): BasePart
	local part = Instance.new("Part")
	part.Name = "Print"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = 1
	part.CFrame = PARK
	part.Parent = ensureFolder()
	return part
end

local function hideAll()
	for slot, entry in prints do
		entry.part.Transparency = 1
		entry.part.CFrame = PARK
		entry.shown = 1
		SnowLifeRules.Release(pool, slot)
	end
end

-- ===== Sol =====

local function refreshFilter()
	local list: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	if folder then
		table.insert(list, folder)
	end
	rayParams.FilterDescendantsInstances = list
	solidParams.FilterDescendantsInstances = list
end

-- Sol enneigé sous `at` : (position, normale) ou nil (pas de neige, en l'air, route, bâtiment).
local function snowBelow(at: Vector3): (Vector3?, Vector3?)
	local origin = at + Vector3.new(0, 1.5, 0)
	local direction = Vector3.new(0, -(CFG.RayDepth + 1.5), 0)
	local result = Workspace:Raycast(origin, direction, rayParams)
	for pass = 1, 2 do
		if result == nil then
			return nil, nil
		end
		local hit = result.Instance
		local isTerrain = hit:IsA("Terrain")
		local canCollide = isTerrain or (hit :: BasePart).CanCollide
		local verdict = SnowLifeRules.HitVerdict(result.Material.Name, isTerrain, canCollide)
		if verdict == "Accept" then
			return result.Position, result.Normal
		elseif verdict == "Reject" or pass == 2 then
			return nil, nil
		end
		result = Workspace:Raycast(origin, direction, solidParams)
	end
	return nil, nil
end

-- ===== Pose =====

local function place(owner: number, cframe: CFrame, size: Vector3, color: Color3, base: number, now: number)
	local slot, fresh = SnowLifeRules.Take(pool, owner, now)
	local entry = prints[slot]
	if entry == nil or fresh then
		entry = { part = newPart(), hold = 0, fade = 0, base = base, fresh = base, shown = 1 }
		prints[slot] = entry
	end
	local e = entry :: Print
	local hold, fade = SnowLifeRules.PrintLife(SnowLifeController.GetTracks())
	local fresh = math.max(0, base - CFG.FreshBoost)
	e.hold, e.fade, e.base, e.fresh = hold, fade, base, fresh
	e.part.Size = size
	e.part.Color = color
	e.part.CFrame = cframe
	e.part.Transparency = fresh
	e.shown = fresh
	placed += 1
end

-- Centre d'une trace d'épaisseur `thickness` posée sur le sol `ground` (normale `normal`) : dessous à LiftStuds
-- au-dessus du point touché, pour passer au-dessus du relief rendu du Terrain (Play du 2026-12-10).
local function liftedCenter(ground: Vector3, normal: Vector3, thickness: number): Vector3
	return ground + normal * (CFG.LiftStuds + thickness / 2)
end

-- Repère posé sur la neige : origine `at`, normale `up`, regard `look` (projeté sur le plan du sol).
local function groundFrame(at: Vector3, up: Vector3, look: Vector3): CFrame?
	local flat = look - up * look:Dot(up)
	if flat.Magnitude < 1e-3 then
		return nil
	end
	flat = flat.Unit
	local right = flat:Cross(up)
	return CFrame.fromMatrix(at, right, up, -flat)
end

local function stepBody(body: SnowLifeController.Body, now: number)
	local player = body.player
	local walker = walkers[player]
	if walker == nil then
		walker = { last = nil, side = 1, seenAt = now, prev = nil, prevAt = now }
		walkers[player] = walker
	end
	local w = walker :: Walker
	w.seenAt = now
	local humanoid = body.humanoid
	local hip = if humanoid then humanoid.HipHeight else 2
	local feet = body.root.Position - Vector3.new(0, hip + body.root.Size.Y / 2, 0)
	local prev = w.prev
	local elapsed = now - w.prevAt
	local speed = if prev ~= nil and elapsed > 1e-3
		then Vector3.new(feet.X - prev.X, 0, feet.Z - prev.Z).Magnitude / elapsed
		else 0
	w.prev, w.prevAt = feet, now
	local sitting = humanoid ~= nil and (humanoid.Sit or humanoid.SeatPart ~= nil)
	local kind = SnowLifeRules.TrackKind(player:GetAttribute(SKIS_ATTR), sitting, speed)
	if kind == nil then
		w.last = nil -- reprise propre (pas de long sillon après un arrêt ou un télésiège)
		return
	end
	local last = w.last
	if last == nil then
		w.last = feet
		return
	end
	local delta = feet - last
	local flat = Vector3.new(delta.X, 0, delta.Z)
	local travelled = flat.Magnitude
	if travelled > 40 then
		w.last = feet -- téléportation : on repart d'ici
		return
	end
	local owner = player.UserId
	if kind == "Boot" then
		if travelled < CFG.StrideStuds then
			return
		end
		w.last = feet
		w.side = -w.side
		local dir = flat.Unit
		local right = dir:Cross(Vector3.yAxis)
		local at = feet + right * (w.side * CFG.FootSpacing / 2)
		local ground, normal = snowBelow(at)
		if ground == nil or normal == nil then
			rejected += 1
			return
		end
		local frame = groundFrame(liftedCenter(ground, normal, CFG.BootSize.Y), normal, dir)
		if frame then
			place(owner, frame, CFG.BootSize, CFG.BootColor, CFG.BaseTransparency, now)
		end
	else
		local segment = SnowLifeRules.SkiSegment(speed)
		if travelled < segment then
			return
		end
		w.last = feet
		local mid = last:Lerp(feet, 0.5)
		local ground, normal = snowBelow(mid)
		if ground == nil or normal == nil then
			rejected += 1
			return
		end
		local frame = groundFrame(liftedCenter(ground, normal, CFG.SkiThickness), normal, flat.Unit)
		if frame == nil then
			return
		end
		local length = delta.Magnitude + 0.15 -- léger chevauchement entre tronçons
		local size = Vector3.new(CFG.SkiWidth, CFG.SkiThickness, length)
		for _, side in { -1, 1 } do
			place(
				owner,
				frame * CFrame.new(side * CFG.SkiSpacing / 2, 0, 0),
				size,
				CFG.SkiColor,
				CFG.SkiTransparency,
				now
			)
		end
	end
end

-- ===== Boucle =====

local function fadeStep(now: number)
	for slot, entry in prints do
		if pool.owners[slot] == nil then
			continue
		end
		local age = now - pool.placedAt[slot]
		if SnowLifeRules.PrintExpired(age, entry.hold, entry.fade) then
			SnowLifeRules.Release(pool, slot)
			entry.part.Transparency = 1
			entry.part.CFrame = PARK
			entry.shown = 1
		else
			local alpha =
				SnowLifeRules.PrintTransparency(age, entry.hold, entry.fade, entry.base, entry.fresh, CFG.SettleSeconds)
			if math.abs(alpha - entry.shown) >= 0.02 then
				entry.part.Transparency = alpha
				entry.shown = alpha
			end
		end
	end
end

local function onHeartbeat()
	local now = os.clock()
	if not enabled then
		return
	end
	if now >= listAt then
		listAt = now + 0.5
		bodies = SnowLifeController.Nearby(CFG.TrackStuds, CFG.MaxOthers)
		refreshFilter()
		for player, walker in walkers do
			if now - walker.seenAt > 5 or player.Parent == nil then
				walkers[player] = nil
			end
		end
	end
	if now >= checkAt then
		checkAt = now + 1 / CFG.CheckHz
		for _, body in bodies do
			if body.root.Parent ~= nil then
				stepBody(body, now)
			end
		end
	end
	if now >= fadeAt then
		fadeAt = now + 1 / CFG.FadeHz
		fadeStep(now)
		SnowLifeController.SetDiag(
			"Prints",
			`{SnowLifeRules.Count(pool)}/{pool.size} (posées {placed}, hors neige {rejected})`
		)
	end
end

local function refreshEnabled()
	local on = SnowLifeRules.FootprintsOn(SnowLifeController.GetLevel(), SnowLifeController.GetTracks())
	if on == enabled then
		return
	end
	enabled = on
	if not on then
		hideAll()
		table.clear(walkers)
	end
	SnowLifeController.SetDiag("PrintsOn", on)
end

function FootprintController.Init() end

function FootprintController.Start()
	SnowLifeController.SetDiag("PrintsFeature", Features.Footprints)
	if not Features.Footprints then
		return
	end
	SnowLifeController.RegisterDump("footprints", function()
		return {
			enabled = enabled,
			used = SnowLifeRules.Count(pool),
			parts = pool.size,
			maxTotal = CFG.MaxTotal,
			maxPerOwner = CFG.MaxPerOwner,
			tracked = #bodies,
			placed = placed,
			offSnow = rejected,
		}
	end)
	Players.PlayerRemoving:Connect(function(player)
		walkers[player] = nil
	end)
	SnowLifeController.Changed:Connect(refreshEnabled)
	refreshEnabled()
	RunService.Heartbeat:Connect(onHeartbeat)
end

return FootprintController
