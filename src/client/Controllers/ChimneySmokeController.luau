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

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local CFG = SnowLife.Smoke
local EMITTER_NAME = "MET_ChimneySmoke"
local GREYBOX_ATTACHMENT = "MET_ChimneyTop"

type Source = {
	attachment: Attachment,
	emitter: ParticleEmitter?,
	on: boolean,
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

local function add(attachment: Attachment)
	if sources[attachment] ~= nil or hasForeignEffect(attachment) then
		return
	end
	sources[attachment] = { attachment = attachment, emitter = nil, on = false }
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
		add(top)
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

local function watchStation(station: Instance)
	local function consider(child: Instance)
		if child.Name == CFG.AfterChaletFolder then
			watchAfterChalet(child)
		elseif child:IsA("Model") and string.sub(child.Name, 1, #CFG.BuildingPrefix) == CFG.BuildingPrefix then
			scanBuilding(child)
			-- Modèle arrivé en morceaux (streaming non atomique) : nouvelle lecture quand `Markers` ou `Chimney` arrive.
			child.ChildAdded:Connect(function(part)
				if part.Name == CFG.MarkersHost or part.Name == CFG.GreyboxChimney then
					task.defer(scanBuilding, child)
				end
			end)
		end
	end
	for _, child in station:GetChildren() do
		consider(child)
	end
	station.ChildAdded:Connect(function(child)
		task.defer(consider, child)
	end)
end

local function watchValley(valley: Instance)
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
	if eye and slots > 0 then
		local candidates: { { item: Attachment, dist: number } } = {}
		for attachment in sources do
			table.insert(candidates, { item = attachment, dist = (attachment.WorldPosition - eye).Magnitude })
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
		`{active}/{sourceCount} cheminées (soir {math.floor(lastEvening * 100 + 0.5)} %)`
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
	print(
		`[SnowLife] SmokeDump : drapeau {Features.ChimneySmoke} ; niveau {level} ; {active}/{sourceCount} cheminées`
			.. ` allumées (au plus {SnowLifeRules.SmokeSlots(level)}, à moins de {CFG.OnStuds} studs de la caméra) ;`
			.. ` débit {math.floor(lastRate * 100 + 0.5) / 100}/s ; soir {math.floor(lastEvening * 100 + 0.5)} %`
	)
	if nearest then
		local source = sources[nearest]
		local why = if source and source.on
			then "allumée"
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
			"[SnowLife] aucune cheminée suivie (bâtiments Building_* sans repère ni pièce « cheminée », ou pas chargés)"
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
