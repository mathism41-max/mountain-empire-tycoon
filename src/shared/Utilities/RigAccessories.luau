--!strict
-- RigAccessories : accessoires rigides (écharpes, chapeaux, lunettes) d'un personnage R15 tenus SOUDÉS au corps : chaque poignée (Handle) reliée à la pièce du corps qui porte le repère du même nom (NeckAttachment, HatAttachment…), sans masse, sans collision ; un accessoire impossible à souder est retiré plutôt que laissé libre. Propriétaire : lead-luau-developer.
--
-- Pourquoi (test PS5 du créateur, 2026-12-10 : « des écharpes qui volent en l'air » pendant « L'héritage ») : les
-- gabarits R15 sont construits par le serveur HORS du Workspace (Players:CreateHumanoidModelFromDescriptionAsync, rangés
-- dans ReplicatedStorage), puis chaque client retire le Humanoid de sa copie (AnimationController à la place). Rien dans
-- le code ne vérifiait qu'une soudure reliait la poignée d'un accessoire au corps : une poignée sans soudure est une pièce
-- libre, non ancrée (R15Rig : seule la racine est ancrée) donc lâchée à la physique du client, et elle s'envole ou tombe
-- pendant que le corps est déplacé par le code. Le moteur ne la ressoude pas : il n'y a plus de Humanoid.
-- Correctif : contrôle explicite, une fois par modèle (gabarit du serveur, copie du client, copie de l'avatar) :
--   - « keep »   : une articulation active (Weld, Motor6D, WeldConstraint, RigidConstraint) relie déjà la poignée à une
--                  pièce du corps (hors accessoire) ;
--   - « reweld » : aucune soudure, mais le corps porte un repère du même nom que celui de la poignée : la poignée est
--                  posée sur ce repère (HandleCFrame) et soudée par un Weld « AccessoryWeld » (C0 / C1 = les deux repères,
--                  la soudure standard de Roblox) ;
--   - « drop »   : ni soudure ni repère commun (ou pas de poignée) : l'accessoire est détruit (jamais une pièce libre).
-- L'ancrage reste à l'appelant (R15Rig : racine seule ancrée ; PoseRig : membres reliés à la racine libres).
-- Tests : tests/unit/RigAccessories.spec (règle pure, puis modèle construit en Studio).
--
-- API :
--   RigAccessories.Decide(entry: Entry): Action                          -- règle pure
--   RigAccessories.HandleCFrame(bodyAttachmentWorld, handleAttachmentLocal): CFrame   -- règle pure
--   RigAccessories.Secure(model): Report                                 -- contrôle et correction d'un modèle
--   RigAccessories.Loose(model): number                                  -- poignées encore libres (0 attendu)

export type Action = "keep" | "reweld" | "drop"
-- welded : une articulation active relie la poignée à une pièce du corps ; attachment : repère du corps du même nom
-- qu'un repère de la poignée ; handle : la poignée existe (BasePart « Handle »).
export type Entry = { handle: boolean, welded: boolean, attachment: boolean }
export type Report = { kept: number, rewelded: number, dropped: number }

local RigAccessories = {}

function RigAccessories.Decide(entry: Entry): Action
	if not entry.handle then
		return "drop"
	elseif entry.welded then
		return "keep"
	elseif entry.attachment then
		return "reweld"
	end
	return "drop"
end

-- Place de la poignée pour que son repère coïncide avec celui du corps (Handle.CFrame * a1 = Body.CFrame * a0).
function RigAccessories.HandleCFrame(bodyAttachmentWorld: CFrame, handleAttachmentLocal: CFrame): CFrame
	return bodyAttachmentWorld * handleAttachmentLocal:Inverse()
end

local function inAccessory(item: Instance): boolean
	return item:FindFirstAncestorWhichIsA("Accoutrement") ~= nil
end

local function ends(item: Instance): (BasePart?, BasePart?, boolean)
	if item:IsA("JointInstance") then
		return item.Part0, item.Part1, item.Enabled
	elseif item:IsA("WeldConstraint") then
		return item.Part0, item.Part1, item.Enabled
	elseif item:IsA("RigidConstraint") then
		local a0, a1 = item.Attachment0, item.Attachment1
		local p0 = if a0 and a0.Parent and a0.Parent:IsA("BasePart") then a0.Parent else nil
		local p1 = if a1 and a1.Parent and a1.Parent:IsA("BasePart") then a1.Parent else nil
		return p0, p1, item.Enabled
	end
	return nil, nil, false
end

local function isJoint(item: Instance): boolean
	return item:IsA("JointInstance") or item:IsA("WeldConstraint") or item:IsA("RigidConstraint")
end

-- Pièce du corps : BasePart du modèle, hors de tout accessoire.
local function isBody(part: BasePart?, model: Instance): boolean
	return part ~= nil and part:IsDescendantOf(model) and not inAccessory(part)
end

-- Poignées déjà soudées au corps (articulation active entre une poignée et une pièce du corps).
local function weldedHandles(model: Instance): { [BasePart]: boolean }
	local welded: { [BasePart]: boolean } = {}
	for _, item in model:GetDescendants() do
		if isJoint(item) then
			local p0, p1, enabled = ends(item)
			if enabled and p0 and p1 then
				if isBody(p1, model) and inAccessory(p0) then
					welded[p0] = true
				elseif isBody(p0, model) and inAccessory(p1) then
					welded[p1] = true
				end
			end
		end
	end
	return welded
end

local function handleOf(accessory: Instance): BasePart?
	local found = accessory:FindFirstChild("Handle")
	return if found and found:IsA("BasePart") then found else nil
end

local function accessories(model: Instance): { Instance }
	local list: { Instance } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Accoutrement") then
			table.insert(list, item)
		end
	end
	return list
end

function RigAccessories.Secure(model: Instance): Report
	local report: Report = { kept = 0, rewelded = 0, dropped = 0 }
	local list = accessories(model)
	if #list == 0 then
		return report
	end
	-- Repères du corps par nom (le premier trouvé), hors accessoires.
	local bodyAttachments: { [string]: Attachment } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Attachment") and item.Parent and item.Parent:IsA("BasePart") and not inAccessory(item) then
			if bodyAttachments[item.Name] == nil then
				bodyAttachments[item.Name] = item
			end
		end
	end
	local welded = weldedHandles(model)
	for _, accessory in list do
		local handle = handleOf(accessory)
		local handleAttachment: Attachment? = nil
		local bodyAttachment: Attachment? = nil
		if handle then
			for _, child in handle:GetChildren() do
				if child:IsA("Attachment") and bodyAttachments[child.Name] then
					handleAttachment, bodyAttachment = child, bodyAttachments[child.Name]
					break
				end
			end
		end
		local action = RigAccessories.Decide({
			handle = handle ~= nil,
			welded = handle ~= nil and welded[handle :: BasePart] == true,
			attachment = handleAttachment ~= nil,
		})
		if action == "drop" or handle == nil then
			accessory:Destroy()
			report.dropped += 1
			continue
		end
		local part = handle :: BasePart
		if action == "reweld" and handleAttachment and bodyAttachment then
			-- Articulations cassées de la poignée (partie manquante, désactivée) retirées avant la nouvelle soudure.
			for _, item in part:GetDescendants() do
				if isJoint(item) then
					item:Destroy()
				end
			end
			local body = bodyAttachment.Parent :: BasePart
			part.CFrame = RigAccessories.HandleCFrame(bodyAttachment.WorldCFrame, handleAttachment.CFrame)
			local weld = Instance.new("Weld")
			weld.Name = "AccessoryWeld"
			weld.Part0 = part
			weld.Part1 = body
			weld.C0 = handleAttachment.CFrame
			weld.C1 = bodyAttachment.CFrame
			weld.Parent = part
			report.rewelded += 1
		else
			report.kept += 1
		end
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end
	return report
end

-- Poignées d'accessoires encore libres (sans articulation active vers le corps) : 0 attendu après Secure.
function RigAccessories.Loose(model: Instance): number
	local welded = weldedHandles(model)
	local loose = 0
	for _, accessory in accessories(model) do
		local handle = handleOf(accessory)
		if handle == nil or not welded[handle] then
			loose += 1
		end
	end
	return loose
end

return table.freeze(RigAccessories)
