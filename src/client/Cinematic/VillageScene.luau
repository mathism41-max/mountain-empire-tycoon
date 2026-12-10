--!strict
-- VillageScene : scène des cinématiques du village de montagne (« Le village se réveille » au 1 000e client, « Le village renaît » au 25e achat ; 8 s, courtes 4 s) : sujets, accessoires locaux (pièce, copies du train et des voyageurs, échafaudages), plaques et dernier bâtiment masqués puis rendus. Propriétaire : lead-luau-developer.
--
-- Spec : docs/narrative/CINEMATIQUES_VILLAGE.md §1, §2, §5 (narrative-designer). Séquences : Config/CinematicShots
-- (VillageOpen, VillageOpenShort, VillageComplete, VillageCompleteShort). Déclencheur : Controllers/VillageLifeController
-- (ProgressEvent VillageOpened ; VillagePlate au 25e achat, quel qu'il soit) par CinematicController.PlayMilestone.
-- Tout est LOCAL (vu par ce joueur seul) : le vrai train de la vallée est masqué (VillageController.SetTrainHidden) et
-- remplacé par une copie ; les plaques du village (Open) et le dernier bâtiment (Complete) ne sont que masqués
-- (LocalTransparencyModifier) ou déplacés localement, puis TOUJOURS rendus à la fin (jouée ou passée) ; les vrais
-- clients, Léa et les PNJ ne sont jamais ralentis (seuls les accessoires suivent le ralenti, ShotRules.PropTime).
-- Chargement : si le village n'est pas chargé (StreamingEnabled) après les points demandés, Build lève une erreur ;
-- CinematicController joue alors la version « désactivée » (aucune image vide).
-- Désactivée (§3.1) : ouverture : sifflet lointain + réplique de Marcel sur la ligne du bas au moment calme suivant
-- (3 s) ; village complet : rien de plus que le message d'une ligne (VillageUi).
--
-- API : VillageScene.SetLast(plateId?) (dernière plaque achetée, avant PlayMilestone("VillageComplete")),
-- StreamPoints, Build, Disabled (SequencePlayer.SceneModule).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local R15Rules = require(Utilities:WaitForChild("R15Rules"))
local ShotRules = require(Utilities:WaitForChild("ShotRules"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local Village = require(Config:WaitForChild("Village"))
local VillageMarkers = require(Utilities:WaitForChild("VillageMarkers"))
local VillageRules = require(Utilities:WaitForChild("VillageRules"))

local Props = require(script.Parent:WaitForChild("Props"))
local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))
local VillageController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("VillageController"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local VATTR = ClientContract.VillageAttributes
local LAYOUT = ValleyTemplate.Village
local SCULPT = ValleyTemplate.Sculpt

local OPEN_TRAIN_CARS = 2
local COMPLETE_TRAIN_CARS = 3
local PASS_METERS = -6 -- x de la tête du train copié au beat TrainPass (devant le quai)
local TRAIN_SPEED_METERS = 25 -- m/s (≈ 20 dans le document : relevé pour traverser l'image en 2 s)
local BRAKE_STUDS = 70 -- freinage de la copie (village complet)
local PLATE_GLOW = Color3.fromHex("6EE09A") -- lueur verte des plaques (charte)
local LIGHT_BOOST = 1.8 -- pulsation de la rue (StreetGlow) : luminosité × 1,8 pendant 0,3 s
local WALK_STUDS = 6 -- voyageurs : studs / s

local player = Players.LocalPlayer

local VillageScene = {}

local lastPlate: string? = nil

-- Dernière plaque achetée (le 25e achat n'est pas toujours la plaque 25 : CINEMATIQUES_VILLAGE C7).
function VillageScene.SetLast(plateId: string?)
	lastPlate = plateId
end

-- ===== Outils =====

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zAxis
end

local function vgOf(): number
	local value = player:GetAttribute(PATTR.VillageState)
	return if typeof(value) == "number" then value else 0
end

local function isOpen(ctx: SceneContext): boolean
	return string.sub(ctx.sequence.id, 1, 11) == "VillageOpen"
end

local function valleyIndex(ctx: SceneContext): number?
	local digits = string.match(ctx.world.valley.Name, "(%d+)$")
	return if digits then tonumber(digits) else nil
end

-- Dernière plaque : celle de l'achat, sinon (débogage) la plus haute possédée, sinon la porte.
local function lastSpec(vg: number): VillageRules.PlateSpec
	local index = if lastPlate then VillageRules.IndexOf(lastPlate) else nil
	if index == nil then
		for k = VillageRules.PlateCount, 1, -1 do
			if VillageRules.Has(vg, k) then
				index = k
				break
			end
		end
	end
	return (VillageRules.Plate(index or 1) or VillageRules.Plate(1)) :: VillageRules.PlateSpec
end

local function siteOf(building: string, vg: number): ValleyTemplate.VillageSite
	local spec = LAYOUT.Buildings[building]
	return spec.sites[VillageRules.SiteOf(vg, building)] or spec.sites[1]
end

local function facadeWorld(ctx: SceneContext, rot: number): Vector3
	local f = ValleyTemplate.FacadeOf(rot)
	return flat(ctx.world.origin:VectorToWorldSpace(Vector3.new(f.X, 0, f.Y)))
end

local function stationX(vg: number): number
	return siteOf("Station", vg).x
end

local function plateFolder(ctx: SceneContext): Instance?
	local station = ctx.world.station
	return if station then station:FindFirstChild(Village.FolderName) else nil
end

local function partsOf(root: Instance): { BasePart }
	local list: { BasePart } = {}
	if root:IsA("BasePart") then
		table.insert(list, root)
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(list, descendant)
		end
	end
	return list
end

-- Masque localement ; rendre remet le modificateur d'AVANT (volets fermés cachés par VillageLifeController, etc.).
-- m3 (revue QA éclairage du 2026-12-09) : référence FORTE (une clé faible pouvait disparaître pendant qu'une pièce est
-- masquée : pièce jamais rendue). Purge explicite : rendre vide l'entrée ; au début de chaque scène, les pièces sorties
-- du jeu (détruites, ou hors du monde) sont rendues et oubliées (purgeSaved).
local savedModifier: { [BasePart]: number } = {}
local pendingGuis: { SurfaceGui } = {} -- enseignes coupées par la scène en cours (A3 : rendues si Build échoue)

local function setHidden(parts: { BasePart }, hidden: boolean)
	for _, part in parts do
		if hidden then
			if savedModifier[part] == nil then
				savedModifier[part] = part.LocalTransparencyModifier
			end
			if part.Parent then
				part.LocalTransparencyModifier = 1
			end
		else
			-- A1 (revue QA) : seulement les pièces masquées ici (un 2e appel ne touche plus rien).
			local before = savedModifier[part]
			if before ~= nil then
				savedModifier[part] = nil
				-- m3 : rendue même hors du monde (streaming : la même pièce revient, jamais invisible).
				part.LocalTransparencyModifier = before
			end
		end
	end
end

-- m3 : pièces masquées par une scène précédente et sorties du jeu entre-temps : rendues (sans effet si détruites) et
-- oubliées. Appelée au début de chaque scène (une seule scène à la fois).
local function purgeSaved()
	for part, before in savedModifier do
		if not part:IsDescendantOf(game) then
			savedModifier[part] = nil
			part.LocalTransparencyModifier = before
		end
	end
end

local function railFrame(ctx: SceneContext): (number, number)
	local railY, railZ = VillageController.RailOf(ctx.world.valley)
	return railY or SCULPT.RailHeight * ctx.world.studsPerMeter, railZ
end

-- Repère d'une copie du train : tête à x (studs, repère de la vallée), sens de la marche +X (dir > 0) ou -X.
local function trainFrame(ctx: SceneContext, headX: number, dir: number): CFrame
	local railY, railZ = railFrame(ctx)
	local yaw = if dir > 0 then -math.pi / 2 else math.pi / 2
	-- Copie : bas des roues au haut du rail (VillageController.BuildTrainCopy).
	return ctx.world.origin * CFrame.new(headX, railY + Village.RailSize.Y, railZ) * CFrame.Angles(0, yaw, 0)
end

local function glowPulse(target: Instance, reduced: boolean)
	if reduced then
		return
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "Prop_PlateGlow"
	highlight.Adornee = target
	highlight.FillColor = PLATE_GLOW
	highlight.OutlineColor = PLATE_GLOW
	highlight.FillTransparency = 0.4
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = Props.Folder()
	task.spawn(function()
		local from = os.clock()
		while highlight.Parent and os.clock() - from < 0.5 do
			local u = (os.clock() - from) / 0.5
			highlight.FillTransparency = 0.4 + 0.6 * u
			highlight.OutlineTransparency = u
			task.wait()
		end
		highlight:Destroy()
	end)
end

-- ===== Points à charger =====

function VillageScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local vg = vgOf()
	if isOpen(ctx) then
		local counter = ValleyTemplate.Spots.Counter
		return { ctx.toWorld(counter.x, counter.z), ctx.toWorld(0, -240), ctx.toWorld(0, -350) }
	end
	local site = siteOf(lastSpec(vg).building, vg)
	return { ctx.toWorld(site.x, site.z), ctx.toWorld(0, -215), ctx.toWorld(stationX(vg), -350) }
end

-- ===== « Le village se réveille » =====

type PadGroup = { model: Instance, parts: { BasePart }, at: number, shown: boolean }

local function villagePads(ctx: SceneContext): { PadGroup }
	local list: { PadGroup } = {}
	local station = ctx.world.station
	if station == nil then
		return list
	end
	local beats = ctx.sequence.beats
	for _, child in station:GetChildren() do
		local plateIndex = VillageRules.ParsePadId(child:GetAttribute(PADATTR.PadId))
		local owner = child:GetAttribute(PADATTR.OwnerUserId)
		if plateIndex and (owner == nil or owner == player.UserId) then
			local spec = VillageRules.Plate(plateIndex)
			local id = if spec then spec.id else ""
			local at = if id == "Gate"
				then beats.PlatesGate
				elseif id == "Shop1" then beats.PlatesShop
				else beats.PlatesStation
			table.insert(list, { model = child, parts = partsOf(child), at = at or 0, shown = false })
		end
	end
	return list
end

local function buildOpen(ctx: SceneContext): Scene
	local world = ctx.world
	local beats = ctx.sequence.beats
	local slows = ctx.sequence.slows
	local counter = ValleyTemplate.Spots.Counter
	local counterAt = ctx.toWorld(counter.x, counter.z)
	local counterCF = CFrame.lookAt(counterAt, counterAt + facadeWorld(ctx, counter.rot))
	local index = valleyIndex(ctx)
	local s = world.studsPerMeter

	-- Plaques des 3 achats ouverts : masquées jusqu'à leur temps.
	local pads = villagePads(ctx)
	for _, pad in pads do
		setHidden(pad.parts, true)
	end
	local function showPad(pad: PadGroup)
		if pad.shown then
			return
		end
		pad.shown = true
		if ctx.reduced then
			-- Fondu de 0,3 s, sans contour (§5.3).
			task.spawn(function()
				local from = os.clock()
				while os.clock() - from < 0.3 do
					local value = 1 - (os.clock() - from) / 0.3
					for _, part in pad.parts do
						-- Seulement tant que la pièce est encore masquée ici (la fin de la scène a pu la rendre).
						local before = savedModifier[part]
						if part.Parent and before ~= nil then
							part.LocalTransparencyModifier = math.max(before, value)
						end
					end
					task.wait()
				end
				setHidden(pad.parts, false)
			end)
		else
			setHidden(pad.parts, false)
			glowPulse(pad.model, false)
		end
	end
	local pulsed = false

	-- Pièce d'or du 1 000e client.
	local coin: BasePart? = nil
	if beats.Coin then
		local part = Props.Coin()
		part.Transparency = 1
		coin = part
	end

	-- Copie du train (2 voitures) qui passe sans s'arrêter ; vrai train masqué.
	local train: Model? = nil
	local length = 0
	if beats.TrainFrom and index then
		VillageController.SetTrainHidden(index, true)
		local model, size = VillageController.BuildTrainCopy(OPEN_TRAIN_CARS)
		train, length = model, size
	end
	local portalX = math.max(math.abs(SCULPT.RailFrom.X), math.abs(SCULPT.RailTo.X)) * s + 24
	local passTime = if beats.TrainPass then ShotRules.PropTime(slows, beats.TrainPass) else 0

	local function restore()
		for _, pad in pads do
			pad.shown = true
			setHidden(pad.parts, false)
		end
		if index then
			VillageController.SetTrainHidden(index, false)
		end
	end

	return {
		subjects = { Counter = counterCF },
		update = function(t: number)
			for _, pad in pads do
				if not pad.shown and t >= pad.at then
					showPad(pad)
				end
			end
			if not pulsed and beats.PlatesPulse and t >= beats.PlatesPulse then
				pulsed = true
				for _, pad in pads do
					glowPulse(pad.model, ctx.reduced)
				end
			end
			local part = coin
			if part and beats.Coin and beats.CoinTo then
				if t < beats.Coin or t > beats.CoinTo + 0.1 then
					part.Transparency = 1
				else
					part.Transparency = 0
					local u = ShotRules.PropProgress(slows, t, beats.Coin, beats.CoinTo)
					local spin = ShotRules.PropTime(slows, t) * 8
					local base = counterCF * CFrame.new(0, 4, -1)
					part.CFrame = base * CFrame.new(0, 3 * math.sin(math.pi * u), 0) * CFrame.Angles(0, spin, 0)
				end
			end
			local copy = train
			if copy and beats.TrainFrom then
				local headX = PASS_METERS * s + TRAIN_SPEED_METERS * s * (ShotRules.PropTime(slows, t) - passTime)
				local visible = t >= beats.TrainFrom
					and t < (beats.TrainTo or ctx.sequence.duration)
					and headX - length < portalX
				if visible then
					copy:PivotTo(trainFrame(ctx, headX, 1))
					copy.Parent = Props.Folder()
				else
					copy.Parent = nil
				end
			end
		end,
		finish = function(_skipped: boolean)
			restore()
			if ctx.sequence.id == "VillageOpenShort" then
				-- La réplique de Marcel (absente de la version courte) passe sur la ligne du bas au moment calme suivant.
				SequencePlayer.ShowBanner(ctx.text("OpenMarcel"), 3, false)
			end
		end,
		cleanup = function()
			restore()
			if train then
				train:Destroy()
			end
		end,
	}
end

-- ===== « Le village renaît » =====

-- `body` : vrai personnage Roblox R15 (DEC-115, règle du créateur rappelée le 2026-12-10 ; gabarits des visiteurs,
-- clip Walk, salut Wave pour le 2e) ; nil : mannequin `rig` (repli tant que les gabarits ne sont pas prêts).
type Walker = {
	rig: Props.Rig?,
	body: R15Rig.Rig?,
	start: Vector3,
	turn: Vector3,
	dir: Vector3,
	delay: number,
}

local function buildComplete(ctx: SceneContext): Scene
	local world = ctx.world
	local origin = world.origin
	local beats = ctx.sequence.beats
	local slows = ctx.sequence.slows
	local s = world.studsPerMeter
	local vg = vgOf()
	local spec = lastSpec(vg)
	local site = siteOf(spec.building, vg)
	local facade = facadeWorld(ctx, site.rot)
	local center = ctx.toWorld(site.x, site.z)
	local front = center + facade * (site.size.Y / 2)
	local folder = plateFolder(ctx)
	local index = valleyIndex(ctx)

	-- Hauteur du bâtiment (toutes ses étapes posées) : point regardé à 80 % (26 studs au plus).
	local top = center.Y + 12
	local container: Model? = nil
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and child:GetAttribute(VATTR.Building) == spec.building then
				local ok, cf, size = pcall(function()
					return child:GetBoundingBox()
				end)
				if ok then
					top = math.max(top, cf.Position.Y + size.Y / 2)
				end
				if child.Name == `Plate_{spec.id}` then
					container = child
				end
			end
		end
	end
	if Workspace.StreamingEnabled and container == nil then
		error("village non chargé (dernier bâtiment absent)")
	end
	local lookHeight = math.clamp((top - center.Y) * 0.8, 3, 26)
	local lastTop = center + Vector3.new(0, lookHeight, 0)

	-- Quai de la gare choisie : caméra d'arrivée (0,45 gx ; -354), regard sur la voie devant la gare (gx ; -357).
	local gx = stationX(vg)
	local quayAt = ctx.toWorld(0.45 * gx, -354)
	local quayLook = ctx.toWorld(gx, -357)
	local quayCF = CFrame.lookAt(quayAt, quayAt + flat(quayLook - quayAt))

	-- Dernier élément : masqué jusqu'à LastBuilt, puis descend (« Drop ») ou sort de la neige (« Rise ») au ralenti.
	local target: CFrame? = nil
	local fromCF: CFrame? = nil
	local lastParts: { BasePart } = {}
	local signs: { SurfaceGui } = {}
	if container then
		target = container:GetPivot()
		local ok, size = pcall(function()
			return container:GetExtentsSize()
		end)
		local height = if ok then size.Y else 8
		local offset = if container:GetAttribute(VATTR.Appear) == "Drop" then Village.AppearDropStuds else -height
		fromCF = (target :: CFrame) + Vector3.new(0, offset, 0)
		lastParts = partsOf(container)
		setHidden(lastParts, true)
		for _, descendant in container:GetDescendants() do
			if descendant:IsA("SurfaceGui") then
				descendant.Enabled = false
				table.insert(signs, descendant)
				table.insert(pendingGuis, descendant)
			end
		end
	end
	local lastDone = false
	local puffed = false

	-- Échafaudages (copies locales : les vrais sont retirés à la dernière étape) jusqu'à ScaffoldOff, en stop motion.
	local scaffold: { BasePart } = {}
	local offsets = Village.Scaffolds[spec.building]
	if beats.ScaffoldOff and offsets and #VillageRules.StepsOf(spec.building) > 1 then
		local frame = BuildGeometry.ObjectCFrame(origin, Vector2.new(site.x * s, site.z * s), site.rot, center.Y)
		-- 2026-12-08 : même pose que le serveur (repères Scaffold_* / Pile_* de la 1re étape, sinon Config).
		for k, entry in VillageMarkers.ScaffoldLayout(spec.building) do
			local piece = if entry.kind == "Pile" then Village.Pile else Village.Scaffold
			local asset = BuildingModels.FindAsset(entry.asset)
			local at = frame * entry.cframe
			if asset and asset:IsA("Model") then
				local copy = asset:Clone()
				copy.Parent = Props.Folder()
				copy:PivotTo(at)
				for _, part in partsOf(copy) do
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false
					part.CanTouch = false
					table.insert(scaffold, part)
				end
			else
				for b, boxEntry in piece.boxes do
					local part = Props.Part(
						Props.Folder(),
						`Prop_Scaffold{k}_{b}`,
						boxEntry.size,
						at * CFrame.new(boxEntry.center),
						boxEntry.color or Village.PlaceholderColor
					)
					table.insert(scaffold, part)
				end
			end
		end
	end
	local scaffoldGone = false

	-- Lumières du village (enseignes, fenêtres, lampadaires : VillageLifeController) pour la pulsation de la rue.
	local lights: { { light: PointLight, brightness: number } } = {}
	local roots: { Instance } = {}
	if folder then
		table.insert(roots, folder)
	end
	local decor = world.valley:FindFirstChild(Village.FolderName)
	if decor then
		table.insert(roots, decor)
	end
	for _, root in roots do
		for _, descendant in root:GetDescendants() do
			if descendant:IsA("PointLight") and string.sub(descendant.Name, 1, 5) == "Life_" then
				table.insert(lights, { light = descendant, brightness = descendant.Brightness })
			end
		end
	end
	local glowState = 0 -- 0 avant, 1 pendant, 2 après

	-- Copie du train (3 voitures) qui freine et s'arrête devant la gare ; 3 voyageurs descendent. Vrai train masqué.
	local train: Model? = nil
	local length = 0
	local dir = if gx < 0 then 1 else -1 -- vers la Grand-Rue
	local walkers: { Walker } = {}
	local railY, railZ = railFrame(ctx)
	if beats.TrainFrom and index then
		VillageController.SetTrainHidden(index, true)
		local model, size = VillageController.BuildTrainCopy(COMPLETE_TRAIN_CARS)
		train, length = model, size
		local stopHead = gx * s + dir * length / 2
		local r15Count = if R15Rig.Ready() then R15Rig.Count() else 0
		for k = 1, 3 do
			local body = if r15Count > 0 then R15Rig.New((k * 2 - 1) % r15Count + 1) else nil
			local rig: Props.Rig? = nil
			if body == nil then
				local made = Props.Mannequin("Skier", {
					coat = if k == 2 then Props.Colors.Red else Props.Colors.Navy,
					pants = Props.Colors.Charcoal,
					hat = if k == 3 then Props.Colors.Red else Props.Colors.White,
					skis = true,
				})
				made.model.Parent = nil
				rig = made
			end
			local x = stopHead - dir * (18 + 11 * k)
			table.insert(walkers, {
				rig = rig,
				body = body,
				start = Vector3.new(x, railY, railZ + 8),
				turn = Vector3.new(x, railY, railZ + 15),
				dir = Vector3.new(dir, 0, 0),
				delay = 0.25 * (k - 1),
			})
		end
	end
	local stopHead = gx * s + dir * length / 2
	-- Quai de l'Art (repères Alight_* : dessus du quai) : les voyageurs y marchent au lieu du terrain.
	local quayTop: number? = nil
	local stationPlate = if folder then folder:FindFirstChild("Plate_Station1") else nil
	if stationPlate then
		for _, descendant in stationPlate:GetDescendants() do
			if descendant:IsA("Attachment") and string.sub(descendant.Name, 1, 7) == "Alight_" then
				quayTop = descendant.WorldPosition.Y
				break
			end
		end
	end

	local function placeWalker(walker: Walker, t: number)
		local d = math.max(0, t - (beats.DoorsOpen or 0) - walker.delay) * WALK_STUDS
		local leg = (walker.turn - walker.start).Magnitude
		local localPos: Vector3
		local heading: Vector3
		if d <= leg then
			localPos = walker.start + (walker.turn - walker.start).Unit * d
			heading = Vector3.zAxis
		else
			localPos = walker.turn + walker.dir * (d - leg)
			heading = walker.dir
		end
		local p = origin:PointToWorldSpace(localPos)
		local ground = world.groundAt(p.X, p.Z)
		local y = if ground then ground else p.Y
		if quayTop and math.abs(localPos.X - gx * s) <= 30 then
			y = math.max(y, quayTop)
		end
		local at = Vector3.new(p.X, y, p.Z)
		local forward = flat(origin:VectorToWorldSpace(heading))
		local body = walker.body
		local rig = walker.rig
		if body then
			R15Rig.Place(body, CFrame.lookAt(at, at + forward), false)
			if ctx.reduced then
				R15Rig.Freeze(body)
			else
				R15Rig.Play(body, "Walk", R15Rules.WalkSpeed(WALK_STUDS))
			end
		elseif rig then
			Props.Place(rig, CFrame.lookAt(at, at + forward))
		end
	end

	local function restore()
		if container and target then
			if container.Parent then
				container:PivotTo(target)
			end
			setHidden(lastParts, false)
		end
		for _, gui in signs do
			gui.Enabled = true
		end
		for _, entry in lights do
			entry.light.Brightness = entry.brightness
		end
		if index then
			VillageController.SetTrainHidden(index, false)
		end
	end

	return {
		subjects = {
			Last = CFrame.lookAt(front, front + facade),
			LastTop = CFrame.lookAt(lastTop, lastTop + facade),
			Quay = quayCF,
			QuayLook = CFrame.lookAt(quayLook, quayLook + flat(quayLook - quayAt)),
		},
		update = function(t: number)
			-- Dernière pièce.
			local model = container
			if model and target and fromCF and not lastDone and beats.LastBuilt and beats.LastBuiltTo then
				if t >= beats.LastBuilt then
					setHidden(lastParts, false)
					local u = ShotRules.PropProgress(slows, t, beats.LastBuilt, beats.LastBuiltTo)
					local eased = 1 - (1 - u) * (1 - u)
					if model.Parent then
						model:PivotTo((fromCF :: CFrame):Lerp(target :: CFrame, eased))
					end
					if u >= 1 then
						lastDone = true
					end
				end
			end
			if not puffed and beats.LastBuiltTo and t >= beats.LastBuiltTo then
				puffed = true
				local _, emitter = Props.Powder(CFrame.new(front + Vector3.new(0, 1, 0)))
				emitter:Emit(if ctx.reduced then 10 else 30)
			end
			-- Échafaudages : 4 images (12 i/s) de plus en plus transparentes, puis retirés.
			if #scaffold > 0 and not scaffoldGone and beats.ScaffoldOff and t >= beats.ScaffoldOff then
				local frameIndex = math.floor((t - beats.ScaffoldOff) * 12)
				if frameIndex >= 4 then
					scaffoldGone = true
					for _, part in scaffold do
						part.Parent = nil
					end
				else
					for _, part in scaffold do
						part.Transparency = frameIndex / 4
					end
				end
			end
			if beats.SignOn and t >= beats.SignOn then
				for _, gui in signs do
					gui.Enabled = true
				end
			end
			-- Pulsation de toutes les lumières de la rue (0,3 s).
			local glowAt = beats.StreetGlow
			if glowAt and not ctx.reduced then
				if glowState == 0 and t >= glowAt then
					glowState = 1
					for _, entry in lights do
						entry.light.Brightness = entry.brightness * LIGHT_BOOST
					end
				elseif glowState == 1 and t >= glowAt + 0.3 then
					glowState = 2
					for _, entry in lights do
						entry.light.Brightness = entry.brightness
					end
				end
			end
			-- Train copié : freinage de TrainFrom à TrainStop (au ralenti), puis arrêt ; voyageurs aux portes.
			local copy = train
			if copy and beats.TrainFrom and beats.TrainStop then
				if t >= beats.TrainFrom then
					local u = ShotRules.PropProgress(slows, t, beats.TrainFrom, beats.TrainStop)
					local headX = stopHead - dir * BRAKE_STUDS * (1 - u) * (1 - u)
					copy:PivotTo(trainFrame(ctx, headX, dir))
					copy.Parent = Props.Folder()
				else
					copy.Parent = nil
				end
			end
			for k, walker in walkers do
				if beats.DoorsOpen and t >= beats.DoorsOpen + walker.delay then
					local body = walker.body
					local rig = walker.rig
					local model = if body then body.holder elseif rig then rig.model else nil
					if model and model.Parent == nil then
						model.Parent = Props.Folder()
					end
					placeWalker(walker, t)
					if k == 2 then
						local wave = t >= beats.DoorsOpen + 0.3 and t < beats.DoorsOpen + 1.2
						if body then
							if wave and not ctx.reduced then
								R15Rig.Gesture(body, "Wave") -- salut par-dessus la marche (une fois : piste non bouclée)
							end
						elseif rig then
							Props.PoseArm(rig, "Right", if wave then 150 else 0)
						end
					end
				end
			end
		end,
		finish = function(_skipped: boolean)
			restore()
		end,
		cleanup = function()
			restore()
			if train then
				train:Destroy()
			end
			for _, walker in walkers do
				if walker.body then
					walker.body.holder:Destroy()
				end
			end
		end,
	}
end

-- ===== Scène =====

function VillageScene.Build(ctx: SceneContext): Scene
	-- Chargement (StreamingEnabled) : décor fixe et plaques ou bâtiments du joueur présents, sinon version désactivée.
	if Workspace.StreamingEnabled then
		local decor = ctx.world.valley:FindFirstChild(Village.FolderName)
		if decor == nil or ctx.world.station == nil then
			error("village non chargé (décor ou station absents)")
		end
	end
	-- A3 (revue QA) : une erreur en cours de construction défait ce qui a déjà été masqué (plaques, dernier bâtiment,
	-- enseignes, vrai train) avant d'être relancée ; le contrôleur joue alors la version désactivée.
	purgeSaved()
	table.clear(pendingGuis)
	local ok, result = pcall(if isOpen(ctx) then buildOpen else buildComplete, ctx)
	if ok then
		table.clear(pendingGuis)
		return result
	end
	local parts: { BasePart } = {}
	for part in savedModifier do
		table.insert(parts, part)
	end
	setHidden(parts, false)
	for _, gui in pendingGuis do
		gui.Enabled = true
	end
	table.clear(pendingGuis)
	local index = valleyIndex(ctx)
	if index then
		VillageController.SetTrainHidden(index, false)
	end
	error(result, 0)
end

-- « Désactivées » (§3.1) : ouverture : sifflet de train lointain et réplique de Marcel sur la ligne du bas (3 s, au
-- moment calme suivant : file des messages) ; village complet : le message d'une ligne suffit (VillageUi).
function VillageScene.Disabled(ctx: SceneContext)
	if isOpen(ctx) then
		SequencePlayer.PlayCue("Whistle")
		SequencePlayer.ShowBanner(ctx.text("OpenMarcel"), 3, false)
	end
end

return VillageScene
