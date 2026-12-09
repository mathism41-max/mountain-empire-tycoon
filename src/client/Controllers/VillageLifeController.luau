--!strict
-- VillageLifeController : effets vivants du village de montagne (enseignes, fenêtres chaudes, fumée, volets, lampadaires, guirlandes du sapin, voyageurs du train), côté client, affichage seulement. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE.md v1.1 §3.1 (dernière colonne), §6 (train), §9 (repères de l'Art), §10 (budgets).
-- Réglages : Config/Village.Life. AUCUN trafic réseau en plus : tout vient des modèles posés par VillageService
-- (Valley_<i>/Station/Village/Plate_<id>, attributs VillagePlate et VillageAppearAt), des maisons endormies
-- (Valley_<i>/Village/Houses/House_<k>, attribut VillageAwake) et du signal VillageController.TrainArrived.
-- - Achat récent (VillageAppearAt de moins de AppearWindowSeconds) : l'effet se joue dans les ShowSeconds (10 s) :
--   enseigne après la « sortie de neige », volets puis fenêtres chaudes à +1 s, fumée à +2 s, lampadaires allumés un
--   par un (LampStepSeconds) en descendant la rue, guirlande du sapin de bas en haut (Garland.Seconds). Sinon
--   (reconstruction, arrivée en streaming) ou « Mouvements réduits » : tout est allumé d'un coup.
-- - Repères de l'Art (§9 ; fiches docs/reports/import-village-*-2026-12-08.md) : `Sign` (Attachment au centre de la
--   face avant du panneau vierge `*_Sign_*` : planche invisible locale + SurfaceGui, face avant ; texte
--   UI/Strings.Village.Signs[plaque] ; s'il manque sur l'étape, celui d'une autre étape du même bâtiment), `Smoke_*`,
--   `Lights_*`, pièces dont le nom CONTIENT `Garland` (guirlandes), `ShuttersClosed` / `ShuttersOpen` (la finition
--   cache les volets ouverts par Transparency : on les montre en la remettant à 0), `_Drift` (congère des maisons),
--   vitres à attribut `GlowColor` (allumées : Color = GlowColor, Neon), attribut `State` des modèles tenu à jour
--   LOCALEMENT ("Closed" / "Open", "Sleeping" / "Awake"). Sans eux (greybox, VillagePlaceholder) : panneau en haut de
--   la façade (-Z du repère de l'étape), bande lumineuse sur la façade, fumée au-dessus du toit, ampoules en spirale.
-- - Maisons : au réveil, volets ouverts, congère cachée, vitres allumées, 1 lumière (repère `Lights_2`), fumée.
--   Maison de Mamie Jo (Life.GrandmaHouse, lot 3) : une seule fenêtre en lueur dès le début (lumière faible sur
--   `Lights_2`, ou petit carreau chaud en greybox), sans fumée ni volets ; 0 octet, rien côté serveur.
-- - Budgets PAR VALLÉE (§10) : au plus MaxLights PointLight (sans ombre, portée LightRange), répartis par quotas
--   (Life.LightQuota : étapes, lampadaires, maisons, sapin, Mamie Jo), lumières des modèles de l'Art COMPRISES (une
--   seule gardée par étape, les autres éteintes), et MaxEmitters émetteurs (SmokeRate particules/s) ; au-delà, l'effet
--   garde sa lueur (néon) sans lumière ni fumée. Budget rendu à la destruction (purge des effets morts avant tout
--   refus, et chaque seconde). Lumières coupées au-delà de LightsCutStuds de la caméra, fumée au-delà de
--   ParticlesCutStuds (contrôle toutes les secondes).
-- - Nuit (U3, DEC-082, 2026-12-09) : « allumé » ci-dessus est un état LOGIQUE. L'aspect des vitres et des ampoules est
--   posé par LightingController.SetGlow (néon ambre la nuit, chacune à son tour au crépuscule ; lueur discrète sans
--   néon le jour) et chaque PointLight ne s'allume que si LightingController.LightAllowed (nuit à sa graine, pas en
--   mode bas). Les quotas ci-dessous ne changent pas ; aucune lumière en plus.
-- - Revue QA éclairage du 2026-12-09 (docs/reports/perf-eclairage-arbre-lot2-2026-12-09.md) :
--   M2 : lanternes des plaques (UI/PadGuide, MET_PadLight) confiées ici par PadLight (quota Pads pris sur Plates,
--   Utilities/LightQuota) : allumées seulement si LightAllowed (nuit à leur graine, jamais en mode bas : néon seul) et
--   à moins de LightsCutStuds ; au-delà du quota, éteintes (en attente d'une place). Somme des quotas = 24 par vallée.
--   M1 / m1 / m2 : tables FORTES (plus de clés faibles sur des Instances). Une étape ou une maison sortie du monde
--   (streaming : reparentée à nil, la même Instance revient) est « désinstallée » au contrôle suivant (pièces locales
--   « Life_ » détruites, connexions coupées, entrée effacée) : son retour la réinstalle toujours, sans doublon, dans
--   l'état logique du moment (maison endormie comprise). Les vitres gardent leur aspect d'origine (NightGlow le garde
--   jusqu'à leur destruction et les remet éteintes hors du monde).
-- - Voyageurs : à l'arrêt du train (front montant ; jamais avant la 1re étape de la gare : VillageRules.TravellersAtStop),
--   si la caméra est à moins de Travellers.CutStuds de la gare, min(Max, Base + étapes de la gare) silhouettes (2
--   pièces, ni collision ni requête) descendent sur le quai (repères `Alight_*` de l'Art), sortent par l'escalier ou
--   la rampe la plus proche (`Exit_*`) ou, en greybox, par la façade, rejoignent la Grand-Rue et la montent jusqu'à la
--   porte, puis disparaissent ; jamais plus de Max par vallée à la fois.
-- - Cinématiques du village (lot 3, CINEMATIQUES_VILLAGE §5) : PlayMilestone("Open") à VillageOpened ; "Complete" au
--   25e achat quel qu'il soit (payload.plate : dernier bâtiment, après sa « sortie de neige ») ->
--   CinematicController.PlayMilestone("VillageOpen" | "VillageComplete") (scène client/Cinematic/VillageScene). Puis
--   bulle facultative de Léa (Strings.Village.LeaOpen / LeaComplete) au-dessus d'elle, au prochain moment calme et au
--   moins LEA_AFTER_SECONDS après la cinématique ; rien si Léa n'est pas là.
-- - Rattrapage de l'ouverture (2026-12-08 : sur le vrai profil du créateur, la cinématique avait échoué au chargement) :
--   après l'arrivée, si le village est ouvert (attribut VillageState, VillageRules.IsOpen) et que « VillageOpen »
--   manque dans CinematicsSeen (CinematicLoading.NeedsCatchUp), PlayMilestone("Open") une fois. Une seule ouverture
--   par session (VillageOpened et rattrapage confondus). L'accusé « déjà vu » (Remote existante CinematicSeen, envoyée
--   par CinematicController) part quand la séquence est jouée ou passée, ou si le réglage coupe les cinématiques ; un
--   échec (village non chargé) ne l'envoie pas : nouvel essai au chargement suivant. Le serveur reste seul juge de
--   l'ouverture (bit du village) ; l'accusé n'a aucun effet de jeu.
-- - Contenu V1 (lot V1-2) : les étapes de Station/V1 (V1Service, mêmes attributs) reçoivent les mêmes effets
--   (enseigne Strings.Village.Signs[plaque], lumières `Lights_*`, fumée Life.Smoke, guirlande), dans le même budget.
-- - N'envoie rien d'autre au serveur et ne décide rien ; les pièces créées ici sont locales (préfixe « Life_ »).
--
-- API publique (client) :
--   VillageLifeController.PlayMilestone(kind: "Open" | "Complete", plateId?)  -- cinématique du village, puis Léa
--   VillageLifeController.GetDebug(): { [string]: any }               -- budgets utilisés, voyageurs (MET_Debug)
--   VillageLifeController.PadLight(light, lit): boolean               -- M2 : lanterne d'une plaque (UI/PadGuide) ;
--                                                                        renvoie l'état Enabled à poser maintenant

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local DayLighting = require(Shared:WaitForChild("Config"):WaitForChild("DayLighting"))
local CinematicLoading = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicLoading"))
local CinematicRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicRules"))
local LightQuota = require(Shared:WaitForChild("Utilities"):WaitForChild("LightQuota"))
local ValleyTemplate = require(Shared:WaitForChild("Config"):WaitForChild("ValleyTemplate"))
local V1Look = require(Shared:WaitForChild("Config"):WaitForChild("V1Look"))
local Village = require(Shared:WaitForChild("Config"):WaitForChild("Village"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local VillageScene = require(script.Parent.Parent:WaitForChild("Cinematic"):WaitForChild("VillageScene"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local LightingController = require(script.Parent:WaitForChild("LightingController"))
local VillageController = require(script.Parent:WaitForChild("VillageController"))

local VATTR = ClientContract.VillageAttributes
local PATTR = ClientContract.PlayerAttributes
local VALLEY_ATTR = ClientContract.ValleyAttributes
local LIFE = Village.Life
local GARLAND = LIFE.Garland
local TRAVEL = LIFE.Travellers
local S = World.StudsPerMeter
local LAMP_COUNT = #ValleyTemplate.Village.Lamps
local PREFIX = "Life_" -- pièces locales créées ici (ignorées dans les mesures)
local FOLDER_NAME = "MET_VillageLife"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local OFF_COLOR = Color3.fromRGB(60, 55, 50) -- ampoule éteinte (avant l'allumage)
local SKIN = Color3.fromRGB(225, 190, 160)
local GRANDMA_DIM = 0.45 -- lumière de la fenêtre de Mamie Jo (× LightBrightness) tant que sa maison dort
local LEA_NAME = "StaffFigure_Tickets" -- Léa au guichet (CounterService, seulement si elle est embauchée)
local LEA_AFTER_SECONDS = 20 -- bulle au moins 20 s après la cinématique (CINEMATIQUES_VILLAGE §1.3, §2.3)
local LEA_WAIT_MAX = 180 -- facultative : abandonnée sans moment calme en 3 min
local LEA_SHOW_SECONDS = 5
local COMPLETE_DELAY = Village.AppearSeconds + 2.5 -- M5 : après la « sortie de neige », l'enseigne, les volets et la fumée (+2,2 s)

local player = Players.LocalPlayer

export type Milestone = "Open" | "Complete"

type LightKind = "Plates" | "Pads" | "Lamps" | "Houses" | "Tree" | "Grandma"
type Budget = { lights: { [string]: number }, emitters: number }
-- kind : genre de la lumière (nil : émetteur) ; adopted : lumière d'un modèle de l'Art (jamais détruite ici) ;
-- group : position du bâtiment ou du lampadaire (graine d'allumage commune, LightingController, U3 DEC-082).
type Effect = {
	inst: Light | ParticleEmitter,
	budget: Budget,
	kind: LightKind?,
	on: boolean,
	adopted: boolean,
	group: Vector3?,
}
type Walker = {
	model: Model,
	points: { Vector3 }, -- monde
	marks: { number }, -- distance cumulée à chaque point
	total: number,
	startedAt: number, -- os.clock()
	segment: number,
}

local VillageLifeController = {}

local budgets: { [Instance]: Budget } = {}
local effects: { Effect } = {}
local walkers: { [number]: { Walker } } = {}
-- m2 (revue QA) : étapes et maisons installées, références FORTES ; effacées par purgeInstalled quand le modèle quitte
-- le monde (destruction ou streaming), pour que son retour réinstalle toujours (jamais selon le ramasse-miettes).
-- `outside` : pièces locales posées hors du modèle (enseigne sur l'étape sœur) ; `glass` : vitres de glassSaved.
type Installed = { outside: { Instance }, glass: { BasePart }, connections: { RBXScriptConnection } }
local done: { [Instance]: Installed } = {}
local watched: { [Instance]: boolean } = {}
local paths: { [string]: { Vector3 } } = {} -- chemin des voyageurs (repère de la vallée), par vallée et gare
local folder: Folder? = nil
local eye: Vector3? = nil
local calm = false -- « Mouvements réduits » (relu chaque seconde)
local lastMilestone: Milestone? = nil
local leaPending: Milestone? = nil
local openRequested = false -- ouverture du village déjà demandée dans cette session (événement ou rattrapage)
type GlassState = { color: Color3, material: Enum.Material }
-- m1 (revue QA) : référence FORTE, purgée avec l'étape ou la maison (purgeInstalled) : jamais de recapture au hasard du
-- ramasse-miettes (l'aspect d'origine reste de toute façon celui gardé par NightGlow jusqu'à la destruction).
local glassSaved: { [BasePart]: GlassState } = {}
-- M2 : lanternes des plaques confiées par UI/PadGuide (une entrée par PointLight) et celles qui attendent une place.
local padEffects: { [Light]: Effect } = {}
-- Valeur : os.clock() de la mise en attente (quota plein, ou lanterne sortie du monde : streaming). Une lanterne hors du
-- monde depuis plus de PAD_AWAY_SECONDS est oubliée (détruite, ou revenue éteinte : néon seul jusqu'au prochain état).
local padWaiting: { [Light]: number } = {}
local PAD_AWAY_SECONDS = 600

-- ===== Outils =====

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function valleyModel(index: number): Instance?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
end

local function budgetOf(valley: Instance): Budget
	local budget = budgets[valley]
	if budget == nil then
		budget = { lights = {}, emitters = 0 }
		budgets[valley] = budget
	end
	return budget
end

local function isMine(instance: Instance): boolean
	return string.sub(instance.Name, 1, #PREFIX) == PREFIX
end

local function startsWith(name: string, prefix: string): boolean
	return string.sub(name, 1, #prefix) == prefix
end

-- Repères de l'Art dont le nom commence par `prefix` (pièces locales exclues).
local function anchors(model: Instance, prefix: string): { Instance }
	local list = {}
	for _, descendant in model:GetDescendants() do
		if startsWith(descendant.Name, prefix) and not isMine(descendant) then
			table.insert(list, descendant)
		end
	end
	return list
end

-- Pièces de l'Art dont le nom CONTIENT `token` (ex. « MET_Village_Lodge_ShuttersClosed_WoodDark ») ; locales exclues.
local function named(model: Instance, token: string): { Instance }
	local list = {}
	for _, descendant in model:GetDescendants() do
		if string.find(descendant.Name, token, 1, true) and not isMine(descendant) then
			table.insert(list, descendant)
		end
	end
	return list
end

local function worldPosition(instance: Instance): Vector3?
	if instance:IsA("BasePart") then
		return instance.Position
	elseif instance:IsA("Attachment") then
		return instance.WorldPosition
	end
	return nil
end

-- Boîte englobante (min, max) des pièces de `model` dans le repère `pivot` (pièces locales exclues).
local function localBounds(model: Instance, pivot: CFrame): (Vector3?, Vector3?)
	local low: Vector3? = nil
	local high: Vector3? = nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			local cf = pivot:ToObjectSpace(part.CFrame)
			local h = part.Size / 2
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local extent = Vector3.new(
				math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z,
				math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z,
				math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z
			)
			local a, b = cf.Position - extent, cf.Position + extent
			low = if low then low:Min(a) else a
			high = if high then high:Max(b) else b
		end
	end
	return low, high
end

local function largestPart(model: Instance): BasePart?
	local best: BasePart? = nil
	local volume = -1
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			local v = part.Size.X * part.Size.Y * part.Size.Z
			if v > volume then
				best, volume = part, v
			end
		end
	end
	return best
end

local function localPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	neon: boolean,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = PREFIX .. name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Attachment local posé au point monde `at`, sur la plus grande pièce du modèle (support des lumières et fumées).
local function attachAt(model: Instance, at: Vector3, name: string): Attachment?
	local part = largestPart(model)
	if part == nil then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = PREFIX .. name
	attachment.Parent = part
	attachment.WorldCFrame = CFrame.new(at)
	return attachment
end

-- Support d'un effet : le repère lui-même (BasePart ou Attachment), sinon nil.
local function holder(anchor: Instance): Instance?
	return if anchor:IsA("BasePart") or anchor:IsA("Attachment") then anchor else nil
end

-- ===== Lumières et fumées (budgets §10, coupure à distance) =====

local function apply(effect: Effect)
	local parent = effect.inst.Parent
	local at = if parent then worldPosition(parent) else nil
	local cut = if effect.kind then LIFE.LightsCutStuds else LIFE.ParticlesCutStuds
	local near = false
	if eye and at then
		near = (eye - at).Magnitude <= cut
	end
	-- U3 (DEC-082) : une lumière ne s'allume que la nuit, à son tour (graine), et pas en mode bas ; fumée inchangée.
	local night = true
	if effect.kind and at then
		night = LightingController.LightAllowed(at, effect.group)
	end
	effect.inst.Enabled = effect.on and near and night
end

-- Retire un effet de la liste et rend son budget (sans rien détruire).
local function release(k: number)
	local effect = effects[k]
	local kind = effect.kind
	if kind then
		LightQuota.Release(effect.budget.lights, kind)
		if kind == "Pads" then
			-- M2 : lanterne d'une plaque rendue (sortie du monde, plaque éteinte) : éteinte ; si elle voulait sa lumière,
			-- elle attend son retour (streaming) ou une place (retryPads). Jamais allumée hors du quota.
			local inst = effect.inst :: Light
			if padEffects[inst] == effect then
				padEffects[inst] = nil
			end
			inst.Enabled = false
			if effect.on then
				padWaiting[inst] = os.clock()
			end
		end
	else
		effect.budget.emitters = math.max(0, effect.budget.emitters - 1)
	end
	table.remove(effects, k)
end

-- A2 (revue QA) : effets détruits ou sortis du monde (reconstruction après « Déplacer », streaming) : budget rendu.
local function purgeDead()
	for k = #effects, 1, -1 do
		if not effects[k].inst:IsDescendantOf(Workspace) then
			release(k)
		end
	end
end

-- Détruit un effet créé ici et rend son budget tout de suite.
local function removeEffect(effect: Effect)
	local k = table.find(effects, effect)
	if k then
		release(k)
	end
	if not effect.adopted then
		effect.inst:Destroy()
	end
end

-- Prend une place du quota de ce genre (Utilities/LightQuota) ; purge des effets morts avant tout refus.
local function takeLight(budget: Budget, kind: LightKind): boolean
	local quotas = (LIFE.LightQuota :: any) :: LightQuota.Quotas -- table gelée à champs nommés -> table par genre
	if LightQuota.Take(budget.lights, quotas, kind) then
		return true
	end
	purgeDead()
	return LightQuota.Take(budget.lights, quotas, kind)
end

-- Lumières déjà présentes dans un modèle de l'Art (hors pièces locales).
local function artLights(model: Instance): { Light }
	local list: { Light } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") and not isMine(descendant) then
			table.insert(list, descendant)
		end
	end
	return list
end

-- M2 (revue QA) : la 1re lumière du modèle de l'Art est comptée dans le quota (et coupée à distance), les autres
-- sont éteintes. Renvoie l'effet adopté (nil si aucune ou quota plein).
-- U3 (DEC-082) : position du modèle qui porte `instance` (graine d'allumage commune à ses vitres et à sa lumière).
local function groupOf(instance: Instance): Vector3?
	local model = instance:FindFirstAncestorWhichIsA("Model")
	return if model then model:GetPivot().Position else nil
end

local function adoptArtLights(model: Instance, valley: Instance, on: boolean, kind: LightKind): (Effect?, number)
	local own = artLights(model)
	local adopted: Effect? = nil
	for k, light in own do
		if k == 1 then
			local budget = budgetOf(valley)
			if takeLight(budget, kind) then
				local effect: Effect =
					{ inst = light, budget = budget, kind = kind, on = on, adopted = true, group = groupOf(light) }
				table.insert(effects, effect)
				apply(effect)
				adopted = effect
			end
		end
		if adopted == nil or k > 1 then
			light.Enabled = false
		end
	end
	return adopted, #own
end

local function addLight(valley: Instance, parent: Instance, on: boolean, kind: LightKind): Effect?
	local budget = budgetOf(valley)
	if not takeLight(budget, kind) then
		return nil
	end
	local light = Instance.new("PointLight")
	light.Name = PREFIX .. "Light"
	light.Color = LIFE.WarmColor
	light.Range = LIFE.LightRange
	light.Brightness = LIFE.LightBrightness
	light.Shadows = false
	light.Enabled = false
	light.Parent = parent
	local effect: Effect =
		{ inst = light, budget = budget, kind = kind, on = on, adopted = false, group = groupOf(parent) }
	table.insert(effects, effect)
	apply(effect)
	return effect
end

local function addSmoke(valley: Instance, parent: Instance, on: boolean): Effect?
	local budget = budgetOf(valley)
	if budget.emitters >= LIFE.MaxEmitters then
		purgeDead()
		if budget.emitters >= LIFE.MaxEmitters then
			return nil
		end
	end
	budget.emitters += 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = PREFIX .. "Smoke"
	emitter.Texture = SMOKE_TEXTURE
	emitter.Rate = LIFE.SmokeRate
	emitter.Lifetime = NumberRange.new(4, 6)
	emitter.Speed = NumberRange.new(2, 3)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Acceleration = Vector3.new(0.6, 0.2, 0)
	emitter.RotSpeed = NumberRange.new(-10, 10)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Color = ColorSequence.new(Color3.fromRGB(225, 225, 228))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	emitter.Parent = parent
	local effect: Effect = { inst = emitter, budget = budget, kind = nil, on = on, adopted = false }
	table.insert(effects, effect)
	apply(effect)
	return effect
end

local function setOn(effect: Effect?, on: boolean)
	if effect then
		effect.on = on
		apply(effect)
	end
end

-- Contrôle d'une seconde : effets détruits retirés (budget rendu), coupure à distance, voyageurs loin masqués.
local function cullTick()
	local camera = Workspace.CurrentCamera
	eye = if camera then camera.CFrame.Position else nil
	calm = reducedMotion()
	purgeDead()
	for _, effect in effects do
		apply(effect)
	end
end

-- ===== Volets (repères ShuttersClosed / ShuttersOpen de l'Art) =====

-- Montrer : modificateur local à 0 et, pour les volets ouverts cachés par la finition (Transparency = 1), Transparency
-- remise à 0 (`reveal`) ; cacher : modificateur local à 1. Rien n'est changé côté serveur.
local function showPart(part: BasePart, visible: boolean, reveal: boolean)
	if visible and reveal and part.Transparency >= 1 then
		part.Transparency = 0
	end
	part.LocalTransparencyModifier = if visible then 0 else 1
end

local function showBranch(root: Instance, visible: boolean, reveal: boolean)
	if root:IsA("BasePart") then
		showPart(root, visible, reveal)
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			showPart(descendant, visible, reveal)
		end
	end
end

local function setShutters(model: Instance, open: boolean)
	for _, closed in named(model, "ShuttersClosed") do
		showBranch(closed, not open, false)
	end
	for _, opened in named(model, "ShuttersOpen") do
		showBranch(opened, open, true)
	end
end

-- Congère devant la porte d'une maison endormie (pièces « *_Drift* »).
local function setDrift(model: Instance, visible: boolean)
	for _, drift in named(model, "_Drift") do
		showBranch(drift, visible, false)
	end
end

local function glowOf(part: BasePart): Color3?
	local value = part:GetAttribute("GlowColor")
	if typeof(value) == "Color3" then
		return value
	elseif typeof(value) == "string" then
		local ok, color = pcall(Color3.fromHex, value)
		return if ok then color else nil
	end
	return nil
end

-- Vitres de l'Art (attribut GlowColor) : allumées = Color GlowColor + Neon ; éteintes = couleur et matière d'origine.
-- U3 (DEC-082) : l'aspect est posé par LightingController (néon la nuit, à son tour ; le jour, lueur discrète).
local function setGlass(model: Instance, on: boolean, record: Installed)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			-- Play du 2026-12-09 : des vitres `*_Glass` n'ont pas d'attribut GlowColor -> lueur ambre par défaut.
			local glow = glowOf(part)
				or (if string.sub(part.Name, -6) == "_Glass" then DayLighting.Glow.WarmColor else nil)
			if glow then
				local saved = glassSaved[part]
				if saved == nil then
					saved = { color = part.Color, material = part.Material }
					glassSaved[part] = saved
					table.insert(record.glass, part) -- m1 : purgé avec l'étape ou la maison
				end
				LightingController.SetGlow(part, on, {
					onColor = glow,
					offColor = saved.color,
					offMaterial = saved.material,
					dayMix = DayLighting.Glow.WindowDayMix,
					group = groupOf(part),
				})
			end
		end
	end
end

-- Attribut `State` des modèles de l'Art (sur le modèle et ses sous-modèles qui le portent), LOCAL seulement.
local function setState(model: Instance, state: string)
	if model:GetAttribute("State") ~= nil then
		model:SetAttribute("State", state)
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Model") and descendant:GetAttribute("State") ~= nil then
			descendant:SetAttribute("State", state)
		end
	end
end

-- ===== Enseigne (§3.1 : SurfaceGui sur le repère `Sign`, sinon panneau greybox en haut de la façade) =====

local function signGui(part: BasePart, text: string): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = PREFIX .. "SignGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.MaxDistance = LIFE.ParticlesCutStuds
	gui.Adornee = part
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = LIFE.SignTextColor
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.Parent = label
	label.Parent = gui
	gui.Parent = part
	return gui
end

local function signAnchor(model: Instance): Instance?
	for _, anchor in anchors(model, "Sign") do
		if anchor.Name == "Sign" and (anchor:IsA("BasePart") or anchor:IsA("Attachment")) then
			return anchor
		end
	end
	return nil
end

-- Repère `Sign` de l'étape, sinon celui d'une autre étape posée du même bâtiment (ex. gare : panneau de l'étape 1,
-- texte posé avec l'étape 2).
local function findSign(model: Model, id: string): (Instance?, Instance?)
	local own = signAnchor(model)
	if own then
		return own, model
	end
	local index = VillageRules.IndexOf(id)
	local spec = if index then VillageRules.Plate(index) else nil
	local parent = model.Parent
	if spec == nil or parent == nil then
		return nil, nil
	end
	for _, sibling in parent:GetChildren() do
		local other = sibling:GetAttribute(VATTR.Plate)
		local k = if typeof(other) == "string" then VillageRules.IndexOf(other) else nil
		local otherSpec = if k then VillageRules.Plate(k) else nil
		if sibling ~= model and otherSpec and otherSpec.building == spec.building then
			local anchor = signAnchor(sibling)
			if anchor then
				return anchor, sibling
			end
		end
	end
	return nil, nil
end

-- Taille du panneau vierge de l'Art (pièce « *_Sign_* ») ; repli : 6 × 1,5 studs (fiches de l'Art).
local function signPanelSize(model: Instance): Vector2
	for _, part in named(model, "_Sign_") do
		if part:IsA("BasePart") then
			return Vector2.new(math.max(part.Size.X, part.Size.Z), part.Size.Y)
		end
	end
	return Vector2.new(6, 1.5)
end

-- `record.outside` : pièces posées sur une étape sœur (détruites avec CETTE étape, purgeInstalled : pas de doublon au
-- retour de streaming).
local function setupSign(model: Model, id: string, text: string, record: Installed)
	local anchor, host = findSign(model, id)
	if anchor and host then
		if anchor:IsA("BasePart") then
			local gui = signGui(anchor, text)
			if host ~= model then
				table.insert(record.outside, gui)
			end
		elseif anchor:IsA("Attachment") then
			-- Planche invisible locale collée à la face avant (LookVector du repère = -Z = face Front).
			local size = signPanelSize(host)
			local board = localPart(
				"SignBoard",
				Vector3.new(size.X, size.Y, 0.1),
				anchor.WorldCFrame * CFrame.new(0, 0, -0.06),
				LIFE.SignBackColor,
				false,
				host
			)
			board.Transparency = 1
			signGui(board, text)
			if host ~= model then
				table.insert(record.outside, board)
			end
		end
		return
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return
	end
	local size = LIFE.SignSize
	local height = high.Y - low.Y
	local cx = (low.X + high.X) / 2
	local y = if height < 6 then low.Y + 4 else low.Y + height * 0.72
	local z = low.Z - 0.2
	local board = localPart(
		"Sign",
		Vector3.new(math.min(size.X, high.X - low.X), size.Y, 0.3),
		pivot * CFrame.new(cx, y, z),
		LIFE.SignBackColor,
		false,
		model
	)
	if height < 6 then
		-- Terrain plat (patinoire) : panneau sur un poteau.
		localPart(
			"SignPost",
			Vector3.new(0.5, y - low.Y, 0.5),
			pivot * CFrame.new(cx, (low.Y + y) / 2, z + 0.4),
			LIFE.SignBackColor,
			false,
			model
		)
	end
	signGui(board, text)
end

-- ===== Fenêtres chaudes et fumée =====

local function setupWarm(model: Model, valley: Instance)
	-- M2 : une seule lumière par étape (1er repère `Lights_*` ; les autres restent en néon).
	local lights = anchors(model, "Lights_")
	table.sort(lights, function(a: Instance, b: Instance): boolean
		return a.Name < b.Name
	end)
	if #lights > 0 then
		for _, anchor in lights do
			local parent = holder(anchor)
			if parent then
				addLight(valley, parent, true, "Plates")
				break
			end
		end
		return
	end
	-- Repli : façade (-Z) de la plus grande pièce ; bande lumineuse en greybox seulement.
	local pivot = model:GetPivot()
	local best: Instance? = nil
	local bestLow: Vector3?, bestHigh: Vector3?, volume = nil, nil, -1
	for _, child in model:GetChildren() do
		if child:IsA("Model") and not isMine(child) then
			local low, high = localBounds(child, pivot)
			if low and high then
				local d = high - low
				if d.X * d.Y * d.Z > volume then
					best, bestLow, bestHigh, volume = child, low, high, d.X * d.Y * d.Z
				end
			end
		end
	end
	if best == nil or bestLow == nil or bestHigh == nil then
		return
	end
	local height = bestHigh.Y - bestLow.Y
	local at = pivot * CFrame.new((bestLow.X + bestHigh.X) / 2, bestLow.Y + height * 0.35, bestLow.Z - 0.15)
	if model:GetAttribute(VATTR.Placeholder) == true and height >= 4 then
		local strip = localPart(
			"Windows",
			Vector3.new((bestHigh.X - bestLow.X) * 0.6, math.min(3, height * 0.2), 0.2),
			at,
			LIFE.WarmColor,
			true,
			model
		)
		addLight(valley, strip, true, "Plates")
		return
	end
	local attachment = attachAt(model, (at * CFrame.new(0, 0, -1.5)).Position, "Warm")
	if attachment then
		addLight(valley, attachment, true, "Plates")
	end
end

local function setupSmoke(model: Instance, valley: Instance): { Effect }
	local list: { Effect } = {}
	local marks = anchors(model, "Smoke_")
	for _, anchor in marks do
		local parent = holder(anchor)
		local effect = if parent then addSmoke(valley, parent, true) else nil
		if effect then
			table.insert(list, effect)
		end
	end
	if #marks > 0 then
		return list
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return list
	end
	-- Repli : au-dessus du toit, vers l'arrière (une cheminée en greybox).
	local top = pivot
		* Vector3.new(
			(low.X + high.X) / 2 + (high.X - low.X) * 0.2,
			high.Y + 0.5,
			(low.Z + high.Z) / 2 + (high.Z - low.Z) * 0.2
		)
	local attachment = attachAt(model, top, "Smoke")
	local effect = if attachment then addSmoke(valley, attachment, true) else nil
	if effect then
		table.insert(list, effect)
	end
	return list
end

-- ===== Lampadaires (allumés un par un en descendant la rue) =====

type Bulb = { part: BasePart, color: Color3, material: Enum.Material }
type Lamp = { k: number, bulbs: { Bulb }, light: Effect? }

local function lampIndex(name: string): number?
	local digits = string.match(name, "^Lamp(%d+)$")
	return if digits then tonumber(digits) else nil
end

local function bulbsOf(lamp: Instance): { Bulb }
	local list: { Bulb } = {}
	for _, part in lamp:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			if part.Material == Enum.Material.Neon or startsWith(part.Name, "Lights_") then
				table.insert(list, { part = part, color = part.Color, material = part.Material })
			end
		end
	end
	return list
end

-- U3 (DEC-082) : ampoules pilotées par LightingController (néon la nuit, à leur tour ; le jour, couleur sans néon).
local function setBulbs(bulbs: { Bulb }, on: boolean)
	for _, bulb in bulbs do
		if bulb.part.Parent then
			LightingController.SetGlow(bulb.part, on, {
				onColor = bulb.color,
				onMaterial = Enum.Material.Neon,
				offColor = OFF_COLOR,
				offMaterial = Enum.Material.SmoothPlastic,
				dayMix = DayLighting.Glow.BulbDayMix,
				group = groupOf(bulb.part),
			})
		end
	end
end

local function setupLamps(model: Model, valley: Instance, fresh: boolean, delay: number)
	local lamps: { Lamp } = {}
	for _, child in model:GetChildren() do
		local k = lampIndex(child.Name)
		if k then
			for _, own in artLights(child) do
				own.Enabled = false -- M2 : lumières de lampadaire au quota Lamps seulement (les nôtres)
			end
			local bulbs = bulbsOf(child)
			-- U3 : déjà allumé (pas d'effet d'achat) -> confié aussi à LightingController (néon la nuit seulement).
			setBulbs(bulbs, not fresh)
			local light: Effect? = nil
			if k % LIFE.LampLightEvery == 0 then
				local lightAnchor = anchors(child, "Lights_")[1]
				local parent = if lightAnchor then holder(lightAnchor) elseif bulbs[1] then bulbs[1].part else nil
				if parent then
					light = addLight(valley, parent, not fresh, "Lamps")
				end
			end
			table.insert(lamps, { k = k, bulbs = bulbs, light = light })
		end
	end
	if not fresh then
		return
	end
	table.sort(lamps, function(a: Lamp, b: Lamp): boolean
		return a.k < b.k
	end)
	for _, lamp in lamps do
		task.delay(delay + (lamp.k - 1) * LIFE.LampStepSeconds, function()
			setBulbs(lamp.bulbs, true)
			setOn(lamp.light, true)
		end)
	end
end

-- ===== Grand sapin (guirlande de bas en haut, étoile) =====

local function setupTree(model: Model, valley: Instance, fresh: boolean, delay: number)
	local garland: { BasePart } = {}
	for _, anchor in named(model, "Garland") do
		if anchor:IsA("BasePart") then
			table.insert(garland, anchor)
		end
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return
	end
	local star: BasePart? = nil
	if #garland == 0 then
		-- Repli : ampoules en spirale (autour de la boîte en greybox, sur un cône pour un modèle de l'Art).
		local placeholder = model:GetAttribute(VATTR.Placeholder) == true
		local half = math.min(high.X - low.X, high.Z - low.Z) / 2
		local cx, cz = (low.X + high.X) / 2, (low.Z + high.Z) / 2
		local bottom = low.Y + (high.Y - low.Y) * 0.2
		local span = high.Y - bottom
		for b = 1, GARLAND.Bulbs do
			local t = (b - 0.5) / GARLAND.Bulbs
			local radius = if placeholder then half * math.sqrt(2) + 0.4 else half * (1 - t * 0.85) + 0.3
			local angle = t * GARLAND.Turns * 2 * math.pi
			local at = pivot
				* CFrame.new(cx + math.cos(angle) * radius, bottom + t * span, cz + math.sin(angle) * radius)
			local color = GARLAND.Colors[(b - 1) % #GARLAND.Colors + 1]
			local bulb = localPart(`Bulb{b}`, Vector3.one * GARLAND.BulbSize, at, color, true, model)
			bulb.Shape = Enum.PartType.Ball
			table.insert(garland, bulb)
		end
		local top =
			localPart("Star", Vector3.one * 1.8, pivot * CFrame.new(cx, high.Y + 1, cz), GARLAND.StarColor, true, model)
		top.Shape = Enum.PartType.Ball
		star = top
	end
	local glowParent: BasePart? = star or garland[#garland] or largestPart(model)
	for _, own in artLights(model) do
		own.Enabled = false -- M2 : une seule lumière pour le sapin (la nôtre)
	end
	local glow = if glowParent then addLight(valley, glowParent, not fresh, "Tree") else nil
	if not fresh then
		return
	end
	table.sort(garland, function(a: BasePart, b: BasePart): boolean
		return a.Position.Y < b.Position.Y
	end)
	for _, bulb in garland do
		bulb.LocalTransparencyModifier = 1
	end
	if star then
		star.LocalTransparencyModifier = 1
	end
	local step = GARLAND.Seconds / math.max(1, #garland)
	for k, bulb in garland do
		task.delay(delay + (k - 1) * step, function()
			bulb.LocalTransparencyModifier = 0
		end)
	end
	task.delay(delay + GARLAND.Seconds, function()
		if star then
			star.LocalTransparencyModifier = 0
		end
		setOn(glow, true)
	end)
end

-- ===== Étapes du joueur =====

local function newInstalled(model: Instance): Installed
	local record: Installed = { outside = {}, glass = {}, connections = {} }
	done[model] = record
	return record
end

local function setupPlate(model: Model, valley: Instance)
	if done[model] then
		return
	end
	local record = newInstalled(model)
	local id = model:GetAttribute(VATTR.Plate)
	if typeof(id) ~= "string" then
		return
	end
	local appearAt = model:GetAttribute(VATTR.AppearAt)
	local age = if typeof(appearAt) == "number" and appearAt > 0
		then Workspace:GetServerTimeNow() - appearAt
		else math.huge
	local fresh = age >= 0 and age <= Village.AppearWindowSeconds and not reducedMotion()
	-- Effet joué après la « sortie de neige » (le modèle est à sa place) ; sinon tout de suite.
	local base = if fresh then Village.AppearSeconds + 0.2 else 0.1
	local function later(seconds: number, callback: () -> ())
		task.delay(base + (if fresh then seconds else 0), function()
			-- m2 : rien si l'étape a été désinstallée entre-temps (sortie du monde ; son retour la réinstalle).
			if model.Parent and done[model] == record then
				callback()
			end
		end)
	end
	if id == "StreetLights" then
		setupLamps(model, valley, fresh, base)
		return
	end
	if id == "XmasTree" then
		if fresh then
			for _, anchor in named(model, "Garland") do
				if anchor:IsA("BasePart") then
					anchor.LocalTransparencyModifier = 1 -- éteinte jusqu'à l'allumage
				end
			end
		end
		later(0, function()
			setupTree(model, valley, fresh, 0)
		end)
		return
	end
	-- Guirlande d'une façade (boutique : « *_Garland_Light ») : éteinte à l'achat, allumée avec les fenêtres.
	local garland: { Bulb } = {}
	for _, part in named(model, "Garland") do
		if part:IsA("BasePart") then
			table.insert(garland, { part = part, color = part.Color, material = part.Material })
		end
	end
	-- M2 : lumière du modèle de l'Art comptée (une par étape) ; sans elle, la nôtre (setupWarm).
	local artLight, artCount = adoptArtLights(model, valley, not fresh, "Plates")
	if fresh then
		setShutters(model, false)
		setBulbs(garland, false)
		setState(model, "Closed")
	end
	local sign = (Strings.Village.Signs :: any)[id]
	if typeof(sign) == "string" then
		later(0, function()
			setupSign(model, id, sign, record)
		end)
	end
	later(1, function()
		setShutters(model, true)
		setGlass(model, true, record)
		setBulbs(garland, true)
		setState(model, "Open")
		setOn(artLight, true)
		if LIFE.Warm[id] and artCount == 0 then
			setupWarm(model, valley)
		end
	end)
	if LIFE.Smoke[id] then
		later(2, function()
			setupSmoke(model, valley)
		end)
	end
end

-- ===== Maisons endormies (volets, fumée quand elles se réveillent) =====

local function watchHouse(model: Model, valley: Instance)
	if done[model] then
		return
	end
	local record = newInstalled(model)
	local digits = string.match(model.Name, "^House_(%d+)$")
	local grandma = digits ~= nil and tonumber(digits) == LIFE.GrandmaHouse
	local placeholder = model:GetAttribute(VATTR.Placeholder) == true
	local smoke: { Effect } = {}
	local light: Effect? = nil
	local pane: Part? = nil
	if grandma and placeholder then
		-- Greybox : petit carreau chaud sur la bande des fenêtres (Config/Village.HouseWindows), à gauche.
		local w = Village.HouseWindows
		pane = localPart(
			"GrandmaWindow",
			Vector3.new(3, math.min(2.6, w.size.Y), 0.2),
			model:GetPivot() * CFrame.new(w.center.X - w.size.X * 0.3, w.center.Y, w.center.Z - w.size.Z / 2 - 0.12),
			LIFE.WarmColor,
			true,
			model
		)
	end
	local function update()
		if done[model] ~= record then
			return -- m2 : maison désinstallée (sortie du monde) ; son retour la réinstalle
		end
		local awake = model:GetAttribute(VATTR.Awake) == true
		setShutters(model, awake)
		setDrift(model, not awake)
		setGlass(model, awake, record)
		setState(model, if awake then "Awake" else "Sleeping")
		if awake and #smoke == 0 then
			smoke = setupSmoke(model, valley)
		elseif not awake and #smoke > 0 then
			for _, effect in smoke do
				removeEffect(effect) -- budget rendu tout de suite
			end
			smoke = {}
		end
		-- 1 lumière au plus par maison (repère `Lights_2`, devant la fenêtre du rez ; greybox : bande des fenêtres) :
		-- au réveil, ou faible dès le début chez Mamie Jo.
		local want = awake or grandma
		if want and light == nil then
			local mark = anchors(model, "Lights_2")[1]
			local parent = if mark then holder(mark) else pane or model:FindFirstChild("Windows", true)
			light = if parent then addLight(valley, parent, true, if grandma then "Grandma" else "Houses") else nil
		elseif not want and light then
			removeEffect(light)
			light = nil
		end
		local inst = if light then light.inst else nil
		if inst and inst:IsA("PointLight") then
			inst.Brightness = LIFE.LightBrightness * (if awake then 1 else GRANDMA_DIM)
		end
		if pane then
			pane.LocalTransparencyModifier = if awake then 1 else 0
		end
	end
	table.insert(record.connections, model:GetAttributeChangedSignal(VATTR.Awake):Connect(update))
	task.defer(update)
end

-- m2 / M1 (revue QA éclairage) : étape ou maison sortie du monde (destruction, ou streaming : reparentée à nil, la même
-- Instance revient) : connexions coupées, pièces locales « Life_ » détruites (les effets ont déjà rendu leur budget,
-- purgeDead), lumières de l'Art éteintes, vitres oubliées de glassSaved, entrée effacée. Le retour réinstalle tout.
local function uninstall(model: Instance, record: Installed)
	done[model] = nil
	for _, connection in record.connections do
		connection:Disconnect()
	end
	for _, part in record.glass do
		glassSaved[part] = nil
	end
	for _, piece in record.outside do
		piece:Destroy()
	end
	for _, descendant in model:GetDescendants() do
		if isMine(descendant) then
			descendant:Destroy()
		elseif descendant:IsA("Light") then
			descendant.Enabled = false -- lumière de l'Art adoptée : reprise (ou non) à la réinstallation
		end
	end
	table.clear(record.connections)
	table.clear(record.glass)
	table.clear(record.outside)
end

local function purgeInstalled()
	for model, record in done do
		if not model:IsDescendantOf(Workspace) then
			uninstall(model, record)
		end
	end
end

local function consider(instance: Instance, valley: Instance)
	if not instance:IsA("Model") then
		return
	end
	local parent = instance.Parent
	if parent == nil then
		return
	end
	if
		(parent.Name == Village.FolderName or parent.Name == V1Look.FolderName) and startsWith(instance.Name, "Plate_")
	then
		-- V1-2 : étapes de la V1 (Station/V1, V1Service) : enseigne, lumières, fumée comme une étape du village.
		setupPlate(instance, valley)
	elseif parent.Name == "Houses" and parent.Parent and parent.Parent.Name == Village.FolderName then
		watchHouse(instance, valley)
	end
end

-- Étapes et maisons sous Valley_<i> (DescendantAdded de la vallée seulement, jamais tout Workspace).
local function watchValley(valley: Instance)
	if watched[valley] then
		return
	end
	watched[valley] = true
	valley.DescendantAdded:Connect(function(instance: Instance)
		consider(instance, valley)
	end)
	for _, instance in valley:GetDescendants() do
		consider(instance, valley)
	end
end

-- ===== Voyageurs du train (§6) =====

local function groundY(origin: CFrame, x: number, z: number, fallback: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local from = origin:PointToWorldSpace(Vector3.new(x, fallback + 200, z))
	local hit = Workspace:Raycast(from, origin:VectorToWorldSpace(Vector3.new(0, -400, 0)), params)
	return if hit then origin:PointToObjectSpace(hit.Position).Y else fallback
end

-- Chemin de la rue (repère de la vallée) depuis (fromX, DoorMeters) : Grand-Rue -> porte ; hauteurs mesurées une fois.
local function streetPath(index: number, origin: CFrame, fromX: number, railY: number): { Vector3 }
	local key = `{index}:{math.round(fromX)}`
	local cached = paths[key]
	if cached then
		return cached
	end
	-- Étapes (studs) : devant la gare -> Grand-Rue -> contournement de la fontaine (est) -> porte.
	local doorZ, gateZ = TRAVEL.DoorMeters * S, TRAVEL.GateMeters * S
	local plazaZ = ValleyTemplate.Village.PlazaCenter.Y * S
	local detour, span = TRAVEL.PlazaDetourMeters * S, TRAVEL.PlazaDetourSpanMeters * S
	local waypoints = {
		Vector2.new(fromX, doorZ),
		Vector2.new(0, doorZ),
		Vector2.new(0, plazaZ - span),
		Vector2.new(detour, plazaZ - span / 2),
		Vector2.new(detour, plazaZ + span / 2),
		Vector2.new(0, plazaZ + span),
		Vector2.new(0, gateZ),
	}
	local points: { Vector3 } = {}
	local last = railY
	local function add(p: Vector2)
		last = groundY(origin, p.X, p.Y, last)
		table.insert(points, Vector3.new(p.X, last, p.Y))
	end
	add(waypoints[1])
	for w = 2, #waypoints do
		local a, b = waypoints[w - 1], waypoints[w]
		local steps = math.max(1, math.ceil((b - a).Magnitude / TRAVEL.SampleStuds))
		for k = 1, steps do
			add(a:Lerp(b, k / steps))
		end
	end
	paths[key] = points
	return points
end

-- Repères de l'Art de la 1re étape de la gare (repère de la vallée) : points de descente `Alight_*` (triés par nom)
-- et sorties `Exit_*` ; nil, nil sans modèle de l'Art (greybox : sortie par la façade).
local function stationMarks(index: number, origin: CFrame): ({ Vector3 }?, { Vector3 }?)
	local valley = valleyModel(index)
	local station = if valley then valley:FindFirstChild(World.StationName) else nil
	local plates = if station then station:FindFirstChild(Village.FolderName) else nil
	local model = if plates then plates:FindFirstChild("Plate_Station1") else nil
	if model == nil then
		return nil, nil
	end
	local function collect(prefix: string): { Vector3 }
		local found = anchors(model, prefix)
		table.sort(found, function(a: Instance, b: Instance): boolean
			return a.Name < b.Name
		end)
		local list: { Vector3 } = {}
		for _, anchor in found do
			local at = worldPosition(anchor)
			if at then
				table.insert(list, origin:PointToObjectSpace(at))
			end
		end
		return list
	end
	local alights, exits = collect("Alight_"), collect("Exit_")
	if #alights == 0 or #exits == 0 then
		return nil, nil
	end
	return alights, exits
end

local function nearest(list: { Vector3 }, to: Vector3): Vector3
	local best, distance = list[1], math.huge
	for _, at in list do
		local d = (at - to).Magnitude
		if d < distance then
			best, distance = at, d
		end
	end
	return best
end

local function buildWalker(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = PREFIX .. "Traveller"
	local body = localPart("Body", Vector3.new(1.8, 3.2, 1.1), CFrame.new(0, 1.6, 0), color, false, model)
	body.CastShadow = true
	local head = localPart("Head", Vector3.one * 1.3, CFrame.new(0, 3.85, 0), SKIN, false, model)
	head.Shape = Enum.PartType.Ball
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	return model
end

local function onTrainArrived(index: number, origin: CFrame, stationX: number, railY: number, vg: number)
	local camera = Workspace.CurrentCamera
	local door = origin:PointToWorldSpace(Vector3.new(stationX, railY, TRAVEL.DoorMeters * S))
	if camera == nil or (camera.CFrame.Position - door).Magnitude > TRAVEL.CutStuds then
		return
	end
	local list = walkers[index] or {}
	walkers[index] = list
	-- C8 : aucun voyageur sans la 1re étape de la gare (TravellersAtStop = 0), même si un arrêt était signalé.
	local count = math.min(TRAVEL.Max - #list, VillageRules.TravellersAtStop(vg, TRAVEL.Base, TRAVEL.Max))
	if count <= 0 then
		return
	end
	local alights, exits = stationMarks(index, origin)
	local lanes = { -2.5, 2.5, -1, 1 }
	local existing = #list
	for k = 1, count do
		local lane = lanes[(existing + k - 1) % #lanes + 1]
		local offset = Vector3.new(lane, 0, lane * 0.5)
		-- Quai de l'Art : descente au repère, sortie la plus proche, puis la rue (décalée en file) ; sinon la façade.
		local route: { Vector3 } = {}
		local fromX = stationX
		if alights and exits then
			local alight = alights[(existing + k - 1) % #alights + 1]
			local exit = nearest(exits, alight)
			table.insert(route, alight)
			table.insert(route, exit)
			fromX = exit.X
		end
		for _, at in streetPath(index, origin, fromX, railY) do
			table.insert(route, at + offset)
		end
		local points: { Vector3 } = {}
		local marks: { number } = {}
		local total = 0
		for p, at in route do
			local world = origin:PointToWorldSpace(at)
			if p > 1 then
				total += (world - points[p - 1]).Magnitude
			end
			points[p] = world
			marks[p] = total
		end
		local color = TRAVEL.Colors[(k - 1) % #TRAVEL.Colors + 1]
		table.insert(list, {
			model = buildWalker(color),
			points = points,
			marks = marks,
			total = total,
			startedAt = os.clock() + (k - 1) * TRAVEL.SpawnGapSeconds,
			segment = 1,
		})
	end
end

local function stepWalkers(now: number, calm: boolean)
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.CFrame.Position else nil
	for _, list in walkers do
		for k = #list, 1, -1 do
			local walker = list[k]
			local d = (now - walker.startedAt) * TRAVEL.SpeedStuds
			if d >= walker.total then
				walker.model:Destroy()
				table.remove(list, k)
			elseif d < 0 then
				walker.model.Parent = nil
			else
				local s = walker.segment
				while s < #walker.points - 1 and walker.marks[s + 1] < d do
					s += 1
				end
				walker.segment = s
				local a, b = walker.points[s], walker.points[s + 1]
				local span = walker.marks[s + 1] - walker.marks[s]
				local alpha = if span > 0 then (d - walker.marks[s]) / span else 1
				local at = a:Lerp(b, alpha)
				local bob = if calm then 0 else math.abs(math.sin(now * 8)) * 0.15
				local ahead = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local frame = if ahead.Magnitude > 0.01 then CFrame.lookAt(at, at + ahead) else CFrame.new(at)
				walker.model:PivotTo(frame + Vector3.new(0, bob, 0))
				local near = view ~= nil and (view - at).Magnitude <= TRAVEL.CutStuds
				walker.model.Parent = if near then folder else nil
			end
		end
	end
end

-- ===== Cinématiques du village et bulle de Léa =====

local function myValley(): Instance?
	for index = 1, World.ValleyCount do
		local valley = valleyModel(index)
		if valley and valley:GetAttribute(VALLEY_ATTR.OwnerUserId) == player.UserId then
			return valley
		end
	end
	return nil
end

-- Moment calme : aucune cinématique, aucune fenêtre (gel), pas de menu ni de mode construction.
local function quiet(): boolean
	return not CinematicController.IsPlaying()
		and not BuildController.IsPaused()
		and not BuildController.IsMenuOpen()
		and not BuildController.IsBuilding()
end

-- Bulle au-dessus de Léa (5 s, ce joueur seul) ; rien si elle n'est pas au guichet (pas embauchée).
local function showLea(kind: Milestone)
	local valley = myValley()
	local station = if valley then valley:FindFirstChild(World.StationName) else nil
	local found = if station then station:FindFirstChild(LEA_NAME) else nil
	if found == nil or not found:IsA("Model") then
		return
	end
	local lea = found :: Model
	local body = largestPart(lea)
	if body == nil then
		return
	end
	local text = if kind == "Open" then Strings.Village.LeaOpen else Strings.Village.LeaComplete
	local box, size = lea:GetBoundingBox()
	local gui = Instance.new("BillboardGui")
	gui.Name = PREFIX .. "LeaBubble"
	gui.Adornee = body
	gui.Size = UDim2.fromOffset(300, 64)
	gui.StudsOffsetWorldSpace = Vector3.new(0, box.Position.Y + size.Y / 2 - body.Position.Y + 2, 0)
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(250, 248, 242)
	label.BackgroundTransparency = 0.05
	label.TextColor3 = Color3.fromRGB(40, 36, 32)
	label.Font = Enum.Font.GothamMedium
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = label
	label.Parent = gui
	gui.Parent = folder
	task.delay(LEA_SHOW_SECONDS, function()
		gui:Destroy()
	end)
end

-- Au prochain moment calme, au moins LEA_AFTER_SECONDS après la cinématique (jouée, passée ou désactivée).
local function requestLea(kind: Milestone)
	leaPending = kind
	local doneAt = os.clock()
	task.spawn(function()
		local deadline = doneAt + LEA_WAIT_MAX
		while os.clock() < deadline and leaPending == kind do
			local since = math.min(CinematicController.SecondsSinceLastEnded(), os.clock() - doneAt)
			if since >= LEA_AFTER_SECONDS and quiet() then
				leaPending = nil
				local ok, err = pcall(showLea, kind)
				if not ok then
					warn(`[VillageLife] Bulle de Léa : {err}`)
				end
				return
			end
			task.wait(1)
		end
		if leaPending == kind then
			leaPending = nil
		end
	end)
end

-- "Open" (VillageOpened) ; "Complete" (25e achat, `plateId` = plaque achetée) : cinématique du village
-- (CinematicController.PlayMilestone : version choisie selon le réglage, sans caméra si le village n'est pas chargé),
-- puis bulle de Léa.
function VillageLifeController.PlayMilestone(kind: Milestone, plateId: string?)
	if kind == "Open" then
		if openRequested then
			return
		end
		openRequested = true
	end
	lastMilestone = kind
	task.spawn(function()
		if kind == "Complete" then
			task.wait(COMPLETE_DELAY)
			VillageScene.SetLast(plateId)
		end
		CinematicController.PlayMilestone(if kind == "Open" then "VillageOpen" else "VillageComplete", function()
			requestLea(kind)
		end, { markSeen = kind == "Open" })
	end)
end

-- Rattrapage : village ouvert mais ouverture jamais vue (accusé « VillageOpen » absent) -> une fois, après l'arrivée.
local function catchUpOpening()
	if not CinematicController.IsArrivalDone() then
		CinematicController.ArrivalDone:Wait()
	end
	local vg = player:GetAttribute(PATTR.VillageState)
	local open = typeof(vg) == "number" and VillageRules.IsOpen(vg)
	local seen = CinematicRules.DecodeSeen(player:GetAttribute(PATTR.CinematicsSeen))
	if CinematicLoading.NeedsCatchUp(open, seen, "VillageOpen") then
		VillageLifeController.PlayMilestone("Open")
	end
end

-- ===== Lanternes des plaques (M2, revue QA éclairage du 2026-12-09) =====

-- Vallée (Valley_<i> sous le dossier des vallées) qui porte `instance`, nil hors des vallées.
local function valleyOf(instance: Instance): Instance?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	if container == nil then
		return nil
	end
	local node: Instance? = instance.Parent
	while node and node.Parent ~= container do
		node = node.Parent
	end
	return node
end

-- Confie la lanterne à son quota (Pads) ; nil : quota plein (elle reste en attente). Plaques du joueur sous
-- Valley_<i>/Station ; une lanterne hors des vallées partage un quota Pads commun (clé Workspace), jamais sans quota.
local function adoptPad(light: Light): Effect?
	if not light:IsDescendantOf(Workspace) then
		return nil
	end
	local budget = budgetOf(valleyOf(light) or Workspace)
	if not takeLight(budget, "Pads") then
		return nil
	end
	local effect: Effect =
		{ inst = light, budget = budget, kind = "Pads", on = true, adopted = true, group = groupOf(light) }
	table.insert(effects, effect)
	padWaiting[light] = nil
	padEffects[light] = effect
	apply(effect)
	return effect
end

-- Lanternes en attente (quota plein, ou sorties du monde) : adoptées dès qu'une place se libère ou à leur retour
-- (contrôle d'une seconde) ; oubliées après PAD_AWAY_SECONDS hors du monde.
local function retryPads()
	local now = os.clock()
	for light, since in padWaiting do
		if not light:IsDescendantOf(Workspace) then
			if now - since > PAD_AWAY_SECONDS then
				padWaiting[light] = nil
			end
		elseif adoptPad(light) == nil then
			light.Enabled = false -- quota encore plein dans cette vallée
		end
	end
end

-- UI/PadGuide : lanterne `light` (MET_PadLight) d'une plaque, `lit` = la plaque veut sa lumière (disponible,
-- maintien). La lumière n'est jamais allumée hors du quota Pads de sa vallée, hors de la nuit à sa graine, en mode
-- bas ou au-delà de LightsCutStuds ; elle est ensuite tenue à jour ici chaque seconde. Renvoie l'état Enabled à poser
-- tout de suite (false hors quota : le néon de la lanterne reste, sans lumière).
function VillageLifeController.PadLight(light: Light, lit: boolean): boolean
	local effect = padEffects[light]
	if not lit then
		-- Plaque éteinte (verrouillée, trop chère) : sa place est rendue tout de suite aux autres lanternes.
		if effect then
			effect.on = false -- release ne la remet pas en attente
			removeEffect(effect) -- adoptée : rien n'est détruit, budget rendu (release efface padEffects)
		end
		padWaiting[light] = nil
		light.Enabled = false
		return false
	end
	if effect == nil then
		effect = adoptPad(light)
		if effect == nil then
			padWaiting[light] = os.clock()
			light.Enabled = false
			return false
		end
	end
	local adopted = effect :: Effect
	adopted.on = true
	apply(adopted)
	return adopted.inst.Enabled
end

-- ===== Debug =====

function VillageLifeController.GetDebug(): { [string]: any }
	local lights, emitters, travellers = 0, 0, 0
	for _, budget in budgets do
		for _, n in budget.lights do
			lights += n
		end
		emitters += budget.emitters
	end
	for _, list in walkers do
		travellers += #list
	end
	local installed, pads, padsWaiting = 0, 0, 0
	for _ in done do
		installed += 1
	end
	for _ in padEffects do
		pads += 1
	end
	for _ in padWaiting do
		padsWaiting += 1
	end
	return {
		installed = installed, -- étapes et maisons installées (m2)
		pads = pads, -- lanternes des plaques dans le quota Pads (M2)
		padsWaiting = padsWaiting,
		lights = lights,
		emitters = emitters,
		travellers = travellers,
		lamps = LAMP_COUNT,
		milestone = lastMilestone,
		leaPending = leaPending,
	}
end

-- ===== Init / Start =====

function VillageLifeController.Init() end

function VillageLifeController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	VillageController.TrainArrived:Connect(function(index: number, origin: CFrame, x: number, y: number, vg: number)
		local ok, err = pcall(onTrainArrived, index, origin, x, y, vg)
		if not ok then
			warn(`[VillageLife] Voyageurs non créés : {err}`)
		end
	end)
	local okEvent, errEvent = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local event = payload :: any
		if event.kind == "VillageOpened" then
			VillageLifeController.PlayMilestone("Open")
		elseif event.kind == "VillagePlate" and event.count == VillageRules.PlateCount then
			-- « Le village renaît » au 25e achat, quel qu'il soit (pas forcément la plaque 25).
			VillageLifeController.PlayMilestone(
				"Complete",
				if typeof(event.plate) == "string" then event.plate else nil
			)
		end
	end)
	if not okEvent then
		warn(`[VillageLife] ProgressEvent non suivi : {errEvent}`)
	end
	task.spawn(function()
		local ok, err = pcall(catchUpOpening)
		if not ok then
			warn(`[VillageLife] rattrapage de l'ouverture : {err}`)
		end
	end)
	-- Vallées (streaming) et coupure à distance : contrôle léger toutes les secondes (vallées toutes les 2 s).
	task.spawn(function()
		local round = 0
		while true do
			if round % 2 == 0 then
				for index = 1, World.ValleyCount do
					local valley = valleyModel(index)
					if valley then
						watchValley(valley)
					end
				end
			end
			round += 1
			cullTick()
			purgeInstalled() -- m2 / M1 : étapes et maisons sorties du monde désinstallées (retour = réinstallation)
			retryPads() -- M2 : lanternes des plaques en attente d'une place
			task.wait(1)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local any = false
		for _, list in walkers do
			if #list > 0 then
				any = true
				break
			end
		end
		if any then
			stepWalkers(os.clock(), calm)
		end
	end)
end

return VillageLifeController
