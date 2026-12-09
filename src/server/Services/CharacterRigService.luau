--!strict
-- CharacterRigService : construit au démarrage les gabarits de personnages Roblox R15 (DEC-115) à partir de Config/CharacterRigs.Appearances (HumanoidDescription : couleurs du corps, proportions, pièces de corps gratuites ; aucun vêtement, DEC-100) et les range dans ReplicatedStorage.<TemplateFolder>, répliqués une seule fois ; chaque client en fait ses copies locales (client/Characters/R15Rig). Propriétaire : lead-luau-developer.
--
-- - Players:CreateHumanoidModelFromDescriptionAsync (rig R15 ; repli : l'ancienne méthode, dépréciée), sous pcall,
--   2 essais par apparence. Un gabarit raté est sauté (le client utilise les autres ; aucun : ancien système).
-- - Nettoyage du gabarit : scripts retirés (Animate, Health), visage par défaut du moteur posé s'il manque, pièces
--   sans collision, sans requête, sans contact, sans ombre ; Humanoid gardé dans le GABARIT seulement (le client le
--   remplace par un AnimationController + Animator, conseil de la doc Roblox pour des PNJ déplacés par le code).
-- - Le dossier existe dès Init (vide) ; attribut Count = gabarits prêts, posé à la fin (le client attend Count > 0).
-- Aucune Remote, aucun effet de jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared.Config.CharacterRigs)

local CharacterRigService = {}

local folder: Folder? = nil

local function description(look: CharacterRigs.Appearance): HumanoidDescription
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

local function build()
	local target = folder
	if target == nil then
		return
	end
	local count = 0
	for index, look in CharacterRigs.Appearances do
		local model: Model? = nil
		for _ = 1, 2 do
			model = create(description(look))
			if model then
				break
			end
			task.wait(1)
		end
		if model then
			clean(model, CharacterRigs.FaceTexture)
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
end

return CharacterRigService
