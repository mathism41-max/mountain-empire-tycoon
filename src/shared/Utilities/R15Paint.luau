--!strict
-- R15Paint : couleurs et visage des personnages R15 (DEC-115) posés pièce par pièce d'après l'apparence (Config/CharacterRigs) : peau sur la tête, « veste » sur le torse et les bras (mains comprises), pantalon sur les jambes ; tête rendue couleur de peau avec le visage par défaut des visiteurs. Propriétaire : lead-luau-developer.
--
-- Play du Studio Director (2026-12-10) : têtes BLANCHES en bloc, sans visage, sur Marcel et sur les visiteurs R15 de la
-- file du guichet. Les couleurs de la HumanoidDescription (BodyColors) ne sont pas garanties sur une copie sans
-- Humanoid (le client le remplace par un AnimationController) ; une tête maillée avec texture (tête « dynamique ») ne
-- prend pas la couleur de peau. Correctif : couleurs écrites directement sur les pièces, texture et SurfaceAppearance
-- de la TÊTE retirées (la peau s'applique), visage par défaut (Decal avant) posé s'il manque, forme de tête classique
-- du moteur (SpecialMesh Head, aucun asset) si la tête est un simple bloc sans maillage. Pas de cheveux : aucun système
-- de cheveux chez les visiteurs (rien n'est ajouté), ni bonnet ni masque.
-- Appelé UNE fois par gabarit (serveur, Services/CharacterRigService) et une fois par copie avant sa mise dans le monde
-- (client, Characters/R15Rig) : aucune recoloration en cours de partie (conseil de la doc Roblox, FastClusters).
-- Tests : tests/unit/Characters.spec (rôles des pièces).
--
-- API :
--   R15Paint.RoleOf(partName): "skin" | "jacket" | "pants" | nil   -- règle pure
--   R15Paint.Apply(model, look: { skin, jacket, pants }, faceTexture): number  -- pièces peintes

export type Role = "skin" | "jacket" | "pants"
export type Look = { skin: Color3, jacket: Color3, pants: Color3 }

local R15Paint = {}

local ROLES: { [string]: Role } = table.freeze({
	Head = "skin",
	UpperTorso = "jacket",
	LowerTorso = "jacket",
	LeftUpperArm = "jacket",
	LeftLowerArm = "jacket",
	LeftHand = "jacket",
	RightUpperArm = "jacket",
	RightLowerArm = "jacket",
	RightHand = "jacket",
	LeftUpperLeg = "pants",
	LeftLowerLeg = "pants",
	LeftFoot = "pants",
	RightUpperLeg = "pants",
	RightLowerLeg = "pants",
	RightFoot = "pants",
})

function R15Paint.RoleOf(partName: string): Role?
	return ROLES[partName]
end

-- Tête : peau visible (texture et SurfaceAppearance retirées), visage, forme de tête si simple bloc.
local function dressHead(head: BasePart, skin: Color3, faceTexture: string)
	head.Color = skin
	local hadTexture = false
	if head:IsA("MeshPart") and head.TextureID ~= "" then
		head.TextureID = ""
		hadTexture = true
	end
	for _, child in head:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
			hadTexture = true
		end
	end
	if head.ClassName == "Part" and head:FindFirstChildWhichIsA("DataModelMesh") == nil then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Head
		mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
		mesh.Parent = head
	end
	-- Visage : Decal avant s'il n'y en a pas (aussi quand la texture portait le visage d'une tête dynamique).
	if
		head:FindFirstChildOfClass("Decal") == nil and (hadTexture or head:FindFirstChildOfClass("FaceControls") == nil)
	then
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = faceTexture
		face.Parent = head
	end
end

-- Peint le modèle R15 `model` (pièces directes et descendants nommés comme les pièces R15, hors accessoires).
function R15Paint.Apply(model: Instance, look: Look, faceTexture: string): number
	local painted = 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and not (item.Parent and item.Parent:IsA("Accessory")) then
			local role = ROLES[item.Name]
			if role == "skin" then
				dressHead(item, look.skin, faceTexture)
				painted += 1
			elseif role == "jacket" then
				item.Color = look.jacket
				painted += 1
			elseif role == "pants" then
				item.Color = look.pants
				painted += 1
			end
		end
	end
	return painted
end

return table.freeze(R15Paint)
