--!strict
-- ChimneySmokeController : fumée douce et peu dense aux cheminées des chalets et bâtiments de la station qui n'en ont pas encore, plus visible le soir, arrêtée hors streaming ou loin de la caméra ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Lot Lead 2 « monde vivant » (2026-12-10, validé par le créateur ; DEC-103). Drapeau Config/Features.ChimneySmoke ;
--   valeurs Config/SnowLife.Smoke ; règles pures Utilities/SnowLifeRules (tests/unit/SnowLife.spec) ; contexte :
--   Controllers/SnowLifeController.
-- - Sources branchées (sûres : aucun autre module n'y met de fumée), dans chaque MET_Map.Valleys.Valley_<i>.Station :
--   * dossier AfterChalet (refuge de la forêt, chalet du lac gelé, cabanes de pêche) : Attachments `Smoke_<n>` /
--     `Chimney*` sous la pièce invisible `Markers` des modèles de l'Art (refuge_03_roof, lake_02_walls,
--     lake_05_fishinghuts) ;
--   * modèles `Building_<id>` (ConstructionService) : mêmes repères, sinon la pièce `Chimney` du greybox (café de
--     BuildingModels), sinon (finitions du 2026-12-11) la plus haute pièce du modèle de l'Art dont le nom dit
--     « cheminée » (SnowLifeRules.IsChimneyPartName) : Attachment local posé au sommet.
--   * (2026-12-11, Play : SmokeDump « 0/0 cheminées ») bâtiments `Building_<id>` SANS repère ni pièce « cheminée »
--     (modèles de l'Art dont la cheminée est fondue dans la pièce `_Stone`) : point estimé par genre (attribut Kind)
--     dans Config/SnowLife.Smoke.BuildingChimneys, affiné par une grille de rayons verticaux sur les pièces visibles
--     du modèle (SnowLifeRules.ProbeOffsets, ChimneyPoint : sommet le plus haut près du point) ; Attachment local
--     `MET_ChimneyEstimated` posé une fois sur la plus grande pièce du modèle.
--   * (2026-12-11) maisons du village de la vallée du JOUEUR (Valley_<i>/Village/Houses/House_<n>, repères Smoke_*
--     sous `Markers`) : mêmes règles de budget ; seulement réveillées (VillageAwakeOnly) et jamais si
--     VillageLifeController fume déjà le repère (SnowLifeRules.VillageSmokeEligible, relu à chaque contrôle).
--   Commande Studio "SmokeDump" (attribut `Command` de SnowLifeController) : cheminées suivies et allumées par ce
--   module, la plus proche du joueur (position, distance, allumée ou non, pourquoi), et les fumées du village et des
--   bâtiments V1 posées par VillageLifeController (émetteurs `Life_Smoke`) dans la vallée du joueur.
--   NON branchées (fumée déjà posée ailleurs) : Station/Village et Station/V1 (VillageLifeController), Station/Summit
--   (SummitService), Station/Skills (SkillVisualController), dameuses (GroomerKitController), cinématiques.
-- - Un repère qui porte déjà un émetteur (ParticleEmitter, Smoke, Fire) d'un autre module est ignoré (aucun doublon).
-- - Budget : un ParticleEmitter par cheminée, créé à la demande et gardé ÉTEINT ; une fois par CheckSeconds, seules les
--   SnowLifeRules.SmokeSlots cheminées les plus proches à moins de OnStuds de la caméra sont allumées. Débit et
--   transparence selon l'heure (SnowLifeRules.EveningFactor de Lighting.ClockTime : plus visible le soir) ; réécrits
--   seulement quand ils changent. Repère sorti du monde (streaming) : entrée oubliée (l'émetteur part avec le modèle).
--
-- API : aucune (contrôleur autonome). Diagnostic : attributs LifeSmoke* de SnowLifeController, commande "Dump".

local Lighting = game:GetService("Lighting")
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
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local CFG = SnowLife.Smoke
local EMITTER_NAME = "MET_ChimneySmoke"
local GREYBOX_ATTACHMENT = "MET_ChimneyTop"
local ESTIMATED_ATTACHMENT = "MET_ChimneyEstimated"
local LEVEL_BADGE = "LevelBadge" -- pancarte « NIV. 2 » au-dessus du toit (BuildingModels.AddLevelBadge) : pas un toit
local BATTR = ClientContract.BuildingAttributes
local VATTR = ClientContract.ValleyAttributes
local VILLAGE_AWAKE = ClientContract.VillageAttributes.Awake

type Source = {
	attachment: Attachment,
	emitter: ParticleEmitter?,
	on: boolean,
	house: Model?, -- maison du village (vallée du joueur, réveillée) : éligibilité relue à chaque contrôle
	valley: Instance?,
	kind: string, -- "Marker" | "Greybox" | "Named" | "Estimated" | "Village" (diagnostic SmokeDump)
}

local ChimneySmokeController = {}

local sources: { [Attachment]: Source } = {}
local sourceCount = 0
local checkAt = 0
local level: SnowLifeRules.Level = "Full"
local lastRate = -1
local lastAlpha = -1
local lastEvening = -1
local active = 0
local eligibleCount = 0
local localUserId = Players.LocalPlayer.UserId

-- ===== Émetteurs =====

local function hasForeignEffect(attachment: Attachment): boolean
	for _, child in attachment:GetChildren() do
		if child.Name ~= EMITTER_NAME and (child:IsA("ParticleEmitter") or child:IsA("Smoke") or child:IsA("Fire")) then
			return true
		end
	end
	return false
end

local function makeEmitter(attachment: Attachment): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = EMITTER_NAME
	emitter.Texture = CFG.Texture
	emitter.Rate = math.max(lastRate, 0)
	emitter.Lifetime = CFG.Lifetime
	emitter.Speed = CFG.Speed
	emitter.SpreadAngle = Vector2.new(7, 7)
	emitter.Acceleration = CFG.Wind
	emitter.Drag = 0.3
	emitter.RotSpeed = NumberRange.new(-12, 12)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Color = ColorSequence.new(CFG.Color:Lerp(CFG.EveningColor, math.max(lastEvening, 0)))
	emitter.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, CFG.SizeStart), NumberSequenceKeypoint.new(1, CFG.SizeEnd) })
	local alpha = if lastAlpha >= 0 then lastAlpha else CFG.DayTransparency
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.08, alpha),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 0
	emitter.LightInfluence = 0.7
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	emitter.Parent = attachment
	return emitter
end

local function add(attachment: Attachment, kind: string?, house: Model?, valley: Instance?)
	if sources[attachment] ~= nil or (house == nil and hasForeignEffect(attachment)) then
		return
	end
	sources[attachment] = {
		attachment = attachment,
		emitter = nil,
		on = false,
		house = house,
		valley = valley,
		kind = kind or "Marker",
	}
	sourceCount += 1
end

local function drop(attachment: Attachment)
	local source = sources[attachment]
	if source == nil then
		return
	end
	if source.emitter then
		source.emitter:Destroy()
	end
	sources[attachment] = nil
	sourceCount -= 1
end

-- Repère de cheminée de l'Art : Attachment `Smoke_<n>` / `Chimney*` sous la pièce `Markers`.
local function isMarker(instance: Instance): boolean
	return instance:IsA("Attachment")
		and SnowLifeRules.IsChimneyMarker(instance.Name)
		and instance.Parent ~= nil
		and (instance.Parent :: Instance).Name == CFG.MarkersHost
end

local function scanMarkers(root: Instance): number
	local found = 0
	for _, descendant in root:GetDescendants() do
		if isMarker(descendant) then
			add(descendant :: Attachment)
			found += 1
		end
	end
	return found
end

-- 2026-12-11 : cheminée d'un bâtiment de l'Art sans repère : point estimé de la Config (genre du bâtiment), affiné par
-- une grille de rayons verticaux sur les pièces VISIBLES du modèle (les boîtes invisibles d'ancrage sont ignorées).
local function estimatedChimney(model: Model): Attachment?
	local existing = model:FindFirstChild(ESTIMATED_ATTACHMENT, true)
	if existing and existing:IsA("Attachment") then
		return existing
	end
	local kind = model:GetAttribute(BATTR.Kind)
	local entry = if typeof(kind) == "string" then CFG.BuildingChimneys[kind] else nil
	if entry == nil then
		return nil
	end
	local visible: { Instance } = {}
	local host: BasePart? = nil
	local hostVolume = -1
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 and descendant.Name ~= LEVEL_BADGE then
			table.insert(visible, descendant)
			local size = descendant.Size
			local volume = size.X * size.Y * size.Z
			if volume > hostVolume then
				host, hostVolume = descendant, volume
			end
		end
	end
	if host == nil then
		return nil
	end
	local pivot = model:GetPivot()
	local box, size = model:GetBoundingBox()
	local startY = box.Position.Y + size.Y / 2 + 2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = visible
	local hits: { Vector3 } = {}
	for _, d in SnowLifeRules.ProbeOffsets(CFG.ProbeStuds, CFG.ProbeStep) do
		local at = pivot:PointToWorldSpace(Vector3.new(entry.offset.X + d.X, 0, entry.offset.Z + d.Y))
		local hit = Workspace:Raycast(Vector3.new(at.X, startY, at.Z), Vector3.new(0, -(size.Y + 4), 0), params)
		if hit then
			table.insert(hits, hit.Position)
		end
	end
	local point =
		SnowLifeRules.ChimneyPoint(hits, pivot:PointToWorldSpace(entry.offset), CFG.ChimneyLift, CFG.TopTolerance)
	local attachment = Instance.new("Attachment")
	attachment.Name = ESTIMATED_ATTACHMENT
	attachment.Parent = host
	attachment.WorldCFrame = CFrame.new(point) -- repère droit : la fumée part vers le haut
	return attachment
end

-- Bâtiment de la station : repères de l'Art, sinon sommet de la pièce `Chimney` du greybox.
local function scanBuilding(model: Instance)
	if not model:IsA("Model") or string.sub(model.Name, 1, #CFG.BuildingPrefix) ~= CFG.BuildingPrefix then
		return
	end
	if scanMarkers(model) > 0 then
		return
	end
	local chimney = model:FindFirstChild(CFG.GreyboxChimney)
	if chimney == nil or not chimney:IsA("BasePart") then
		-- Modèle de l'Art sans repère : la plus haute pièce « cheminée » (une seule fumée par bâtiment).
		local best: BasePart? = nil
		local bestTop = -math.huge
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") and SnowLifeRules.IsChimneyPartName(descendant.Name) then
				local top = descendant.Position.Y + descendant.Size.Y / 2
				if top > bestTop then
					best, bestTop = descendant, top
				end
			end
		end
		chimney = best
	end
	if chimney == nil or not chimney:IsA("BasePart") then
		-- 2026-12-11 : ni repère, ni pièce « cheminée » : point estimé de la Config (BuildingChimneys).
		local estimated = estimatedChimney(model :: Model)
		if estimated then
			add(estimated, "Estimated")
		end
		return
	end
	local top = chimney:FindFirstChild(GREYBOX_ATTACHMENT)
	if top == nil then
		-- Sommet MONDE de la pièce (une pièce de l'Art peut être tournée : son axe Y local n'est pas toujours vertical) ;
		-- repère droit (la fumée part vers le haut, EmissionDirection Top).
		local part = chimney :: BasePart
		local cf, half = part.CFrame, part.Size / 2
		local up = math.abs(cf.RightVector.Y) * half.X
			+ math.abs(cf.UpVector.Y) * half.Y
			+ math.abs(cf.LookVector.Y) * half.Z
		local attachment = Instance.new("Attachment")
		attachment.Name = GREYBOX_ATTACHMENT
		attachment.Parent = part
		attachment.WorldCFrame = CFrame.new(cf.Position + Vector3.new(0, up + 0.2, 0))
		top = attachment
	end
	if top and top:IsA("Attachment") then
		add(top, "Greybox")
	end
end

local function watchAfterChalet(folder: Instance)
	scanMarkers(folder)
	folder.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Attachment") then
			task.defer(function()
				if isMarker(descendant) then
					add(descendant :: Attachment)
				end
			end)
		end
	end)
end

-- Audit C-13 (2026-12-11) : une seule connexion ChildAdded par modèle de bâtiment, même s'il sort et revient du
-- streaming (avant : une connexion de plus à chaque retour). Clés faibles : un modèle détruit libère son entrée.
local buildingWatch: { [Instance]: RBXScriptConnection } = setmetatable({}, { __mode = "k" }) :: any

local function watchStation(station: Instance)
	local function consider(child: Instance)
		if child.Name == CFG.AfterChaletFolder then
			watchAfterChalet(child)
		elseif child:IsA("Model") and string.sub(child.Name, 1, #CFG.BuildingPrefix) == CFG.BuildingPrefix then
			scanBuilding(child)
			-- Modèle arrivé en morceaux (streaming non atomique) : nouvelle lecture quand `Markers` ou `Chimney` arrive.
			if buildingWatch[child] == nil then
				buildingWatch[child] = child.ChildAdded:Connect(function(part)
					if part.Name == CFG.MarkersHost or part.Name == CFG.GreyboxChimney then
						task.defer(scanBuilding, child)
					end
				end)
			end
		end
	end
	for _, child in station:GetChildren() do
		consider(child)
	end
	station.ChildAdded:Connect(function(child)
		task.defer(consider, child)
	end)
end

-- 2026-12-11 : maisons du village fixe de la vallée (Valley_<i>/Village/Houses/House_<n>) : repères Smoke_* sous
-- `Markers`, enregistrés avec leur maison et leur vallée ; l'éligibilité (vallée du joueur, réveil, fumée de
-- VillageLifeController) est relue à chaque contrôle.
local function houseOf(houses: Instance, descendant: Instance): Model?
	local current: Instance? = descendant
	while current and current.Parent ~= houses do
		current = current.Parent
	end
	return if current and current:IsA("Model") then current else nil
end

local function watchHouses(houses: Instance, valley: Instance)
	local function consider(descendant: Instance)
		if isMarker(descendant) then
			local house = houseOf(houses, descendant)
			if house then
				add(descendant :: Attachment, "Village", house, valley)
			end
		end
	end
	for _, descendant in houses:GetDescendants() do
		consider(descendant)
	end
	houses.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Attachment") then
			task.defer(consider, descendant)
		end
	end)
end

local function watchVillage(valley: Instance)
	local function onVillage(village: Instance)
		local houses = village:FindFirstChild(CFG.VillageHouses)
		if houses then
			watchHouses(houses, valley)
			return
		end
		local connection: RBXScriptConnection? = nil
		connection = village.ChildAdded:Connect(function(child)
			if child.Name == CFG.VillageHouses then
				if connection then
					connection:Disconnect()
				end
				watchHouses(child, valley)
			end
		end)
	end
	local village = valley:FindFirstChild(CFG.VillageFolder)
	if village then
		onVillage(village)
		return
	end
	local connection: RBXScriptConnection? = nil
	connection = valley.ChildAdded:Connect(function(child)
		if child.Name == CFG.VillageFolder then
			if connection then
				connection:Disconnect()
			end
			onVillage(child)
		end
	end)
end

local function watchValley(valley: Instance)
	watchVillage(valley)
	local station = valley:FindFirstChild(World.StationName)
	if station then
		watchStation(station)
		return
	end
	local connection: RBXScriptConnection? = nil
	connection = valley.ChildAdded:Connect(function(child)
		if child.Name == World.StationName then
			if connection then
				connection:Disconnect()
			end
			watchStation(child)
		end
	end)
end

-- Source utilisable à ce contrôle : toujours, sauf une maison du village (vallée du joueur, réveil, autre fumée).
local function eligible(source: Source): boolean
	local house = source.house
	if house == nil then
		return true
	end
	local valley = source.valley
	local owner = if valley then valley:GetAttribute(VATTR.OwnerUserId) else nil
	return SnowLifeRules.VillageSmokeEligible(
		owner == localUserId,
		house:GetAttribute(VILLAGE_AWAKE) == true,
		CFG.VillageAwakeOnly,
		hasForeignEffect(source.attachment)
	)
end

-- ===== Boucle (une fois par CheckSeconds) =====

local function setLook(evening: number)
	local rate = SnowLifeRules.SmokeRate(level, evening)
	local alpha = SnowLifeRules.SmokeTransparency(evening)
	if
		math.abs(rate - lastRate) < 0.02
		and math.abs(alpha - lastAlpha) < 0.01
		and math.abs(evening - lastEvening) < 0.05
	then
		return
	end
	lastRate, lastAlpha, lastEvening = rate, alpha, evening
	local transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.08, alpha),
		NumberSequenceKeypoint.new(1, 1),
	})
	local color = ColorSequence.new(CFG.Color:Lerp(CFG.EveningColor, evening))
	for _, source in sources do
		local emitter = source.emitter
		if emitter then
			emitter.Rate = rate
			emitter.Transparency = transparency
			emitter.Color = color
		end
	end
end

local function check()
	-- Repères sortis du monde (streaming, bâtiment reconstruit) : oubliés.
	local stale: { Attachment } = {}
	for attachment in sources do
		if not attachment:IsDescendantOf(Workspace) then
			table.insert(stale, attachment)
		end
	end
	for _, attachment in stale do
		drop(attachment)
	end
	setLook(SnowLifeRules.EveningFactor(Lighting.ClockTime))
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local wanted: { [Attachment]: boolean } = {}
	local slots = SnowLifeRules.SmokeSlots(level)
	eligibleCount = 0
	if eye and slots > 0 then
		local candidates: { { item: Attachment, dist: number } } = {}
		for attachment, source in sources do
			if eligible(source) then
				eligibleCount += 1
				table.insert(candidates, { item = attachment, dist = (attachment.WorldPosition - eye).Magnitude })
			end
		end
		for _, attachment in SnowLifeRules.RankNearest(candidates, slots, CFG.OnStuds) do
			wanted[attachment] = true
		end
	end
	active = 0
	for attachment, source in sources do
		local on = wanted[attachment] == true
		if on and source.emitter == nil then
			source.emitter = makeEmitter(attachment)
		end
		local emitter = source.emitter
		if emitter and emitter.Enabled ~= on then
			emitter.Enabled = on
		end
		source.on = on
		if on then
			active += 1
		end
	end
	SnowLifeController.SetDiag(
		"Smoke",
		`{active}/{eligibleCount} cheminées ({sourceCount} suivies ; soir {math.floor(lastEvening * 100 + 0.5)} %)`
	)
end

-- ===== Commande Studio "SmokeDump" (finitions du 2026-12-11) =====

local VILLAGE_SMOKE = "Life_Smoke" -- émetteurs de VillageLifeController (PREFIX .. "Smoke")

local function smokeDump()
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local from: Vector3? = if root and root:IsA("BasePart") then root.Position else nil
	if from == nil then
		local camera = Workspace.CurrentCamera
		from = if camera then camera.CFrame.Position else nil
	end
	local nearest: Attachment? = nil
	local nearestDist = math.huge
	for attachment in sources do
		if from and attachment:IsDescendantOf(Workspace) then
			local d = (attachment.WorldPosition - (from :: Vector3)).Magnitude
			if d < nearestDist then
				nearest, nearestDist = attachment, d
			end
		end
	end
	local byKind: { [string]: number } = {}
	for _, source in sources do
		byKind[source.kind] = (byKind[source.kind] or 0) + 1
	end
	local kinds: { string } = {}
	for kind, n in byKind do
		table.insert(kinds, `{kind} {n}`)
	end
	table.sort(kinds)
	print(
		`[SnowLife] SmokeDump : drapeau {Features.ChimneySmoke} ; niveau {level} ; {active}/{eligibleCount} cheminées`
			.. ` ({sourceCount} suivies : {if #kinds > 0 then table.concat(kinds, ", ") else "aucune"})`
			.. ` allumées (au plus {SnowLifeRules.SmokeSlots(level)}, à moins de {CFG.OnStuds} studs de la caméra) ;`
			.. ` débit {math.floor(lastRate * 100 + 0.5) / 100}/s ; soir {math.floor(lastEvening * 100 + 0.5)} %`
	)
	if nearest then
		local source = sources[nearest]
		local why = if source and source.on
			then "allumée"
			elseif source and not eligible(source) then "éteinte : maison endormie, autre vallée ou déjà fumée"
			elseif SnowLifeRules.SmokeSlots(level) == 0 then "éteinte : effets coupés"
			elseif nearestDist > CFG.OnStuds then "éteinte : trop loin de la caméra"
			else "éteinte : d'autres plus proches de la caméra"
		local p = nearest.WorldPosition
		print(
			`[SnowLife] cheminée la plus proche : {nearest:GetFullName()} à ({math.floor(p.X)}, {math.floor(p.Y)},`
				.. ` {math.floor(p.Z)}), {math.floor(nearestDist)} studs ; {why}`
		)
	else
		print(
			"[SnowLife] aucune cheminée suivie (bâtiments Building_* sans repère, sans pièce « cheminée » ni point"
				.. " BuildingChimneys pour leur genre ; maisons du village pas chargées)"
		)
	end
	-- Fumées du village et des bâtiments V1 (VillageLifeController), pour comparaison.
	local total, lit = 0, 0
	local villageNearest: ParticleEmitter? = nil
	local villageDist = math.huge
	local map = Workspace:FindFirstChild(World.MapName)
	local valleys = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	if valleys then
		for _, valley in valleys:GetChildren() do
			local station = valley:FindFirstChild(World.StationName)
			if station then
				for _, d in station:GetDescendants() do
					if d:IsA("ParticleEmitter") and d.Name == VILLAGE_SMOKE then
						total += 1
						if d.Enabled then
							lit += 1
						end
						local holder = d.Parent
						local at = if holder and holder:IsA("Attachment")
							then holder.WorldPosition
							elseif holder and holder:IsA("BasePart") then holder.Position
							else nil
						if at and from then
							local dist = (at - (from :: Vector3)).Magnitude
							if dist < villageDist then
								villageNearest, villageDist = d, dist
							end
						end
					end
				end
			end
		end
	end
	print(
		`[SnowLife] fumées du village (VillageLifeController) : {lit}/{total} allumées`
			.. (
				if villageNearest
					then ` ; la plus proche {(villageNearest :: ParticleEmitter):GetFullName()} à {math.floor(
						villageDist
					)} studs`
					else ""
			)
	)
end

local function onHeartbeat()
	local now = os.clock()
	if now < checkAt then
		return
	end
	checkAt = now + CFG.CheckSeconds
	check()
end

function ChimneySmokeController.Init() end

function ChimneySmokeController.Start()
	SnowLifeController.SetDiag("SmokeFeature", Features.ChimneySmoke)
	SnowLifeController.RegisterCommand("SmokeDump", smokeDump)
	if not Features.ChimneySmoke then
		return
	end
	level = SnowLifeController.GetLevel()
	SnowLifeController.Changed:Connect(function()
		level = SnowLifeController.GetLevel()
		lastRate = -1 -- débit à réécrire
		checkAt = 0
	end)
	SnowLifeController.RegisterDump("smoke", function()
		local list: { string } = {}
		for attachment, source in sources do
			if source.on then
				table.insert(list, attachment:GetFullName())
			end
		end
		table.sort(list)
		return {
			level = level,
			sources = sourceCount,
			eligible = eligibleCount,
			active = active,
			rate = lastRate,
			evening = lastEvening,
			on = table.concat(list, " | "),
		}
	end)
	RunService.Heartbeat:Connect(onHeartbeat)
	local map = Workspace:WaitForChild(World.MapName, 60)
	local valleys = if map then map:WaitForChild(World.ValleysFolderName, 30) else nil
	if valleys == nil then
		warn("[SnowLife] MET_Map.Valleys introuvable : fumée des cheminées inactive")
		return
	end
	for _, valley in valleys:GetChildren() do
		watchValley(valley)
	end
	valleys.ChildAdded:Connect(watchValley)
end

return ChimneySmokeController
