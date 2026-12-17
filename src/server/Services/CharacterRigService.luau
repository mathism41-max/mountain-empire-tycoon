--!strict
-- CharacterRigService : construit au démarrage les gabarits de personnages Roblox R15 (DEC-115) à partir de Config/CharacterRigs.Appearances (HumanoidDescription : couleurs du corps, proportions, pièces de corps gratuites ; tenues de foule simples, DEC-117 : Shirt/Pants classiques, une coiffure et au plus une écharpe, rigides : repli sans la coiffure, puis sans accessoire) et les range dans ReplicatedStorage.<TemplateFolder>, répliqués une seule fois ; chaque client en fait ses copies locales (client/Characters/R15Rig). Propriétaire : lead-luau-developer.
--
-- - Players:CreateHumanoidModelFromDescriptionAsync (rig R15 ; repli : l'ancienne méthode, dépréciée), sous pcall,
--   2 essais par apparence. Un gabarit raté est sauté (le client utilise les autres ; aucun : ancien système).
-- - Nettoyage du gabarit : scripts retirés (Animate, Health), visage par défaut du moteur posé s'il manque, pièces
--   sans collision, sans requête, sans contact, sans ombre ; Humanoid gardé dans le GABARIT seulement (le client le
--   remplace par un AnimationController + Animator, conseil de la doc Roblox pour des PNJ déplacés par le code).
-- - Le dossier existe dès Init (vide) ; attribut Count = gabarits prêts, posé à la fin (le client attend Count > 0).
-- - Personnages nommés des cinématiques (Config/CharacterRigs.Named, 2026-12-10) : gabarits Named_<clé> dans le même
--   dossier, construits avant la foule (l'ouverture les demande tôt), jamais comptés dans Count.
-- - Play du 2026-12-10 (têtes blanches en bloc, sans visage) : couleurs posées pièce par pièce et tête habillée (peau,
--   visage par défaut, forme de tête) par Utilities/R15Paint, une fois par gabarit (le client refait la même chose sur
--   sa copie, Characters/R15Rig).
-- - Test PS5 du 2026-12-10 (« des écharpes qui volent en l'air ») : accessoires soudés au corps dans chaque gabarit
--   (Utilities/RigAccessories.Secure : soudure gardée, refaite sur le repère commun, ou accessoire retiré), bilan en Studio.
-- - Steve jeune et âgé (DEC-112, identifiants EmileYoung / EmileOld) : gabarits nommés comme Marcel (DEC-115).
-- - Règle du créateur (DEC-115, rappelée le 2026-12-10 : « Steve, comme tous les PNJ, devront être des personnages
--   Roblox ») : PNJ du monde en gabarits nommés (Léa, Lina, inspecteur, moniteur, enfant, pisteur, personnel). Ordre :
--   CharacterRigs.NamedFirst (cinématiques), puis la foule, puis les autres nommés. `scale` (enfants) : Model:ScaleTo
--   une fois sur le gabarit. Signal NamedReady(clé) à chaque gabarit nommé prêt.
-- - Figurants du SERVEUR (Léa au guichet, personnel de l'arbre v2) : NewFigure(clé) = copie du gabarit SANS Humanoid
--   ni Animator, racine seule ancrée, membres reliés par leurs Motor6D (une seule assemblée ancrée : aucune physique),
--   pivot aux pieds (ou sous les skis), streaming atomique, tag NpcTag + attribut NpcClipAttribute : chaque CLIENT y
--   ajoute son AnimationController local et joue le clip près de la caméra (client/Controllers/NpcRigController ;
--   aucune animation répliquée, aucun coût serveur).
-- Aucune Remote, aucun effet de jeu.
--
-- API publique (serveur) :
--   CharacterRigService.NamedReady : Signal<(string)>       -- gabarit nommé prêt (clé de CharacterRigs.Named)
--   CharacterRigService.HasNamed(key): boolean
--   CharacterRigService.NewFigure(key, options?): Model?     -- figurant fixe (nil : gabarit pas prêt), non parenté
--   CharacterRigService.NewVisitorFigure(serial, options?): Model? -- idem, avec la TENUE d'un visiteur (gabarits
--                                                             R15_1..R15_<Count>, tirés à tour de rôle par `serial`)
--       options = { paint: R15Paint.Look?, onSkis: boolean?, clip: string? }

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared.Config.CharacterRigs)
local R15Paint = require(Shared.Utilities.R15Paint)
local R15Rules = require(Shared.Utilities.R15Rules)
local RigAccessories = require(Shared.Utilities.RigAccessories)
local Signal = require(Shared.Utilities.Signal)

export type FigureOptions = { paint: R15Paint.Look?, onSkis: boolean?, clip: string? }

local CharacterRigService = {}

CharacterRigService.NamedReady = Signal.new() :: Signal.Signal<string>

local folder: Folder? = nil
local IS_STUDIO = RunService:IsStudio()

-- Journal des articles manquants : Studio seulement (le joueur ne voit qu'un visiteur sans cet article).
local function studioWarn(message: string)
	if IS_STUDIO then
		warn(message)
	end
end

local RIGID_FIELD: { [string]: string } =
	{ Hat = "HatAccessory", Face = "FaceAccessory", Neck = "NeckAccessory", Hair = "HairAccessory" }

-- Tenue (DEC-117) : `clothes` = Shirt/Pants classiques, `accessories` = accessoires rigides (jamais « layered ») :
-- coiffure (créateur, 2026-12-17) et écharpe. Chargés UNE fois, à la construction du gabarit, jamais par visiteur.
-- `hair` faux : sans la coiffure (repli quand elle ne se charge pas ; l'écharpe reste).
local function description(
	look: CharacterRigs.Appearance,
	clothes: boolean,
	accessories: boolean,
	hair: boolean?
): HumanoidDescription
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = look.skin
	desc.TorsoColor = look.jacket
	desc.LeftArmColor = look.jacket
	desc.RightArmColor = look.jacket
	desc.LeftLegColor = look.pants
	desc.RightLegColor = look.pants
	desc.HeightScale = math.clamp(look.height, 0.9, 1.05)
	desc.WidthScale = math.clamp(look.width, 0.7, 1)
	desc.DepthScale = math.clamp(look.width, 0.7, 1)
	desc.HeadScale = 1
	desc.BodyTypeScale = math.clamp(look.bodyType, 0, 1)
	desc.ProportionScale = math.clamp(look.proportion, 0, 1)
	desc.Head = look.head
	desc.Torso = look.torso
	desc.LeftArm = look.leftArm
	desc.RightArm = look.rightArm
	desc.LeftLeg = look.leftLeg
	desc.RightLeg = look.rightLeg
	if clothes then
		desc.Shirt = look.shirtId
		desc.Pants = look.pantsId
	end
	if accessories then
		-- Accessoires RIGIDES : champs texte de la HumanoidDescription (identifiants séparés par des virgules), un par
		-- type. Correctif du Play du 2026-12-10 : SetAccessories(liste, false) ignore les rigides (second paramètre
		-- includeRigidAccessories, et une entrée rigide ne doit pas avoir d'Order : HumanoidDescription.yaml).
		local byKind: { [string]: { string } } = {}
		for _, item in look.accessories do
			if item.kind ~= "Hair" or hair ~= false then
				local list = byKind[item.kind] or {}
				table.insert(list, tostring(item.id))
				byKind[item.kind] = list
			end
		end
		for kind, ids in byKind do
			local field = RIGID_FIELD[kind]
			if field then
				local ok, err = pcall(function()
					(desc :: any)[field] = table.concat(ids, ",") -- `any` : champ choisi par type (Hat, Face, Neck)
				end)
				if not ok then
					studioWarn(`[CharacterRig] accessoire {kind} refusé : {err}`)
				end
			end
		end
	end
	return desc
end

local function create(desc: HumanoidDescription): Model?
	local ok, model = pcall(function(): Model
		-- `any` : méthode récente (remplace CreateHumanoidModelFromDescription, dépréciée), absente de vieilles
		-- définitions de types.
		return (Players :: any):CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and typeof(model) == "Instance" and model:IsA("Model") then
		return model
	end
	local okOld, old = pcall(function(): Model
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if okOld and typeof(old) == "Instance" and old:IsA("Model") then
		return old
	end
	warn(`[CharacterRig] gabarit R15 impossible : {if ok then "réponse inattendue" else model} / {old}`)
	return nil
end

local function clean(model: Model, faceTexture: string)
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
		end
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") and head:FindFirstChildOfClass("Decal") == nil then
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = faceTexture
		face.Parent = head
	end
end

-- Contrôle a posteriori : un article qui ne s'est pas chargé est simplement absent du gabarit (journal en Studio).
local function checkOutfit(model: Model, look: CharacterRigs.Appearance, index: number | string)
	if look.shirtId ~= 0 and model:FindFirstChildOfClass("Shirt") == nil then
		studioWarn(`[CharacterRig] apparence {index} : Shirt {look.shirtId} absent`)
	end
	if look.pantsId ~= 0 and model:FindFirstChildOfClass("Pants") == nil then
		studioWarn(`[CharacterRig] apparence {index} : Pants {look.pantsId} absent`)
	end
	local worn = 0
	for _, child in model:GetChildren() do
		if child:IsA("Accessory") then
			worn += 1
		end
	end
	if worn < #look.accessories then
		studioWarn(`[CharacterRig] apparence {index} : {#look.accessories - worn} accessoire(s) absent(s)`)
	end
end

-- Studio seulement : chaque identifiant de tenue relu par MarketplaceService:GetProductInfo (créateur, type).
local EXPECTED_TYPE: { [string]: number } = { Shirt = 11, Pants = 12, Hat = 8, Face = 42, Neck = 43, Hair = 41 }

local function auditOutfits()
	local looks: { [string]: CharacterRigs.Appearance } = {}
	for index, look in CharacterRigs.Appearances do
		looks[tostring(index)] = look
	end
	for key, look in CharacterRigs.Named do
		looks[key] = look
	end
	for index, look in looks do
		local items: { { id: number, kind: string } } = {}
		if look.shirtId ~= 0 then
			table.insert(items, { id = look.shirtId, kind = "Shirt" })
		end
		if look.pantsId ~= 0 then
			table.insert(items, { id = look.pantsId, kind = "Pants" })
		end
		for _, item in look.accessories do
			table.insert(items, { id = item.id, kind = item.kind })
		end
		for _, item in items do
			local ok, info = pcall(function(): any
				return MarketplaceService:GetProductInfo(item.id, Enum.InfoType.Asset)
			end)
			if not ok or typeof(info) ~= "table" then
				warn(`[CharacterRig] apparence {index} : {item.kind} {item.id} illisible ({info})`)
			else
				local creator = if typeof(info.Creator) == "table" then info.Creator else {}
				if creator.CreatorTargetId ~= 1 or info.AssetTypeId ~= EXPECTED_TYPE[item.kind] then
					warn(
						`[CharacterRig] apparence {index} : {item.kind} {item.id} « {info.Name} » créateur `
							.. `{creator.Name} type {info.AssetTypeId} (attendu Roblox, type {EXPECTED_TYPE[item.kind]})`
					)
				end
			end
		end
	end
end

-- Un gabarit (2 essais, puis replis DEC-117 : sans les accessoires, puis sans aucune tenue), nettoyé ; nil si Roblox
-- n'a rien rendu.
local function buildOne(look: CharacterRigs.Appearance, label: number | string): Model?
	local model: Model? = nil
	for _ = 1, 2 do
		model = create(description(look, true, true))
		if model then
			break
		end
		task.wait(1)
	end
	local hasHair = false
	for _, item in look.accessories do
		hasHair = hasHair or item.kind == "Hair"
	end
	if model == nil and hasHair then
		-- Coiffure refusée (identifiant, modération) : le personnage est construit sans cheveux, jamais absent.
		warn(`[CharacterRig] apparence {label} : tenue complète impossible, essai sans la coiffure`)
		model = create(description(look, true, true, false))
	end
	if model == nil then
		studioWarn(`[CharacterRig] apparence {label} : essai sans accessoire`)
		model = create(description(look, true, false))
	end
	if model == nil then
		studioWarn(`[CharacterRig] apparence {label} : essai sans tenue`)
		model = create(description(look, false, false))
	end
	if model then
		-- Jamais d'accessoire « layered » (coût PS5 et mobile) : une coiffure à WrapLayer est retirée du gabarit.
		for _, child in model:GetChildren() do
			if child:IsA("Accessory") and child:FindFirstChildWhichIsA("WrapLayer", true) then
				warn(`[CharacterRig] apparence {label} : accessoire « {child.Name} » à WrapLayer retiré`)
				child:Destroy()
			end
		end
		checkOutfit(model, look, label)
		R15Paint.Apply(model, look, CharacterRigs.FaceTexture)
		clean(model, CharacterRigs.FaceTexture)
		-- Test PS5 du 2026-12-10 (écharpes qui volent) : poignées des accessoires soudées au corps dans le GABARIT même
		-- (rendu hors du Workspace) ; le client refait le contrôle sur sa copie (Characters/R15Rig).
		local secured = RigAccessories.Secure(model)
		if IS_STUDIO and (secured.kept + secured.rewelded + secured.dropped) > 0 then
			print(
				`[CharacterRig] apparence {label} : accessoires soudés {secured.kept}, ressoudés {secured.rewelded},`
					.. ` retirés {secured.dropped}`
			)
		end
		-- Enfants de l'école (2026-12-10) : échelle posée UNE fois sur le gabarit (pièces, articulations, accessoires) ;
		-- les copies des clients mesurent leurs hauteurs sur ce gabarit déjà réduit.
		local scale = look.scale
		if scale and math.abs(scale - 1) > 1e-3 then
			local ok, err = pcall(function()
				model:ScaleTo(scale)
			end)
			if not ok then
				studioWarn(`[CharacterRig] apparence {label} : échelle {scale} refusée ({err})`)
			end
		end
	end
	return model
end

local function buildNamed(target: Folder, key: string, look: CharacterRigs.Appearance)
	local model = buildOne(look, key)
	if model then
		model.Name = `Named_{key}`
		model.Parent = target
		CharacterRigService.NamedReady:Fire(key)
	else
		warn(`[CharacterRig] gabarit nommé {key} impossible : le PNJ garde son remplaçant`)
	end
end

local function build()
	local target = folder
	if target == nil then
		return
	end
	-- Personnages nommés des cinématiques (CharacterRigs.NamedFirst) EN PREMIER ; les PNJ du monde après la foule.
	-- Jamais tirés pour un visiteur (Count ne les compte pas).
	local first: { [string]: boolean } = {}
	for _, key in CharacterRigs.NamedFirst do
		first[key] = true
		buildNamed(target, key, CharacterRigs.Named[key])
	end
	local count = 0
	for index, look in CharacterRigs.Appearances do
		local model = buildOne(look, index)
		if model then
			-- Noms SANS trou (R15_1..R15_<Count>) même si une apparence a échoué : le client tire 1..Count.
			count += 1
			model.Name = `R15_{count}`
			model:SetAttribute("Appearance", index)
			model.Parent = target
		end
	end
	target:SetAttribute("Count", count)
	if count == 0 then
		warn("[CharacterRig] aucun gabarit R15 : les clients gardent l'ancien système")
	end
	local rest: { string } = {}
	for key in CharacterRigs.Named do
		if not first[key] then
			table.insert(rest, key)
		end
	end
	table.sort(rest) -- ordre stable d'un serveur à l'autre
	for _, key in rest do
		buildNamed(target, key, CharacterRigs.Named[key])
	end
end

-- ===== Figurants du serveur (Léa, personnel de l'arbre v2) =====

function CharacterRigService.HasNamed(key: string): boolean
	local target = folder
	local template = if target then target:FindFirstChild(`Named_{key}`) else nil
	return template ~= nil and template:IsA("Model")
end

local SKI_COLOR = Color3.fromHex("1B2A4E")

-- Skis soudés aux pieds (hors des Motor6D), sous les semelles ; même forme que les skis des visiteurs (R15Rig).
local function addSkis(model: Model)
	for _, footName in { "LeftFoot", "RightFoot" } do
		local foot = model:FindFirstChild(footName, true)
		if foot and foot:IsA("BasePart") then
			local ski = Instance.new("Part")
			ski.Name = `Ski_{footName}`
			ski.Size = CharacterRigs.SkiSize
			ski.Color = SKI_COLOR
			ski.Material = Enum.Material.SmoothPlastic
			ski.Anchored = false
			ski.Massless = true
			ski.CanCollide = false
			ski.CanQuery = false
			ski.CanTouch = false
			ski.CastShadow = false
			ski.CFrame = foot.CFrame * CFrame.new(0, -(foot.Size.Y / 2 + CharacterRigs.SkiSize.Y / 2), -0.6)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = foot
			weld.Part1 = ski
			weld.Parent = ski
			ski.Parent = model
		end
	end
end

-- Figurant fixe à partir du gabarit nommé `key` (nil s'il n'est pas prêt). Pivot aux pieds (sous les skis si
-- `onSkis`), face = LookVector de la racine (convention des modèles de l'Art : GetPivot / PivotTo seulement).
local function figureFrom(template: Instance?, name: string, options: FigureOptions?): Model?
	if template == nil or not template:IsA("Model") then
		return nil
	end
	local ok, copy = pcall(function(): Instance
		return template:Clone()
	end)
	if not ok or copy == nil or not copy:IsA("Model") then
		return nil
	end
	local model = copy :: Model
	local opts: FigureOptions = options or {}
	local paint = opts.paint
	if paint then
		pcall(R15Paint.Apply, model, paint, CharacterRigs.FaceTexture)
	end
	pcall(RigAccessories.Secure, model) -- soudures déjà gardées dans le gabarit ; contrôle de la copie
	local rootFound = model:FindFirstChild("HumanoidRootPart")
	if rootFound == nil or not rootFound:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	local root = rootFound :: BasePart
	-- Pieds : point le plus bas des pièces (hors racine), mesuré en pose de repos dans le repère de la racine.
	local pivot = root.CFrame
	local low = math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local isRoot = item == root
			item.Anchored = isRoot
			item.Massless = not isRoot
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			if not isRoot then
				local half = item.Size / 2
				local cf = pivot:ToObjectSpace(item.CFrame)
				local extent = math.abs(cf.RightVector.Y) * half.X
					+ math.abs(cf.UpVector.Y) * half.Y
					+ math.abs(cf.LookVector.Y) * half.Z
				low = math.min(low, cf.Position.Y - extent)
			end
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	root.Transparency = 1
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy() -- aucun Humanoid au serveur : le client pose son AnimationController local
	end
	local rootHeight = if low < math.huge then -low else 3
	local lift = 0
	if opts.onSkis then
		addSkis(model)
		lift = CharacterRigs.SkiThickness
	end
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -(rootHeight + lift), 0)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- jamais un corps à moitié chargé
	model:SetAttribute(R15Rules.NpcClipAttribute, opts.clip or "Idle")
	model:AddTag(R15Rules.NpcTag)
	model.Name = name
	return model
end

function CharacterRigService.NewFigure(key: string, options: FigureOptions?): Model?
	local target = folder
	return figureFrom(if target then target:FindFirstChild(`Named_{key}`) else nil, `Npc_{key}`, options)
end

-- Figurant habillé comme un VISITEUR (2026-12-17, clients de la boucle du début : de vrais personnages Roblox aux
-- tenues variées, jamais une silhouette colorée) : gabarits R15_1..R15_<Count> des visiteurs, à tour de rôle selon
-- `serial` (1, 2, 3...). nil : aucun gabarit de visiteur prêt (l'appelant garde son repli).
function CharacterRigService.NewVisitorFigure(serial: number, options: FigureOptions?): Model?
	local target = folder
	local count = if target then target:GetAttribute("Count") else nil
	if target == nil or typeof(count) ~= "number" or count < 1 then
		return nil
	end
	local index = (math.max(1, math.floor(serial)) - 1) % math.floor(count) + 1
	return figureFrom(target:FindFirstChild(`R15_{index}`), `Npc_Visitor_{index}`, options)
end

function CharacterRigService.Init()
	local existing = ReplicatedStorage:FindFirstChild(CharacterRigs.TemplateFolder)
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		local made = Instance.new("Folder")
		made.Name = CharacterRigs.TemplateFolder
		made:SetAttribute("Count", 0)
		made.Parent = ReplicatedStorage
		folder = made
	end
end

function CharacterRigService.Start()
	task.spawn(build)
	if IS_STUDIO then
		task.spawn(auditOutfits)
	end
end

return CharacterRigService
