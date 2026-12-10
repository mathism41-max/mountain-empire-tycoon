--!strict
-- CharacterRigService : construit au démarrage les gabarits de personnages Roblox R15 (DEC-115) à partir de Config/CharacterRigs.Appearances (HumanoidDescription : couleurs du corps, proportions, pièces de corps gratuites ; tenues de foule simples, DEC-117 : Shirt/Pants classiques et 0 à 1 accessoire rigide, repli sans l'article) et les range dans ReplicatedStorage.<TemplateFolder>, répliqués une seule fois ; chaque client en fait ses copies locales (client/Characters/R15Rig). Propriétaire : lead-luau-developer.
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
-- Aucune Remote, aucun effet de jeu.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared.Config.CharacterRigs)
local R15Paint = require(Shared.Utilities.R15Paint)
local RigAccessories = require(Shared.Utilities.RigAccessories)

local CharacterRigService = {}

local folder: Folder? = nil
local IS_STUDIO = RunService:IsStudio()

-- Journal des articles manquants : Studio seulement (le joueur ne voit qu'un visiteur sans cet article).
local function studioWarn(message: string)
	if IS_STUDIO then
		warn(message)
	end
end

local RIGID_FIELD: { [string]: string } = { Hat = "HatAccessory", Face = "FaceAccessory", Neck = "NeckAccessory" }

-- Tenue (DEC-117) : `clothes` = Shirt/Pants classiques, `accessories` = accessoires rigides (jamais « layered »).
local function description(look: CharacterRigs.Appearance, clothes: boolean, accessories: boolean): HumanoidDescription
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
			local list = byKind[item.kind] or {}
			table.insert(list, tostring(item.id))
			byKind[item.kind] = list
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
local EXPECTED_TYPE: { [string]: number } = { Shirt = 11, Pants = 12, Hat = 8, Face = 42, Neck = 43 }

local function auditOutfits()
	for index, look in CharacterRigs.Appearances do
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
	if model == nil then
		studioWarn(`[CharacterRig] apparence {label} : tenue complète impossible, essai sans accessoire`)
		model = create(description(look, true, false))
	end
	if model == nil then
		studioWarn(`[CharacterRig] apparence {label} : essai sans tenue`)
		model = create(description(look, false, false))
	end
	if model then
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
	end
	return model
end

local function build()
	local target = folder
	if target == nil then
		return
	end
	-- Personnages nommés des cinématiques (Named_<clé>) EN PREMIER : l'ouverture du 1er lancement
	-- les demande quelques secondes après l'arrivée. Jamais tirés pour un visiteur (Count ne les compte pas).
	for key, look in CharacterRigs.Named do
		local model = buildOne(look, key)
		if model then
			model.Name = `Named_{key}`
			model.Parent = target
		else
			warn(`[CharacterRig] gabarit nommé {key} impossible : la cinématique garde son remplaçant`)
		end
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
