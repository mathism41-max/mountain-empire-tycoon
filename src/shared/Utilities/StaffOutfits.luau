--!strict
-- StaffOutfits : couvre-chefs du personnel (lot P5 de l'Art : casque, masque, bonnet) : choix par métier (règle pure) et montage en Accessory à partir de ReplicatedStorage.MET_Assets.Characters. Propriétaire : lead-luau-developer.
-- Fiches : assets/models/characters/char_*_FICHE.md ; Art Bible §29 (une couleur vive par métier, un couvre-chef).
-- Montage (fiche) : la MeshPart « poignée » devient `Handle`, une Attachment `HatAttachment` y est posée, les autres
-- pièces sont soudées à `Handle` (WeldConstraint) ; toutes : Anchored false, Massless true, CanCollide / CanTouch /
-- CanQuery false. Personnage avec Humanoid : Humanoid:AddAccessory ; mannequin sans Humanoid (pièces) : soudure à
-- `Head` avec le décalage de la fiche.
-- État du 2026-12-07 : le jeu n'a PAS encore de PNJ du personnel dans le monde (les employés de CrewService sont
-- abstraits : le comptoir affiche seulement Staffed / StaffCount). Ce module est prêt pour le premier PNJ ; rien ne
-- l'appelle encore (voir docs/TechnicalArchitecture.md, § plaques P5).
-- Choix par métier (demande du Studio Director, 2026-12-07) : casque = moniteur et remontées ; masque = pisteur (porté
-- SUR un casque : seul, sa sangle flotte de 0,15 stud, fiche goggles) ; bonnet = guichet, location et buvette.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StaffOutfits = {}

export type Role = "Tickets" | "Rental" | "Bar" | "Instructor" | "Lift" | "Patrol" | "Groomer"
export type PieceName = "Helmet" | "Goggles" | "Beanie"
export type Wear = { piece: PieceName, color: string?, pencil: boolean? }

type PieceSpec = {
	asset: string, -- "<Dossier>/<Nom>" sous MET_Assets
	handle: string, -- clé de la pièce poignée (suffixe du nom)
	hatAttachment: Vector3, -- position de HatAttachment dans Handle (studs, axes Roblox)
	headOffset: Vector3, -- centre de la poignée depuis le centre de la tête (soudure sans Humanoid)
}

local PIECES: { [string]: PieceSpec } = {
	Helmet = {
		asset = "Characters/MET_Char_Helmet_A",
		handle = "Red",
		hatAttachment = Vector3.new(0, 0.35, -0.013),
		headOffset = Vector3.new(0, 0.25, 0.013),
	},
	Goggles = {
		asset = "Characters/MET_Char_Goggles_A",
		handle = "Rubber",
		hatAttachment = Vector3.new(0, 0.545, -0.03),
		headOffset = Vector3.new(0, 0.055, 0.03),
	},
	Beanie = {
		asset = "Characters/MET_Char_Beanie_A",
		handle = "Fabric",
		hatAttachment = Vector3.new(0, 0.03, -0.02),
		headOffset = Vector3.new(0, 0.57, 0.02),
	},
}
StaffOutfits.Pieces = table.freeze(PIECES)

-- Couleurs de la palette de l'Art (Art Bible §29) : Red, PisteBlue, Orange, Roof.
local RED, BLUE, ORANGE, ROOF = "C8282E", "2F6FD6", "E8772E", "3B3F46"

local OUTFITS: { [string]: { Wear } } = {
	Tickets = { { piece = "Beanie", color = RED, pencil = true } }, -- Léa : bonnet rouge et crayon (DEC-046)
	Rental = { { piece = "Beanie", color = BLUE } },
	Bar = { { piece = "Beanie", color = ORANGE } },
	Instructor = { { piece = "Helmet", color = BLUE } },
	Lift = { { piece = "Helmet", color = ORANGE } },
	Patrol = { { piece = "Helmet", color = RED }, { piece = "Goggles" } },
	Groomer = { { piece = "Helmet", color = ROOF }, { piece = "Goggles" } },
}
for _, list in OUTFITS do
	for _, wear in list do
		table.freeze(wear)
	end
	table.freeze(list)
end
table.freeze(OUTFITS)

-- Couvre-chefs d'un métier (règle PURE) ; liste vide pour un métier inconnu.
function StaffOutfits.ForRole(role: string): { Wear }
	return OUTFITS[role] or {}
end

-- ===== Montage (Instances) =====

local function findAsset(path: string): Model?
	local folderName, assetName = string.match(path, "^([%w_]+)/([%w_]+)$")
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local folder = if root and folderName then root:FindFirstChild(folderName) else nil
	local asset = if folder and assetName then folder:FindFirstChild(assetName) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

-- Accessory prêt à porter, nil si le modèle de l'Art est absent ou sans poignée.
function StaffOutfits.MakeAccessory(wear: Wear): Accessory?
	local spec = StaffOutfits.Pieces[wear.piece]
	local asset = if spec then findAsset(spec.asset) else nil
	if spec == nil or asset == nil then
		return nil
	end
	local copy = asset:Clone()
	local parts: { BasePart } = {}
	local handle: BasePart? = nil
	local suffix = "_" .. spec.handle
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			local name = descendant.Name
			if string.sub(name, -7) == "_Yellow" and not wear.pencil then
				continue -- crayon de Léa : seulement pour elle (fiche beanie)
			end
			descendant.Anchored = false
			descendant.Massless = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.CastShadow = false
			if handle == nil and (name == spec.handle or string.sub(name, -#suffix) == suffix) then
				handle = descendant
			else
				table.insert(parts, descendant)
			end
		end
	end
	if handle == nil then
		copy:Destroy()
		return nil
	end
	local accessory = Instance.new("Accessory")
	accessory.Name = `MET_{wear.piece}`
	handle.Name = "Handle"
	if wear.color then
		handle.Color = Color3.fromHex(wear.color)
	end
	handle.Parent = accessory
	for _, part in parts do
		part.Parent = handle
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = part
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "HatAttachment"
	attachment.Position = spec.hatAttachment
	attachment.Parent = handle
	copy:Destroy()
	return accessory
end

-- Habille un personnage d'après son métier. Avec Humanoid : AddAccessory ; sans Humanoid : soudure à `Head` (pièces
-- d'un mannequin). Renvoie le nombre de couvre-chefs posés (0 si l'Art est absent : le PNJ reste tête nue).
function StaffOutfits.Apply(character: Model, role: string): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	local count = 0
	for _, wear in StaffOutfits.ForRole(role) do
		local accessory = StaffOutfits.MakeAccessory(wear)
		if accessory == nil then
			continue
		end
		if humanoid then
			humanoid:AddAccessory(accessory)
			count += 1
		elseif head and head:IsA("BasePart") then
			local handle = accessory:FindFirstChild("Handle") :: BasePart
			local spec = StaffOutfits.Pieces[wear.piece]
			-- Toutes les pièces déplacées du même mouvement, soudures internes suspendues pendant le déplacement
			-- (réactivées ensuite : elles reprennent les positions relatives, inchangées).
			local move = head.CFrame * CFrame.new(spec.headOffset) * handle.CFrame:Inverse()
			local descendants = accessory:GetDescendants()
			for _, descendant in descendants do
				if descendant:IsA("WeldConstraint") then
					descendant.Enabled = false
				end
			end
			for _, descendant in descendants do
				if descendant:IsA("BasePart") then
					descendant.CFrame = move * descendant.CFrame
				end
			end
			for _, descendant in descendants do
				if descendant:IsA("WeldConstraint") then
					descendant.Enabled = true
				end
			end
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = handle
			weld.Parent = handle
			accessory.Parent = character
			count += 1
		else
			accessory:Destroy()
		end
	end
	return count
end

return table.freeze(StaffOutfits)
